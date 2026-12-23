// lib/features/maquinaria/domain/entities/resumen_estado_maquinaria.dart
//
// Resumen de la pantalla de estado de activos (en taller, en camaronera, sin
// registrar y por camaronera) y el filtro de ubicación de esa pantalla.
// Dominio puro.

import 'package:equatable/equatable.dart';

/// Filtro de ubicación de la pantalla de estado de activos.
enum UbicacionFiltro { todas, taller, camaronera, sinRegistrar }

extension UbicacionFiltroX on UbicacionFiltro {
  String get etiqueta => switch (this) {
        UbicacionFiltro.todas => 'Todas',
        UbicacionFiltro.taller => 'En bodega',
        UbicacionFiltro.camaronera => 'En camaronera',
        UbicacionFiltro.sinRegistrar => 'Sin registrar',
      };
}

class ResumenEstadoMaquinaria extends Equatable {
  final int total;
  final int enTaller;
  final int enCamaronera;
  final int sinRegistrar;

  /// Activos en camaronera por nombre de camaronera. El orden del mapa es el
  /// orden en que se muestra.
  final Map<String, int> porCamaronera;

  const ResumenEstadoMaquinaria({
    required this.total,
    required this.enTaller,
    required this.enCamaronera,
    required this.sinRegistrar,
    required this.porCamaronera,
  });

  @override
  List<Object?> get props => [total, enTaller, enCamaronera, sinRegistrar, porCamaronera];
}
