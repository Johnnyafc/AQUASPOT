import 'package:flutter/material.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/horas_hombre_dashboard_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/horas_hombre_dashboard_service.dart';

class SeccionManoDeObraWidget extends StatefulWidget {
  final ResumenHorasHombre resumen;
  final bool verCostos;

  const SeccionManoDeObraWidget({
    super.key,
    required this.resumen,
    required this.verCostos,
  });

  @override
  State<SeccionManoDeObraWidget> createState() =>
      _SeccionManoDeObraWidgetState();
}

class _SeccionManoDeObraWidgetState extends State<SeccionManoDeObraWidget> {
  bool _expandidoPorHacer = false;

  void _alternarExpandido() {
    setState(() {
      _expandidoPorHacer = !_expandidoPorHacer;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.resumen.totalRequerimientos == 0) {
      return const MensajeSinDatosManoDeObra();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final esPantallaEstrecha = constraints.maxWidth < 600;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TablaManoDeObraPorEtapa(
              resumen: widget.resumen,
              verCostos: widget.verCostos,
              expandidoPorHacer: _expandidoPorHacer,
              onTogglePorHacer: _alternarExpandido,
              esPantallaEstrecha: esPantallaEstrecha,
            ),
            const SizedBox(height: 24),
            SeccionHorasPorEquipo(equipos: widget.resumen.equipos),
            const SizedBox(height: 24),
            SeccionActividadesTop(actividades: widget.resumen.actividades),
          ],
        );
      },
    );
  }
}

