// lib/features/catalogo/domain/services/buscador_inventario_service.dart
//
// Búsqueda de repuestos del inventario de Bodega (inventario_bodega). Servicio
// puro Dart: sin Flutter ni Firebase. La usan el Plan Maestro y la proforma editable.

import '../../../inventario/domain/entities/item_inventario_entity.dart';
import 'revision_codigos_plan_maestro_service.dart';

class BuscadorInventarioService {
  static const int maximoPorDefecto = 50;

  /// Filtra el inventario: todas las palabras escritas deben estar en el
  /// código o en la descripción, en cualquier orden y sin importar tildes ni
  /// mayúsculas. No filtra por stock (se puede elegir un repuesto sin existencias).
  /// Máximo [maximo] resultados.
  static List<ItemInventarioEntity> buscar(
    List<ItemInventarioEntity> inventario,
    String texto, {
    int maximo = maximoPorDefecto,
  }) {
    final palabras = RevisionCodigosPlanMaestroService.normalizarTexto(texto)
        .split(' ')
        .where((p) => p.isNotEmpty)
        .toList();
    if (palabras.isEmpty) return const [];
    return inventario
        .where((it) {
          final base = RevisionCodigosPlanMaestroService.normalizarTexto('${it.codigo} ${it.descripcion}');
          return palabras.every(base.contains);
        })
        .take(maximo)
        .toList();
  }
}
