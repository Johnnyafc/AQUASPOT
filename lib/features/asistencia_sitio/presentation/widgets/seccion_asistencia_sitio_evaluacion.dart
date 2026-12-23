// lib/features/asistencia_sitio/presentation/widgets/seccion_asistencia_sitio_evaluacion.dart
//
// 📍 Componente de UI para Asistencia en Sitio y Viáticos en Evaluación Técnica.
// Implementa micro-widgets atómicos y responsivos, BlocSelectors quirúrgicos
// y desacoplamiento absoluto de capas (Regla 11: cero Firebase).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../injection_container.dart';
import '../../../tickets/domain/entities/ticket_entity.dart';
import '../../../tickets/presentation/widgets/copy_icon_button_widget.dart';
import '../../../tickets/presentation/widgets/tabla_desplazable_widget.dart';
import '../../domain/entities/asistencia_sitio_evaluacion_entity.dart';
import '../../domain/entities/sector_asistencia_entity.dart';
import '../../domain/entities/tarifas_asistencia_entity.dart';
import '../../domain/services/calculo_asistencia_sitio_service.dart';
import '../cubit/asistencia_sitio_evaluacion_cubit.dart';
import 'dialogos_alta_sector_camaronera.dart';

const Color _kTealAcento = Color(0xFF00695C);
const Color _kSuperficieDesglose = Color(0xFFF4F7F6);

class SeccionAsistenciaSitioEvaluacion extends StatelessWidget {
  final TicketEntity ticket;
  final AsistenciaSitioEvaluacion? borradorInicial;
  final bool esEditable;
  final ValueChanged<AsistenciaSitioEvaluacion?> onChanged;

  const SeccionAsistenciaSitioEvaluacion({
    super.key,
    required this.ticket,
    this.borradorInicial,
    this.esEditable = true,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<AsistenciaSitioEvaluacionCubit>(
        param1: CalculoAsistenciaSitioService.equipoCatalogoAsistencia(ticket.equipo),
      )..iniciar(borradorInicial: borradorInicial),
      child: _SeccionAsistenciaSitioEvaluacionContenido(
        borradorInicial: borradorInicial,
        esEditable: esEditable,
        onChanged: onChanged,
      ),
    );
  }
}

class _SeccionAsistenciaSitioEvaluacionContenido extends StatefulWidget {
  final AsistenciaSitioEvaluacion? borradorInicial;
  final bool esEditable;
  final ValueChanged<AsistenciaSitioEvaluacion?> onChanged;

  const _SeccionAsistenciaSitioEvaluacionContenido({
    this.borradorInicial,
    required this.esEditable,
    required this.onChanged,
  });

  @override
  State<_SeccionAsistenciaSitioEvaluacionContenido> createState() =>
      _SeccionAsistenciaSitioEvaluacionContenidoState();
}

