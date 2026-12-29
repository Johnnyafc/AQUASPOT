// lib/features/tickets/presentation/widgets/panel_proforma_costos_evaluacion_widget.dart
//
// 📊 Micro-widgets atómicos y responsivos para la Proforma de Costos (10 Columnas)
// y Panel Comercial para Cosechadora y Contador.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../features/asistencia_sitio/domain/entities/asistencia_sitio_evaluacion_entity.dart';
import '../../domain/entities/actividad_evaluacion_seleccionada.dart';
import '../../domain/entities/evaluacion_tecnica_entity.dart';
import '../../domain/entities/repuesto_registrado_entity.dart';
import '../../domain/services/proforma_costos_evaluacion_service.dart';
import 'copy_icon_button_widget.dart';
import 'tabla_desplazable_widget.dart';

const Color _kAzulInstitucional = Color(0xFF005A9C);
const Color _kAzulCabecera = Color(0xFFE3F2FD);
const Color _kGrisManoObra = Color(0xFFF5F7FA);
const Color _kAmbarAsistencia = Color(0xFFFFF8E1);
const Color _kVerdeSubtotal = Color(0xFFE8F5E9);

String _fmt(double? v) =>
    v == null ? '' : (v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2));

class PanelProformaCostosEvaluacionWidget extends StatelessWidget {
  final ResumenProformaCostos resumen;
  final VoidCallback? onDescargarExcel;

  const PanelProformaCostosEvaluacionWidget({
    super.key,
    required this.resumen,
    this.onDescargarExcel,
  });

  factory PanelProformaCostosEvaluacionWidget.desdeSeleccion({
    Key? key,
    required List<ActividadEvaluacionSeleccionada> actividades,
    AsistenciaSitioEvaluacion? asistenciaSitio,
    VoidCallback? onDescargarExcel,
  }) {
    final res = ProformaCostosEvaluacionService.calcularDesdeSeleccion(
      actividades: actividades,
      asistenciaSitio: asistenciaSitio,
    );
    return PanelProformaCostosEvaluacionWidget(
      key: key,
      resumen: res,
      onDescargarExcel: onDescargarExcel,
    );
  }

  factory PanelProformaCostosEvaluacionWidget.desdeEvaluacion({
    Key? key,
    required EvaluacionTecnicaEntity evaluacion,
    List<RepuestoRegistradoEntity>? repuestosTallerOverride,
    double? totalHorasHombreOverride,
    VoidCallback? onDescargarExcel,
  }) {
    final res = ProformaCostosEvaluacionService.calcularDesdeEvaluacion(
      evaluacion: evaluacion,
      repuestosTallerOverride: repuestosTallerOverride,
      totalHorasHombreOverride: totalHorasHombreOverride,
    );
    return PanelProformaCostosEvaluacionWidget(
      key: key,
      resumen: res,
      onDescargarExcel: onDescargarExcel,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CabeceraAccionesProforma(
              resumen: resumen,
              onDescargarExcel: onDescargarExcel,
            ),
            const SizedBox(height: 16),
            _TablaProforma10Columnas(filas: resumen.filas),
            const SizedBox(height: 20),
            TarjetasResumenFinanciero(resumen: resumen),
          ],
        ),
      ),
    );
  }
}

class _CabeceraAccionesProforma extends StatelessWidget {
  final ResumenProformaCostos resumen;
  final VoidCallback? onDescargarExcel;

  const _CabeceraAccionesProforma({
    required this.resumen,
    this.onDescargarExcel,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final esEstrecho = constraints.maxWidth < 650;

        final infoTitulo = const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.table_chart_outlined, color: _kAzulInstitucional, size: 22),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Proforma de Costos y PVP (10 Columnas)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 2),
            Text(
              'Desglose estructurado por actividades, repuestos, mano de obra y asistencia en sitio',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        );

