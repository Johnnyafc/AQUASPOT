// lib/features/reportes/presentation/widgets/tabla_pendientes_facturar_widget.dart
import 'package:flutter/material.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/tabla_desplazable_widget.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/reporte_semanal_entity.dart';
import '../../domain/services/reporte_semanal_service.dart';
import 'colores_reporte.dart';
import 'encabezado_filtrable_widget.dart';
import 'resumen_filtros_tabla_widget.dart';

class TablaPendientesFacturarWidget extends StatelessWidget {
  final List<PendienteFacturar> pendientes;
  final double totalMonto;
  final String Function(String id) resolverCliente;
  final ControlFiltrosTabla<PendienteFacturar>? control;

  const TablaPendientesFacturarWidget({
    super.key,
    required this.pendientes,
    required this.totalMonto,
    required this.resolverCliente,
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
          label: EncabezadoFiltrable<PendienteFacturar>(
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
                'PENDIENTES DE FACTURAR (${pendientes.length})',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
              Text(
                'Total: ${_fmtMonto(totalMonto)}',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.orange.shade900),
              ),
            ],
          ),
          if (control != null) ...[
            const SizedBox(height: 4),
            ResumenFiltrosTablaWidget<PendienteFacturar>(control: control!),
          ],
          const SizedBox(height: 8),
          if (pendientes.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              child: const Text(
                'No hay tickets pendientes de facturar.',
                style: TextStyle(color: ColoresReporte.textoSecundario, fontSize: 13),
              ),
            )
          else
            TablaDesplazableWidget(
              anchoMinimo: 760,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(ColoresReporte.primario),
                headingTextStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                columns: [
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
                  _crearColumna('equipo', const Text('Equipo')),
                  _crearColumna('cliente', const Text('Cliente')),
                  _crearColumna('estadoActual', const Text('Estado actual')),
                  _crearColumna('ovNumeros', const Text('N.º OV')),
                  _crearColumna('ovFecha', const Text('Fecha OV')),
                  _crearColumna('ovSubtotal', const Text(r'$ OV'), numeric: true),
                  _crearColumna(
                    'diasSinFacturar',
                    Tooltip(
                      message: ReporteSemanalService.textoAyuda['diasSinFacturar'] ?? '',
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Días sin facturar'),
                          SizedBox(width: 4),
                          Icon(Icons.info_outline, size: 14, color: Colors.white70),
                        ],
                      ),
                    ),
                    numeric: true,
                  ),
                ],
                rows: [
                  for (var i = 0; i < pendientes.length; i++)
                    DataRow(
                      color: pendientes[i].alerta
                          ? WidgetStateProperty.all(Colors.red.shade50)
                          : WidgetStateProperty.all(
                              i.isEven ? ColoresReporte.superficie : Colors.grey.shade50,
                            ),
                      cells: [
                        DataCell(Text(pendientes[i].ticketId, style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(Text(_fmtFecha(pendientes[i].fechaEntrada))),
                        DataCell(Text(pendientes[i].equipo.nombreLegible)),
                        DataCell(Text(resolverCliente(pendientes[i].clienteId))),
                        DataCell(Text(pendientes[i].estadoActual.nombreLegible)),
                        DataCell(Text(pendientes[i].ovNumeros.isEmpty ? '—' : pendientes[i].ovNumeros.join(', '))),
                        DataCell(Text(_fmtFecha(pendientes[i].ovFecha))),
                        DataCell(Text(_fmtMonto(pendientes[i].ovSubtotal))),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (pendientes[i].alerta) ...[
                                Icon(Icons.warning_amber_rounded, size: 16, color: Colors.red.shade700),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                pendientes[i].diasSinFacturar != null ? '${pendientes[i].diasSinFacturar} d' : '—',
                                style: TextStyle(
                                  color: pendientes[i].alerta ? Colors.red.shade700 : Colors.black87,
                                  fontWeight: pendientes[i].alerta ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  // Fila Total
                  DataRow(
                    color: WidgetStateProperty.all(Colors.grey.shade100),
                    cells: [
                      const DataCell(Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold))),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      DataCell(Text(_fmtMonto(totalMonto), style: const TextStyle(fontWeight: FontWeight.bold))),
                      const DataCell(Text('')),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Nota: montos con IVA (Valor Total) · diferencia = facturado - OV.',
            style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