class _SeccionAsistenciaSitioEvaluacionContenidoState
    extends State<_SeccionAsistenciaSitioEvaluacionContenido> {
  @override
  void didUpdateWidget(covariant _SeccionAsistenciaSitioEvaluacionContenido oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.borradorInicial != oldWidget.borradorInicial && widget.borradorInicial != null) {
      context.read<AsistenciaSitioEvaluacionCubit>().restaurarBorrador(widget.borradorInicial!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AsistenciaSitioEvaluacionCubit, AsistenciaSitioEvaluacionState>(
      listenWhen: (previous, current) => previous.seleccion != current.seleccion,
      listener: (context, state) => widget.onChanged(state.seleccion),
      child: BlocBuilder<AsistenciaSitioEvaluacionCubit, AsistenciaSitioEvaluacionState>(
        buildWhen: (prev, curr) =>
            prev.cargando != curr.cargando ||
            prev.sectoresActivos != curr.sectoresActivos ||
            prev.guardandoCatalogo != curr.guardandoCatalogo ||
            prev.errorAccion != curr.errorAccion ||
            prev.error != curr.error,
        builder: (context, state) {
          if (state.cargando) {
            return const Card(
              elevation: 1.5,
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: _kTealAcento),
                      ),
                      SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          'Cargando sectores y viáticos...',
                          style: TextStyle(fontSize: 14, color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          if (state.sectoresDisponibles.isEmpty) {
            return Card(
              elevation: 1.5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.orange, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'No hay sectores activos configurados para ${state.equipo}. '
                            'Un supervisor o administrador puede crearlos en "Sectores y viáticos".',
                            style: const TextStyle(fontSize: 13, color: Colors.black87),
                          ),
                        ),
                      ],
                    ),
                    if (widget.esEditable) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('btn_nuevo_sector_evaluacion'),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('+ Nuevo sector'),
                        onPressed: state.guardandoCatalogo
                            ? null
                            : () async {
                                final nombre = await NuevoSectorAsistenciaDialog.mostrar(context);
                                if (nombre != null && context.mounted) {
                                  await context
                                      .read<AsistenciaSitioEvaluacionCubit>()
                                      .crearSector(nombreSector: nombre);
                                }
                              },
                      ),
                      if (state.guardandoCatalogo) ...[
                        const SizedBox(height: 6),
                        const LinearProgressIndicator(minHeight: 2, color: _kTealAcento),
                      ],
                      if (state.errorAccion != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          state.errorAccion!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            );
          }

          return _TarjetaAsistenciaContainer(esEditable: widget.esEditable);
        },
      ),
    );
  }
}

class _TarjetaAsistenciaContainer extends StatelessWidget {
  final bool esEditable;

  const _TarjetaAsistenciaContainer({required this.esEditable});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _CabeceraAsistenciaSitio(),
            const SizedBox(height: 16),
            _SelectoresUbicacion(esEditable: esEditable),
            if (esEditable) ...[
              const SizedBox(height: 10),
              const _AccionesRapidasSectores(),
            ],
            const SizedBox(height: 16),
            _CamposOperativosGrid(esEditable: esEditable),
            const SizedBox(height: 16),
            _SelectorComidasChips(esEditable: esEditable),
            const SizedBox(height: 16),
            const _ResumenFinanciero(),
            const SizedBox(height: 8),
            const _BannerValidacion(),
          ],
        ),
      ),
    );
  }
}

