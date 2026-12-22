// test/features/maquinaria/estado_maquinaria_cubit_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/categoria_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/configuracion_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/resumen_estado_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/estado_maquinaria_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';

final DateTime _ahora = DateTime(2026, 11, 26, 8, 30);

/// Máquinas AQ6 y AQ8, caracol AQ3, contador C1 y sin camaroneras.
ConfiguracionMaquinaria _config() => const ConfiguracionMaquinaria(
      maquinas: ['AQ6', 'AQ8'],
      caracoles: ['AQ3'],
      contadores: ['C1'],
      camaroneras: [],
      capacidades: CapacidadesMaquinariaService.defecto,
    );

/// Estado de un activo con valores fijos; cada test pasa solo lo que importa.
EstadoActivo _estado(
  String serie,
  TipoActivoMaquinaria tipo,
  UbicacionActivo ubicacion, {
  String? camaronera,
  DateTime? actualizadoEn,
  double? horometro,
  String? codigo,
}) =>
    EstadoActivo(
      serie: serie,
      tipo: tipo,
      ubicacion: ubicacion,
      camaronera: camaronera,
      actualizadoEn: actualizadoEn,
      ultimoHorometro: horometro,
      ultimoMovimientoCodigo: codigo,
    );

/// Estados por defecto: AQ6 en taller y AQ8 en camaronera EXPALSA (AQ3 y C1 sin registrar).
List<EstadoActivo> _estadosBase() => [
      _estado('AQ6', TipoActivoMaquinaria.maquina, UbicacionActivo.taller),
      _estado(
        'AQ8',
        TipoActivoMaquinaria.maquina,
        UbicacionActivo.camaronera,
        camaronera: 'EXPALSA',
      ),
    ];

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
  Either<Failure, List<EstadoActivo>> resultado = Right(_estadosBase());

  @override
  Future<Either<Failure, List<EstadoActivo>>> call() async => resultado;
}

/// Juego de fakes de una prueba; nuevoCubit() arma el cubit con ellos.
class _Fakes {
  final _FakeObtenerConfiguracion config = _FakeObtenerConfiguracion();
  final _FakeListarEstados estados = _FakeListarEstados();

  EstadoMaquinariaCubit nuevoCubit() => EstadoMaquinariaCubit(
        obtenerConfiguracion: config,
        listarEstados: estados,
        ahora: () => _ahora,
      );
}

void main() {
  group('cargar', () {
    test('cargar: carga config y estados', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.carga, Carga.lista);
      expect(cubit.state.filas.map((fila) => fila.serie).toList(), ['AQ6', 'AQ8', 'AQ3', 'C1']);
    });

    test('cargar: falla la configuración', () async {
      // Arrange
      final f = _Fakes();
      f.config.resultado = const Left(ServerFailure('No se pudo leer la configuración.'));
      final cubit = f.nuevoCubit();

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.carga, Carga.error);
      expect(cubit.state.mensajeError, 'No se pudo leer la configuración.');
    });

    test('cargar: falla la lista de estados', () async {
      // Arrange
      final f = _Fakes();
      f.estados.resultado = const Left(ServerFailure('No se pudo leer los estados.'));
      final cubit = f.nuevoCubit();

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.carga, Carga.error);
      expect(cubit.state.mensajeError, 'No se pudo leer los estados.');
    });
  });

  group('resumen', () {
    test('resumen: cuenta todos sin filtros', () async {
      // Arrange: estados por defecto; se pone un filtro para comprobar que el resumen no lo usa.
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();
      cubit.cambiarTipo(TipoActivoMaquinaria.caracol);

      // Act
      final resumen = cubit.state.resumen;

      // Assert
      expect(resumen.enTaller, 1);
      expect(resumen.enCamaronera, 1);
      expect(resumen.sinRegistrar, 2);
    });
  });

  group('cambiarTipo', () {
    test('cambiarTipo: filtra por tipo', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();

      // Act
      cubit.cambiarTipo(TipoActivoMaquinaria.caracol);

      // Assert
      expect(cubit.state.filasFiltradas.map((fila) => fila.serie).toList(), ['AQ3']);
    });
  });

  group('cambiarUbicacion', () {
    test('cambiarUbicacion: filtra por ubicación', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();

      // Act
      cubit.cambiarUbicacion(UbicacionFiltro.camaronera);

      // Assert
      expect(cubit.state.filasFiltradas.map((fila) => fila.serie).toList(), ['AQ8']);
    });
  });

  group('cambiarTexto', () {
    test('cambiarTexto: filtra por texto', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();

      // Act
      cubit.cambiarTexto('aq8');

      // Assert
      expect(cubit.state.filasFiltradas.map((fila) => fila.serie).toList(), ['AQ8']);
    });
  });

  group('limpiarFiltros', () {
    test('limpiarFiltros: quita todos los filtros', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();
      cubit.cambiarTipo(TipoActivoMaquinaria.maquina);
      cubit.cambiarUbicacion(UbicacionFiltro.camaronera);
      cubit.cambiarTexto('aq');

      // Act
      cubit.limpiarFiltros();

      // Assert
      expect(cubit.state.filasFiltradas, cubit.state.filas);
    });
  });

  group('dias', () {
    test('dias: días en la ubicación', () {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      final conEstado = FilaEstadoActivo(
        serie: 'AQ6',
        tipo: TipoActivoMaquinaria.maquina,
        estado: _estado(
          'AQ6',
          TipoActivoMaquinaria.maquina,
          UbicacionActivo.taller,
          actualizadoEn: _ahora.subtract(const Duration(days: 4)),
        ),
      );
      const sinEstado = FilaEstadoActivo(serie: 'AQ3', tipo: TipoActivoMaquinaria.caracol);

      // Act
      final diasConEstado = cubit.dias(conEstado);
      final diasSinEstado = cubit.dias(sinEstado);

      // Assert
      expect(diasConEstado, 4);
      expect(diasSinEstado, isNull);
    });
  });
  group('grupos', () {
    test('grupos: separa máquinas, caracoles de alquiler, de préstamo y contadores', () async {
      // Arrange: AQ6 y AQ8 (máquinas), AQ3 (caracol de alquiler), CP1 (caracol de préstamo), C1.
      final f = _Fakes();
      f.config.resultado = const Right(
        ConfiguracionMaquinaria(
          maquinas: ['AQ6', 'AQ8'],
          caracoles: ['AQ3', 'CP1'],
          contadores: ['C1'],
          camaroneras: [],
          capacidades: CapacidadesMaquinariaService.defecto,
        ),
      );
      final cubit = f.nuevoCubit();

      // Act
      await cubit.cargar();
      final grupos = cubit.state.grupos;

      // Assert
      expect(grupos.map((g) => g.categoria).toList(), [
        CategoriaActivo.maquinasAlquiler,
        CategoriaActivo.caracolesAlquiler,
        CategoriaActivo.caracolesPrestamo,
        CategoriaActivo.contadores,
      ]);
      expect(grupos[2].filas.map((fila) => fila.serie).toList(), ['CP1']);
    });

    test('grupos: respeta el filtro de tipo', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();

      // Act
      cubit.cambiarTipo(TipoActivoMaquinaria.maquina);

      // Assert
      expect(cubit.state.grupos.map((g) => g.categoria).toList(), [
        CategoriaActivo.maquinasAlquiler,
      ]);
    });
  });
}
