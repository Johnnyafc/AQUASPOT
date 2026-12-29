// lib/features/tickets/presentation/bloc/dashboard_mantenimiento_cubit.dart
//
// Filtros y números del dashboard. Usa los tickets ya cargados: cambiar un
// filtro no lee nada de la base.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/mantenimiento_interno_entity.dart';
import '../../domain/entities/ticket_entity.dart';
import '../../domain/services/dashboard_mantenimiento_service.dart';
import '../../domain/services/periodo_dashboard_service.dart';

class DashboardMantenimientoState extends Equatable {
  final TipoActivoMantenimiento? tipo;

  /// Clave de la máquina elegida; null = todas.
  final String? maquina;
  final List<OpcionMaquina> maquinas;
  final PeriodoDashboard periodo;
  final DatosDashboardMantenimiento datos;

  const DashboardMantenimientoState({
    this.tipo,
    this.maquina,
    required this.maquinas,
    required this.periodo,
    required this.datos,
  });

  @override
  List<Object?> get props => [tipo, maquina, maquinas, periodo, datos];
}

class DashboardMantenimientoCubit extends Cubit<DashboardMantenimientoState> {
  final List<TicketEntity> tickets;
  final DateTime ahora;

  factory DashboardMantenimientoCubit(List<TicketEntity> tickets, {DateTime? ahora}) =>
      DashboardMantenimientoCubit._(tickets, ahora ?? DateTime.now());

  DashboardMantenimientoCubit._(this.tickets, this.ahora) : super(_estado(tickets, ahora, null, null, PeriodoDashboard.doce));

  /// Una máquina que no es del tipo elegido se suelta: vuelve a "Todas".
  static DashboardMantenimientoState _estado(
    List<TicketEntity> tickets,
    DateTime ahora,
    TipoActivoMantenimiento? tipo,
    String? maquina,
    PeriodoDashboard periodo,
  ) {
    final maquinas = DashboardMantenimientoService.maquinasDe(tickets, tipo: tipo);
    final elegida = maquinas.any((m) => m.clave == maquina) ? maquina : null;
    return DashboardMantenimientoState(
      tipo: tipo,
      maquina: elegida,
      maquinas: maquinas,
      periodo: periodo,
      datos: DashboardMantenimientoService.calcular(tickets, tipo: tipo, maquina: elegida, periodo: periodo, ahora: ahora),
    );
  }

  void elegirTipo(TipoActivoMantenimiento? tipo) => emit(_estado(tickets, ahora, tipo, state.maquina, state.periodo));

  void elegirMaquina(String? maquina) => emit(_estado(tickets, ahora, state.tipo, maquina, state.periodo));

  void elegirPeriodo(PeriodoDashboard periodo) => emit(_estado(tickets, ahora, state.tipo, state.maquina, periodo));
}
