// lib/features/maquinaria/presentation/widgets/item_checklist_widget.dart
//
// Ítem del checklist (blueprint 1c, sección 3). Firma del widget:
// - item: definición del ítem (nombre, obligatorio, conCantidad).
// - respuesta: respuesta actual; null si no hay.
// - estadoSalida / cantidadSalida (solo retorno): cómo salió el ítem y con cuántas piezas;
//   null en salida. Los estados que no pueden elegirse quedan bloqueados con candado;
//   "Salió: <estado>" y "Salieron N" se muestran solo si vienen.
// - onEstado: al tocar Buen estado / Mal estado / No operativo.
// - onCantidad: campo numérico; solo aparece si conCantidad y hay estado.
// - onComentario: campo de comentario; solo si el estado es hallazgo.
// - onEvidencia / onQuitarEvidencia: fotos y videos opcionales de un hallazgo.
// Keys: item_<id>_buen, item_<id>_mal, item_<id>_no, item_<id>_cantidad,
// item_<id>_comentario.
// Los botones van en una fila de Expanded: a 360 px cada uno ocupa un tercio y el texto
// baja de línea dentro de su botón.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/definicion_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/regla_retorno_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/selector_archivo_widget.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

class ItemChecklistWidget extends StatelessWidget {
  const ItemChecklistWidget({
    super.key,
    required this.item,
    this.respuesta,
    this.estadoSalida,
    this.cantidadSalida,
    required this.onEstado,
    required this.onCantidad,
    this.onNoLleva,
    required this.onComentario,
    required this.onEvidencia,
    required this.onQuitarEvidencia,
  });

  final DefinicionItem item;
  final RespuestaItem? respuesta;

  /// Estado con el que salió el ítem (solo retorno); null en salida.
  final EstadoItem? estadoSalida;

  /// Cantidad con la que salió el ítem (solo retorno); null en salida.
  final int? cantidadSalida;

  final ValueChanged<EstadoItem> onEstado;
  final ValueChanged<int?> onCantidad;

  /// Solo accesorios en salida: botón "No lleva". Null = no se ofrece.
  final VoidCallback? onNoLleva;
  final ValueChanged<String> onComentario;
  final ValueChanged<ArchivoAdjunto> onEvidencia;
  final ValueChanged<int> onQuitarEvidencia;

  @override
  Widget build(BuildContext context) {
    final id = item.id;
    final estado = respuesta?.estado;
    final hallazgo = estado != null && estado.esHallazgo;
    final evidencias = respuesta?.evidencias ?? const <ArchivoAdjunto>[];
    final salida = estadoSalida;
    final buenBloqueado = !ReglaRetornoService.puedeElegir(salida, EstadoItem.buenEstado);
    final malBloqueado = !ReglaRetornoService.puedeElegir(salida, EstadoItem.malEstadoOperativo);
    final noBloqueado = !ReglaRetornoService.puedeElegir(salida, EstadoItem.noOperativo);
    // "No lleva" (cantidad 0): fijo en el retorno si así salió; en salida se puede deshacer.
    // En el retorno, 0 de algo que salió con cantidad es "vuelven 0", no "No lleva".
    final cantidadSalidaItem = cantidadSalida;
    final esNoLleva =
        respuesta?.noLleva == true && (cantidadSalidaItem == null || cantidadSalidaItem == 0);
    if (esNoLleva) {
      return PanelMaquinaria(
        acento: kTicketTextoSecundario,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Encabezado(nombre: item.nombre, obligatorio: item.obligatorio),
            const SizedBox(height: 8),
            Row(
              children: [
                const PildoraMaquinaria(
                  color: kTicketTextoSecundario,
                  icono: Icons.do_not_disturb_on_outlined,
                  texto: 'No lleva',
                ),
                const Spacer(),
                if (onNoLleva != null)
                  TextButton(
                    key: Key('item_${id}_no_lleva'),
                    onPressed: onNoLleva,
                    child: const Text('Deshacer'),
                  ),
              ],
            ),
          ],
        ),
      );
    }
    return PanelMaquinaria(
      acento: _colorDe(estado),
      padding: const EdgeInsets.all(14),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Encabezado(nombre: item.nombre, obligatorio: item.obligatorio),
            if (salida != null) ...[
              const SizedBox(height: 6),
              _PildoraSalida(texto: 'Salió: ${salida.etiqueta}'),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _BotonEstado(
                    key: Key('item_${id}_buen'),
                    texto: 'Buen estado',
                    color: kTicketExito,
                    icono: Icons.check_circle_outline,
                    seleccionado: estado == EstadoItem.buenEstado,
                    bloqueado: buenBloqueado,
                    onPressed: buenBloqueado ? null : () => onEstado(EstadoItem.buenEstado),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _BotonEstado(
                    key: Key('item_${id}_mal'),
                    texto: 'Mal estado',
                    color: kTicketAlerta,
                    icono: Icons.warning_amber_rounded,
                    seleccionado: estado == EstadoItem.malEstadoOperativo,
                    bloqueado: malBloqueado,
                    onPressed: malBloqueado ? null : () => onEstado(EstadoItem.malEstadoOperativo),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _BotonEstado(
                    key: Key('item_${id}_no'),
                    texto: 'No operativo',
                    color: kTicketError,
                    icono: Icons.cancel_outlined,
                    seleccionado: estado == EstadoItem.noOperativo,
                    bloqueado: noBloqueado,
                    onPressed: noBloqueado ? null : () => onEstado(EstadoItem.noOperativo),
                  ),
                ),
              ],
            ),
            if (onNoLleva != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: Key('item_${id}_no_lleva'),
                  onPressed: onNoLleva,
                  icon: const Icon(Icons.do_not_disturb_on_outlined, size: 18),
                  label: const Text('No lleva'),
                ),
              ),
            ],
            if (item.conCantidad && estado != null) ...[
              const SizedBox(height: 10),
              TextFormField(
                key: Key('item_${id}_cantidad'),
                initialValue: respuesta?.cantidad?.toString(),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Cantidad'),
                onChanged: (texto) => onCantidad(int.tryParse(texto)),
              ),
              if (cantidadSalida != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Salieron $cantidadSalida',
                  style: const TextStyle(color: kTicketTextoSecundario, fontSize: 12),
                ),
              ],
            ],
            if (hallazgo) ...[
              const SizedBox(height: 10),
              TextFormField(
                key: Key('item_${id}_comentario'),
                initialValue: respuesta?.comentario,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Comentario del hallazgo'),
                onChanged: onComentario,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SelectorArchivoWidget(
                    false,
                    (archivo, _) => onEvidencia(archivo),
                    etiqueta: 'Foto (opcional)',
                  ),
                  SelectorArchivoWidget(
                    true,
                    (archivo, _) => onEvidencia(archivo),
                    etiqueta: 'Video (opcional)',
                  ),
                ],
              ),
              if (evidencias.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('Evidencias adjuntas: ${evidencias.length}'),
                for (final entrada in evidencias.asMap().entries)
                  _FilaEvidencia(
                    nombre: entrada.value.nombre,
                    onQuitar: () => onQuitarEvidencia(entrada.key),
                  ),
              ],
            ],
          ],
        ),
    );
  }
}

