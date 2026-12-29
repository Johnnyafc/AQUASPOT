import 'package:flutter/foundation.dart' show debugPrint;
import '../models/ticket_model.dart';

/// Un documento de `tickets` tal como llega en la escucha.
class DocTicketVivo {
  final String id;
  final Map<String, dynamic> Function() datos;

  /// Tiene cambios de esta misma sesión que el servidor aún no confirma.
  final bool pendiente;

  const DocTicketVivo({required this.id, required this.datos, this.pendiente = false});
}

/// Arma la lista de tickets con cada aviso de Firestore, volviendo a leer solo
/// los documentos que cambiaron.
class ListaTicketsEnVivo {
  /// Con cuántos requerimientos quedó la última lista que confirmó el servidor
  /// en este equipo. La copia local se muestra solo si los tiene todos.
  final int? completosEnCopia;

  /// Avisa cuántos hay cada vez que la lista confirmada cambia de tamaño.
  final void Function(int cantidad)? alConfirmar;

  ListaTicketsEnVivo({this.completosEnCopia, this.alConfirmar});

  final Map<String, TicketModel> _leidos = {};
  final Set<String> _porLeer = {};
  bool _servidorRespondio = false;
  bool _hayCambios = true;
  int? _confirmados;

  /// Devuelve null si no hay nada nuevo que mostrar.
  List<TicketModel>? aplicar({
    required Iterable<DocTicketVivo> docs,
    required Set<String> cambiados,
    required bool deCache,
  }) {
    final lista = docs.toList();
    final ids = {for (final d in lista) d.id};
    if (_leidos.keys.any((id) => !ids.contains(id))) {
      _leidos.removeWhere((id, _) => !ids.contains(id));
      _hayCambios = true;
    }
    for (final d in lista) {
      if (d.pendiente) {
        // Sin confirmar: las fechas del servidor aún vienen vacías. Se deja la
        // versión anterior y se lee cuando se confirme.
        _porLeer.add(d.id);
        continue;
      }
      if (_leidos.containsKey(d.id) && !cambiados.contains(d.id) && !_porLeer.contains(d.id)) continue;
      _porLeer.remove(d.id);
      try {
        _leidos[d.id] = TicketModel.fromJson({...d.datos(), 'id': d.id});
      } catch (e) {
        // Un documento ilegible no corta la escucha.
        _leidos.remove(d.id);
        debugPrint('⚠️ Ticket ${d.id} omitido al escuchar: $e');
      }
      _hayCambios = true;
    }

    // Hasta que responda el servidor, la caché puede traer solo una parte.
    if (!deCache) {
      _servidorRespondio = true;
      if (_confirmados != lista.length) alConfirmar?.call(_confirmados = lista.length);
    }
    if (!_hayCambios || (!_servidorRespondio && !_copiaCompleta(lista.length))) return null;
    _hayCambios = false;
    return _leidos.values.toList()..sort((a, b) => b.id.compareTo(a.id));
  }

  /// Ni partes, ni cambios sin enviar: en esos casos se espera al servidor.
  bool _copiaCompleta(int cantidad) =>
      completosEnCopia != null && completosEnCopia! > 0 && cantidad >= completosEnCopia! && _porLeer.isEmpty;
}
