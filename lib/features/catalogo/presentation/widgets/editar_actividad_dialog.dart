// lib/features/catalogo/presentation/widgets/editar_actividad_dialog.dart
import 'package:flutter/material.dart';
import '../../domain/entities/actividad_catalogo_entity.dart';
import '../../domain/entities/item_catalogo_entity.dart';
import '../../domain/services/costo_repuesto_service.dart';
import '../../../inventario/domain/entities/item_inventario_entity.dart';
import 'buscador_inventario_dialog.dart';

class EditarActividadDialog extends StatefulWidget {
  final ActividadCatalogoEntity? actividad;
  final String equipo;
  final Function(ActividadCatalogoEntity) onGuardar;
  // Solo para una actividad nueva: código sugerido y códigos que ya existen
  // (no se permite repetirlos, para no pisar otra actividad).
  final String? codigoSugerido;
  final Set<String> codigosOcupados;
  // Inventario de Bodega para el buscador; si es null se carga del inventario real.
  final List<ItemInventarioEntity>? inventario;

  const EditarActividadDialog({
    super.key,
    this.actividad,
    required this.equipo,
    required this.onGuardar,
    this.codigoSugerido,
    this.codigosOcupados = const {},
    this.inventario,
  });

  static Future<void> mostrar(
    BuildContext context, {
    ActividadCatalogoEntity? actividad,
    required String equipo,
    required Function(ActividadCatalogoEntity) onGuardar,
    String? codigoSugerido,
    Set<String> codigosOcupados = const {},
    List<ItemInventarioEntity>? inventario,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => EditarActividadDialog(
        actividad: actividad,
        equipo: equipo,
        onGuardar: onGuardar,
        codigoSugerido: codigoSugerido,
        codigosOcupados: codigosOcupados,
        inventario: inventario,
      ),
    );
  }

  @override
  State<EditarActividadDialog> createState() => _EditarActividadDialogState();
}

class _EditarActividadDialogState extends State<EditarActividadDialog> {
  late TextEditingController _codigoController;
  late TextEditingController _nombreController;
  late TextEditingController _hhController;
  late TextEditingController _incluyeController;
  late TextEditingController _descTrabajoController;
  late bool _esVariable;

  late List<ItemCatalogoEntity> _itemsInternos;
  late List<ItemCatalogoEntity> _itemsComerciales;

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final a = widget.actividad;
    _codigoController = TextEditingController(text: a?.codigo ?? widget.codigoSugerido ?? '');
    _nombreController = TextEditingController(text: a?.nombre ?? '');
    _hhController = TextEditingController(text: a?.horasHombre != null ? a!.horasHombre.toString() : '');
    _incluyeController = TextEditingController(text: a?.incluye ?? '');
    _descTrabajoController = TextEditingController(text: a?.descripcionTrabajo ?? '');
    _esVariable = a?.esVariable ?? (a?.horasHombre == null);

