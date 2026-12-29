// lib/features/maquinaria/domain/entities/estado_item.dart
//
// Estado de un ítem del checklist de maquinaria: buen estado, mal estado
// operativo o no operativo. Los textos del Excel de inspección se leen con
// desdeTexto. Dominio puro: sin Flutter ni Firebase.

enum EstadoItem {
  buenEstado,
  malEstadoOperativo,
  noOperativo;

  /// Lee el texto del Excel ("BUEN ESTADO", "MAL ESTADO", "NO OPERATIVO") o la
  /// clave guardada (el name). Tolera mayúsculas, espacios y tildes. Otro valor
  /// o un dato que no es texto devuelve null. Va dentro del enum para que se
  /// llame como EstadoItem.desdeTexto.
  static EstadoItem? desdeTexto(Object? t) {
    if (t is! String) return null;
    final n = _normalizar(t);
    if (n == 'malestado') return EstadoItem.malEstadoOperativo;
    for (final e in EstadoItem.values) {
      if (n == _normalizar(e.name) || n == _normalizar(e.etiqueta)) return e;
    }
    return null;
  }
}

extension EstadoItemX on EstadoItem {
  String get etiqueta => switch (this) {
        EstadoItem.buenEstado => 'Buen estado',
        EstadoItem.malEstadoOperativo => 'Mal estado operativo',
        EstadoItem.noOperativo => 'No operativo',
      };

  /// 0 = buen estado, 1 = mal estado operativo, 2 = no operativo.
  int get gravedad => switch (this) {
        EstadoItem.buenEstado => 0,
        EstadoItem.malEstadoOperativo => 1,
        EstadoItem.noOperativo => 2,
      };

  /// Hallazgo = cualquier estado distinto de buen estado.
  bool get esHallazgo => gravedad > 0;

  /// Texto con el que se guarda en Firestore.
  String get clave => name;
}

/// Minúsculas, sin espacios y sin tildes, para comparar textos.
String _normalizar(String texto) => texto
    .toLowerCase()
    .replaceAll(RegExp(r'\s+'), '')
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u')
    .replaceAll('ü', 'u')
    .replaceAll('ñ', 'n');
