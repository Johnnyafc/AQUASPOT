// lib/features/reportes/presentation/widgets/pasteles_estado_reporte_widget.dart
//
// Mismo estilo visual que la "dona interactiva" del Dashboard (pastel grande,
// leyenda con barra de progreso, panel de detalle debajo): al pasar el mouse
// se resalta y muestra el detalle; el clic filtra (nunca el solo pasar el
// mouse). El color de cada estado vive en `colorPorEstado`, que SÍ usan otros
// archivos (tabla_detalle_reporte_widget.dart): no cambiar su firma.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/reporte_semanal_entity.dart';

class PastelesEstadoReporteWidget extends StatelessWidget {
  final List<PastelEquipo> pasteles;
  final (TipoEquipo? equipo, EstadoFacturacion estado)? filtroPastel;
  final void Function(TipoEquipo? equipo, EstadoFacturacion estado) onTocarPastel;
  final VoidCallback? onScrollAlDetalle;

  const PastelesEstadoReporteWidget({
    super.key,
    required this.pasteles,
    required this.filtroPastel,
    required this.onTocarPastel,
    this.onScrollAlDetalle,
  });

  static const colorFacturado = Color(0xFF1BAF7A);
  static const colorConOvSinFacturar = Color(0xFFEDA100);
  static const colorProformadoSinOv = Color(0xFF2A78D6);
  static const colorSinProforma = Color(0xFFB4B2A9);

  static Color colorPorEstado(EstadoFacturacion estado) => switch (estado) {
        EstadoFacturacion.facturado => colorFacturado,
        EstadoFacturacion.conOvSinFacturar => colorConOvSinFacturar,
        EstadoFacturacion.proformadoSinOv => colorProformadoSinOv,
        EstadoFacturacion.sinProforma => colorSinProforma,
      };

