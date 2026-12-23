// lib/features/tickets/presentation/widgets/dialogo_linea_proforma.dart
//
// Agregar o editar una línea de repuesto de la proforma editable.
// - Agregar: primero se busca el repuesto en el inventario de Bodega (sin escribir
//   código, descripción ni unidad a mano) y luego se fijan cantidad y precios.
// - Editar: el repuesto queda fijo; solo cambian cantidad, costo, factor y PVP.
// Las reglas (PVP = costo / factor, validaciones) viven en ProformaEditableService
// y CostoRepuestoService; aquí solo se captura y se muestra.

import 'package:flutter/material.dart';

import '../../../catalogo/domain/services/costo_repuesto_service.dart';
import '../../../catalogo/presentation/widgets/buscador_inventario_dialog.dart';
import '../../domain/entities/repuesto_registrado_entity.dart';
import '../../domain/services/proforma_editable_service.dart';

String _texto(double? v) => v == null ? '' : v.toString();

double _anchoDialogo(BuildContext context) =>
    (MediaQuery.of(context).size.width - 112).clamp(240.0, 420.0).toDouble();

class DialogoLineaProforma extends StatefulWidget {
  final RepuestoRegistradoEntity inicial;
  final bool esNuevo;

  const DialogoLineaProforma({super.key, required this.inicial, this.esNuevo = false});

  /// Sin [inicial] abre el buscador de inventario y luego el formulario de cantidad y
  /// precios. Con [inicial] edita esa línea. Devuelve la línea, o null si se cancela.
  static Future<RepuestoRegistradoEntity?> mostrar(
    BuildContext context, {
    RepuestoRegistradoEntity? inicial,
  }) async {
    final RepuestoRegistradoEntity linea;
    if (inicial != null) {
      linea = inicial;
    } else {
      final item = await BuscadorInventarioDialog.mostrar(context);
      if (item == null || !context.mounted) return null;
      linea = ProformaEditableService.repuestoDesdeInventario(item);
    }
    if (!context.mounted) return null;
    return showDialog<RepuestoRegistradoEntity>(
      context: context,
      builder: (_) => DialogoLineaProforma(inicial: linea, esNuevo: inicial == null),
    );
  }

  @override
  State<DialogoLineaProforma> createState() => _DialogoLineaProformaState();
}

class _DialogoLineaProformaState extends State<DialogoLineaProforma> {
  late final TextEditingController _cantidad;
  late final TextEditingController _costo;
  late final TextEditingController _factor;
  late final TextEditingController _pvp;
  String? _error;
  // true solo si la persona escribió el PVP: si no, el PVP se recalcula con costo y factor.
  bool _pvpAMano = false;

  @override
  void initState() {
    super.initState();
    final i = widget.inicial;
    _cantidad = TextEditingController(text: _texto(i.cantidad));
    _costo = TextEditingController(text: _texto(i.costoUnitario));
    _factor = TextEditingController(text: _texto(i.factorPvp));
    _pvp = TextEditingController(text: _texto(i.pvpUnitario));
  }

  @override
  void dispose() {
    _cantidad.dispose();
    _costo.dispose();
    _factor.dispose();
    _pvp.dispose();
    super.dispose();
  }

  void _mostrarError(String mensaje) => setState(() => _error = mensaje);

  void _guardar() {
    final cantidad = CostoRepuestoService.leerNumero(_cantidad.text);
    final costo = CostoRepuestoService.leerNumero(_costo.text);
    final pvp = CostoRepuestoService.leerNumero(_pvp.text);
    final factor = CostoRepuestoService.leerNumero(_factor.text) ?? CostoRepuestoService.factorPvpDefecto;

    if (cantidad == null || cantidad <= 0) {
      _mostrarError('La cantidad debe ser mayor que 0.');
      return;
    }
    final errores = CostoRepuestoService.validar(
      cantidad: cantidad,
      costoUnitario: costo,
      pvpUnitario: _pvpAMano ? pvp : null,
      factor: factor,
    );
    if (errores.isNotEmpty) {
      _mostrarError(errores.first);
      return;
    }

    final base = widget.inicial.copyWith(cantidad: cantidad, factorPvp: factor);
    final linea = ProformaEditableService.conPrecio(base, costo: costo, factor: factor, pvp: _pvpAMano ? pvp : null);
    Navigator.of(context).pop(linea);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final r = widget.inicial;
    final sinCosto = widget.esNuevo && r.costoUnitario == null;
    return AlertDialog(
      title: Text(widget.esNuevo ? 'Agregar repuesto' : 'Editar repuesto'),
      content: SizedBox(
        width: _anchoDialogo(context),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                key: const Key('dialogo_linea_repuesto_fijo'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.descripcion, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(
                      '${r.codigo.isEmpty ? 'Sin código' : r.codigo} · ${r.unidad}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              if (sinCosto)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Este repuesto no tiene costo en el inventario: complétalo.',
                    style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
                  ),
                ),
              TextField(
                controller: _cantidad,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Cantidad *', suffixText: r.unidad),
              ),
              TextField(
                controller: _costo,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Costo unitario'),
              ),
              TextField(
                controller: _factor,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Factor (PVP = costo / factor)'),
              ),
              TextField(
                controller: _pvp,
                onChanged: (_) => _pvpAMano = true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'PVP unitario (opcional; recalcula el factor)',
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error, style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
