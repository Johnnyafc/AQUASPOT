// lib/features/reportes/presentation/pages/reporte_semanal_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../injection_container.dart' as di;
import '../../../tickets/presentation/bloc/ticket_bloc.dart';
import '../bloc/reporte_semanal_cubit.dart';
import '../bloc/reporte_semanal_state.dart';
import '../../domain/entities/filtro_tabla_entity.dart';
import '../../domain/entities/reporte_semanal_entity.dart';
import '../../domain/services/filtro_tabla_service.dart';
import '../widgets/barra_filtros_reporte_widget.dart';
import '../widgets/encabezado_filtrable_widget.dart';
import '../widgets/pasteles_estado_reporte_widget.dart';
import '../widgets/tabla_detalle_reporte_widget.dart';
import '../widgets/tabla_garantias_reporte_widget.dart';
import '../widgets/tabla_pendientes_facturar_widget.dart';
import '../widgets/tabla_por_equipo_reporte_widget.dart';
import '../widgets/tarjetas_resumen_reporte_widget.dart';

class ReporteSemanalPage extends StatelessWidget {
  const ReporteSemanalPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Si el TicketBloc (compartido por toda la app) ya cargó los tickets en
    // esta sesión -por ejemplo al visitar el Dashboard-, se reutilizan para
    // no leer de nuevo toda la colección en Firestore.
    final ticketsYaCargados = context.read<TicketBloc>().state.historial;
    return BlocProvider(
      create: (_) => di.sl<ReporteSemanalCubit>()
        ..iniciar(DateTime.now(), ticketsPrecargados: ticketsYaCargados),
      child: const _ReporteSemanalView(),
    );
  }
}

class _ReporteSemanalView extends StatefulWidget {
  const _ReporteSemanalView();

  @override
  State<_ReporteSemanalView> createState() => _ReporteSemanalViewState();
}

class _ReporteSemanalViewState extends State<_ReporteSemanalView> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _detalleKey = GlobalKey();

  void _scrollAlDetalle() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_detalleKey.currentContext != null) {
        Scrollable.ensureVisible(
          _detalleKey.currentContext!,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reporte semanal · OV vs facturación'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
      ),
      body: BlocBuilder<ReporteSemanalCubit, ReporteSemanalState>(
        builder: (context, state) {
          return switch (state) {
            ReporteSemanalCargando() => const Center(
                child: CircularProgressIndicator(),
              ),
            ReporteSemanalError(:final mensaje) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
                      const SizedBox(height: 12),
                      Text(
                        mensaje,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          context.read<ReporteSemanalCubit>().iniciar(
                                DateTime.now(),
                                ticketsPrecargados: context.read<TicketBloc>().state.historial,
                              );
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              ),
            final ReporteSemanalListo estado =>
              _ContenidoReporte(
                scrollController: _scrollController,
                detalleKey: _detalleKey,
                estado: estado,
                onScrollAlDetalle: _scrollAlDetalle,
              ),
          };
        },
      ),
    );
  }
}

class _ContenidoReporte extends StatelessWidget {
  final ScrollController scrollController;
  final GlobalKey detalleKey;
  final ReporteSemanalListo estado;
  final VoidCallback onScrollAlDetalle;

  const _ContenidoReporte({
    required this.scrollController,
    required this.detalleKey,
    required this.estado,
    required this.onScrollAlDetalle,
  });

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReporteSemanalCubit>();
    final resultado = estado.resultado;
    final filtro = estado.filtro;

    final controlDetalle = ControlFiltrosTabla<FilaReporteSemanal>(
      columnas: cubit.columnasDetalle,
      estado: estado.filtrosDetalle,
      total: resultado.detalle.length,
      visibles: estado.detalleVisible.length,
      valoresDe: (colId) {
        final col = cubit.columnasDetalle.firstWhere((c) => c.id == colId);
        return FiltroTablaService.valoresDisponibles(resultado.detalle, col);
      },
      onFiltro: (colId, f) => cubit.filtrarColumna(TablaReporte.detalle, colId, f),
      onOrden: (colId, s) => cubit.ordenarColumna(TablaReporte.detalle, colId, s),
      onQuitarTodos: () => cubit.quitarFiltrosTabla(TablaReporte.detalle),
    );

