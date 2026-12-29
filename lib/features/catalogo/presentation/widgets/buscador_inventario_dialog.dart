// lib/features/catalogo/presentation/widgets/buscador_inventario_dialog.dart
//
// Buscador de repuestos de la base de datos de Bodega (inventario_bodega) para
// el Plan Maestro: busca por código o descripción (todas las palabras, sin
// tildes ni mayúsculas) y devuelve el ítem elegido. Igual al del Plan Preventivo.

import 'package:flutter/material.dart';

import '../../../../injection_container.dart' as di;
import '../../../inventario/domain/entities/item_inventario_entity.dart';
import '../../../inventario/domain/usecases/obtener_stock_inventario_usecase.dart';
import '../../domain/services/buscador_inventario_service.dart';

class BuscadorInventarioDialog extends StatefulWidget {
  /// Si es null se carga desde el inventario real (ObtenerStockInventarioUseCase).
  final List<ItemInventarioEntity>? inventario;

  const BuscadorInventarioDialog({super.key, this.inventario});

  static Future<ItemInventarioEntity?> mostrar(BuildContext context, {List<ItemInventarioEntity>? inventario}) {
    return showDialog<ItemInventarioEntity>(
      context: context,
      builder: (_) => BuscadorInventarioDialog(inventario: inventario),
    );
  }

  @override
  State<BuscadorInventarioDialog> createState() => _BuscadorInventarioDialogState();
}

class _BuscadorInventarioDialogState extends State<BuscadorInventarioDialog> {
  List<ItemInventarioEntity>? _inventario;
  String _error = '';
  String _texto = '';

  @override
  void initState() {
    super.initState();
    _inventario = widget.inventario;
    if (_inventario == null) _cargar();
  }

  Future<void> _cargar() async {
    try {
      final res = await di.sl<ObtenerStockInventarioUseCase>()();
      if (!mounted) return;
      res.fold(
        (f) => setState(() => _error = 'No se pudo cargar el inventario: ${f.message}'),
        (lista) => setState(() => _inventario = lista),
      );
    } catch (e) {
      if (mounted) setState(() => _error = 'No se pudo cargar el inventario.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cargando = _inventario == null && _error.isEmpty;
    final resultados = _inventario == null ? const <ItemInventarioEntity>[] : BuscadorInventarioService.buscar(_inventario!, _texto);
    final hayTexto = _texto.trim().isNotEmpty;
    return AlertDialog(
      title: const Text('Buscar repuesto en Bodega'),
      content: SizedBox(
        width: 560,
        height: 440,
        child: Column(children: [
          TextField(
            key: const Key('buscador_inventario_campo'),
            autofocus: true,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Código o descripción'),
            onChanged: (v) => setState(() => _texto = v),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: cargando
                ? const Center(child: CircularProgressIndicator())
                : _error.isNotEmpty
                    ? Center(child: Text(_error, style: const TextStyle(color: Colors.red)))
                    : !hayTexto
                        ? const Center(child: Text('Escriba para buscar en lo registrado en bodega.', style: TextStyle(color: Colors.grey)))
                        : resultados.isEmpty
                            ? const Center(child: Text('Sin resultados.', style: TextStyle(color: Colors.grey)))
                            : ListView.builder(
                                itemCount: resultados.length,
                                itemBuilder: (context, i) {
                                  final it = resultados[i];
                                  return ListTile(
                                    dense: true,
                                    title: Text(it.descripcion),
                                    subtitle: Text('${it.codigo} · ${it.unidad} · Stock ${it.stockDisponible % 1 == 0 ? it.stockDisponible.toInt() : it.stockDisponible}'),
                                    onTap: () => Navigator.of(context).pop(it),
                                  );
                                },
                              ),
          ),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar'))],
    );
  }
}

