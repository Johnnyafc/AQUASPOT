// lib/features/maquinaria/presentation/widgets/tarjeta_propuesta_requerimiento_widget.dart
//
// Tarjeta de una propuesta de requerimiento (un activo con hallazgos): casillas
// de componentes nuevos, descripción, evidencias extra y el botón Generar /
// Agregar a la OT abierta. No calcula reglas: recibe todo ya preparado.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/propuesta_requerimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/selector_archivo_widget.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

class TarjetaPropuestaRequerimientoWidget extends StatelessWidget {
  final PropuestaRequerimiento propuesta;
  final Set<String> seleccion;
  final String detalle;
  final List<ArchivoAdjunto> extras;
  final bool generando;
  final bool puedeGenerar;
  final RequerimientoGenerado? generado;
  final void Function(String itemId) onAlternar;
  final void Function(String texto) onDetalle;
  final void Function(ArchivoAdjunto archivo) onAgregarExtra;
  final void Function(int indice) onQuitarExtra;
  final VoidCallback onGenerar;

  const TarjetaPropuestaRequerimientoWidget({
    super.key,
    required this.propuesta,
    required this.seleccion,
    required this.detalle,
    required this.extras,
    required this.generando,
    required this.puedeGenerar,
    this.generado,
    required this.onAlternar,
    required this.onDetalle,
    required this.onAgregarExtra,
    required this.onQuitarExtra,
    required this.onGenerar,
  });

  @override
  Widget build(BuildContext context) {
    final serie = propuesta.grupo.serie;
    final ot = propuesta.otExistente;
    return PanelMaquinaria(
      acento: ot != null ? kTicketAlerta : kTicketAcento,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarSuave(
                color: kTicketAcento,
                icono: iconoTipoActivo(propuesta.grupo.activo),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${_etiquetaActivo(propuesta.grupo.activo)} $serie',
                  style: const TextStyle(
                    color: kTicketTextoPrincipal,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (ot != null) ...[
            const SizedBox(height: 12),
            Container(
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
                    child: Text(
                      'Ya hay una OT abierta: ${ot.id}. Los componentes nuevos se agregarán a esa OT.',
                      style: const TextStyle(color: kTicketTextoPrincipal),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          const TituloSeccionMaquinaria('Componentes con hallazgo', icono: Icons.checklist),
          if (propuesta.soloDuplicados)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Todos los componentes ya están reportados',
                style: TextStyle(color: kTicketTextoSecundario),
              ),
            ),
          for (final hallazgo in propuesta.grupo.hallazgos)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: seleccion.contains(hallazgo.itemId)
                    ? kTicketAcento.withValues(alpha: 0.06)
                    : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: seleccion.contains(hallazgo.itemId) ? kTicketAcento : kMaqBorde,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                key: Key('comp_${hallazgo.itemId}'),
                dense: true,
                activeColor: kTicketAcento,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                controlAffinity: ListTileControlAffinity.leading,
                value: seleccion.contains(hallazgo.itemId),
                onChanged: generando ? null : (_) => onAlternar(hallazgo.itemId),
                title: Text(
                  hallazgo.nombre,
                  style: const TextStyle(
                    color: kTicketTextoPrincipal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text('${hallazgo.seccion.etiqueta} · ${hallazgo.estado.etiqueta}'),
                secondary: Icon(
                  hallazgo.estado == EstadoItem.noOperativo
                      ? Icons.cancel_outlined
                      : Icons.warning_amber_rounded,
                  color: hallazgo.estado == EstadoItem.noOperativo
                      ? kTicketError
                      : kTicketAlerta,
                ),
              ),
              ),
            ),
          for (final duplicado in propuesta.duplicados)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: kMaqFondo,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                dense: true,
                leading: const Icon(Icons.check_circle_outline, color: kTicketIcono),
                title: Text(
                  duplicado.nombre,
                  style: const TextStyle(color: kTicketTextoSecundario),
                ),
                subtitle: const Text(
                  'Ya reportado',
                  style: TextStyle(color: kTicketTextoSecundario),
                ),
              ),
              ),
            ),
          const SizedBox(height: 12),
          TextFormField(
            key: Key('detalle_$serie'),
            initialValue: detalle,
            enabled: !generando,
            minLines: 2,
            maxLines: 4,
            onChanged: onDetalle,
            decoration: const InputDecoration(
              labelText: 'Descripción de la OT (mínimo 10 caracteres)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          for (final (indice, archivo) in extras.indexed)
            _FilaExtra(
              archivo: archivo,
              habilitado: !generando,
              onQuitar: () => onQuitarExtra(indice),
            ),
          AbsorbPointer(
            absorbing: generando,
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                SelectorArchivoWidget(
                  false,
                  (archivo, _) => onAgregarExtra(archivo),
                  etiqueta: 'Agregar foto',
                ),
                SelectorArchivoWidget(
                  true,
                  (archivo, _) => onAgregarExtra(archivo),
                  etiqueta: 'Agregar video',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: _AccionGenerar(
              propuesta: propuesta,
              generando: generando,
              puedeGenerar: puedeGenerar,
              generado: generado,
              onGenerar: onGenerar,
            ),
          ),
        ],
      ),
    );
  }
}

/// Una evidencia extra elegida para el requerimiento, con su opción de quitarla.
class _FilaExtra extends StatelessWidget {
  final ArchivoAdjunto archivo;
  final bool habilitado;
  final VoidCallback onQuitar;

  const _FilaExtra({
    required this.archivo,
    required this.habilitado,
    required this.onQuitar,
  });

  @override
  Widget build(BuildContext context) {
    final esVideo = (archivo.tipoContenido ?? '').startsWith('video/');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
      decoration: BoxDecoration(
        color: kTicketExito.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            esVideo ? Icons.videocam_outlined : Icons.check_circle_outline,
            size: 20,
            color: kTicketExito,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(archivo.nombre, overflow: TextOverflow.ellipsis)),
          TextButton(
            onPressed: habilitado ? onQuitar : null,
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
  }
}

/// Botón de la propuesta: "Generar requerimiento" o "Agregar a la OT abierta". Si ya se
/// generó, muestra el código; si todo está reportado, no muestra nada.
class _AccionGenerar extends StatelessWidget {
  final PropuestaRequerimiento propuesta;
  final bool generando;
  final bool puedeGenerar;
  final RequerimientoGenerado? generado;
  final VoidCallback onGenerar;

  const _AccionGenerar({
    required this.propuesta,
    required this.generando,
    required this.puedeGenerar,
    required this.generado,
    required this.onGenerar,
  });

  @override
  Widget build(BuildContext context) {
    final listo = generado;
    if (listo != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: PildoraMaquinaria(
          color: kTicketExito,
          icono: Icons.check_circle_outline,
          texto: 'Generado: ${listo.ticketCodigo}',
          tamanoTexto: 14,
        ),
      );
    }
    if (propuesta.soloDuplicados) return const SizedBox.shrink();
    final ot = propuesta.otExistente;
    return FilledButton.icon(
      key: Key('generar_${propuesta.grupo.serie}'),
      onPressed: (puedeGenerar && !generando) ? onGenerar : null,
      icon: generando
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.build_outlined),
      label: Text(ot == null ? 'Generar requerimiento' : 'Agregar a ${ot.id}'),
    );
  }
}

String _etiquetaActivo(TipoActivoMaquinaria activo) => switch (activo) {
      TipoActivoMaquinaria.maquina => 'Máquina',
      TipoActivoMaquinaria.caracol => 'Caracol',
      TipoActivoMaquinaria.contador => 'Contador',
    };
