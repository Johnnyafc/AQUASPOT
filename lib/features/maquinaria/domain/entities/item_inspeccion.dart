// lib/features/maquinaria/domain/entities/item_inspeccion.dart
//
// Ítem del checklist tal como quedó guardado en un movimiento (copia fija de la
// inspección): estado, cantidad, comentario y URLs de sus evidencias ya subidas.
// Dominio puro: sin Flutter ni Firebase.

import 'package:equatable/equatable.dart';

import 'estado_item.dart';

class ItemInspeccion extends Equatable {
  final String itemId;
  final String nombre;

  /// null = sin revisar.
  final EstadoItem? estado;
  final int? cantidad;
  final String comentario;
  final List<String> evidenciasUrls;

  const ItemInspeccion({
    required this.itemId,
    required this.nombre,
    this.estado,
    this.cantidad,
    this.comentario = '',
    this.evidenciasUrls = const [],
  });

  /// Accesorio que no se llevó (cantidad 0).
  bool get noLleva => cantidad == 0;

  ItemInspeccion copyWith({
    String? itemId,
    String? nombre,
    EstadoItem? estado,
    int? cantidad,
    String? comentario,
    List<String>? evidenciasUrls,
    bool quitarEstado = false,
    bool quitarCantidad = false,
  }) =>
      ItemInspeccion(
        itemId: itemId ?? this.itemId,
        nombre: nombre ?? this.nombre,
        estado: quitarEstado ? null : (estado ?? this.estado),
        cantidad: quitarCantidad ? null : (cantidad ?? this.cantidad),
        comentario: comentario ?? this.comentario,
        evidenciasUrls: evidenciasUrls ?? this.evidenciasUrls,
      );

  @override
  List<Object?> get props => [itemId, nombre, estado, cantidad, comentario, evidenciasUrls];
}
