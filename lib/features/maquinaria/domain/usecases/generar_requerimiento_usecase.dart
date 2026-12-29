// lib/features/maquinaria/domain/usecases/generar_requerimiento_usecase.dart
//
// Genera el requerimiento (OT correctiva de mantenimiento interno) desde los
// hallazgos elegidos de un activo: sube las evidencias extra, crea la OT o
// agrega los componentes a la OT abierta, y registra el resultado en el
// movimiento. Reutiliza los casos de uso de tickets (crear y adjuntar).

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/catalogo_activos_mantenimiento_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/formulario_mantenimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/origen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/adjuntar_evidencias_mantenimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/crear_mantenimiento_interno_usecase.dart';

import '../entities/estado_activo.dart';
import '../entities/hallazgo_inspeccion.dart';
import '../entities/movimiento_maquinaria.dart';
import '../entities/propuesta_requerimiento.dart';
import '../repositories/maquinaria_repository.dart';
import '../services/hallazgos_service.dart';

class GenerarRequerimientoUseCase {
  final ITicketRepository tickets;
  final IMaquinariaRepository maquinaria;
  final CrearMantenimientoInternoUseCase crear;
  final AdjuntarEvidenciasMantenimientoUseCase adjuntar;
  final ICatalogoActivosMantenimientoRepository catalogo;

  GenerarRequerimientoUseCase({
    required this.tickets,
    required this.maquinaria,
    required this.crear,
    required this.adjuntar,
    required this.catalogo,
  });

