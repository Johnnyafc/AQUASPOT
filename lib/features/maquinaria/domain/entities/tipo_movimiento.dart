// lib/features/maquinaria/domain/entities/tipo_movimiento.dart
//
// Tipo de movimiento de un activo (máquina, caracol o contador): salida a la
// camaronera o retorno de ella. Dominio puro.

enum TipoMovimiento {
  salida,
  retorno;

  /// Lee la etiqueta ("Salida a camaronera") o la clave (el name), sin importar
  /// mayúsculas ni espacios. Otro valor devuelve null. Va dentro del enum para
  /// que se llame como TipoMovimiento.desdeTexto.
  static TipoMovimiento? desdeTexto(Object? t) {
    if (t is! String) return null;
    final n = _sinEspaciosMinusculas(t);
    for (final v in TipoMovimiento.values) {
      if (n == _sinEspaciosMinusculas(v.name) || n == _sinEspaciosMinusculas(v.etiqueta)) {
        return v;
      }
    }
    return null;
  }
}

extension TipoMovimientoX on TipoMovimiento {
  String get etiqueta => switch (this) {
        TipoMovimiento.salida => 'Salida a camaronera',
        TipoMovimiento.retorno => 'Retorno de camaronera',
      };

  /// Texto con el que se guarda en Firestore.
  String get clave => name;
}

String _sinEspaciosMinusculas(String texto) => texto.replaceAll(RegExp(r'\s+'), '').toLowerCase();
