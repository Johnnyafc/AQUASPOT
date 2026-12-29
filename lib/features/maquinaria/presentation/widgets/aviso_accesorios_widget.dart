// lib/features/maquinaria/presentation/widgets/aviso_accesorios_widget.dart
//
// Aviso informativo del retorno (blueprint 2b, sección 3): accesorios que vuelven con
// menos cantidad de la que salió. No bloquea el guardado. Sin avisos no ocupa espacio.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

class AvisoAccesoriosWidget extends StatelessWidget {
  const AvisoAccesoriosWidget(this.avisos, {super.key});

  final List<String> avisos;

  @override
  Widget build(BuildContext context) {
    if (avisos.isEmpty) return const SizedBox.shrink();
    return ContenidoCentradoMaquinaria(
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: kTicketAlerta.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kTicketAlerta.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: kTicketAlerta),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Accesorios que no vuelven completos',
                    style: TextStyle(
                      color: kTicketTextoPrincipal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            for (final aviso in avisos)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(aviso, style: const TextStyle(color: kTicketTextoSecundario)),
              ),
          ],
        ),
      ),
    );
  }
}