  Future<Either<Failure, RequerimientoGenerado>> call(
    MovimientoMaquinaria m,
    PropuestaRequerimiento p, {
    required List<HallazgoInspeccion> elegidos,
    required String detalle,
    List<ArchivoAdjunto> evidenciasExtra = const [],
    required String usuarioNombre,
    required RolUsuario rol,
    DateTime? ahora,
  }) async {
    final momento = ahora ?? DateTime.now();

    // 1) Hace falta al menos un componente.
    if (elegidos.isEmpty) {
      return const Left(ValidationFailure('Elige al menos un componente.'));
    }

    // 2) Evidencias extra: se suben en orden; si una falla, no se sigue.
    final urlsExtra = <String>[];
    for (final archivo in evidenciasExtra) {
      final subida = await maquinaria.subirArchivo(
        archivo,
        movimientoId: m.id,
        carpeta: 'requerimiento',
      );
      final fallo = _falloDe(subida);
      if (fallo != null) return Left(fallo);
      urlsExtra.add(subida.getOrElse(() => ''));
    }

    // 3) Evidencias del checklist y extra. Sin ninguna foto ni video no hay requerimiento.
    final evidencias = HallazgosService.clasificarEvidencias([
      for (final h in elegidos) ...h.evidenciasUrls,
      ...urlsExtra,
    ]);
    if (evidencias.fotos.isEmpty && evidencias.videos.isEmpty) {
      return const Left(ValidationFailure('Agrega al menos una foto o video como evidencia.'));
    }

    final activoTipo = p.grupo.activo.name;
    final componentes = HallazgosService.componentesDe(m, elegidos);
    final itemIds = [for (final h in elegidos) h.itemId];
    final nombres = elegidos.map((h) => h.nombre).join(', ');

    // 4) El activo ya tiene OT abierta: los componentes se suman a ella.
    final existente = p.otExistente;
    if (existente != null) {
      final origen = OrigenInspeccionService.agregarComponentes(
        existente.mantenimientoInterno?.origenInspeccion,
        activoTipo: activoTipo,
        serie: p.grupo.serie,
        nuevos: componentes,
      );
      final guardado = await tickets.actualizarOrigenInspeccion(
        existente.id,
        origen,
        _evento(
          'INSPECCIÓN ${m.codigo}: se agregan al requerimiento — $nombres',
          usuarioNombre: usuarioNombre,
          rol: rol,
          momento: momento,
        ),
        fotosUrls: evidencias.fotos,
        videosUrls: evidencias.videos,
      );
      final falla = _falloDe(guardado);
      if (falla != null) return Left(falla);
      return _registrar(
        m,
        RequerimientoGenerado(
          ticketId: existente.id,
          ticketCodigo: existente.id,
          activoTipo: activoTipo,
          serie: p.grupo.serie,
          creada: false,
          itemIds: itemIds,
          fecha: momento,
        ),
      );
    }

    // 5) Sin OT abierta: se crea la OT, luego se adjuntan las evidencias y se guarda el origen.
    final leido = await catalogo.obtener();
    final falloCatalogo = _falloDe(leido);
    if (falloCatalogo != null) return Left(falloCatalogo);
    final series = FormularioMantenimientoService.combinarCatalogo(
      leido.getOrElse(() => const <String, List<String>>{}),
    );
    final seriesBomba =
        (series[TipoActivoMantenimiento.bombaTransferencia] ?? const <String>[]).toSet();
    final extras = HallazgosService.clasificarEvidencias(urlsExtra);
    final datos = HallazgosService.datosParaOt(
      m,
      p.grupo,
      detalle: detalle,
      elegidos: elegidos,
      tipoActivo: HallazgosService.tipoActivoMantenimiento(
        p.grupo.activo,
        p.grupo.serie,
        seriesBomba,
      ),
      fotosExtra: extras.fotos.length,
      videosExtra: extras.videos.length,
    );
    final creado = await crear(
      datos,
      usuarioNombre: usuarioNombre,
      rol: rol,
      ahora: momento,
      catalogo: series,
    );
    return creado.fold<Future<Either<Failure, RequerimientoGenerado>>>(
      (falla) async => Left(falla),
      (ticket) async {
        final adjuntado = await adjuntar(
          ticket,
          evidencias.fotos,
          videosUrls: evidencias.videos,
          urlFotoLectura:
              p.grupo.activo == TipoActivoMaquinaria.maquina ? m.urlFotoHorometro : null,
        );
        final fallaAdjuntar = _falloDe(adjuntado);
        if (fallaAdjuntar != null) return Left(fallaAdjuntar);

        final origen = OrigenInspeccionService.agregarComponentes(
          null,
          activoTipo: activoTipo,
          serie: p.grupo.serie,
          nuevos: componentes,
        );
        final guardado = await tickets.actualizarOrigenInspeccion(
          ticket.id,
          origen,
          _evento(
            'INSPECCIÓN ${m.codigo}: se origina el requerimiento — $nombres',
            usuarioNombre: usuarioNombre,
            rol: rol,
            momento: momento,
          ),
          fotosUrls: evidencias.fotos,
          videosUrls: evidencias.videos,
        );
        final fallaGuardar = _falloDe(guardado);
        if (fallaGuardar != null) return Left(fallaGuardar);

        return _registrar(
          m,
          RequerimientoGenerado(
            ticketId: ticket.id,
            ticketCodigo: ticket.id,
            activoTipo: activoTipo,
            serie: p.grupo.serie,
            creada: true,
            itemIds: itemIds,
            fecha: momento,
          ),
        );
      },
    );
  }

  /// 6) Registra el requerimiento en el movimiento; si falla, devuelve el fallo.
  Future<Either<Failure, RequerimientoGenerado>> _registrar(
    MovimientoMaquinaria m,
    RequerimientoGenerado r,
  ) async {
    final registro = await maquinaria.registrarRequerimientoGenerado(m.id, r);
    final falla = _falloDe(registro);
    if (falla != null) return Left(falla);
    return Right(r);
  }

  /// Evento de auditoría de la OT (proceso evaluación, hito de avance).
  static EventoAuditoriaEntity _evento(
    String accion, {
    required String usuarioNombre,
    required RolUsuario rol,
    required DateTime momento,
  }) =>
      EventoAuditoriaEntity(
        accion: accion,
        usuarioNombre: usuarioNombre,
        usuarioRol: rol.name.toUpperCase(),
        timestamp: momento,
        proceso: ProcesoAuditoria.evaluacion,
        hito: HitoProceso.avance,
      );

  /// El fallo del resultado, o null si salió bien.
  static Failure? _falloDe<T>(Either<Failure, T> resultado) =>
      resultado.fold<Failure?>((falla) => falla, (_) => null);
}
