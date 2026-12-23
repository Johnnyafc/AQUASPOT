// lib/features/maquinaria/domain/usecases/reportar_discrepancia_usecase.dart
//
// Quien debía recibir no está de acuerdo con lo revisado: elige los ítems, sube las fotos,
// crea una OT por activo (correctiva de mantenimiento interno; los accesorios no generan OT)
// y deja la discrepancia pendiente en el movimiento. Una sola por movimiento; mientras
// quede una OT pendiente la recepción no puede confirmarse.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/catalogo_activos_mantenimiento_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/formulario_mantenimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/adjuntar_evidencias_mantenimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/crear_mantenimiento_interno_usecase.dart';

import '../entities/discrepancia_movimiento.dart';
import '../entities/estado_activo.dart';
import '../entities/movimiento_maquinaria.dart';
import '../entities/persona_movimiento.dart';
import '../repositories/maquinaria_repository.dart';
import '../services/discrepancia_service.dart';
import '../services/hallazgos_service.dart';
import 'anular_ot_discrepancia_usecase.dart';

class ReportarDiscrepanciaUseCase {
  final IMaquinariaRepository maquinaria;
  final CrearMantenimientoInternoUseCase crear;
  final AdjuntarEvidenciasMantenimientoUseCase adjuntar;
  final ICatalogoActivosMantenimientoRepository catalogo;
  final AnularOtDiscrepanciaUseCase anularOt;

  ReportarDiscrepanciaUseCase({
    required this.maquinaria,
    required this.crear,
    required this.adjuntar,
    required this.catalogo,
    required this.anularOt,
  });

