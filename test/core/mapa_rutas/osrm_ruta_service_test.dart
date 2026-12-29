// test/core/mapa_rutas/osrm_ruta_service_test.dart

import 'package:aquaspot_postventa/core/mapa_rutas/data/services/osrm_ruta_service.dart';
import 'package:aquaspot_postventa/core/mapa_rutas/domain/entities/ruta_calculada_entity.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OsrmRutaService', () {
    test('calcularRuta procesa correctamente respuesta exitosa de OSRM', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'code': 'Ok',
                  'routes': [
                    {
                      'distance': 60000.0, // 60 km
                      'duration': 3600.0, // 1 hora
                      'geometry': {
                        'type': 'LineString',
                        'coordinates': [
                          [-79.8540, -2.1670],
                          [-79.9000, -2.2000],
                          [-80.2500, -2.4000],
                        ],
                      },
                    }
                  ],
                },
              ),
            );
          },
        ),
      );

      final service = OsrmRutaService(dio: dio);
      final destino = const CoordenadaGeo(latitud: -2.4000, longitud: -80.2500);

      final ruta = await service.calcularRuta(destino: destino);

      expect(ruta.kmIda, 60.0);
      expect(ruta.kmIdaVuelta, 120.0);
      expect(ruta.minutosIda, 60.0);
      expect(ruta.minutosIdaVuelta, 120.0);
      expect(ruta.polilinea.length, 3);
      expect(ruta.polilinea.first.latitud, -2.1670);
      expect(ruta.polilinea.first.longitud, -79.8540);
      expect(ruta.polilinea.last.latitud, -2.4000);
      expect(ruta.polilinea.last.longitud, -80.2500);
    });

    test('calcularRuta activa fallback geodésico vial ante falla o timeout de red', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            return handler.reject(
              DioException(
                requestOptions: options,
                error: 'Network timeout',
                type: DioExceptionType.connectionTimeout,
              ),
            );
          },
        ),
      );

      final service = OsrmRutaService(dio: dio);
      // Destino a ~50 km al sur
      final destino = const CoordenadaGeo(latitud: -2.6000, longitud: -79.8540);

      final ruta = await service.calcularRuta(destino: destino);

      expect(ruta.kmIda, greaterThan(40.0));
      expect(ruta.kmIdaVuelta, greaterThan(80.0));
      expect(ruta.minutosIda, greaterThan(30.0));
      expect(ruta.polilinea.length, 2);
      expect(ruta.origen, CoordenadaGeo.tallerAquaspotDuran);
      expect(ruta.destino, destino);
    });

    test('buscarLugaresEcuador con consulta vacía retorna lista vacía', () async {
      final service = OsrmRutaService();
      final res = await service.buscarLugaresEcuador('   ');
      expect(res, isEmpty);
    });

    test('buscarLugaresEcuador parsea items de respuesta exitosa de Nominatim', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: [
                  {
                    'lat': '-2.2743',
                    'lon': '-79.8831',
                    'display_name': 'Taura, Naranjal, Guayas, Ecuador',
                  },
                  {
                    'lat': '-2.6738',
                    'lon': '-79.6178',
                    'display_name': 'Naranjal, Guayas, Ecuador',
                  },
                ],
              ),
            );
          },
        ),
      );

      final service = OsrmRutaService(dio: dio);
      final res = await service.buscarLugaresEcuador('Taura');

      expect(res.length, 2);
      expect(res[0].latitud, closeTo(-2.2743, 0.0001));
      expect(res[0].longitud, closeTo(-79.8831, 0.0001));
      expect(res[0].etiqueta, 'Taura, Naranjal, Guayas, Ecuador');
      expect(res[1].latitud, closeTo(-2.6738, 0.0001));
      expect(res[1].longitud, closeTo(-79.6178, 0.0001));
    });

    test('buscarLugaresEcuador maneja errores de red retornando lista vacía', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            return handler.reject(
              DioException(
                requestOptions: options,
                error: 'Server error',
                type: DioExceptionType.badResponse,
              ),
            );
          },
        ),
      );

      final service = OsrmRutaService(dio: dio);
      final res = await service.buscarLugaresEcuador('Guayaquil');

      expect(res, isEmpty);
    });
  });
}
