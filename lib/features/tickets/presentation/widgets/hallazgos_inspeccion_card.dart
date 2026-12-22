// lib/features/tickets/presentation/widgets/hallazgos_inspeccion_card.dart
//
// Tarjeta "Hallazgos de la inspección" de la Evaluación Técnica de una OT que
// nace de una inspección de maquinaria: un ítem por componente, con su estado
// y, si lo tiene, la baja. El supervisor puede dar de baja los vigentes.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';

class HallazgosInspeccionCard extends StatelessWidget {
  final OrigenInspeccion origen;
  final bool puedeDarDeBaja;
  final void Function(ComponenteInspeccion)? onDarDeBaja;

  const HallazgosInspeccionCard(
    this.origen, {
    super.key,
    this.puedeDarDeBaja = false,
    this.onDarDeBaja,
  });

  @override
  Widget build(BuildContext context) {
    final codigos = origen.movimientoCodigos;
    final activo = '${_etiquetaActivo(origen.activoTipo)} ${origen.serie}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hallazgos de la inspección', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              codigos.isEmpty ? activo : '$activo · ${codigos.join(', ')}',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 8),
            if (origen.componentes.isEmpty) const Text('Sin componentes reportados.'),
            for (final componente in origen.componentes) ...[
              const Divider(height: 16),
              _FilaHallazgo(
                componente: componente,
                mostrarBoton: puedeDarDeBaja && componente.estaVigente && onDarDeBaja != null,
                onDarDeBaja: onDarDeBaja,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Un componente: nombre, sección, estado y, si lo tiene, la baja (atenuada).
class _FilaHallazgo extends StatelessWidget {
  final ComponenteInspeccion componente;
  final bool mostrarBoton;
  final void Function(ComponenteInspeccion)? onDarDeBaja;

  const _FilaHallazgo({
    required this.componente,
    required this.mostrarBoton,
    this.onDarDeBaja,
  });

  @override
  Widget build(BuildContext context) {
    final baja = componente.baja;
    final atenuado = baja != null;
    final estadoItem = EstadoItem.desdeTexto(componente.estado);
    final colorEstado = estadoItem == EstadoItem.noOperativo ? Colors.red.shade700 : Colors.orange.shade800;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          componente.nombre,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: atenuado ? Colors.grey.shade600 : null,
            decoration: atenuado ? TextDecoration.lineThrough : null,
          ),
        ),
        Text(componente.seccion, style: TextStyle(color: Colors.grey.shade700)),
        Text(
          estadoItem?.etiqueta ?? componente.estado,
          style: TextStyle(
            color: atenuado ? Colors.grey.shade600 : colorEstado,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (baja != null)
          Text(
            'Baja: ${baja.motivo.etiqueta}',
            style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600),
          ),
        if (baja != null && baja.nota.isNotEmpty)
          Text(
            baja.nota,
            style: TextStyle(color: Colors.grey.shade700, fontStyle: FontStyle.italic),
          ),
        if (mostrarBoton)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: Key('baja_${componente.movimientoId}_${componente.itemId}'),
              onPressed: () => onDarDeBaja?.call(componente),
              icon: const Icon(Icons.remove_circle_outline),
              label: const Text('Dar de baja'),
            ),
          ),
      ],
    );
  }
}

String _etiquetaActivo(String tipo) => switch (tipo) {
      'maquina' => 'Máquina',
      'caracol' => 'Caracol',
      'contador' => 'Contador',
      _ => tipo,
    };
