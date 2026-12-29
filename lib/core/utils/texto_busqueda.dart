/// Búsqueda de texto sin importar mayúsculas ni tildes.
class TextoBusqueda {
  /// Minúsculas y sin tildes (misma longitud que el texto original).
  static String normalizar(String s) {
    const de = 'áàäâéèëêíìïîóòöôúùüûñ';
    const a = 'aaaaeeeeiiiioooouuuun';
    final b = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      final i = de.indexOf(ch);
      b.write(i >= 0 ? a[i] : ch);
    }
    return b.toString();
  }

  static List<String> palabras(String texto) =>
      normalizar(texto).split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();

  /// Los elementos cuyo texto contiene todas las palabras de [consulta], en su
  /// mismo orden. Sin consulta, todos.
  static List<T> filtrar<T>(List<T> items, String consulta, String Function(T) textoDe) {
    final buscadas = palabras(consulta);
    if (buscadas.isEmpty) return items;
    return items.where((i) {
      final texto = normalizar(textoDe(i));
      return buscadas.every(texto.contains);
    }).toList();
  }
}
