// lib/features/reportes/domain/services/entrega_facturacion_service.dart
import 'package:equatable/equatable.dart';
import '../../../../core/enum/proceso_auditoria.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../../tickets/domain/entities/ticket_entity.dart';

enum EstadoEntrega {
  completo,
  faltaFactura,
  faltaGuia,
  sinGuiaNiFactura,
  noAplica,
}

class DatosEntrega extends Equatable {
  final DateTime? fechaTerminado;
  final DateTime? fechaGuia;
  final DateTime? fechaFactura;
  final int? tiempoFacturacionDias;
  final bool tiempoFacturacionEnCurso;
  final int? diasGuiaAFactura;
  final int? diasFacturaAGuia;
  final int? diasEsperando;
  final EstadoEntrega estado;

  const DatosEntrega({
    this.fechaTerminado,
    this.fechaGuia,
    this.fechaFactura,
    this.tiempoFacturacionDias,
    this.tiempoFacturacionEnCurso = false,
    this.diasGuiaAFactura,
    this.diasFacturaAGuia,
    this.diasEsperando,
    this.estado = EstadoEntrega.noAplica,
  });

  @override
  List<Object?> get props => [
        fechaTerminado,
        fechaGuia,
        fechaFactura,
        tiempoFacturacionDias,
        tiempoFacturacionEnCurso,
        diasGuiaAFactura,
        diasFacturaAGuia,
        diasEsperando,
        estado,
      ];
}

class EntregaFacturacionService {
  EntregaFacturacionService._();

  static int _diasDiferencia(DateTime desde, DateTime hasta) {
    final d1 = DateTime(desde.year, desde.month, desde.day);
    final d2 = DateTime(hasta.year, hasta.month, hasta.day);
    final diff = d2.difference(d1).inDays;
    return diff < 0 ? 0 : diff;
  }

  static DatosEntrega calcular(TicketEntity t, DateTime hoy) {
    if (t.tipoRequerimiento == TipoRequerimiento.ventaRepuesto ||
        t.estadoActual == EstadoTicket.anulado) {
      return const DatosEntrega(
        estado: EstadoEntrega.noAplica,
        tiempoFacturacionEnCurso: false,
      );
    }

    DateTime? fechaTerminado;
    for (final e in t.historialEventos) {
      if (e.proceso == ProcesoAuditoria.taller && e.hito == HitoProceso.fin) {
        fechaTerminado = e.timestamp;
      }
    }

    DateTime? fechaGuia;
    for (final e in t.historialEventos) {
      if (e.proceso == ProcesoAuditoria.entrega) {
        final a = e.accion.toUpperCase();
        final esGuia = (a.startsWith('CARGA DE GUÍA DE REMISIÓN') ||
                a.startsWith('CARGA DE GUIA DE REMISION')) &&
            !a.contains('(VENTA)');
        if (esGuia) {
          fechaGuia = e.timestamp;
          break;
        }
      }
    }

    DateTime? fechaFactura;
    for (final e in t.historialEventos) {
      if (e.proceso == ProcesoAuditoria.entrega) {
        final a = e.accion.toUpperCase();
        final esFactura =
            a.startsWith('CARGA DE FACTURA') && !a.contains('(VENTA)');
        if (esFactura) {
          fechaFactura = e.timestamp;
          break;
        }
      }
    }

    int? tiempoFacturacionDias;
    bool tiempoFacturacionEnCurso = false;
    if (fechaTerminado != null) {
      if (fechaGuia != null) {
        tiempoFacturacionDias = _diasDiferencia(fechaTerminado, fechaGuia);
        tiempoFacturacionEnCurso = false;
      } else {
        tiempoFacturacionDias = _diasDiferencia(fechaTerminado, hoy);
        tiempoFacturacionEnCurso = true;
      }
    }

    int? diasGuiaAFactura;
    int? diasFacturaAGuia;
    if (fechaGuia != null && fechaFactura != null) {
      final dGuia = DateTime(fechaGuia.year, fechaGuia.month, fechaGuia.day);
      final dFactura =
          DateTime(fechaFactura.year, fechaFactura.month, fechaFactura.day);
      if (dGuia.isBefore(dFactura) || dGuia.isAtSameMomentAs(dFactura)) {
        diasGuiaAFactura = _diasDiferencia(fechaGuia, fechaFactura);
        diasFacturaAGuia = null;
      } else {
        diasFacturaAGuia = _diasDiferencia(fechaFactura, fechaGuia);
        diasGuiaAFactura = null;
      }
    }

    EstadoEntrega estado;
    int? diasEsperando;
    if (fechaGuia != null && fechaFactura != null) {
      estado = EstadoEntrega.completo;
      diasEsperando = null;
    } else if (fechaGuia != null && fechaFactura == null) {
      estado = EstadoEntrega.faltaFactura;
      diasEsperando = _diasDiferencia(fechaGuia, hoy);
    } else if (fechaGuia == null && fechaFactura != null) {
      estado = EstadoEntrega.faltaGuia;
      diasEsperando = _diasDiferencia(fechaFactura, hoy);
    } else {
      estado = EstadoEntrega.sinGuiaNiFactura;
      diasEsperando = null;
    }

    return DatosEntrega(
      fechaTerminado: fechaTerminado,
      fechaGuia: fechaGuia,
      fechaFactura: fechaFactura,
      tiempoFacturacionDias: tiempoFacturacionDias,
      tiempoFacturacionEnCurso: tiempoFacturacionEnCurso,
      diasGuiaAFactura: diasGuiaAFactura,
      diasFacturaAGuia: diasFacturaAGuia,
      diasEsperando: diasEsperando,
      estado: estado,
    );
  }
}