class _AccionesRapidasSectores extends StatelessWidget {
  const _AccionesRapidasSectores();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AsistenciaSitioEvaluacionCubit, AsistenciaSitioEvaluacionState>(
      buildWhen: (prev, curr) =>
          prev.sectorSeleccionado != curr.sectorSeleccionado ||
          prev.guardandoCatalogo != curr.guardandoCatalogo ||
          prev.errorAccion != curr.errorAccion,
      builder: (context, state) {
        final cubit = context.read<AsistenciaSitioEvaluacionCubit>();
        final tieneSector = state.sectorSeleccionado != null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const Key('btn_nuevo_sector_evaluacion'),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('+ Nuevo sector'),
                  onPressed: state.guardandoCatalogo
                      ? null
                      : () async {
                          final nombre = await NuevoSectorAsistenciaDialog.mostrar(context);
                          if (nombre != null && context.mounted) {
                            await cubit.crearSector(nombreSector: nombre);
                          }
                        },
                ),
                OutlinedButton.icon(
                  key: const Key('btn_nueva_camaronera_evaluacion'),
                  icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                  label: const Text('+ Agregar camaronera (con mapa)'),
                  onPressed: (!tieneSector || state.guardandoCatalogo)
                      ? null
                      : () async {
                          final camaronera = await NuevaCamaroneraAsistenciaDialog.mostrar(
                            context,
                            nombreSector: state.sectorSeleccionado!.nombre,
                          );
                          if (camaronera != null && context.mounted) {
                            await cubit.agregarCamaronera(camaronera);
                          }
                        },
                ),
              ],
            ),
            if (state.guardandoCatalogo) ...[
              const SizedBox(height: 6),
              const LinearProgressIndicator(minHeight: 2, color: _kTealAcento),
            ],
            if (state.errorAccion != null) ...[
              const SizedBox(height: 4),
              Text(
                state.errorAccion!,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CabeceraAsistenciaSitio extends StatelessWidget {
  const _CabeceraAsistenciaSitio();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Icon(Icons.location_on_outlined, color: _kTealAcento, size: 24),
        SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Asistencia en Sitio y Viáticos',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Cálculo de movilización técnica, camioneta y alimentación según sector asignado',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SelectoresUbicacion extends StatelessWidget {
  final bool esEditable;

  const _SelectoresUbicacion({required this.esEditable});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AsistenciaSitioEvaluacionCubit, AsistenciaSitioEvaluacionState,
        ({List<SectorAsistencia> sectores, String? sectorId, List<CamaroneraAsistencia> camaroneras, String? camaronera})>(
      selector: (s) => (
        sectores: s.sectoresActivos,
        sectorId: s.seleccion?.sectorId,
        camaroneras: s.camaronerasActivas,
        camaronera: s.seleccion?.camaroneraNombre,
      ),
      builder: (context, ubi) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final esAncho = constraints.maxWidth >= 700;

            final sectorWidget = DropdownButtonFormField<String>(
              isExpanded: true,
              // ignore: deprecated_member_use
              value: ubi.sectores.any((s) => s.id == ubi.sectorId) ? ubi.sectorId : null,
              decoration: InputDecoration(
                labelText: 'Sector',
                isDense: true,
                filled: true,
                fillColor: esEditable ? Colors.white : Colors.grey.shade100,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              hint: const Text('Seleccionar sector...'),
              items: ubi.sectores.map((s) {
                return DropdownMenuItem<String>(
                  value: s.id,
                  child: Text(s.nombre),
                );
              }).toList(),
              onChanged: esEditable
                  ? (valor) {
                      if (valor != null) {
                        context.read<AsistenciaSitioEvaluacionCubit>().seleccionarSector(valor);
                      }
                    }
                  : null,
            );

            final camaroneraWidget = DropdownButtonFormField<String>(
              isExpanded: true,
              // ignore: deprecated_member_use
              value: ubi.camaroneras.any((c) => c.nombre == ubi.camaronera) ? ubi.camaronera : null,
              decoration: InputDecoration(
                labelText: 'Camaronera',
                isDense: true,
                filled: true,
                fillColor: esEditable && ubi.camaroneras.isNotEmpty ? Colors.white : Colors.grey.shade100,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              hint: Text(ubi.camaroneras.isEmpty ? 'Sin camaroneras activas' : 'Seleccionar camaronera...'),
              items: ubi.camaroneras.map((c) {
                return DropdownMenuItem<String>(
                  value: c.nombre,
                  child: Text(c.nombre),
                );
              }).toList(),
              onChanged: esEditable && ubi.camaroneras.isNotEmpty
                  ? (valor) {
                      if (valor != null) {
                        context.read<AsistenciaSitioEvaluacionCubit>().seleccionarCamaronera(valor);
                      }
                    }
                  : null,
            );

            if (esAncho) {
              return Row(
                children: [
                  Expanded(child: sectorWidget),
                  const SizedBox(width: 12),
                  Expanded(child: camaroneraWidget),
                ],
              );
            }

            return Column(
              children: [
                sectorWidget,
                const SizedBox(height: 12),
                camaroneraWidget,
              ],
            );
          },
        );
      },
    );
  }
}

class _CamposOperativosGrid extends StatelessWidget {
  final bool esEditable;

  const _CamposOperativosGrid({required this.esEditable});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AsistenciaSitioEvaluacionCubit, AsistenciaSitioEvaluacionState,
        ({bool tieneSeleccion, int tecnicos, double dias, double horas, double? sugeridas, double km, double peajes})>(
      selector: (s) => (
        tieneSeleccion: s.seleccion != null,
        tecnicos: s.seleccion?.numeroTecnicos ?? 1,
        dias: s.seleccion?.numeroDias ?? 1,
        horas: s.seleccion?.horasViaje ?? 0.0,
        sugeridas: s.horasSugeridas,
        km: s.seleccion?.km ?? 0.0,
        peajes: s.seleccion?.peajes ?? 0.0,
      ),
      builder: (context, data) {
        final cubit = context.read<AsistenciaSitioEvaluacionCubit>();
        final activo = esEditable && data.tieneSeleccion;

        final wTecnicos = _CampoNumericoControlado(
          label: 'Nº Técnicos',
          valor: data.tecnicos,
          esEntero: true,
          habilitado: activo,
          onChanged: (v) => cubit.actualizarCampos(numeroTecnicos: v.toInt()),
        );

        final wDias = _CampoNumericoControlado(
          label: 'Nº Días',
          helperText: 'Acepta decimales: 0.5 = medio día',
          valor: data.dias,
          habilitado: activo,
          onChanged: (v) => cubit.actualizarCampos(numeroDias: v.toDouble()),
        );

        final wHoras = _CampoNumericoControlado(
          label: 'Horas de viaje',
          helperText: data.sugeridas != null ? 'Sugerido: ${data.sugeridas!.toStringAsFixed(2)} h' : null,
          valor: data.horas,
          sufijo: 'h',
          habilitado: activo,
          onChanged: (v) => cubit.actualizarCampos(horasViaje: v.toDouble()),
        );

        final wKm = _CampoNumericoControlado(
          label: 'Km ida/vuelta',
          helperText: '1 sola vez',
          valor: data.km,
          sufijo: 'km',
          habilitado: activo,
          onChanged: (v) => cubit.actualizarCampos(km: v.toDouble()),
        );

        final wPeajes = _CampoNumericoControlado(
          label: 'Peajes',
          helperText: '1 sola vez',
          valor: data.peajes,
          prefijo: '\$ ',
          habilitado: activo,
          onChanged: (v) => cubit.actualizarCampos(peajes: v.toDouble()),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final esAncho = constraints.maxWidth >= 700;

            if (esAncho) {
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: wTecnicos),
                      const SizedBox(width: 12),
                      Expanded(child: wDias),
                      const SizedBox(width: 12),
                      Expanded(child: wHoras),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: wKm),
                      const SizedBox(width: 12),
                      Expanded(child: wPeajes),
                    ],
                  ),
                ],
              );
            }

            return Column(
              children: [
                wTecnicos,
                const SizedBox(height: 12),
                wDias,
                const SizedBox(height: 12),
                wHoras,
                const SizedBox(height: 12),
                wKm,
                const SizedBox(height: 12),
                wPeajes,
              ],
            );
          },
        );
      },
    );
  }
}

