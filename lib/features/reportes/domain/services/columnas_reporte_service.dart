// lib/features/reportes/domain/services/columnas_reporte_service.dart
import '../../../../core/enum/ticket_enums.dart';
import '../entities/filtro_tabla_entity.dart';
import '../entities/reporte_semanal_entity.dart';

class ColumnasReporteService {
  static String _fmtFecha(DateTime? d) {
    if (d == null) return '-';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  static String _fmtMonto(double? m) {
    if (m == null) return '-';
    return '\$${m.toStringAsFixed(2)}';
  }

  static List<ColumnaTabla<FilaReporteSemanal>> detalle(
    String Function(String) nombreCliente,
  ) =>
      [
        ColumnaTabla<FilaReporteSemanal>(
          id: 'codigo',
          titulo: 'Código',
          tipo: TipoColumna.categoria,
          texto: (f) => f.ticketId,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'entrada',
          titulo: 'Entrada',
          tipo: TipoColumna.fecha,
          texto: (f) => _fmtFecha(f.fechaEntrada),
          fecha: (f) => f.fechaEntrada,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'tipo',
          titulo: 'Tipo',
          tipo: TipoColumna.categoria,
          texto: (f) => f.tipo,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'equipo',
          titulo: 'Equipo',
          tipo: TipoColumna.categoria,
          texto: (f) => f.equipo.nombreLegible,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'cliente',
          titulo: 'Cliente',
          tipo: TipoColumna.categoria,
          texto: (f) => nombreCliente(f.clienteId),
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'estadoFacturacion',
          titulo: 'Estado fac.',
          tipo: TipoColumna.categoria,
          texto: (f) => f.estado.etiqueta,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'proforma',
          titulo: 'Proforma',
          tipo: TipoColumna.categoria,
          texto: (f) => f.proformaExiste ? 'Sí' : 'No',
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'ovSubtotal',
          titulo: r'$ OV',
          tipo: TipoColumna.numero,
          texto: (f) => _fmtMonto(f.ovSubtotal),
          numero: (f) => f.ovSubtotal,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'facturaSubtotal',
          titulo: r'$ Facturado',
          tipo: TipoColumna.numero,
          texto: (f) => _fmtMonto(f.facturaSubtotal),
          numero: (f) => f.facturaSubtotal,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'diferencia',
          titulo: 'Dif.',
          tipo: TipoColumna.numero,
          texto: (f) => _fmtMonto(f.diferencia),
          numero: (f) => f.diferencia,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'diasOvAFactura',
          titulo: 'Días OV-Factura',
          tipo: TipoColumna.numero,
          texto: (f) => f.diasOvAFactura != null ? '${f.diasOvAFactura}' : '-',
          numero: (f) => f.diasOvAFactura?.toDouble(),
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'fechaTerminado',
          titulo: 'Fecha terminado',
          tipo: TipoColumna.fecha,
          texto: (f) => _fmtFecha(f.entrega.fechaTerminado),
          fecha: (f) => f.entrega.fechaTerminado,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'fechaGuia',
          titulo: 'Fecha guía',
          tipo: TipoColumna.fecha,
          texto: (f) => _fmtFecha(f.entrega.fechaGuia),
          fecha: (f) => f.entrega.fechaGuia,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'fechaFactura',
          titulo: 'Fecha factura',
          tipo: TipoColumna.fecha,
          texto: (f) => _fmtFecha(f.entrega.fechaFactura),
          fecha: (f) => f.entrega.fechaFactura,
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'tiempoFacturacion',
          titulo: 'Tiempo de facturación',
          tipo: TipoColumna.categoria,
          texto: (f) {
            final d = f.entrega.tiempoFacturacionDias;
            if (d == null) return '-';
            final sufijo = d == 1 ? '1 día' : '$d días';
            return f.entrega.tiempoFacturacionEnCurso
                ? '$sufijo · en curso'
                : sufijo;
          },
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'guiaAFactura',
          titulo: 'Guía → factura',
          tipo: TipoColumna.categoria,
          texto: (f) {
            final d = f.entrega.diasGuiaAFactura;
            if (d == null) return '-';
            return d == 1 ? '1 día' : '$d días';
          },
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'facturaAGuia',
          titulo: 'Factura → guía',
          tipo: TipoColumna.categoria,
          texto: (f) {
            final d = f.entrega.diasFacturaAGuia;
            if (d == null) return '-';
            return d == 1 ? '1 día' : '$d días';
          },
        ),
        ColumnaTabla<FilaReporteSemanal>(
          id: 'estadoEntrega',
          titulo: 'Estado de entrega',
          tipo: TipoColumna.categoria,
          texto: (f) => switch (f.entrega.estado) {
            EstadoEntrega.completo => 'Completo',
            EstadoEntrega.faltaFactura =>
              'Falta factura · ${f.entrega.diasEsperando ?? 0} ${(f.entrega.diasEsperando ?? 0) == 1 ? 'día' : 'días'}',
            EstadoEntrega.faltaGuia =>
              'Falta guía · ${f.entrega.diasEsperando ?? 0} ${(f.entrega.diasEsperando ?? 0) == 1 ? 'día' : 'días'}',
            EstadoEntrega.sinGuiaNiFactura => 'Sin guía ni factura',
            EstadoEntrega.noAplica => '-',
          },
        ),
      ];

  static List<ColumnaTabla<PendienteFacturar>> pendientes(
    String Function(String) nombreCliente,
  ) =>
      [
        ColumnaTabla<PendienteFacturar>(
          id: 'codigo',
          titulo: 'Código',
          tipo: TipoColumna.categoria,
          texto: (p) => p.ticketId,
        ),
        ColumnaTabla<PendienteFacturar>(
          id: 'entrada',
          titulo: 'Entrada',
          tipo: TipoColumna.fecha,
          texto: (p) => _fmtFecha(p.fechaEntrada),
          fecha: (p) => p.fechaEntrada,
        ),
        ColumnaTabla<PendienteFacturar>(
          id: 'equipo',
          titulo: 'Equipo',
          tipo: TipoColumna.categoria,
          texto: (p) => p.equipo.nombreLegible,
        ),
        ColumnaTabla<PendienteFacturar>(
          id: 'cliente',
          titulo: 'Cliente',
          tipo: TipoColumna.categoria,
          texto: (p) => nombreCliente(p.clienteId),
        ),
        ColumnaTabla<PendienteFacturar>(
          id: 'estadoActual',
          titulo: 'Estado actual',
          tipo: TipoColumna.categoria,
          texto: (p) => p.estadoActual.nombreLegible,
        ),
        ColumnaTabla<PendienteFacturar>(
          id: 'ovNumeros',
          titulo: 'N.º OV',
          tipo: TipoColumna.categoria,
          texto: (p) => p.ovNumeros.join(', '),
        ),
        ColumnaTabla<PendienteFacturar>(
          id: 'ovFecha',
          titulo: 'Fecha OV',
          tipo: TipoColumna.fecha,
          texto: (p) => _fmtFecha(p.ovFecha),
          fecha: (p) => p.ovFecha,
        ),
        ColumnaTabla<PendienteFacturar>(
          id: 'ovSubtotal',
          titulo: r'$ OV',
          tipo: TipoColumna.numero,
          texto: (p) => _fmtMonto(p.ovSubtotal),
          numero: (p) => p.ovSubtotal,
        ),
        ColumnaTabla<PendienteFacturar>(
          id: 'diasSinFacturar',
          titulo: 'Días sin facturar',
          tipo: TipoColumna.numero,
          texto: (p) => p.diasSinFacturar != null ? '${p.diasSinFacturar}' : '-',
          numero: (p) => p.diasSinFacturar?.toDouble(),
        ),
      ];
}
