// lib/features/maquinaria/domain/entities/movimiento_maquinaria.dart
//
// Movimiento de maquinaria ya registrado (salida o retorno): activos, horómetro
// con foto, camaronera, quién reporta y quién recibe, checklist (copia fija),
// resumen, confirmación de recepción y video final. Dominio puro.

import 'package:equatable/equatable.dart';

import '../services/resumen_inspeccion_service.dart';
import 'accesorio_faltante.dart';
import 'activos_viaje.dart';
import 'confirmacion_recepcion.dart';
import 'discrepancia_movimiento.dart';
import 'persona_movimiento.dart';
import 'propuesta_requerimiento.dart';
import 'seccion_inspeccion.dart';
import 'tipo_movimiento.dart';

class MovimientoMaquinaria extends Equatable {
  final String id;
  final String codigo;
  final TipoMovimiento tipo;
  final DateTime fecha;
  final ActivosViaje activos;
  final double? horometro;
  final String? urlFotoHorometro;
  final String camaronera;
  final PersonaMovimiento reporta;
  final PersonaMovimiento recibe;
  final String observaciones;
  final String? urlVideoFinal;
  final List<SeccionInspeccion> secciones;
  final ResumenInspeccion resumen;
  final ConfirmacionRecepcion confirmacion;
  final DateTime creadoEn;

  /// Requerimientos (OT) generados desde los hallazgos de este movimiento.
  final List<RequerimientoGenerado> requerimientosGenerados;

  /// Discrepancia de la recepción (null = no hay).
  final DiscrepanciaMovimiento? discrepancia;

  /// Accesorios que volvieron con menos piezas de las que salieron (solo retornos).
  final List<AccesorioFaltante> accesoriosFaltantes;

  /// Revisión de Logística de esos accesorios (null = pendiente).
  final RevisionAccesorios? revisionAccesorios;

  const MovimientoMaquinaria({
    required this.id,
    required this.codigo,
    required this.tipo,
    required this.fecha,
    required this.activos,
    this.horometro,
    this.urlFotoHorometro,
    required this.camaronera,
    required this.reporta,
    required this.recibe,
    this.observaciones = '',
    this.urlVideoFinal,
    required this.secciones,
    required this.resumen,
    this.confirmacion = const ConfirmacionRecepcion(),
    required this.creadoEn,
    this.requerimientosGenerados = const [],
    this.discrepancia,
    this.accesoriosFaltantes = const [],
    this.revisionAccesorios,
  });

  /// quitarHorometro, quitarFotoHorometro y quitarVideoFinal dejan en null esos
  /// campos (sin ellos copyWith no puede ponerlos en null).
  MovimientoMaquinaria copyWith({
    String? id,
    String? codigo,
    TipoMovimiento? tipo,
    DateTime? fecha,
    ActivosViaje? activos,
    double? horometro,
    String? urlFotoHorometro,
    String? camaronera,
    PersonaMovimiento? reporta,
    PersonaMovimiento? recibe,
    String? observaciones,
    String? urlVideoFinal,
    List<SeccionInspeccion>? secciones,
    ResumenInspeccion? resumen,
    ConfirmacionRecepcion? confirmacion,
    DateTime? creadoEn,
    List<RequerimientoGenerado>? requerimientosGenerados,
    DiscrepanciaMovimiento? discrepancia,
    List<AccesorioFaltante>? accesoriosFaltantes,
    RevisionAccesorios? revisionAccesorios,
    bool quitarHorometro = false,
    bool quitarFotoHorometro = false,
    bool quitarVideoFinal = false,
  }) =>
      MovimientoMaquinaria(
        id: id ?? this.id,
        codigo: codigo ?? this.codigo,
        tipo: tipo ?? this.tipo,
        fecha: fecha ?? this.fecha,
        activos: activos ?? this.activos,
        horometro: quitarHorometro ? null : (horometro ?? this.horometro),
        urlFotoHorometro:
            quitarFotoHorometro ? null : (urlFotoHorometro ?? this.urlFotoHorometro),
        camaronera: camaronera ?? this.camaronera,
        reporta: reporta ?? this.reporta,
        recibe: recibe ?? this.recibe,
        observaciones: observaciones ?? this.observaciones,
        urlVideoFinal: quitarVideoFinal ? null : (urlVideoFinal ?? this.urlVideoFinal),
        secciones: secciones ?? this.secciones,
        resumen: resumen ?? this.resumen,
        confirmacion: confirmacion ?? this.confirmacion,
        creadoEn: creadoEn ?? this.creadoEn,
        requerimientosGenerados: requerimientosGenerados ?? this.requerimientosGenerados,
        discrepancia: discrepancia ?? this.discrepancia,
        accesoriosFaltantes: accesoriosFaltantes ?? this.accesoriosFaltantes,
        revisionAccesorios: revisionAccesorios ?? this.revisionAccesorios,
      );

  @override
  List<Object?> get props => [
        id,
        codigo,
        tipo,
        fecha,
        activos,
        horometro,
        urlFotoHorometro,
        camaronera,
        reporta,
        recibe,
        observaciones,
        urlVideoFinal,
        secciones,
        resumen,
        confirmacion,
        creadoEn,
        requerimientosGenerados,
        discrepancia,
        accesoriosFaltantes,
        revisionAccesorios,
      ];
}
