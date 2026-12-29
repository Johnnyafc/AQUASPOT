// lib/features/reportes/presentation/widgets/tabla_por_equipo_reporte_widget.dart
import 'package:flutter/material.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/tabla_desplazable_widget.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/reporte_semanal_entity.dart';
import 'colores_reporte.dart';

class TablaPorEquipoReporteWidget extends StatelessWidget {
  final Map<TipoEquipo, ResumenReporte> porEquipo;
  final ResumenReporte total;

  const TablaPorEquipoReporteWidget({
    super.key,
    required this.porEquipo,
    required this.total,
  });

  static String _fmt(double valor) => '\$${valor.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    if (porEquipo.isEmpty) return const SizedBox.shrink();

    final entries = porEquipo.entries.toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'RESUMEN FINANCIERO POR EQUIPO',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5),
          ),
          const SizedBox(height: 8),
          TablaDesplazableWidget(
            anchoMinimo: 980,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(ColoresReporte.primario),
              headingTextStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              columns: [
                const DataColumn(label: Text('Equipo')),
                const DataColumn(label: Text('Entraron'), numeric: true),
                const DataColumn(label: Text('Con proforma'), numeric: true),
                const DataColumn(label: Text('Con OV'), numeric: true),
                const DataColumn(label: Text('Facturados'), numeric: true),
                const DataColumn(label: Text(r'$ OV'), numeric: true),
                const DataColumn(label: Text(r'$ Facturado'), numeric: true),
                const DataColumn(label: Text(r'$ Por facturar'), numeric: true),
                const DataColumn(label: Text('Con reporte técnico'), numeric: true),
              ],
              rows: [
                for (var i = 0; i < entries.length; i++) ...[
                  DataRow(
                    color: WidgetStateProperty.all(
                      i.isEven ? ColoresReporte.superficie : Colors.grey.shade50,
                    ),
                    cells: [
                      DataCell(Text(entries[i].key.nombreLegible, style: const TextStyle(fontWeight: FontWeight.w500))),
                      DataCell(Text('${entries[i].value.entraron}')),
                      DataCell(Text('${entries[i].value.conProforma}')),
                      DataCell(Text('${entries[i].value.conOv}')),
                      DataCell(Text('${entries[i].value.facturados}')),
                      DataCell(Text(_fmt(entries[i].value.montoOv))),
                      DataCell(Text(_fmt(entries[i].value.montoFacturado))),
                      DataCell(Text(_fmt(entries[i].value.porFacturar))),
                      DataCell(Text('${entries[i].value.conReporteTecnico}')),
                    ],
                  ),
                ],
                // Fila Total
                DataRow(
                  color: WidgetStateProperty.all(Colors.grey.shade100),
                  cells: [
                    const DataCell(Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('${total.entraron}', style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('${total.conProforma}', style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('${total.conOv}', style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('${total.facturados}', style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text(_fmt(total.montoOv), style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text(_fmt(total.montoFacturado), style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text(_fmt(total.porFacturar), style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('${total.conReporteTecnico}', style: const TextStyle(fontWeight: FontWeight.bold))),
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

