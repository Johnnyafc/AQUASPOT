// Ayuda de pruebas: como todos los ítems del checklist son obligatorios, estos
// helpers responden todo lo que aplica a una máquina (buen estado y, si el ítem
// pide cantidad, 2), dejando sin responder el ítem que se indique.

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_service.dart';

/// Respuestas de todos los ítems que aplican a [activos] (por defecto una AQ6 sola).
/// [omitir] es el id que se deja sin responder.
Map<String, RespuestaItem> respuestasCompletas({
  ActivosViaje activos = const ActivosViaje(serieMaquina: 'AQ6'),
  String? omitir,
}) {
  final caps = CapacidadesMaquinariaService.combinar(null);
  return {
    for (final s in ChecklistMaquinariaService.seccionesAplicables(activos, caps))
      for (final item in s.items)
        if (item.id != omitir)
          item.id: RespuestaItem(
            itemId: item.id,
            estado: EstadoItem.buenEstado,
            cantidad: item.conCantidad ? 2 : null,
          ),
  };
}
