// lib/features/maquinaria/domain/entities/discrepancia_movimiento.dart
//
// Discrepancia de un movimiento: quien debía recibir no está de acuerdo con el estado de
// lo revisado. Por cada activo (máquina, caracol, contador) con ítems elegidos nace una OT
// propia; los accesorios no generan OT y solo quedan en el mensaje. El supervisor decide
// OT por OT (o todas juntas): validar deja la OT en marcha, rechazar la anula. Una sola
// discrepancia por movimiento. Dominio puro.

import 'package:equatable/equatable.dart';

enum EstadoDiscrepancia {
  pendiente,
  validada,
  rechazada;

  String get etiqueta => switch (this) {
        EstadoDiscrepancia.pendiente => 'Pendiente de validar',
        EstadoDiscrepancia.validada => 'Validada',
        EstadoDiscrepancia.rechazada => 'Rechazada',
      };

  static EstadoDiscrepancia desdeTexto(String? t) =>
      EstadoDiscrepancia.values.where((e) => e.name == t).firstOrNull ??
      EstadoDiscrepancia.pendiente;
}

/// OT que nace de la discrepancia de un activo, con su propia decisión del supervisor.
class OtDiscrepancia extends Equatable {
  /// Activo (maquina | caracol | contador) y su serie.
  final String activoTipo;
  final String serie;
  final String ticketId;

  /// Ítems del checklist con los que no está de acuerdo (de este activo).
  final List<String> itemIds;
  final EstadoDiscrepancia estado;
  final String? resueltaPorNombre;
  final DateTime? resueltaEn;
  final String nota;

  const OtDiscrepancia({
    required this.activoTipo,
    required this.serie,
    required this.ticketId,
    this.itemIds = const [],
    this.estado = EstadoDiscrepancia.pendiente,
    this.resueltaPorNombre,
    this.resueltaEn,
    this.nota = '',
  });

  bool get estaPendiente => estado == EstadoDiscrepancia.pendiente;

  OtDiscrepancia copyWith({
    EstadoDiscrepancia? estado,
    String? resueltaPorNombre,
    DateTime? resueltaEn,
    String? nota,
  }) =>
      OtDiscrepancia(
        activoTipo: activoTipo,
        serie: serie,
        ticketId: ticketId,
        itemIds: itemIds,
        estado: estado ?? this.estado,
        resueltaPorNombre: resueltaPorNombre ?? this.resueltaPorNombre,
        resueltaEn: resueltaEn ?? this.resueltaEn,
        nota: nota ?? this.nota,
      );

  @override
  List<Object?> get props =>
      [activoTipo, serie, ticketId, itemIds, estado, resueltaPorNombre, resueltaEn, nota];
}

class DiscrepanciaMovimiento extends Equatable {
  /// Mensaje del reporte (armado con lo elegido y editable por quien reporta).
  final String observacion;
  final List<String> fotosUrls;

  /// Nombres de los accesorios con los que no está de acuerdo (no generan OT).
  final List<String> accesorios;

  /// Una OT por activo con ítems elegidos.
  final List<OtDiscrepancia> ots;
  final String porUid;
  final String porNombre;
  final DateTime fecha;

  /// Solo se usa cuando no hay OT (discrepancia solo de accesorios): decisión general.
  final EstadoDiscrepancia estadoSinOt;
  final String? resueltaPorNombre;
  final DateTime? resueltaEn;
  final String nota;

  const DiscrepanciaMovimiento({
    required this.observacion,
    this.fotosUrls = const [],
    this.accesorios = const [],
    this.ots = const [],
    required this.porUid,
    required this.porNombre,
    required this.fecha,
    this.estadoSinOt = EstadoDiscrepancia.pendiente,
    this.resueltaPorNombre,
    this.resueltaEn,
    this.nota = '',
  });

  /// Pendiente si falta decidir alguna OT; si no, validada cuando alguna se validó y
  /// rechazada cuando todas se rechazaron. Sin OT manda la decisión general.
  EstadoDiscrepancia get estado {
    if (ots.isEmpty) return estadoSinOt;
    if (ots.any((o) => o.estaPendiente)) return EstadoDiscrepancia.pendiente;
    if (ots.any((o) => o.estado == EstadoDiscrepancia.validada)) {
      return EstadoDiscrepancia.validada;
    }
    return EstadoDiscrepancia.rechazada;
  }

  bool get estaPendiente => estado == EstadoDiscrepancia.pendiente;

  /// OT que aún esperan la decisión del supervisor.
  List<OtDiscrepancia> get otsPendientes => [for (final o in ots) if (o.estaPendiente) o];

  /// Series de los activos con OT, separadas por coma.
  String get series => ots.map((o) => o.serie).join(', ');

  /// Códigos de las OT, separados por coma.
  String get codigosOt => ots.map((o) => o.ticketId).join(', ');

  DiscrepanciaMovimiento copyWith({
    List<OtDiscrepancia>? ots,
    EstadoDiscrepancia? estadoSinOt,
    String? resueltaPorNombre,
    DateTime? resueltaEn,
    String? nota,
  }) =>
      DiscrepanciaMovimiento(
        observacion: observacion,
        fotosUrls: fotosUrls,
        accesorios: accesorios,
        ots: ots ?? this.ots,
        porUid: porUid,
        porNombre: porNombre,
        fecha: fecha,
        estadoSinOt: estadoSinOt ?? this.estadoSinOt,
        resueltaPorNombre: resueltaPorNombre ?? this.resueltaPorNombre,
        resueltaEn: resueltaEn ?? this.resueltaEn,
        nota: nota ?? this.nota,
      );

  @override
  List<Object?> get props => [
        observacion,
        fotosUrls,
        accesorios,
        ots,
        porUid,
        porNombre,
        fecha,
        estadoSinOt,
        resueltaPorNombre,
        resueltaEn,
        nota,
      ];
}
