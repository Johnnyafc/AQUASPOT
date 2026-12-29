import 'package:flutter/material.dart';

class FiltrosFlotantesWidget extends StatefulWidget {
  final ScrollController controller;
  final GlobalKey claveOriginal;
  final Widget filtros;
  final int filtrosActivos;
  final VoidCallback onLimpiar;
  final Widget child;
  final double anchoCompacto;
  final Color colorFondo;

  const FiltrosFlotantesWidget({
    super.key,
    required this.controller,
    required this.claveOriginal,
    required this.filtros,
    required this.filtrosActivos,
    required this.onLimpiar,
    required this.child,
    this.anchoCompacto = 700,
    this.colorFondo = const Color(0xFFF2F5F6),
  });

  @override
  State<FiltrosFlotantesWidget> createState() => _FiltrosFlotantesWidgetState();
}

class _FiltrosFlotantesWidgetState extends State<FiltrosFlotantesWidget> {
  final GlobalKey _claveStack = GlobalKey();
  bool _fijo = false;
  bool _expandido = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_recalcular);
    WidgetsBinding.instance.addPostFrameCallback((_) => _recalcular());
  }

  @override
  void didUpdateWidget(covariant FiltrosFlotantesWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_recalcular);
      widget.controller.addListener(_recalcular);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _recalcular());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_recalcular);
    super.dispose();
  }

  void _recalcular() {
    if (!mounted) return;
    final contextOriginal = widget.claveOriginal.currentContext;
    final contextStack = _claveStack.currentContext;
    if (contextOriginal == null || contextStack == null) {
      if (_fijo) {
        setState(() {
          _fijo = false;
          _expandido = false;
        });
      }
      return;
    }
    final box = contextOriginal.findRenderObject() as RenderBox?;
    final stackBox = contextStack.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize ||
        stackBox == null || !stackBox.attached || !stackBox.hasSize) {
      if (_fijo) {
        setState(() {
          _fijo = false;
          _expandido = false;
        });
      }
      return;
    }

    try {
      final abajo =
          box.localToGlobal(Offset.zero, ancestor: stackBox).dy + box.size.height;
      final nuevoFijo = abajo < 0;
      if (nuevoFijo != _fijo) {
        setState(() {
          _fijo = nuevoFijo;
          if (!_fijo) {
            _expandido = false;
          }
        });
      }
    } catch (_) {
      // Ignorar si localToGlobal falla por estar en medio de layout
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final esCompacto = ancho < widget.anchoCompacto;

        return SizedBox(
          width: ancho,
          child: Stack(
            key: _claveStack,
            children: [
              widget.child,
              if (_fijo)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Material(
                    key: const ValueKey('filtros_flotantes_fijos'),
                    elevation: 4,
                    color: widget.colorFondo,
                    child: esCompacto
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    _expandido = !_expandido;
                                  });
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.filter_list),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          widget.filtrosActivos == 0
                                              ? 'Sin filtros'
                                              : 'Filtros activos: ${widget.filtrosActivos}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (widget.filtrosActivos > 0)
                                        TextButton(
                                          onPressed: widget.onLimpiar,
                                          child: const Text('Limpiar'),
                                        ),
                                      Icon(
                                        _expandido
                                            ? Icons.expand_less
                                            : Icons.expand_more,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_expandido)
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight:
                                        MediaQuery.sizeOf(context).height * 0.6,
                                  ),
                                  child: SingleChildScrollView(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: widget.filtros,
                                    ),
                                  ),
                                ),
                            ],
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: widget.filtros,
                          ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
