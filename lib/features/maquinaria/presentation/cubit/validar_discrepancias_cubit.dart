// lib/features/maquinaria/presentation/cubit/validar_discrepancias_cubit.dart
//
// Bandeja del supervisor / administrador: discrepancias de recepción pendientes de validar.
// Cada discrepancia puede tener varias OT (una por activo): se decide OT por OT o todas juntas.
// Validar deja la OT en marcha; Rechazar anula la OT y deja lo que registró el técnico.
// La recepción queda habilitada cuando ya no queda ninguna OT pendiente.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_discrepancias_pendientes_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/resolver_discrepancia_usecase.dart';

enum CargaDiscrepancias { cargando, lista, error }

class ValidarDiscrepanciasState extends Equatable {
  final CargaDiscrepancias carga;
  final List<MovimientoMaquinaria> pendientes;

  /// Movimiento que se está resolviendo ahora; null si ninguno.
  final String? resolviendoId;
  final String mensaje;

  const ValidarDiscrepanciasState({
    this.carga = CargaDiscrepancias.cargando,
    this.pendientes = const [],
    this.resolviendoId,
    this.mensaje = '',
  });

  ValidarDiscrepanciasState copyWith({
    CargaDiscrepancias? carga,
    List<MovimientoMaquinaria>? pendientes,
    String? resolviendoId,
    String? mensaje,
    bool quitarResolviendoId = false,
  }) =>
      ValidarDiscrepanciasState(
        carga: carga ?? this.carga,
        pendientes: pendientes ?? this.pendientes,
        resolviendoId: quitarResolviendoId ? null : (resolviendoId ?? this.resolviendoId),
        mensaje: mensaje ?? this.mensaje,
      );

  @override
  List<Object?> get props => [carga, pendientes, resolviendoId, mensaje];
}

class ValidarDiscrepanciasCubit extends Cubit<ValidarDiscrepanciasState> {
  final ListarDiscrepanciasPendientesUseCase _listar;
  final ResolverDiscrepanciaUseCase _resolver;

  /// Quien decide (nombre y rol, como texto).
  final String usuarioNombre;
  final String rol;

  ValidarDiscrepanciasCubit({
    required ListarDiscrepanciasPendientesUseCase listar,
    required ResolverDiscrepanciaUseCase resolver,
    required this.usuarioNombre,
    required this.rol,
  })  : _listar = listar,
        _resolver = resolver,
        super(const ValidarDiscrepanciasState());

  Future<void> cargar() async {
    emit(state.copyWith(carga: CargaDiscrepancias.cargando, mensaje: ''));
    final resultado = await _listar();
    if (isClosed) return;
    resultado.fold(
      (f) => emit(state.copyWith(carga: CargaDiscrepancias.error, mensaje: f.message)),
      (lista) => emit(state.copyWith(carga: CargaDiscrepancias.lista, pendientes: lista)),
    );
  }

  /// Valida (la OT sigue) o rechaza (la OT se anula). [ticketId] = la OT que se decide;
  /// null = todas las pendientes de ese movimiento. Al terminar se vuelve a leer la lista:
  /// el movimiento sale cuando ya no queda ninguna OT pendiente. Si falla, el mensaje es el
  /// del fallo (y la lista se refresca igual, por si algunas OT sí se decidieron).
  Future<void> resolver(
    MovimientoMaquinaria m, {
    required bool validar,
    String? ticketId,
    String nota = '',
  }) async {
    if (state.resolviendoId != null) return;
    emit(state.copyWith(resolviendoId: m.id, mensaje: ''));
    final resultado = await _resolver(
      m,
      validar: validar,
      ticketId: ticketId,
      nota: nota,
      usuarioNombre: usuarioNombre,
      rol: rol,
    );
    if (isClosed) return;
    final error = resultado.fold<String?>((f) => f.message, (_) => null);
    final lista = await _listar();
    if (isClosed) return;
    emit(state.copyWith(
      quitarResolviendoId: true,
      mensaje: error ?? '',
      pendientes: lista.fold<List<MovimientoMaquinaria>>(
        (_) => state.pendientes,
        (nueva) => nueva,
      ),
    ));
  }
}
