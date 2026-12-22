// lib/features/maquinaria/domain/entities/datos_movimiento.dart
//
// Datos del formulario de salida o retorno de maquinaria: activos, horómetro
// con foto, camaronera, quién reporta y quién recibe, observaciones, video
// final y las respuestas del checklist. Dominio puro: las reglas viven en
// ValidacionMovimientoService.

import 'package:equatable/equatable.dart';

import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

import 'activos_viaje.dart';
import 'persona_movimiento.dart';
import 'respuesta_item.dart';
import 'tipo_movimiento.dart';

class DatosMovimiento extends Equatable {
  final TipoMovimiento tipo;
  final DateTime? fecha;
  final ActivosViaje activos;
  final double? horometro;
  final ArchivoAdjunto? fotoHorometro;
  final String camaronera;
  final PersonaMovimiento? reporta;
  final PersonaMovimiento? recibe;
  final String observaciones;
  final ArchivoAdjunto? videoFinal;
  final Duration? duracionVideoFinal;
  final Map<String, RespuestaItem> respuestas;

  const DatosMovimiento({
    this.tipo = TipoMovimiento.salida,
    this.fecha,
    this.activos = const ActivosViaje(),
    this.horometro,
    this.fotoHorometro,
    this.camaronera = '',
    this.reporta,
    this.recibe,
    this.observaciones = '',
    this.videoFinal,
    this.duracionVideoFinal,
    this.respuestas = const {},
  });

  /// quitarVideoFinal también borra la duración del video (no tiene sentido
  /// conservarla sin video).
  DatosMovimiento copyWith({
    TipoMovimiento? tipo,
    DateTime? fecha,
    ActivosViaje? activos,
    double? horometro,
    ArchivoAdjunto? fotoHorometro,
    String? camaronera,
    PersonaMovimiento? reporta,
    PersonaMovimiento? recibe,
    String? observaciones,
    ArchivoAdjunto? videoFinal,
    Duration? duracionVideoFinal,
    Map<String, RespuestaItem>? respuestas,
    bool quitarHorometro = false,
    bool quitarFotoHorometro = false,
    bool quitarVideoFinal = false,
  }) =>
      DatosMovimiento(
        tipo: tipo ?? this.tipo,
        fecha: fecha ?? this.fecha,
        activos: activos ?? this.activos,
        horometro: quitarHorometro ? null : (horometro ?? this.horometro),
        fotoHorometro: quitarFotoHorometro ? null : (fotoHorometro ?? this.fotoHorometro),
        camaronera: camaronera ?? this.camaronera,
        reporta: reporta ?? this.reporta,
        recibe: recibe ?? this.recibe,
        observaciones: observaciones ?? this.observaciones,
        videoFinal: quitarVideoFinal ? null : (videoFinal ?? this.videoFinal),
        duracionVideoFinal:
            quitarVideoFinal ? null : (duracionVideoFinal ?? this.duracionVideoFinal),
        respuestas: respuestas ?? this.respuestas,
      );

  @override
  List<Object?> get props => [
        tipo,
        fecha,
        activos,
        horometro,
        fotoHorometro,
        camaronera,
        reporta,
        recibe,
        observaciones,
        videoFinal,
        duracionVideoFinal,
        respuestas,
      ];
}
