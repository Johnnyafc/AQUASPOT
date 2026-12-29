// lib/features/maquinaria/domain/entities/confirmacion_recepcion.dart
//
// Confirmación de recepción de un movimiento: quién recibió y cuándo. Pendiente
// (no confirmada) por defecto. Dominio puro.

import 'package:equatable/equatable.dart';

class ConfirmacionRecepcion extends Equatable {
  final bool confirmada;
  final String? porUid;
  final String? porNombre;
  final DateTime? fecha;

  /// Si confirmó otra persona (el admin) por el designado: a quién sustituyó.
  final String? enNombreDeUid;
  final String? enNombreDeNombre;

  const ConfirmacionRecepcion({
    this.confirmada = false,
    this.porUid,
    this.porNombre,
    this.fecha,
    this.enNombreDeUid,
    this.enNombreDeNombre,
  });

  ConfirmacionRecepcion copyWith({
    bool? confirmada,
    String? porUid,
    String? porNombre,
    DateTime? fecha,
    String? enNombreDeUid,
    String? enNombreDeNombre,
    bool quitarPorUid = false,
    bool quitarPorNombre = false,
    bool quitarFecha = false,
  }) =>
      ConfirmacionRecepcion(
        confirmada: confirmada ?? this.confirmada,
        porUid: quitarPorUid ? null : (porUid ?? this.porUid),
        porNombre: quitarPorNombre ? null : (porNombre ?? this.porNombre),
        fecha: quitarFecha ? null : (fecha ?? this.fecha),
        enNombreDeUid: enNombreDeUid ?? this.enNombreDeUid,
        enNombreDeNombre: enNombreDeNombre ?? this.enNombreDeNombre,
      );

  @override
  List<Object?> get props => [confirmada, porUid, porNombre, fecha, enNombreDeUid, enNombreDeNombre];
}
