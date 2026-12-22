// lib/features/maquinaria/presentation/pages/reporte_maquinaria_page.dart
//
// Reporte de maquinaria en Excel (blueprint 4b, sección 5): se elige el rango de fechas,
// se genera el libro y se comparte con el diálogo del sistema (como el Dashboard). Sin
// parámetros: el cubit se crea con el caso de uso de la inyección de dependencias.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_movimientos_entre_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/reporte_maquinaria_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

import '../../../../injection_container.dart' as di;

class ReporteMaquinariaPage extends StatelessWidget {
  const ReporteMaquinariaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReporteMaquinariaCubit(
        listarMovimientos: di.sl<ListarMovimientosEntreUseCase>(),
        ahora: DateTime.now,
      ),
      child: const _ReporteScaffold(),
    );
  }
}

/// Escucha los mensajes y el Excel listo; el Scaffold no se reconstruye con el estado.
class _ReporteScaffold extends StatelessWidget {
  const _ReporteScaffold();

  @override
  Widget build(BuildContext context) {
    return BlocListener<ReporteMaquinariaCubit, ReporteMaquinariaState>(
      listenWhen: (antes, ahora) =>
          (ahora.mensaje.isNotEmpty && antes.mensaje != ahora.mensaje) ||
          (antes.archivo == null && ahora.archivo != null),
      listener: (context, state) {
        if (state.mensaje.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(behavior: SnackBarBehavior.floating, content: Text(state.mensaje)),
          );
        }
        final archivo = state.archivo;
        if (archivo != null) {
          _compartir(context, archivo);
        }
      },
      child: TemaMaquinaria(
        child: Scaffold(
          appBar: AppBar(title: const Text('Reporte de maquinaria')),
          body: BlocBuilder<ReporteMaquinariaCubit, ReporteMaquinariaState>(
            builder: (context, state) => _CuerpoReporte(
              state: state,
              cubit: context.read<ReporteMaquinariaCubit>(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Selectores de fecha, rango y botón Generar Excel (con indicador mientras genera).
class _CuerpoReporte extends StatelessWidget {
  const _CuerpoReporte({required this.state, required this.cubit});

  final ReporteMaquinariaState state;
  final ReporteMaquinariaCubit cubit;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: rellenoPaginaMaquinaria(constraints.maxWidth),
        child: ContenidoCentradoMaquinaria(
          maxWidth: 600,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const EncabezadoMaquinaria(
                icono: Icons.table_chart_outlined,
                titulo: 'Reporte en Excel',
                subtitulo: 'Elige el rango de fechas y descarga los movimientos de maquinaria.',
              ),
              const PanelMaquinaria(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TituloSeccionMaquinaria('Qué trae el archivo', icono: Icons.description_outlined),
                    DatoIconoMaquinaria(
                      icono: Icons.list_alt,
                      texto: 'Resumen: un movimiento por fila.',
                    ),
                    SizedBox(height: 8),
                    DatoIconoMaquinaria(
                      icono: Icons.fact_check_outlined,
                      texto: 'Detalle: un ítem de la inspección por fila.',
                    ),
                  ],
                ),
              ),
              PanelMaquinaria(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const TituloSeccionMaquinaria('Rango de fechas', icono: Icons.date_range),
                    LayoutBuilder(
                      builder: (context, interior) {
                        final desde = _SelectorFecha(
                          etiqueta: 'Desde',
                          fecha: state.desde,
                          onTap: () => _elegirFecha(context, state.desde, cubit.cambiarDesde),
                        );
                        final hasta = _SelectorFecha(
                          etiqueta: 'Hasta',
                          fecha: state.hasta,
                          onTap: () => _elegirFecha(context, state.hasta, cubit.cambiarHasta),
                        );
                        if (interior.maxWidth >= 420) {
                          return Row(
                            children: [
                              Expanded(child: desde),
                              const SizedBox(width: 12),
                              Expanded(child: hasta),
                            ],
                          );
                        }
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [desde, const SizedBox(height: 12), hasta],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: PildoraMaquinaria(
                        color: kTicketAcento,
                        icono: Icons.event_available,
                        texto: 'Rango: ${_fecha(state.desde)} al ${_fecha(state.hasta)}',
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: state.generando ? null : () => cubit.generar(),
                icon: state.generando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.table_chart_outlined),
                label: const Text('Generar Excel'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// Campo con la fecha elegida; al tocarlo abre el selector de fecha.
class _SelectorFecha extends StatelessWidget {
  const _SelectorFecha({
    required this.etiqueta,
    required this.fecha,
    required this.onTap,
  });

  final String etiqueta;
  final DateTime fecha;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: etiqueta,
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(_fecha(fecha)),
      ),
    );
  }
}

/// Comparte el Excel con el diálogo del sistema y deja el archivo consumido.
Future<void> _compartir(BuildContext context, ArchivoReporte archivo) async {
  final cubit = context.read<ReporteMaquinariaCubit>();
  final mensajes = ScaffoldMessenger.of(context);
  try {
    await Printing.sharePdf(bytes: archivo.bytes, filename: archivo.nombre);
  } catch (error) {
    debugPrint('Compartir reporte de maquinaria: $error');
    mensajes.showSnackBar(
      const SnackBar(content: Text('No se pudo compartir el Excel.')),
    );
  } finally {
    cubit.consumirArchivo();
  }
}

/// Abre el selector entre 2020 y hoy; si se elige una fecha, la entrega.
Future<void> _elegirFecha(
  BuildContext context,
  DateTime inicial,
  ValueChanged<DateTime> alElegir,
) async {
  final hoy = DateTime.now();
  final ultimo = DateTime(hoy.year, hoy.month, hoy.day);
  final primero = DateTime(2020);
  final elegida = await showDatePicker(
    context: context,
    initialDate: _entre(inicial, primero, ultimo),
    firstDate: primero,
    lastDate: ultimo,
  );
  if (elegida != null && context.mounted) alElegir(elegida);
}

/// La fecha acotada al rango [minimo, maximo] (el selector exige que la inicial esté dentro).
DateTime _entre(DateTime fecha, DateTime minimo, DateTime maximo) =>
    fecha.isBefore(minimo) ? minimo : (fecha.isAfter(maximo) ? maximo : fecha);

/// Fecha como dd/MM/yyyy.
String _fecha(DateTime fecha) =>
    '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