  Future<Either<Failure, DiscrepanciaMovimiento>> call(
    MovimientoMaquinaria m, {
    required Set<String> itemIds,
    required String observacion,
    required List<ArchivoAdjunto> fotos,
    required PersonaMovimiento usuario,
    required RolUsuario rol,
    DateTime? ahora,
  }) async {
    final momento = ahora ?? DateTime.now();
    if (!DiscrepanciaService.puedeReportar(m)) {
      return const Left(ValidationFailure(
        'Este movimiento ya está confirmado o ya tiene una discrepancia.',
      ));
    }
    final grupos = DiscrepanciaService.grupos(m, itemIds);
    final accesorios = DiscrepanciaService.accesoriosElegidos(m, itemIds);
    final errores = DiscrepanciaService.validarReporte(
      observacion: observacion,
      cantidadFotos: fotos.length,
      cantidadItems: grupos.fold<int>(accesorios.length, (n, g) => n + g.items.length),
    );
    if (errores.isNotEmpty) return Left(ValidationFailure(errores.join('\n')));

    // 1) Fotos: se suben en orden; si una falla, no se sigue.
    final urls = <String>[];
    for (final foto in fotos) {
      final subida = await maquinaria.subirArchivo(
        foto,
        movimientoId: m.id,
        carpeta: 'discrepancia',
      );
      final fallo = subida.fold<Failure?>((f) => f, (_) => null);
      if (fallo != null) return Left(fallo);
      urls.add(subida.getOrElse(() => ''));
    }

    // 2) Una OT correctiva por activo con ítems elegidos (los accesorios no generan OT).
    final ots = <OtDiscrepancia>[];
    if (grupos.isNotEmpty) {
      final leido = await catalogo.obtener();
      final falloCatalogo = leido.fold<Failure?>((f) => f, (_) => null);
      if (falloCatalogo != null) return Left(falloCatalogo);
      final series = FormularioMantenimientoService.combinarCatalogo(
        leido.getOrElse(() => const <String, List<String>>{}),
      );
      final seriesBomba =
          (series[TipoActivoMantenimiento.bombaTransferencia] ?? const <String>[]).toSet();
      for (final g in grupos) {
        final esMaquina = g.activo == TipoActivoMaquinaria.maquina;
        final datos = DatosMantenimientoInterno(
          tipoMantenimiento: TipoMantenimiento.correctivo,
          tipoActivo: HallazgosService.tipoActivoMantenimiento(g.activo, g.serie, seriesBomba),
          serieOPlaca: g.serie,
          horometro: esMaquina ? m.horometro : null,
          fechaHora: m.fecha,
          detalle: DiscrepanciaService.detalleOt(
            codigoMovimiento: m.codigo,
            observacion: DiscrepanciaService.observacionPropia(m, itemIds, observacion),
            porNombre: usuario.nombre,
            grupo: g,
          ),
          cantidadFotos: urls.length,
          tieneFotoLectura: esMaquina && m.urlFotoHorometro != null,
        );
        final creado = await crear(
          datos,
          usuarioNombre: usuario.nombre,
          rol: rol,
          ahora: momento,
          catalogo: series,
        );
        final ticket = creado.fold<TicketEntity?>((_) => null, (t) => t);
        if (ticket == null) {
          final fallidas = await _anularHuerfanas(ots, usuario, rol);
          return Left(_conHuerfanas(
            creado.fold<Failure>((f) => f, (_) => const ValidationFailure('Error')),
            fallidas,
          ));
        }
        // Se anota de inmediato: si algo falla más adelante, esta OT se anula.
        ots.add(OtDiscrepancia(
          activoTipo: g.activo.name,
          serie: g.serie,
          ticketId: ticket.id,
          itemIds: [for (final r in g.items) r.item.itemId],
        ));
        final adjuntado = await adjuntar(
          ticket,
          urls,
          urlFotoLectura: esMaquina ? m.urlFotoHorometro : null,
        );
        final falloAdjuntar = adjuntado.fold<Failure?>((f) => f, (_) => null);
        if (falloAdjuntar != null) {
          final fallidas = await _anularHuerfanas(ots, usuario, rol);
          return Left(_conHuerfanas(falloAdjuntar, fallidas));
        }
      }
    }

    // 3) La discrepancia queda pendiente en el movimiento.
    final d = DiscrepanciaMovimiento(
      observacion: observacion.trim(),
      fotosUrls: urls,
      accesorios: [for (final r in accesorios) r.item.nombre],
      ots: ots,
      porUid: usuario.uid,
      porNombre: usuario.nombre,
      fecha: momento,
    );
    final guardado = await maquinaria.registrarDiscrepancia(m.id, d);
    final falloGuardar = guardado.fold<Failure?>((f) => f, (_) => null);
    if (falloGuardar != null) {
      // El reporte no quedó en el movimiento (otro lo reportó, ya se confirmó o falló la red):
      // las OT recién creadas no deben quedar huérfanas.
      final fallidas = await _anularHuerfanas(ots, usuario, rol);
      return Left(_conHuerfanas(falloGuardar, fallidas));
    }
    return Right(d);
  }

  /// Anula las OT recién creadas; devuelve los códigos que no se pudieron anular.
  Future<List<String>> _anularHuerfanas(
    List<OtDiscrepancia> ots,
    PersonaMovimiento usuario,
    RolUsuario rol,
  ) async {
    final fallidas = <String>[];
    for (final o in ots) {
      final r = await anularOt(
        o.ticketId,
        motivo: 'EL REPORTE DE DISCREPANCIA NO SE PUDO GUARDAR',
        usuarioNombre: usuario.nombre,
        rol: rol.name,
      );
      if (r.isLeft()) fallidas.add(o.ticketId);
    }
    return fallidas;
  }

  /// El fallo original; si alguna OT quedó viva, el mensaje avisa cuáles anular a mano.
  Failure _conHuerfanas(Failure f, List<String> fallidas) => fallidas.isEmpty
      ? f
      : ValidationFailure(
          '${f.message}\nNo se pudo anular la OT ${fallidas.join(', ')}: anúlala a mano.',
        );
}
