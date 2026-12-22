// test/features/tickets/evaluacion_cubit_baja_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/catalogo/domain/entities/actividad_catalogo_entity.dart';
import 'package:aquaspot_postventa/features/catalogo/domain/usecases/catalogo_usecases.dart';
import 'package:aquaspot_postventa/features/inventario/domain/entities/item_inventario_entity.dart';
import 'package:aquaspot_postventa/features/inventario/domain/usecases/obtener_stock_inventario_usecase.dart';
import 'package:aquaspot_postventa/features/plan_preventivo/domain/entities/actividad_preventiva_entity.dart';
import 'package:aquaspot_postventa/features/plan_preventivo/domain/usecases/plan_preventivo_usecases.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/borrador_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/formulario_mantenimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/anular_requerimiento_inspeccion_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/borrador_usecases.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/dar_de_baja_componente_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/guardar_evaluacion_mantenimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_archivo_adjunto_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/evaluacion_mantenimiento_cubit.dart';

void main() {
  group('darDeBaja', () {
    test('darDeBaja: éxito actualiza el origen', () async {
      // Arrange
      final origenConBaja = _origen(bajaPrimero: _baja(MotivoBajaComponente.falsaAlarma));
      final cubit = await _cubitCargado(
        _ticketInspeccion(estado: EstadoTicket.recepcionFisica, origen: _origen()),
        darDeBaja: _FakeDarDeBaja(Right(origenConBaja)),
      );

      // Act
      await cubit.darDeBaja(
        itemId: 'hid_fugas_aceite',
        movimientoId: 'mov-1',
        motivo: MotivoBajaComponente.falsaAlarma,
        usuarioNombre: 'Supervisor Caracol',
        rol: RolUsuario.supervisor,
      );

      // Assert
      expect(cubit.state.ticket?.mantenimientoInterno?.origenInspeccion, origenConBaja);
      expect(cubit.state.mensajeBaja, 'Componente dado de baja');
    });

    test('darDeBaja: falla deja el mensaje', () async {
      // Arrange
      final origen = _origen();
      final cubit = await _cubitCargado(
        _ticketInspeccion(estado: EstadoTicket.recepcionFisica, origen: origen),
        darDeBaja: _FakeDarDeBaja(const Left(ValidationFailure('x'))),
      );

      // Act
      await cubit.darDeBaja(
        itemId: 'hid_fugas_aceite',
        movimientoId: 'mov-1',
        motivo: MotivoBajaComponente.falsaAlarma,
        usuarioNombre: 'Supervisor Caracol',
        rol: RolUsuario.supervisor,
      );

      // Assert
      expect(cubit.state.mensajeBaja, 'x');
      expect(cubit.state.ticket?.mantenimientoInterno?.origenInspeccion, origen);
    });
  });

  group('anularRequerimiento', () {
    test('anularRequerimiento: éxito marca anulado', () async {
      // Arrange
      final ticket = _ticketInspeccion(estado: EstadoTicket.recepcionFisica, origen: _origen());
      final cubit = await _cubitCargado(
        ticket,
        anular: _FakeAnular(Right(ticket.copyWith(estadoActual: EstadoTicket.anulado))),
      );

      // Act
      await cubit.anularRequerimiento(
        motivo: MotivoBajaComponente.duplicado,
        usuarioNombre: 'Supervisor Caracol',
        rol: RolUsuario.supervisor,
      );

      // Assert
      expect(cubit.state.anulado, isTrue);
    });

    test('anularRequerimiento: sin caso de uso inyectado', () async {
      // Arrange
      final cubit = await _cubitCargado(
        _ticketInspeccion(estado: EstadoTicket.recepcionFisica, origen: _origen()),
      );

      // Act
      await cubit.anularRequerimiento(
        motivo: MotivoBajaComponente.duplicado,
        usuarioNombre: 'Supervisor Caracol',
        rol: RolUsuario.supervisor,
      );

      // Assert
      expect(cubit.state.mensajeBaja, 'No disponible');
      expect(cubit.state.anulado, isFalse);
    });
  });
}

// ------------------------------------------------------------------ Fakes

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Responde fijo la baja del componente.
class _FakeDarDeBaja extends _F implements DarDeBajaComponenteUseCase {
  final Either<Failure, OrigenInspeccion> respuesta;

  _FakeDarDeBaja(this.respuesta);

  @override
  Future<Either<Failure, OrigenInspeccion>> call(
    TicketEntity ticket, {
    required String itemId,
    required String movimientoId,
    required MotivoBajaComponente motivo,
    String nota = '',
    required String usuarioNombre,
    required RolUsuario rol,
    DateTime? ahora,
  }) async =>
      respuesta;
}

/// Responde fijo la anulación del requerimiento.
class _FakeAnular extends _F implements AnularRequerimientoInspeccionUseCase {
  final Either<Failure, TicketEntity> respuesta;

  _FakeAnular(this.respuesta);

  @override
  Future<Either<Failure, TicketEntity>> call(
    TicketEntity ticket, {
    required MotivoBajaComponente motivo,
    String nota = '',
    required String usuarioNombre,
    required RolUsuario rol,
    DateTime? ahora,
  }) async =>
      respuesta;
}

/// Sin borradores guardados.
class _BorradoresVacios extends _F implements IBorradorRepository {
  @override
  Future<BorradorLocal?> obtener(String clave) async => null;
}

class _Actividades extends _F implements ObtenerActividadesPorEquipoUseCase {
  @override
  Future<Either<Failure, List<ActividadCatalogoEntity>>> call(String equipo) async => const Right([]);
}

class _Inventario extends _F implements ObtenerStockInventarioUseCase {
  @override
  Future<Either<Failure, List<ItemInventarioEntity>>> call() async => const Right([]);
}

class _Preventivo extends _F implements ObtenerPlanPreventivoUseCase {
  @override
  Future<Either<Failure, List<ActividadPreventivaEntity>>> call(TipoActivoMantenimiento tipo) async =>
      const Right([]);
}

class _SubirArchivo extends _F implements SubirArchivoAdjuntoUseCase {}

class _GuardarEvaluacion extends _F implements GuardarEvaluacionMantenimientoUseCase {}

// ------------------------------------------------------------------ Helpers

/// Cubit de la Evaluación Técnica con la OT cargada y los casos de uso de baja dados.
Future<EvaluacionMantenimientoCubit> _cubitCargado(
  TicketEntity ticket, {
  DarDeBajaComponenteUseCase? darDeBaja,
  AnularRequerimientoInspeccionUseCase? anular,
}) async {
  final borradores = _BorradoresVacios();
  final cubit = EvaluacionMantenimientoCubit(
    obtenerActividades: _Actividades(),
    obtenerInventario: _Inventario(),
    subirArchivo: _SubirArchivo(),
    guardarEvaluacion: _GuardarEvaluacion(),
    obtenerPlanPreventivo: _Preventivo(),
    guardarBorrador: GuardarBorradorUseCase(borradores),
    obtenerBorrador: ObtenerBorradorUseCase(borradores),
    eliminarBorrador: EliminarBorradorUseCase(borradores),
    darDeBajaComponente: darDeBaja,
    anularRequerimiento: anular,
  );
  addTearDown(cubit.close);
  await cubit.cargar(ticket);
  return cubit;
}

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
