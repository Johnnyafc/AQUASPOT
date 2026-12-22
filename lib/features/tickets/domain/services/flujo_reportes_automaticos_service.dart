// lib/features/tickets/domain/services/flujo_reportes_automaticos_service.dart
//
// 🤖 "Usa flujo con generación de reportes automáticos" (el flujo que nació
// con Caracol): Evaluación con Plan Maestro e informe técnico + Solicitud
// de materiales generados en la app, stock apartado al evaluar, Validación
// Bodega por repuesto, Despacho Bodega con picking (que libera la reserva)
// y anulación que devuelve lo apartado. Solo reglas puras; probado en
// test/flujo_reportes_automaticos_test.dart.
//
// - Al EVALUAR corresponde a: todo mantenimiento interno y a las
//   reparaciones / garantías de Caracol, Cosechadora y Contador ("Otros" y
//   la venta de repuesto no).
// - Al guardar la evaluación el ticket queda marcado
//   (usaFlujoReportesAutomaticos) y desde ahí lo usa. Los tickets ya
//   evaluados sin marca terminan con el flujo con el que empezaron; los
//   Caracol antiguos siempre lo usaron.

import '../../../../core/enum/ticket_enums.dart';
import '../entities/ticket_entity.dart';

class FlujoReportesAutomaticosService {
  static const String etiqueta = 'Usa flujo con generación de reportes automáticos';

  static const Set<TipoEquipo> equiposReparacion = {
    TipoEquipo.Caracol,
    TipoEquipo.Cosechadora,
    TipoEquipo.Contador,
    TipoEquipo.BombaTransferencia,
  };

  static bool _esVenta(TicketEntity t) => t.tipoRequerimiento == TipoRequerimiento.ventaRepuesto;

  /// Al guardar su Evaluación Técnica, ¿el ticket entra a este flujo?
  static bool correspondeAlEvaluar(TicketEntity t) {
    if (t.esMantenimientoInterno) return true;
    if (_esVenta(t)) return false;
    return equiposReparacion.contains(t.equipo);
  }

  /// ¿El ticket (ya evaluado) usa este flujo? Marca o Caracol antiguo.
  static bool usa(TicketEntity t) {
    if (_esVenta(t)) return false;
    return t.usaFlujoReportesAutomaticos || t.equipo == TipoEquipo.Caracol;
  }

  /// Reparación / garantía de Cosechadora, Bomba de transferencia o Contador con este flujo: no
  /// tienen propuesta comercial (evaluación, informe, solicitud y Comercial
  /// trabajan con los repuestos Taller / Bodega).
  static bool sinPropuestaComercial(TicketEntity t) =>
      !t.esMantenimientoInterno &&
      (t.equipo.esTipoCosechadora || t.equipo == TipoEquipo.Contador) &&
      paraEvaluacion(t);

  /// Bodega (picking de lo que ya hay) y Taller pueden trabajar en paralelo
  /// con Compras: en reparación desde que Costos asigna el proyecto; en
  /// mantenimiento interno (no pasa por Costos) desde que se evalúa, salvo
  /// si solo espera códigos de Costos (aún no hay nada que despachar).
  static bool habilitadoEnParalelo(TicketEntity t) {
    if (t.codigoProyecto != null && t.codigoProyecto!.trim().isNotEmpty) return true;
    return t.esMantenimientoInterno &&
        usa(t) &&
        t.evaluacionTecnica != null &&
        t.estadoActual != EstadoTicket.costos &&
        t.estadoActual != EstadoTicket.anulado;
  }

  /// ¿El requerimiento está en proceso de trabajo según la regla unificada
  /// de BandejaTrabajosPage y el Dashboard de Mano de Obra?
  static bool estaEnProcesoDeTrabajo(TicketEntity t) =>
      !const {
        EstadoTicket.validacionFacturacion,
        EstadoTicket.entrega,
        EstadoTicket.finalizado,
        EstadoTicket.anulado,
      }.contains(t.estadoActual) &&
      (t.estadoActual == EstadoTicket.procesoTrabajo ||
          t.tieneAlMenosUnDespachoBodega ||
          habilitadoEnParalelo(t));

  /// Equipo del Plan Maestro (catálogo) de una reparación con este flujo.
  /// Bomba de transferencia utiliza el Plan Maestro de Cosechadora.
  static String equipoPlanMaestro(TipoEquipo e) =>
      e == TipoEquipo.BombaTransferencia ? 'cosechadora' : e.name.toLowerCase();

  /// Para la pantalla y el guardado de la Evaluación Técnica: si aún no
  /// tiene evaluación decide la regla nueva; si ya la tiene (re-evaluación),
  /// sigue con el flujo con el que empezó.
  static bool paraEvaluacion(TicketEntity t) =>
      t.evaluacionTecnica == null ? correspondeAlEvaluar(t) : usa(t);
}
