// lib/features/tickets/presentation/widgets/dias_por_etapa_widget.dart
//
// 🔴 "Días por etapa, ticket por ticket": una columna por etapa y un punto
// por ticket. En rojo, el que supera el doble de la mediana de su etapa. Al
// tocar un punto se une su recorrido y se avisa a la página, que filtra el
// resto del dashboard.
//
// El eje de días va comprimido hacia arriba (raíz cuadrada): así un caso
// extremo se ve en su sitio sin aplastar a los demás contra el cero.

import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../domain/services/analisis_tiempos_dashboard_service.dart';

const Color _navy = Color(0xFF0D2438);
const Color _gris = Color(0xFF8A99A8);
const Color _rojo = Color(0xFFC8321F);

class DiasPorEtapaWidget extends StatelessWidget {
  final List<EtapaAnalizada> etapas;

  /// Cliente de cada ticket, para el detalle.
  final Map<String, String> clientes;
  final String? ticketSel;
  final String? etapaSel;

  /// Toque en un punto (la página decide si selecciona o quita).
  final ValueChanged<PuntoEtapa> alTocar;
  final VoidCallback alQuitar;

  const DiasPorEtapaWidget({
    super.key,
    required this.etapas,
    required this.clientes,
    required this.ticketSel,
    required this.etapaSel,
    required this.alTocar,
    required this.alQuitar,
  });

  static const double _alto = 330;
  static const double _anchoEje = 34;
  static const double _anchoMinimo = 84;
  static const double _radio = 3.5;

