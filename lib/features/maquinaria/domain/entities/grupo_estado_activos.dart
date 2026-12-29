// lib/features/maquinaria/domain/entities/grupo_estado_activos.dart
//
// Un grupo de la pantalla de estado: una categoría y las filas de sus activos.
// Dominio puro.

import 'package:equatable/equatable.dart';

import 'categoria_activo.dart';
import 'fila_estado_activo.dart';

class GrupoEstadoActivos extends Equatable {
  final CategoriaActivo categoria;
  final List<FilaEstadoActivo> filas;

  const GrupoEstadoActivos({required this.categoria, required this.filas});

  @override
  List<Object?> get props => [categoria, filas];
}
