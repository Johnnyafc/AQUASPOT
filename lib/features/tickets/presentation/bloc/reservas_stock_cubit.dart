import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/reserva_ticket_entity.dart';
import '../../domain/usecases/escuchar_reservas_activas_usecase.dart';

class ReservasStockState extends Equatable {
  /// false mientras no llegue la primera lista: las pantallas usan entonces
  /// el contador `stockReservado` (comportamiento anterior).
  final bool cargado;
  final Map<String, List<ReservaTicket>> porCodigo;

  const ReservasStockState({this.cargado = false, this.porCodigo = const {}});

  /// Reservas de un código, o null si aún no se cargaron.
  List<ReservaTicket>? delCodigo(String codigo) =>
      cargado ? (porCodigo[codigo.trim().toUpperCase()] ?? const []) : null;

  @override
  List<Object?> get props => [cargado, porCodigo];
}

/// Quién tiene apartado qué (tickets activos), en tiempo real. Se arranca con
/// [iniciar] desde las pantallas que lo necesitan (Compras, Validación Bodega,
/// Despacho, Taller); arrancar varias veces no vuelve a suscribirse.
class ReservasStockCubit extends Cubit<ReservasStockState> {
  final EscucharReservasActivasUseCase escucharReservasActivas;
  StreamSubscription<dynamic>? _suscripcion;

  ReservasStockCubit({required this.escucharReservasActivas}) : super(const ReservasStockState());

  void iniciar() {
    if (_suscripcion != null) return;
    _suscripcion = escucharReservasActivas().listen((resultado) {
      resultado.fold(
        (_) {
          // Corte de la escucha: se conserva lo último y se permite reintentar.
          _suscripcion?.cancel();
          _suscripcion = null;
        },
        (porCodigo) {
          if (!isClosed) emit(ReservasStockState(cargado: true, porCodigo: porCodigo));
        },
      );
    });
  }

  @override
  Future<void> close() async {
    await _suscripcion?.cancel();
    return super.close();
  }
}
