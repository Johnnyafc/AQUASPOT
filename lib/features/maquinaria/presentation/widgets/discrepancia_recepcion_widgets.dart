// lib/features/maquinaria/presentation/widgets/discrepancia_recepcion_widgets.dart
//
// Piezas de la discrepancia de recepción:
// - mostrarDialogoDiscrepancia: quien debía recibir no está de acuerdo; ve todo lo que se
//   revisó en el movimiento, marca los ítems con los que no está de acuerdo (el mensaje se
//   arma solo, como en los hallazgos), puede completarlo y agrega fotos (al menos una).
// - AvisoDiscrepancia: estado de la discrepancia dentro de la tarjeta, OT por OT.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/discrepancia_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/discrepancia_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/selector_archivo_widget.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

/// Lo que llena la persona al reportar la discrepancia.
class DatosDiscrepancia {
  /// Ítems del checklist con los que no está de acuerdo.
  final Set<String> itemIds;
  final String observacion;
  final List<ArchivoAdjunto> fotos;

  const DatosDiscrepancia({
    required this.itemIds,
    required this.observacion,
    required this.fotos,
  });
}

Future<DatosDiscrepancia?> mostrarDialogoDiscrepancia(
  BuildContext context,
  MovimientoMaquinaria m,
) {
  return showDialog<DatosDiscrepancia>(
    context: context,
    builder: (_) => _DialogoDiscrepancia(m),
  );
}

/// Ítems de una misma sección del movimiento (un bloque del listado).
class _Bloque {
  final String titulo;
  final List<ItemRevisado> items;

  const _Bloque(this.titulo, this.items);
}

class _DialogoDiscrepancia extends StatefulWidget {
  const _DialogoDiscrepancia(this.m);

  final MovimientoMaquinaria m;

  @override
  State<_DialogoDiscrepancia> createState() => _DialogoDiscrepanciaState();
}

class _DialogoDiscrepanciaState extends State<_DialogoDiscrepancia> {
  late final List<_Bloque> _bloques = _armarBloques(widget.m);
  final Set<String> _elegidos = {};
  final _observacion = TextEditingController();
  final List<ArchivoAdjunto> _fotos = [];
  List<String> _errores = const [];
  bool _verTodo = false;

  /// Si la persona ya escribió a mano, el mensaje automático no lo pisa.
  bool _editado = false;

  static List<_Bloque> _armarBloques(MovimientoMaquinaria m) {
    final bloques = <_Bloque>[];
    for (final r in DiscrepanciaService.itemsRevisados(m)) {
      final dueno = r.activo == null
          ? ''
          : '${DiscrepanciaService.etiquetaActivo(r.activo!)} ${r.serie} · ';
      final titulo = '$dueno${r.seccion.etiqueta}';
      if (bloques.isNotEmpty && bloques.last.titulo == titulo) {
        bloques.last.items.add(r);
      } else {
        bloques.add(_Bloque(titulo, [r]));
      }
    }
    return bloques;
  }

  @override
  void dispose() {
    _observacion.dispose();
    super.dispose();
  }

  void _alternar(String itemId, bool? marcado) {
    setState(() {
      if (marcado == true) {
        _elegidos.add(itemId);
      } else {
        _elegidos.remove(itemId);
      }
      if (!_editado) _observacion.text = DiscrepanciaService.mensaje(widget.m, _elegidos);
    });
  }

  void _enviar() {
    final errores = DiscrepanciaService.validarReporte(
      observacion: _observacion.text,
      cantidadFotos: _fotos.length,
      cantidadItems: _elegidos.length,
    );
    if (errores.isNotEmpty) {
      setState(() => _errores = errores);
      return;
    }
    Navigator.pop(
      context,
      DatosDiscrepancia(
        itemIds: Set.of(_elegidos),
        observacion: _observacion.text.trim(),
        fotos: List.of(_fotos),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('No estoy de acuerdo con lo revisado'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Marca los ítems con los que no estás de acuerdo. Se creará una OT por cada '
                'activo (los accesorios solo quedan en el mensaje) y el supervisor las '
                'validará antes de que puedas confirmar la recepción.',
                style: TextStyle(color: kTicketTextoSecundario, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _elegidos.isEmpty
                          ? 'Ningún ítem elegido'
                          : '${_elegidos.length} ítem(s) elegido(s)',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('discrepancia_ver_todo'),
                    onPressed: () => setState(() => _verTodo = !_verTodo),
                    icon: Icon(_verTodo ? Icons.unfold_less : Icons.unfold_more, size: 18),
                    label: Text(_verTodo ? 'Ocultar lo revisado' : 'Ver todo lo revisado'),
                  ),
                ],
              ),
              for (final b in _bloques) _BloqueItems(
                key: ValueKey('${b.titulo}_$_verTodo'),
                bloque: b,
                elegidos: _elegidos,
                expandido: _verTodo,
                onCambio: _alternar,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('discrepancia_observacion'),
                controller: _observacion,
                minLines: 3,
                maxLines: 8,
                onChanged: (_) => _editado = true,
                decoration: const InputDecoration(
                  labelText: 'Mensaje (se arma solo; puedes completarlo)',
                ),
              ),
              const SizedBox(height: 12),
              SelectorArchivoWidget(
                false,
                (archivo, _) => setState(() => _fotos.add(archivo)),
                etiqueta: 'Agregar foto',
              ),
              for (final entrada in _fotos.asMap().entries)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.image_outlined, size: 20),
                  title: Text(entrada.value.nombre, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    tooltip: 'Quitar',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() => _fotos.removeAt(entrada.key)),
                  ),
                ),
              for (final e in _errores)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(e, style: const TextStyle(color: kTicketError, fontSize: 13)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          key: const Key('discrepancia_enviar'),
          onPressed: _enviar,
          child: const Text('Crear OT y avisar al supervisor'),
        ),
      ],
    );
  }
}

