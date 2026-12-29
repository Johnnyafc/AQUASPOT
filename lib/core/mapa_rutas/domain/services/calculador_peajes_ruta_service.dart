// lib/core/mapa_rutas/domain/services/calculador_peajes_ruta_service.dart
//
// Servicio 100% puro Dart (sin Flutter ni Firebase) para:
// - Catálogo geográfico de casetas de peaje vial de Ecuador.
// - Detección geométrica de peajes atravesados por una polilínea vial.
// - Construcción estandarizada de RutaCalculadaEntity con cálculo de ida y vuelta.

import 'dart:math';

import '../entities/ruta_calculada_entity.dart';

class CalculadorPeajesRutaService {
  static double _redondear1(double v) => (v * 10).roundToDouble() / 10;
  static double _redondear2(double v) => (v * 100).roundToDouble() / 100;

  /// Catálogo de casetas de peaje vial de Ecuador (OpenStreetMap / OSRM).
  // Datos de casetas: © OpenStreetMap contributors (ODbL)
  static const List<PeajeVialEcuador> catalogoPeajesEcuador = [
    PeajeVialEcuador(
      id: 'osm_w606180023',
      nombre: 'Peaje (OSM w606180023)',
      via: '',
      latitud: 0.6446481,
      longitud: -77.8962585,
    ),
    PeajeVialEcuador(
      id: 'osm_n2380735652',
      nombre: 'Peaje',
      via: '',
      latitud: 0.6046282,
      longitud: -77.8005889,
    ),
    PeajeVialEcuador(
      id: 'osm_n1275491719',
      nombre: 'Control de Mascarilla',
      via: '',
      latitud: 0.4689182,
      longitud: -78.0413081,
    ),
    PeajeVialEcuador(
      id: 'osm_n3740583127',
      nombre: 'Laguna de Yahuarcocha',
      via: '',
      latitud: 0.3765157,
      longitud: -78.1111629,
    ),
    PeajeVialEcuador(
      id: 'osm_n1196998310',
      nombre: 'San Roque',
      via: '',
      latitud: 0.2892571,
      longitud: -78.2362274,
    ),
    PeajeVialEcuador(
      id: 'osm_n3814064712',
      nombre: 'Peaje (OSM n3814064712)',
      via: '',
      latitud: 0.0048577,
      longitud: -78.2927729,
    ),
    PeajeVialEcuador(
      id: 'osm_n3175659773',
      nombre: 'Peaje (OSM n3175659773)',
      via: '',
      latitud: 0.0046407,
      longitud: -78.2012019,
    ),
    PeajeVialEcuador(
      id: 'osm_n2152446207',
      nombre: 'Peaje (OSM n2152446207)',
      via: '',
      latitud: -0.0510365,
      longitud: -78.7719063,
    ),
    PeajeVialEcuador(
      id: 'osm_n1844579183',
      nombre: 'Peaje (OSM n1844579183)',
      via: '',
      latitud: -0.0771865,
      longitud: -78.7546385,
    ),
    PeajeVialEcuador(
      id: 'osm_n3819991853',
      nombre: 'Peaje (OSM n3819991853)',
      via: '',
      latitud: -0.0992709,
      longitud: -78.4070839,
    ),
    PeajeVialEcuador(
      id: 'osm_w423453513',
      nombre: 'Peaje (OSM w423453513)',
      via: '',
      latitud: -0.1239416,
      longitud: -78.4721893,
    ),
    PeajeVialEcuador(
      id: 'osm_w423453519',
      nombre: 'Peaje (OSM w423453519)',
      via: '',
      latitud: -0.1272798,
      longitud: -78.4716487,
    ),
    PeajeVialEcuador(
      id: 'osm_n9818730256',
      nombre: 'Peaje (OSM n9818730256)',
      via: '',
      latitud: -0.1409944,
      longitud: -78.4975916,
    ),
    PeajeVialEcuador(
      id: 'osm_n9786503610',
      nombre: 'Peaje (OSM n9786503610)',
      via: '',
      latitud: -0.1424238,
      longitud: -78.4934476,
    ),
    PeajeVialEcuador(
      id: 'osm_n11895986246',
      nombre: 'Peaje (OSM n11895986246)',
      via: '',
      latitud: -0.1450242,
      longitud: -78.4906807,
    ),
    PeajeVialEcuador(
      id: 'osm_n9818626876',
      nombre: 'Peaje (OSM n9818626876)',
      via: '',
      latitud: -0.1510659,
      longitud: -78.4931429,
    ),
    PeajeVialEcuador(
      id: 'osm_n9279103102',
      nombre: 'Peaje (OSM n9279103102)',
      via: 'toll_gantry',
      latitud: -0.1823048,
      longitud: -78.487857,
    ),
    PeajeVialEcuador(
      id: 'osm_n4580566152',
      nombre: 'Peaje Guayasamin',
      via: '',
      latitud: -0.1922503,
      longitud: -78.4603925,
    ),
    PeajeVialEcuador(
      id: 'osm_n261696516',
      nombre: 'ESTACION DE PEAJE RUMIÑAHUI',
      via: '',
      latitud: -0.2435934,
      longitud: -78.4854849,
    ),
    PeajeVialEcuador(
      id: 'osm_n5134500538',
      nombre: 'Peaje (OSM n5134500538)',
      via: '',
      latitud: -0.2457744,
      longitud: -78.4420056,
    ),
    PeajeVialEcuador(
      id: 'osm_n387870408',
      nombre: 'Peaje de Santo Domingo',
      via: '',
      latitud: -0.2753846,
      longitud: -79.0781619,
    ),
    PeajeVialEcuador(
      id: 'osm_n8279907777',
      nombre: 'Peaje (OSM n8279907777)',
      via: '',
      latitud: -0.3162954,
      longitud: -78.3678682,
    ),
    PeajeVialEcuador(
      id: 'osm_n387869700',
      nombre: 'Peaje (OSM n387869700)',
      via: '',
      latitud: -0.3528861,
      longitud: -78.8413013,
    ),
    PeajeVialEcuador(
      id: 'osm_w1106452713',
      nombre: 'PEAJE "CONGOMA"',
      via: '',
      latitud: -0.3597218,
      longitud: -79.2570063,
    ),
    PeajeVialEcuador(
      id: 'osm_n5130594787',
      nombre: 'Aloag oeste',
      via: '',
      latitud: -0.4445328,
      longitud: -78.6037586,
    ),
    PeajeVialEcuador(
      id: 'osm_n1352333188',
      nombre: 'Machachi',
      via: '',
      latitud: -0.5457976,
      longitud: -78.585357,
    ),
    PeajeVialEcuador(
      id: 'osm_w413615393',
      nombre: 'Peaje (OSM w413615393)',
      via: '',
      latitud: -0.6839157,
      longitud: -79.649023,
    ),
    PeajeVialEcuador(
      id: 'osm_w1106415324',
      nombre: 'PEAJE "LOS ANGELES"',
      via: '',
      latitud: -0.6897538,
      longitud: -79.4624841,
    ),
    PeajeVialEcuador(
      id: 'osm_n4016911532',
      nombre: 'Control Quilotoa',
      via: '',
      latitud: -0.868989,
      longitud: -78.9165826,
    ),
    PeajeVialEcuador(
      id: 'cerro_guayabal',
      nombre: 'Peaje Cerro Guayabal',
      via: 'Portoviejo - Manta E30',
      latitud: -1.0690509,
      longitud: -80.5555344,
    ),
    PeajeVialEcuador(
      id: 'osm_n321437573',
      nombre: 'Peaje (OSM n321437573)',
      via: '',
      latitud: -1.0740823,
      longitud: -78.5962525,
    ),
    PeajeVialEcuador(
      id: 'osm_n5137326569',
      nombre: 'Peaje Guayas Norte',
      via: '',
      latitud: -1.1621396,
      longitud: -79.7259447,
    ),
    PeajeVialEcuador(
      id: 'osm_n5137211834',
      nombre: 'Peaje (OSM n5137211834)',
      via: '',
      latitud: -1.5318319,
      longitud: -79.9542642,
    ),
    PeajeVialEcuador(
      id: 'osm_n931485539',
      nombre: 'San Andres',
      via: '',
      latitud: -1.5748411,
      longitud: -78.7161836,
    ),
    PeajeVialEcuador(
      id: 'osm_n10974497271',
      nombre: 'Peaje (OSM n10974497271)',
      via: '',
      latitud: -1.7786295,
      longitud: -80.2944072,
    ),
    PeajeVialEcuador(
      id: 'babahoyo_jujan',
      nombre: 'Peaje Jujan / Babahoyo',
      via: 'Jujan - Babahoyo E25',
      latitud: -1.89133,
      longitud: -79.55523,
    ),
    PeajeVialEcuador(
      id: 'osm_n5145125847',
      nombre: 'Peaje (OSM n5145125847)',
      via: '',
      latitud: -1.9412285,
      longitud: -79.8875825,
    ),
    PeajeVialEcuador(
      id: 'chiveria',
      nombre: 'Peaje Chivería',
      via: 'Guayaquil - Daule - Nobol E48',
      latitud: -1.9479813,
      longitud: -80.0121338,
    ),
    PeajeVialEcuador(
      id: 'samborondon',
      nombre: 'Peaje Vía Samborondón',
      via: 'Vía Samborondón - La Aurora',
      latitud: -2.0362032,
      longitud: -79.8276025,
    ),
    PeajeVialEcuador(
      id: 'osm_n4691617102',
      nombre: 'Peaje El P. A. N.',
      via: '',
      latitud: -2.0463162,
      longitud: -79.7972283,
    ),
    PeajeVialEcuador(
      id: 'yaguachi',
      nombre: 'Peaje Yaguachi',
      via: 'Durán - Yaguachi E49',
      latitud: -2.1279395,
      longitud: -79.7450648,
    ),
    PeajeVialEcuador(
      id: 'osm_n10565779622',
      nombre: 'Peaje (OSM n10565779622)',
      via: '',
      latitud: -2.1457651,
      longitud: -79.8836437,
    ),
    PeajeVialEcuador(
      id: 'osm_n940968360',
      nombre: 'Peaje Boliche',
      via: '',
      latitud: -2.2022169,
      longitud: -79.7534019,
    ),
    PeajeVialEcuador(
      id: 'duran_tambo',
      nombre: 'Estación de Peaje Durán - Tambo (Boliche)',
      via: 'Vía Durán - Tambo / Boliche E49A',
      latitud: -2.2187956,
      longitud: -79.7749631,
    ),
    PeajeVialEcuador(
      id: 'chongon',
      nombre: 'Peaje Chongón',
      via: 'Vía a la Costa E40',
      latitud: -2.2223043,
      longitud: -80.0897303,
    ),
    PeajeVialEcuador(
      id: 'milagro',
      nombre: 'Peaje Milagro / Km 26',
      via: 'Yaguachi Viejo - Milagro E25',
      latitud: -2.2324005,
      longitud: -79.6401095,
    ),
    PeajeVialEcuador(
      id: 'el_triunfo',
      nombre: 'Peaje El Triunfo / Bucay',
      via: 'El Triunfo E40',
      latitud: -2.3026511,
      longitud: -79.2386923,
    ),
    PeajeVialEcuador(
      id: 'osm_n11868622293',
      nombre: 'Peaje (OSM n11868622293)',
      via: 'toll_gantry',
      latitud: -2.347659,
      longitud: -78.1464066,
    ),
    PeajeVialEcuador(
      id: 'olmedo',
      nombre: 'Peaje Olmedo',
      via: 'Vía a la Costa - Santa Elena E40',
      latitud: -2.3917061,
      longitud: -80.4354415,
    ),
    PeajeVialEcuador(
      id: 'naranjal',
      nombre: 'Peaje Naranjal / Puerto Inca',
      via: 'Vía Puerto Inca - Naranjal E25',
      latitud: -2.5538815,
      longitud: -79.5508654,
    ),
    PeajeVialEcuador(
      id: 'playas_progreso',
      nombre: 'Peaje Progreso - Playas',
      via: 'Vía a Playas E489',
      latitud: -2.56875,
      longitud: -80.39164,
    ),
    PeajeVialEcuador(
      id: 'osm_n3662519811',
      nombre: 'Peaje (OSM n3662519811)',
      via: '',
      latitud: -2.6143877,
      longitud: -79.4701623,
    ),
    PeajeVialEcuador(
      id: 'osm_n3409804362',
      nombre: 'Control Integrado',
      via: '',
      latitud: -2.7846364,
      longitud: -79.270388,
    ),
    PeajeVialEcuador(
      id: 'osm_n608630200',
      nombre: 'Control Integrado',
      via: '',
      latitud: -2.7846519,
      longitud: -79.1930021,
    ),
    PeajeVialEcuador(
      id: 'osm_n10963562717',
      nombre: 'Peaje (OSM n10963562717)',
      via: '',
      latitud: -2.7902607,
      longitud: -79.7037802,
    ),
    PeajeVialEcuador(
      id: 'osm_n644786723',
      nombre: 'Peaje (OSM n644786723)',
      via: '',
      latitud: -2.9621819,
      longitud: -79.0514745,
    ),
    PeajeVialEcuador(
      id: 'osm_n644620851',
      nombre: 'Peaje El verde',
      via: '',
      latitud: -2.9670241,
      longitud: -79.003951,
    ),
    PeajeVialEcuador(
      id: 'osm_n5503286921',
      nombre: 'Peaje (OSM n5503286921)',
      via: '',
      latitud: -2.9747708,
      longitud: -79.0614522,
    ),
    PeajeVialEcuador(
      id: 'rio_siete',
      nombre: 'Peaje Río Siete',
      via: 'Guayas - El Oro E25',
      latitud: -3.0777,
      longitud: -79.7549,
    ),
    PeajeVialEcuador(
      id: 'el_garrido',
      nombre: 'Peaje El Garrido',
      via: 'El Guabo - Machala E25',
      latitud: -3.1249811,
      longitud: -79.7758698,
    ),
    PeajeVialEcuador(
      id: 'osm_n979891069',
      nombre: 'Peaje de El Chorro',
      via: '',
      latitud: -3.1565883,
      longitud: -79.1542689,
    ),
    PeajeVialEcuador(
      id: 'osm_n13174613556',
      nombre: 'Peaje (OSM n13174613556)',
      via: 'peaje',
      latitud: -3.2722824,
      longitud: -79.0633058,
    ),
    PeajeVialEcuador(
      id: 'la_avanzada',
      nombre: 'Peaje La Avanzada / Santa Rosa',
      via: 'Santa Rosa - Arenillas E50',
      latitud: -3.5391,
      longitud: -79.9565,
    ),
    PeajeVialEcuador(
      id: 'osm_w1182746164',
      nombre: 'Peaje (OSM w1182746164)',
      via: '',
      latitud: -3.9780749,
      longitud: -79.2056091,
    ),
  ];