class _CampoNumericoControlado extends StatefulWidget {
  final String label;
  final String? helperText;
  final num valor;
  final bool esEntero;
  final bool habilitado;
  final ValueChanged<num> onChanged;
  final String? prefijo;
  final String? sufijo;

  const _CampoNumericoControlado({
    required this.label,
    this.helperText,
    required this.valor,
    this.esEntero = false,
    this.habilitado = true,
    required this.onChanged,
    this.prefijo,
    this.sufijo,
  });

  @override
  State<_CampoNumericoControlado> createState() => _CampoNumericoControladoState();
}

class _CampoNumericoControladoState extends State<_CampoNumericoControlado> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _formatear(widget.valor));
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      _sincronizar(widget.valor, forzar: true);
    }
  }

  String _formatear(num v) {
    if (widget.esEntero) return v.toInt().toString();
    if (v == v.toInt()) return v.toInt().toString();
    return v.toString();
  }

  void _sincronizar(num nuevoValor, {bool forzar = false}) {
    if (forzar || !_focusNode.hasFocus) {
      final actualNum = num.tryParse(_controller.text.replaceAll(',', '.')) ?? 0;
      if (actualNum != nuevoValor || forzar) {
        final nuevoTexto = _formatear(nuevoValor);
        if (_controller.text != nuevoTexto) {
          _controller.text = nuevoTexto;
        }
      }
    }
  }

  @override
  void didUpdateWidget(covariant _CampoNumericoControlado oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.valor != widget.valor) {
      _sincronizar(widget.valor);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      focusNode: _focusNode,
      enabled: widget.habilitado,
      keyboardType: TextInputType.numberWithOptions(decimal: !widget.esEntero),
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        prefixText: widget.prefijo,
        suffixText: widget.sufijo,
        isDense: true,
        filled: true,
        fillColor: widget.habilitado ? Colors.white : Colors.grey.shade100,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onChanged: (texto) {
        // Campo vacío = 0 (permite anular los viáticos dejando el campo en blanco).
        final limpio = texto.trim().replaceAll(',', '.');
        final parsed = limpio.isEmpty ? 0 : num.tryParse(limpio);
        if (parsed != null && parsed >= 0) {
          widget.onChanged(widget.esEntero ? parsed.toInt() : parsed.toDouble());
        }
      },
    );
  }
}

