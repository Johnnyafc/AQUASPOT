// lib/features/catalogo/domain/services/costo_repuesto_service.dart
//
// Reglas puras (sin Flutter ni Firebase) del Costo U / Factor / PVP U de los
// repuestos. Solo aplican a Cosechadora y Contador; Caracol no cambia.
//
//   PVP U = Costo U / Factor        (Factor por defecto 0.5  =>  PVP = 2 x Costo)

class CostoRepuestoService {
  /// Factor con el que se calcula el PVP cuando el usuario no lo cambia.
  static const double factorPvpDefecto = 0.5;

  /// Equipos que manejan Costo U y PVP U por repuesto.
  static const Set<String> equiposConCostos = {
    'cosechadora',
    'contador',
    'bombatransferencia',
    'bomba_transferencia',
    'bomba de transferencia',
  };

  /// [equipo] puede venir como 'Cosechadora', 'BombaTransferencia', 'BOMBA DE TRANSFERENCIA', etc.
  static bool aplicaParaEquipo(String equipo) {
    final eq = equipo.trim().toLowerCase();
    if (equiposConCostos.contains(eq)) return true;
    final normalizado = eq.replaceAll(' ', '').replaceAll('_', '');
    return equiposConCostos.contains(normalizado);
  }

  static double redondear2(double v) => (v * 100).roundToDouble() / 100;

  /// PVP U a partir del costo y el factor. null si falta el costo o el factor
  /// no es válido (<= 0, NaN o infinito).
  static double? calcularPvp(double? costoUnitario, double factor) {
    if (costoUnitario == null || costoUnitario.isNaN || costoUnitario.isInfinite) return null;
    if (factor.isNaN || factor.isInfinite || factor <= 0) return null;
    return redondear2(costoUnitario / factor);
  }

  /// Factor equivalente cuando el usuario fija a mano el costo y el PVP.
  /// null si no se puede calcular.
  static double? calcularFactor(double? costoUnitario, double? pvpUnitario) {
    if (costoUnitario == null || pvpUnitario == null) return null;
    if (costoUnitario <= 0 || pvpUnitario <= 0) return null;
    return (costoUnitario / pvpUnitario * 10000).roundToDouble() / 10000;
  }

  /// Total de una línea: cantidad x valor unitario (null si no hay valor).
  static double? totalLinea(double? unitario, double cantidad) {
    if (unitario == null || cantidad.isNaN || cantidad < 0) return null;
    return redondear2(unitario * cantidad);
  }

  /// Valida lo escrito en el editor. Devuelve los mensajes de error (vacío = ok).
  static List<String> validar({required double cantidad, double? costoUnitario, double? pvpUnitario, required double factor}) {
    final errores = <String>[];
    if (cantidad.isNaN || cantidad < 0) errores.add('La cantidad no puede ser negativa.');
    if (costoUnitario != null && (costoUnitario.isNaN || costoUnitario < 0)) {
      errores.add('El costo unitario no puede ser negativo.');
    }
    if (pvpUnitario != null && (pvpUnitario.isNaN || pvpUnitario < 0)) {
      errores.add('El PVP unitario no puede ser negativo.');
    }
    if (factor.isNaN || factor <= 0) errores.add('El factor debe ser mayor que 0.');
    if (factor > 1.0) errores.add('El factor no puede ser mayor que 1.0.');
    return errores;
  }

  /// Lee un número escrito por una persona ("7,49", " 7.49 ", ""). null si vacío o inválido.
  static double? leerNumero(String texto) {
    final t = texto.trim().replaceAll(',', '.');
    if (t.isEmpty) return null;
    final v = double.tryParse(t);
    if (v == null || v.isNaN || v.isInfinite) return null;
    return v;
  }
}

