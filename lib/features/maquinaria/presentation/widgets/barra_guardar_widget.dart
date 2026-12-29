// lib/features/maquinaria/presentation/widgets/barra_guardar_widget.dart
//
// Barra inferior de la pantalla de salida (blueprint 1c, sección 3). Firma del plano:
// BarraGuardarWidget(bool puedeGuardar, List<String> faltantes, bool enviando,
// VoidCallback onGuardar). Si puede guardar: botón "Guardar salida" (deshabilitado con
// indicador mientras enviando). Si no: "Faltan N campos obligatorios" con los primeros
// 3 faltantes en texto.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

class BarraGuardarWidget extends StatelessWidget {
  const BarraGuardarWidget(
    this.puedeGuardar,
    this.faltantes,
    this.enviando,
    this.onGuardar, {
    super.key,
    this.avance = '',
  });

  final bool puedeGuardar;
  final List<String> faltantes;
  final bool enviando;
  final VoidCallback onGuardar;
  final String avance; // "Subiendo archivos: 3 de 8..." mientras se envía

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kMaqBorde)),
        boxShadow: [BoxShadow(color: Color(0x14101828), blurRadius: 16, offset: Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: ContenidoCentradoMaquinaria(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: puedeGuardar
                ? SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: enviando ? null : onGuardar,
                      icon: enviando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(enviando && avance.isNotEmpty ? avance : 'Guardar salida'),
                    ),
                  )
                : _AvisoFaltantes(faltantes: faltantes),
          ),
        ),
      ),
    );
  }
}

/// Cuántos campos faltan y los primeros tres, en texto.
class _AvisoFaltantes extends StatelessWidget {
  const _AvisoFaltantes({required this.faltantes});

  final List<String> faltantes;

  @override
  Widget build(BuildContext context) {
    final cantidad = faltantes.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kTicketAlerta.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: kTicketAlerta, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cantidad == 1
                      ? 'Falta 1 campo obligatorio'
                      : 'Faltan $cantidad campos obligatorios',
                  style: const TextStyle(
                    color: kTicketTextoPrincipal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                for (final falta in faltantes.take(3))
                  Text(
                    '• $falta',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: kTicketTextoSecundario),
                  ),
                if (cantidad > 3)
                  Text(
                    'y ${cantidad - 3} más',
                    style: const TextStyle(fontSize: 13, color: kTicketTextoSecundario),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
