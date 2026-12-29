// lib/features/reportes/presentation/widgets/barra_filtros_reporte_widget.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';
import '../../../../core/enum/marca_equipo.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/reporte_semanal_entity.dart';
import '../../domain/services/reporte_semanal_service.dart';
import '../bloc/reporte_semanal_cubit.dart';
import '../services/generador_pdf_reporte_semanal.dart';
import 'colores_reporte.dart';

/// Barra de filtros SIEMPRE visible y completa: no se reduce a un resumen de texto.
/// Al ser `pinned` en el `CustomScrollView` de la página, queda flotando arriba
/// con los mismos controles (fechas, atajos, chips de equipo) sin importar el scroll.
class BarraFiltrosReporteDelegate extends SliverPersistentHeaderDelegate {
  final FiltroReporte filtro;
  final ReporteSemanalResultado resultado;
  final String usuario;
  final List<FilaReporteSemanal>? detalle;
  final List<PendienteFacturar>? pendientes;
  final double? totalPendientesMonto;
  final String? filtrosDetalle;
  final String? filtrosPendientes;

  const BarraFiltrosReporteDelegate({
    required this.filtro,
    required this.resultado,
    required this.usuario,
    this.detalle,
    this.pendientes,
    this.totalPendientesMonto,
    this.filtrosDetalle,
    this.filtrosPendientes,
  });

  // Altura fija: el contenido es siempre el mismo (sin estado "compacto"),
  // así que minExtent == maxExtent. 5 filas de controles (fechas, equipos,
  // tipo de requerimiento, sede, marca), todas siempre visibles.
  static const double _altura = 224.0;

  @override
  double get minExtent => _altura;