  @override
  Widget build(BuildContext context) {
    if (pasteles.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ESTADO DE FACTURACIÓN POR EQUIPO',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, c) {
              final porFila = c.maxWidth >= 1150 ? 3 : (c.maxWidth >= 620 ? 2 : 1);
              final columnas = pasteles.length < porFila ? pasteles.length : porFila;
              final ancho = (c.maxWidth - 16.0 * (columnas - 1)) / columnas;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final p in pasteles)
                    SizedBox(
                      width: ancho,
                      child: _TarjetaPastel(
                        pastel: p,
                        filtroPastel: filtroPastel,
                        onTap: (estado) {
                          onTocarPastel(p.equipo, estado);
                          onScrollAlDetalle?.call();
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TarjetaPastel extends StatelessWidget {
  final PastelEquipo pastel;
  final (TipoEquipo? equipo, EstadoFacturacion estado)? filtroPastel;
  final ValueChanged<EstadoFacturacion> onTap;

  const _TarjetaPastel({
    required this.pastel,
    required this.filtroPastel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final titulo = pastel.equipo?.nombreLegible.toUpperCase() ?? 'GENERAL (TODOS)';
    final estaSeleccionado = filtroPastel != null && filtroPastel!.$1 == pastel.equipo;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAF7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: estaSeleccionado
              ? PastelesEstadoReporteWidget.colorPorEstado(filtroPastel!.$2).withAlpha(140)
              : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F3D56), letterSpacing: 0.4),
                ),
              ),
              Text('${pastel.total} req.', style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
            ],
          ),
          const Divider(height: 16),
          _DonaEstadoFacturacion(
            pastel: pastel,
            seleccionado: estaSeleccionado ? filtroPastel!.$2 : null,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _PorcionPastel {
  final EstadoFacturacion estado;
  final int cantidad;
  final double monto;
  const _PorcionPastel({required this.estado, required this.cantidad, required this.monto});
}

// Dona + leyenda, mismo comportamiento que la dona del Dashboard: pasar el
// mouse resalta y muestra el detalle; SOLO el clic (FlTapUpEvent) filtra.
class _DonaEstadoFacturacion extends StatefulWidget {
  final PastelEquipo pastel;
  final EstadoFacturacion? seleccionado;
  final ValueChanged<EstadoFacturacion> onTap;

  const _DonaEstadoFacturacion({
    required this.pastel,
    required this.seleccionado,
    required this.onTap,
  });

  @override
  State<_DonaEstadoFacturacion> createState() => _DonaEstadoFacturacionState();
}

class _DonaEstadoFacturacionState extends State<_DonaEstadoFacturacion> {
  int? _hover;

  void _setHover(int? i) {
    if (_hover != i) setState(() => _hover = i);
  }

  @override
  Widget build(BuildContext context) {
    final ps = [
      for (final estado in EstadoFacturacion.values)
        if ((widget.pastel.conteos[estado] ?? 0) > 0)
          _PorcionPastel(
            estado: estado,
            cantidad: widget.pastel.conteos[estado]!,
            monto: widget.pastel.montos[estado] ?? 0.0,
          ),
    ];

    if (ps.isEmpty) {
      return SizedBox(height: 120, child: Center(child: Text('Sin datos', style: TextStyle(color: Colors.grey.shade500))));
    }

    final total = ps.fold<int>(0, (s, p) => s + p.cantidad);
    final maxCantidad = ps.map((p) => p.cantidad).reduce((a, b) => a > b ? a : b);
    final selIdx = widget.seleccionado == null ? -1 : ps.indexWhere((p) => p.estado == widget.seleccionado);
    final hover = (_hover != null && _hover! < ps.length) ? _hover : null;
    final foco = hover ?? (selIdx >= 0 ? selIdx : null);
    String pct(int v) => total == 0 ? '0' : (v / total * 100).toStringAsFixed(0);
    String fmtMonto(double v) => '\$${v.toStringAsFixed(2)}';

    final dona = SizedBox(
      width: 170,
      height: 170,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 46,
              pieTouchData: PieTouchData(
                touchCallback: (event, respuesta) {
                  final idx = respuesta?.touchedSection?.touchedSectionIndex;
                  final valido = idx != null && idx >= 0 && idx < ps.length;
                  if (event is FlTapUpEvent && valido) widget.onTap(ps[idx].estado);
                  if (!event.isInterestedForInteractions || !valido) {
                    _setHover(null);
                    return;
                  }
                  _setHover(idx);
                },
              ),
              sections: [
                for (var i = 0; i < ps.length; i++)
                  PieChartSectionData(
                    value: ps[i].cantidad.toDouble(),
                    color: (selIdx >= 0 && selIdx != i)
                        ? PastelesEstadoReporteWidget.colorPorEstado(ps[i].estado).withAlpha(70)
                        : PastelesEstadoReporteWidget.colorPorEstado(ps[i].estado),
                    radius: i == foco ? 36.0 : 29.0,
                    title: total > 0 && ps[i].cantidad / total >= 0.08 ? '${pct(ps[i].cantidad)}%' : '',
                    titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
              ],
            ),
          ),
          IgnorePointer(
            child: SizedBox(
              width: 92,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: foco == null
                    ? [
                        Text('$total', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F3D56))),
                        Text('req.', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                      ]
                    : [
                        Text('${pct(ps[foco].cantidad)}%',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelesEstadoReporteWidget.colorPorEstado(ps[foco].estado))),
                        Text(ps[foco].estado.etiqueta,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: Color(0xFF0F3D56))),
                      ],
              ),
            ),
          ),
        ],
      ),
    );

    final leyenda = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < ps.length; i++)
          MouseRegion(
            onEnter: (_) => _setHover(i),
            onExit: (_) => _setHover(null),
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => widget.onTap(ps[i].estado),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: i == foco ? PastelesEstadoReporteWidget.colorPorEstado(ps[i].estado).withAlpha(26) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selIdx == i ? PastelesEstadoReporteWidget.colorPorEstado(ps[i].estado) : Colors.transparent,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: PastelesEstadoReporteWidget.colorPorEstado(ps[i].estado), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ps[i].estado.etiqueta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.black87)),
                          const SizedBox(height: 3),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: maxCantidad == 0 ? 0 : ps[i].cantidad / maxCantidad,
                              minHeight: 5,
                              color: PastelesEstadoReporteWidget.colorPorEstado(ps[i].estado),
                              backgroundColor: PastelesEstadoReporteWidget.colorPorEstado(ps[i].estado).withAlpha(30),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${ps[i].cantidad}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F3D56))),
                    SizedBox(
                      width: 34,
                      child: Text('${pct(ps[i].cantidad)}%', textAlign: TextAlign.right, style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600)),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    final panelDetalle = Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: foco == null ? Colors.grey.shade50 : PastelesEstadoReporteWidget.colorPorEstado(ps[foco].estado).withAlpha(18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: foco == null ? Colors.grey.shade200 : PastelesEstadoReporteWidget.colorPorEstado(ps[foco].estado).withAlpha(90),
        ),
      ),
      child: foco == null
          ? Text(
              'Pase el mouse por el gráfico o la lista para ver el detalle. Clic para filtrar.',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            )
          : Row(
              children: [
                Expanded(
                  child: Text(
                    '${ps[foco].estado.etiqueta}: ${ps[foco].cantidad} (${pct(ps[foco].cantidad)}%) · ${fmtMonto(ps[foco].monto)}',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: PastelesEstadoReporteWidget.colorPorEstado(ps[foco].estado)),
                  ),
                ),
                Text(
                  selIdx == foco ? 'Filtro activo' : 'Clic para filtrar',
                  style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
                ),
              ],
            ),
    );

    return LayoutBuilder(builder: (context, c) {
      final derecha = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [leyenda, panelDetalle]);
      if (c.maxWidth >= 420) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [dona, const SizedBox(width: 14), Expanded(child: derecha)],
        );
      }
      return Column(children: [Center(child: dona), const SizedBox(height: 10), derecha]);
    });
  }
}
