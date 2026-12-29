// lib/features/maquinaria/domain/entities/propuesta_requerimiento.dart
//
// Propuesta de requerimiento (OT correctiva de mantenimiento interno) para un
// activo con hallazgos, y el requerimiento ya generado que se guarda en el
// movimiento. Dominio puro: el ticket solo entra como dato de lectura.

import 'package:equatable/equatable.dart';

import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';

import 'hallazgo_inspeccion.dart';

/// Lo que se va a generar desde los hallazgos de un activo.
class PropuestaRequerimiento extends Equatable {
  /// Solo los componentes NUEVOS (ya sin duplicados).
  final GrupoHallazgos grupo;

  /// Hallazgos que ya estaban reportados en la OT abierta del activo.
  final List<HallazgoInspeccion> duplicados;

  /// OT abierta del activo, si existe: en ese caso los componentes se suman a ella.
  final TicketEntity? otExistente;

  const PropuestaRequerimiento({
    required this.grupo,
    this.duplicados = const [],
    this.otExistente,
  });

  bool get soloDuplicados => grupo.hallazgos.isEmpty;

  bool get agregaAExistente => otExistente != null;

  PropuestaRequerimiento copyWith({
    GrupoHallazgos? grupo,
    List<HallazgoInspeccion>? duplicados,
    TicketEntity? otExistente,
    bool quitarOtExistente = false,
  }) =>
      PropuestaRequerimiento(
        grupo: grupo ?? this.grupo,
        duplicados: duplicados ?? this.duplicados,
        otExistente: quitarOtExistente ? null : (otExistente ?? this.otExistente),
      );

  @override
  List<Object?> get props => [grupo, duplicados, otExistente];
}

/// Requerimiento generado desde los hallazgos; se guarda en el movimiento.
class RequerimientoGenerado extends Equatable {
  final String ticketId;
  final String ticketCodigo;

  /// maquina | caracol | contador.
  final String activoTipo;
  final String serie;

  /// true = OT nueva; false = los componentes se agregaron a una OT existente.
  final bool creada;

  /// Ids de los ítems del checklist reportados en este requerimiento.
  final List<String> itemIds;
  final DateTime fecha;

  const RequerimientoGenerado({
    required this.ticketId,
    required this.ticketCodigo,
    required this.activoTipo,
    required this.serie,
    required this.creada,
    required this.itemIds,
    required this.fecha,
  });

  RequerimientoGenerado copyWith({
    String? ticketId,
    String? ticketCodigo,
    String? activoTipo,
    String? serie,
    bool? creada,
    List<String>? itemIds,
    DateTime? fecha,
  }) =>
      RequerimientoGenerado(
        ticketId: ticketId ?? this.ticketId,
        ticketCodigo: ticketCodigo ?? this.ticketCodigo,
        activoTipo: activoTipo ?? this.activoTipo,
        serie: serie ?? this.serie,
        creada: creada ?? this.creada,
        itemIds: itemIds ?? this.itemIds,
        fecha: fecha ?? this.fecha,
      );

  @override
  List<Object?> get props => [ticketId, ticketCodigo, activoTipo, serie, creada, itemIds, fecha];
}
