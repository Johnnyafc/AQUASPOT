// lib/features/tickets/presentation/widgets/dashboard_comun_widgets.dart
//
// 🧱 Piezas de los dashboards de Mantenimiento interno y Venta de repuestos:
// marco de la página, tarjetas, barras y tablas que caben en el celular.

import 'package:flutter/material.dart';
import '../../domain/services/periodo_dashboard_service.dart';

const Color _navy = Color(0xFF0D2438);
const Color azulDash = Color(0xFF257DE0);
const Color naranjaDash = Color(0xFFF47230);
const Color _gris = Color(0xFF666666);
const Color _linea = Color(0xFFE7E7E7);

/// Textos de los números. Sin dato: "—", nunca 0.
class FormatoDash {
  FormatoDash._();

  static const String sinDato = '—';
  static const List<String> _meses = [
    'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
  ];

  /// Un decimal, con coma. Lo que existe pero redondea a cero va como "< 0,1".
  static String dias(double? d) {
    if (d == null) return sinDato;
    if (d > 0 && d < 0.05) return '< 0,1';
    return d.toStringAsFixed(1).replaceAll('.', ',');
  }

  static String diasConUnidad(double d) => '${dias(d)} ${dias(d) == '1,0' ? 'día' : 'días'}';
  static String entero(double? d) => d == null ? sinDato : d.round().toString();
  static String porcentaje(double? p) => p == null ? sinDato : '${p.round()} %';

  static String cantidad(double? c) {
    if (c == null) return sinDato;
    if (c == c.roundToDouble()) return c.toInt().toString();
    return c.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll('.', ',');
  }

  static String mes(DateTime m, {bool conAnio = false}) =>
      conAnio ? '${_meses[m.month - 1]} ${(m.year % 100).toString().padLeft(2, '0')}' : _meses[m.month - 1];
}

/// Página: título, selector, filtros, indicadores y tarjetas.
class PaginaDash extends StatelessWidget {
  final String titulo;
  final PreferredSizeWidget? selector;
  final List<Widget> filtros;
  final List<Widget> indicadores;
  final List<Widget> tarjetas;

  const PaginaDash({
    super.key,
    required this.titulo,
    this.selector,
    required this.filtros,
    required this.indicadores,
    required this.tarjetas,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F6),
      appBar: AppBar(
        title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        bottom: selector,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: LayoutBuilder(builder: (context, c) {
              final ancho = c.maxWidth;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(spacing: 12, runSpacing: 12, children: [
                    for (final f in filtros) SizedBox(width: ancho < 560 ? (ancho - 12) / 2 : 250, child: f),
                  ]),
                  const SizedBox(height: 14),
                  _rejilla(indicadores, ancho >= 900 ? 4 : 2),
                  const SizedBox(height: 12),
                  _tarjetas(ancho),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  static Widget _rejilla(List<Widget> hijos, int columnas) => Column(children: [
        for (var i = 0; i < hijos.length; i += columnas) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var j = i; j < i + columnas; j++) ...[
                if (j > i) const SizedBox(width: 12),
                Expanded(child: j < hijos.length ? hijos[j] : const SizedBox()),
              ],
            ]),
          ),
        ],
      ]);

  /// Dos por fila; las anchas ocupan toda la fila. En celular, una por fila.
  Widget _tarjetas(double ancho) {
    final filas = <Widget>[];
    Widget? pendiente;
    void cerrar() {
      if (pendiente != null) filas.add(pendiente!);
      pendiente = null;
    }

    for (final t in tarjetas) {
      if (ancho < 800 || (t is TarjetaDash && t.ancha)) {
        cerrar();
        filas.add(t);
      } else if (pendiente == null) {
        pendiente = t;
      } else {
        filas.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: pendiente!),
          const SizedBox(width: 12),
          Expanded(child: t),
        ]));
        pendiente = null;
      }
    }
    cerrar();
    return Column(children: [
      for (final f in filas) Padding(padding: const EdgeInsets.only(bottom: 12), child: f),
    ]);
  }
}

class FiltroDash<T> extends StatelessWidget {
  final String etiqueta;
  final T valor;
  final List<(T, String)> opciones;
  final ValueChanged<T> onElegir;