/// Una sección con sus ítems y una casilla por ítem.
class _BloqueItems extends StatelessWidget {
  const _BloqueItems({
    super.key,
    required this.bloque,
    required this.elegidos,
    required this.expandido,
    required this.onCambio,
  });

  final _Bloque bloque;
  final Set<String> elegidos;
  final bool expandido;
  final void Function(String itemId, bool? marcado) onCambio;

  @override
  Widget build(BuildContext context) {
    final marcados = bloque.items.where((r) => elegidos.contains(r.item.itemId)).length;
    return ExpansionTile(
      initiallyExpanded: expandido || marcados > 0,
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      dense: true,
      title: Text(
        marcados == 0 ? bloque.titulo : '${bloque.titulo} ($marcados)',
        style: TextStyle(
          fontWeight: marcados == 0 ? FontWeight.w600 : FontWeight.w800,
          fontSize: 14,
        ),
      ),
      children: [
        for (final r in bloque.items)
          CheckboxListTile(
            key: Key('discrepancia_item_${r.item.itemId}'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: elegidos.contains(r.item.itemId),
            onChanged: (v) => onCambio(r.item.itemId, v),
            title: Text(r.item.nombre, style: const TextStyle(fontSize: 13.5)),
            subtitle: Text(
              _estado(r),
              style: TextStyle(
                fontSize: 12,
                color: (r.item.estado?.esHallazgo ?? false) ? kTicketError : kTicketTextoSecundario,
              ),
            ),
          ),
      ],
    );
  }

  static String _estado(ItemRevisado r) {
    final i = r.item;
    if (i.noLleva) return 'No lleva';
    final base = i.estado?.etiqueta ?? 'Sin revisar';
    final cantidad = i.cantidad != null ? ' · cantidad ${i.cantidad}' : '';
    final comentario = i.comentario.trim().isEmpty ? '' : ' · ${i.comentario.trim()}';
    return '$base$cantidad$comentario';
  }
}

/// Estado de la discrepancia dentro de la tarjeta de recepción, OT por OT.
class AvisoDiscrepancia extends StatelessWidget {
  const AvisoDiscrepancia(this.discrepancia, {super.key});

  final DiscrepanciaMovimiento discrepancia;

  static Color _color(EstadoDiscrepancia e) => switch (e) {
        EstadoDiscrepancia.pendiente => kTicketAlerta,
        EstadoDiscrepancia.validada => kTicketExito,
        EstadoDiscrepancia.rechazada => kTicketTextoSecundario,
      };

  @override
  Widget build(BuildContext context) {
    final d = discrepancia;
    final color = _color(d.estado);
    return PanelMaquinaria(
      margen: EdgeInsets.zero,
      acento: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InsigniaSuave(
            color: color,
            icono: Icons.report_problem_outlined,
            texto: 'Discrepancia · ${d.estado.etiqueta}',
            tamanoTexto: 12,
          ),
          const SizedBox(height: 6),
          Text('${d.porNombre}: ${d.observacion}'),
          const SizedBox(height: 4),
          if (d.estaPendiente)
            const Text(
              'El supervisor debe decidir todas las OT antes de que puedas confirmar la recepción.',
              style: TextStyle(color: kTicketTextoSecundario, fontSize: 12.5),
            ),
          for (final o in d.ots)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${o.serie} · OT ${o.ticketId}: ${o.estado.etiqueta}'
                '${o.estado == EstadoDiscrepancia.rechazada ? ' (OT anulada)' : ''}'
                '${o.nota.isEmpty ? '' : ' — ${o.nota}'}',
                style: TextStyle(color: _color(o.estado), fontSize: 12.5),
              ),
            ),
          if (d.ots.isEmpty && d.nota.isNotEmpty)
            Text('Nota del supervisor: ${d.nota}',
                style: const TextStyle(color: kTicketTextoSecundario, fontSize: 12.5)),
        ],
      ),
    );
  }
}
