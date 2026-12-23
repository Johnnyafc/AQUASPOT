// test/features/maquinaria/generar_requerimiento_usecase_test.dart
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/proceso_auditoria.dart';
import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/hallazgo_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/propuesta_requerimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/repositories/maquinaria_repository.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/generar_requerimiento_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/preparar_requerimientos_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/catalogo_activos_mantenimiento_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/formulario_mantenimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/adjuntar_evidencias_mantenimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/crear_mantenimiento_interno_usecase.dart';

void main() {
  group('PrepararRequerimientos', () {
    test('PrepararRequerimientos: sin OT existente', () async {
      // Arrange
      final tickets = _FakeTickets();
      final m = _movConHallazgos([_hallazgo('hid_fugas_aceite')]);

      // Act
      final resultado = await PrepararRequerimientosUseCase(tickets)(m);

      // Assert
      final propuestas = _derecha(resultado);
      expect(propuestas, hasLength(1));
      expect(propuestas.single.otExistente, isNull);
      expect(propuestas.single.grupo.hallazgos, isNotEmpty);
    });

    test('PrepararRequerimientos: con OT existente', () async {
      // Arrange
      final origen = OrigenInspeccion(
        activoTipo: 'maquina',
        serie: 'AQ2',
        componentes: [_componenteReportado('hid_fugas_aceite')],
      );
      final tickets = _FakeTickets()..respuestaBuscarOt = Right(_otExistente(origen));
      final m = _movConHallazgos([_hallazgo('hid_fugas_aceite'), _hallazgo('hid_mangueras')]);

      // Act
      final resultado = await PrepararRequerimientosUseCase(tickets)(m);

      // Assert
      final propuesta = _derecha(resultado).single;
      expect(propuesta.otExistente, isNotNull);
      expect(propuesta.duplicados.map((h) => h.itemId), contains('hid_fugas_aceite'));
    });

    test('PrepararRequerimientos: solo duplicados', () async {
      // Arrange
      final origen = OrigenInspeccion(
        activoTipo: 'maquina',
        serie: 'AQ2',
        componentes: [_componenteReportado('hid_fugas_aceite')],
      );
      final tickets = _FakeTickets()..respuestaBuscarOt = Right(_otExistente(origen));
      final m = _movConHallazgos([_hallazgo('hid_fugas_aceite')]);

      // Act
      final resultado = await PrepararRequerimientosUseCase(tickets)(m);

      // Assert
      expect(_derecha(resultado).single.soloDuplicados, isTrue);
    });

    test('PrepararRequerimientos: falla la consulta', () async {
      // Arrange
      final tickets = _FakeTickets()
        ..respuestaBuscarOt = const Left(ServerFailure('Sin conexión con Firestore'));
      final m = _movConHallazgos([_hallazgo('hid_fugas_aceite')]);

      // Act
      final resultado = await PrepararRequerimientosUseCase(tickets)(m);

      // Assert
      expect(_izquierda(resultado), isA<ServerFailure>());
    });
  });

  group('Generar', () {
    test('Generar: crea la OT nueva con su origen', () async {
      // Arrange
      final tickets = _FakeTickets();
      final maquinaria = _FakeMaquinaria();
      final hallazgos = [_hallazgo('hid_fugas_aceite', evidencias: ['https://x/o/foto1.jpg'])];
      final m = _movConHallazgos(hallazgos);

      // Act
      await _generar(tickets, maquinaria, m, _propuestaNueva(hallazgos), elegidos: hallazgos);

      // Assert
      expect(tickets.creados, hasLength(1));
      expect(tickets.creados.single.numeroSerie, 'AQ2');
      expect(tickets.origenes, hasLength(1));
      final llamada = tickets.origenes.single;
      expect(llamada.ticketId, 'OT-00001');
      expect(llamada.origen.activoTipo, 'maquina');
      expect(llamada.origen.serie, 'AQ2');
      expect(llamada.origen.componentes.map((c) => c.itemId).toList(), ['hid_fugas_aceite']);
    });

    test('Generar: detalle corto', () async {
      // Arrange
      final tickets = _FakeTickets();
      final maquinaria = _FakeMaquinaria();
      final hallazgos = [_hallazgo('hid_fugas_aceite', evidencias: ['https://x/o/foto1.jpg'])];
      final m = _movConHallazgos(hallazgos);

      // Act
      final resultado = await _generar(
        tickets,
        maquinaria,
        m,
        _propuestaNueva(hallazgos),
        elegidos: hallazgos,
        detalle: 'corto',
      );

      // Assert
      expect(_izquierda(resultado), isA<ValidationFailure>());
      expect(tickets.creados, isEmpty);
    });

    test('Generar: sin ninguna evidencia', () async {
      // Arrange
      final tickets = _FakeTickets();
      final maquinaria = _FakeMaquinaria();
      final hallazgos = [_hallazgo('hid_fugas_aceite')];
      final m = _movConHallazgos(hallazgos);

      // Act
      final resultado = await _generar(tickets, maquinaria, m, _propuestaNueva(hallazgos), elegidos: hallazgos);

      // Assert
      expect(
        _izquierda(resultado),
        equals(const ValidationFailure('Agrega al menos una foto o video como evidencia.')),
      );
    });

    test('Generar: sin componentes elegidos', () async {
      // Arrange
      final tickets = _FakeTickets();
      final maquinaria = _FakeMaquinaria();
      final hallazgos = [_hallazgo('hid_fugas_aceite', evidencias: ['https://x/o/foto1.jpg'])];
      final m = _movConHallazgos(hallazgos);

      // Act
      final resultado = await _generar(
        tickets,
        maquinaria,
        m,
        _propuestaNueva(hallazgos),
        elegidos: const [],
      );

      // Assert
      expect(_izquierda(resultado), equals(const ValidationFailure('Elige al menos un componente.')));
    });

    test('Generar: sube evidencias extra', () async {
      // Arrange
      final tickets = _FakeTickets();
      final maquinaria = _FakeMaquinaria();
      final hallazgos = [_hallazgo('hid_fugas_aceite')];
      final m = _movConHallazgos(hallazgos);
      final extra = [_archivo('extra.jpg', 'image/jpeg'), _archivo('extra.mp4', 'video/mp4')];

      // Act
      final resultado = await _generar(
        tickets,
        maquinaria,
        m,
        _propuestaNueva(hallazgos),
        elegidos: hallazgos,
        extra: extra,
      );

      // Assert
      expect(maquinaria.subidas, hasLength(2));
      for (final subida in maquinaria.subidas) {
        expect(subida.movimientoId, m.id);
        expect(subida.carpeta, 'requerimiento');
      }
      expect(resultado.isRight(), isTrue);
    });

    test('Generar: agrega a la OT existente', () async {
      // Arrange
      final tickets = _FakeTickets();
      final maquinaria = _FakeMaquinaria();
      final origenExistente = OrigenInspeccion(
        activoTipo: 'maquina',
        serie: 'AQ2',
        componentes: [_componenteReportado('hid_fugas_aceite')],
      );
      final nuevos = [_hallazgo('hid_mangueras', evidencias: ['https://x/o/foto2.jpg'])];
      final m = _movConHallazgos(nuevos);
      final propuesta = PropuestaRequerimiento(
        grupo: GrupoHallazgos(activo: TipoActivoMaquinaria.maquina, serie: 'AQ2', hallazgos: nuevos),
        otExistente: _otExistente(origenExistente),
      );

      // Act
      await _generar(tickets, maquinaria, m, propuesta, elegidos: nuevos);

      // Assert
      expect(tickets.creados, isEmpty);
      expect(tickets.origenes, hasLength(1));
      final llamada = tickets.origenes.single;
      expect(llamada.ticketId, 'OT-00007');
      expect(llamada.origen.componentes.map((c) => c.itemId).toList(), ['hid_fugas_aceite', 'hid_mangueras']);
      expect(llamada.evento.accion, startsWith('INSPECCIÓN MOV-00012'));
      expect(llamada.evento.proceso, ProcesoAuditoria.evaluacion);
      expect(llamada.evento.hito, HitoProceso.avance);
      expect(llamada.fotosUrls, ['https://x/o/foto2.jpg']);
      expect(llamada.videosUrls, isEmpty);
    });

    test('Generar: registra el resultado en el movimiento', () async {
      // Arrange: OT nueva
      final tickets1 = _FakeTickets();
      final maquinaria1 = _FakeMaquinaria();
      final nuevos1 = [_hallazgo('hid_fugas_aceite', evidencias: ['https://x/o/foto1.jpg'])];
      final m1 = _movConHallazgos(nuevos1);

      // Act
      await _generar(tickets1, maquinaria1, m1, _propuestaNueva(nuevos1), elegidos: nuevos1);

      // Assert
      expect(maquinaria1.registrados, hasLength(1));
      expect(maquinaria1.registrados.single.movimientoId, m1.id);
      expect(maquinaria1.registrados.single.requerimiento.creada, isTrue);
      expect(maquinaria1.registrados.single.requerimiento.itemIds, ['hid_fugas_aceite']);

      // Arrange: se agrega a una OT existente
      final tickets2 = _FakeTickets();
      final maquinaria2 = _FakeMaquinaria();
      final nuevos2 = [_hallazgo('hid_mangueras', evidencias: ['https://x/o/foto2.jpg'])];
      final m2 = _movConHallazgos(nuevos2);
      final propuesta2 = PropuestaRequerimiento(
        grupo: GrupoHallazgos(activo: TipoActivoMaquinaria.maquina, serie: 'AQ2', hallazgos: nuevos2),
        otExistente: _otExistente(const OrigenInspeccion(activoTipo: 'maquina', serie: 'AQ2')),
      );

      // Act
      await _generar(tickets2, maquinaria2, m2, propuesta2, elegidos: nuevos2);

      // Assert
      expect(maquinaria2.registrados, hasLength(1));
      expect(maquinaria2.registrados.single.requerimiento.creada, isFalse);
      expect(maquinaria2.registrados.single.requerimiento.itemIds, ['hid_mangueras']);
    });

    test('Generar: falla al crear y no registra', () async {
      // Arrange
      final tickets = _FakeTickets()
        ..respuestaCrear = const Left(ServerFailure('Error al crear la OT'));
      final maquinaria = _FakeMaquinaria();
      final hallazgos = [_hallazgo('hid_fugas_aceite', evidencias: ['https://x/o/foto1.jpg'])];
      final m = _movConHallazgos(hallazgos);

      // Act
      final resultado = await _generar(tickets, maquinaria, m, _propuestaNueva(hallazgos), elegidos: hallazgos);

      // Assert
      expect(resultado.isLeft(), isTrue);
      expect(maquinaria.registrados, isEmpty);
    });
  });
}

