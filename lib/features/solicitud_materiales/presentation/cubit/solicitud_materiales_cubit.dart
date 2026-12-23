// lib/features/solicitud_materiales/presentation/cubit/solicitud_materiales_cubit.dart
//
// 🧭 Cubit de la Generación de solicitud de materiales: escucha el inventario
// en vivo, guarda el encabezado, la búsqueda y las líneas, y arma el Excel.
// Las reglas viven en SolicitudMaterialesService; aquí solo se orquestan.

import 'dart:async';
import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../inventario/domain/entities/item_inventario_entity.dart';
import '../../../inventario/domain/usecases/escuchar_stock_inventario_usecase.dart';
import '../../domain/entities/solicitud_materiales.dart';
import '../../domain/services/solicitud_materiales_service.dart';
import '../services/generador_excel_solicitud_materiales.dart';

typedef _S = SolicitudMaterialesService;

enum CampoEncabezado { revisionTecnica, centroCosto, equipo, proyecto, cargo, serie, consumoTransferencia }

class SolicitudMaterialesState extends Equatable {
  final bool cargando;
  final String? error;

  /// Falla al leer el inventario: se queda fija (no se borra al mostrar el
  /// aviso) para que el buscador no diga "sin resultados" por error.
  final String? errorInventario;
  final List<ItemInventarioEntity> inventario;
  final String busqueda;
  final List<ItemInventarioEntity> resultados;
  final EncabezadoSolicitud encabezado;
  final List<LineaSolicitud> lineas;

  const SolicitudMaterialesState({
    this.cargando = true,
    this.error,
    this.errorInventario,
    this.inventario = const [],
    this.busqueda = '',
    this.resultados = const [],
    this.encabezado = const EncabezadoSolicitud(),
    this.lineas = const [],
  });

  /// El Excel se puede generar cuando todas las líneas son válidas.
  bool get puedeGenerar => _S.validar(lineas) == null;

  SolicitudMaterialesState copyWith({
    bool? cargando,
    Object? error = _sinCambio,
    Object? errorInventario = _sinCambio,
    List<ItemInventarioEntity>? inventario,
    String? busqueda,
    List<ItemInventarioEntity>? resultados,
    EncabezadoSolicitud? encabezado,
    List<LineaSolicitud>? lineas,
  }) {
    return SolicitudMaterialesState(
      cargando: cargando ?? this.cargando,
      error: identical(error, _sinCambio) ? this.error : error as String?,
      errorInventario: identical(errorInventario, _sinCambio) ? this.errorInventario : errorInventario as String?,
      inventario: inventario ?? this.inventario,
      busqueda: busqueda ?? this.busqueda,
      resultados: resultados ?? this.resultados,
      encabezado: encabezado ?? this.encabezado,
      lineas: lineas ?? this.lineas,
    );
  }

  @override
  List<Object?> get props => [cargando, error, errorInventario, inventario, busqueda, resultados, encabezado, lineas];
}

const Object _sinCambio = Object();

/// Excel listo con el nombre con el que se descarga.
class ExcelSolicitud {
  final Uint8List bytes;
  final String nombre;
  const ExcelSolicitud(this.bytes, this.nombre);
}

class SolicitudMaterialesCubit extends Cubit<SolicitudMaterialesState> {
  final EscucharStockInventarioUseCase escucharStock;
  final DateTime Function() reloj;
  StreamSubscription? _suscripcion;

  SolicitudMaterialesCubit({required this.escucharStock, DateTime Function()? reloj})
      : reloj = reloj ?? DateTime.now,
        super(const SolicitudMaterialesState());

  /// Fecha de ahora (la que sale en pantalla y en el Excel).
  DateTime get ahora => reloj();

  /// Empieza (o reintenta) la lectura del inventario.
  void iniciar() {
    _suscripcion?.cancel();
    emit(state.copyWith(cargando: true, errorInventario: null));
    _suscripcion = escucharStock().listen((resultado) {
      resultado.fold(
        (f) => emit(state.copyWith(cargando: false, error: f.message, errorInventario: f.message)),
        (items) => emit(state.copyWith(
          cargando: false,
          error: null,
          errorInventario: null,
          inventario: items,
          resultados: _S.buscar(items, state.busqueda),
        )),
      );
    });
  }

  void cambiarEncabezado(CampoEncabezado campo, String valor) {
    final e = state.encabezado;
    emit(state.copyWith(
      encabezado: switch (campo) {
        CampoEncabezado.revisionTecnica => e.copyWith(revisionTecnica: valor),
        CampoEncabezado.centroCosto => e.copyWith(centroCosto: valor),
        CampoEncabezado.equipo => e.copyWith(equipo: valor),
        CampoEncabezado.proyecto => e.copyWith(proyecto: valor),
        CampoEncabezado.cargo => e.copyWith(cargo: valor),
        CampoEncabezado.serie => e.copyWith(serie: valor),
        CampoEncabezado.consumoTransferencia => e.copyWith(consumoTransferencia: valor),
      },
    ));
  }

  void buscar(String texto) {
    emit(state.copyWith(busqueda: texto, resultados: _S.buscar(state.inventario, texto)));
  }

  void agregar(ItemInventarioEntity item) {
    emit(state.copyWith(lineas: _S.agregar(state.lineas, item)));
  }

  void agregarSinCodigo({required String descripcion, required String unidad, required double cantidad}) {
    emit(state.copyWith(
      lineas: _S.agregarSinCodigo(state.lineas, descripcion: descripcion, unidad: unidad, cantidad: cantidad),
    ));
  }

  void cambiarCantidad(int indice, double cantidad) {
    emit(state.copyWith(lineas: _S.cambiarCantidad(state.lineas, indice, cantidad)));
  }

  void quitar(int indice) {
    emit(state.copyWith(lineas: _S.quitar(state.lineas, indice)));
  }

  /// Arma el Excel con la fecha de este momento. Null (y [error]) si hay
  /// algún problema: la pantalla muestra el mensaje.
  ExcelSolicitud? generarExcel() {
    final problema = _S.validar(state.lineas);
    if (problema != null) {
      emit(state.copyWith(error: problema));
      return null;
    }
    final momento = ahora;
    final bytes = GeneradorExcelSolicitudMateriales.generar(
      SolicitudMateriales(encabezado: state.encabezado, fecha: momento, lineas: state.lineas),
    );
    return ExcelSolicitud(bytes, _S.nombreArchivo(momento));
  }

  /// La pantalla avisa que ya mostró el error.
  void errorMostrado() => emit(state.copyWith(error: null));

  @override
  Future<void> close() {
    _suscripcion?.cancel();
    return super.close();
  }
}