  static String duracion(double horas) {
    final min = (horas * 60).round();
    final d = min ~/ 1440, h = (min % 1440) ~/ 60, m = min % 60;
    if (d > 0) return '${d}d ${h}h';
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  /// Separa a los lados los puntos que quedarían encimados. Devuelve el
  /// desplazamiento en píxeles de cada uno.
  static List<double> _separar(List<double> alturas, double anchoColumna) {
    const paso = _radio * 2 + 1;
    final maximo = anchoColumna / 2 - _radio - 3;
    final orden = List.generate(alturas.length, (i) => i)..sort((a, b) => alturas[a].compareTo(alturas[b]));
    final salida = List.filled(alturas.length, 0.0);
    final puestos = <int>[];
    for (final i in orden) {
      var mejor = 0.0;
      var mejorLibre = -1.0;
      for (var k = 0; k == 0 || k * paso / 2 <= maximo; k++) {
        for (final x in k == 0 ? const [0.0] : [k * paso / 2, -k * paso / 2]) {
          var libre = double.infinity;
          for (final j in puestos) {
            final dx = salida[j] - x, dy = alturas[j] - alturas[i];
            libre = math.min(libre, math.sqrt(dx * dx + dy * dy));
          }
          // El primer sitio libre desde el centro; si no hay, el más holgado.
          if (libre > mejorLibre && mejorLibre < paso) {
            mejorLibre = libre;
            mejor = x;
          }
        }
        if (mejorLibre >= paso) break;
      }
      salida[i] = mejor;
      puestos.add(i);
    }
    return salida;
  }

  @override
  Widget build(BuildContext context) {
    if (etapas.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(child: Text('Sin datos', style: TextStyle(color: Colors.grey.shade500))),
      );
    }
    final atipicos = etapas.fold<int>(0, (n, e) => n + e.puntos.where(e.esAtipico).length);
    final sinComparar = etapas.where((e) => !e.comparable).map((e) => e.etapa).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _leyenda(atipicos),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, c) => _grafico(c.maxWidth)),
        if (sinComparar.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Aún no se marca en rojo en: ${sinComparar.join(', ')}. Hacen falta al menos '
              '${AnalisisTiemposDashboardService.minimoCerrados} tickets que ya hayan pasado por la etapa y una mediana mayor que cero.',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ),
        if (ticketSel != null) _detalle(),
      ],
    );
  }

  Widget _leyenda(int atipicos) {
    Widget item(Widget marca, String texto) => Row(mainAxisSize: MainAxisSize.min, children: [
          marca,
          const SizedBox(width: 6),
          Flexible(child: Text(texto, style: const TextStyle(fontSize: 11.5, color: _navy))),
        ]);
    Widget punto(Color relleno, Color borde) => Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: relleno, shape: BoxShape.circle, border: Border.all(color: borde, width: 2)),
        );
    return Wrap(spacing: 18, runSpacing: 6, children: [
      item(punto(_gris, _gris), 'Dentro de lo normal'),
      item(punto(_rojo, _rojo), 'Más del doble de la mediana de su etapa ($atipicos)'),
      item(punto(Colors.white, _gris), 'Hueco: sigue en esa etapa'),
      item(Container(width: 16, height: 2, color: _navy), 'Mediana de la etapa'),
    ]);
  }

  Widget _grafico(double ancho) {
    final anchoColumna = math.max(_anchoMinimo, (ancho - _anchoEje) / etapas.length);
    final anchoGrafico = anchoColumna * etapas.length;

    double altura(double horas) => math.sqrt(math.max(0, horas) / 24);
    final maxDias = etapas.expand((e) => e.puntos).map((p) => p.dias).fold<double>(1, math.max);
    final maxY = math.sqrt(maxDias) * 1.07;
    final minY = -maxY * 0.03;
    double pixeles(double y) => (y - minY) / (maxY - minY) * _alto;

    // Marcas del eje: valores fáciles de leer que no se encimen.
    final marcas = <int>[];
    for (final d in const [0, 1, 3, 7, 15, 30, 60, 90, 180, 365, 730]) {
      if (d > maxDias * 1.07) break;
      if (marcas.isEmpty || pixeles(math.sqrt(d)) - pixeles(math.sqrt(marcas.last)) >= 20) marcas.add(d);
    }

    final puntos = <({PuntoEtapa punto, double x, double y, bool atipico})>[];
    for (var i = 0; i < etapas.length; i++) {
      final e = etapas[i];
      final alturas = [for (final p in e.puntos) altura(p.horas)];
      final corrido = _separar([for (final y in alturas) pixeles(y)], anchoColumna);
      for (var k = 0; k < e.puntos.length; k++) {
        puntos.add((
          punto: e.puntos[k],
          x: i + corrido[k] / anchoColumna,
          y: alturas[k],
          atipico: e.esAtipico(e.puntos[k]),
        ));
      }
    }
    // El orden de la lista no depende del ticket elegido: el globo del mouse
    // recuerda la posición del punto y mostraría otro. Lo que va encima se
    // decide con renderPriority.
    final recorrido = puntos.where((p) => p.punto.ticketId == ticketSel).toList()..sort((a, b) => a.x.compareTo(b.x));

    final spots = [
      for (final p in puntos)
        () {
          final elegido = p.punto.ticketId == ticketSel;
          final base = p.atipico ? _rojo : _gris;
          final color = ticketSel != null && !elegido ? base.withValues(alpha: 0.3) : base;
          final foco = elegido && p.punto.etapa == etapaSel;
          return ScatterSpot(
            p.x,
            p.y,
            renderPriority: elegido ? 2 : (p.atipico ? 1 : 0),
            dotPainter: FlDotCirclePainter(
              radius: foco ? _radio + 3 : (elegido ? _radio + 1.5 : _radio),
              color: p.punto.abierta ? Colors.white : color,
              strokeColor: foco && !p.punto.abierta ? _navy : color,
              strokeWidth: p.punto.abierta || foco ? 2 : 0,
            ),
          );
        }(),
    ];

    const sinTitulos = FlTitlesData(show: false);
    // Cuadrícula debajo de los puntos; medianas y recorrido, encima.
    LineChart lineas(List<LineChartBarData> trazos) => LineChart(
          LineChartData(
            minX: -0.5,
            maxX: etapas.length - 0.5,
            minY: minY,
            maxY: maxY,
            titlesData: sinTitulos,
            borderData: FlBorderData(show: false),
            gridData: const FlGridData(show: false),
            lineTouchData: const LineTouchData(enabled: false),
            lineBarsData: trazos,
          ),
          duration: Duration.zero,
        );
    final fondo = lineas([
      for (final d in marcas)
        LineChartBarData(
          spots: [FlSpot(-0.5, math.sqrt(d)), FlSpot(etapas.length - 0.5, math.sqrt(d))],
          color: Colors.grey.shade200,
          barWidth: 1,
          dotData: const FlDotData(show: false),
        ),
    ]);
    final encima = lineas([
      for (var i = 0; i < etapas.length; i++)
        if (etapas[i].medianaHoras case final m?)
          LineChartBarData(
            spots: [FlSpot(i - 0.46, altura(m)), FlSpot(i + 0.46, altura(m))],
            color: _navy.withValues(alpha: ticketSel == null ? 1 : 0.35),
            barWidth: 2,
            dotData: const FlDotData(show: false),
          ),
      if (recorrido.length > 1)
        LineChartBarData(
          spots: [for (final p in recorrido) FlSpot(p.x, p.y)],
          color: _navy,
          barWidth: 2,
          dotData: const FlDotData(show: false),
        ),
    ]);

    final frente = ScatterChart(
      ScatterChartData(
        minX: -0.5,
        maxX: etapas.length - 0.5,
        minY: minY,
        maxY: maxY,
        titlesData: sinTitulos,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: false),
        scatterSpots: spots,
        scatterTouchData: ScatterTouchData(
          touchSpotThreshold: 5,
          mouseCursorResolver: (_, r) =>
              r?.touchedSpot == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
          touchCallback: (evento, r) {
            final i = r?.touchedSpot?.spotIndex;
            if (evento is FlTapUpEvent && i != null && i < puntos.length) alTocar(puntos[i].punto);
          },
          touchTooltipData: ScatterTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            maxContentWidth: 220,
            getTooltipColor: (_) => _navy,
            getTooltipItems: (spot) {
              final i = spots.indexWhere((s) => s.x == spot.x && s.y == spot.y);
              if (i < 0) return null;
              final p = puntos[i].punto;
              return ScatterTooltipItem(
                '${p.ticketId}\n${p.etapa}: ${duracion(p.horas)}${p.abierta ? ' (sigue ahí)' : ''}',
                textStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
              );
            },
          ),
        ),
      ),
      duration: Duration.zero,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _anchoEje,
          height: _alto,
          child: Stack(clipBehavior: Clip.none, children: [
            for (final d in marcas)
              Positioned(
                bottom: pixeles(math.sqrt(d)) - 7,
                right: 6,
                child: Text('$d d', style: const TextStyle(fontSize: 10, height: 1.4, color: Colors.grey)),
              ),
          ]),
        ),
        Expanded(
          child: _DeslizableALosLados(
            child: SizedBox(
              width: anchoGrafico,
              child: Column(children: [
                SizedBox(height: _alto, child: Stack(children: [fondo, frente, IgnorePointer(child: encima)])),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final e in etapas)
                    SizedBox(
                      width: anchoColumna,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(children: [
                          Text(e.etapa,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: _navy)),
                          const SizedBox(height: 2),
                          Text(
                            '${e.puntos.length} ${e.puntos.length == 1 ? 'ticket' : 'tickets'}\n'
                            '${e.medianaHoras == null ? 'sin mediana' : 'mediana ${duracion(e.medianaHoras!)}'}',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 9.5, color: Colors.grey.shade700, height: 1.25),
                          ),
                        ]),
                      ),
                    ),
                ]),
              ]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detalle() {
    final etapa = etapas.where((e) => e.etapa == etapaSel).firstOrNull;
    final punto = etapa?.puntos.where((p) => p.ticketId == ticketSel).firstOrNull;
    final cliente = (clientes[ticketSel] ?? '').trim();
    final atipico = punto != null && etapa!.esAtipico(punto);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F5F6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(cliente.isEmpty ? ticketSel! : '$ticketSel · $cliente',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _navy)),
          if (punto != null) ...[
            const SizedBox(height: 4),
            Text(
              '${punto.etapa}: ${punto.abierta ? 'lleva' : 'tardó'} ${duracion(punto.horas)}. '
              '${etapa!.medianaHoras == null ? 'Aún no hay mediana de la etapa.' : 'Mediana de la etapa: ${duracion(etapa.medianaHoras!)}.'}',
              style: const TextStyle(fontSize: 12, color: _navy),
            ),
            if (atipico)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text('Fuera de lo normal: supera el doble de la mediana.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _rojo)),
              ),
          ],
          const SizedBox(height: 2),
          Text('La línea une sus etapas. El resto del dashboard muestra solo este ticket.',
              style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700)),
          TextButton.icon(
            onPressed: alQuitar,
            style: TextButton.styleFrom(foregroundColor: const Color(0xFF0F6E6B), padding: EdgeInsets.zero),
            icon: const Icon(Icons.close, size: 16),
            label: const Text('Quitar filtro'),
          ),
        ],
      ),
    );
  }
}

/// En pantallas angostas las etapas no caben: se desplazan a los lados, con la
/// barra siempre visible para que se note que hay más.
class _DeslizableALosLados extends StatefulWidget {
  final Widget child;

  const _DeslizableALosLados({required this.child});

  @override
  State<_DeslizableALosLados> createState() => _DeslizableALosLadosState();
}

class _DeslizableALosLadosState extends State<_DeslizableALosLados> {
  final ScrollController _controlador = ScrollController();

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
        controller: _controlador,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _controlador,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: 10),
          child: widget.child,
        ),
      );
}
