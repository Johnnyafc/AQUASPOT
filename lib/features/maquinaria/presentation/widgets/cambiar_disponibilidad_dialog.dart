// lib/features/maquinaria/presentation/widgets/cambiar_disponibilidad_dialog.dart
//
// Diálogo del supervisor / administrador para marcar un activo como Disponible o
// No disponible, con un motivo opcional. Devuelve null si cancela.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';

class CambioDisponibilidad {
  final bool disponible;
  final String motivo;

  const CambioDisponibilidad({required this.disponible, required this.motivo});
}

Future<CambioDisponibilidad?> mostrarCambiarDisponibilidad(
  BuildContext context,
  FilaEstadoActivo fila,
) {
  return showDialog<CambioDisponibilidad>(
    context: context,
    builder: (_) => _CambiarDisponibilidadDialog(fila),
  );
}

class _CambiarDisponibilidadDialog extends StatefulWidget {
  const _CambiarDisponibilidadDialog(this.fila);

  final FilaEstadoActivo fila;

  @override
  State<_CambiarDisponibilidadDialog> createState() => _CambiarDisponibilidadDialogState();
}

class _CambiarDisponibilidadDialogState extends State<_CambiarDisponibilidadDialog> {
  late bool _disponible = widget.fila.estado?.estaDisponible ?? true;
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Disponibilidad de ${widget.fila.serie}'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_disponible ? 'Disponible' : 'No disponible'),
              subtitle: const Text('Lo no disponible no se puede sacar a camaronera.'),
              value: _disponible,
              onChanged: (v) => setState(() => _disponible = v),
            ),
            TextField(
              controller: _motivo,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Motivo (opcional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            CambioDisponibilidad(disponible: _disponible, motivo: _motivo.text.trim()),
          ),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
