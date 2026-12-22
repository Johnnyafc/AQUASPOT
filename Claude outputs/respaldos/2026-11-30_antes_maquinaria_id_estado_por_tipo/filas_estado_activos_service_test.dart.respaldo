// test/features/maquinaria/filas_estado_activos_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/configuracion_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/filas_estado_activos_service.dart';

/// Configuración de prueba; cada test pasa solo las series que necesita.
ConfiguracionMaquinaria _config({
  List<String> maquinas = const [],
  List<String> caracoles = const [],
  List<String> contadores = const [],
}) =>
    ConfiguracionMaquinaria(
      maquinas: maquinas,
      caracoles: caracoles,
      contadores: contadores,
      camaroneras: const ['Camaronera Norte'],
      capacidades: CapacidadesMaquinariaService.defecto,
    );

void main() {
  group('FilasEstadoActivosService', () {
    group('armar', () {
      test('armar: agrupa por tipo y ordena', () {
        // Arrange
        final config = _config(
          maquinas: ['AQ8', 'aq2'],
          caracoles: ['AQ3'],
          contadores: ['C1'],
        );

        // Act
        final filas = FilasEstadoActivosService.armar(config, const []);

        // Assert
        expect(filas, [
          const FilaEstadoActivo(serie: 'aq2', tipo: TipoActivoMaquinaria.maquina),
          const FilaEstadoActivo(serie: 'AQ8', tipo: TipoActivoMaquinaria.maquina),
          const FilaEstadoActivo(serie: 'AQ3', tipo: TipoActivoMaquinaria.caracol),
          const FilaEstadoActivo(serie: 'C1', tipo: TipoActivoMaquinaria.contador),
        ]);
      });

      test('armar: empareja estado sin distinguir mayúsculas', () {
        // Arrange
        final config = _config(maquinas: ['AQ8']);
        const estado = EstadoActivo(
          serie: ' aq8 ',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.taller,
        );

        // Act
        final filas = FilasEstadoActivosService.armar(config, [estado]);

        // Assert
        expect(filas.single.serie, 'AQ8');
        expect(filas.single.estado, estado);
      });

      test('armar: sin estado queda null', () {
        // Arrange
        final config = _config(
          maquinas: ['AQ6', 'AQ8'],
          caracoles: ['AQ3'],
          contadores: ['C1'],
        );

        // Act
        final filas = FilasEstadoActivosService.armar(config, const []);

        // Assert
        expect(filas, isNotEmpty);
        expect(filas.every((fila) => fila.estado == null), isTrue);
      });

      test('armar: quita vacías y repetidas', () {
        // Arrange
        final config = _config(maquinas: ['AQ6', '', 'AQ6']);

        // Act
        final filas = FilasEstadoActivosService.armar(config, const []);

        // Assert
        expect(filas, [
          const FilaEstadoActivo(serie: 'AQ6', tipo: TipoActivoMaquinaria.maquina),
        ]);
      });
    });
  });
}