        final botones = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const Key('btn_copiar_tsv_proforma'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _kAzulInstitucional,
                side: const BorderSide(color: _kAzulInstitucional),
              ),
              icon: const Icon(Icons.copy_all_outlined, size: 18),
              label: const Text('Copiar Tabla Excel (10 col)'),
              onPressed: () async {
                final tsv = ProformaCostosEvaluacionService.generarTsv(resumen);
                await Clipboard.setData(ClipboardData(text: tsv));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Proforma copiada en formato TSV (10 columnas) para Excel',
                      ),
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
            if (onDescargarExcel != null)
              FilledButton.icon(
                key: const Key('btn_descargar_excel_proforma'),
                style: FilledButton.styleFrom(
                  backgroundColor: _kAzulInstitucional,
                ),
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Descargar .xlsx'),
                onPressed: onDescargarExcel,
              ),
          ],
        );

        if (esEstrecho) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              infoTitulo,
              const SizedBox(height: 12),
              botones,
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: infoTitulo),
            const SizedBox(width: 16),
            botones,
          ],
        );
      },
    );
  }
}

class _TablaProforma10Columnas extends StatelessWidget {
  final List<FilaProformaCostos> filas;

  const _TablaProforma10Columnas({required this.filas});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: TablaDesplazableWidget(
        anchoMinimo: 1050,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(_kAzulInstitucional),
          headingTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          dataRowMinHeight: 36,
          dataRowMaxHeight: 48,
          columnSpacing: 14,
          horizontalMargin: 12,
          columns: const [
            DataColumn(label: Text('PUNTO')),
            DataColumn(label: Text('CODIGO')),
            DataColumn(label: Text('DESCRIPCION')),
            DataColumn(label: Text('UNIDAD')),
            DataColumn(label: Text('CANTIDAD')),
            DataColumn(label: Text('COSTO U')),
            DataColumn(label: Text('COSTO TOTAL')),
            DataColumn(label: Text('PVP U')),
            DataColumn(label: Text('PVP TOTAL')),
            DataColumn(label: Text('COMENTARIO')),
          ],
          rows: [
            for (final f in filas) _construirFilaData(context, f),
          ],
        ),
      ),
    );
  }

  DataRow _construirFilaData(BuildContext context, FilaProformaCostos f) {
    Color? colorFondo;
    bool esNegrita = false;

    switch (f.tipo) {
      case TipoFilaProforma.cabeceraActividad:
        colorFondo = _kAzulCabecera;
        esNegrita = true;
        break;
      case TipoFilaProforma.repuestoActividad:
        colorFondo = Colors.white;
        esNegrita = false;
        break;
      case TipoFilaProforma.manoObraActividad:
        colorFondo = _kGrisManoObra;
        esNegrita = true;
        break;
      case TipoFilaProforma.rubroAsistenciaSitio:
        colorFondo = _kAmbarAsistencia;
        esNegrita = false;
        break;
      case TipoFilaProforma.subtotalAsistenciaSitio:
        colorFondo = _kVerdeSubtotal;
        esNegrita = true;
        break;
    }

    final TextStyle estilo = TextStyle(
      fontSize: 12,
      fontWeight: esNegrita ? FontWeight.bold : FontWeight.normal,
      color: Colors.black87,
    );

    return DataRow(
      color: WidgetStateProperty.all(colorFondo),
      cells: [
        DataCell(
          Text(f.punto != null ? f.punto.toString() : '', style: estilo),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(f.codigo, style: estilo),
              if (f.codigo.isNotEmpty) ...[
                const SizedBox(width: 4),
                CopyIconButtonWidget(etiqueta: 'Código', valor: f.codigo),
              ],
            ],
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(f.descripcion, style: estilo),
              if (f.descripcion.isNotEmpty) ...[
                const SizedBox(width: 4),
                CopyIconButtonWidget(etiqueta: 'Descripción', valor: f.descripcion),
              ],
            ],
          ),
        ),
        DataCell(Text(f.unidad, style: estilo)),
        DataCell(Text(f.cantidad != null ? _fmt(f.cantidad) : '', style: estilo)),
        DataCell(Text(f.costoUnitario != null ? '\$ ${_fmt(f.costoUnitario)}' : '', style: estilo)),
        DataCell(Text(f.costoTotal != null ? '\$ ${_fmt(f.costoTotal)}' : '', style: estilo)),
        DataCell(Text(f.pvpUnitario != null ? '\$ ${_fmt(f.pvpUnitario)}' : '', style: estilo)),
        DataCell(Text(f.pvpTotal != null ? '\$ ${_fmt(f.pvpTotal)}' : '', style: estilo)),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(f.comentario, style: estilo),
              const SizedBox(width: 4),
              CopyIconButtonWidget(
                etiqueta: 'Fila completa (TSV)',
                valor: [
                  f.punto != null ? f.punto.toString() : '',
                  f.codigo,
                  f.descripcion,
                  f.unidad,
                  f.cantidad != null ? _fmt(f.cantidad) : '',
                  f.costoUnitario != null ? _fmt(f.costoUnitario) : '',
                  f.costoTotal != null ? _fmt(f.costoTotal) : '',
                  f.pvpUnitario != null ? _fmt(f.pvpUnitario) : '',
                  f.pvpTotal != null ? _fmt(f.pvpTotal) : '',
                  f.comentario,
                ].join('\t'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class TarjetasResumenFinanciero extends StatelessWidget {
  final ResumenProformaCostos resumen;

  const TarjetasResumenFinanciero({super.key, required this.resumen});

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Resumen Financiero',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _TarjetaFinanciera(
                titulo: 'Total Operativo (PVP)',
                valor: '\$ ${_fmt(resumen.totalOperativo)}',
                colorBorde: Colors.blue.shade300,
                colorFondo: Colors.blue.shade50,
              ),
              _TarjetaFinanciera(
                titulo: 'Total Recomendado',
                valor: '\$ ${_fmt(resumen.totalRecomendado)}',
                colorBorde: Colors.grey.shade300,
                colorFondo: Colors.grey.shade50,
              ),
              _TarjetaFinanciera(
                titulo: 'Total General (PVP)',
                valor: '\$ ${_fmt(resumen.totalGeneral)}',
                colorBorde: _kAzulInstitucional,
                colorFondo: _kAzulInstitucional.withValues(alpha: 0.1),
                esDestacado: true,
              ),
              _TarjetaFinanciera(
                titulo: 'COSTO TOTAL',
                valor: '\$ ${_fmt(resumen.totalCosto)}',
                colorBorde: Colors.orange.shade300,
                colorFondo: Colors.orange.shade50,
              ),
              _TarjetaFinanciera(
                titulo: 'UTILIDAD (\$)',
                valor: '\$ ${_fmt(resumen.utilidad)}',
                colorBorde: Colors.green.shade400,
                colorFondo: Colors.green.shade50,
                esDestacado: true,
              ),
              _TarjetaFinanciera(
                titulo: '% GANANCIA',
                valor: '${(resumen.porcentajeGanancia * 100).toStringAsFixed(1)}%',
                colorBorde: Colors.teal.shade400,
                colorFondo: Colors.teal.shade50,
                esDestacado: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TarjetaFinanciera extends StatelessWidget {
  final String titulo;
  final String valor;
  final Color colorBorde;
  final Color colorFondo;
  final bool esDestacado;

  const _TarjetaFinanciera({
    required this.titulo,
    required this.valor,
    required this.colorBorde,
    required this.colorFondo,
    this.esDestacado = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 175,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorFondo,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorBorde, width: esDestacado ? 1.5 : 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              CopyIconButtonWidget(etiqueta: titulo, valor: valor),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            valor,
            style: TextStyle(
              fontSize: esDestacado ? 16 : 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