    _itemsInternos = a != null ? List.from(a.itemsInternos) : [];
    _itemsComerciales = a != null ? List.from(a.itemsComerciales) : [];
  }

  @override
  void dispose() {
    _codigoController.dispose();
    _nombreController.dispose();
    _hhController.dispose();
    _incluyeController.dispose();
    _descTrabajoController.dispose();
    super.dispose();
  }

  bool get _conCostos => CostoRepuestoService.aplicaParaEquipo(widget.equipo);
  // Cosechadora y Contador no tienen propuesta comercial: una sola lista de repuestos.
  bool get _unaSolaLista => _conCostos;

  String _num(double? v) => v == null ? '' : (v % 1 == 0 ? v.toInt().toString() : v.toString());

  Future<void> _editarItem(bool esInterno, {int? index}) async {
    final lista = esInterno ? _itemsInternos : _itemsComerciales;
    final actual = index == null ? null : lista[index];
    final res = await showDialog<ItemCatalogoEntity>(
      context: context,
      builder: (_) => _DialogoItemPlan(
        inicial: actual,
        esInterno: esInterno,
        conCostos: _conCostos,
        inventario: widget.inventario,
      ),
    );
    if (res == null || !mounted) return;
    setState(() {
      if (index == null) {
        lista.add(res);
      } else {
        lista[index] = res;
      }
    });
  }

  Widget _seccionItems(String titulo, bool esInterno) {
    final lista = esInterno ? _itemsInternos : _itemsComerciales;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold))),
            TextButton.icon(
              key: Key(esInterno ? 'btn_agregar_item_interno' : 'btn_agregar_item_comercial'),
              onPressed: () => _editarItem(esInterno),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Agregar'),
            ),
          ],
        ),
        if (lista.isEmpty)
          Text(esInterno ? 'No hay ítems internos configurados.' : 'No hay ítems comerciales configurados.',
              style: const TextStyle(fontSize: 12, color: Colors.grey))
        else
          ...lista.asMap().entries.map((e) {
            final it = e.value;
            final precios = _conCostos && it.costoUnitario != null
                ? ' · Costo U \$${_num(it.costoUnitario)} · PVP U \$${_num(it.pvpUnitario)}'
                : '';
            return ListTile(
              dense: true,
              title: Text(it.codigo.isEmpty ? it.descripcion : '${it.codigo} - ${it.descripcion}'),
              subtitle: Text('Cantidad: ${it.cantidad} ${it.unidad}$precios'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, color: Color(0xFF005A9C), size: 18),
                    tooltip: 'Editar',
                    onPressed: () => _editarItem(esInterno, index: e.key),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                    tooltip: 'Quitar',
                    onPressed: () => setState(() => lista.removeAt(e.key)),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;

    final codigo = _codigoController.text.trim().toUpperCase();
    final nombre = _nombreController.text.trim();
    final double? hh = _esVariable ? null : double.tryParse(_hhController.text.trim());

    final docId = widget.actividad?.id.isNotEmpty == true
        ? widget.actividad!.id
        : '${widget.equipo.toLowerCase()}_${codigo.toLowerCase()}';

    final nueva = ActividadCatalogoEntity(
      id: docId,
      codigo: codigo,
      nombre: nombre,
      equipo: widget.equipo.toLowerCase(),
      horasHombre: hh,
      esVariable: _esVariable,
      descripcionTrabajo: _descTrabajoController.text.trim().isNotEmpty
          ? _descTrabajoController.text.trim()
          : nombre,
      incluye: _incluyeController.text.trim(),
      itemsInternos: _itemsInternos,
      itemsComerciales: _itemsComerciales,
      activo: true,
    );

    widget.onGuardar(nueva);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.actividad == null ? 'Nueva Actividad (${widget.equipo.toUpperCase()})' : 'Editar Actividad ${widget.actividad!.codigo}'),
      content: SizedBox(
        width: 600,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _codigoController,
                        decoration: const InputDecoration(labelText: 'Código (ej. MO001)*', border: OutlineInputBorder()),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Requerido';
                          if (widget.actividad == null && widget.codigosOcupados.contains(v.trim().toUpperCase())) {
                            return 'Ese código ya existe';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Row(
                        children: [
                          Checkbox(
                            value: _esVariable,
                            onChanged: (val) {
                              setState(() {
                                _esVariable = val ?? false;
                                if (_esVariable) _hhController.clear();
                              });
                            },
                          ),
                          const Text('HH Variable'),
                        ],
                      ),
                    ),
                    if (!_esVariable)
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _hhController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'HH Fijas*', border: OutlineInputBorder()),
                          validator: (v) => !_esVariable && (v == null || double.tryParse(v) == null) ? 'Inválido' : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nombreController,
                  decoration: const InputDecoration(labelText: 'Nombre de la Actividad*', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _incluyeController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Detalle de "Incluye:" (Alcance para PDF y Excel)',
                    hintText: 'Incluye: 1 MOTOR CHAR-LYNN, 2 ADAPTADORES...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                _seccionItems(_unaSolaLista ? 'Repuestos e Insumos' : 'Repuestos e Insumos (Internos)', true),
                if (!_unaSolaLista) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  _seccionItems('Ítems para Cotización (Comercial)', false),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR')),
        ElevatedButton(
          onPressed: _guardar,
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF005A9C), foregroundColor: Colors.white),
          child: const Text('GUARDAR ACTIVIDAD'),
        ),
      ],
    );
  }
}


/// Alta / edición de un ítem (repuesto o insumo) de una actividad del Plan
/// Maestro. Se puede buscar en Bodega (autollena código, descripción y unidad)
/// o escribir a mano (el código puede quedar vacío; la descripción es obligatoria).
/// Con [conCostos] (Cosechadora / Contador) pide Costo U, Factor y PVP U.
class _DialogoItemPlan extends StatefulWidget {
  final ItemCatalogoEntity? inicial;
  final bool esInterno;
  final bool conCostos;
  final List<ItemInventarioEntity>? inventario;

  const _DialogoItemPlan({this.inicial, required this.esInterno, required this.conCostos, this.inventario});

  @override
  State<_DialogoItemPlan> createState() => _DialogoItemPlanState();
}

class _DialogoItemPlanState extends State<_DialogoItemPlan> {
  static String _f(double? v) => v == null ? '' : (v % 1 == 0 ? v.toInt().toString() : v.toString());

  late final _codigo = TextEditingController(text: widget.inicial?.codigo ?? '');
  late final _descripcion = TextEditingController(text: widget.inicial?.descripcion ?? '');
  late final _unidad = TextEditingController(text: widget.inicial?.unidad ?? 'UNIDAD');
  late final _cantidad = TextEditingController(text: _f(widget.inicial?.cantidad ?? 1.0));
  late final _costo = TextEditingController(text: _f(widget.inicial?.costoUnitario));
  late final _factor = TextEditingController(text: _f(widget.inicial?.factorPvp ?? CostoRepuestoService.factorPvpDefecto));
  late final _pvp = TextEditingController(text: _f(widget.inicial?.pvpUnitario));
  String _error = '';

