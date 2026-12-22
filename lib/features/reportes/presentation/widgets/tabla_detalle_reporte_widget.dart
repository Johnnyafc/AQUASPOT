// lib/features/reportes/presentation/widgets/tabla_detalle_reporte_widget.dart
import 'package:flutter/material.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/tabla_desplazable_widget.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/reporte_semanal_entity.dart';
import '../../domain/services/reporte_semanal_service.dart';
import 'colores_reporte.dart';
import 'encabezado_filtrable_widget.dart';
import 'pasteles_estado_reporte_widget.dart';
import 'resumen_filtros_tabla_widget.dart';

class TablaDetalleReporteWidget extends StatelessWidget {
  final List<FilaReporteSemanal> detalle;
  final (TipoEquipo? equipo, EstadoFacturacion estado)? filtroPastel;
  final String Function(String id) resolverCliente;
  final VoidCallback onQuitarFiltroPastel;
  final ControlFiltrosTabla<FilaReporteSemanal>? control;

  const TablaDetalleReporteWidget({
    super.key,
    required this.detalle,
    required this.filtroPastel,
    required this.resolverCliente,
    required this.onQuitarFiltroPastel,
    this.control,
  });

  static String _fmtFecha(DateTime? d) {
    if (d == null) return '—';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  static String _fmtMonto(double? m) => m == null ? '—' : '\$${m.toStringAsFixed(2)}';

  DataColumn _crearColumna(String id, Widget fallback, {bool numeric = false}) {
    if (control != null) {
      final col = control!.columnas.where((c) => c.id == id).firstOrNull;
      if (col != null) {
        return DataColumn(
          label: EncabezadoFiltrable<FilaReporteSemanal>(
            columna: col,
            control: control!,
          ),
          numeric: numeric,
        );
      }
    }
    return DataColumn(label: fallback, numeric: numeric);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'DETALLE DE TICKETS (${detalle.length})',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
              if (filtroPastel != null)
                Chip(
                  backgroundColor: ColoresReporte.primario.withAlpha(20),
                  side: BorderSide(color: ColoresReporte.primario.withAlpha(60)),
                  label: Text(
                    'Filtro: ${filtroPastel!.$1?.nombreLegible ?? "General"} · ${filtroPastel!.$2.etiqueta}',
                    style: const TextStyle(fontSize: 12, color: ColoresReporte.primario, fontWeight: FontWeight.w500),
                  ),
                  deleteIcon: const Icon(Icons.close, size: 16),
                  onDeleted: onQuitarFiltroPastel,
                ),
            ],
          ),
          if (control != null) ...[
            const SizedBox(height: 4),
            ResumenFiltrosTablaWidget<FilaReporteSemanal>(control: control!),
          ],
          const SizedBox(height: 8),
          if (detalle.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              child: const Text(
                'No entraron requerimientos en este rango.',
                style: TextStyle(color: ColoresReporte.textoSecundario, fontSize: 13),
              ),
            )
          else
            TablaDesplazableWidget(
              anchoMinimo: 1680,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(ColoresReporte.primario),
                headingTextStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                columns: [
                  const DataColumn(label: SizedBox(width: 8)), // Marca de color
                  _crearColumna('codigo', const Text('Código')),
                  _crearColumna(
                    'entrada',
                    Tooltip(
                      message: ReporteSemanalService.textoAyuda['entrada'] ?? '',
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Entrada'),
                          SizedBox(width: 4),
                          Icon(Icons.info_outline, size: 14, color: Colors.white70),
                        ],
                      ),
                    ),
                  ),
                  _crearColumna('tipo', const Text('Tipo')),
                  _crearColumna('equipo', const Text('Equipo')),
                  _crearColumna('cliente', const Text('Cliente')),
                  _crearColumna('estadoFacturacion', const Text('Estado')),
                  _crearColumna('proforma', const Text('Proforma')),
                  _crearColumna('ovSubtotal', const Text(r'$ OV'), numeric: true),
                  _crearColumna('facturaSubtotal', const Text(r'$ Facturado'), numeric: true),
                  _crearColumna(
                    'diferencia',
                    Tooltip(
                      message: ReporteSemanalService.textoAyuda['diferencia'] ?? '',
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Dif.'),
                          SizedBox(width: 4),
                          Icon(Icons.info_outline, size: 14, color: Colors.white70),
                        ],
                      ),
                    ),
                    numeric: true,
                  ),
                  _crearColumna(
                    'diasOvAFactura',
                    Tooltip(
                      message: ReporteSemanalService.textoAyuda['diasOvAFactura'] ?? '',
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Días OV → factura'),
                          SizedBox(width: 4),
                          Icon(Icons.info_outline, size: 14, color: Colors.white70),
                        ],
                      ),
                    ),
                    numeric: true,
                  ),
                  _crearColumna('fechaTerminado', const Text('Fecha terminado')),
                  _crearColumna('fechaGuia', const Text('Fecha guía')),
                  _crearColumna('fechaFactura', const Text('Fecha factura')),
                  _crearColumna('tiempoFacturacion', const Text('Tiempo facturación')),
                  _crearColumna('guiaAFactura', const Text('Guía → factura')),
                  _crearColumna('facturaAGuia', const Text('Factura → guía')),
                  _crearColumna('estadoEntrega', const Text('Estado de entrega')),
                ],
                rows: [
                  for (var i = 0; i < detalle.length; i++)
                    DataRow(
                      color: WidgetStateProperty.all(
                        i.isEven ? ColoresReporte.superficie : Colors.grey.shade50,
                      ),
                      cells: [
                        DataCell(
                          Container(
                            width: 6,
                            height: 24,
                            decoration: BoxDecoration(
                              color: PastelesEstadoReporteWidget.colorPorEstado(detalle[i].estado),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        DataCell(Text(detalle[i].ticketId, style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(Text(_fmtFecha(detalle[i].fechaEntrada))),
                        DataCell(Text(detalle[i].tipo)),
                        DataCell(Text(detalle[i].equipo.nombreLegible)),
                        DataCell(Text(resolverCliente(detalle[i].clienteId))),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: PastelesEstadoReporteWidget.colorPorEstado(detalle[i].estado).withAlpha(40),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              detalle[i].estado.etiqueta,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: PastelesEstadoReporteWidget.colorPorEstado(detalle[i].estado),
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            detalle[i].proformaExiste ? '✓' : '—',
                            style: TextStyle(
                              color: detalle[i].proformaExiste ? Colors.green.shade800 : Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        DataCell(Text(_fmtMonto(detalle[i].ovSubtotal))),
                        DataCell(Text(_fmtMonto(detalle[i].facturaSubtotal))),
                        DataCell(
                          Text(
                            _fmtMonto(detalle[i].diferencia),
                            style: TextStyle(
                              color: detalle[i].diferencia != null && detalle[i].diferencia! < 0
                                  ? Colors.red.shade700
                                  : (detalle[i].diferencia != null && detalle[i].diferencia! > 0
                                      ? Colors.green.shade800
                                      : Colors.black87),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        DataCell(Text(detalle[i].diasOvAFactura != null ? '${detalle[i].diasOvAFactura} d' : '—')),
                        DataCell(Text(_fmtFecha(detalle[i].entrega.fechaTerminado))),
                        DataCell(Text(_fmtFecha(detalle[i].entrega.fechaGuia))),
                        DataCell(Text(_fmtFecha(detalle[i].entrega.fechaFactura))),
                        DataCell(
                          Text(
                            detalle[i].entrega.tiempoFacturacionDias != null
                                ? (detalle[i].entrega.tiempoFacturacionEnCurso
                                    ? '${detalle[i].entrega.tiempoFacturacionDias} días · en curso'
                                    : (detalle[i].entrega.tiempoFacturacionDias == 1
                                        ? '1 día'
                                        : '${detalle[i].entrega.tiempoFacturacionDias} días'))
                                : '—',
                            style: TextStyle(
                              color: detalle[i].entrega.tiempoFacturacionEnCurso
                                  ? Colors.amber.shade800
                                  : null,
                              fontWeight: detalle[i].entrega.tiempoFacturacionEnCurso
                                  ? FontWeight.w600
                                  : null,
                            ),
                          ),
                        ),
                        DataCell(Text(detalle[i].entrega.diasGuiaAFactura != null
                            ? (detalle[i].entrega.diasGuiaAFactura == 1
                                ? '1 día'
                                : '${detalle[i].entrega.diasGuiaAFactura} días')
                            : '—')),
                        DataCell(Text(detalle[i].entrega.diasFacturaAGuia != null
                            ? (detalle[i].entrega.diasFacturaAGuia == 1
                                ? '1 día'
                                : '${detalle[i].entrega.diasFacturaAGuia} días')
                            : '—')),
                        DataCell(
                          Text(
                            switch (detalle[i].entrega.estado) {
                              EstadoEntrega.completo => 'Completo',
                              EstadoEntrega.faltaFactura =>
                                'Falta factura · ${detalle[i].entrega.diasEsperando ?? 0} ${(detalle[i].entrega.diasEsperando ?? 0) == 1 ? 'día' : 'días'}',
                              EstadoEntrega.faltaGuia =>
                                'Falta guía · ${detalle[i].entrega.diasEsperando ?? 0} ${(detalle[i].entrega.diasEsperando ?? 0) == 1 ? 'día' : 'días'}',
                              EstadoEntrega.sinGuiaNiFactura => 'Sin guía ni factura',
                              EstadoEntrega.noAplica => '—',
                            },
                            style: TextStyle(
                              fontWeight: detalle[i].entrega.estado == EstadoEntrega.completo
                                  ? FontWeight.w600
                                  : null,
                              color: switch (detalle[i].entrega.estado) {
                                EstadoEntrega.completo => Colors.green.shade800,
                                EstadoEntrega.faltaFactura || EstadoEntrega.faltaGuia => Colors.orange.shade800,
                                _ => null,
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