  @override
  double get maxExtent => _altura;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Material(
      elevation: overlapsContent ? 4 : 1,
      color: ColoresReporte.superficie,
      child: SafeArea(
        bottom: false,
        child: _BarraFiltrosExpandida(
          filtro: filtro,
          resultado: resultado,
          usuario: usuario,
          detalle: detalle,
          pendientes: pendientes,
          totalPendientesMonto: totalPendientesMonto,
          filtrosDetalle: filtrosDetalle,
          filtrosPendientes: filtrosPendientes,
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant BarraFiltrosReporteDelegate oldDelegate) {
    return oldDelegate.filtro != filtro ||
        oldDelegate.resultado != resultado ||
        oldDelegate.usuario != usuario ||
        oldDelegate.detalle != detalle ||
        oldDelegate.pendientes != pendientes ||
        oldDelegate.totalPendientesMonto != totalPendientesMonto ||
        oldDelegate.filtrosDetalle != filtrosDetalle ||
        oldDelegate.filtrosPendientes != filtrosPendientes;
  }
}

class _BarraFiltrosExpandida extends StatefulWidget {
  final FiltroReporte filtro;
  final ReporteSemanalResultado resultado;
  final String usuario;
  final List<FilaReporteSemanal>? detalle;
  final List<PendienteFacturar>? pendientes;
  final double? totalPendientesMonto;
  final String? filtrosDetalle;
  final String? filtrosPendientes;

  const _BarraFiltrosExpandida({
    required this.filtro,
    required this.resultado,
    required this.usuario,
    this.detalle,
    this.pendientes,
    this.totalPendientesMonto,
    this.filtrosDetalle,
    this.filtrosPendientes,
  });

  @override
  State<_BarraFiltrosExpandida> createState() => _BarraFiltrosExpandidaState();
}

class _BarraFiltrosExpandidaState extends State<_BarraFiltrosExpandida> {
  // Controladores propios para que el scroll horizontal tenga una barra visible
  // (Scrollbar) en vez de depender de que el usuario adivine que puede arrastrar.
  final ScrollController _controlFechas = ScrollController();
  final ScrollController _controlEquipos = ScrollController();
  final ScrollController _controlTipos = ScrollController();
  final ScrollController _controlSedes = ScrollController();
  final ScrollController _controlMarcas = ScrollController();

  @override
  void dispose() {
    _controlFechas.dispose();
    _controlEquipos.dispose();
    _controlTipos.dispose();
    _controlSedes.dispose();
    _controlMarcas.dispose();
    super.dispose();
  }

  static const List<TipoRequerimiento> _tiposFiltro = [
    TipoRequerimiento.reclamoGarantia,
    TipoRequerimiento.reparacion,
    TipoRequerimiento.ventaRepuesto,
  ];

  static String _etiquetaTipo(TipoRequerimiento t) => switch (t) {
        TipoRequerimiento.reclamoGarantia => 'Reclamo de garantía',
        TipoRequerimiento.reparacion => 'Reparación regular',
        TipoRequerimiento.ventaRepuesto => 'Venta de repuesto',
        _ => t.name,
      };

  static const List<Sede> _sedesFiltro = [Sede.DURAN, Sede.EL_GUABO];

  static String _etiquetaSede(Sede s) => switch (s) {
        Sede.DURAN => 'Durán',
        Sede.EL_GUABO => 'El Guabo',
        Sede.NINGUNO => 'Ninguna',
      };

  @override
  Widget build(BuildContext context) {
    final filtro = widget.filtro;
    final resultado = widget.resultado;
    final usuario = widget.usuario;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Scrollbar(
                  controller: _controlFechas,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _controlFechas,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        _BotonFecha(
                          etiqueta: 'Desde',
                          fecha: filtro.desde,
                          onTap: () async {
                            final seleccion = await showDatePicker(
                              context: context,
                              initialDate: filtro.desde,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (seleccion != null && context.mounted) {
                              context.read<ReporteSemanalCubit>().cambiarFechas(
                                    DateTime(seleccion.year, seleccion.month, seleccion.day, 0, 0, 0),
                                    filtro.hasta,
                                  );
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        _BotonFecha(
                          etiqueta: 'Hasta',
                          fecha: filtro.hasta,
                          onTap: () async {
                            final seleccion = await showDatePicker(
                              context: context,
                              initialDate: filtro.hasta,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (seleccion != null && context.mounted) {
                              context.read<ReporteSemanalCubit>().cambiarFechas(
                                    filtro.desde,
                                    DateTime(seleccion.year, seleccion.month, seleccion.day, 23, 59, 59, 999),
                                  );
                            }
                          },
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                          ),
                          onPressed: () {
                            final (d, h) = ReporteSemanalService.semanaAnterior(DateTime.now());
                            context.read<ReporteSemanalCubit>().cambiarFechas(d, h);
                          },
                          child: const Text('Semana anterior', style: TextStyle(fontSize: 12)),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                          ),
                          onPressed: () {
                            final hoy = DateTime.now();
                            final lunes = DateTime(hoy.year, hoy.month, hoy.day - (hoy.weekday - 1));
                            final domingo = DateTime(lunes.year, lunes.month, lunes.day + 6, 23, 59, 59, 999);
                            context.read<ReporteSemanalCubit>().cambiarFechas(lunes, domingo);
                          },
                          child: const Text('Esta semana', style: TextStyle(fontSize: 12)),
                        ),
                        if (filtro.filtroPastel != null) ...[
                          const SizedBox(width: 12),
                          Chip(
                            backgroundColor: ColoresReporte.primario.withAlpha(20),
                            side: BorderSide(color: ColoresReporte.primario.withAlpha(60)),
                            label: Text(
                              '${filtro.filtroPastel!.$1?.nombreLegible ?? "General"}: ${filtro.filtroPastel!.$2.etiqueta}',
                              style: const TextStyle(fontSize: 11, color: ColoresReporte.primario),
                            ),
                            deleteIcon: const Icon(Icons.close, size: 14),
                            onDeleted: () {
                              context.read<ReporteSemanalCubit>().quitarFiltroPastel();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _BotonDescargarPdf(
                filtro: filtro,
                resultado: resultado,
                usuario: usuario,
                detalle: widget.detalle,
                pendientes: widget.pendientes,
                totalPendientesMonto: widget.totalPendientesMonto,
                filtrosDetalle: widget.filtrosDetalle,
                filtrosPendientes: widget.filtrosPendientes,
              ),
            ],
          ),
          Scrollbar(
            controller: _controlEquipos,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _controlEquipos,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  _ChipEquipo(
                    etiqueta: 'Todos',
                    seleccionado: filtro.equipos.isEmpty,
                    onSelected: (_) {
                      context.read<ReporteSemanalCubit>().cambiarEquipos(const {});
                    },
                  ),
                  for (final eq in TipoEquipo.values) ...[
                    const SizedBox(width: 6),
                    _ChipEquipo(
                      etiqueta: eq.nombreLegible,
                      seleccionado: filtro.equipos.contains(eq),
                      onSelected: (sel) {
                        final nuevos = Set<TipoEquipo>.from(filtro.equipos);
                        if (sel) {
                          nuevos.add(eq);
                        } else {
                          nuevos.remove(eq);
                        }
                        context.read<ReporteSemanalCubit>().cambiarEquipos(nuevos);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          Scrollbar(
            controller: _controlTipos,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _controlTipos,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  _ChipEquipo(
                    etiqueta: 'Todos',
                    seleccionado: filtro.tiposRequerimiento.isEmpty,
                    onSelected: (_) {
                      context.read<ReporteSemanalCubit>().cambiarTipos(const {});
                    },
                  ),
                  for (final tipo in _tiposFiltro) ...[
                    const SizedBox(width: 6),
                    _ChipEquipo(
                      etiqueta: _etiquetaTipo(tipo),
                      seleccionado: filtro.tiposRequerimiento.contains(tipo),
                      onSelected: (sel) {
                        final nuevos = Set<TipoRequerimiento>.from(filtro.tiposRequerimiento);
                        if (sel) {
                          nuevos.add(tipo);
                        } else {
                          nuevos.remove(tipo);
                        }
                        context.read<ReporteSemanalCubit>().cambiarTipos(nuevos);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          Scrollbar(
            controller: _controlSedes,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _controlSedes,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  _ChipEquipo(
                    etiqueta: 'Todos',
                    seleccionado: filtro.sedes.isEmpty,
                    onSelected: (_) {
                      context.read<ReporteSemanalCubit>().cambiarSedes(const {});
                    },
                  ),
                  for (final sede in _sedesFiltro) ...[
                    const SizedBox(width: 6),
                    _ChipEquipo(
                      etiqueta: _etiquetaSede(sede),
                      seleccionado: filtro.sedes.contains(sede),
                      onSelected: (sel) {
                        final nuevos = Set<Sede>.from(filtro.sedes);
                        if (sel) {
                          nuevos.add(sede);
                        } else {
                          nuevos.remove(sede);
                        }
                        context.read<ReporteSemanalCubit>().cambiarSedes(nuevos);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          Scrollbar(
            controller: _controlMarcas,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _controlMarcas,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  _ChipEquipo(
                    etiqueta: 'Todos',
                    seleccionado: filtro.marcas.isEmpty,
                    onSelected: (_) {
                      context.read<ReporteSemanalCubit>().cambiarMarcas(const {});
                    },
                  ),
                  for (final marca in MarcaEquipo.values) ...[
                    const SizedBox(width: 6),
                    _ChipEquipo(
                      etiqueta: marca.valor,
                      seleccionado: filtro.marcas.contains(marca),
                      onSelected: (sel) {
                        final nuevos = Set<MarcaEquipo>.from(filtro.marcas);
                        if (sel) {
                          nuevos.add(marca);
                        } else {
                          nuevos.remove(marca);
                        }
                        context.read<ReporteSemanalCubit>().cambiarMarcas(nuevos);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonFecha extends StatelessWidget {
  final String etiqueta;
  final DateTime fecha;
  final VoidCallback onTap;

  const _BotonFecha({
    required this.etiqueta,
    required this.fecha,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final str = '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          border: Border.all(color: ColoresReporte.borde),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$etiqueta: ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            Text(str, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 2),
            const Icon(Icons.arrow_drop_down, size: 16),
          ],
        ),
      ),
    );
  }
}

class _ChipEquipo extends StatelessWidget {
  final String etiqueta;
  final bool seleccionado;
  final ValueChanged<bool> onSelected;

  const _ChipEquipo({
    required this.etiqueta,
    required this.seleccionado,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      label: Text(etiqueta, style: const TextStyle(fontSize: 12)),
      selected: seleccionado,
      onSelected: onSelected,
      selectedColor: ColoresReporte.primario.withAlpha(40),
      checkmarkColor: ColoresReporte.primario,
    );
  }
}

class _BotonDescargarPdf extends StatelessWidget {
  final FiltroReporte filtro;
  final ReporteSemanalResultado resultado;
  final String usuario;
  final List<FilaReporteSemanal>? detalle;
  final List<PendienteFacturar>? pendientes;
  final double? totalPendientesMonto;
  final String? filtrosDetalle;
  final String? filtrosPendientes;

  const _BotonDescargarPdf({
    required this.filtro,
    required this.resultado,
    required this.usuario,
    this.detalle,
    this.pendientes,
    this.totalPendientesMonto,
    this.filtrosDetalle,
    this.filtrosPendientes,
  });

  String _fmt(DateTime d) => '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        backgroundColor: ColoresReporte.primario,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      onPressed: () async {
        final pdfBytes = await GeneradorPdfReporteSemanal.generar(
          resultado: resultado,
          filtro: filtro,
          usuario: usuario,
          fechaGeneracion: DateTime.now(),
          detalle: detalle,
          pendientes: pendientes,
          totalPendientesMonto: totalPendientesMonto,
          filtrosDetalle: filtrosDetalle,
          filtrosPendientes: filtrosPendientes,
        );
        final nombre = 'Reporte_OV_Facturacion_${_fmt(filtro.desde)}_a_${_fmt(filtro.hasta)}.pdf';
        await Printing.sharePdf(bytes: pdfBytes, filename: nombre);
      },
      icon: const Icon(Icons.download, size: 16),
      label: const Text('⬇ PDF', style: TextStyle(fontSize: 12)),
    );
  }
}
