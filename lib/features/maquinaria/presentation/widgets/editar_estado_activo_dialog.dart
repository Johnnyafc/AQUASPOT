// lib/features/maquinaria/presentation/widgets/editar_estado_activo_dialog.dart
//
// Diálogo para registrar el estado de un activo (blueprint 2b, sección 3): taller o en
// camaronera (con el nombre de la camaronera, autocompletado con las conocidas) y
// horómetro opcional. Devuelve el EstadoActivo elegido o null si se cancela.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

/// Abre el diálogo de estado de [fila]; [camaroneras] alimenta el autocompletado.
Future<EstadoActivo?> mostrarEditarEstadoActivo(
  BuildContext context,
  FilaEstadoActivo fila,
  List<String> camaroneras,
) {
  return showDialog<EstadoActivo>(
    context: context,
    builder: (_) => TemaMaquinaria(
      child: _EditarEstadoActivoDialog(fila: fila, camaroneras: camaroneras),
    ),
  );
}

class _EditarEstadoActivoDialog extends StatefulWidget {
  const _EditarEstadoActivoDialog({required this.fila, required this.camaroneras});

  final FilaEstadoActivo fila;
  final List<String> camaroneras;

  @override
  State<_EditarEstadoActivoDialog> createState() => _EditarEstadoActivoDialogState();
}

class _EditarEstadoActivoDialogState extends State<_EditarEstadoActivoDialog> {
  late UbicacionActivo _ubicacion;
  late String _camaronera;
  late final TextEditingController _horometro;

  @override
  void initState() {
    super.initState();
    final estado = widget.fila.estado;
    final horometro = estado?.ultimoHorometro;
    _ubicacion = estado?.ubicacion ?? UbicacionActivo.taller;
    _camaronera = estado?.camaronera?.trim() ?? '';
    _horometro = TextEditingController(
      text: horometro == null ? '' : _textoNumero(horometro),
    );
  }

  @override
  void dispose() {
    _horometro.dispose();
    super.dispose();
  }

  /// En camaronera hace falta el nombre de la camaronera.
  bool get _puedeGuardar =>
      _ubicacion == UbicacionActivo.taller || _camaronera.trim().isNotEmpty;

  /// Devuelve el estado elegido; conserva el último movimiento que ya tenía la fila.
  void _guardar() {
    final estado = widget.fila.estado;
    Navigator.of(context).pop(
      EstadoActivo(
        serie: widget.fila.serie,
        tipo: widget.fila.tipo,
        ubicacion: _ubicacion,
        camaronera: _ubicacion == UbicacionActivo.camaronera ? _camaronera.trim() : null,
        ultimoHorometro: _leerHorometro(_horometro.text),
        ultimoMovimientoId: estado?.ultimoMovimientoId,
        ultimoMovimientoCodigo: estado?.ultimoMovimientoCodigo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enCamaronera = _ubicacion == UbicacionActivo.camaronera;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(widget.fila.serie),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Bodega'),
                  selected: !enCamaronera,
                  onSelected: (_) => setState(() => _ubicacion = UbicacionActivo.taller),
                ),
                ChoiceChip(
                  label: const Text('En camaronera'),
                  selected: enCamaronera,
                  onSelected: (_) => setState(() => _ubicacion = UbicacionActivo.camaronera),
                ),
              ],
            ),
            if (enCamaronera) ...[
              const SizedBox(height: 12),
              Autocomplete<String>(
                initialValue: TextEditingValue(text: _camaronera),
                optionsBuilder: (valor) {
                  final buscado = valor.text.trim().toLowerCase();
                  return widget.camaroneras.where((c) => c.toLowerCase().contains(buscado));
                },
                onSelected: (texto) => setState(() => _camaronera = texto),
                fieldViewBuilder: (_, controlador, foco, alEnviar) => TextField(
                  controller: controlador,
                  focusNode: foco,
                  decoration: const InputDecoration(
                    labelText: 'Camaronera',
                    hintText: 'Escribe o elige una opción',
                  ),
                  onChanged: (texto) => setState(() => _camaronera = texto),
                  onSubmitted: (_) => alEnviar(),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _horometro,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              decoration: const InputDecoration(labelText: 'Horómetro (opcional)'),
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
          onPressed: _puedeGuardar ? _guardar : null,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

/// Horómetro con coma o punto decimal; vacío o no numérico = null.
double? _leerHorometro(String texto) => double.tryParse(texto.trim().replaceAll(',', '.'));

/// Entero sin decimales (2618) o decimal con coma (2618,5).
String _textoNumero(double valor) {
  final texto = valor == valor.truncateToDouble() ? valor.toInt().toString() : valor.toString();
  return texto.replaceAll('.', ',');
}
