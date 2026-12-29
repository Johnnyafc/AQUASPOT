// lib/features/catalogo/data/models/item_catalogo_model.dart
import '../../domain/entities/item_catalogo_entity.dart';

class ItemCatalogoModel extends ItemCatalogoEntity {
  const ItemCatalogoModel({
    required super.codigo,
    required super.descripcion,
    super.unidad = 'UNIDAD',
    super.cantidad = 1.0,
    super.costoUnitario,
    super.factorPvp = 0.5,
    super.pvpUnitario,
  });

  factory ItemCatalogoModel.fromJson(Map<String, dynamic> json) {
    final factor = (json['factorPvp'] as num?)?.toDouble();
    return ItemCatalogoModel(
      codigo: json['codigo'] as String? ?? '',
      descripcion: json['descripcion'] as String? ?? '',
      unidad: json['unidad'] as String? ?? 'UNIDAD',
      cantidad: (json['cantidad'] as num?)?.toDouble() ?? 1.0,
      costoUnitario: (json['costoUnitario'] as num?)?.toDouble(),
      factorPvp: (factor != null && factor > 0) ? factor : 0.5,
      pvpUnitario: (json['pvpUnitario'] as num?)?.toDouble(),
    );
  }

  factory ItemCatalogoModel.fromMap(Map<String, dynamic> map) => ItemCatalogoModel.fromJson(map);

  factory ItemCatalogoModel.fromEntity(ItemCatalogoEntity entity) {
    return ItemCatalogoModel(
      codigo: entity.codigo,
      descripcion: entity.descripcion,
      unidad: entity.unidad,
      cantidad: entity.cantidad,
      costoUnitario: entity.costoUnitario,
      factorPvp: entity.factorPvp,
      pvpUnitario: entity.pvpUnitario,
    );
  }

  /// Los campos de costo solo se escriben cuando existen: los ítems de
  /// Caracol (y los antiguos) quedan idénticos en Firestore.
  Map<String, dynamic> toJson() {
    return {
      'codigo': codigo,
      'descripcion': descripcion,
      'unidad': unidad,
      'cantidad': cantidad,
      if (costoUnitario != null) 'costoUnitario': costoUnitario,
      if (costoUnitario != null || pvpUnitario != null) 'factorPvp': factorPvp,
      if (pvpUnitario != null) 'pvpUnitario': pvpUnitario,
    };
  }

  Map<String, dynamic> toMap() => toJson();
}
