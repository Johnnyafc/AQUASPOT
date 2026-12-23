// lib/features/tickets/presentation/widgets/dialogo_agregar_actividad_proforma.dart
//
// Diálogo para agregar una actividad del catálogo a la proforma editable.
// Oculta las ya agregadas y las inactivas; si la actividad es de horas variables,
// pide las horas. La regla de construcción vive en ProformaEditableService.

import 'package:flutter/material.dart';

import '../../../catalogo/domain/entities/actividad_catalogo_entity.dart';
import '../../../catalogo/domain/services/costo_repuesto_service.dart';
import '../../domain/entities/actividad_registrada_entity.dart';
import '../../domain/services/proforma_editable_service.dart';

double _anchoDialogo(BuildContext context) =>
    (MediaQuery.of(context).size.width - 112).clamp(240.0, 420.0).toDouble();

bool _esVariable(ActividadCatalogoEntity a) => a.horasHombre == null || a.esVariable;

class DialogoAgregarActividadProforma extends StatefulWidget {
  final List<ActividadCatalogoEntity> catalogo;
  final Set<String> codigosYaAgregados;

  const DialogoAgregarActividadProforma({
    super.key,
    required this.catalogo,
    required this.codigosYaAgregados,
  });

  /// Devuelve la actividad lista para la proforma, o null si se cancela.
  static Future<ActividadRegistradaEntity?> mostrar(
    BuildContext context, {
    required List<ActividadCatalogoEntity> catalogo,
    required Set<String> codigosYaAgregados,
  }) {
    return showDialog<ActividadRegistradaEntity>(
      context: context,
      builder: (_) => DialogoAgregarActividadProforma(
        catalogo: catalogo,
        codigosYaAgregados: codigosYaAgregados,
      ),
    );
  }

  @override
  State<DialogoAgregarActividadProforma> createState() => _DialogoAgregarActividadProformaState();
}

class _DialogoAgregarActividadProformaState extends State<DialogoAgregarActividadProforma> {
  final TextEditingController _busqueda = TextEditingController();
  final TextEditingController _horas = TextEditingController();
  ActividadCatalogoEntity? _seleccionada;
  String? _error;

  @override
  void dispose() {
    _busqueda.dispose();
    _horas.dispose();
    super.dispose();
  }

  List<ActividadCatalogoEntity> _disponibles(String texto) {
    final yaAgregados = widget.codigosYaAgregados.map((c) => c.trim().toUpperCase()).toSet();
    final consulta = texto.trim().toUpperCase();
    return widget.catalogo.where((a) {
      if (!a.activo) return false;
      if (yaAgregados.contains(a.codigo.trim().toUpperCase())) return false;
      if (consulta.isEmpty) return true;
      return a.codigo.toUpperCase().contains(consulta) || a.nombre.toUpperCase().contains(consulta);
    }).toList();
  }

  void _agregar() {
    final a = _seleccionada;
    if (a == null) return;
    if (_esVariable(a)) {
      final horas = CostoRepuestoService.leerNumero(_horas.text);
      if (horas == null || horas <= 0) {
        setState(() => _error = 'Indica las horas de la actividad (mayores que 0).');
        return;
      }
      Navigator.of(context).pop(ProformaEditableService.actividadDesdeCatalogo(a, horas: horas));
      return;
    }
    Navigator.of(context).pop(ProformaEditableService.actividadDesdeCatalogo(a));
  }

  @override
  Widget build(BuildContext context) {
    final lista = _disponibles(_busqueda.text);
    final sel = _seleccionada;
    final error = _error;
    return AlertDialog(
      title: const Text('Agregar actividad'),
      content: SizedBox(
        width: _anchoDialogo(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _busqueda,
              decoration: const InputDecoration(
                labelText: 'Buscar por código o nombre',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 280,
              child: lista.isEmpty
                  ? const Center(child: Text('Sin actividades disponibles.'))
                  : ListView.builder(
                      itemCount: lista.length,
                      itemBuilder: (context, i) {
                        final a = lista[i];
                        return _FilaActividadCatalogo(
                          actividad: a,
                          seleccionada: sel != null && sel.codigo == a.codigo,
                          onTap: () => setState(() {
                            _seleccionada = a;
                            _error = null;
                          }),
                        );
                      },
                    ),
            ),
            if (sel != null && _esVariable(sel))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextField(
                  controller: _horas,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Horas (actividad variable) *'),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: sel == null ? null : _agregar,
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}

class _FilaActividadCatalogo extends StatelessWidget {
  final ActividadCatalogoEntity actividad;
  final bool seleccionada;
  final VoidCallback onTap;

  const _FilaActividadCatalogo({
    required this.actividad,
    required this.seleccionada,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = actividad;
    final horas = a.horasHombre;
    return ListTile(
      dense: true,
      selected: seleccionada,
      title: Text(
        '${a.codigo} · ${a.nombre}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13),
      ),
      subtitle: Text(
        _esVariable(a) || horas == null ? 'Horas variables' : '$horas HH',
        style: const TextStyle(fontSize: 12),
      ),
      trailing: seleccionada ? const Icon(Icons.check_circle, color: Color(0xFF2E7D32)) : null,
      onTap: onTap,
    );
  }
}
