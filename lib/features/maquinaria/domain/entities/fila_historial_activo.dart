// lib/features/maquinaria/domain/entities/fila_historial_activo.dart
//
// Fila del historial de un activo: un movimiento en el que aparece la serie,
// con su horómetro (solo si es la máquina), hallazgos, confirmación,
// requerimientos y horas del viaje (solo en retornos). Dominio puro.

import 'package:equatable/equatable.dart';

import 'discrepancia_movimiento.dart';
import 'tipo_movimiento.dart';

class FilaHistorialActivo extends Equatable {
  final String movimientoId;
  final String codigo;
  final TipoMovimiento tipo;
  final DateTime fecha;
  final String camaronera;

  /// Solo si el activo es la máquina del movimiento; si no, null.
  final double? horometro;

  /// Hallazgos de ese activo en el movimiento (sin accesorios).
  final int hallazgos;
  final bool confirmada;

  /// Requerimientos (OT) de ese activo generados desde el movimiento.
  final int requerimientos;

  /// Horas del viaje (solo retornos de la máquina); null si no se puede calcular.
  final double? horasDelViaje;

  /// Estado de la discrepancia del movimiento que toca a este activo; null si no hubo.
  final EstadoDiscrepancia? discrepancia;

  const FilaHistorialActivo({
    required this.movimientoId,
    required this.codigo,
    required this.tipo,
    required this.fecha,
    required this.camaronera,
    this.horometro,
    required this.hallazgos,
    required this.confirmada,
    required this.requerimientos,
    this.horasDelViaje,
    this.discrepancia,
  });

  @override
  List<Object?> get props => [
        movimientoId,
        codigo,
        tipo,
        fecha,
        camaronera,
        horometro,
        hallazgos,
        confirmada,
        requerimientos,
        horasDelViaje,
        discrepancia,
      ];
}
