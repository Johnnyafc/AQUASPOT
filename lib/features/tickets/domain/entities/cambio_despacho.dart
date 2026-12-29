// lib/features/tickets/domain/entities/cambio_despacho.dart
//
// 📦 Lo que Compras o Bodega cambian de un ticket, calculado sobre el ticket
// ACTUAL (releído dentro de la transacción por la capa de datos). Solo se
// guarda lo que no es null: así ninguna de las dos pisa a la otra.

import '../../../../core/enum/ticket_enums.dart';
import 'evento_auditoria_entity.dart';
import 'gestion_compras_entity.dart';
import 'item_despacho_bodega_entity.dart';
import 'registro_despacho_entity.dart';
import 'tiempos_operativos_entity.dart';

/// Quién y cuándo inició o finalizó el picking.
typedef MarcaPicking = ({String nombre, DateTime fecha});

class CambioDespacho {
  final List<ItemDespachoBodegaEntity>? items;

  /// Se agrega al historial de despachos, sin tocar los que ya están.
  final RegistroDespachoEntity? despachoNuevo;
  final TiemposOperativosEntity? tiempos;

  /// Orden de compra registrada: también marca Compras como completada.
  final GestionComprasEntity? gestionCompras;
  final EstadoTicket? estadoNuevo;
  final String? estadoDespacho;
  final MarcaPicking? pickingIniciado;
  final MarcaPicking? pickingFinalizado;
  final EventoAuditoriaEntity? evento;

  const CambioDespacho({
    this.items,
    this.despachoNuevo,
    this.tiempos,
    this.gestionCompras,
    this.estadoNuevo,
    this.estadoDespacho,
    this.pickingIniciado,
    this.pickingFinalizado,
    this.evento,
  });
}

/// El cambio ya no se puede aplicar sobre el ticket actual. Se informa como
/// ValidationFailure.
class CambioDespachoRechazado implements Exception {
  final String mensaje;
  const CambioDespachoRechazado(this.mensaje);

  @override
  String toString() => mensaje;
}
