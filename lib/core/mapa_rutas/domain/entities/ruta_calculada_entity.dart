// lib/core/mapa_rutas/domain/entities/ruta_calculada_entity.dart
//
// Entidades puras para cálculo geodésico y vial de rutas, peajes y distancias.

import 'package:equatable/equatable.dart';

class CoordenadaGeo extends Equatable {
  final double latitud;
  final double longitud;
  final String? etiqueta;

  const CoordenadaGeo({
    required this.latitud,
    required this.longitud,
    this.etiqueta,
  });

  /// Coordenada oficial del Taller Aquaspot en Durán
  static const tallerAquaspotDuran = CoordenadaGeo(
    latitud: -2.2066897845682516,
    longitud: -79.80813650377624,
    etiqueta: 'Taller Aquaspot Durán',
  );

  @override
  List<Object?> get props => [latitud, longitud, etiqueta];
}

class PeajeVialEcuador extends Equatable {
  final String id;
  final String nombre;
  final String via;
  final double latitud;
  final double longitud;

  const PeajeVialEcuador({
    required this.id,
    required this.nombre,
    required this.via,
    required this.latitud,
    required this.longitud,
  });

  @override
  List<Object?> get props => [id, nombre, via, latitud, longitud];
}

class RutaCalculadaEntity extends Equatable {
  final CoordenadaGeo origen;
  final CoordenadaGeo destino;
  final double kmIda;
  final double kmIdaVuelta;
  final double minutosIda;
  final double minutosIdaVuelta;
  final double horasIdaVuelta;
  final List<PeajeVialEcuador> peajesDetectadosIda;
  final int totalPeajesIdaVuelta; // peajesDetectadosIda.length * 2 (ida + vuelta)
  final List<CoordenadaGeo> polilinea;

  const RutaCalculadaEntity({
    required this.origen,
    required this.destino,
    required this.kmIda,
    required this.kmIdaVuelta,
    required this.minutosIda,
    required this.minutosIdaVuelta,
    required this.horasIdaVuelta,
    required this.peajesDetectadosIda,
    required this.totalPeajesIdaVuelta,
    required this.polilinea,
  });

  int get peajesIda => peajesDetectadosIda.length;
  double get horasConduccionIda => (minutosIda / 60.0 * 100).roundToDouble() / 100.0;
  String? get direccionReferencia => destino.etiqueta;
  String? get nombreSugerido => destino.etiqueta;
  double get latitud => destino.latitud;
  double get longitud => destino.longitud;

  @override
  List<Object?> get props => [
        origen,
        destino,
        kmIda,
        kmIdaVuelta,
        minutosIda,
        minutosIdaVuelta,
        horasIdaVuelta,
        peajesDetectadosIda,
        totalPeajesIdaVuelta,
        polilinea,
      ];
}

typedef ResultadoRutaMapaEntity = RutaCalculadaEntity;