// ------------------------------------------------------------------ Fakes

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Responde fijo y guarda lo que recibe. Lo demás cae en noSuchMethod.
class _FakeTickets extends _F implements ITicketRepository {
  Either<Failure, TicketEntity?> respuestaBuscarOt = const Right(null);
  Either<Failure, TicketEntity>? respuestaCrear;
  final List<TicketEntity> creados = [];
  final List<_LlamadaOrigen> origenes = [];

  @override
  Future<Either<Failure, TicketEntity?>> buscarOtAbiertaPorSerie(String serie) async => respuestaBuscarOt;

  @override
  Future<Either<Failure, TicketEntity>> crearTicket(TicketEntity ticket) async {
    creados.add(ticket);
    return respuestaCrear ?? Right(ticket.copyWith(id: 'OT-00001'));
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarTicket(TicketEntity ticket) async => Right(ticket);

  @override
  Future<Either<Failure, void>> actualizarOrigenInspeccion(
    String ticketId,
    OrigenInspeccion origen,
    EventoAuditoriaEntity evento, {
    List<String> fotosUrls = const [],
    List<String> videosUrls = const [],
  }) async {
    origenes.add(_LlamadaOrigen(ticketId, origen, evento, fotosUrls, videosUrls));
    return const Right(null);
  }
}

/// Responde fijo y guarda las subidas y los registros del movimiento.
class _FakeMaquinaria extends _F implements IMaquinariaRepository {
  final List<_Subida> subidas = [];
  final List<_Registro> registrados = [];

