// lib/features/tickets/domain/services/costo_desde_inventario_service.dart
//
// Servicio de dominio puro (sin Flutter ni Firebase) para unificar los costos
// de repuestos entre inventario_bodega y la evaluación técnica.

import '../../../catalogo/domain/entities/item_catalogo_entity.dart';
import '../../../catalogo/domain/services/costo_repuesto_service.dart';
import '../../../inventario/domain/entities/item_inventario_entity.dart';

class CostoDesdeInventarioService {
  /// true solo Cosechadora / Contador / Bomba de transferencia.
  static bool aplica(String equipo) => CostoRepuestoService.aplicaParaEquipo(equipo);

  /// Código normalizado (trim + upperCase) -> costo > 0.
  /// Ignora nulos, 0, negativos, NaN y códigos vacíos.
  static Map<String, double> mapaCostos(List<ItemInventarioEntity> inventario) {
    final Map<String, double> res = {};
    for (final item in inventario) {
      final codigo = item.codigo.trim().toUpperCase();
      if (codigo.isEmpty) continue;
      final costo = item.costoUnitario;
      if (costo != null && !costo.isNaN && !costo.isInfinite && costo > 0) {
        res[codigo] = costo;
      }
    }
    return res;
  }

  /// Si el código del ítem tiene costo en [costos]: devuelve el ítem con ese costoUnitario y
  /// pvpUnitario = CostoRepuestoService.calcularPvp(costo, item.factorPvp).
  /// Si no: devuelve el ítem SIN cambios. Ítems "SIN CÓDIGO"/código vacío: sin cambios.
  static ItemCatalogoEntity aplicarAItem(ItemCatalogoEntity item, Map<String, double> costos) {
    final cod = item.codigo.trim().toUpperCase();
    if (cod.isEmpty || !costos.containsKey(cod)) {
      return item;
    }

    final costoInv = costos[cod]!;
    final factor = item.factorPvp > 0 ? item.factorPvp : CostoRepuestoService.factorPvpDefecto;
    final pvp = CostoRepuestoService.calcularPvp(costoInv, factor);

    return item.copyWith(
      costoUnitario: costoInv,
      factorPvp: factor,
      pvpUnitario: pvp,
    );
  }

  /// Aplica [aplicarAItem] a una lista de ítems de catálogo.
  static List<ItemCatalogoEntity> aplicarALista(List<ItemCatalogoEntity> items, Map<String, double> costos) {
    return items.map((it) => aplicarAItem(it, costos)).toList();
  }

  /// Decide si se escribe en inventario:
  /// costoEvaluacion > 0 (no NaN, no infinito) y
  /// (costoInventario == null || costoInventario <= 0 || |costoEvaluacion - costoInventario| >= 0.0001).
  static bool debeActualizarInventario({double? costoInventario, double? costoEvaluacion}) {
    if (costoEvaluacion == null || costoEvaluacion.isNaN || costoEvaluacion.isInfinite || costoEvaluacion <= 0) {
      return false;
    }
    if (costoInventario == null || costoInventario.isNaN || costoInventario.isInfinite || costoInventario <= 0) {
      return true;
    }
    return (costoEvaluacion - costoInventario).abs() >= 0.0001;
  }
}
