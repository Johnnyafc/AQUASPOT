// test/features/inventario/inventario_bloc_tiempo_real_test.dart
//
// Inventario en tiempo real: la primera lista llega de inmediato, las cargas
// masivas (varios lotes seguidos) se agrupan, el filtro se conserva, no se
// vuelve a suscribir y un corte de la escucha no borra lo que ya había.
import 'dart:async';
import 'dart:typed_data';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/inventario/domain/entities/item_inventario_entity.dart';
import 'package:aquaspot_postventa/features/inventario/domain/repositories/inventario_repository.dart';
import 'package:aquaspot_postventa/features/inventario/domain/usecases/cargar_stock_desde_excel_usecase.dart';
import 'package:aquaspot_postventa/features/inventario/domain/usecases/consultar_stock_items_usecase.dart';
import 'package:aquaspot_postventa/features/inventario/domain/usecases/escuchar_stock_inventario_usecase.dart';
import 'package:aquaspot_postventa/features/inventario/domain/usecases/obtener_stock_inventario_usecase.dart';
import 'package:aquaspot_postventa/features/inventario/presentation/bloc/inventario_bloc.dart';
import 'package:aquaspot_postventa/features/inventario/presentation/bloc/inventario_event.dart';
import 'package:aquaspot_postventa/features/inventario/presentation/bloc/inventario_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepoFalso implements InventarioRepository {
  final controller = StreamController<Either<Failure, List<ItemInventarioEntity>>>.broadcast();
  int escuchas = 0;

  @override
  Stream<Either<Failure, List<ItemInventarioEntity>>> escucharStockInventario() {
    escuchas++;
    return controller.stream;
  }

  @override
  Future<Either<Failure, int>> cargarStockDesdeExcel(Uint8List bytes) async => const Right(0);
  @override
  Future<Either<Failure, List<ItemInventarioEntity>>> obtenerStockInventario() async => const Right([]);
  @override
  Future<Either<Failure, Map<String, double>>> consultarStockItems(List<String> codigos) async => const Right({});
}

ItemInventarioEntity item(String codigo, double stock) => ItemInventarioEntity(
      codigo: codigo,
      descripcion: 'Repuesto $codigo',
      stockDisponible: stock,
      fechaActualizacion: DateTime(2026, 11, 17),
    );

InventarioBloc _crear(_RepoFalso repo) => InventarioBloc(
      cargarStockDesdeExcel: CargarStockDesdeExcelUseCase(repo),
      obtenerStockInventario: ObtenerStockInventarioUseCase(repo),
      consultarStockItems: ConsultarStockItemsUseCase(repo),
      escucharStockInventario: EscucharStockInventarioUseCase(repo),
      retrasoActualizacion: const Duration(milliseconds: 50),
    );

Future<void> esperar([int ms = 10]) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  test('la primera lista llega de inmediato y arma el mapa por código', () async {
    final repo = _RepoFalso();
    final bloc = _crear(repo);
    bloc.add(const CargarInventarioEvent());
    await esperar();
    repo.controller.add(Right([item('ins1', 5)]));
    await esperar();
    final estado = bloc.state as InventarioLoaded;
    expect(estado.mapaPorCodigo['INS1']!.stockDisponible, 5);
    await bloc.close();
  });

  test('una carga masiva en varios lotes se agrupa y queda el último', () async {
    final repo = _RepoFalso();
    final bloc = _crear(repo);
    final emitidos = <InventarioState>[];
    final sub = bloc.stream.listen(emitidos.add);
    bloc.add(const CargarInventarioEvent());
    await esperar();
    repo.controller.add(Right([item('A', 1)]));
    await esperar();
    repo.controller.add(Right([item('A', 2)]));
    repo.controller.add(Right([item('A', 3)]));
    repo.controller.add(Right([item('A', 4)]));
    await esperar(120);
    final cargados = emitidos.whereType<InventarioLoaded>().toList();
    expect(cargados.map((e) => e.items.first.stockDisponible).toList(), [1, 4]);
    await sub.cancel();
    await bloc.close();
  });

  test('el filtro se conserva cuando llega inventario nuevo', () async {
    final repo = _RepoFalso();
    final bloc = _crear(repo);
    bloc.add(const CargarInventarioEvent());
    await esperar();
    repo.controller.add(Right([item('FILTRO1', 1), item('OTRO', 1)]));
    await esperar();
    bloc.add(const FiltrarInventarioEvent('filtro'));
    await esperar();
    repo.controller.add(Right([item('FILTRO1', 9), item('OTRO', 9)]));
    await esperar(120);
    final estado = bloc.state as InventarioLoaded;
    expect(estado.itemsFiltrados.map((e) => e.codigo), ['FILTRO1']);
    expect(estado.itemsFiltrados.first.stockDisponible, 9);
    await bloc.close();
  });

  test('pedir cargar otra vez no vuelve a suscribirse', () async {
    final repo = _RepoFalso();
    final bloc = _crear(repo);
    bloc.add(const CargarInventarioEvent());
    bloc.add(const CargarInventarioEvent());
    await esperar();
    bloc.add(const CargarInventarioEvent());
    await esperar();
    expect(repo.escuchas, 1);
    await bloc.close();
  });

  test('un corte de la escucha no borra el inventario que ya había', () async {
    final repo = _RepoFalso();
    final bloc = _crear(repo);
    bloc.add(const CargarInventarioEvent());
    await esperar();
    repo.controller.add(Right([item('A', 1)]));
    await esperar();
    repo.controller.add(const Left(ServerFailure('sin red')));
    await esperar();
    expect(bloc.state, isA<InventarioLoaded>());
    // Tras el corte se puede volver a suscribir.
    bloc.add(const CargarInventarioEvent());
    await esperar();
    expect(repo.escuchas, 2);
    await bloc.close();
  });

  test('si la escucha falla antes de tener datos, se informa el error', () async {
    final repo = _RepoFalso();
    final bloc = _crear(repo);
    bloc.add(const CargarInventarioEvent());
    await esperar();
    repo.controller.add(const Left(ServerFailure('sin permiso')));
    await esperar();
    expect(bloc.state, isA<InventarioError>());
    await bloc.close();
  });
}
