// lib/features/catalogo/domain/entities/item_catalogo_entity.dart
import 'package:equatable/equatable.dart';

class ItemCatalogoEntity extends Equatable {
  final String codigo;
  final String descripcion;
  final String unidad;
  final double cantidad;
  // Solo Cosechadora y Contador (null en el resto): PVP U = Costo U / Factor.
  final double? costoUnitario;
  final double factorPvp;
  final double? pvpUnitario;

  const ItemCatalogoEntity({
    required this.codigo,
    required this.descripcion,
    this.unidad = 'UNIDAD',
    this.cantidad = 1.0,
    this.costoUnitario,
    this.factorPvp = 0.5,
    this.pvpUnitario,
  });

  double? get costoTotal => costoUnitario == null ? null : (costoUnitario! * cantidad * 100).roundToDouble() / 100;
  double? get pvpTotal => pvpUnitario == null ? null : (pvpUnitario! * cantidad * 100).roundToDouble() / 100;

  /// [sinCostos] = true borra Costo U y PVP U (el factor vuelve al valor por defecto).
  ItemCatalogoEntity copyWith({
    String? codigo,
    String? descripcion,
    String? unidad,
    double? cantidad,
    double? costoUnitario,
    double? factorPvp,
    double? pvpUnitario,
    bool sinCostos = false,
  }) {
    return ItemCatalogoEntity(
      codigo: codigo ?? this.codigo,
      descripcion: descripcion ?? this.descripcion,
      unidad: unidad ?? this.unidad,
      cantidad: cantidad ?? this.cantidad,
      costoUnitario: sinCostos ? null : (costoUnitario ?? this.costoUnitario),
      factorPvp: sinCostos ? 0.5 : (factorPvp ?? this.factorPvp),
      pvpUnitario: sinCostos ? null : (pvpUnitario ?? this.pvpUnitario),
    );
  }

  @override
  List<Object?> get props => [codigo, descripcion, unidad, cantidad, costoUnitario, factorPvp, pvpUnitario];
}
