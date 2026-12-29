// test/features/maquinaria/confirmar_recepcion_cubit_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/confirmar_recepcion_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_recepciones_pendientes_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/confirmar_recepcion_cubit.dart';

final DateTime _fecha = DateTime(2026, 11, 26, 8, 30);

const PersonaMovimiento _usuario =
    PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'operador');
const PersonaMovimiento _reporta =
    PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'tecnico');

MovimientoMaquinaria _movimiento(String id, String codigo) => MovimientoMaquinaria(
      id: id,
      codigo: codigo,
      tipo: TipoMovimiento.salida,
      fecha: _fecha,
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
      horometro: 2631,
      camaronera: 'Camaronera Norte',
      reporta: _reporta,
      recibe: _usuario,
      secciones: const [],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: _fecha,
    );

void main() {
  group('ConfirmarRecepcionCubit', () {
    test('cargar: trae pendientes', () async {
      // Arrange
      final primero = _movimiento('mov-1', 'SAL-00001');
      final segundo = _movimiento('mov-2', 'SAL-00002');
      final listar = _FakeListar();
      listar.resultado = Right([primero, segundo]);
      final cubit = ConfirmarRecepcionCubit(
        listar: listar,
        confirmar: _FakeConfirmar(),
        usuario: _usuario,
      );

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.pendientes, [primero, segundo]);
    });

    test('confirmar: éxito', () async {
      // Arrange
      final listar = _FakeListar();
      listar.resultado = Right([
        _movimiento('mov-1', 'SAL-00001'),
        _movimiento('mov-2', 'SAL-00002'),
      ]);
      final cubit = ConfirmarRecepcionCubit(
        listar: listar,
        confirmar: _FakeConfirmar(),
        usuario: _usuario,
      );
      await cubit.cargar();

      // Act
      await cubit.confirmar('mov-1');

      // Assert
      expect(cubit.state.pendientes.map((m) => m.id), isNot(contains('mov-1')));
    });

    test('confirmar: falla', () async {
      // Arrange
      final listar = _FakeListar();
      listar.resultado = Right([_movimiento('mov-1', 'SAL-00001')]);
      final confirmar = _FakeConfirmar();
      confirmar.resultado = Left(ServerFailure('No se pudo confirmar la recepción'));
      final cubit = ConfirmarRecepcionCubit(
        listar: listar,
        confirmar: confirmar,
        usuario: _usuario,
      );
      await cubit.cargar();

      // Act
      await cubit.confirmar('mov-1');

      // Assert
      expect(cubit.state.pendientes.map((m) => m.id), contains('mov-1'));
      expect(cubit.state.mensaje, 'No se pudo confirmar la recepción');
    });
  });
}

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeListar extends _F implements ListarRecepcionesPendientesUseCase {
  Either<Failure, List<MovimientoMaquinaria>> resultado = Right(<MovimientoMaquinaria>[]);

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> call(String uid, {bool todas = false}) async => resultado;
}

class _FakeConfirmar extends _F implements ConfirmarRecepcionUseCase {
  Either<Failure, void> resultado = Right(null);
  String? ultimoMovimientoId;

  @override
  Future<Either<Failure, void>> call({
    required String movimientoId,
    required PersonaMovimiento por,
    PersonaMovimiento? enNombreDe,
  }) async {
    ultimoMovimientoId = movimientoId;
    return resultado;
  }
}
