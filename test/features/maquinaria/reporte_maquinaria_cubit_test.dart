// test/features/maquinaria/reporte_maquinaria_cubit_test.dart
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tabla_reporte.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_movimientos_entre_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/reporte_maquinaria_cubit.dart';

/// Hoy de la prueba: el rango por defecto va del 1 al 18 de marzo de 2026.
final DateTime _ahora = DateTime(2026, 3, 18);

final Uint8List _bytesFijos = Uint8List.fromList([1, 2, 3]);

/// Movimiento de la máquina AQ6 con el código y la fecha dados.
MovimientoMaquinaria _mov({required String codigo, required DateTime fecha}) =>
    MovimientoMaquinaria(
      id: 'id-$codigo',
      codigo: codigo,
      tipo: TipoMovimiento.salida,
      fecha: fecha,
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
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

class _FakeListarEntre extends _F implements ListarMovimientosEntreUseCase {
  Either<Failure, List<MovimientoMaquinaria>> resultado = const Right([]);

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> call(
    DateTime desde,
    DateTime hasta,
  ) async =>
      resultado;
}

/// Generador falso: anota lo que recibe y devuelve bytes fijos, o lanza si [lanza] está puesto.
class _GeneradorFalso {
  int llamadas = 0;
  TablaReporte? resumen;
  TablaReporte? detalle;
  Object? lanza;

  Uint8List generar(TablaReporte resumen, TablaReporte detalle) {
    llamadas++;
    this.resumen = resumen;
    this.detalle = detalle;
    final error = lanza;
    if (error != null) {
      throw error;
    }
    return _bytesFijos;
  }
}

ReporteMaquinariaCubit _nuevoCubit(_FakeListarEntre listar, _GeneradorFalso generador) =>
    ReporteMaquinariaCubit(
      listarMovimientos: listar,
      ahora: () => _ahora,
      generarExcel: generador.generar,
    );

void main() {
  group('estado inicial', () {
    test('estado inicial: fechas por defecto', () {
      // Arrange
      final cubit = ReporteMaquinariaCubit(
        listarMovimientos: _FakeListarEntre(),
        ahora: () => DateTime(2026, 3, 18),
      );

      // Assert
      expect(cubit.state.desde, DateTime(2026, 3, 1));
      expect(cubit.state.hasta, DateTime(2026, 3, 18));
    });
  });

  group('cambiarDesde y cambiarHasta', () {
    test('cambiarDesde y cambiarHasta: guardan las fechas', () {
      // Arrange
      final cubit = _nuevoCubit(_FakeListarEntre(), _GeneradorFalso());

      // Act
      cubit.cambiarDesde(DateTime(2026, 2, 1));
      cubit.cambiarHasta(DateTime(2026, 2, 28));

      // Assert
      expect(cubit.state.desde, DateTime(2026, 2, 1));
      expect(cubit.state.hasta, DateTime(2026, 2, 28));
    });
  });

  group('generar', () {
    test('generar: sin movimientos', () async {
      // Arrange: el fake responde Right([]) por defecto.
      final cubit = _nuevoCubit(_FakeListarEntre(), _GeneradorFalso());

      // Act
      await cubit.generar();

      // Assert
      expect(cubit.state.mensaje, 'No hay movimientos en ese rango.');
      expect(cubit.state.archivo, isNull);
    });

    test('generar: éxito deja el archivo', () async {
      // Arrange
      final listar = _FakeListarEntre();
      listar.resultado = Right([
        _mov(codigo: 'MOV-00001', fecha: DateTime(2026, 3, 5, 8, 30)),
        _mov(codigo: 'MOV-00002', fecha: DateTime(2026, 3, 18, 15, 0)),
      ]);
      final cubit = _nuevoCubit(listar, _GeneradorFalso());

      // Act
      await cubit.generar();

      // Assert
      expect(cubit.state.archivo?.nombre, 'Reporte_Maquinaria_2026-03-01_al_2026-03-18.xlsx');
      expect(cubit.state.archivo?.bytes, _bytesFijos);
      expect(cubit.state.mensaje, '');
    });

    test('generar: descarta movimientos fuera del rango', () async {
      // Arrange: uno dentro del rango y uno el 27 de febrero, antes de "desde".
      final listar = _FakeListarEntre();
      listar.resultado = Right([
        _mov(codigo: 'MOV-00001', fecha: DateTime(2026, 3, 5, 8, 30)),
        _mov(codigo: 'MOV-00002', fecha: DateTime(2026, 2, 27, 8, 30)),
      ]);
      final generador = _GeneradorFalso();
      final cubit = _nuevoCubit(listar, generador);

      // Act
      await cubit.generar();

      // Assert
      expect(generador.resumen?.filas.map((fila) => fila.first).toList(), ['MOV-00001']);
    });

    test('generar: falla del caso de uso', () async {
      // Arrange
      final listar = _FakeListarEntre();
      listar.resultado = const Left(ValidationFailure('x'));
      final cubit = _nuevoCubit(listar, _GeneradorFalso());

      // Act
      await cubit.generar();

      // Assert
      expect(cubit.state.mensaje, 'x');
      expect(cubit.state.generando, isFalse);
    });

    test('generar: excepción del generador', () async {
      // Arrange: hay un movimiento en el rango, si no el generador nunca se llama.
      final listar = _FakeListarEntre();
      listar.resultado = Right([_mov(codigo: 'MOV-00001', fecha: DateTime(2026, 3, 5, 8, 30))]);
      final generador = _GeneradorFalso();
      generador.lanza = StateError('fallo del libro');
      final cubit = _nuevoCubit(listar, generador);

      // Act
      await cubit.generar();

      // Assert
      expect(cubit.state.mensaje, startsWith('No se pudo generar el Excel'));
      expect(cubit.state.generando, isFalse);
    });
  });

  group('consumirArchivo', () {
    test('consumirArchivo: limpia el archivo', () async {
      // Arrange
      final listar = _FakeListarEntre();
      listar.resultado = Right([_mov(codigo: 'MOV-00001', fecha: DateTime(2026, 3, 5, 8, 30))]);
      final cubit = _nuevoCubit(listar, _GeneradorFalso());
      await cubit.generar();
      expect(cubit.state.archivo, isNotNull);

      // Act
      cubit.consumirArchivo();

      // Assert
      expect(cubit.state.archivo, isNull);
    });
  });
}
