// test/features/maquinaria/retorno_usecases_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/repositories/maquinaria_repository.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/guardar_estado_activo_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_activos_en_camaronera_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_salidas_referencia_usecase.dart';

void main() {
  group('ListarActivosEnCamaroneraUseCase', () {
    group('call', () {
      test('ListarActivosEnCamaronera: devuelve lo del repositorio', () async {
        // Arrange
        const e1 = EstadoActivo(
          serie: 'AQ6',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.camaronera,
          camaronera: 'EXPALSA',
        );
        const e2 = EstadoActivo(
          serie: 'AQ3',
          tipo: TipoActivoMaquinaria.caracol,
          ubicacion: UbicacionActivo.camaronera,
          camaronera: 'EXPALSA',
        );
        final repo = _FakeMaquinariaRepository()..estados = [e1, e2];

        // Act
        final resultado = await ListarActivosEnCamaroneraUseCase(repo)();

        // Assert
        expect(resultado.fold((_) => <EstadoActivo>[], (lista) => lista), [e1, e2]);
      });
    });
  });

  group('ObtenerSalidasReferenciaUseCase', () {
    group('call', () {
      test('ObtenerSalidasReferencia: pasa los activos al repositorio', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        const activos = ActivosViaje(serieMaquina: 'AQ6');

        // Act
        await ObtenerSalidasReferenciaUseCase(repo)(activos);

        // Assert
        expect(repo.activosRecibidos, activos);
      });
    });
  });

  group('ListarEstadosActivosUseCase', () {
    group('call', () {
      test('ListarEstadosActivos: devuelve la lista', () async {
        // Arrange
        const e1 = EstadoActivo(
          serie: 'AQ6',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.taller,
        );
        const e2 = EstadoActivo(
          serie: 'AQ3',
          tipo: TipoActivoMaquinaria.caracol,
          ubicacion: UbicacionActivo.camaronera,
          camaronera: 'EXPALSA',
        );
        const e3 = EstadoActivo(
          serie: 'C1',
          tipo: TipoActivoMaquinaria.contador,
          ubicacion: UbicacionActivo.taller,
        );
        final repo = _FakeMaquinariaRepository()..estados = [e1, e2, e3];

        // Act
        final resultado = await ListarEstadosActivosUseCase(repo)();

        // Assert
        expect(resultado.fold((_) => <EstadoActivo>[], (lista) => lista), [e1, e2, e3]);
      });
    });
  });

  group('GuardarEstadoActivoUseCase', () {
    group('call', () {
      test('GuardarEstadoActivo: serie vacía', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        const estado = EstadoActivo(
          serie: '',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.taller,
        );

        // Act
        final resultado = await GuardarEstadoActivoUseCase(repo)(estado);

        // Assert
        expect(resultado, const Left(ValidationFailure('La serie es obligatoria.')));
        expect(repo.llamadasGuardar, 0);
      });

      test('GuardarEstadoActivo: camaronera sin nombre', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        const estado = EstadoActivo(
          serie: 'AQ6',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.camaronera,
          camaronera: ' ',
        );

        // Act
        final resultado = await GuardarEstadoActivoUseCase(repo)(estado);

        // Assert
        expect(resultado, const Left(ValidationFailure('La camaronera es obligatoria.')));
      });

      test('GuardarEstadoActivo: horómetro negativo', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        const estado = EstadoActivo(
          serie: 'AQ6',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.taller,
          ultimoHorometro: -1,
        );

        // Act
        final resultado = await GuardarEstadoActivoUseCase(repo)(estado);

        // Assert
        expect(resultado, const Left(ValidationFailure('El horómetro no puede ser negativo.')));
      });

      test('GuardarEstadoActivo: guarda un estado válido', () async {
        // Arrange
        final repo = _FakeMaquinariaRepository();
        const estado = EstadoActivo(
          serie: 'AQ6',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.taller,
          ultimoHorometro: 10,
        );

        // Act
        final resultado = await GuardarEstadoActivoUseCase(repo)(estado);

        // Assert
        expect(resultado.isRight(), isTrue);
        expect(repo.estadoGuardado, estado);
      });
    });
  });
}

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeMaquinariaRepository extends _F implements IMaquinariaRepository {
  List<EstadoActivo> estados = const [];
  ActivosViaje? activosRecibidos;
  int llamadasGuardar = 0;
  EstadoActivo? estadoGuardado;

  @override
  Future<Either<Failure, List<EstadoActivo>>> obtenerActivosEnCamaronera() async =>
      Right(estados);

  @override
  Future<Either<Failure, List<EstadoActivo>>> listarEstadosActivos() async => Right(estados);

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> obtenerSalidasReferencia(
    ActivosViaje activos,
  ) async {
    activosRecibidos = activos;
    return const Right([]);
  }

  @override
  Future<Either<Failure, void>> guardarEstadoActivo(EstadoActivo estado) async {
    llamadasGuardar++;
    estadoGuardado = estado;
    return const Right(null);
  }
}