  const FiltroDash({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.opciones,
    required this.onElegir,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: valor,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: etiqueta,
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      items: [
        for (final (v, texto) in opciones)
          DropdownMenuItem(value: v, child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
      onChanged: (v) => onElegir(v as T),
    );
  }
}

BoxDecoration _marco() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
    );

class IndicadorDash extends StatelessWidget {
  final String titulo;
  final String valor;
  final String unidad;
  final String nota;

  const IndicadorDash({super.key, required this.titulo, required this.valor, this.unidad = '', required this.nota});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _marco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo, style: const TextStyle(fontSize: 12, color: _gris)),
        Text.rich(TextSpan(children: [
          TextSpan(text: valor, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _navy)),
          if (unidad.isNotEmpty && valor != FormatoDash.sinDato)
            TextSpan(text: ' $unidad', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ])),
        Text(nota, style: const TextStyle(fontSize: 12, color: _gris)),
      ]),
    );
  }
}

class TarjetaDash extends StatelessWidget {
  final String titulo;
  final String nota;
  final bool ancha;

  /// null = no hay datos.
  final Widget? child;

  const TarjetaDash({super.key, required this.titulo, required this.nota, this.ancha = false, required this.child});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: _marco(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _navy)),
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 10),
            child: Text(nota, style: const TextStyle(fontSize: 12, color: _gris)),
          ),
          child ??
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Sin datos en este periodo.', style: TextStyle(color: _gris)),
              ),
        ]),
      ),
    );
  }
}

class BarraDash {
  final String nombre;
  final String? detalle;
  final double valor;
  final String texto;
  const BarraDash(this.nombre, this.valor, this.texto, {this.detalle});
}

/// Barras horizontales: nombre, barra y valor.
class BarrasDash extends StatelessWidget {
  final List<BarraDash> barras;
  const BarrasDash(this.barras, {super.key});

  @override
  Widget build(BuildContext context) {
    final maximo = barras.fold(0.0, (m, b) => b.valor > m ? b.valor : m);
    return Column(children: [
      for (final b in barras)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Expanded(
              flex: 38,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.nombre, style: const TextStyle(fontSize: 13)),
                if (b.detalle != null) Text(b.detalle!, style: const TextStyle(fontSize: 11.5, color: _gris)),
              ]),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 40,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: maximo == 0 ? 0 : b.valor / maximo,
                  child: Container(
                    height: 14,
                    decoration: const BoxDecoration(
                      color: azulDash,
                      borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(width: 78, child: Text(b.texto, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13))),
          ]),
        ),
    ]);
  }
}

/// Barras de los días promedio por etapa.
Widget? barrasPorEtapa(List<EtapaPromedio> etapas) => etapas.isEmpty
    ? null
    : BarrasDash([for (final e in etapas) BarraDash(e.etapa, e.dias, FormatoDash.diasConUnidad(e.dias))]);

/// Dos barras por mes con su leyenda. Si no caben, se desliza de lado y
/// empieza mostrando el mes más reciente.
class BarrasPorMesDash extends StatelessWidget {
  final List<ParMensual> meses;
  final String primero;
  final String segundo;
  const BarrasPorMesDash({super.key, required this.meses, required this.primero, required this.segundo});

  @override
  Widget build(BuildContext context) {
    final maximo = meses.fold(1, (m, x) => [m, x.primero, x.segundo].reduce((a, b) => a > b ? a : b));
    final conAnio = meses.first.mes.year != meses.last.mes.year;
    Widget barra(int v, Color color) => Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (v > 0) Text('$v', style: const TextStyle(fontSize: 11, color: _gris)),
          Container(
            width: 11,
            height: 140.0 * v / maximo,
            decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
          ),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 14, runSpacing: 4, children: [
        for (final (texto, color) in [(primero, naranjaDash), (segundo, azulDash)])
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, color: color),
            const SizedBox(width: 5),
            Text(texto, style: const TextStyle(fontSize: 12, color: _gris)),
          ]),
      ]),
      const SizedBox(height: 8),
      LayoutBuilder(builder: (context, c) {
        final minimo = conAnio ? 38.0 : 26.0;
        final ancho = c.maxWidth / meses.length < minimo ? minimo : c.maxWidth / meses.length;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          child: Row(children: [
            for (final m in meses)
              Tooltip(
                message: '${FormatoDash.mes(m.mes, conAnio: true)}\n$primero: ${m.primero}\n$segundo: ${m.segundo}',
                child: SizedBox(
                  width: ancho,
                  child: Column(children: [
                    Container(
                      height: 162,
                      alignment: Alignment.bottomCenter,
                      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFC2C2C2)))),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [barra(m.primero, naranjaDash), const SizedBox(width: 2), barra(m.segundo, azulDash)],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      FormatoDash.mes(m.mes, conAnio: conAnio),
                      maxLines: 1,
                      style: const TextStyle(fontSize: 10.5, color: _gris),
                    ),
                  ]),
                ),
              ),
          ]),
        );
      }),
    ]);
  }
}

