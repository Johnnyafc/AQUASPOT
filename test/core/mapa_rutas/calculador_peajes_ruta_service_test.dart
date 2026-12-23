// test/core/mapa_rutas/calculador_peajes_ruta_service_test.dart
//
// Pruebas unitarias para el servicio transversal de cálculo de rutas y detección de peajes.

import 'package:aquaspot_postventa/core/mapa_rutas/domain/entities/ruta_calculada_entity.dart';
import 'package:aquaspot_postventa/core/mapa_rutas/domain/services/calculador_peajes_ruta_service.dart';
import 'package:flutter_test/flutter_test.dart';

typedef C = CalculadorPeajesRutaService;

void main() {
  group('CoordenadaGeo.tallerAquaspotDuran', () {
    test('posee la coordenada oficial exacta y etiqueta del taller en Durán', () {
      const taller = CoordenadaGeo.tallerAquaspotDuran;
      expect(taller.latitud, -2.2066897845682516);
      expect(taller.longitud, -79.80813650377624);
      expect(taller.etiqueta, 'Taller Aquaspot Durán');
    });
  });

  group('CalculadorPeajesRutaService.detectarPeajesEnPolilinea y construirRutaCalculada', () {
    test('ruta local sin casetas de peaje retorna 0 peajes de ida y vuelta', () {
      // Polilínea dentro de Durán
      const origen = CoordenadaGeo.tallerAquaspotDuran;
      const intermedio = CoordenadaGeo(latitud: -2.2020, longitud: -79.8150);
      const destino = CoordenadaGeo(latitud: -2.1980, longitud: -79.8200);

      final ruta = C.construirRutaCalculada(
        origen: origen,
        destino: destino,
        metrosIda: 3500.0,
        segundosIda: 360.0,
        polilinea: const [origen, intermedio, destino],
      );

      expect(ruta.peajesDetectadosIda, isEmpty);
      expect(ruta.totalPeajesIdaVuelta, 0);
      expect(ruta.kmIda, 3.5);
      expect(ruta.kmIdaVuelta, 7.0);
      expect(ruta.minutosIda, 6.0);
      expect(ruta.minutosIdaVuelta, 12.0);
      expect(ruta.horasIdaVuelta, 0.2);
    });

    test('ruta por autopista E49A (Durán - Tambo hacia Sauce) detecta Estación de Peaje Durán - Tambo y cuenta 2 peajes ida y vuelta', () {
      const origen = CoordenadaGeo.tallerAquaspotDuran;
      // Polilínea real OSRM sobre la autopista E49A Durán-Tambo hacia Sauce (23.4 km ida = 46.8 km ida y vuelta)
      const trazaE49A = [
        origen,
        CoordenadaGeo(latitud: -2.215894, longitud: -79.787265),
        CoordenadaGeo(latitud: -2.218435, longitud: -79.776492),
        CoordenadaGeo(latitud: -2.219089, longitud: -79.773718),
        CoordenadaGeo(latitud: -2.231709, longitud: -79.720439),
        CoordenadaGeo(latitud: -2.254142, longitud: -79.626402),
      ];

      final ruta = C.construirRutaCalculada(
        origen: origen,
        destino: trazaE49A.last,
        metrosIda: 23400.0,
        segundosIda: 1680.0,
        polilinea: trazaE49A,
      );

      expect(ruta.peajesDetectadosIda.length, 1);
      expect(ruta.peajesDetectadosIda.first.id, 'duran_tambo');
      expect(ruta.peajesDetectadosIda.first.nombre, 'Estación de Peaje Durán - Tambo (Boliche)');
      expect(ruta.totalPeajesIdaVuelta, 2);
      expect(ruta.kmIdaVuelta, 46.8);
      expect(ruta.minutosIdaVuelta, 56.0);
    });

    test('ruta hacia Chongón / Vía a la Costa detecta Peaje Chongón y cuenta 2 peajes ida y vuelta', () {
      const origen = CoordenadaGeo.tallerAquaspotDuran;
      // Caseta Peaje Chongón está en: -2.22175, -80.08912
      const cercaChongon = CoordenadaGeo(latitud: -2.22178, longitud: -80.08915);
      const destinoCamaronera = CoordenadaGeo(latitud: -2.2600, longitud: -80.2000);

      final ruta = C.construirRutaCalculada(
        origen: origen,
        destino: destinoCamaronera,
        metrosIda: 42000.0,
        segundosIda: 2400.0,
        polilinea: const [origen, cercaChongon, destinoCamaronera],
      );

      expect(ruta.peajesDetectadosIda.length, 1);
      expect(ruta.peajesDetectadosIda.first.id, 'chongon');
      expect(ruta.peajesDetectadosIda.first.nombre, 'Peaje Chongón');
      expect(ruta.totalPeajesIdaVuelta, 2); // 1 caseta de ida * 2
    });

    test('ruta de Durán a Naranjal pasando por Peaje Yaguachi y Peaje Naranjal cuenta 4 peajes ida y vuelta', () {
      const origen = CoordenadaGeo.tallerAquaspotDuran;
      // Peaje Yaguachi: -2.12785, -79.74517
      const puntoYaguachi = CoordenadaGeo(latitud: -2.12788, longitud: -79.74515);
      // Peaje Naranjal: -2.55388, -79.55087
      const puntoNaranjal = CoordenadaGeo(latitud: -2.55385, longitud: -79.55089);
      const destinoMachala = CoordenadaGeo(latitud: -2.6000, longitud: -79.7000);

      final ruta = C.construirRutaCalculada(
        origen: origen,
        destino: destinoMachala,
        metrosIda: 85000.0,
        segundosIda: 5400.0,
        polilinea: const [origen, puntoYaguachi, puntoNaranjal, destinoMachala],
      );

      expect(ruta.peajesDetectadosIda.length, 2);
      final ids = ruta.peajesDetectadosIda.map((p) => p.id).toList();
      expect(ids, contains('yaguachi'));
      expect(ids, contains('naranjal'));
      expect(ruta.totalPeajesIdaVuelta, 4); // 2 de ida * 2 = 4
    });

    test('calcula y redondea correctamente km, minutos y horas de ida y vuelta', () {
      const origen = CoordenadaGeo(latitud: -2.0, longitud: -79.0);
      const destino = CoordenadaGeo(latitud: -2.5, longitud: -79.5);

      final ruta = C.construirRutaCalculada(
        origen: origen,
        destino: destino,
        metrosIda: 45678.0,
        segundosIda: 3245.0, // 3245 / 60 = 54.0833 -> 54 min ida -> 108 min vuelta -> 1.8 horas
        polilinea: const [origen, destino],
      );

      expect(ruta.kmIda, 45.7);
      expect(ruta.kmIdaVuelta, 91.4);
      expect(ruta.minutosIda, 54.0);
      expect(ruta.minutosIdaVuelta, 108.0);
      expect(ruta.horasIdaVuelta, 1.8);
    });
  });
}
