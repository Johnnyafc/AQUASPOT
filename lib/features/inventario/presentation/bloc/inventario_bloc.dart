import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/item_inventario_entity.dart';
import '../../domain/usecases/cargar_stock_desde_excel_usecase.dart';
import '../../domain/usecases/consultar_stock_items_usecase.dart';
import '../../domain/usecases/escuchar_stock_inventario_usecase.dart';
import '../../domain/usecases/obtener_stock_inventario_usecase.dart';
import 'inventario_event.dart';
import 'inventario_state.dart';

/// Inventario de bodega compartido por toda la app.
///
/// Desde 2026-11-17 escucha `inventario_bodega` en TIEMPO REAL: cuando alguien
/// sube el Excel de stock (o cambia una reserva) todas las sesiones abiertas
/// reciben el inventario nuevo sin recargar. La primera lista se emite de
/// inmediato; las siguientes se agrupan [retrasoActualizacion] para que una
/// carga masiva (varios lotes seguidos) no redibuje las pantallas varias veces.
class InventarioBloc extends Bloc<InventarioEvent, InventarioState> {
  final CargarStockDesdeExcelUseCase cargarStockDesdeExcel;
  final ObtenerStockInventarioUseCase obtenerStockInventario;
  final ConsultarStockItemsUseCase consultarStockItems;
  final EscucharStockInventarioUseCase escucharStockInventario;
  final Duration retrasoActualizacion;

  StreamSubscription<Either<Failure, List<ItemInventarioEntity>>>? _suscripcion;
  Timer? _temporizador;
  List<ItemInventarioEntity>? _pendiente;
  bool _primeraLista = true;
  String _filtro = '';

  InventarioBloc({
    required this.cargarStockDesdeExcel,
    required this.obtenerStockInventario,
    required this.consultarStockItems,
    required this.escucharStockInventario,
    this.retrasoActualizacion = const Duration(milliseconds: 500),
  }) : super(const InventarioInitial()) {
    on<CargarInventarioEvent>(_onCargarInventario);
    on<CargarStockExcelEvent>(_onSubirExcel);
    on<FiltrarInventarioEvent>(_onFiltrarInventario);
    on<InventarioActualizadoEvent>(_onInventarioActualizado);
    on<InventarioEscuchaFallidaEvent>(_onEscuchaFallida);
  }

  Future<void> _onCargarInventario(
    CargarInventarioEvent event,
    Emitter<InventarioState> emit,
  ) async {
    // Ya se escucha en vivo: el estado siempre está al día, no hay que recargar.
    if (_suscripcion != null) return;
    if (state is! InventarioLoaded) {
      emit(const InventarioLoading('Cargando inventario de bodega...'));
    }
    _primeraLista = true;
    _suscripcion = escucharStockInventario().listen((resultado) {
      resultado.fold(
        (failure) {
          if (!isClosed) add(InventarioEscuchaFallidaEvent(failure.message));
        },
        _recibir,
      );
    });
  }

  void _recibir(List<ItemInventarioEntity> items) {
    if (isClosed) return;
    if (_primeraLista) {
      _primeraLista = false;
      add(InventarioActualizadoEvent(items));
      return;
    }
    _pendiente = items;
    _temporizador?.cancel();
    _temporizador = Timer(retrasoActualizacion, () {
      final lista = _pendiente;
      _pendiente = null;
      if (!isClosed && lista != null) add(InventarioActualizadoEvent(lista));
    });
  }

  void _onInventarioActualizado(
    InventarioActualizadoEvent event,
    Emitter<InventarioState> emit,
  ) {
    _emitirCargado(event.items, emit);
  }

  Future<void> _onEscuchaFallida(
    InventarioEscuchaFallidaEvent event,
    Emitter<InventarioState> emit,
  ) async {
    // La escucha terminó: se suelta para que el próximo CargarInventarioEvent
    // vuelva a suscribirse. Si ya había datos, se conservan (las pantallas no
    // se quedan en blanco por un corte de red).
    await _suscripcion?.cancel();
    _suscripcion = null;
    if (state is! InventarioLoaded) emit(InventarioError(event.mensaje));
  }

  Future<void> _onSubirExcel(
    CargarStockExcelEvent event,
    Emitter<InventarioState> emit,
  ) async {
    emit(const InventarioLoading('Importando archivo de stock...'));
    final result = await cargarStockDesdeExcel(event.bytes);
    await result.fold(
      (failure) async {
        emit(InventarioError(failure.message));
      },
      (count) async {
        emit(InventarioOperacionSuccess(
          mensaje: 'Se actualizaron $count ítems en bodega exitosamente',
          totalProcesados: count,
        ));
        final reloadResult = await obtenerStockInventario();
        reloadResult.fold(
          (failure) => emit(InventarioError(failure.message)),
          (items) => _emitirCargado(items, emit),
        );
      },
    );
  }

  void _onFiltrarInventario(
    FiltrarInventarioEvent event,
    Emitter<InventarioState> emit,
  ) {
    _filtro = event.query.trim().toLowerCase();
    if (state is InventarioLoaded) {
      final current = state as InventarioLoaded;
      emit(current.copyWith(itemsFiltrados: _aplicarFiltro(current.items)));
    }
  }

  List<ItemInventarioEntity> _aplicarFiltro(List<ItemInventarioEntity> items) {
    if (_filtro.isEmpty) return items;
    return items.where((it) {
      return it.codigo.toLowerCase().contains(_filtro) || it.descripcion.toLowerCase().contains(_filtro);
    }).toList();
  }

  void _emitirCargado(
    List<ItemInventarioEntity> items,
    Emitter<InventarioState> emit,
  ) {
    final mapaPorCodigo = <String, ItemInventarioEntity>{};
    for (final item in items) {
      mapaPorCodigo[item.codigo.toUpperCase().trim()] = item;
    }
    emit(InventarioLoaded(
      items: items,
      itemsFiltrados: _aplicarFiltro(items),
      mapaPorCodigo: mapaPorCodigo,
    ));
  }

  @override
  Future<void> close() async {
    _temporizador?.cancel();
    await _suscripcion?.cancel();
    return super.close();
  }
}
