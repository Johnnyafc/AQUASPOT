// lib/features/maquinaria/presentation/cubit/historial_activo_cubit.dart
//
// Historial de un activo (blueprint 4b, sección 3). El cubit pide los movimientos
// de la serie y arma las filas con HistorialActivoService. Sin Flutter UI ni Firebase.

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_historial_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/historial_activo_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_movimientos_activo_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';

class HistorialActivoState extends Equatable {
  final Carga carga;
  final String mensajeError;
  final List<FilaHistorialActivo> filas;

  const HistorialActivoState({
    this.carga = Carga.cargando,
    this.mensajeError = '',
    this.filas = const [],
  });

  HistorialActivoState copyWith({
    Carga? carga,
    String? mensajeError,
    List<FilaHistorialActivo>? filas,
  }) =>
      HistorialActivoState(
        carga: carga ?? this.carga,
        mensajeError: mensajeError ?? this.mensajeError,
        filas: filas ?? this.filas,
      );

  @override
  List<Object?> get props => [carga, mensajeError, filas];
}

class HistorialActivoCubit extends Cubit<HistorialActivoState> {
  final ListarMovimientosActivoUseCase listarMovimientos;
  final String serie;
  final TipoActivoMaquinaria? tipo;

  HistorialActivoCubit({
    required this.listarMovimientos,
    required this.serie,
    this.tipo,
  }) : super(const HistorialActivoState());

  /// Pide los movimientos de la serie recortada y arma las filas; si falla -> Carga.error.
  Future<void> cargar() async {
    emit(state.copyWith(carga: Carga.cargando, mensajeError: ''));
    final resultado = await listarMovimientos(serie.trim());
    if (isClosed) return;

    final movimientos = _valor(resultado);
    if (movimientos == null) {
      final error = _falla(resultado) ?? 'No se pudo cargar el historial.';
      emit(state.copyWith(carga: Carga.error, mensajeError: error));
      return;
    }
    emit(state.copyWith(
      carga: Carga.lista,
      filas: HistorialActivoService.filas(serie, movimientos, tipo: tipo),
    ));
  }
}

/// Valor del resultado, o null si falló.
T? _valor<T>(Either<Failure, T> resultado) => resultado.fold<T?>((_) => null, (valor) => valor);

/// Mensaje del fallo, o null si el resultado es correcto.
String? _falla<T>(Either<Failure, T> resultado) =>
    resultado.fold<String?>((fallo) => fallo.message, (_) => null);
