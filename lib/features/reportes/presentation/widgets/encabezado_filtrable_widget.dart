// lib/features/reportes/presentation/widgets/encabezado_filtrable_widget.dart
import 'package:flutter/material.dart';
import '../../domain/entities/filtro_tabla_entity.dart';

class ControlFiltrosTabla<T> {
  final List<ColumnaTabla<T>> columnas;
  final EstadoFiltrosTabla estado;
  final int total;
  final int visibles;
  final List<String> Function(String columnaId) valoresDe;
  final void Function(String columnaId, FiltroColumna? filtro) onFiltro;
  final void Function(String columnaId, SentidoOrden? orden) onOrden;
  final VoidCallback onQuitarTodos;

  const ControlFiltrosTabla({
    required this.columnas,
    required this.estado,
    required this.total,
    required this.visibles,
    required this.valoresDe,
    required this.onFiltro,
    required this.onOrden,
    required this.onQuitarTodos,
  });
}

class EncabezadoFiltrable<T> extends StatelessWidget {
  final ColumnaTabla<T> columna;
  final ControlFiltrosTabla<T> control;

  const EncabezadoFiltrable({
    super.key,
    required this.columna,
    required this.control,
  });

  @override
  Widget build(BuildContext context) {
    final filtro = control.estado.filtros[columna.id];
    final tieneFiltro = filtro != null && filtro.activo;
    final tieneOrden = control.estado.orden?.columnaId == columna.id;
    final activo = tieneFiltro || tieneOrden;

    return SelectionContainer.disabled(
      child: InkWell(
        onTap: () => _abrirDialogo(context),
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  columna.titulo,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'Filtrar y ordenar',
                icon: Icon(
                  activo ? Icons.filter_alt : Icons.filter_alt_outlined,
                  size: 16,
                  color: activo
                      ? Theme.of(context).colorScheme.primary
                      : Colors.white70,
                ),
                onPressed: () => _abrirDialogo(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _abrirDialogo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _DialogoFiltroColumna<T>(
        columna: columna,
        control: control,
      ),
    );
  }
}

class _DialogoFiltroColumna<T> extends StatefulWidget {
  final ColumnaTabla<T> columna;
  final ControlFiltrosTabla<T> control;

  const _DialogoFiltroColumna({
    required this.columna,
    required this.control,
  });

  @override
  State<_DialogoFiltroColumna<T>> createState() =>
      _DialogoFiltroColumnaState<T>();
}

class _DialogoFiltroColumnaState<T> extends State<_DialogoFiltroColumna<T>> {
  late SentidoOrden? _orden;
  late List<String> _todosLosValores;
  late Set<String> _seleccionados;
  final TextEditingController _buscador = TextEditingController();
  final TextEditingController _minimoController = TextEditingController();
  final TextEditingController _maximoController = TextEditingController();
  DateTime? _desde;
  DateTime? _hasta;

  @override
  void initState() {
    super.initState();
    final colId = widget.columna.id;
    _orden = widget.control.estado.orden?.columnaId == colId
        ? widget.control.estado.orden?.sentido
        : null;

    final filtroExistente = widget.control.estado.filtros[colId];
    if (widget.columna.tipo == TipoColumna.categoria) {
      _todosLosValores = widget.control.valoresDe(colId);
      if (filtroExistente != null && filtroExistente.valores.isNotEmpty) {
        _seleccionados = Set<String>.from(filtroExistente.valores);
      } else {
        _seleccionados = <String>{};
      }
    } else {
      _todosLosValores = const [];
      _seleccionados = <String>{};
    }

    if (widget.columna.tipo == TipoColumna.fecha && filtroExistente != null) {
      _desde = filtroExistente.desde;
      _hasta = filtroExistente.hasta;
    }

    if (widget.columna.tipo == TipoColumna.numero && filtroExistente != null) {
      _minimoController.text = filtroExistente.minimo?.toString() ?? '';
      _maximoController.text = filtroExistente.maximo?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _buscador.dispose();
    _minimoController.dispose();
    _maximoController.dispose();
    super.dispose();
  }

  List<String> get _valoresFiltrados {
    final query = _buscador.text.trim().toLowerCase();
    if (query.isEmpty) return _todosLosValores;
    return _todosLosValores
        .where((v) => v.toLowerCase().contains(query))
        .toList();
  }

  void _aplicar() {
    FiltroColumna? filtro;
    switch (widget.columna.tipo) {
      case TipoColumna.categoria:
        filtro = _seleccionados.isEmpty
            ? null
            : FiltroColumna(valores: Set<String>.from(_seleccionados));
      case TipoColumna.fecha:
        filtro = (_desde == null && _hasta == null)
            ? null
            : FiltroColumna(desde: _desde, hasta: _hasta);
      case TipoColumna.numero:
        final min = double.tryParse(_minimoController.text.trim());
        final max = double.tryParse(_maximoController.text.trim());
        filtro = (min == null && max == null)
            ? null
            : FiltroColumna(minimo: min, maximo: max);
    }
    widget.control.onFiltro(widget.columna.id, filtro);
    widget.control.onOrden(widget.columna.id, _orden);
    Navigator.of(context).pop();
  }

  void _quitarFiltro() {
    widget.control.onFiltro(widget.columna.id, null);
    if (widget.control.estado.orden?.columnaId == widget.columna.id) {
      widget.control.onOrden(widget.columna.id, null);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Filtrar y ordenar: ${widget.columna.titulo}',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Orden',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: const Text('Ascendente'),
                    selected: _orden == SentidoOrden.ascendente,
                    onSelected: (sel) {
                      setState(() {
                        _orden = sel ? SentidoOrden.ascendente : null;
                      });
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Descendente'),
                    selected: _orden == SentidoOrden.descendente,
                    onSelected: (sel) {
                      setState(() {
                        _orden = sel ? SentidoOrden.descendente : null;
                      });
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Sin orden'),
                    selected: _orden == null,
                    onSelected: (_) {
                      setState(() {
                        _orden = null;
                      });
                    },
                  ),
                ],
              ),
              const Divider(height: 20),
              const Text(
                'Filtro',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              if (widget.columna.tipo == TipoColumna.categoria) ...[
                TextField(
                  controller: _buscador,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search, size: 18),
                    hintText: 'Buscar...',
                    isDense: true,
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() {
                        if (_seleccionados.length == _todosLosValores.length) {
                          _seleccionados.clear();
                        } else {
                          _seleccionados = Set<String>.from(_todosLosValores);
                        }
                      });
                    },
                    icon: const Icon(Icons.select_all, size: 16),
                    label: const Text('Seleccionar todo'),
                  ),
                ),
                for (final val in _valoresFiltrados)
                  InkWell(
                    onTap: () {
                      setState(() {
                        if (_seleccionados.contains(val)) {
                          _seleccionados.remove(val);
                        } else {
                          _seleccionados.add(val);
                        }
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _seleccionados.contains(val),
                            onChanged: (bool? checked) {
                              setState(() {
                                if (checked == true) {
                                  _seleccionados.add(val);
                                } else {
                                  _seleccionados.remove(val);
                                }
                              });
                            },
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              val,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ] else if (widget.columna.tipo == TipoColumna.fecha) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final f = await showDatePicker(
                            context: context,
                            initialDate: _desde ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (f != null) {
                            setState(() => _desde = f);
                          }
                        },
                        child: Text(
                          _desde != null
                              ? 'Desde: ${_desde!.day}/${_desde!.month}/${_desde!.year}'
                              : 'Desde...',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final f = await showDatePicker(
                            context: context,
                            initialDate: _hasta ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (f != null) {
                            setState(() => _hasta = f);
                          }
                        },
                        child: Text(
                          _hasta != null
                              ? 'Hasta: ${_hasta!.day}/${_hasta!.month}/${_hasta!.year}'
                              : 'Hasta...',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else if (widget.columna.tipo == TipoColumna.numero) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _minimoController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Mínimo',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _maximoController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Máximo',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _quitarFiltro,
          child: const Text('Quitar filtro'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _aplicar,
          child: const Text('Aplicar'),
        ),
      ],
    );
  }
}
