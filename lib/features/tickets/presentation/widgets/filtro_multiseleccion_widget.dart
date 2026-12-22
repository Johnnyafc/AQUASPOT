import 'package:flutter/material.dart';

class FiltroMultiseleccionWidget extends StatelessWidget {
  final String etiqueta;
  final List<String> opciones;
  final Set<String> seleccionados;
  final ValueChanged<Set<String>> onCambio;

  const FiltroMultiseleccionWidget({
    super.key,
    required this.etiqueta,
    required this.opciones,
    required this.seleccionados,
    required this.onCambio,
  });

  String _obtenerTextoCaja() {
    if (seleccionados.isEmpty) {
      return 'Todos';
    } else if (seleccionados.length == 1) {
      return seleccionados.first;
    } else {
      return '${seleccionados.length} seleccionados';
    }
  }

  void _abrirDialogo(BuildContext context) {
    final Set<String> localSeleccionados = Set<String>.from(seleccionados);
    String busqueda = '';

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final query = busqueda.trim().toLowerCase();
            final opcionesVisibles = query.isEmpty
                ? opciones
                : opciones.where((o) => o.toLowerCase().contains(query)).toList();

            return AlertDialog(
              title: Text(etiqueta),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'Buscar...',
                        prefixIcon: Icon(Icons.search),
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(8)),
                        ),
                      ),
                      onChanged: (val) {
                        setDialogState(() {
                          busqueda = val;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        TextButton(
                          onPressed: () {
                            setDialogState(() {
                              localSeleccionados.addAll(opcionesVisibles);
                            });
                          },
                          child: const Text('Seleccionar todo'),
                        ),
                        TextButton(
                          onPressed: () {
                            setDialogState(() {
                              localSeleccionados.clear();
                            });
                          },
                          child: const Text('Ninguno'),
                        ),
                      ],
                    ),
                    const Divider(height: 1),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: opcionesVisibles.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24.0),
                              child: Center(child: Text('No hay opciones')),
                            )
                          : SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final opcion in opcionesVisibles)
                                    CheckboxListTile(
                                      dense: true,
                                      title: Text(opcion),
                                      value: localSeleccionados.contains(opcion),
                                      onChanged: (bool? checked) {
                                        setDialogState(() {
                                          if (checked == true) {
                                            localSeleccionados.add(opcion);
                                          } else {
                                            localSeleccionados.remove(opcion);
                                          }
                                        });
                                      },
                                    ),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: () {
                    onCambio(Set<String>.from(localSeleccionados));
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Aplicar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _abrirDialogo(context),
      child: SizedBox(
        width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              etiqueta,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _obtenerTextoCaja(),
                      style: const TextStyle(fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, color: Colors.grey),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
