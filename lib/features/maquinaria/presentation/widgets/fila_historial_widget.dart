// lib/features/maquinaria/presentation/widgets/fila_historial_widget.dart
//
// Fila del historial de un activo (blueprint 4b, sección 5): código, tipo, fecha,
// camaronera, horómetro y horas del viaje (si hay), hallazgos, requerimientos y
// si la recepción está confirmada.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/discrepancia_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_historial_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

class FilaHistorialWidget extends StatelessWidget {
  const FilaHistorialWidget(this.fila, {super.key});

  final FilaHistorialActivo fila;

  @override
  Widget build(BuildContext context) {
    final horometro = fila.horometro;
    final horas = fila.horasDelViaje;
    final camaronera = fila.camaronera.trim();
    final fecha = _fecha(fila.fecha);
    final esRetorno = fila.tipo == TipoMovimiento.retorno;
    final color = esRetorno ? kTicketExito : kTicketAcento;
    return PanelMaquinaria(
      acento: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarSuave(
                color: color,
                icono: esRetorno
                    ? Icons.assignment_return_outlined
                    : Icons.local_shipping_outlined,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fila.codigo,
                      style: const TextStyle(
                        color: kTicketTextoPrincipal,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      camaronera.isEmpty ? fecha : '$fecha · $camaronera',
                      style: const TextStyle(color: kTicketTextoSecundario, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PildoraMaquinaria(color: color, texto: _etiquetaTipo(fila.tipo)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              if (horometro != null)
                DatoIconoMaquinaria(
                  icono: Icons.speed_outlined,
                  texto: 'Horómetro: ${_numero(horometro)}',
                ),
              if (horas != null)
                DatoIconoMaquinaria(
                  icono: Icons.timer_outlined,
                  texto: 'Horas del viaje: ${_numero(horas)}',
                ),
              DatoIconoMaquinaria(
                icono: Icons.fact_check_outlined,
                texto: 'Hallazgos: ${fila.hallazgos}',
                color: fila.hallazgos > 0 ? kTicketAlerta : kTicketTextoSecundario,
                negrita: fila.hallazgos > 0,
              ),
              if (fila.requerimientos > 0)
                DatoIconoMaquinaria(
                  icono: Icons.build_outlined,
                  texto: 'Requerimientos: ${fila.requerimientos}',
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (fila.discrepancia != null) ...[
            PildoraMaquinaria(
              color: fila.discrepancia == EstadoDiscrepancia.pendiente
                  ? kTicketAlerta
                  : kTicketTextoSecundario,
              icono: Icons.report_problem_outlined,
              texto: 'Discrepancia · ${fila.discrepancia!.etiqueta}',
            ),
            const SizedBox(height: 8),
          ],
          _EstadoRecepcion(confirmada: fila.confirmada),
        ],
      ),
    );
  }
}

/// Píldora de la recepción: verde si está confirmada, ámbar si queda pendiente.
class _EstadoRecepcion extends StatelessWidget {
  const _EstadoRecepcion({required this.confirmada});

  final bool confirmada;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: PildoraMaquinaria(
        color: confirmada ? kTicketExito : kTicketAlerta,
        icono: confirmada ? Icons.check_circle_outline : Icons.hourglass_empty,
        texto: confirmada ? 'Recepción confirmada' : 'Pendiente de confirmar',
        tamanoTexto: 12,
      ),
    );
  }
}

/// Etiqueta del movimiento: 'Salida' o 'Retorno'.
String _etiquetaTipo(TipoMovimiento tipo) => switch (tipo) {
      TipoMovimiento.salida => 'Salida',
      TipoMovimiento.retorno => 'Retorno',
    };

/// Fecha como dd/MM/yyyy.
String _fecha(DateTime fecha) =>
    '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';

/// Sin decimales si es entero; si no, hasta dos decimales sin ceros sobrantes.
String _numero(double valor) => valor.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
