// lib/features/catalogo/presentation/widgets/editar_costo_repuesto_dialog.dart
//
// Editor rápido de un repuesto con Costo U, Factor y PVP U (solo Cosechadora y
// Contador; solo supervisor / admin). PVP U = Costo U / Factor (factor por
// defecto 0.5). Si se escribe el PVP U a mano, el factor se recalcula.

import 'package:flutter/material.dart';

import '../../domain/entities/item_catalogo_entity.dart';
import '../../domain/services/costo_repuesto_service.dart';

typedef _C = CostoRepuestoService;

String _fmt(double? v) => v == null ? '' : (v % 1 == 0 ? v.toInt().toString() : v.toString());

class EditarCostoRepuestoDialog extends StatefulWidget {
  final ItemCatalogoEntity item;

  const EditarCostoRepuestoDialog({super.key, required this.item});

  static Future<ItemCatalogoEntity?> mostrar(BuildContext context, ItemCatalogoEntity item) {
    return showDialog<ItemCatalogoEntity>(
      context: context,
      builder: (_) => EditarCostoRepuestoDialog(item: item),
    );
  }

  @override
  State<EditarCostoRepuestoDialog> createState() => _EditarCostoRepuestoDialogState();
}

class _EditarCostoRepuestoDialogState extends State<EditarCostoRepuestoDialog> {
  late final _cantidad = TextEditingController(text: _fmt(widget.item.cantidad));
  late final _costo = TextEditingController(text: _fmt(widget.item.costoUnitario));
  late final _factor = TextEditingController(text: _fmt(widget.item.factorPvp));
  late final _pvp = TextEditingController(text: _fmt(widget.item.pvpUnitario));
  String _error = '';

  @override
  void dispose() {
    for (final c in [_cantidad, _costo, _factor, _pvp]) {
      c.dispose();
    }
    super.dispose();
  }

  void _recalcularPvp() {
    final pvp = _C.calcularPvp(_C.leerNumero(_costo.text), _C.leerNumero(_factor.text) ?? 0);
    setState(() => _pvp.text = _fmt(pvp));
  }

  void _recalcularFactor() {
    final f = _C.calcularFactor(_C.leerNumero(_costo.text), _C.leerNumero(_pvp.text));
    setState(() {
      if (f != null) _factor.text = _fmt(f);
    });
  }

  void _guardar() {
    final cantidad = _C.leerNumero(_cantidad.text);
    final costo = _C.leerNumero(_costo.text);
    final pvp = _C.leerNumero(_pvp.text);
    final factor = _C.leerNumero(_factor.text) ?? CostoRepuestoService.factorPvpDefecto;
    if (cantidad == null) return setState(() => _error = 'Escriba una cantidad válida.');
    final errores = _C.validar(cantidad: cantidad, costoUnitario: costo, pvpUnitario: pvp, factor: factor);
    if (errores.isNotEmpty) return setState(() => _error = errores.first);
    final sinPrecios = costo == null && pvp == null;
    Navigator.of(context).pop(widget.item.copyWith(
      cantidad: cantidad,
      costoUnitario: costo,
      factorPvp: factor,
      pvpUnitario: pvp,
      sinCostos: sinPrecios,
    ));
  }

  InputDecoration _deco(String label, {String? sufijo}) =>
      InputDecoration(labelText: label, suffixText: sufijo, isDense: true, border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) {
    const teclado = TextInputType.numberWithOptions(decimal: true);
    final cantidad = _C.leerNumero(_cantidad.text) ?? 0;
    final totalCosto = _C.totalLinea(_C.leerNumero(_costo.text), cantidad);
    final totalPvp = _C.totalLinea(_C.leerNumero(_pvp.text), cantidad);
    return AlertDialog(
      title: Text(widget.item.codigo.isEmpty ? widget.item.descripcion : '${widget.item.codigo} - ${widget.item.descripcion}',
          style: const TextStyle(fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              key: const Key('costo_campo_cantidad'),
              controller: _cantidad,
              keyboardType: teclado,
              onChanged: (_) => setState(() {}),
              decoration: _deco('Cantidad (${widget.item.unidad})'),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('costo_campo_costo'),
                  controller: _costo,
                  keyboardType: teclado,
                  onChanged: (_) => _recalcularPvp(),
                  decoration: _deco('Costo U', sufijo: r'$'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  key: const Key('costo_campo_factor'),
                  controller: _factor,
                  keyboardType: teclado,
                  onChanged: (_) => _recalcularPvp(),
                  decoration: _deco('Factor'),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            TextField(
              key: const Key('costo_campo_pvp'),
              controller: _pvp,
              keyboardType: teclado,
              onChanged: (_) => _recalcularFactor(),
              decoration: _deco('PVP U (= Costo U / Factor)', sufijo: r'$'),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Total costo: ${totalCosto == null ? '-' : '\$${totalCosto.toStringAsFixed(2)}'}   ·   '
                'Total PVP: ${totalPvp == null ? '-' : '\$${totalPvp.toStringAsFixed(2)}'}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            if (_error.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error, style: const TextStyle(color: Colors.red, fontSize: 12))),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}

