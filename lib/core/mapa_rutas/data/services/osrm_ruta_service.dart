// lib/core/mapa_rutas/data/services/osrm_ruta_service.dart
//
// Servicio de ruteo vial con OSRM (Open Source Routing Machine)
// y geocodificación con Nominatim (OpenStreetMap).
// Cuenta con fallback seguro geodésico (línea recta × 1.25 vial a 60 km/h)
// para garantizar disponibilidad continua incluso ante caídas de red o timeouts.

import 'dart:math';
import 'package:dio/dio.dart';

import '../../domain/entities/ruta_calculada_entity.dart';
import '../../domain/services/calculador_peajes_ruta_service.dart';

class OsrmRutaService {
  final Dio _dio;

  OsrmRutaService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
              ),
            );

  /// Calcula la ruta vial entre [origen] y [destino].
  ///
  /// Consulta el motor de enrutamiento OSRM. Si la respuesta es exitosa,
  /// extrae distancia, tiempo y polilínea detallada, y computa los peajes
  /// atravesados mediante [CalculadorPeajesRutaService].
  ///
  /// Si ocurre un fallo de red o timeout, aplica un fallback geométrico
  /// geodésico multiplicando la distancia en línea recta por el factor vial
  /// ecuatoriano estándar de 1.25 a una velocidad media de 60 km/h.
  Future<RutaCalculadaEntity> calcularRuta({
    CoordenadaGeo origen = CoordenadaGeo.tallerAquaspotDuran,
    required CoordenadaGeo destino,
  }) async {
    try {
      final url =
          'https://router.project-osrm.org/route/v1/driving/${origen.longitud},${origen.latitud};${destino.longitud},${destino.latitud}?overview=full&geometries=geojson';

      final response = await _dio.get(url);

      if (response.statusCode == 200 && response.data is Map) {
        final routes = response.data['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final rutaData = routes.first as Map<String, dynamic>;
          final double distanceMetros = (rutaData['distance'] as num).toDouble();
          final double durationSegundos = (rutaData['duration'] as num).toDouble();

          final geometry = rutaData['geometry'] as Map<String, dynamic>?;
          final coordsList = geometry?['coordinates'] as List<dynamic>? ?? [];

          final polilinea = <CoordenadaGeo>[];
          for (final c in coordsList) {
            if (c is List && c.length >= 2) {
              polilinea.add(
                CoordenadaGeo(
                  latitud: (c[1] as num).toDouble(),
                  longitud: (c[0] as num).toDouble(),
                ),
              );
            }
          }

          if (polilinea.isEmpty) {
            polilinea.addAll([origen, destino]);
          }

          return CalculadorPeajesRutaService.construirRutaCalculada(
            origen: origen,
            destino: destino,
            metrosIda: distanceMetros,
            segundosIda: durationSegundos,
            polilinea: polilinea,
          );
        }
      }
    } catch (_) {
      // Fallback seguro ante timeout o indisponibilidad del servidor público OSRM
    }

    return _calcularFallbackGeodesico(origen: origen, destino: destino);
  }

  /// Búsqueda de localidades, cantones y sectores de Ecuador en Nominatim.
  Future<List<CoordenadaGeo>> buscarLugaresEcuador(String consulta) async {
    final query = consulta.trim();
    if (query.isEmpty) return const [];

    try {
      final response = await _dio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': query,
          'countrycodes': 'ec',
          'format': 'json',
          'limit': 5,
        },
      );

      if (response.statusCode == 200 && response.data is List) {
        final items = response.data as List<dynamic>;
        final resultados = <CoordenadaGeo>[];

        for (final item in items) {
          if (item is Map) {
            final lat = double.tryParse(item['lat']?.toString() ?? '');
            final lon = double.tryParse(item['lon']?.toString() ?? '');
            if (lat != null && lon != null) {
              resultados.add(
                CoordenadaGeo(
                  latitud: lat,
                  longitud: lon,
                  etiqueta: item['display_name'] as String? ?? query,
                ),
              );
            }
          }
        }

        return resultados;
      }
    } catch (_) {
      // Retorna vacío en caso de fallo de red en la búsqueda
    }

    return const [];
  }

  /// Estimación vial matemática de respaldo cuando el enrutador OSRM no responde.
  RutaCalculadaEntity _calcularFallbackGeodesico({
    required CoordenadaGeo origen,
    required CoordenadaGeo destino,
  }) {
    final distanciaRecta = _distanciaHaversineMetros(origen, destino);
    // Factor de tortuosidad vial promedio en la red vial costera y rural de Ecuador: 1.25
    final metrosViales = distanciaRecta * 1.25;
    // Velocidad promedio de viaje camioneta técnica en carreteras y accesos: 60 km/h (16.67 m/s)
    const velocidadMetrosPorSegundo = 60.0 / 3.6;
    final segundosViales = metrosViales / velocidadMetrosPorSegundo;

    return CalculadorPeajesRutaService.construirRutaCalculada(
      origen: origen,
      destino: destino,
      metrosIda: metrosViales,
      segundosIda: segundosViales,
      polilinea: [origen, destino],
    );
  }

  static double _distanciaHaversineMetros(CoordenadaGeo a, CoordenadaGeo b) {
    const radioTierraMetros = 6371000.0;
    final dLat = (b.latitud - a.latitud) * (pi / 180.0);
    final dLon = (b.longitud - a.longitud) * (pi / 180.0);
    final lat1 = a.latitud * (pi / 180.0);
    final lat2 = b.latitud * (pi / 180.0);

    final sinDlat2 = sin(dLat / 2);
    final sinDlon2 = sin(dLon / 2);
    final h = sinDlat2 * sinDlat2 + cos(lat1) * cos(lat2) * sinDlon2 * sinDlon2;
    return 2 * radioTierraMetros * asin(sqrt(h));
  }
}
