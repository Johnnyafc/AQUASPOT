// lib/features/reportes/presentation/widgets/tabla_garantias_reporte_widget.dart
import 'package:flutter/material.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/tabla_desplazable_widget.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/reporte_semanal_entity.dart';
import 'colores_reporte.dart';

class TablaGarantiasReporteWidget extends StatelessWidget {
  final String titulo;
  final String etiquetaAprobadas;
  final Map<TipoEquipo, ResumenReporte> porEquipo;

  const TablaGarantiasReporteWidget({
    super.key,
    required this.titulo,
    required this.etiquetaAprobadas,
    required this.porEquipo,
  });

  static String _fmt(double valor) => '\$${valor.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    if (porEquipo.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo.toUpperCase(),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              alignment: Alignment.centerLeft,
              child: const Text(
                'Sin garantías de este tipo en el rango.',
                style: TextStyle(
                  color: ColoresReporte.textoSecundario,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final entries = porEquipo.entries.toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo.toUpperCase(),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          TablaDesplazableWidget(
            anchoMinimo: 1200,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(ColoresReporte.primario),
              headingTextStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              columns: [
                const DataColumn(label: Text('Equipo')),
                const DataColumn(label: Text('Entraron'), numeric: true),
                const DataColumn(label: Text('Con proforma'), numeric: true),
                const DataColumn(label: Text('Con OV'), numeric: true),
                const DataColumn(label: Text('Facturados'), numeric: true),
                const DataColumn(label: Text(r'$ OV'), numeric: true),
                const DataColumn(label: Text(r'$ Facturado'), numeric: true),
                const DataColumn(label: Text(r'$ Por facturar'), numeric: true),
                DataColumn(
                  label: Text('Aprobadas ($etiquetaAprobadas)'),
                  numeric: true,
                ),
                const DataColumn(
                  label: Text('Rechazadas (Cliente)'),
                  numeric: true,
                ),
                const DataColumn(label: Text('Sin dictaminar'), numeric: true),
                const DataColumn(
                  label: Text('Con reporte técnico'),
                  numeric: true,
                ),
              ],
              rows: [
                for (var i = 0; i < entries.length; i++)
                  DataRow(
                    color: WidgetStateProperty.all(
                      i.isEven
                          ? ColoresReporte.superficie
                          : Colors.grey.shade50,
                    ),
                    cells: [
                      DataCell(Text(
                        entries[i].key.nombreLegible,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      )),
                      DataCell(Text('${entries[i].value.entraron}')),
                      DataCell(Text('${entries[i].value.conProforma}')),
                      DataCell(Text('${entries[i].value.conOv}')),
                      DataCell(Text('${entries[i].value.facturados}')),
                      DataCell(Text(_fmt(entries[i].value.montoOv))),
                      DataCell(Text(_fmt(entries[i].value.montoFacturado))),
                      DataCell(Text(_fmt(entries[i].value.porFacturar))),
                      DataCell(Text('${entries[i].value.aprobadas}')),
                      DataCell(Text('${entries[i].value.rechazadas}')),
                      DataCell(Text('${entries[i].value.sinDictaminar}')),
                      DataCell(Text('${entries[i].value.conReporteTecnico}')),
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