  @override
  Future<Either<Failure, String>> subirArchivo(
    ArchivoAdjunto archivo, {
    required String movimientoId,
    required String carpeta,
  }) async {
    subidas.add(_Subida(movimientoId, carpeta));
    return Right('https://x/o/${archivo.nombre}');
  }

  @override
  Future<Either<Failure, void>> registrarRequerimientoGenerado(
    String movimientoId,
    RequerimientoGenerado r,
  ) async {
    registrados.add(_Registro(movimientoId, r));
    return const Right(null);
  }
}

class _FakeCatalogo extends _F implements ICatalogoActivosMantenimientoRepository {
  @override
  Future<Either<Failure, Map<String, List<String>>>> obtener() async =>
      const Right(<String, List<String>>{});
}

class _LlamadaOrigen {
  final String ticketId;
  final OrigenInspeccion origen;
  final EventoAuditoriaEntity evento;
  final List<String> fotosUrls;
  final List<String> videosUrls;

  const _LlamadaOrigen(this.ticketId, this.origen, this.evento, this.fotosUrls, this.videosUrls);
}

class _Subida {
  final String movimientoId;
  final String carpeta;

  const _Subida(this.movimientoId, this.carpeta);
}

class _Registro {
  final String movimientoId;
  final RequerimientoGenerado requerimiento;

