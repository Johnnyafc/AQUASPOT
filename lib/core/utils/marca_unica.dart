// lib/core/utils/marca_unica.dart

/// Milisegundos actuales, siempre distintos y crecientes: dos archivos con el
/// mismo nombre subidos en el mismo instante no se pisan en Storage.
class MarcaUnica {
  static int _ultima = 0;

  static int siguiente() {
    final ahora = DateTime.now().millisecondsSinceEpoch;
    return _ultima = ahora > _ultima ? ahora : _ultima + 1;
  }
}
