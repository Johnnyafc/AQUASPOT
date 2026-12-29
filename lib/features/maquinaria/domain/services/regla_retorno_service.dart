// lib/features/maquinaria/domain/services/regla_retorno_service.dart
//
// Reglas del retorno: un ítem solo puede mantenerse o empeorar respecto a lo que
// salió (buen estado < mal estado < no operativo); las cantidades de accesorios
// solo se comparan de forma informativa. Servicio puro Dart.

import '../entities/accesorio_faltante.dart';
import '../entities/estado_item.dart';
import '../entities/referencia_salida.dart';
import '../entities/respuesta_item.dart';

class ReglaRetornoService {
  /// true si `nuevo` no es mejor que lo que salió; sin estado de salida, cualquiera.
  static bool puedeElegir(EstadoItem? estadoSalida, EstadoItem nuevo) {
    return estadoSalida == null || nuevo.gravedad >= estadoSalida.gravedad;
  }

  /// Estados que pueden elegirse según lo que salió (en el orden del enum).
  static List<EstadoItem> permitidos(EstadoItem? estadoSalida) {
    return [
      for (final estado in EstadoItem.values)
        if (puedeElegir(estadoSalida, estado)) estado,
    ];
  }

  /// Un mensaje por cada ítem de la referencia que mejoró, en el orden de la referencia.
  static List<String> violaciones(
    Map<String, RespuestaItem> respuestas,
    ReferenciaSalida ref,
  ) {
    final mensajes = <String>[];
    for (final id in ref.items.keys) {
      final nuevo = respuestas[id]?.estado;
      final salida = ref.estadoDe(id);
      if (nuevo == null || salida == null) continue;
      if (!puedeElegir(salida, nuevo)) {
        mensajes.add('No se puede mejorar "${ref.nombreDe(id)}": salió en ${salida.etiqueta}.');
      }
    }
    return mensajes;
  }

  /// Respuesta de un accesorio marcado "No lleva" (cantidad 0, buen estado).
  static RespuestaItem respuestaNoLleva(String itemId) =>
      RespuestaItem(itemId: itemId, estado: EstadoItem.buenEstado, cantidad: 0);

  /// En el retorno, los accesorios que salieron "No lleva" quedan respondidos solos
  /// (no pueden cambiarse). Devuelve las mismas respuestas más esas.
  static Map<String, RespuestaItem> conNoLlevaDeLaSalida(
    Map<String, RespuestaItem> respuestas,
    ReferenciaSalida ref,
  ) {
    final nuevas = Map<String, RespuestaItem>.of(respuestas);
    for (final id in ref.items.keys) {
      final salida = ref.items[id];
      if (salida?.noLleva != true) continue;
      // Conserva el estado con que salió: no se puede "mejorar" en el retorno.
      nuevas[id] = RespuestaItem(
        itemId: id,
        estado: salida?.estado ?? EstadoItem.buenEstado,
        cantidad: 0,
      );
    }
    return nuevas;
  }

  /// Un mensaje por cada accesorio que vuelve con menos cantidad de la que salió.
  static List<String> accesoriosFaltantes(
    Map<String, RespuestaItem> respuestas,
    ReferenciaSalida ref,
  ) =>
      [
        for (final f in detalleFaltantes(respuestas, ref))
          '${f.nombre}: salieron ${f.salieron} y vuelven ${f.vuelven}.',
      ];

  /// Los accesorios que vuelven con menos cantidad de la que salió, con sus cantidades.
  static List<AccesorioFaltante> detalleFaltantes(
    Map<String, RespuestaItem> respuestas,
    ReferenciaSalida ref,
  ) {
    final faltantes = <AccesorioFaltante>[];
    for (final id in ref.items.keys) {
      final salieron = ref.cantidadDe(id);
      final vuelven = respuestas[id]?.cantidad;
      if (salieron == null || vuelven == null) continue;
      if (vuelven < salieron) {
        faltantes.add(AccesorioFaltante(
          itemId: id,
          nombre: ref.nombreDe(id) ?? id,
          salieron: salieron,
          vuelven: vuelven,
        ));
      }
    }
    return faltantes;
  }
}