/// Cómo salió el ítem, en una píldora neutra que acepta texto largo sin desbordar.
class _PildoraSalida extends StatelessWidget {
  const _PildoraSalida({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: kTicketIcono.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_shipping_outlined, size: 14, color: kTicketTextoSecundario),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              texto,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kTicketTextoSecundario,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Color de la franja según el estado elegido; neutro mientras no se responde.
Color? _colorDe(EstadoItem? estado) {
  if (estado == null) return null;
  return switch (estado) {
    EstadoItem.buenEstado => kTicketExito,
    EstadoItem.malEstadoOperativo => kTicketAlerta,
    EstadoItem.noOperativo => kTicketError,
  };
}

/// Nombre del ítem y la marca de obligatorio.
class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.nombre, required this.obligatorio});

  final String nombre;
  final bool obligatorio;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            nombre,
            style: const TextStyle(
              color: kTicketTextoPrincipal,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
        if (obligatorio) ...[
          const SizedBox(width: 8),
          const InsigniaSuave(color: kTicketError, texto: 'Obligatorio'),
        ],
      ],
    );
  }
}

/// Uno de los tres botones de estado: relleno si es el estado elegido.
class _BotonEstado extends StatelessWidget {
  const _BotonEstado({
    super.key,
    required this.texto,
    required this.color,
    required this.icono,
    required this.seleccionado,
    required this.onPressed,
    this.bloqueado = false,
  });

  final String texto;
  final Color color;
  final IconData icono;
  final bool seleccionado;

  /// null = deshabilitado (el estado no puede elegirse según lo que salió).
  final VoidCallback? onPressed;

  /// Muestra el candado: el estado no puede elegirse según lo que salió.
  final bool bloqueado;

  @override
  Widget build(BuildContext context) {
    final etiqueta = Text(
      texto,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        foregroundColor: seleccionado ? Colors.white : color,
        backgroundColor: seleccionado ? color : color.withValues(alpha: 0.06),
        side: BorderSide(color: seleccionado ? color : color.withValues(alpha: 0.45)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(bloqueado ? Icons.lock_outline : icono, size: 18),
          const SizedBox(height: 2),
          etiqueta,
        ],
      ),
    );
  }
}

/// Una evidencia ya elegida: nombre y botón para quitarla.
class _FilaEvidencia extends StatelessWidget {
  const _FilaEvidencia({required this.nombre, required this.onQuitar});

  final String nombre;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.only(left: 10),
      decoration: BoxDecoration(
        color: kMaqFondo,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.attach_file, size: 18, color: kTicketIcono),
          const SizedBox(width: 6),
          Expanded(child: Text(nombre, overflow: TextOverflow.ellipsis)),
          IconButton(
            tooltip: 'Quitar',
            icon: const Icon(Icons.close, size: 20),
            onPressed: onQuitar,
          ),
        ],
      ),
    );
  }
}
