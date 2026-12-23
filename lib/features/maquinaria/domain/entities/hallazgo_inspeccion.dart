// lib/features/maquinaria/domain/entities/hallazgo_inspeccion.dart
//
// Hallazgo de una inspección: un ítem en mal estado operativo o no operativo,
// con el activo (máquina, caracol o contador) al que pertenece y su serie. Un
// grupo reúne los hallazgos de un mismo activo (una OT por grupo). Dominio puro.

import 'package:equatable/equatable.dart';

import 'estado_activo.dart';
import 'estado_item.dart';
import 'seccion_checklist.dart';

class HallazgoInspeccion extends Equatable {
  final TipoActivoMaquinaria activo;
  final String serie;
  final SeccionChecklist seccion;
  final String itemId;
  final String nombre;
  final EstadoItem estado;
  final String comentario;
  final List<String> evidenciasUrls;

  const HallazgoInspeccion({
    required this.activo,
    required this.serie,
    required this.seccion,
    required this.itemId,
    required this.nombre,
    required this.estado,
    this.comentario = '',
    this.evidenciasUrls = const [],
  });

  HallazgoInspeccion copyWith({
    TipoActivoMaquinaria? activo,
    String? serie,
    SeccionChecklist? seccion,
    String? itemId,
    String? nombre,
    EstadoItem? estado,
    String? comentario,
    List<String>? evidenciasUrls,
  }) =>
      HallazgoInspeccion(
        activo: activo ?? this.activo,
        serie: serie ?? this.serie,
        seccion: seccion ?? this.seccion,
        itemId: itemId ?? this.itemId,
        nombre: nombre ?? this.nombre,
        estado: estado ?? this.estado,
        comentario: comentario ?? this.comentario,
        evidenciasUrls: evidenciasUrls ?? this.evidenciasUrls,
      );

  @override
  List<Object?> get props =>
      [activo, serie, seccion, itemId, nombre, estado, comentario, evidenciasUrls];
}

/// Hallazgos de un mismo activo (una OT por grupo).
class GrupoHallazgos extends Equatable {
  final TipoActivoMaquinaria activo;
  final String serie;
  final List<HallazgoInspeccion> hallazgos;

  const GrupoHallazgos({
    required this.activo,
    required this.serie,
    required this.hallazgos,
  });

  GrupoHallazgos copyWith({
    TipoActivoMaquinaria? activo,
    String? serie,
    List<HallazgoInspeccion>? hallazgos,
  }) =>
      GrupoHallazgos(
        activo: activo ?? this.activo,
        serie: serie ?? this.serie,
        hallazgos: hallazgos ?? this.hallazgos,
      );

  @override
  List<Object?> get props => [activo, serie, hallazgos];
}