  const _Registro(this.movimientoId, this.requerimiento);
}

// ------------------------------------------------------------------ Helpers

T _derecha<T>(Either<Failure, T> resultado) =>
    resultado.fold((f) => fail('Se esperaba Right y llegó $f'), (valor) => valor);

Failure _izquierda<T>(Either<Failure, T> resultado) =>
    resultado.fold((f) => f, (_) => fail('Se esperaba Left y llegó Right'));

/// Ejecuta el caso de uso real con datos fijos (ahora = 2 de enero de 2026).
Future<Either<Failure, RequerimientoGenerado>> _generar(
  _FakeTickets tickets,
  _FakeMaquinaria maquinaria,
  MovimientoMaquinaria m,
  PropuestaRequerimiento p, {
  required List<HallazgoInspeccion> elegidos,
  String detalle = 'Fuga de aceite en la bomba hidráulica',
  List<ArchivoAdjunto> extra = const [],
}) {
  final uc = GenerarRequerimientoUseCase(
    tickets: tickets,
    maquinaria: maquinaria,
    crear: CrearMantenimientoInternoUseCase(tickets),
    adjuntar: AdjuntarEvidenciasMantenimientoUseCase(tickets),
    catalogo: _FakeCatalogo(),
  );
  return uc(
    m,
    p,
    elegidos: elegidos,
    detalle: detalle,
    evidenciasExtra: extra,
    usuarioNombre: 'Supervisor Caracol',
    rol: RolUsuario.supervisor,
    ahora: DateTime(2026, 1, 2, 9),
  );
}

/// Movimiento de la máquina AQ2 con horómetro y foto, y los hallazgos en su checklist.
MovimientoMaquinaria _movConHallazgos(List<HallazgoInspeccion> hallazgos) => MovimientoMaquinaria(
      id: 'mov-1',
      codigo: 'MOV-00012',
      tipo: TipoMovimiento.salida,
      fecha: DateTime(2026, 1, 1, 8, 30),
      activos: const ActivosViaje(serieMaquina: 'AQ2'),
      horometro: 120.5,
      urlFotoHorometro: 'https://x/o/horometro.jpg',
      camaronera: 'EXPALSA',
      reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Operador', rol: 'operador'),
      recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Supervisor', rol: 'supervisor'),
      secciones: [
        SeccionInspeccion(
          seccion: SeccionChecklist.hidraulico,
          items: [
            for (final h in hallazgos)
              ItemInspeccion(
                itemId: h.itemId,
                nombre: h.nombre,
                estado: h.estado,
                evidenciasUrls: h.evidenciasUrls,
              ),
          ],
        ),
      ],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: DateTime(2026, 1, 1, 8, 30),
    );

HallazgoInspeccion _hallazgo(String itemId, {List<String> evidencias = const []}) => HallazgoInspeccion(
      activo: TipoActivoMaquinaria.maquina,
      serie: 'AQ2',
      seccion: SeccionChecklist.hidraulico,
      itemId: itemId,
      nombre: 'Ítem $itemId',
      estado: EstadoItem.malEstadoOperativo,
      evidenciasUrls: evidencias,
    );

PropuestaRequerimiento _propuestaNueva(List<HallazgoInspeccion> hallazgos) => PropuestaRequerimiento(
      grupo: GrupoHallazgos(activo: TipoActivoMaquinaria.maquina, serie: 'AQ2', hallazgos: hallazgos),
    );

ComponenteInspeccion _componenteReportado(String itemId) => ComponenteInspeccion(
      movimientoId: 'mov-0',
      movimientoCodigo: 'MOV-00011',
      itemId: itemId,
      nombre: 'Ítem $itemId',
      seccion: 'Sistema hidráulico',
      estado: 'malEstadoOperativo',
    );

/// OT abierta de la máquina AQ2 (id OT-00007) con el origen de inspección dado.
TicketEntity _otExistente(OrigenInspeccion origen) {
  final base = FormularioMantenimientoService.construirTicket(
    const DatosMantenimientoInterno(
      tipoActivo: TipoActivoMantenimiento.cosechadora,
      serieOPlaca: 'AQ2',
      horometro: 100,
      tieneFotoLectura: true,
      detalle: 'Falla anterior en el sistema hidráulico',
      cantidadFotos: 1,
    ),
    usuarioNombre: 'Supervisor Caracol',
    rol: RolUsuario.supervisor,
    ahora: DateTime(2026, 1, 1, 8),
  );
  return base.copyWith(
    id: 'OT-00007',
    mantenimientoInterno: base.mantenimientoInterno!.copyWith(origenInspeccion: origen),
  );
}

ArchivoAdjunto _archivo(String nombre, String tipoContenido) => ArchivoAdjunto(
      bytes: Uint8List.fromList([1, 2, 3]),
      nombre: nombre,
      tipoContenido: tipoContenido,
    );
