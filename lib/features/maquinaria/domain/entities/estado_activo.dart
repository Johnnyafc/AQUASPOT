// lib/features/maquinaria/domain/entities/estado_activo.dart
//
// Última posición conocida de un activo (máquina, caracol o contador): si está
// en el taller o en una camaronera, su último horómetro y su último movimiento.
// Se guarda por serie. Dominio puro.

import 'package:equatable/equatable.dart';

/// De qué clase es el activo.
enum TipoActivoMaquinaria { maquina, caracol, contador }

/// Dónde está el activo.
enum UbicacionActivo { taller, camaronera }

class EstadoActivo extends Equatable {
  final String serie;
  final TipoActivoMaquinaria tipo;
  final UbicacionActivo ubicacion;
  final String? camaronera;
  final double? ultimoHorometro;
  final String? ultimoMovimientoId;
  final String? ultimoMovimientoCodigo;
  final DateTime? actualizadoEn;

  /// Disponibilidad que fija el supervisor (null = nunca se fijó = disponible).
  final bool? disponible;
  final String? disponibilidadMotivo;
  final String? disponibilidadPor;
  final DateTime? disponibilidadEn;

  /// true desde que sale el activo hasta que su recepción se confirma; mientras
  /// tanto no puede registrarse su retorno.
  final bool recepcionPendiente;

  const EstadoActivo({
    required this.serie,
    required this.tipo,
    required this.ubicacion,
    this.camaronera,
    this.ultimoHorometro,
    this.ultimoMovimientoId,
    this.ultimoMovimientoCodigo,
    this.actualizadoEn,
    this.disponible,
    this.disponibilidadMotivo,
    this.disponibilidadPor,
    this.disponibilidadEn,
    this.recepcionPendiente = false,
  });

  /// Un activo sin disponibilidad fijada cuenta como disponible.
  bool get estaDisponible => disponible ?? true;

  EstadoActivo copyWith({
    String? serie,
    TipoActivoMaquinaria? tipo,
    UbicacionActivo? ubicacion,
    String? camaronera,
    double? ultimoHorometro,
    String? ultimoMovimientoId,
    String? ultimoMovimientoCodigo,
    DateTime? actualizadoEn,
    bool? disponible,
    String? disponibilidadMotivo,
    String? disponibilidadPor,
    DateTime? disponibilidadEn,
    bool? recepcionPendiente,
    bool quitarDisponibilidadMotivo = false,
    bool quitarCamaronera = false,
    bool quitarUltimoHorometro = false,
    bool quitarUltimoMovimientoId = false,
    bool quitarUltimoMovimientoCodigo = false,
    bool quitarActualizadoEn = false,
  }) =>
      EstadoActivo(
        serie: serie ?? this.serie,
        tipo: tipo ?? this.tipo,
        ubicacion: ubicacion ?? this.ubicacion,
        camaronera: quitarCamaronera ? null : (camaronera ?? this.camaronera),
        ultimoHorometro:
            quitarUltimoHorometro ? null : (ultimoHorometro ?? this.ultimoHorometro),
        ultimoMovimientoId: quitarUltimoMovimientoId
            ? null
            : (ultimoMovimientoId ?? this.ultimoMovimientoId),
        ultimoMovimientoCodigo: quitarUltimoMovimientoCodigo
            ? null
            : (ultimoMovimientoCodigo ?? this.ultimoMovimientoCodigo),
        actualizadoEn: quitarActualizadoEn ? null : (actualizadoEn ?? this.actualizadoEn),
        disponible: disponible ?? this.disponible,
        disponibilidadMotivo: quitarDisponibilidadMotivo
            ? null
            : (disponibilidadMotivo ?? this.disponibilidadMotivo),
        disponibilidadPor: disponibilidadPor ?? this.disponibilidadPor,
        disponibilidadEn: disponibilidadEn ?? this.disponibilidadEn,
        recepcionPendiente: recepcionPendiente ?? this.recepcionPendiente,
      );

  @override
  List<Object?> get props => [
        serie,
        tipo,
        ubicacion,
        camaronera,
        ultimoHorometro,
        ultimoMovimientoId,
        ultimoMovimientoCodigo,
        actualizadoEn,
        disponible,
        disponibilidadMotivo,
        disponibilidadPor,
        disponibilidadEn,
        recepcionPendiente,
      ];
}