  /// Calcula la distancia mínima en metros entre un punto P y un segmento cerrado [A, B]
  /// usando proyección geodésica plana local euclidiana escalada.
  static double distanciaPuntoASegmentoMetros(
    CoordenadaGeo p,
    CoordenadaGeo a,
    CoordenadaGeo b,
  ) {
    final latMedia = ((a.latitud + b.latitud + p.latitud) / 3.0) * (pi / 180.0);
    const mPorGradoLat = 111320.0;
    final mPorGradoLon = 111320.0 * cos(latMedia);

    final ax = a.longitud * mPorGradoLon;
    final ay = a.latitud * mPorGradoLat;
    final bx = b.longitud * mPorGradoLon;
    final by = b.latitud * mPorGradoLat;
    final px = p.longitud * mPorGradoLon;
    final py = p.latitud * mPorGradoLat;

    final dx = bx - ax;
    final dy = by - ay;
    final l2 = dx * dx + dy * dy;

    if (l2 == 0) {
      final dpx = px - ax;
      final dpy = py - ay;
      return sqrt(dpx * dpx + dpy * dpy);
    }

    final t = ((px - ax) * dx + (py - ay) * dy) / l2;
    final tClamped = t.clamp(0.0, 1.0);
    final projX = ax + tClamped * dx;
    final projY = ay + tClamped * dy;

    final distX = px - projX;
    final distY = py - projY;
    return sqrt(distX * distX + distY * distY);
  }

