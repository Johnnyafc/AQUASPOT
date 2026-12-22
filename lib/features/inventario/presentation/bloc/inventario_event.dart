import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import '../../domain/entities/item_inventario_entity.dart';

/// Llega desde la escucha en tiempo real (uso interno del bloc).
class InventarioActualizadoEvent extends InventarioEvent {
  final List<ItemInventarioEntity> items;
  const InventarioActualizadoEvent(this.items);

  @override
  List<Object?> get props => [items];
}

/// La escucha en tiempo real falló (uso interno del bloc).
class InventarioEscuchaFallidaEvent extends InventarioEvent {
  final String mensaje;
  const InventarioEscuchaFallidaEvent(this.mensaje);

  @override
  List<Object?> get props => [mensaje];
}

abstract class InventarioEvent extends Equatable {
  const InventarioEvent();

  @override
  List<Object?> get props => [];
}

class CargarInventarioEvent extends InventarioEvent {
  const CargarInventarioEvent();
}

class CargarStockExcelEvent extends InventarioEvent {
  final Uint8List bytes;
  const CargarStockExcelEvent(this.bytes);

  @override
  List<Object?> get props => [bytes];
}

class FiltrarInventarioEvent extends InventarioEvent {
  final String query;
  const FiltrarInventarioEvent(this.query);

  @override
  List<Object?> get props => [query];
}
