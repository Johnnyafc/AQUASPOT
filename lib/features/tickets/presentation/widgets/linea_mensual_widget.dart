// lib/features/tickets/presentation/widgets/linea_mensual_widget.dart
//
// 📈 Línea por mes del dashboard ("Días desde la orden de venta hasta la entrega" y "Aprobados
// por entregar al cierre de cada mes"). Un mes sin dato corta la línea: no se
// dibuja como cero.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../domain/services/analisis_tiempos_dashboard_service.dart';

class LineaMensualWidget extends StatelessWidget {
  final List<ValorMensual> meses;
  final Color color;

  /// Texto del detalle al tocar un mes (sin el nombre del mes).
  final String Function(ValorMensual) detalle;

  /// El último mes es el actual y va marcado "hasta hoy".
  final bool ultimoHastaHoy;

  const LineaMensualWidget({
    super.key,
    required this.meses,
    required this.color,
    required this.detalle,
    this.ultimoHastaHoy = false,
  });

  static const List<String> _nombres = [
    'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
  ];

  static String _etiqueta(DateTime m) => '${_nombres[m.month - 1]} ${(m.year % 100).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    if (meses.isEmpty) {
      return SizedBox(
        height: 220,
        child: Center(child: Text('Sin datos', style: TextStyle(color: Colors.grey.shade500))),
      );
    }
    final maximo = meses.map((m) => m.valor ?? 0).reduce((a, b) => a > b ? a : b);
    // Paso entero y redondo, para que el eje no repita números.
    final paso = [1, 2, 5, 10, 20, 25, 50, 100, 200, 500, 1000]
        .firstWhere((p) => maximo / p <= 4, orElse: () => (maximo / 4).ceil())
        .toDouble();
    final maxY = ((maximo * 1.1) / paso).ceil().clamp(1, 1 << 30) * paso;

    return LayoutBuilder(builder: (context, c) {
      final caben = ((c.maxWidth - 60) / 52).floor().clamp(1, 1000);
      final cadaCuantos = (meses.length / caben).ceil();
      return SizedBox(
        height: 220,
        child: LineChart(LineChartData(
          minX: -0.4,
          maxX: meses.length - 0.6,
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: paso,
            getDrawingHorizontalLine: (_) => FlLine(color: Colors.grey.shade200, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: paso,
                getTitlesWidget: (v, _) =>
                    Text(v.toInt().toString(), style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 38,
                interval: 1,
                minIncluded: false,
                maxIncluded: false,
                getTitlesWidget: (v, _) {
                  final i = v.round();
                  // Se cuenta desde el último mes, que siempre lleva su nombre.
                  if (i < 0 || i >= meses.length || (meses.length - 1 - i) % cadaCuantos != 0) {
                    return const SizedBox.shrink();
                  }
                  final hoy = ultimoHastaHoy && i == meses.length - 1;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      hoy ? '${_etiqueta(meses[i].mes)}\nhasta hoy' : _etiqueta(meses[i].mes),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 10, color: Colors.black87, height: 1.15),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              maxContentWidth: 220,
              getTooltipColor: (_) => const Color(0xFF0D2438),
              getTooltipItems: (puntos) => [
                for (final p in puntos)
                  () {
                    final i = p.x.round();
                    final m = meses[i];
                    final hoy = ultimoHastaHoy && i == meses.length - 1 ? ' (hasta hoy)' : '';
                    return LineTooltipItem(
                      '${_etiqueta(m.mes)}$hoy\n${detalle(m)}',
                      const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                    );
                  }(),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              color: color,
              barWidth: 2.5,
              spots: [
                for (var i = 0; i < meses.length; i++)
                  meses[i].valor == null ? FlSpot.nullSpot : FlSpot(i.toDouble(), meses[i].valor!),
              ],
              dotData: FlDotData(
                getDotPainter: (_, _, _, _) =>
                    FlDotCirclePainter(radius: 4, color: color, strokeColor: Colors.white, strokeWidth: 1.5),
              ),
            ),
          ],
        )),
      );
    });
  }
}
