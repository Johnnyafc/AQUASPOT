import 'package:flutter/material.dart';
import 'package:aquaspot_postventa/features/fallas/domain/entities/metrica_falla_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/diagnostico_evaluacion_service.dart';

/// Tarjeta opcional "Diagnóstico de falla" de la Evaluación Técnica.
class TarjetaDiagnosticoFallaEvaluacion extends StatelessWidget {
  final List<DiagnosticoFallaEntity> fallas;
  final bool habilitado;
  final VoidCallback onAbrir;

  const TarjetaDiagnosticoFallaEvaluacion({
    super.key,
    required this.fallas,
    required this.habilitado,
    required this.onAbrir,
  });

  @override
  Widget build(BuildContext context) {
    final tieneFallas = fallas.isNotEmpty;

    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Diagnóstico de falla (opcional)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 24),
            if (tieneFallas)
              _ChipsDiagnosticoFallas(fallas: fallas)
            else
              const Text(
                'Sin diagnóstico. Puedes asignarlo ahora o después en Proceso de Trabajo.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('btn_diagnostico_evaluacion'),
              onPressed: habilitado ? onAbrir : null,
              icon: const Icon(Icons.build_circle_outlined),
              label: Text(tieneFallas ? 'Editar diagnóstico' : 'Asignar diagnóstico'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chips con la etiqueta de cada falla diagnosticada.
class _ChipsDiagnosticoFallas extends StatelessWidget {
  final List<DiagnosticoFallaEntity> fallas;

  const _ChipsDiagnosticoFallas({required this.fallas});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final falla in fallas)
          Chip(
            label: Text(DiagnosticoEvaluacionService.etiqueta(falla)),
          ),
      ],
    );
  }
}
