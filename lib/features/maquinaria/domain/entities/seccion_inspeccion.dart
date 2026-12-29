// lib/features/maquinaria/domain/entities/seccion_inspeccion.dart
//
// Sección del checklist tal como quedó en un movimiento, con sus ítems ya
// respondidos (copia fija). Dominio puro.

import 'package:equatable/equatable.dart';

import 'item_inspeccion.dart';
import 'seccion_checklist.dart';

class SeccionInspeccion extends Equatable {
  final SeccionChecklist seccion;
  final List<ItemInspeccion> items;

  const SeccionInspeccion({required this.seccion, required this.items});

  SeccionInspeccion copyWith({
    SeccionChecklist? seccion,
    List<ItemInspeccion>? items,
  }) =>
      SeccionInspeccion(
        seccion: seccion ?? this.seccion,
        items: items ?? this.items,
      );

  @override
  List<Object?> get props => [seccion, items];
}
