// lib/features/maquinaria/presentation/widgets/seccion_checklist_view.dart
//
// Vista de una sección del checklist (blueprint 1c, sección 3): un ItemChecklistWidget
// por ítem, con progreso y botón 'Volver a sistemas'. El plano pone
// SeccionChecklistView(SeccionAplicable seccion, ...); el resto de la firma se elige
// aquí: los callbacks reciben el id del ítem, que es lo que necesita el cubit.
// referencia (solo retorno, opcional) se pasa a cada ítem como estadoSalida y cantidadSalida.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/referencia_salida.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_service.dart';
import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/item_checklist_widget.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

class SeccionChecklistView extends StatelessWidget {
  const SeccionChecklistView(
    this.seccion,
    this.respuestas, {
    super.key,
    required this.onEstado,
    required this.onCantidad,
    this.onNoLleva,
    required this.onComentario,
    required this.onEvidencia,
    required this.onQuitarEvidencia,
    required this.onVolver,
    this.referencia,
  });

  final SeccionAplicable seccion;
  final Map<String, RespuestaItem> respuestas;
  final void Function(String itemId, EstadoItem estado) onEstado;
  final void Function(String itemId, int? cantidad) onCantidad;

  /// Solo salida: marca un accesorio como "No lleva". Null en retorno.
  final void Function(String itemId)? onNoLleva;
  final void Function(String itemId, String texto) onComentario;
  final void Function(String itemId, ArchivoAdjunto archivo) onEvidencia;
  final void Function(String itemId, int indice) onQuitarEvidencia;
  final VoidCallback onVolver;

  /// Lo que salió de la camaronera (solo retorno); null en salida.
  final ReferenciaSalida? referencia;

  @override
  Widget build(BuildContext context) {
    final respondidos = seccion.items.where((i) => respuestas[i.id]?.estado != null).length;
    return LayoutBuilder(
      builder: (context, constraints) => ContenidoCentradoMaquinaria(
        child: ListView(
          padding: rellenoPaginaMaquinaria(constraints.maxWidth),
          children: [
            _Progreso(
              titulo: seccion.seccion.etiqueta,
              respondidos: respondidos,
              total: seccion.items.length,
            ),
            if (seccion.seccion == SeccionChecklist.accesorios) const _AvisoAccesorios(),
            for (final item in seccion.items)
              ItemChecklistWidget(
                key: ValueKey(item.id),
                item: item,
                respuesta: respuestas[item.id],
                estadoSalida: referencia?.estadoDe(item.id),
                cantidadSalida: referencia?.cantidadDe(item.id),
                onEstado: (estado) => onEstado(item.id, estado),
                onCantidad: (cantidad) => onCantidad(item.id, cantidad),
                onNoLleva: onNoLleva != null && item.permiteNoLleva
                    ? () => onNoLleva!(item.id)
                    : null,
                onComentario: (texto) => onComentario(item.id, texto),
                onEvidencia: (archivo) => onEvidencia(item.id, archivo),
                onQuitarEvidencia: (indice) => onQuitarEvidencia(item.id, indice),
              ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: onVolver,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Volver a sistemas'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// Título de la sección y cuántos ítems van respondidos.
class _Progreso extends StatelessWidget {
  const _Progreso({required this.titulo, required this.respondidos, required this.total});

  final String titulo;
  final int respondidos;
  final int total;

  @override
  Widget build(BuildContext context) {
    final avance = total == 0 ? 0.0 : respondidos / total;
    final completo = total > 0 && respondidos == total;
    return PanelMaquinaria(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    color: kTicketTextoPrincipal,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              InsigniaSuave(
                color: completo ? kTicketExito : kTicketAcento,
                icono: completo ? Icons.check_circle_outline : Icons.pending_outlined,
                texto: '${(avance * 100).round()}%',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$respondidos de $total respondidos',
            style: const TextStyle(color: kTicketTextoSecundario),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: avance,
              minHeight: 8,
              color: completo ? kTicketExito : kTicketAcento,
              backgroundColor: kMaqBorde,
            ),
          ),
        ],
      ),
    );
  }
}

/// Aviso fijo de la sección Accesorios y botón para ver el plano de referencia.
class _AvisoAccesorios extends StatelessWidget {
  const _AvisoAccesorios();

  static const String texto =
      'No se cuentan los accesorios que ya vienen internos en las máquinas (por ejemplo, '
      'los codos ya instalados). Solo se cuentan los accesorios externos a la máquina.';

  @override
  Widget build(BuildContext context) {
    return PanelMaquinaria(
      acento: kTicketError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            texto,
            key: Key('aviso_accesorios'),
            style: TextStyle(color: kTicketError, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('ver_plano_caracol'),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => Dialog(
                child: Stack(
                  children: [
                    InteractiveViewer(
                      maxScale: 5,
                      child: Image.asset('assets/images/plano_caracol.webp'),
                    ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: IconButton(
                        tooltip: 'Cerrar',
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            icon: const Icon(Icons.image_outlined),
            label: const Text('Ver plano'),
          ),
        ],
      ),
    );
  }
}
