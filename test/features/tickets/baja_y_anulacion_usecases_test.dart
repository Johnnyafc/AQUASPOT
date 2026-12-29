// test/features/tickets/baja_y_anulacion_usecases_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/formulario_mantenimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/anular_requerimiento_inspeccion_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/dar_de_baja_componente_usecase.dart';

void main() {
  group('DarDeBajaComponente', () {
    test('DarDeBajaComponente: da de baja un componente', () async {
      // Arrange
      final repo = _FakeTickets();
      final ticket = _ticketInspeccion(estado: EstadoTicket.recepcionFisica, origen: _origen());

      // Act
      final resultado = await _darDeBaja(repo, ticket);

      // Assert
      expect(resultado.isRight(), isTrue);
      expect(repo.origenes, hasLength(1));
      final llamada = repo.origenes.single;
      final baja = llamada.origen.componentes.firstWhere((c) => c.itemId == 'hid_fugas_aceite').baja;
      expect(baja?.motivo, MotivoBajaComponente.falsaAlarma);
      expect(llamada.evento.accion, startsWith('BAJA DE COMPONENTE'));
    });

    test('DarDeBajaComponente: la OT no nace de una inspección', () async {
      // Arrange
      final repo = _FakeTickets();
      final ticket = _ticketInspeccion(estado: EstadoTicket.recepcionFisica);

      // Act
      final resultado = await _darDeBaja(repo, ticket);

      // Assert
      expect(
        _izquierda(resultado),
        equals(const ValidationFailure('Este requerimiento no nace de una inspección.')),
      );
    });

    test('DarDeBajaComponente: ya evaluada', () async {
      // Arrange
      final repo = _FakeTickets();
      final ticket = _ticketInspeccion(estado: EstadoTicket.procesoTrabajo, origen: _origen());

      // Act
      final resultado = await _darDeBaja(repo, ticket);

      // Assert
      expect(
        _izquierda(resultado),
        equals(const ValidationFailure('Solo se puede dar de baja antes de confirmar la evaluación.')),
      );
    });

    test("DarDeBajaComponente: 'otro' sin nota", () async {
      // Arrange
      final repo = _FakeTickets();
      final ticket = _ticketInspeccion(estado: EstadoTicket.recepcionFisica, origen: _origen());

      // Act
      final resultado = await _darDeBaja(repo, ticket, motivo: MotivoBajaComponente.otro, nota: '  ');

      // Assert
      expect(_izquierda(resultado), equals(const ValidationFailure('Escribe el motivo de la baja.')));
    });

    test('DarDeBajaComponente: componente ya dado de baja', () async {
      // Arrange
      final repo = _FakeTickets();
      final origen = _origen(bajaPrimero: _baja(MotivoBajaComponente.duplicado));
      final ticket = _ticketInspeccion(estado: EstadoTicket.recepcionFisica, origen: origen);

      // Act
      final resultado = await _darDeBaja(repo, ticket);

      // Assert
      expect(_izquierda(resultado), equals(const ValidationFailure('El componente ya no está vigente.')));
      expect(repo.origenes, isEmpty);
    });

    test('DarDeBajaComponente: falla el repositorio', () async {
      // Arrange
      final repo = _FakeTickets()..respuestaOrigen = const Left(ServerFailure('Sin conexión con Firestore'));
      final ticket = _ticketInspeccion(estado: EstadoTicket.recepcionFisica, origen: _origen());

      // Act
      final resultado = await _darDeBaja(repo, ticket);

      // Assert
      expect(resultado.isLeft(), isTrue);
      expect(_izquierda(resultado), equals(const ServerFailure('Sin conexión con Firestore')));
    });
  });

  group('AnularRequerimientoInspeccion', () {
    test('AnularRequerimientoInspeccion: anula la OT', () async {
      // Arrange
      final repo = _FakeTickets();
      final ticket = _ticketInspeccion(estado: EstadoTicket.recepcionFisica, origen: _origen());

      // Act
      final resultado = await _anular(repo, ticket, motivo: MotivoBajaComponente.duplicado);

      // Assert
      final anulado = _derecha(resultado);
      expect(anulado.estadoActual, EstadoTicket.anulado);
      expect(anulado.historialEventos.last.accion, startsWith('ANULACIÓN DE REQUERIMIENTO DE INSPECCIÓN'));
      expect(anulado.historialEventos.last.accion, contains('Motivo: Duplicado'));
    });

    test('AnularRequerimientoInspeccion: sin origen', () async {
      // Arrange
      final repo = _FakeTickets();
      final ticket = _ticketInspeccion(estado: EstadoTicket.recepcionFisica);

      // Act
      final resultado = await _anular(repo, ticket);

      // Assert
      expect(
        _izquierda(resultado),
        equals(const ValidationFailure('Este requerimiento no nace de una inspección.')),
      );
    });

    test('AnularRequerimientoInspeccion: ya evaluada', () async {
      // Arrange
      final repo = _FakeTickets();
      final ticket = _ticketInspeccion(estado: EstadoTicket.compras, origen: _origen());

      // Act
      final resultado = await _anular(repo, ticket);

      // Assert
      expect(
        _izquierda(resultado),
        equals(const ValidationFailure('Solo se puede anular antes de confirmar la evaluación.')),
      );
    });

    test("AnularRequerimientoInspeccion: 'otro' sin nota", () async {
      // Arrange
      final repo = _FakeTickets();
      final ticket = _ticketInspeccion(estado: EstadoTicket.recepcionFisica, origen: _origen());

      // Act
      final resultado = await _anular(repo, ticket, motivo: MotivoBajaComponente.otro, nota: '');

      // Assert
      expect(_izquierda(resultado), equals(const ValidationFailure('Escribe el motivo de la anulación.')));
    });
  });
}

