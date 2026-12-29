// lib/features/maquinaria/domain/entities/referencia_salida.dart
//
// Lo que salió de la camaronera, ítem por ítem (base para validar el retorno):
// cada ítem tal como salió y los códigos MOV de las salidas usadas. Dominio puro.

import 'package:equatable/equatable.dart';

import 'estado_item.dart';
import 'item_inspeccion.dart';

class ReferenciaSalida extends Equatable {
  /// itemId -> ítem tal como salió. El orden de inserción es el de las secciones.
  final Map<String, ItemInspeccion> items;

  /// Códigos MOV de las salidas usadas.
  final List<String> codigos;

  const ReferenciaSalida({this.items = const {}, this.codigos = const []});

  static const ReferenciaSalida vacia = ReferenciaSalida();

  /// Estado con el que salió el ítem; null si no está o no se revisó.
  EstadoItem? estadoDe(String itemId) => items[itemId]?.estado;

  /// Cantidad con la que salió el ítem; null si no está o no tiene cantidad.
  int? cantidadDe(String itemId) => items[itemId]?.cantidad;

  /// Nombre del ítem; null si no está.
  String? nombreDe(String itemId) => items[itemId]?.nombre;

  bool get estaVacia => items.isEmpty;

  @override
  List<Object?> get props => [items, codigos];
}
