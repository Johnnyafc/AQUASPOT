// lib/features/tickets/presentation/widgets/tabla_desplazable_widget.dart
//
// 📱 Tablas responsivas para celular y escritorio:
// - Permite arrastre y scroll horizontal fluido con mouse, rueda (Shift/Trackpad) y flechas.
// - Conserva SelectionArea para seleccionar texto con el mouse (Ctrl+C / clic derecho).
// - Provee barra superior/inferior de navegación rápida con botones ◀ y ▶.

import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class _MouseTouchScrollBehavior extends MaterialScrollBehavior {
  const _MouseTouchScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class TablaDesplazableWidget extends StatefulWidget {
  final Widget child;
  final double anchoMinimo;
  final bool mostrarControlesDesplazamiento;

  const TablaDesplazableWidget({
    super.key,
    required this.child,
    this.anchoMinimo = 560,
    this.mostrarControlesDesplazamiento = true,
  });

  @override
  State<TablaDesplazableWidget> createState() => _TablaDesplazableWidgetState();
}

class _TablaDesplazableWidgetState extends State<TablaDesplazableWidget> {
  late final ScrollController _scrollController;
  bool _arrastrando = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _desplazar(double delta) {
    if (!_scrollController.hasClients) return;
    final destino = (_scrollController.offset + delta).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.animateTo(
      destino,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Widget _buildBarraArrastre() {
    return Container(
      key: const Key('barra_arrastre_horizontal_tabla'),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.blueGrey.shade200),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 14),
            tooltip: 'Desplazar a la izquierda',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: () => _desplazar(-220),
          ),
          Expanded(
            child: MouseRegion(
              cursor: _arrastrando ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => setState(() => _arrastrando = true),
                onHorizontalDragEnd: (_) => setState(() => _arrastrando = false),
                onHorizontalDragCancel: () => setState(() => _arrastrando = false),
                onHorizontalDragUpdate: (details) {
                  if (!_scrollController.hasClients) return;
                  final nuevoOffset = (_scrollController.offset - details.delta.dx).clamp(
                    0.0,
                    _scrollController.position.maxScrollExtent,
                  );
                  _scrollController.jumpTo(nuevoOffset);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.swap_horiz, size: 16, color: Colors.blueGrey.shade700),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '⇄ Arrastra aquí con el mouse o usa las flechas para desplazar la tabla',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.blueGrey.shade800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 14),
            tooltip: 'Desplazar a la derecha',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: () => _desplazar(220),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final necesitaScroll = constraints.maxWidth < widget.anchoMinimo;
        final mostrarBarra = widget.mostrarControlesDesplazamiento &&
            (necesitaScroll || widget.anchoMinimo >= 700);

        final anchoEfectivo = math.max(constraints.maxWidth, widget.anchoMinimo);

        Widget tabla = ConstrainedBox(
          constraints: BoxConstraints(minWidth: anchoEfectivo),
          child: widget.child,
        );

        // Envuelve la tabla en SelectionArea para que se pueda seleccionar y copiar texto con el mouse
        tabla = SelectionArea(child: tabla);

        if (!necesitaScroll && widget.anchoMinimo < 700) {
          return tabla;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (mostrarBarra) _buildBarraArrastre(),
            Listener(
              onPointerSignal: (pointerSignal) {
                if (pointerSignal is PointerScrollEvent && _scrollController.hasClients) {
                  // Si se presiona Shift o el mouse tiene rueda horizontal, desplazamos
                  final delta = pointerSignal.scrollDelta.dx != 0
                      ? pointerSignal.scrollDelta.dx
                      : pointerSignal.scrollDelta.dy;
                  if (HardwareKeyboard.instance.isShiftPressed ||
                      pointerSignal.scrollDelta.dx != 0) {
                    final destino = (_scrollController.offset + delta).clamp(
                      0.0,
                      _scrollController.position.maxScrollExtent,
                    );
                    _scrollController.jumpTo(destino);
                  }
                }
              },
              onPointerPanZoomUpdate: (event) {
                if (_scrollController.hasClients) {
                  final destino = (_scrollController.offset - event.panDelta.dx).clamp(
                    0.0,
                    _scrollController.position.maxScrollExtent,
                  );
                  _scrollController.jumpTo(destino);
                }
              },
              child: ScrollConfiguration(
                behavior: const _MouseTouchScrollBehavior(),
                child: Scrollbar(
                  controller: _scrollController,
                  thumbVisibility: true,
                  trackVisibility: true,
                  interactive: true,
                  thickness: 8,
                  radius: const Radius.circular(4),
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    child: tabla,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
