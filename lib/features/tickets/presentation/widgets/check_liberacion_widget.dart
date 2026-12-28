// lib/features/tickets/presentation/widgets/check_liberacion_widget.dart
//
// ✅ Check de liberación de la máquina: botón para subirlo o reemplazarlo
// (Proceso de Trabajo) y enlace para verlo (también en la bandeja).

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class BotonCheckLiberacion extends StatelessWidget {
  final bool registrado;
  final bool subiendo;
  final VoidCallback alPulsar;

  const BotonCheckLiberacion({
    super.key,
    required this.registrado,
    required this.subiendo,
    required this.alPulsar,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: subiendo
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(registrado ? Icons.refresh : Icons.fact_check, size: 18),
      label: Text(subiendo
          ? 'Subiendo check...'
          : registrado
              ? 'Reemplazar Check de Liberación'
              : 'Subir Check de Liberación'),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: subiendo ? null : alPulsar,
    );
  }
}

class EnlaceCheckLiberacion extends StatelessWidget {
  final String url;

  const EnlaceCheckLiberacion({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.green.shade600),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fact_check, size: 16, color: Colors.green.shade800),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Ver Check de Liberación',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green.shade800),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.open_in_new, size: 14, color: Colors.green.shade800),
          ],
        ),
      ),
    );
  }
}
