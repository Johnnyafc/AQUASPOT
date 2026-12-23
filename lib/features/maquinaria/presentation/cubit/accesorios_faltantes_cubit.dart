// lib/features/maquinaria/presentation/cubit/accesorios_faltantes_cubit.dart
//
// Bandeja de Logística: retornos donde volvieron menos accesorios de los que salieron.
// Dos listas (pendientes y revisados); Logística marca un retorno como revisado.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/accesorios_faltantes_usecases.dart';

enum CargaAccesoriosFaltantes { cargando, lista, error }

class AccesoriosFaltantesState extends Equatable {
  final CargaAccesoriosFaltantes carga;
  final List<MovimientoMaquinaria> movimientos;

  /// Movimiento que se está marcando ahora; null si ninguno.
  final String? marcandoId;
  final String mensaje;

  const AccesoriosFaltantesState({
    this.carga = CargaAccesoriosFaltantes.cargando,
    this.movimientos = const [],
    this.marcandoId,
    this.mensaje = '',
  });

  List<MovimientoMaquinaria> get pendientes =>
      [for (final m in movimientos) if (m.revisionAccesorios == null) m];

  List<MovimientoMaquinaria> get revisados =>
      [for (final m in movimientos) if (m.revisionAccesorios != null) m];

  AccesoriosFaltantesState copyWith({
    CargaAccesoriosFaltantes? carga,
    List<MovimientoMaquinaria>? movimientos,
    String? marcandoId,
    String? mensaje,
    bool quitarMarcandoId = false,
  }) =>
      AccesoriosFaltantesState(
        carga: carga ?? this.carga,
        movimientos: movimientos ?? this.movimientos,
        marcandoId: quitarMarcandoId ? null : (marcandoId ?? this.marcandoId),
        mensaje: mensaje ?? this.mensaje,
      );

  @override
  List<Object?> get props => [carga, movimientos, marcandoId, mensaje];
}

class AccesoriosFaltantesCubit extends Cubit<AccesoriosFaltantesState> {
  final ListarAccesoriosFaltantesUseCase _listar;
  final MarcarAccesoriosRevisadosUseCase _marcar;

  /// Quien revisa (Logística o administrador).
  final PersonaMovimiento usuario;

  AccesoriosFaltantesCubit({
    required ListarAccesoriosFaltantesUseCase listar,
    required MarcarAccesoriosRevisadosUseCase marcar,
    required this.usuario,
  })  : _listar = listar,
        _marcar = marcar,
        super(const AccesoriosFaltantesState());

  Future<void> cargar() async {
    emit(state.copyWith(carga: CargaAccesoriosFaltantes.cargando, mensaje: ''));
    final resultado = await _listar();
    if (isClosed) return;
    resultado.fold(
      (f) => emit(state.copyWith(carga: CargaAccesoriosFaltantes.error, mensaje: f.message)),
      (lista) => emit(state.copyWith(carga: CargaAccesoriosFaltantes.lista, movimientos: lista)),
    );
  }

  /// Marca el retorno como revisado y vuelve a leer la lista. Devuelve true si se marcó.
  /// Si falla, el mensaje queda en el estado (y la lista se refresca igual).
  Future<bool> marcarRevisado(MovimientoMaquinaria m) async {
    if (state.marcandoId != null) return false;
    emit(state.copyWith(marcandoId: m.id, mensaje: ''));
    final resultado = await _marcar(m, por: usuario);
    if (isClosed) return false;
    final fallo = resultado.fold<String?>((f) => f.message, (_) => null);
    emit(state.copyWith(quitarMarcandoId: true));
    await cargar();
    if (fallo != null && !isClosed) emit(state.copyWith(mensaje: fallo));
    return fallo == null;
  }
}
