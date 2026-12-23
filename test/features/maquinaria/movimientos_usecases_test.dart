// test/features/maquinaria/movimientos_usecases_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/repositories/maquinaria_repository.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_movimientos_activo_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_movimientos_entre_usecase.dart';

void main() {
  group('ListarMovimientosActivoUseCase', () {
    group('call', () {
      test('call: pasa la serie al repositorio', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        final movimiento = _movimiento();
        repo.respuestaActivo = Right([movimiento]);

        // Act
        final resultado = await ListarMovimientosActivoUseCase(repo)('AQ6');

        // Assert
        expect(repo.serieConsultada, 'AQ6');
        expect(
          resultado.fold((_) => <MovimientoMaquinaria>[], (lista) => lista),
          [movimiento],
        );
      });

      test('call: serie vacía', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();

        // Act
        final resultado = await ListarMovimientosActivoUseCase(repo)('  ');

        // Assert
        expect(resultado, const Left(ValidationFailure('La serie es obligatoria.')));
        expect(repo.llamadasActivo, 0);
      });
    });
  });

  group('ListarMovimientosEntreUseCase', () {
    group('call', () {
      test('call: fechas invertidas', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();

        // Act
        final resultado = await ListarMovimientosEntreUseCase(repo)(
          DateTime(2026, 2, 10),
          DateTime(2026, 2, 1),
        );

        // Assert
        expect(
          resultado,
          const Left(ValidationFailure('La fecha inicial no puede ser mayor que la final.')),
        );
      });

      test('call: rango mayor a un año', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        final desde = DateTime(2026, 1, 1);
        final hasta = desde.add(const Duration(days: 400));

        // Act
        final resultado = await ListarMovimientosEntreUseCase(repo)(desde, hasta);

        // Assert
        expect(resultado, const Left(ValidationFailure('El rango máximo es de un año.')));
      });

      test('call: delega las fechas', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        final movimiento = _movimiento();
        repo.respuestaEntre = Right([movimiento]);
        final desde = DateTime(2026, 1, 1);
        final hasta = DateTime(2026, 1, 31);

        // Act
        final resultado = await ListarMovimientosEntreUseCase(repo)(desde, hasta);

        // Assert
        expect(repo.desdeConsultada, desde);
        expect(repo.hastaConsultada, hasta);
        expect(
          resultado.fold((_) => <MovimientoMaquinaria>[], (lista) => lista),
          [movimiento],
        );
      });

      test('call: falla del repositorio', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        const falla = ServerFailure('Sin conexión con el servidor.');
        repo.respuestaEntre = const Left(falla);

        // Act
        final resultado = await ListarMovimientosEntreUseCase(repo)(
          DateTime(2026, 1, 1),
          DateTime(2026, 1, 31),
        );

        // Assert
        expect(resultado, const Left(falla));
      });
    });
  });
}

// ------------------------------------------------------------------ Helpers

MovimientoMaquinaria _movimiento() => MovimientoMaquinaria(
      id: 'mov-1',
      codigo: 'MOV-00001',
      tipo: TipoMovimiento.salida,
      fecha: DateTime(2026, 1, 1, 8, 30),
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
      horometro: 120.5,
      camaronera: 'EXPALSA',
      reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor'),
      recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador'),
      secciones: const [],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: DateTime(2026, 1, 1, 8, 30),
    );

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Responde lo que cada test prepara y guarda los argumentos recibidos.
/// Lo demás del contrato cae en noSuchMethod.
class _FakeMaquinariaRepository extends _F implements IMaquinariaRepository {
  int llamadasActivo = 0;
  String? serieConsultada;
  Either<Failure, List<MovimientoMaquinaria>> respuestaActivo =
      Right<Failure, List<MovimientoMaquinaria>>([]);

  DateTime? desdeConsultada;
  DateTime? hastaConsultada;
  Either<Failure, List<MovimientoMaquinaria>> respuestaEntre =
      Right<Failure, List<MovimientoMaquinaria>>([]);

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> obtenerMovimientosDeActivo(
    String serie,
  ) async {
    llamadasActivo++;
    serieConsultada = serie;
    return respuestaActivo;
  }

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> obtenerMovimientosEntre(
    DateTime desde,
    DateTime hasta,
  ) async {
    desdeConsultada = desde;
    hastaConsultada = hasta;
    return respuestaEntre;
  }
}