  @override
  void dispose() {
    for (final c in [_codigo, _descripcion, _unidad, _cantidad, _costo, _factor, _pvp]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _buscarEnBodega() async {
    final it = await BuscadorInventarioDialog.mostrar(context, inventario: widget.inventario);
    if (it == null || !mounted) return;
    setState(() {
      _codigo.text = it.codigo;
      _descripcion.text = it.descripcion;
      _unidad.text = it.unidad;
      if (widget.conCostos && it.costoUnitario != null && it.costoUnitario! > 0) {
        _costo.text = _f(it.costoUnitario);
        _recalcularPvp();
      }
    });
  }

  void _recalcularPvp() {
    final pvp = CostoRepuestoService.calcularPvp(
        CostoRepuestoService.leerNumero(_costo.text), CostoRepuestoService.leerNumero(_factor.text) ?? 0);
    setState(() => _pvp.text = _f(pvp));
  }

  void _recalcularFactor() {
    final fac = CostoRepuestoService.calcularFactor(
        CostoRepuestoService.leerNumero(_costo.text), CostoRepuestoService.leerNumero(_pvp.text));
    setState(() {
      if (fac != null) _factor.text = _f(fac);
    });
  }

  void _aceptar() {
    final descripcion = _descripcion.text.trim();
    if (descripcion.isEmpty) return setState(() => _error = 'La descripción es obligatoria.');
    final cantidad = CostoRepuestoService.leerNumero(_cantidad.text);
    if (cantidad == null || cantidad < 0) return setState(() => _error = 'Escriba una cantidad válida.');
    double? costo;
    double? pvp;
    var factor = CostoRepuestoService.factorPvpDefecto;
    if (widget.conCostos) {
      costo = CostoRepuestoService.leerNumero(_costo.text);
      pvp = CostoRepuestoService.leerNumero(_pvp.text);
      factor = CostoRepuestoService.leerNumero(_factor.text) ?? factor;
      final errores = CostoRepuestoService.validar(
          cantidad: cantidad, costoUnitario: costo, pvpUnitario: pvp, factor: factor);
      if (errores.isNotEmpty) return setState(() => _error = errores.first);
    }
    Navigator.of(context).pop(ItemCatalogoEntity(
      codigo: _codigo.text.trim().toUpperCase(),
      descripcion: descripcion,
      unidad: _unidad.text.trim().isEmpty ? 'UNIDAD' : _unidad.text.trim().toUpperCase(),
      cantidad: cantidad,
      costoUnitario: costo,
      factorPvp: factor,
      pvpUnitario: pvp,
    ));
  }

  @override
  Widget build(BuildContext context) {
    const teclado = TextInputType.numberWithOptions(decimal: true);
    InputDecoration deco(String t) => InputDecoration(labelText: t, border: const OutlineInputBorder(), isDense: true);
    final editando = widget.inicial != null;
    return AlertDialog(
      title: Text(editando
          ? 'Editar ítem'
          : (widget.esInterno ? 'Agregar Repuesto/Insumo (Taller)' : 'Agregar Ítem Comercial (Venta)')),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            OutlinedButton.icon(
              key: const Key('btn_buscar_en_bodega'),
              onPressed: _buscarEnBodega,
              icon: const Icon(Icons.search),
              label: const Text('Buscar en Bodega'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
            ),
            const SizedBox(height: 10),
            TextField(key: const Key('item_campo_codigo'), controller: _codigo, decoration: deco('Código (opcional, ej. HID00355)')),
            const SizedBox(height: 10),
            TextField(key: const Key('item_campo_descripcion'), controller: _descripcion, decoration: deco('Descripción del ítem *')),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TextField(controller: _unidad, decoration: deco('Unidad (UNIDAD, HH, CM)'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(key: const Key('item_campo_cantidad'), controller: _cantidad, keyboardType: teclado, decoration: deco('Cantidad'))),
            ]),
            if (widget.conCostos) ...[
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Costos (PVP U = Costo U / Factor)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextField(
                    key: const Key('item_campo_costo'),
                    controller: _costo,
                    keyboardType: teclado,
                    onChanged: (_) => _recalcularPvp(),
                    decoration: deco('Costo U (\$)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('item_campo_factor'),
                    controller: _factor,
                    keyboardType: teclado,
                    onChanged: (_) => _recalcularPvp(),
                    decoration: deco('Factor'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('item_campo_pvp'),
                    controller: _pvp,
                    keyboardType: teclado,
                    onChanged: (_) => _recalcularFactor(),
                    decoration: deco('PVP U (\$)'),
                  ),
                ),
              ]),
            ],
            if (_error.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error, style: const TextStyle(color: Colors.red, fontSize: 12))),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
        ElevatedButton(key: const Key('btn_aceptar_item'), onPressed: _aceptar, child: Text(editando ? 'GUARDAR' : 'AGREGAR')),
      ],
    );
  }
}