class _SelectorComidasChips extends StatelessWidget {
  final bool esEditable;

  const _SelectorComidasChips({required this.esEditable});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AsistenciaSitioEvaluacionCubit, AsistenciaSitioEvaluacionState,
        ({bool tieneSeleccion, bool d, bool a, bool m})>(
      selector: (s) => (
        tieneSeleccion: s.seleccion != null,
        d: s.seleccion?.incluyeDesayuno ?? false,
        a: s.seleccion?.incluyeAlmuerzo ?? false,
        m: s.seleccion?.incluyeMerienda ?? false,
      ),
      builder: (context, comidas) {
        final cubit = context.read<AsistenciaSitioEvaluacionCubit>();
        final activo = esEditable && comidas.tieneSeleccion;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Viáticos de Alimentación (por técnico y día):',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('Desayuno'),
                  avatar: const Icon(Icons.wb_sunny_outlined, size: 16),
                  selected: comidas.d,
                  selectedColor: const Color(0x1F00695C),
                  checkmarkColor: _kTealAcento,
                  onSelected: activo ? (v) => cubit.actualizarCampos(incluyeDesayuno: v) : null,
                ),
                FilterChip(
                  label: const Text('Almuerzo'),
                  avatar: const Icon(Icons.restaurant_outlined, size: 16),
                  selected: comidas.a,
                  selectedColor: const Color(0x1F00695C),
                  checkmarkColor: _kTealAcento,
                  onSelected: activo ? (v) => cubit.actualizarCampos(incluyeAlmuerzo: v) : null,
                ),
                FilterChip(
                  label: const Text('Merienda'),
                  avatar: const Icon(Icons.nights_stay_outlined, size: 16),
                  selected: comidas.m,
                  selectedColor: const Color(0x1F00695C),
                  checkmarkColor: _kTealAcento,
                  onSelected: activo ? (v) => cubit.actualizarCampos(incluyeMerienda: v) : null,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _ResumenFinanciero extends StatelessWidget {
  const _ResumenFinanciero();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AsistenciaSitioEvaluacionCubit, AsistenciaSitioEvaluacionState,
        ({double costo, double pvp, DesgloseAsistenciaSitio? desglose})>(
      selector: (s) => (
        costo: s.seleccion?.totalCosto ?? 0.0,
        pvp: s.seleccion?.totalPvp ?? 0.0,
        desglose: s.desglose,
      ),
      builder: (context, fin) {
        return Material(
          color: _kSuperficieDesglose,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    const Icon(Icons.monetization_on_outlined, color: _kTealAcento, size: 22),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Totales Asistencia en Sitio:',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'PVP: \$${fin.pvp.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _kTealAcento,
                              ),
                            ),
                            CopyIconButtonWidget(
                              etiqueta: 'PVP Asistencia Sitio',
                              valor: fin.pvp.toStringAsFixed(2),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Costo: \$${fin.costo.toStringAsFixed(2)}',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                            ),
                            CopyIconButtonWidget(
                              etiqueta: 'Costo Asistencia Sitio',
                              valor: fin.costo.toStringAsFixed(2),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (fin.desglose != null && fin.desglose!.lineas.isNotEmpty)
                _DesgloseColapsable(desglose: fin.desglose!),
            ],
          ),
        );
      },
    );
  }
}

class _DesgloseColapsable extends StatelessWidget {
  final DesgloseAsistenciaSitio desglose;

