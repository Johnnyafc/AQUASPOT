// lib/features/tickets/presentation/bloc/dashboard_ventas_cubit.dart
//
// Filtros y números del dashboard. Usa los tickets ya cargados: cambiar un
// filtro no lee nada de la base.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/ticket_entity.dart';
import '../../domain/services/dashboard_ventas_service.dart';
import '../../domain/services/periodo_dashboard_service.dart';

class DashboardVentasState extends Equatable {
  final TipoEquipo? equipo;
  final PeriodoDashboard periodo;
  final DatosDashboardVentas datos;

  const DashboardVentasState({this.equipo, required this.periodo, required this.datos});

  @override
  List<Object?> get props => [equipo, periodo, datos];
}

class DashboardVentasCubit extends Cubit<DashboardVentasState> {
  final List<TicketEntity> tickets;
  final DateTime ahora;

  factory DashboardVentasCubit(List<TicketEntity> tickets, {DateTime? ahora}) =>
      DashboardVentasCubit._(tickets, ahora ?? DateTime.now());

  DashboardVentasCubit._(this.tickets, this.ahora) : super(_estado(tickets, ahora, null, PeriodoDashboard.doce));

  static DashboardVentasState _estado(List<TicketEntity> tickets, DateTime ahora, TipoEquipo? equipo, PeriodoDashboard periodo) =>
      DashboardVentasState(
        equipo: equipo,
        periodo: periodo,
        datos: DashboardVentasService.calcular(tickets, equipo: equipo, periodo: periodo, ahora: ahora),
      );

  void elegirEquipo(TipoEquipo? equipo) => emit(_estado(tickets, ahora, equipo, state.periodo));

  void elegirPeriodo(PeriodoDashboard periodo) => emit(_estado(tickets, ahora, state.equipo, periodo));
}
