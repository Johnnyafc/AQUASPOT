// lib/features/maquinaria/domain/entities/respuesta_item.dart
//
// Respuesta a un ítem del checklist: estado, cantidad (si el ítem la pide),
// comentario y evidencias (fotos o videos). Dominio puro.

import 'package:equatable/equatable.dart';

import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

import 'estado_item.dart';

class RespuestaItem extends Equatable {
  final String itemId;
  final EstadoItem? estado;
  final int? cantidad;
  final String comentario;
  final List<ArchivoAdjunto> evidencias;

  const RespuestaItem({
    required this.itemId,
    this.estado,
    this.cantidad,
    this.comentario = '',
    this.evidencias = const [],
  });

  /// Accesorio marcado "No lleva": se guarda como cantidad 0 en buen estado.
  bool get noLleva => cantidad == 0;

  RespuestaItem copyWith({
    String? itemId,
    EstadoItem? estado,
    int? cantidad,
    String? comentario,
    List<ArchivoAdjunto>? evidencias,
    bool quitarEstado = false,
    bool quitarCantidad = false,
  }) =>
      RespuestaItem(
        itemId: itemId ?? this.itemId,
        estado: quitarEstado ? null : (estado ?? this.estado),
        cantidad: quitarCantidad ? null : (cantidad ?? this.cantidad),
        comentario: comentario ?? this.comentario,
        evidencias: evidencias ?? this.evidencias,
      );

  @override
  List<Object?> get props => [itemId, estado, cantidad, comentario, evidencias];
}