  const _DesgloseColapsable({required this.desglose});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        title: Row(
          children: [
            const Expanded(
              child: Text(
                'Ver desglose detallado (7 rubros)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _kTealAcento),
              ),
            ),
            TextButton.icon(
              key: const Key('btn_copiar_desglose_asistencia_tsv'),
              onPressed: () {
                final buffer = StringBuffer();
                buffer.writeln('Rubro\tCant.\tUnidad\tCosto U.\tCosto Tot.\tPVP U.\tPVP Tot.');
                for (final l in desglose.lineas) {
                  buffer.writeln(
                    '${l.rubro.etiqueta}\t${l.cantidad.toStringAsFixed(1)}\t${l.unidad}\t\$${l.costoUnitario.toStringAsFixed(2)}\t\$${l.costoTotal.toStringAsFixed(2)}\t\$${l.pvpUnitario.toStringAsFixed(2)}\t\$${l.pvpTotal.toStringAsFixed(2)}',
                  );
                }
                Clipboard.setData(ClipboardData(text: buffer.toString()));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('📋 Desglose de viáticos copiado al portapapeles.'),
                    backgroundColor: _kTealAcento,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              icon: const Icon(Icons.copy_all, size: 14),
              label: const Text('Copiar Desglose'),
              style: TextButton.styleFrom(
                foregroundColor: _kTealAcento,
                textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ),
          ],
        ),
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.only(bottom: 8, left: 8, right: 8),
        children: [
          TablaDesplazableWidget(
            anchoMinimo: 720,
            child: DataTable(
              headingRowHeight: 36,
              dataRowMinHeight: 32,
              dataRowMaxHeight: 40,
              columnSpacing: 16,
              columns: const [
                DataColumn(label: Text('Rubro', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Cant.', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Unidad', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Costo U.', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Costo Tot.', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('PVP U.', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('PVP Tot.', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: desglose.lineas.map((linea) {
                return DataRow(
                  cells: [
                    DataCell(Text(linea.rubro.etiqueta, style: const TextStyle(fontSize: 12))),
                    DataCell(Text(linea.cantidad.toStringAsFixed(1), style: const TextStyle(fontSize: 12))),
                    DataCell(Text(linea.unidad, style: const TextStyle(fontSize: 11, color: Colors.grey))),
                    DataCell(Text('\$${linea.costoUnitario.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12))),
                    DataCell(Text('\$${linea.costoTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12))),
                    DataCell(Text('\$${linea.pvpUnitario.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12))),
                    DataCell(Text(
                      '\$${linea.pvpTotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _kTealAcento),
                    )),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerValidacion extends StatelessWidget {
  const _BannerValidacion();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AsistenciaSitioEvaluacionCubit, AsistenciaSitioEvaluacionState, String?>(
      selector: (s) {
        if (s.cargando || s.sectoresActivos.isEmpty) return null;
        return CalculoAsistenciaSitioService.validar(s.seleccion);
      },
      builder: (context, error) {
        if (error == null) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.amber.shade300),
          ),
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, size: 18, color: Colors.amber.shade900),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  error,
                  style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
