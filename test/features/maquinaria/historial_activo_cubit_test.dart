// test/features/maquinaria/historial_activo_cubit_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_movimientos_activo_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/historial_activo_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';

/// Movimiento de la máquina AQ6 con valores fijos; cada test pasa lo que importa.
MovimientoMaquinaria _mov({
  required String id,
  required DateTime fecha,
  String codigo = 'MOV-00001',
  TipoMovimiento tipo = TipoMovimiento.salida,
  ActivosViaje activos = const ActivosViaje(serieMaquina: 'AQ6'),
}) =>
    MovimientoMaquinaria(
      id: id,
      codigo: codigo,
      tipo: tipo,
      fecha: fecha,
      activos: activos,
      camaronera: 'EXPALSA',
      reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor'),
      recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador'),
      secciones: const [],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: fecha,
    );

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeListarMovimientos extends _F implements ListarMovimientosActivoUseCase {
  Either<Failure, List<MovimientoMaquinaria>> resultado = const Right([]);
  final List<String> seriesPedidas = [];

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> call(String serie) async {
    seriesPedidas.add(serie);
    return resultado;
  }
}

void main() {
  group('cargar', () {
    test('cargar: arma las filas', () async {
      // Arrange: movimientos de AQ6 desordenados a propósito.
      final listar = _FakeListarMovimientos();
      listar.resultado = Right([
        _mov(id: 'antiguo', codigo: 'MOV-00001', fecha: DateTime(2026, 1, 1, 8, 30)),
        _mov(id: 'reciente', codigo: 'MOV-00003', fecha: DateTime(2026, 1, 3, 8, 30)),
        _mov(id: 'medio', codigo: 'MOV-00002', fecha: DateTime(2026, 1, 2, 8, 30)),
      ]);
      final cubit = HistorialActivoCubit(listarMovimientos: listar, serie: 'AQ6');

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.carga, Carga.lista);
      expect(
        cubit.state.filas.map((fila) => fila.movimientoId).toList(),
        ['reciente', 'medio', 'antiguo'],
      );
    });

    test('cargar: falla', () async {
      // Arrange
      final listar = _FakeListarMovimientos();
      listar.resultado = const Left(ServerFailure('No se pudo leer el historial.'));
      final cubit = HistorialActivoCubit(listarMovimientos: listar, serie: 'AQ6');

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.carga, Carga.error);
      expect(cubit.state.mensajeError, 'No se pudo leer el historial.');
    });

    test('cargar: sin movimientos', () async {
      // Arrange: el fake responde Right([]) por defecto.
      final listar = _FakeListarMovimientos();
      final cubit = HistorialActivoCubit(listarMovimientos: listar, serie: 'AQ6');

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.carga, Carga.lista);
      expect(cubit.state.filas, isEmpty);
    });

    test('cargar: manda la serie recortada', () async {
      // Arrange
      final listar = _FakeListarMovimientos();
      final cubit = HistorialActivoCubit(listarMovimientos: listar, serie: ' AQ6 ');

      // Act
      await cubit.cargar();

      // Assert
      expect(listar.seriesPedidas, ['AQ6']);
    });
  });
}
