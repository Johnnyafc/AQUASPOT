// lib/features/maquinaria/presentation/widgets/tarjeta_sistema_widget.dart
//
// Tarjeta de una sección del checklist (blueprint 1c, sección 3). Firma del plano:
// TarjetaSistemaWidget(ResumenTarjeta resumen, VoidCallback onTap). Muestra el nombre
// de la sección, "N de M respondidos", la insignia de hallazgos (ámbar, si hay) y el
// estado: completa (franja y check verdes) o "Falta: <obligatorios>" en rojo con
// "Obligatorio".

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_tarjeta_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

class TarjetaSistemaWidget extends StatelessWidget {
  const TarjetaSistemaWidget(this.resumen, this.onTap, {super.key});

  final ResumenTarjeta resumen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final completa = resumen.estado == EstadoTarjeta.completa;
    final color = completa ? kTicketExito : kTicketError;
    final hallazgos = resumen.hallazgos;
    return PanelMaquinaria(
      acento: color,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvatarSuave(
            color: color,
            icono: completa ? Icons.check_circle_outline : Icons.error_outline,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resumen.seccion.etiqueta,
                  style: const TextStyle(
                    color: kTicketTextoPrincipal,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${resumen.respondidos} de ${resumen.total} respondidos',
                  style: const TextStyle(color: kTicketTextoSecundario),
                ),
                if (!completa) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Falta: ${resumen.obligatoriosFaltantes.join(', ')}',
                    style: const TextStyle(color: kTicketError),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (hallazgos > 0)
                InsigniaSuave(
                  color: kTicketAlerta,
                  icono: Icons.warning_amber_rounded,
                  texto: '$hallazgos ${hallazgos == 1 ? 'hallazgo' : 'hallazgos'}',
                ),
              if (!completa) ...[
                const SizedBox(height: 6),
                const InsigniaSuave(color: kTicketError, texto: 'Obligatorio'),
              ],
              if (completa && hallazgos == 0)
                const Icon(Icons.chevron_right, color: kTicketIcono),
            ],
          ),
        ],
      ),
    );
  }
}
