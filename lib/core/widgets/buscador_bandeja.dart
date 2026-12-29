import 'package:flutter/material.dart';

import '../utils/texto_busqueda.dart';

/// Buscador fijo encima de la lista de una bandeja.
///
/// Lo escrito se conserva mientras la pantalla siga abierta, aunque la lista
/// cambie en vivo o se reemplace un momento por "cargando".
class BuscadorBandeja<T> extends StatefulWidget {
  const BuscadorBandeja({
    super.key,
    required this.items,
    required this.textoDe,
    required this.ayuda,
    required this.builder,
    this.avisarSinResultados = true,
  });

  final List<T> items;
  final String Function(T) textoDe;
  final String ayuda;
  final Widget Function(BuildContext context, List<T> visibles) builder;

  /// false: quien dibuja (p. ej. con pestañas) muestra [SinResultados] por su
  /// cuenta donde corresponda.
  final bool avisarSinResultados;

  @override
  State<BuscadorBandeja<T>> createState() => _BuscadorBandejaState<T>();
}

class _BuscadorBandejaState<T> extends State<BuscadorBandeja<T>> {
  static const _clave = 'buscador-bandeja';
  late final _texto = TextEditingController(
    text: PageStorage.maybeOf(context)?.readState(context, identifier: _clave) as String? ?? '',
  );

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _cambio() {
    PageStorage.maybeOf(context)?.writeState(context, _texto.text, identifier: _clave);
    setState(() {});
  }

  void _limpiar() {
    _texto.clear();
    _cambio();
  }

  @override
  Widget build(BuildContext context) {
    // Bandeja vacía: no hay qué buscar; manda el mensaje propio de la bandeja.
    if (widget.items.isEmpty) return widget.builder(context, widget.items);
    final buscando = _texto.text.trim().isNotEmpty;
    final visibles = TextoBusqueda.filtrar(widget.items, _texto.text, widget.textoDe);
    return Column(
      children: [
        Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _texto,
                    onChanged: (_) => _cambio(),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: widget.ayuda,
                      hintStyle: const TextStyle(fontSize: 14, overflow: TextOverflow.ellipsis),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _texto.text.isEmpty
                          ? null
                          : IconButton(tooltip: 'Limpiar búsqueda', icon: const Icon(Icons.close, size: 20), onPressed: _limpiar),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                  ),
                  if (buscando)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 4),
                      child: Text(
                        '${visibles.length} de ${widget.items.length} encontrados',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: buscando && visibles.isEmpty && widget.avisarSinResultados
              ? const SinResultados()
              : widget.builder(context, visibles),
        ),
      ],
    );
  }
}

class SinResultados extends StatelessWidget {
  const SinResultados({super.key, this.enPestana = false});

  /// El buscador cubre varias pestañas: lo buscado puede estar en otra.
  final bool enPestana;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 8),
              Text(enPestana ? 'Sin resultados en esta pestaña. Revise la otra.' : 'Sin resultados para esta búsqueda.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade700)),
            ],
          ),
        ),
      );
}
