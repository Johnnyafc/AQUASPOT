// lib/features/maquinaria/domain/services/camaroneras_maquinaria_service.dart
//
// Une las camaroneras de Sectores y viáticos con el catálogo propio de Maquinaria, sin
// repetidas: se comparan sin mayúsculas, tildes ni espacios sobrantes, y cuando un
// nombre está en las dos listas gana la escritura de Sectores. Solo dos nombres se
// unifican a mano (alias). Servicio puro Dart.

class CamaronerasMaquinariaService {
  /// Nombre (ya normalizado) -> nombre al que se unifica.
  static const Map<String, String> _alias = {
    'MARINASOL S.A.': 'MARINASOL',
    'JESUS DE EL GRAN PODER': 'JESUS DEL GRAN PODER',
  };

  /// Sectores primero (su escritura gana), luego el catálogo de Maquinaria; ordenado A-Z.
  static List<String> unir(List<String> sectores, List<String> catalogoMaquinaria) {
    final porClave = <String, String>{};
    for (final nombre in [...sectores, ...catalogoMaquinaria]) {
      final limpio = nombre.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (limpio.isEmpty) continue;
      porClave.putIfAbsent(clave(limpio), () => limpio);
    }
    final nombres = porClave.values.toList()
      ..sort((a, b) => clave(a).compareTo(clave(b)));
    return nombres;
  }

  /// Mayúsculas, sin tildes, sin espacios repetidos y con los alias aplicados.
  static String clave(String nombre) {
    final base = _sinTildes(nombre.trim().toUpperCase()).replaceAll(RegExp(r'\s+'), ' ');
    return _alias[base] ?? base;
  }

  static String _sinTildes(String s) {
    const de = 'ÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑ';
    const a = 'AAAAEEEEIIIIOOOOUUUUN';
    final b = StringBuffer();
    for (final r in s.runes) {
      final c = String.fromCharCode(r);
      final i = de.indexOf(c);
      b.write(i >= 0 ? a[i] : c);
    }
    return b.toString();
  }
}
