// lib/features/reportes/presentation/bloc/reporte_semanal_state.dart
import 'package:equatable/equatable.dart';
import '../../domain/entities/filtro_tabla_entity.dart';
import '../../domain/entities/reporte_semanal_entity.dart';

sealed class ReporteSemanalState extends Equatable {
  const ReporteSemanalState();

  @override
  List<Object?> get props => [];
}

class ReporteSemanalCargando extends ReporteSemanalState {
  const ReporteSemanalCargando();
}

class ReporteSemanalListo extends ReporteSemanalState {
  final ReporteSemanalResultado resultado;
  final FiltroReporte filtro;
  final EstadoFiltrosTabla filtrosDetalle;
  final EstadoFiltrosTabla filtrosPendientes;
  final List<FilaReporteSemanal>? _detalleVisible;
  final List<PendienteFacturar>? _pendientesVisibles;
  final double? _totalPendientesVisible;

  const ReporteSemanalListo({
    required this.resultado,
    required this.filtro,
    this.filtrosDetalle = EstadoFiltrosTabla.vacio,
    this.filtrosPendientes = EstadoFiltrosTabla.vacio,
    List<FilaReporteSemanal>? detalleVisible,
    List<PendienteFacturar>? pendientesVisibles,
    double? totalPendientesVisible,
  })  : _detalleVisible = detalleVisible,
        _pendientesVisibles = pendientesVisibles,
        _totalPendientesVisible = totalPendientesVisible;

  List<FilaReporteSemanal> get detalleVisible => _detalleVisible ?? resultado.detalle;
  List<PendienteFacturar> get pendientesVisibles => _pendientesVisibles ?? resultado.pendientes;
  double get totalPendientesVisible => _totalPendientesVisible ?? resultado.totalPendientesMonto;

  @override
  List<Object?> get props => [
        resultado,
        filtro,
        filtrosDetalle,
        filtrosPendientes,
        _detalleVisible,
        _pendientesVisibles,
        _totalPendientesVisible,
      ];
}

class ReporteSemanalError extends ReporteSemanalState {
  final String mensaje;

  const ReporteSemanalError(this.mensaje);

  @override
  List<Object?> get props => [mensaje];
}