class MensajeSinDatosManoDeObra extends StatelessWidget {
  const MensajeSinDatosManoDeObra({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
      child: Center(
        child: Text(
          'No hay tickets con horas-hombre en el filtro actual.',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
            fontStyle: FontStyle.italic,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class TablaManoDeObraPorEtapa extends StatelessWidget {
  final ResumenHorasHombre resumen;
  final bool verCostos;
  final bool expandidoPorHacer;
  final VoidCallback onTogglePorHacer;
  final bool esPantallaEstrecha;

  const TablaManoDeObraPorEtapa({
    super.key,
    required this.resumen,
    required this.verCostos,
    required this.expandidoPorHacer,
    required this.onTogglePorHacer,
    this.esPantallaEstrecha = false,
  });

  @override
  Widget build(BuildContext context) {
    final antesDeCostos = resumen.etapas[EtapaTrabajo.antesDeCostos] ??
        const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0);
    final despuesDeCostos = resumen.etapas[EtapaTrabajo.despuesDeCostos] ??
        const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0);
    final enProcesoTrabajo = resumen.etapas[EtapaTrabajo.enProcesoTrabajo] ??
        const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0);
    final terminado = resumen.etapas[EtapaTrabajo.terminado] ??
        const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0);

    final bool estrecha = esPantallaEstrecha ||
        ((MediaQuery.maybeOf(context)?.size.width ?? 1000) < 600);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mano de obra por etapa',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Table(
          columnWidths: verCostos
              ? const {
                  0: FlexColumnWidth(4.0),
                  1: FlexColumnWidth(1.5),
                  2: FlexColumnWidth(1.5),
                  3: FlexColumnWidth(1.5),
                  4: FlexColumnWidth(1.5),
                }
              : const {
                  0: FlexColumnWidth(4.0),
                  1: FlexColumnWidth(2.0),
                  2: FlexColumnWidth(2.0),
                  3: FlexColumnWidth(2.0),
                },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade300, width: 1.5),
                ),
              ),
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'Etapa',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Tooltip(
                    message:
                        'Todos los tickets de la etapa; cuadra con la pantalla de Proceso de Trabajo.',
                    child: Text(
                      'Requerimientos',
                      textAlign: TextAlign.right,
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Tooltip(
                    message:
                        'Tickets de la etapa que tienen horas-hombre del Plan Maestro.',
                    child: Text(
                      'Con horas',
                      textAlign: TextAlign.right,
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'Horas-hombre',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
                if (verCostos)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      'Valor',
                      textAlign: TextAlign.right,
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
              ],
            ),
            // Fila: Por hacer (desplegable)
            TableRow(
              children: [
                InkWell(
                  onTap: onTogglePorHacer,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          expandidoPorHacer
                              ? Icons.keyboard_arrow_down
                              : Icons.keyboard_arrow_right,
                          size: 18,
                          color: Colors.blueGrey,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Por hacer',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    '${resumen.porHacer.requerimientos}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    '${resumen.porHacer.conHoras}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Tooltip(
                    message: HorasHombreDashboardService.textoHorasEtapa(
                        resumen.porHacer),
                    child: Text(
                      '${resumen.porHacer.horas.toStringAsFixed(1)} h',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                if (verCostos)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      '\$${resumen.porHacer.valor.toStringAsFixed(2)}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
              ],
            ),
            if (expandidoPorHacer) ...[
              TableRow(
                decoration: BoxDecoration(color: Colors.grey.shade50),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                        left: 24.0, top: 6.0, bottom: 6.0),
                    child: Text(
                      'Antes de costos (sin OV)',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Text(
                      '${antesDeCostos.requerimientos}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Text(
                      '${antesDeCostos.conHoras}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Tooltip(
                      message: HorasHombreDashboardService.textoHorasEtapa(
                          antesDeCostos),
                      child: Text(
                        '${antesDeCostos.horas.toStringAsFixed(1)} h',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  if (verCostos)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Text(
                        '\$${antesDeCostos.valor.toStringAsFixed(2)}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
              TableRow(
                decoration: BoxDecoration(color: Colors.grey.shade50),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                        left: 24.0, top: 6.0, bottom: 6.0),
                    child: Text(
                      estrecha
                          ? 'Desde costos (con OV)'
                          : 'Desde costos (con OV: costos, compras y bodega)',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Text(
                      '${despuesDeCostos.requerimientos}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Text(
                      '${despuesDeCostos.conHoras}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Tooltip(
                      message: HorasHombreDashboardService.textoHorasEtapa(
                          despuesDeCostos),
                      child: Text(
                        '${despuesDeCostos.horas.toStringAsFixed(1)} h',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  if (verCostos)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Text(
                        '\$${despuesDeCostos.valor.toStringAsFixed(2)}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ],
            // Fila: En proceso de trabajo
            TableRow(
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'En proceso de trabajo',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    '${enProcesoTrabajo.requerimientos}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    '${enProcesoTrabajo.conHoras}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Tooltip(
                    message: HorasHombreDashboardService.textoHorasEtapa(
                        enProcesoTrabajo),
                    child: Text(
                      '${enProcesoTrabajo.horas.toStringAsFixed(1)} h',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                if (verCostos)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      '\$${enProcesoTrabajo.valor.toStringAsFixed(2)}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
              ],
            ),
            // Fila: Terminado
            TableRow(
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'Terminado',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    '${terminado.requerimientos}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    '${terminado.conHoras}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Tooltip(
                    message: HorasHombreDashboardService.textoHorasEtapa(
                        terminado),
                    child: Text(
                      '${terminado.horas.toStringAsFixed(1)} h',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                if (verCostos)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      '\$${terminado.valor.toStringAsFixed(2)}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
              ],
            ),
            // Fila: Total
            TableRow(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.grey.shade400, width: 1.0),
                ),
              ),
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'Total',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    '${resumen.totalRequerimientos}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    '${resumen.totalConHoras}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Tooltip(
                    message: HorasHombreDashboardService.textoHorasTotales(
                        resumen),
                    child: Text(
                      '${resumen.totalHoras.toStringAsFixed(1)} h',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                if (verCostos)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      '\$${resumen.valorTotal.toStringAsFixed(2)}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'En proceso de trabajo incluye los tickets en Compras o Bodega con el proyecto asignado (en paralelo), igual que la pantalla de Proceso de Trabajo. No incluye ventas de repuesto.',
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }
}

class SeccionHorasPorEquipo extends StatelessWidget {
  final List<TotalEquipo> equipos;

  const SeccionHorasPorEquipo({super.key, required this.equipos});

  @override
  Widget build(BuildContext context) {
    if (equipos.isEmpty) return const SizedBox.shrink();
    final double maxHoras = equipos.fold<double>(
      0.0,
      (max, e) => e.horas > max ? e.horas : max,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Horas por equipo',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        for (final item in equipos)
          FilaEquipoItem(
            equipo: item.equipo,
            horas: item.horas,
            requerimientos: item.requerimientos,
            proporcion: maxHoras > 0 ? (item.horas / maxHoras) : 0.0,
          ),
      ],
    );
  }
}

class FilaEquipoItem extends StatelessWidget {
  final String equipo;
  final double horas;
  final int requerimientos;
  final double proporcion;

  const FilaEquipoItem({
    super.key,
    required this.equipo,
    required this.horas,
    required this.requerimientos,
    required this.proporcion,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: HorasHombreDashboardService.textoHorasEquipo(
        TotalEquipo(
          equipo: equipo,
          requerimientos: requerimientos,
          horas: horas,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    equipo,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${horas.toStringAsFixed(1)} h ($requerimientos req)',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: proporcion.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.teal),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SeccionActividadesTop extends StatelessWidget {
  final List<TotalActividad> actividades;

  const SeccionActividadesTop({super.key, required this.actividades});

  @override
  Widget build(BuildContext context) {
    if (actividades.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Actividades que más horas generan',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        for (final act in actividades)
          FilaActividadItem(
            nombre: act.nombre,
            horas: act.horas,
            requerimientos: act.requerimientos,
          ),
      ],
    );
  }
}

class FilaActividadItem extends StatelessWidget {
  final String nombre;
  final double horas;
  final int requerimientos;

  const FilaActividadItem({
    super.key,
    required this.nombre,
    required this.horas,
    required this.requerimientos,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: HorasHombreDashboardService.textoHorasActividad(
        TotalActividad(
          nombre: nombre,
          horas: horas,
          requerimientos: requerimientos,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          children: [
            Expanded(
              child: Text(
                nombre,
                style: const TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${horas.toStringAsFixed(1)} h',
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 12),
            Text(
              '$requerimientos req',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
