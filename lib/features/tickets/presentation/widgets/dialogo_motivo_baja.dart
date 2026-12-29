// lib/features/tickets/presentation/widgets/dialogo_motivo_baja.dart
//
// Diálogo que pide el motivo de una baja de componente o de la anulación del
// requerimiento: selector de los cinco motivos y nota (obligatoria con "Otro").

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';

/// Devuelve el motivo y la nota elegidos, o null si se cancela.
Future<({MotivoBajaComponente motivo, String nota})?> mostrarDialogoMotivoBaja(
  BuildContext context, {
  required String titulo,
  required bool anular,
}) {
  return showDialog<({MotivoBajaComponente motivo, String nota})>(
    context: context,
    builder: (_) => _DialogoMotivoBaja(titulo: titulo, anular: anular),
  );
}

class _DialogoMotivoBaja extends StatefulWidget {
  final String titulo;
  final bool anular;

  const _DialogoMotivoBaja({required this.titulo, required this.anular});

  @override
  State<_DialogoMotivoBaja> createState() => _DialogoMotivoBajaState();
}

class _DialogoMotivoBajaState extends State<_DialogoMotivoBaja> {
  final TextEditingController _nota = TextEditingController();
  MotivoBajaComponente _motivo = MotivoBajaComponente.falsaAlarma;

  bool get _notaObligatoria => _motivo == MotivoBajaComponente.otro;

  bool get _puedeConfirmar => !_notaObligatoria || _nota.text.trim().isNotEmpty;

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  void _confirmar() {
    Navigator.of(context).pop((motivo: _motivo, nota: _nota.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.anular
                ? 'La OT queda anulada; el motivo queda en el historial.'
                : 'El componente queda dado de baja; el motivo queda en el historial.',
          ),
          const SizedBox(height: 12),
          const Text('Motivo', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final opcion in MotivoBajaComponente.values)
                ChoiceChip(
                  label: Text(opcion.etiqueta),
                  selected: _motivo == opcion,
                  onSelected: (_) => setState(() => _motivo = opcion),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nota,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: _notaObligatoria ? 'Nota (obligatoria)' : 'Nota (opcional)',
              helperText: _notaObligatoria ? 'Con "Otro" hay que escribir el motivo.' : null,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _puedeConfirmar ? _confirmar : null,
          child: const Text('Confirmar'),
        ),
      ],
    );
  }
}
