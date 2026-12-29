// lib/features/maquinaria/domain/entities/definicion_item.dart
//
// Ítem del catálogo del checklist: id, nombre, sección y reglas (si es
// obligatorio —todos lo son—, si pide cantidad, si admite "No lleva" y si requiere
// una capacidad de la máquina).
// Dominio puro.

import 'package:equatable/equatable.dart';

import 'capacidad_activo.dart';
import 'seccion_checklist.dart';

class DefinicionItem extends Equatable {
  final String id;
  final String nombre;
  final SeccionChecklist seccion;
  final bool obligatorio;
  final bool conCantidad;

  /// Admite responder "No lleva" (cuenta como respondido): accesorios y acople adicional.
  final bool permiteNoLleva;
  final CapacidadActivo? requiere;

  const DefinicionItem({
    required this.id,
    required this.nombre,
    required this.seccion,
    this.obligatorio = true,
    this.conCantidad = false,
    this.permiteNoLleva = false,
    this.requiere,
  });

  DefinicionItem copyWith({
    String? id,
    String? nombre,
    SeccionChecklist? seccion,
    bool? obligatorio,
    bool? conCantidad,
    bool? permiteNoLleva,
    CapacidadActivo? requiere,
    bool quitarRequiere = false,
  }) =>
      DefinicionItem(
        id: id ?? this.id,
        nombre: nombre ?? this.nombre,
        seccion: seccion ?? this.seccion,
        obligatorio: obligatorio ?? this.obligatorio,
        conCantidad: conCantidad ?? this.conCantidad,
        permiteNoLleva: permiteNoLleva ?? this.permiteNoLleva,
        requiere: quitarRequiere ? null : (requiere ?? this.requiere),
      );

  @override
  List<Object?> get props => [id, nombre, seccion, obligatorio, conCantidad, permiteNoLleva, requiere];
}