// ------------------------------------------------------------------ Fakes

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Guarda las escrituras del origen y responde fijo. Lo demás cae en noSuchMethod.
class _FakeTickets extends _F implements ITicketRepository {
  Either<Failure, void> respuestaOrigen = const Right(null);
  final List<_LlamadaOrigen> origenes = [];

  @override
  Future<Either<Failure, void>> actualizarOrigenInspeccion(
    String ticketId,
    OrigenInspeccion origen,
    EventoAuditoriaEntity evento, {
    List<String> fotosUrls = const [],
    List<String> videosUrls = const [],
  }) async {
    origenes.add(_LlamadaOrigen(origen, evento));
    return respuestaOrigen;
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarTicket(TicketEntity ticket) async => Right(ticket);
}

class _LlamadaOrigen {
  final OrigenInspeccion origen;
  final EventoAuditoriaEntity evento;

  const _LlamadaOrigen(this.origen, this.evento);
}

// ------------------------------------------------------------------ Helpers

Future<Either<Failure, OrigenInspeccion>> _darDeBaja(
  _FakeTickets repo,
  TicketEntity ticket, {
  MotivoBajaComponente motivo = MotivoBajaComponente.falsaAlarma,
  String nota = '',
}) =>
    DarDeBajaComponenteUseCase(repo)(
      ticket,
      itemId: 'hid_fugas_aceite',
      movimientoId: 'mov-1',
      motivo: motivo,
      nota: nota,
      usuarioNombre: 'Supervisor Caracol',
      rol: RolUsuario.supervisor,
      ahora: DateTime(2026, 1, 1),
    );

Future<Either<Failure, TicketEntity>> _anular(
  _FakeTickets repo,
  TicketEntity ticket, {
  MotivoBajaComponente motivo = MotivoBajaComponente.falsaAlarma,
  String nota = '',
}) =>
    AnularRequerimientoInspeccionUseCase(repo)(
      ticket,
      motivo: motivo,
      nota: nota,
      usuarioNombre: 'Supervisor Caracol',
      rol: RolUsuario.supervisor,
      ahora: DateTime(2026, 1, 1),
    );

T _derecha<T>(Either<Failure, T> resultado) =>
    resultado.fold((f) => fail('Se esperaba Right y llegó $f'), (valor) => valor);

Failure _izquierda<T>(Either<Failure, T> resultado) =>
    resultado.fold((f) => f, (_) => fail('Se esperaba Left y llegó Right'));

/// Origen con dos componentes vigentes; [bajaPrimero] da de baja el primero.
OrigenInspeccion _origen({BajaComponente? bajaPrimero}) => OrigenInspeccion(
      activoTipo: 'maquina',
      serie: 'AQ2',
      componentes: [
        ComponenteInspeccion(
          movimientoId: 'mov-1',
          movimientoCodigo: 'MOV-00012',
          itemId: 'hid_fugas_aceite',
          nombre: 'Fugas de aceite',
          seccion: 'Sistema hidráulico',
          estado: 'malEstadoOperativo',
          baja: bajaPrimero,
        ),
        const ComponenteInspeccion(
          movimientoId: 'mov-1',
          movimientoCodigo: 'MOV-00012',
          itemId: 'hid_mangueras',
          nombre: 'Mangueras',
          seccion: 'Sistema hidráulico',
          estado: 'noOperativo',
        ),
      ],
    );

BajaComponente _baja(MotivoBajaComponente motivo) => BajaComponente(
      motivo: motivo,
      nota: '',
      porNombre: 'Supervisor Caracol',
      fecha: DateTime(2026, 1, 2),
    );

/// OT de mantenimiento interno (máquina AQ2) en [estado], con el origen de inspección dado.
TicketEntity _ticketInspeccion({required EstadoTicket estado, OrigenInspeccion? origen}) {
  final base = FormularioMantenimientoService.construirTicket(
    const DatosMantenimientoInterno(
      tipoActivo: TipoActivoMantenimiento.cosechadora,
      serieOPlaca: 'AQ2',
      horometro: 100,
      tieneFotoLectura: true,
      detalle: 'Falla en el sistema hidráulico',
      cantidadFotos: 1,
    ),
    usuarioNombre: 'Supervisor Caracol',
    rol: RolUsuario.supervisor,
    ahora: DateTime(2026, 1, 1, 8),
  );
  return base.copyWith(
    id: 'OT-00007',
    estadoActual: estado,
    mantenimientoInterno: origen == null
        ? base.mantenimientoInterno
        : base.mantenimientoInterno?.copyWith(origenInspeccion: origen),
  );
}
