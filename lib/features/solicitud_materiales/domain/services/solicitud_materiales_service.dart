// lib/features/solicitud_materiales/domain/services/solicitud_materiales_service.dart
//
// Reglas puras de la Generación de solicitud de materiales: buscar repuestos
// del inventario por código o descripción, armar y editar las líneas,
// validar y dar nombre al archivo. Dart puro (con tests).

import '../../../inventario/domain/entities/item_inventario_entity.dart';
import '../entities/solicitud_materiales.dart';

class SolicitudMaterialesService {
  /// Máximo de resultados que muestra el buscador.
  static const int limiteResultados = 30;

  static const String unidadPorDefecto = 'UNIDAD';

  // ------------------------------------------------------------ Búsqueda
  /// Minúsculas y sin tildes (la ñ cuenta como n).
  static String normalizar(String s) {
    const de = 'áàäâãéèëêíìïîóòöôõúùüûñç';
    const a = 'aaaaaeeeeiiiiooooouuuunc';
    final b = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      final i = de.indexOf(ch);
      b.write(i >= 0 ? a[i] : ch);
    }
    return b.toString();
  }

  static List<String> _palabras(String texto) =>
      normalizar(texto).split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();

  /// Repuestos que contienen TODAS las palabras buscadas, en cualquier orden,
  /// en el código o en la descripción. Sin texto no devuelve nada (no se
  /// lista todo el inventario). Primero el código exacto, luego los códigos
  /// que empiezan por lo escrito y después el resto por descripción.
  static List<ItemInventarioEntity> buscar(List<ItemInventarioEntity> inventario, String texto,
      {int limite = limiteResultados}) {
    final palabras = _palabras(texto);
    if (palabras.isEmpty) return const [];
    final crudo = normalizar(texto.trim());
    final encontrados = <ItemInventarioEntity>[];
    for (final item in inventario) {
      final buscable = normalizar('${item.codigo} ${item.descripcion}');
      if (palabras.every(buscable.contains)) encontrados.add(item);
    }
    int rango(ItemInventarioEntity i) {
      final codigo = normalizar(i.codigo);
      if (codigo == crudo) return 0;
      if (codigo.startsWith(crudo)) return 1;
      return 2;
    }

    encontrados.sort((a, b) {
      final r = rango(a).compareTo(rango(b));
      return r != 0 ? r : normalizar(a.descripcion).compareTo(normalizar(b.descripcion));
    });
    return encontrados.length > limite ? encontrados.sublist(0, limite) : encontrados;
  }

  // ------------------------------------------------------------ Líneas
  /// Suma sin arrastrar decimales de más (0.1 + 0.2 queda en 0.3).
  static double _sumar(double a, double b) => double.parse((a + b).toStringAsFixed(4));

  /// Agrega un repuesto del inventario; si el código ya está, suma la cantidad.
  static List<LineaSolicitud> agregar(List<LineaSolicitud> lineas, ItemInventarioEntity item, {double cantidad = 1}) {
    final clave = normalizar(item.codigo.trim());
    final i = lineas.indexWhere((l) => !l.esSinCodigo && normalizar(l.codigo.trim()) == clave);
    if (i >= 0) {
      return [
        for (var k = 0; k < lineas.length; k++)
          k == i ? lineas[k].copyWith(cantidad: _sumar(lineas[k].cantidad, cantidad)) : lineas[k],
      ];
    }
    return [
      ...lineas,
      LineaSolicitud(
        codigo: item.codigo.trim(),
        descripcion: item.descripcion.trim(),
        unidad: item.unidad.trim().isEmpty ? unidadPorDefecto : item.unidad.trim(),
        cantidad: cantidad,
        stockDisponible: item.stockNetoDisponible,
      ),
    ];
  }

  /// Agrega un repuesto que no está en el inventario; si ya hay uno igual
  /// (misma descripción y unidad) suma la cantidad.
  static List<LineaSolicitud> agregarSinCodigo(
    List<LineaSolicitud> lineas, {
    required String descripcion,
    String unidad = unidadPorDefecto,
    double cantidad = 1,
  }) {
    final desc = descripcion.trim();
    final uni = unidad.trim().isEmpty ? unidadPorDefecto : unidad.trim();
    final i = lineas.indexWhere((l) =>
        l.esSinCodigo && normalizar(l.descripcion.trim()) == normalizar(desc) && normalizar(l.unidad) == normalizar(uni));
    if (i >= 0) {
      return [
        for (var k = 0; k < lineas.length; k++)
          k == i ? lineas[k].copyWith(cantidad: _sumar(lineas[k].cantidad, cantidad)) : lineas[k],
      ];
    }
    return [...lineas, LineaSolicitud(codigo: '', descripcion: desc, unidad: uni, cantidad: cantidad)];
  }

  /// Cambia la cantidad de una línea (índice fuera de rango: no cambia nada).
  static List<LineaSolicitud> cambiarCantidad(List<LineaSolicitud> lineas, int indice, double cantidad) {
    if (indice < 0 || indice >= lineas.length) return lineas;
    return [
      for (var k = 0; k < lineas.length; k++) k == indice ? lineas[k].copyWith(cantidad: cantidad) : lineas[k],
    ];
  }

  /// Quita una línea (índice fuera de rango: no cambia nada).
  static List<LineaSolicitud> quitar(List<LineaSolicitud> lineas, int indice) {
    if (indice < 0 || indice >= lineas.length) return lineas;
    return [for (var k = 0; k < lineas.length; k++) if (k != indice) lineas[k]];
  }

  /// Número a partir de lo escrito ("2", "2.5", "2,5"); null si no es un
  /// número válido.
  static double? parsearCantidad(String texto) {
    final limpio = texto.trim().replaceAll(',', '.');
    if (limpio.isEmpty) return null;
    final v = double.tryParse(limpio);
    if (v == null || v.isNaN || v.isInfinite) return null;
    return v;
  }

  // ------------------------------------------------------------ Reglas
  /// True si se pide más que el stock disponible (solo repuestos con código).
  /// Es un aviso: no impide generar la solicitud.
  static bool superaStock(LineaSolicitud l) {
    final stock = l.stockDisponible;
    return !l.esSinCodigo && stock != null && l.cantidad > stock;
  }

  /// Mensaje del primer problema que impide generar el Excel; null si se puede.
  static String? validar(List<LineaSolicitud> lineas) {
    if (lineas.isEmpty) return 'Agrega al menos un repuesto.';
    for (final l in lineas) {
      if (l.cantidad <= 0) {
        final nombre = l.esSinCodigo ? l.descripcion : l.codigo;
        return 'La cantidad de "$nombre" debe ser mayor a 0.';
      }
    }
    return null;
  }

  // ------------------------------------------------------------ Salida
  /// Fecha como sale en el Excel: dd/MM/yyyy.
  static String formatearFecha(DateTime f) =>
      '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';

  /// Nombre del archivo: solicitud_materiales_20261203_1405.xlsx
  static String nombreArchivo(DateTime f) {
    String d(int n) => n.toString().padLeft(2, '0');
    return 'solicitud_materiales_${f.year}${d(f.month)}${d(f.day)}_${d(f.hour)}${d(f.minute)}.xlsx';
  }
}