  /// Detecta cuáles casetas de peaje son cruzadas o rozadas por la polilínea vial
  /// dentro de un [umbralMetros] (por defecto 250 m).
  /// Preserva el orden en que se van encontrando a lo largo de la ruta de ida.
  static List<PeajeVialEcuador> detectarPeajesEnPolilinea(
    List<CoordenadaGeo> polilinea, {
    double umbralMetros = 250.0,
    List<PeajeVialEcuador>? catalogo,
  }) {
    if (polilinea.isEmpty) return const [];
    final listaPeajes = catalogo ?? catalogoPeajesEcuador;
    if (listaPeajes.isEmpty) return const [];

    final peajesConPosicion = <({PeajeVialEcuador peaje, int index, double dist})>[];

    for (final peaje in listaPeajes) {
      final pCoord = CoordenadaGeo(latitud: peaje.latitud, longitud: peaje.longitud);

      if (polilinea.length == 1) {
        final dist = distanciaPuntoASegmentoMetros(pCoord, polilinea.first, polilinea.first);
        if (dist <= umbralMetros) {
          peajesConPosicion.add((peaje: peaje, index: 0, dist: dist));
        }
        continue;
      }

      int mejorIndice = -1;
      double menorDistancia = double.infinity;

      for (int i = 0; i < polilinea.length - 1; i++) {
        final dist = distanciaPuntoASegmentoMetros(pCoord, polilinea[i], polilinea[i + 1]);
        if (dist < menorDistancia) {
          menorDistancia = dist;
          mejorIndice = i;
        }
      }

      if (menorDistancia <= umbralMetros) {
        peajesConPosicion.add((peaje: peaje, index: mejorIndice, dist: menorDistancia));
      }
    }

    // Ordenar por el orden en que aparecen en la polilínea
    peajesConPosicion.sort((a, b) => a.index.compareTo(b.index));

    return [for (final item in peajesConPosicion) item.peaje];
  }

