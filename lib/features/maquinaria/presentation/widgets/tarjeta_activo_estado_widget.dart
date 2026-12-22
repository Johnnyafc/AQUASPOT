// lib/features/maquinaria/presentation/widgets/tarjeta_activo_estado_widget.dart
//
// Tarjeta de un activo en la pantalla de estado de activos (blueprint 4b, sección 5):
// serie, tipo, ubicación, horómetro, días en la ubicación y último movimiento.
// Toda la tarjeta es tocable (abre el historial del activo).

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

class TarjetaActivoEstadoWidget extends StatelessWidget {
  const TarjetaActivoEstadoWidget(
    this.fila,
    this.dias,
    this.onTap, {
    this.onDisponibilidad,
    super.key,
  });

  final FilaEstadoActivo fila;

  /// Días desde la última actualización del estado; null si no aplica.
  final int? dias;
  final VoidCallback onTap;

  /// Solo supervisor y administrador: abre el cambio Disponible / No disponible.
  final VoidCallback? onDisponibilidad;

  @override
  Widget build(BuildContext context) {
    final estado = fila.estado;
    final color = _colorDe(estado);
    final horometro = estado?.ultimoHorometro;
    final codigo = estado?.ultimoMovimientoCodigo;
    final cantidadDias = dias;
    return PanelMaquinaria(
      margen: EdgeInsets.zero,
      acento: color,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      etiquetaTipoActivo(fila.tipo),
                      style: const TextStyle(color: kTicketTextoSecundario, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: kTicketIcono),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PildoraMaquinaria(
                color: color,
                icono: _iconoDe(estado),
                texto: _textoUbicacion(estado),
              ),
              if (estado != null)
                PildoraMaquinaria(
                  color: estado.estaDisponible ? kTicketExito : kTicketError,
                  icono: estado.estaDisponible
                      ? Icons.check_circle_outline
                      : Icons.block_outlined,
                  texto: estado.estaDisponible ? 'Disponible' : 'No disponible',
                ),
              if (estado != null && onDisponibilidad != null)
                TextButton.icon(
                  onPressed: onDisponibilidad,
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: const Text('Cambiar disponibilidad'),
                ),
            ],
          ),
          if (estado != null &&
              !estado.estaDisponible &&
              (estado.disponibilidadMotivo ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Motivo: ${estado.disponibilidadMotivo}',
              style: const TextStyle(color: kTicketTextoSecundario, fontSize: 12.5),
            ),
          ],
          if (horometro != null || cantidadDias != null || (codigo != null && codigo.isNotEmpty))
            const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              if (horometro != null)
                DatoIconoMaquinaria(icono: Icons.speed_outlined, texto: 'Horómetro: ${_numero(horometro)}'),
              if (cantidadDias != null)
                DatoIconoMaquinaria(
                  icono: Icons.schedule,
                  texto: 'Desde hace $cantidadDias ${cantidadDias == 1 ? 'día' : 'días'}',
                ),
              if (codigo != null && codigo.isNotEmpty)
                DatoIconoMaquinaria(icono: Icons.history, texto: 'Último movimiento: $codigo'),
            ],
          ),
        ],
      ),
    );
  }
}

/// Color de la ubicación: neutro en bodega, verde en camaronera, ámbar sin registro.
Color _colorDe(EstadoActivo? estado) {
  if (estado == null) return kTicketAlerta;
  return estado.ubicacion == UbicacionActivo.taller ? kTicketTextoSecundario : kTicketExito;
}

/// Icono según dónde está el activo; sin estado, un signo de interrogación.
IconData _iconoDe(EstadoActivo? estado) {
  if (estado == null) return Icons.help_outline;
  return estado.ubicacion == UbicacionActivo.camaronera
      ? Icons.location_on_outlined
      : Icons.build_outlined;
}

/// Texto de la ubicación: 'Sin registrar', 'En bodega' o `En <camaronera>`.
String _textoUbicacion(EstadoActivo? estado) {
  if (estado == null) return 'Sin registrar';
  if (estado.ubicacion == UbicacionActivo.taller) return 'En bodega';
  final lugar = (estado.camaronera ?? '').trim();
  return lugar.isEmpty ? 'En camaronera' : 'En $lugar';
}

/// Sin decimales si es entero; si no, hasta dos decimales sin ceros sobrantes.
String _numero(double valor) => valor.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
