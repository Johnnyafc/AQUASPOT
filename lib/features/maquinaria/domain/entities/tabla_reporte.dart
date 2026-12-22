// lib/features/maquinaria/domain/entities/tabla_reporte.dart
//
// Tabla del reporte de maquinaria (encabezados y filas) lista para exportar a
// Excel. Las celdas son texto, número o vacío (null). Dominio puro.

import 'package:equatable/equatable.dart';

class TablaReporte extends Equatable {
  final List<String> encabezados;

  /// Celdas: String, num o null.
  final List<List<Object?>> filas;

  const TablaReporte({
    required this.encabezados,
    required this.filas,
  });

  @override
  List<Object?> get props => [encabezados, filas];
}
