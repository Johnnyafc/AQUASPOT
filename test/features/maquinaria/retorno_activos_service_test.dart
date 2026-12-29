// test/features/maquinaria/retorno_activos_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/retorno_activos_service.dart';

void main() {
  group('RetornoActivosService', () {
    group('opciones', () {
      test('opciones: reparte por tipo y ubicación', () {
        // Arrange
        final estados = [
          _estado(
            'AQ6',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.camaronera,
            camaronera: 'EXPALSA',
          ),
          _estado('AQ8', TipoActivoMaquinaria.maquina, UbicacionActivo.taller),
          _estado(
            'AQ3',
            TipoActivoMaquinaria.caracol,
            UbicacionActivo.camaronera,
            camaronera: 'EXPALSA',
          ),
          _estado(
            'C1',
            TipoActivoMaquinaria.contador,
            UbicacionActivo.camaronera,
            camaronera: 'EXPALSA',
          ),
        ];

        // Act
        final opciones = RetornoActivosService.opciones(estados);

        // Assert
        expect(opciones.maquinas, ['AQ6']);
        expect(opciones.caracoles, ['AQ3']);
        expect(opciones.contadores, ['C1']);
      });

      test('opciones: ordena las series', () {
        // Arrange
        final estados = [
          _estado(
            'AQ8',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.camaronera,
            camaronera: 'EXPALSA',
          ),
          _estado(
            'AQ10',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.camaronera,
            camaronera: 'EXPALSA',
          ),
          _estado(
            'aq2',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.camaronera,
            camaronera: 'EXPALSA',
          ),
        ];

        // Act
        final opciones = RetornoActivosService.opciones(estados);

        // Assert
        expect(opciones.maquinas, ['AQ10', 'aq2', 'AQ8']);
      });
    });

    group('camaronera', () {
      test('camaronera: primer activo con camaronera', () {
        // Arrange
        const activos = ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'AQ3');
        final estados = [
          _estado('AQ6', TipoActivoMaquinaria.maquina, UbicacionActivo.taller),
          _estado(
            'AQ3',
            TipoActivoMaquinaria.caracol,
            UbicacionActivo.camaronera,
            camaronera: 'EXPALSA',
          ),
        ];

        // Act
        final camaronera = RetornoActivosService.camaronera(activos, estados);

        // Assert
        expect(camaronera, 'EXPALSA');
      });

      test('camaronera: ninguno', () {
        // Arrange
        const activos = ActivosViaje(serieMaquina: 'AQ6');
        const estados = <EstadoActivo>[];

        // Act
        final camaronera = RetornoActivosService.camaronera(activos, estados);

        // Assert
        expect(camaronera, isNull);
      });
    });

    group('hayConflicto', () {
      test('hayConflicto: misma camaronera', () {
        // Arrange
        const activos = ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'AQ3');
        final estados = [
          _estado(
            'AQ6',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.camaronera,
            camaronera: 'EXPALSA',
          ),
          _estado(
            'AQ3',
            TipoActivoMaquinaria.caracol,
            UbicacionActivo.camaronera,
            camaronera: ' expalsa ',
          ),
        ];

        // Act
        final conflicto = RetornoActivosService.hayConflicto(activos, estados);

        // Assert
        expect(conflicto, isFalse);
      });

      test('hayConflicto: camaroneras distintas', () {
        // Arrange
        const activos = ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'AQ3');
        final estados = [
          _estado(
            'AQ6',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.camaronera,
            camaronera: 'EXPALSA',
          ),
          _estado(
            'AQ3',
            TipoActivoMaquinaria.caracol,
            UbicacionActivo.camaronera,
            camaronera: 'SONGA',
          ),
        ];

        // Act
        final conflicto = RetornoActivosService.hayConflicto(activos, estados);

        // Assert
        expect(conflicto, isTrue);
      });
    });

    group('horometroDe', () {
      test('horometroDe: encuentra la serie', () {
        // Arrange
        final estados = [
          _estado(
            'AQ6',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.taller,
            horometro: 120.5,
          ),
        ];

        // Act
        final horometro = RetornoActivosService.horometroDe('AQ6', estados);
        final desconocida = RetornoActivosService.horometroDe('ZZ9', estados);

        // Assert
        expect(horometro, closeTo(120.5, 0.0001));
        expect(desconocida, isNull);
      });
    });

    group('misma serie en máquina y caracol', () {
      test('opciones y horómetro distinguen el tipo (AQ8 máquina y AQ8 caracol)', () {
        // Arrange
        final estados = [
          _estado(
            'AQ8',
            TipoActivoMaquinaria.maquina,
            UbicacionActivo.camaronera,
            camaronera: 'CAESA',
            horometro: 300,
          ),
          _estado(
            'AQ8',
            TipoActivoMaquinaria.caracol,
            UbicacionActivo.camaronera,
            camaronera: 'CAESA',
          ),
        ];
        const activos = ActivosViaje(serieMaquina: 'AQ8', serieCaracol: 'AQ8');

        // Act
        final opciones = RetornoActivosService.opciones(estados);

        // Assert
        expect(opciones.maquinas, ['AQ8']);
        expect(opciones.caracoles, ['AQ8']);
        expect(RetornoActivosService.horometroDe('AQ8', estados), 300);
        expect(RetornoActivosService.camaronera(activos, estados), 'CAESA');
        expect(RetornoActivosService.hayConflicto(activos, estados), isFalse);
      });
    });
  });
}

/// Estado de un activo; cada test pasa solo lo que cambia.
EstadoActivo _estado(
  String serie,
  TipoActivoMaquinaria tipo,
  UbicacionActivo ubicacion, {
  String? camaronera,
  double? horometro,
}) =>
    EstadoActivo(
      serie: serie,
      tipo: tipo,
      ubicacion: ubicacion,
      camaronera: camaronera,
      ultimoHorometro: horometro,
    );
