import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/item_inventario_entity.dart';
import '../repositories/inventario_repository.dart';

/// Inventario de bodega en tiempo real (se actualiza solo tras una carga
/// masiva o cualquier cambio de stock / reservas).
class EscucharStockInventarioUseCase {
  final InventarioRepository repository;

  EscucharStockInventarioUseCase(this.repository);

  Stream<Either<Failure, List<ItemInventarioEntity>>> call() => repository.escucharStockInventario();
}
