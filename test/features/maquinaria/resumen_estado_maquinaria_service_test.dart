// test/features/maquinaria/resumen_estado_maquinaria_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/resumen_estado_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_estado_maquinaria_service.dart';

void main() {
  group('ResumenEstadoMaquinariaService', () {
    group('resumen', () {
      test('resumen: cuenta taller, camaronera y sin registrar', () {
        // Arrange
        final filas = [
          _fila(
            'AQ1',
            TipoActivoMaquinaria.maquina,
            estado: _estado('AQ1', TipoActivoMaquinaria.maquina, UbicacionActivo.taller),
          ),
          _fila(
            'CP1',
            TipoActivoMaquinaria.caracol,
            estado: _estado('CP1', TipoActivoMaquinaria.caracol, UbicacionActivo.taller),
          ),
          _fila(
            'AQ2',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ2',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: 'Expalsa',
            ),
          ),
          _fila(
            'AQ3',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ3',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: 'Expalsa',
            ),
          ),
          _fila(
            'C1',
            TipoActivoMaquinaria.contador,
            estado: _estado(
              'C1',
              TipoActivoMaquinaria.contador,
              UbicacionActivo.camaronera,
              camaronera: 'Songa',
            ),
          ),
          _fila('AQ9', TipoActivoMaquinaria.maquina),
        ];

        // Act
        final resultado = ResumenEstadoMaquinariaService.resumen(filas);

        // Assert
        expect(resultado.total, 6);
        expect(resultado.enTaller, 2);
        expect(resultado.enCamaronera, 3);
        expect(resultado.sinRegistrar, 1);
      });

      test('resumen: agrupa por camaronera sin distinguir mayúsculas', () {
        // Arrange
        final filas = [
          _fila(
            'AQ1',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ1',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: 'Expalsa',
            ),
          ),
          _fila(
            'AQ2',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ2',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: ' EXPALSA ',
            ),
          ),
          _fila(
            'AQ3',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ3',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: 'Songa',
            ),
          ),
        ];

        // Act
        final resultado = ResumenEstadoMaquinariaService.resumen(filas);

        // Assert
        expect(resultado.porCamaronera, {'Expalsa': 2, 'Songa': 1});
      });

      test('resumen: ordena por cantidad y luego por nombre', () {
        // Arrange
        final filas = [
          _fila(
            'AQ1',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ1',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: 'Songa',
            ),
          ),
          _fila(
            'AQ2',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ2',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: 'Expalsa',
            ),
          ),
          _fila(
            'AQ3',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ3',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: 'Camaron',
            ),
          ),
          _fila(
            'AQ4',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ4',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: 'Camaron',
            ),
          ),
          _fila(
            'AQ5',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ5',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: 'Camaron',
            ),
          ),
        ];

        // Act
        final resultado = ResumenEstadoMaquinariaService.resumen(filas);

        // Assert
        expect(resultado.porCamaronera.keys.toList(), ['Camaron', 'Expalsa', 'Songa']);
      });

      test('resumen: camaronera vacía', () {
        // Arrange
        final filas = [
          _fila(
            'AQ1',
            TipoActivoMaquinaria.maquina,
            estado: _estado(
              'AQ1',
              TipoActivoMaquinaria.maquina,
              UbicacionActivo.camaronera,
              camaronera: '',
            ),
          ),
        ];

        // Act
        final resultado = ResumenEstadoMaquinariaService.resumen(filas);

        // Assert
        expect(resultado.porCamaronera, {'Sin nombre': 1});
      });
    });

    group('filtrar', () {
      test('filtrar: por tipo', () {
        // Arrange
        final maquina = _fila('AQ6', TipoActivoMaquinaria.maquina);
        final caracol = _fila('CP1', TipoActivoMaquinaria.caracol);
        final otraMaquina = _fila('AQ7', TipoActivoMaquinaria.maquina);
        final filas = [maquina, caracol, otraMaquina];

        // Act
        final resultado = ResumenEstadoMaquinariaService.filtrar(
          filas,
          tipo: TipoActivoMaquinaria.caracol,
        );

        // Assert
        expect(resultado, [caracol]);
      });

      test('filtrar: por ubicación', () {
        // Arrange
        final enTaller = _fila(
          'AQ1',
          TipoActivoMaquinaria.maquina,
          estado: _estado('AQ1', TipoActivoMaquinaria.maquina, UbicacionActivo.taller),
        );
        final enCamaronera = _fila(
          'AQ2',
          TipoActivoMaquinaria.maquina,
          estado: _estado(
            'AQ2',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.camaronera,
            camaronera: 'Expalsa',
          ),
        );
        final sinEstado = _fila('AQ3', TipoActivoMaquinaria.maquina);
        final filas = [enTaller, enCamaronera, sinEstado];

        // Act
        final delTaller = ResumenEstadoMaquinariaService.filtrar(
          filas,
          ubicacion: UbicacionFiltro.taller,
        );
        final sinRegistrar = ResumenEstadoMaquinariaService.filtrar(
          filas,
          ubicacion: UbicacionFiltro.sinRegistrar,
        );

        // Assert
        expect(delTaller, [enTaller]);
        expect(sinRegistrar, [sinEstado]);
      });

      test('filtrar: por texto en serie o camaronera', () {
        // Arrange
        final porSerie = _fila(
          'AQ6',
          TipoActivoMaquinaria.maquina,
          estado: _estado(
            'AQ6',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.camaronera,
            camaronera: 'Songa',
          ),
        );
        final porCamaronera = _fila(
          'CP1',
          TipoActivoMaquinaria.caracol,
          estado: _estado(
            'CP1',
            TipoActivoMaquinaria.caracol,
            UbicacionActivo.camaronera,
            camaronera: 'EXPALSA',
          ),
        );
        final otra = _fila(
          'AQ9',
          TipoActivoMaquinaria.maquina,
          estado: _estado(
            'AQ9',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.camaronera,
            camaronera: 'Songa',
          ),
        );
        final filas = [porSerie, porCamaronera, otra];

        // Act
        final textoSerie = ResumenEstadoMaquinariaService.filtrar(filas, texto: 'aq6');
        final textoCamaronera = ResumenEstadoMaquinariaService.filtrar(filas, texto: 'expal');

        // Assert
        expect(textoSerie, [porSerie]);
        expect(textoCamaronera, [porCamaronera]);
      });
    });

    group('diasEnUbicacion', () {
      test('diasEnUbicacion: calcula los días', () {
        // Arrange
        final ahora = DateTime(2026, 1, 11);
        final hace10Dias = _estado(
          'AQ6',
          TipoActivoMaquinaria.maquina,
          UbicacionActivo.taller,
          actualizadoEn: DateTime(2026, 1, 1),
        );
        final sinFecha = _estado('AQ7', TipoActivoMaquinaria.maquina, UbicacionActivo.taller);
        final enElFuturo = _estado(
          'AQ8',
          TipoActivoMaquinaria.maquina,
          UbicacionActivo.taller,
          actualizadoEn: DateTime(2026, 1, 14),
        );

        // Act
        final dias = ResumenEstadoMaquinariaService.diasEnUbicacion(hace10Dias, ahora);
        final sinDias = ResumenEstadoMaquinariaService.diasEnUbicacion(sinFecha, ahora);
        final diasFuturo = ResumenEstadoMaquinariaService.diasEnUbicacion(enElFuturo, ahora);

        // Assert
        expect(dias, 10);
        expect(sinDias, isNull);
        expect(diasFuturo, 0);
      });
    });
  });
}

// ------------------------------------------------------------------ Helpers

/// Fila de la pantalla de estado; sin [estado] queda sin registrar.
FilaEstadoActivo _fila(String serie, TipoActivoMaquinaria tipo, {EstadoActivo? estado}) =>
    FilaEstadoActivo(serie: serie, tipo: tipo, estado: estado);

/// Estado de un activo con valores fijos; cada test pasa solo lo que importa.
EstadoActivo _estado(
  String serie,
  TipoActivoMaquinaria tipo,
  UbicacionActivo ubicacion, {
  String? camaronera,
  DateTime? actualizadoEn,
}) =>
    EstadoActivo(
      serie: serie,
      tipo: tipo,
      ubicacion: ubicacion,
      camaronera: camaronera,
      actualizadoEn: actualizadoEn,
    );
