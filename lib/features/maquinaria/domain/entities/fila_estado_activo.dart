// lib/features/maquinaria/domain/entities/fila_estado_activo.dart
//
// Fila de la pantalla de estado inicial: un activo configurado (máquina, caracol o
// contador) con su último estado registrado, o null si todavía no tiene uno.
// Dominio puro.

import 'package:equatable/equatable.dart';

import 'estado_activo.dart';

class FilaEstadoActivo extends Equatable {
  final String serie;
  final TipoActivoMaquinaria tipo;

  /// null = sin registrar.
  final EstadoActivo? estado;

  const FilaEstadoActivo({
    required this.serie,
    required this.tipo,
    this.estado,
  });

  @override
  List<Object?> get props => [serie, tipo, estado];
}
