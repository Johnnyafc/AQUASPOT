// test/features/maquinaria/estados_activos_cubit_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/configuracion_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/guardar_estado_activo_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/estados_activos_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';

const EstadoActivo _aq6Camaronera = EstadoActivo(
  serie: 'AQ6',
  tipo: TipoActivoMaquinaria.maquina,
  ubicacion: UbicacionActivo.camaronera,
  camaronera: 'EXPALSA',
);

const EstadoActivo _aq6Taller = EstadoActivo(
  serie: 'AQ6',
  tipo: TipoActivoMaquinaria.maquina,
  ubicacion: UbicacionActivo.taller,
);

const EstadoActivo _aq8Taller = EstadoActivo(
  serie: 'AQ8',
  tipo: TipoActivoMaquinaria.maquina,
  ubicacion: UbicacionActivo.taller,
);

/// Configuración de prueba con máquinas AQ6 y AQ8 por defecto.
ConfiguracionMaquinaria _config({List<String> maquinas = const ['AQ6', 'AQ8']}) =>
    ConfiguracionMaquinaria(
      maquinas: maquinas,
      caracoles: const [],
      contadores: const [],
      camaroneras: const ['EXPALSA'],
      capacidades: CapacidadesMaquinariaService.defecto,
    );

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeObtenerConfiguracion extends _F implements ObtenerConfiguracionMaquinariaUseCase {
  Either<Failure, ConfiguracionMaquinaria> resultado = Right(_config());

  @override
  Future<Either<Failure, ConfiguracionMaquinaria>> call() async => resultado;
}

class _FakeListarEstados extends _F implements ListarEstadosActivosUseCase {
  Either<Failure, List<EstadoActivo>> resultado = Right(<EstadoActivo>[]);

  @override
  Future<Either<Failure, List<EstadoActivo>>> call() async => resultado;
}

class _FakeGuardarEstado extends _F implements GuardarEstadoActivoUseCase {
  Either<Failure, void> resultado = const Right(null);

  @override
  Future<Either<Failure, void>> call(EstadoActivo estado) async => resultado;
}

/// Juego de fakes de una prueba; nuevoCubit() arma el cubit con ellos.
class _Fakes {
  final _FakeObtenerConfiguracion config = _FakeObtenerConfiguracion();
  final _FakeListarEstados listar = _FakeListarEstados();
  final _FakeGuardarEstado guardar = _FakeGuardarEstado();

  EstadosActivosCubit nuevoCubit() => EstadosActivosCubit(
        obtenerConfiguracion: config,
        listarEstados: listar,
        guardarEstado: guardar,
      );
}

void main() {
  group('EstadosActivosCubit', () {
    group('cargar', () {
      test('cargar: carga config y estados', () async {
        // Arrange
        final f = _Fakes();
        f.listar.resultado = Right([_aq6Camaronera]);
        final cubit = f.nuevoCubit();

        // Act
        await cubit.cargar();

        // Assert
        expect(cubit.state.carga, Carga.lista);
        expect(cubit.state.filas, [
          const FilaEstadoActivo(
            serie: 'AQ6',
            tipo: TipoActivoMaquinaria.maquina,
            estado: _aq6Camaronera,
          ),
          const FilaEstadoActivo(serie: 'AQ8', tipo: TipoActivoMaquinaria.maquina),
        ]);
      });

      test('cargar: falla', () async {
        // Arrange
        final f = _Fakes();
        f.config.resultado = Left(ServerFailure('No se pudo leer la configuración'));
        final cubit = f.nuevoCubit();

        // Act
        await cubit.cargar();

        // Assert
        expect(cubit.state.carga, Carga.error);
        expect(cubit.state.mensajeError, 'No se pudo leer la configuración');
      });
    });

    group('guardar', () {
      test('guardar: reemplaza el estado existente', () async {
        // Arrange
        final f = _Fakes();
        f.listar.resultado = Right([_aq6Taller]);
        final cubit = f.nuevoCubit();
        await cubit.cargar();

        // Act
        await cubit.guardar(_aq6Camaronera);

        // Assert
        expect(cubit.state.estados, [_aq6Camaronera]);
        expect(cubit.state.mensaje, 'Guardado');
      });

      test('guardar: agrega un estado nuevo', () async {
        // Arrange
        final f = _Fakes();
        final cubit = f.nuevoCubit();
        await cubit.cargar();
        final antes = cubit.state.estados.length;

        // Act
        await cubit.guardar(_aq8Taller);

        // Assert
        expect(cubit.state.estados.length, antes + 1);
      });

      test('guardar: falla', () async {
        // Arrange
        final f = _Fakes();
        f.guardar.resultado = Left(ValidationFailure('x'));
        final cubit = f.nuevoCubit();
        await cubit.cargar();

        // Act
        await cubit.guardar(_aq6Camaronera);

        // Assert
        expect(cubit.state.mensaje, 'x');
        expect(cubit.state.guardandoSerie, isNull);
      });
    });
  });
}
