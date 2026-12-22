// lib/features/reportes/presentation/widgets/tarjetas_resumen_reporte_widget.dart
import 'package:flutter/material.dart';
import '../../domain/entities/reporte_semanal_entity.dart';
import '../../domain/services/reporte_semanal_service.dart';
import 'colores_reporte.dart';

class TarjetasResumenReporteWidget extends StatelessWidget {
  final ResumenReporte resumen;

  const TarjetasResumenReporteWidget({
    super.key,
    required this.resumen,
  });

  static String _fmt(double valor) => '\$${valor.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool esPantallaEstrecha = constraints.maxWidth < 600;
        final double anchoTarjeta = esPantallaEstrecha
            ? (constraints.maxWidth - 24) / 2
            : (constraints.maxWidth - 48) / 6;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _TarjetaIndicador(
                ancho: anchoTarjeta,
                titulo: 'Entraron',
                valor: '${resumen.entraron}',
                color: Colors.blueGrey.shade800,
                icono: Icons.numbers,
              ),
              _TarjetaIndicador(
                ancho: anchoTarjeta,
                titulo: 'Con proforma',
                valor: '${resumen.conProforma} de ${resumen.entraron}',
                tooltip: ReporteSemanalService.textoAyuda['conProforma'],
                color: Colors.blue.shade700,
                icono: Icons.numbers,
              ),
              _TarjetaIndicador(
                ancho: anchoTarjeta,
                titulo: 'Con OV',
                valor: '${resumen.conOv} de ${resumen.entraron}',
                tooltip: ReporteSemanalService.textoAyuda['conOv'],
                color: Colors.amber.shade800,
                icono: Icons.numbers,
              ),
              _TarjetaIndicador(
                ancho: anchoTarjeta,
                titulo: '\$ OV',
                valor: _fmt(resumen.montoOv),
                tooltip: ReporteSemanalService.textoAyuda['montoOv'],
                color: Colors.indigo.shade700,
                icono: Icons.attach_money,
              ),
              _TarjetaIndicador(
                ancho: anchoTarjeta,
                titulo: '\$ Facturado',
                valor: _fmt(resumen.montoFacturado),
                tooltip: ReporteSemanalService.textoAyuda['montoFacturado'],
                color: ColoresReporte.primario,
                icono: Icons.attach_money,
              ),
              _TarjetaIndicador(
                ancho: anchoTarjeta,
                titulo: '\$ Por facturar',
                valor: _fmt(resumen.porFacturar),
                tooltip: ReporteSemanalService.textoAyuda['porFacturar'],
                color: Colors.orange.shade800,
                icono: Icons.attach_money,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TarjetaIndicador extends StatelessWidget {
  final double ancho;
  final String titulo;
  final String valor;
  final Color color;
  final IconData icono;
  final String? tooltip;

  const _TarjetaIndicador({
    required this.ancho,
    required this.titulo,
    required this.valor,
    required this.color,
    required this.icono,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final contenido = Container(
      width: ancho,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ColoresReporte.superficie,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ColoresReporte.borde),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icono, size: 14, color: ColoresReporte.textoSecundario),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ColoresReporte.textoSecundario,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (tooltip != null) ...[
                const SizedBox(width: 4),
                const Icon(Icons.info_outline, size: 13, color: ColoresReporte.textoSecundario),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            valor,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    if (tooltip != null) {
      return Tooltip(
        message: tooltip!,
        child: contenido,
      );
    }
    return contenido;
  }
}
