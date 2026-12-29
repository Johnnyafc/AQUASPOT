// test/core/mapa_rutas/catalogo_peajes_osm_test.dart
//
// Pruebas unitarias para verificar la integridad del catálogo de peajes
// migrado desde OpenStreetMap (ODbL) según .ai/blueprint.md (§3).

import 'package:aquaspot_postventa/core/mapa_rutas/domain/entities/ruta_calculada_entity.dart';
import 'package:aquaspot_postventa/core/mapa_rutas/domain/services/calculador_peajes_ruta_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Catálogo ampliado de peajes viales de Ecuador (OpenStreetMap)', () {
    const catalogo = CalculadorPeajesRutaService.catalogoPeajesEcuador;

    test('todos los IDs del catálogo son únicos y no vacíos', () {
      final ids = catalogo.map((p) => p.id).toList();
      final setIds = ids.toSet();
      expect(
        setIds.length,
        ids.length,
        reason: 'No deben existir IDs duplicados en el catálogo',
      );
      for (final id in ids) {
        expect(id.trim(), isNotEmpty);
      }
    });

    test(
      'las 15 casetas de peaje preexistentes conservan sus IDs oficiales',
      () {
        const idsActualesEsperados = [
          'duran_tambo',
          'yaguachi',
          'milagro',
          'naranjal',
          'el_triunfo',
          'chongon',
          'olmedo',
          'playas_progreso',
          'chiveria',
          'samborondon',
          'rio_siete',
          'el_garrido',
          'la_avanzada',
          'babahoyo_jujan',
          'cerro_guayabal',
        ];

        final idsEnCatalogo = catalogo.map((p) => p.id).toSet();
        for (final id in idsActualesEsperados) {
          expect(
            idsEnCatalogo.contains(id),
            isTrue,
            reason: 'El peaje $id debe seguir existiendo',
          );
        }
      },
    );

    test(
      'ninguna coordenada se encuentra fuera del rango geográfico de Ecuador continental',
      () {
        // Bounding box continental: latitud [-5.1, 1.5], longitud [-81.2, -75.1]
        for (final p in catalogo) {
          expect(
            p.latitud,
            inInclusiveRange(-5.1, 1.5),
            reason: 'Latitud de ${p.id} fuera de rango',
          );
          expect(
            p.longitud,
            inInclusiveRange(-81.2, -75.1),
            reason: 'Longitud de ${p.id} fuera de rango',
          );
        }
      },
    );

    test(
      'ningún par de casetas se encuentra a menos de 300 metros entre sí',
      () {
        for (int i = 0; i < catalogo.length; i++) {
          for (int j = i + 1; j < catalogo.length; j++) {
            final a = catalogo[i];
            final b = catalogo[j];
            final coordA = CoordenadaGeo(
              latitud: a.latitud,
              longitud: a.longitud,
            );
            final coordB = CoordenadaGeo(
              latitud: b.latitud,
              longitud: b.longitud,
            );
            final dist =
                CalculadorPeajesRutaService.distanciaPuntoASegmentoMetros(
                  coordA,
                  coordB,
                  coordB,
                );
            expect(
              dist >= 300.0,
              isTrue,
              reason: 'Casetas ${a.id} y ${b.id} están a $dist m (< 300 m)',
            );
          }
        }
      },
    );

    test(
      'Chivería y Cerro Guayabal coinciden con las coordenadas esperadas (tolerancia 50 m)',
      () {
        final chiveria = catalogo.firstWhere((p) => p.id == 'chiveria');
        final cChiv = CoordenadaGeo(
          latitud: chiveria.latitud,
          longitud: chiveria.longitud,
        );
        const cChivRef = CoordenadaGeo(latitud: -1.94801, longitud: -80.01214);
        final distChiveria =
            CalculadorPeajesRutaService.distanciaPuntoASegmentoMetros(
              cChiv,
              cChivRef,
              cChivRef,
            );
        expect(
          distChiveria,
          lessThanOrEqualTo(50.0),
          reason: 'Chivería debe estar a ≤ 50m de (-1.94801, -80.01214)',
        );

        final cerroGuayabal = catalogo.firstWhere(
          (p) => p.id == 'cerro_guayabal',
        );
        final cCG = CoordenadaGeo(
          latitud: cerroGuayabal.latitud,
          longitud: cerroGuayabal.longitud,
        );
        const cCGRef = CoordenadaGeo(latitud: -1.06906, longitud: -80.55554);
        final distCG =
            CalculadorPeajesRutaService.distanciaPuntoASegmentoMetros(
              cCG,
              cCGRef,
              cCGRef,
            );
        expect(
          distCG,
          lessThanOrEqualTo(50.0),
          reason: 'Cerro Guayabal debe estar a ≤ 50m de (-1.06906, -80.55554)',
        );
      },
    );

    test(
      'detección geométrica: polilínea que pasa sobre Chivería la detecta; a 1 km no la detecta',
      () {
        final chiveria = catalogo.firstWhere((p) => p.id == 'chiveria');

        // 1. Polilínea sintética que atraviesa directamente la caseta de Chivería
        final rutaPasaSobreChiveria = [
          CoordenadaGeo(
            latitud: chiveria.latitud - 0.005,
            longitud: chiveria.longitud,
          ),
          CoordenadaGeo(
            latitud: chiveria.latitud + 0.005,
            longitud: chiveria.longitud,
          ),
        ];

        final peajesDetectados =
            CalculadorPeajesRutaService.detectarPeajesEnPolilinea(
              rutaPasaSobreChiveria,
              umbralMetros: 250.0,
            );

        final idsDetectados = peajesDetectados.map((p) => p.id).toList();
        expect(
          idsDetectados,
          contains('chiveria'),
          reason: 'Debe detectar Chivería al pasar sobre ella',
        );

        // 2. Polilínea desplazada a ~1 km al este (1 km ≈ 0.009 grados de longitud)
        final rutaAlejada1Km = [
          CoordenadaGeo(
            latitud: chiveria.latitud - 0.005,
            longitud: chiveria.longitud + 0.009,
          ),
          CoordenadaGeo(
            latitud: chiveria.latitud + 0.005,
            longitud: chiveria.longitud + 0.009,
          ),
        ];

        final peajesAlejados =
            CalculadorPeajesRutaService.detectarPeajesEnPolilinea(
              rutaAlejada1Km,
              umbralMetros: 250.0,
            );

        final idsAlejados = peajesAlejados.map((p) => p.id).toList();
        expect(
          idsAlejados,
          isNot(contains('chiveria')),
          reason: 'No debe detectar Chivería si la ruta dista 1 km',
        );
      },
    );

    test('el catálogo está ordenado de norte a sur por latitud decreciente', () {
      for (int i = 0; i < catalogo.length - 1; i++) {
        expect(
          catalogo[i].latitud >= catalogo[i + 1].latitud,
          isTrue,
          reason:
              'El peaje ${catalogo[i].id} debe tener latitud >= que ${catalogo[i + 1].id}',
        );
      }
    });
  });
}
