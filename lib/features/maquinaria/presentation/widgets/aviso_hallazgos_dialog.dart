// lib/features/maquinaria/presentation/widgets/aviso_hallazgos_dialog.dart
//
// Aviso que se muestra tras registrar una salida o retorno con hallazgos:
// "¿Generar requerimiento?". Devuelve true (Generar) o false (Ahora no).

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';

Future<bool> preguntarGenerarRequerimiento(
  BuildContext context, {
  required int hallazgos,
}) async {
  final respuesta = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      icon: const AvatarSuave(
        color: kTicketAlerta,
        icono: Icons.warning_amber_rounded,
        radio: 28,
      ),
      title: const Text('Hallazgos en la inspección', textAlign: TextAlign.center),
      content: Text(
        hallazgos == 1
            ? 'Se encontró 1 hallazgo. ¿Generar requerimiento de mantenimiento?'
            : 'Se encontraron $hallazgos hallazgos. ¿Generar requerimiento de mantenimiento?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Ahora no'),
        ),
        FilledButton(
          key: const Key('aviso_generar'),
          style: FilledButton.styleFrom(backgroundColor: kTicketAcento),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Generar requerimiento'),
        ),
      ],
    ),
  );
  return respuesta ?? false;
}