  /// Construye la entidad RutaCalculadaEntity con sus métricas calculadas y redondeadas:
  /// - kmIda y kmIdaVuelta (x 2)
  /// - minutosIda y minutosIdaVuelta (x 2)
  /// - horasIdaVuelta = minutosIdaVuelta / 60
  /// - totalPeajesIdaVuelta = peajesDetectadosIda.length * 2
  static RutaCalculadaEntity construirRutaCalculada({
    required CoordenadaGeo origen,
    required CoordenadaGeo destino,
    required double metrosIda,
    required double segundosIda,
    required List<CoordenadaGeo> polilinea,
    double umbralPeajeMetros = 250.0,
    List<PeajeVialEcuador>? catalogoPeajes,
  }) {
    final kmIda = _redondear1(metrosIda / 1000.0);
    final kmIdaVuelta = _redondear1(kmIda * 2);
    final minutosIda = (segundosIda / 60.0).roundToDouble();
    final minutosIdaVuelta = minutosIda * 2;
    final horasIdaVuelta = _redondear2(minutosIdaVuelta / 60.0);
    final peajesDetectadosIda = detectarPeajesEnPolilinea(
      polilinea,
      umbralMetros: umbralPeajeMetros,
      catalogo: catalogoPeajes,
    );
    final totalPeajesIdaVuelta = peajesDetectadosIda.length * 2;

    return RutaCalculadaEntity(
      origen: origen,
      destino: destino,
      kmIda: kmIda,
      kmIdaVuelta: kmIdaVuelta,
      minutosIda: minutosIda,
      minutosIdaVuelta: minutosIdaVuelta,
      horasIdaVuelta: horasIdaVuelta,
      peajesDetectadosIda: peajesDetectadosIda,
      totalPeajesIdaVuelta: totalPeajesIdaVuelta,
      polilinea: polilinea,
    );
  }
}
