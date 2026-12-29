// lib/features/maquinaria/presentation/widgets/tarjeta_estado_activo_widget.dart
//
// Tarjeta de un activo en la pantalla de estado inicial (blueprint 2b, sección 3): serie,
// estado (Sin registrar en gris, En bodega o En <camaronera>) y horómetro si existe.
// Mientras se guarda muestra un indicador.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

class TarjetaEstadoActivoWidget extends StatelessWidget {
  const TarjetaEstadoActivoWidget(this.fila, this.guardando, this.onTap, {super.key});

  final FilaEstadoActivo fila;
  final bool guardando;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final estado = fila.estado;
    final horometro = estado?.ultimoHorometro;
    final color = estado == null
        ? kTicketAlerta
        : (estado.ubicacion == UbicacionActivo.camaronera
            ? kTicketExito
            : kTicketTextoSecundario);
    return PanelMaquinaria(
      margen: EdgeInsets.zero,
      acento: color,
      onTap: onTap,
      child: Row(
        children: [
          AvatarSuave(color: color, icono: iconoTipoActivo(fila.tipo)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fila.serie,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: kTicketTextoPrincipal,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: PildoraMaquinaria(
                    color: color,
                    icono: _iconoDe(estado),
                    texto: _textoEstado(estado),
                  ),
                ),
                if (horometro != null) ...[
                  const SizedBox(height: 6),
                  DatoIconoMaquinaria(
                    icono: Icons.speed_outlined,
                    texto: 'Horómetro: ${_textoNumero(horometro)}',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          guardando
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.edit_outlined, color: kTicketIcono),
        ],
      ),
    );
  }
}

/// Icono según dónde está el activo; sin estado, un signo de interrogación.
IconData _iconoDe(EstadoActivo? estado) {
  if (estado == null) return Icons.help_outline;
  return estado.ubicacion == UbicacionActivo.camaronera
      ? Icons.location_on_outlined
      : Icons.build_outlined;
}

/// Texto del estado: 'Sin registrar', 'En bodega' o `En <camaronera>`.
String _textoEstado(EstadoActivo? estado) {
  if (estado == null) return 'Sin registrar';
  if (estado.ubicacion == UbicacionActivo.taller) return 'En bodega';
  final lugar = estado.camaronera?.trim() ?? '';
  return lugar.isEmpty ? 'En camaronera' : 'En $lugar';
}

/// Entero sin decimales (2618) o decimal con coma (2618,5).
String _textoNumero(double valor) {
  final texto = valor == valor.truncateToDouble() ? valor.toInt().toString() : valor.toString();
  return texto.replaceAll('.', ',');
}