    final controlPendientes = ControlFiltrosTabla<PendienteFacturar>(
      columnas: cubit.columnasPendientes,
      estado: estado.filtrosPendientes,
      total: resultado.pendientes.length,
      visibles: estado.pendientesVisibles.length,
      valoresDe: (colId) {
        final col = cubit.columnasPendientes.firstWhere((c) => c.id == colId);
        return FiltroTablaService.valoresDisponibles(resultado.pendientes, col);
      },
      onFiltro: (colId, f) => cubit.filtrarColumna(TablaReporte.pendientes, colId, f),
      onOrden: (colId, s) => cubit.ordenarColumna(TablaReporte.pendientes, colId, s),
      onQuitarTodos: () => cubit.quitarFiltrosTabla(TablaReporte.pendientes),
    );

    final descDetalle = FiltroTablaService.describir(
      cubit.columnasDetalle,
      estado.filtrosDetalle,
    );
    final descPendientes = FiltroTablaService.describir(
      cubit.columnasPendientes,
      estado.filtrosPendientes,
    );

    return CustomScrollView(
      controller: scrollController,
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: BarraFiltrosReporteDelegate(
            filtro: filtro,
            resultado: resultado,
            usuario: 'Administrador',
            detalle: estado.detalleVisible,
            pendientes: estado.pendientesVisibles,
            totalPendientesMonto: estado.totalPendientesVisible,
            filtrosDetalle: descDetalle,
            filtrosPendientes: descPendientes,
          ),
        ),
        SliverToBoxAdapter(
          // Todo el contenido (tarjetas, pasteles y tablas) se puede seleccionar
          // y copiar con el mouse; las tablas ya tienen su propia SelectionArea
          // anidada (vía TablaDesplazableWidget), lo cual es válido en Flutter.
          child: SelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                TarjetasResumenReporteWidget(resumen: resultado.resumen),
                const SizedBox(height: 12),
                PastelesEstadoReporteWidget(
                  pasteles: resultado.pasteles,
                  filtroPastel: filtro.filtroPastel,
                  onTocarPastel: (eq, est) => cubit.tocarPastel(eq, est),
                  onScrollAlDetalle: onScrollAlDetalle,
                ),
                const SizedBox(height: 12),
                TablaPorEquipoReporteWidget(
                  porEquipo: resultado.porEquipo,
                  total: resultado.resumen,
                ),
                const SizedBox(height: 12),
                TablaGarantiasReporteWidget(
                  titulo: 'Garantías de servicio por equipo',
                  etiquetaAprobadas: 'SJT',
                  porEquipo: resultado.garantiasServicio,
                ),
                const SizedBox(height: 12),
                TablaGarantiasReporteWidget(
                  titulo: 'Garantías de máquina nueva por equipo',
                  etiquetaAprobadas: 'AGRISPOTSA',
                  porEquipo: resultado.garantiasMaquinaNueva,
                ),
                const SizedBox(height: 12),
                Container(
                  key: detalleKey,
                  child: TablaDetalleReporteWidget(
                    detalle: estado.detalleVisible,
                    filtroPastel: filtro.filtroPastel,
                    resolverCliente: (id) => cubit.nombreCliente(id),
                    onQuitarFiltroPastel: () => cubit.quitarFiltroPastel(),
                    control: controlDetalle,
                  ),
                ),
                const SizedBox(height: 12),
                TablaPendientesFacturarWidget(
                  pendientes: estado.pendientesVisibles,
                  totalMonto: estado.totalPendientesVisible,
                  resolverCliente: (id) => cubit.nombreCliente(id),
                  control: controlPendientes,
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
