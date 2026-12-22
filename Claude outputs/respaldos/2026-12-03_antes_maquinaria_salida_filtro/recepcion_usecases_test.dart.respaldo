// test/features/maquinaria/recepcion_usecases_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/repositories/maquinaria_repository.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/confirmar_recepcion_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_recepciones_pendientes_usecase.dart';

void main() {
  group('ConfirmarRecepcionUseCase', () {
    group('call', () {
      test('call: nombre vacío', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        const por = PersonaMovimiento(uid: 'u2', nombre: '', rol: 'Operador');

        // Act
        final resultado = await ConfirmarRecepcionUseCase(repo)(
          movimientoId: 'mov-1',
          por: por,
        );

        // Assert
        expect(resultado, Left(ValidationFailure('Falta el nombre de quien confirma.')));
        expect(repo.llamadasConfirmar, 0);
      });

      test('call: válido', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        const por = PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador');

        // Act
        await ConfirmarRecepcionUseCase(repo)(movimientoId: 'mov-1', por: por);

        // Assert
        expect(repo.llamadasConfirmar, 1);
        expect(repo.movimientoIdConfirmado, 'mov-1');
        expect(repo.porConfirmada, por);
      });
    });
  });

  group('ListarRecepcionesPendientesUseCase', () {
    group('call', () {
      test('call: delega', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        final movimiento = _movimiento();
        repo.pendientes = [movimiento];

        // Act
        final resultado = await ListarRecepcionesPendientesUseCase(repo)('u2');

        // Assert
        expect(repo.ultimoUid, 'u2');
        expect(
          resultado.fold((_) => <MovimientoMaquinaria>[], (lista) => lista),
          [movimiento],
        );
      });
    });
  });
}

MovimientoMaquinaria _movimiento() => MovimientoMaquinaria(
      id: 'mov-1',
      codigo: 'MOV-00001',
      tipo: TipoMovimiento.salida,
      fecha: DateTime(2026, 1, 1),
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
      horometro: 2631,
      camaronera: 'Camanglar',
      reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor'),
      recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador'),
      secciones: const [],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: DateTime(2026, 1, 1),
    );

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeMaquinariaRepository extends _F implements IMaquinariaRepository {
  int llamadasConfirmar = 0;
  String? movimientoIdConfirmado;
  PersonaMovimiento? porConfirmada;
  String? ultimoUid;
  List<MovimientoMaquinaria> pendientes = const [];

  @override
  Future<Either<Failure, void>> confirmarRecepcion({
    required String movimientoId,
    required PersonaMovimiento por,
    PersonaMovimiento? enNombreDe,
  }) async {
    llamadasConfirmar++;
    movimientoIdConfirmado = movimientoId;
    porConfirmada = por;
    return Right(null);
  }

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> recepcionesPendientes(
    String uid, {
    bool todas = false,
  }) async {
    ultimoUid = uid;
    return Right(pendientes);
  }
}
