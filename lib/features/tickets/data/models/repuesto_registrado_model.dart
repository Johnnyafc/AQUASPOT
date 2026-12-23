// lib/features/tickets/data/models/repuesto_registrado_model.dart
import '../../domain/entities/repuesto_registrado_entity.dart';

class RepuestoRegistradoModel extends RepuestoRegistradoEntity {
  const RepuestoRegistradoModel({
    required super.codigo,
    required super.descripcion,
    super.unidad = 'UNIDAD',
    super.cantidad = 1.0,
    super.costoUnitario,
    super.factorPvp = 0.5,
    super.pvpUnitario,
  });

  factory RepuestoRegistradoModel.fromJson(Map<String, dynamic> json) {
    final factor = (json['factorPvp'] as num?)?.toDouble();
    return RepuestoRegistradoModel(
      codigo: json['codigo'] as String? ?? '',
      descripcion: json['descripcion'] as String? ?? '',
      unidad: json['unidad'] as String? ?? 'UNIDAD',
      cantidad: (json['cantidad'] as num?)?.toDouble() ?? 1.0,
      costoUnitario: (json['costoUnitario'] as num?)?.toDouble(),
      factorPvp: (factor != null && factor > 0) ? factor : 0.5,
      pvpUnitario: (json['pvpUnitario'] as num?)?.toDouble(),
    );
  }

  factory RepuestoRegistradoModel.fromMap(Map<String, dynamic> map) => RepuestoRegistradoModel.fromJson(map);

  factory RepuestoRegistradoModel.fromEntity(RepuestoRegistradoEntity entity) {
    return RepuestoRegistradoModel(
      codigo: entity.codigo,
      descripcion: entity.descripcion,
      unidad: entity.unidad,
      cantidad: entity.cantidad,
      costoUnitario: entity.costoUnitario,
      factorPvp: entity.factorPvp,
      pvpUnitario: entity.pvpUnitario,
    );
  }

  /// Los campos de costo solo se escriben cuando existen (retrocompatible).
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
