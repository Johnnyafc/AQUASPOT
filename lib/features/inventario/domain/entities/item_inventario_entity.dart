// lib/features/inventario/domain/entities/item_inventario_entity.dart
import 'package:equatable/equatable.dart';

class ItemInventarioEntity extends Equatable {
  final String codigo;            // SKU o código único en el sistema
  final String descripcion;       // Descripción del repuesto o insumo
  final double stockDisponible;   // Existencias actuales en bodega (espejo del ERP)
  final String unidad;            // UNIDAD, JGO, MTR, etc.
  final String? ubicacion;        // Percha, estante o bodega
  final DateTime fechaActualizacion;
  // NUEVO: cuanto de este codigo esta apartado por tickets Caracol que ya
  // generaron su evaluacion tecnica pero aun no llega a bodega (o no se
  // ha despachado del todo). Es un numero interno de la app -- el ERP no
  // lo conoce y la carga masiva por Excel NUNCA lo toca (ver
  // InventarioRemoteDataSourceImpl.guardarLoteInventario / toFirestore).
  final double stockReservado;
  // NUEVO (2026-11-19): la parte de stockReservado que ya es OFICIAL: lo
  // apartado por requerimientos que pasaron de Cotizado a Costos (o OT
  // evaluadas). Es intocable para los demás requerimientos y es lo que manda
  // la disponibilidad en Compras, Validación Bodega y Despacho. Tampoco lo
  // toca la carga por Excel.
  final double stockReservadoAprobado;
  // Costo unitario en bodega (cargado desde ERP/Excel o retroalimentado desde
  // la evaluación técnica).
  final double? costoUnitario;

  const ItemInventarioEntity({
    required this.codigo,
    required this.descripcion,
    required this.stockDisponible,
    this.unidad = 'UNIDAD',
    this.ubicacion,
    required this.fechaActualizacion,
    this.stockReservado = 0.0,
    this.stockReservadoAprobado = 0.0,
    this.costoUnitario,
  });

  // Lo realmente disponible para prometerle a un ticket nuevo: el fisico
  // (espejo del ERP) menos lo ya apartado por otros tickets Caracol.
  double get stockNetoDisponible => stockDisponible - stockReservado;

  ItemInventarioEntity copyWith({
    String? codigo,
    String? descripcion,
    double? stockDisponible,
    String? unidad,
    String? ubicacion,
    DateTime? fechaActualizacion,
    double? stockReservado,
    double? stockReservadoAprobado,
    double? costoUnitario,
  }) {
    return ItemInventarioEntity(
      codigo: codigo ?? this.codigo,
      descripcion: descripcion ?? this.descripcion,
      stockDisponible: stockDisponible ?? this.stockDisponible,
      unidad: unidad ?? this.unidad,
      ubicacion: ubicacion ?? this.ubicacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      stockReservado: stockReservado ?? this.stockReservado,
      stockReservadoAprobado: stockReservadoAprobado ?? this.stockReservadoAprobado,
      costoUnitario: costoUnitario ?? this.costoUnitario,
    );
  }

  @override
  List<Object?> get props => [
        codigo,
        descripcion,
        stockDisponible,
        unidad,
        ubicacion,
        fechaActualizacion,
        stockReservado,
        stockReservadoAprobado,
        costoUnitario,
      ];
}