class ColumnaDash {
  final String titulo;
  final int flex;
  final bool izquierda;
  const ColumnaDash(this.titulo, {this.flex = 2, this.izquierda = false});
}

class FilaDash {
  final List<String> celdas;
  final VoidCallback? onTap;
  const FilaDash(this.celdas, {this.onTap});
}

/// Tabla que siempre cabe: el texto baja de línea en vez de salirse. Con
/// [fichas], en celular cada fila se muestra como ficha (tablas de muchas
/// columnas). Muestra las primeras filas y un botón para ver todas.
class TablaDash extends StatefulWidget {
  final List<ColumnaDash> columnas;
  final List<FilaDash> filas;
  final bool fichas;
  static const int alInicio = 10;

  const TablaDash({super.key, required this.columnas, required this.filas, this.fichas = false});

  @override
  State<TablaDash> createState() => _TablaDashState();
}

class _TablaDashState extends State<TablaDash> {
  bool _todas = false;

  @override
  Widget build(BuildContext context) {
    final filas = _todas ? widget.filas : widget.filas.take(TablaDash.alInicio).toList();
    return LayoutBuilder(builder: (context, c) {
      final fichas = widget.fichas && c.maxWidth < 600;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!fichas)
          _fila([for (final x in widget.columnas) x.titulo],
              const TextStyle(fontSize: 12, color: _gris, fontWeight: FontWeight.w600)),
        for (final f in filas)
          InkWell(
            onTap: f.onTap,
            child: fichas
                ? _ficha(f.celdas)
                : _fila(f.celdas, const TextStyle(fontSize: 13), enlace: f.onTap != null),
          ),
        if (widget.filas.length > TablaDash.alInicio)
          TextButton(
            onPressed: () => setState(() => _todas = !_todas),
            child: Text(_todas ? 'Ver menos' : 'Ver todas (${widget.filas.length})'),
          ),
      ]);
    });
  }

  Widget _fila(List<String> celdas, TextStyle estilo, {bool enlace = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _linea))),
        child: Row(children: [
          for (final (i, x) in widget.columnas.indexed)
            Expanded(
              flex: x.flex,
              child: Padding(
                padding: EdgeInsets.only(left: i == 0 ? 0 : 10),
                child: Text(
                  celdas[i],
                  textAlign: x.izquierda ? TextAlign.left : TextAlign.right,
                  style: enlace && i == 0
                      ? estilo.copyWith(color: const Color(0xFF005A9C), fontWeight: FontWeight.w600)
                      : estilo,
                ),
              ),
            ),
        ]),
      );

  Widget _ficha(List<String> celdas) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _linea))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text([for (final (i, x) in widget.columnas.indexed) if (x.izquierda) celdas[i]].join(' · '),
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          for (final (i, x) in widget.columnas.indexed)
            if (!x.izquierda)
              Row(children: [
                Expanded(child: Text(x.titulo, style: const TextStyle(fontSize: 12.5, color: _gris))),
                Text(celdas[i], style: const TextStyle(fontSize: 13)),
              ]),
        ]),
      );
}

/// Filtro de periodo, igual en los dos dashboards.
class FiltroPeriodoDash extends StatelessWidget {
  final PeriodoDashboard valor;
  final ValueChanged<PeriodoDashboard> onElegir;
  const FiltroPeriodoDash({super.key, required this.valor, required this.onElegir});

  @override
  Widget build(BuildContext context) => FiltroDash<PeriodoDashboard>(
        etiqueta: 'Periodo',
        valor: valor,
        opciones: [for (final p in PeriodoDashboard.values) (p, p.etiqueta)],
        onElegir: onElegir,
      );
}
