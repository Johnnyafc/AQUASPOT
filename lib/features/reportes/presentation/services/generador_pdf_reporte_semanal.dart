// lib/features/reportes/presentation/services/generador_pdf_reporte_semanal.dart
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/reporte_semanal_entity.dart';
import '../../domain/services/reporte_semanal_service.dart';

class GeneradorPdfReporteSemanal {
  GeneradorPdfReporteSemanal._();

  // OJO: la fuente base del PDF (Helvetica) solo soporta Latin-1 (WinAnsi).
  // Símbolos como – — → ✓ ⚠ │ NO existen ahí y salen como un cuadro vacío.
  // Por eso aquí (y en el resto del documento) se usa solo texto / ASCII plano,
  // igual que el resto de los PDF de la app (PdfService, GeneradorPdfEvaluacion).
  static const String _vacio = '-';

  static String _fmtFecha(DateTime? d) {
    if (d == null) return _vacio;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  static String _fmtMonto(double? m) {
    if (m == null) return _vacio;
    return '\$${m.toStringAsFixed(2)}';
  }

  static Future<Uint8List> generar({
    required ReporteSemanalResultado resultado,
    required FiltroReporte filtro,
    required String usuario,
    required DateTime fechaGeneracion,
    List<FilaReporteSemanal>? detalle,
    List<PendienteFacturar>? pendientes,
    double? totalPendientesMonto,
    String? filtrosDetalle,
    String? filtrosPendientes,
  }) async {
    final pdf = pw.Document();

    final detalleEfectivo = detalle ?? resultado.detalle;
    final pendientesEfectivo = pendientes ?? resultado.pendientes;
    final totalPendientesEfectivo =
        totalPendientesMonto ?? resultado.totalPendientesMonto;

    final desdeStr = _fmtFecha(filtro.desde);
    final hastaStr = _fmtFecha(filtro.hasta);
    final equiposStr = filtro.equipos.isEmpty
        ? 'Todos los equipos'
        : filtro.equipos.map((e) => e.nombreLegible).join(', ');

    String? filtroPastelStr;
    if (filtro.filtroPastel != null) {
      final (eq, est) = filtro.filtroPastel!;
      final eqTxt = eq?.nombreLegible ?? 'General';
      filtroPastelStr = '$eqTxt - ${est.etiqueta}';
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'REPORTE SEMANAL: OV VS FACTURACIÓN',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.teal800,
                  ),
                ),
                pw.Text(
                  'Generado por: $usuario (${_fmtFecha(fechaGeneracion)})',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Row(
              children: [
                pw.Text('Rango: $desdeStr a $hastaStr   |   ', style: const pw.TextStyle(fontSize: 10)),
                pw.Text('Equipos: $equiposStr', style: const pw.TextStyle(fontSize: 10)),
                if (filtroPastelStr != null) ...[
                  pw.Text('   |   Filtro pastel: $filtroPastelStr', style: const pw.TextStyle(fontSize: 10, color: PdfColors.blue800)),
                ],
              ],
            ),
            pw.Divider(thickness: 1, color: PdfColors.teal600),
            pw.SizedBox(height: 8),
          ],
        ),
        footer: (context) => pw.Column(
          children: [
            pw.Divider(thickness: 0.5, color: PdfColors.grey400),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Montos con IVA (Valor Total). Diferencia = Facturado - OV. Fuente única: Aquaspot Postventa.',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                ),
                pw.Text(
                  'Página ${context.pageNumber} de ${context.pagesCount}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                ),
              ],
            ),
          ],
        ),
        build: (context) => [
          // 1. Tarjetas Resumen
          pw.Text('1. RESUMEN EJECUTIVO', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _tarjetaResumen('Entraron', '${resultado.resumen.entraron}'),
              _tarjetaResumen('Con proforma', '${resultado.resumen.conProforma} de ${resultado.resumen.entraron}'),
              _tarjetaResumen('Con OV', '${resultado.resumen.conOv} de ${resultado.resumen.entraron}'),
              _tarjetaResumen('Facturados', '${resultado.resumen.facturados} de ${resultado.resumen.entraron}'),
              _tarjetaResumen('\$ OV', _fmtMonto(resultado.resumen.montoOv)),
              _tarjetaResumen('\$ Facturado', _fmtMonto(resultado.resumen.montoFacturado)),
              _tarjetaResumen('\$ Por facturar', _fmtMonto(resultado.resumen.porFacturar)),
            ],
          ),
          pw.SizedBox(height: 14),

          // 2. Resumen por equipo
          if (resultado.porEquipo.isNotEmpty) ...[
            pw.Text('2. RESUMEN POR EQUIPO', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.teal50),
                  children: [
                    _celdaHeader('Equipo'),
                    _celdaHeader('Entraron'),
                    _celdaHeader('Con proforma'),
                    _celdaHeader('Con OV'),
                    _celdaHeader('Facturados'),
                    _celdaHeader(r'$ OV'),
                    _celdaHeader(r'$ Facturado'),
                    _celdaHeader(r'$ Por facturar'),
                    _celdaHeader('Con rep. tec.'),
                  ],
                ),
                for (final e in resultado.porEquipo.entries)
                  pw.TableRow(
                    children: [
                      _celda(e.key.nombreLegible),
                      _celda('${e.value.entraron}'),
                      _celda('${e.value.conProforma}'),
                      _celda('${e.value.conOv}'),
                      _celda('${e.value.facturados}'),
                      _celda(_fmtMonto(e.value.montoOv)),
                      _celda(_fmtMonto(e.value.montoFacturado)),
                      _celda(_fmtMonto(e.value.porFacturar)),
                      _celda('${e.value.conReporteTecnico}'),
                    ],
                  ),
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                  children: [
                    _celda('TOTAL', bold: true),
                    _celda('${resultado.resumen.entraron}', bold: true),
                    _celda('${resultado.resumen.conProforma}', bold: true),
                    _celda('${resultado.resumen.conOv}', bold: true),
                    _celda('${resultado.resumen.facturados}', bold: true),
                    _celda(_fmtMonto(resultado.resumen.montoOv), bold: true),
                    _celda(_fmtMonto(resultado.resumen.montoFacturado), bold: true),
                    _celda(_fmtMonto(resultado.resumen.porFacturar), bold: true),
                    _celda('${resultado.resumen.conReporteTecnico}', bold: true),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 14),
            _tablaGarantiasPdf(
              titulo: '2.1. GARANTÍAS DE SERVICIO POR EQUIPO',
              etiquetaAprobadas: 'SJT',
              porEquipo: resultado.garantiasServicio,
            ),
            _tablaGarantiasPdf(
              titulo: '2.2. GARANTÍAS DE MÁQUINA NUEVA POR EQUIPO',
              etiquetaAprobadas: 'AGRISPOTSA',
              porEquipo: resultado.garantiasMaquinaNueva,
            ),
          ],

          // 3. Detalle (lo filtrado)
          pw.Text('3. DETALLE DE TICKETS (${detalleEfectivo.length})', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          if (filtrosDetalle != null && filtrosDetalle.trim().isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              'Filtros aplicados: $filtrosDetalle',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ],
          pw.SizedBox(height: 6),
          if (detalleEfectivo.isEmpty)
            pw.Text('No se encontraron tickets en este rango.', style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 10))
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.teal50),
                  children: [
                    _celdaHeader('Código', fontSize: 6.5),
                    _celdaHeader('Entrada', fontSize: 6.5),
                    _celdaHeader('Tipo', fontSize: 6.5),
                    _celdaHeader('Equipo', fontSize: 6.5),
                    _celdaHeader('Cliente', fontSize: 6.5),
                    _celdaHeader('Estado fac.', fontSize: 6.5),
                    _celdaHeader('Prof.', fontSize: 6.5),
                    _celdaHeader(r'$ OV', fontSize: 6.5),
                    _celdaHeader(r'$ Factura', fontSize: 6.5),
                    _celdaHeader('Dif.', fontSize: 6.5),
                    _celdaHeader('Dias OV a Fact.', fontSize: 6.5),
                    _celdaHeader('Terminado', fontSize: 6.5),
                    _celdaHeader('Guia', fontSize: 6.5),
                    _celdaHeader('Factura', fontSize: 6.5),
                    _celdaHeader('T. Fact.', fontSize: 6.5),
                    _celdaHeader('Guia -> Fact.', fontSize: 6.5),
                    _celdaHeader('Fact. -> Guia', fontSize: 6.5),
                    _celdaHeader('Estado Entrega', fontSize: 6.5),
                  ],
                ),
                for (final f in detalleEfectivo)
                  pw.TableRow(
                    children: [
                      _celda(f.ticketId, fontSize: 6.5),
                      _celda(_fmtFecha(f.fechaEntrada), fontSize: 6.5),
                      _celda(f.tipo, fontSize: 6.5),
                      _celda(f.equipo.nombreLegible, fontSize: 6.5),
                      _celda(f.clienteId, fontSize: 6.5),
                      _celda(f.estado.etiqueta, fontSize: 6.5),
                      _celda(f.proformaExiste ? 'Si' : _vacio, fontSize: 6.5),
                      _celda(_fmtMonto(f.ovSubtotal), fontSize: 6.5),
                      _celda(_fmtMonto(f.facturaSubtotal), fontSize: 6.5),
                      _celda(_fmtMonto(f.diferencia), fontSize: 6.5),
                      _celda(f.diasOvAFactura != null ? '${f.diasOvAFactura} d' : _vacio, fontSize: 6.5),
                      _celda(_fmtFecha(f.entrega.fechaTerminado), fontSize: 6.5),
                      _celda(_fmtFecha(f.entrega.fechaGuia), fontSize: 6.5),
                      _celda(_fmtFecha(f.entrega.fechaFactura), fontSize: 6.5),
                      _celda(
                        f.entrega.tiempoFacturacionDias != null
                            ? (f.entrega.tiempoFacturacionEnCurso
                                ? '${f.entrega.tiempoFacturacionDias} d (en curso)'
                                : '${f.entrega.tiempoFacturacionDias} d')
                            : _vacio,
                        fontSize: 6.5,
                      ),
                      _celda(
                        f.entrega.diasGuiaAFactura != null
                            ? '${f.entrega.diasGuiaAFactura} d'
                            : _vacio,
                        fontSize: 6.5,
                      ),
                      _celda(
                        f.entrega.diasFacturaAGuia != null
                            ? '${f.entrega.diasFacturaAGuia} d'
                            : _vacio,
                        fontSize: 6.5,
                      ),
                      _celda(
                        switch (f.entrega.estado) {
                          EstadoEntrega.completo => 'Completo',
                          EstadoEntrega.faltaFactura =>
                            'Falta fac. (${f.entrega.diasEsperando ?? 0} d)',
                          EstadoEntrega.faltaGuia =>
                            'Falta guia (${f.entrega.diasEsperando ?? 0} d)',
                          EstadoEntrega.sinGuiaNiFactura => 'Sin guia/fac.',
                          EstadoEntrega.noAplica => _vacio,
                        },
                        fontSize: 6.5,
                      ),
                    ],
                  ),
              ],
            ),
          pw.SizedBox(height: 14),

          // 4. Pendientes de facturación
          pw.Text(
            '4. PENDIENTES DE FACTURAR (${pendientesEfectivo.length}) (Total: ${_fmtMonto(totalPendientesEfectivo)})',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          if (filtrosPendientes != null && filtrosPendientes.trim().isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              'Filtros aplicados: $filtrosPendientes',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ],
          pw.SizedBox(height: 6),
          if (pendientesEfectivo.isEmpty)
            pw.Text('No hay tickets pendientes de facturar.', style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 10))
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.teal50),
                  children: [
                    _celdaHeader('Código'),
                    _celdaHeader('Entrada'),
                    _celdaHeader('Equipo'),
                    _celdaHeader('Cliente'),
                    _celdaHeader('N.º OV'),
                    _celdaHeader('Fecha OV'),
                    _celdaHeader(r'$ OV'),
                    _celdaHeader('Días sin facturar'),
                  ],
                ),
                for (final p in pendientesEfectivo)
                  pw.TableRow(
                    decoration: p.alerta ? const pw.BoxDecoration(color: PdfColors.red50) : null,
                    children: [
                      _celda(p.ticketId),
                      _celda(_fmtFecha(p.fechaEntrada)),
                      _celda(p.equipo.nombreLegible),
                      _celda(p.clienteId),
                      _celda(p.ovNumeros.join(', ')),
                      _celda(_fmtFecha(p.ovFecha)),
                      _celda(_fmtMonto(p.ovSubtotal)),
                      _celda(
                        p.diasSinFacturar != null
                            ? (p.alerta ? '! ${p.diasSinFacturar} d (>30)' : '${p.diasSinFacturar} d')
                            : _vacio,
                        color: p.alerta ? PdfColors.red900 : PdfColors.black,
                        bold: p.alerta,
                      ),
                    ],
                  ),
              ],
            ),
          pw.SizedBox(height: 14),

          // 5. Glosario de ayuda
          pw.Text('GLOSARIO Y DEFINICIONES', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              for (final e in ReporteSemanalService.textoAyuda.entries)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 2),
                  child: pw.RichText(
                    text: pw.TextSpan(
                      text: '- ${ReporteSemanalService.etiquetasAyuda[e.key] ?? e.key}: ',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
                      children: [
                        pw.TextSpan(
                          text: e.value,
                          style: const pw.TextStyle(fontWeight: pw.FontWeight.normal, fontSize: 8),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _tarjetaResumen(String titulo, String valor) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.teal200, width: 0.5),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        color: PdfColors.teal50,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(titulo, style: const pw.TextStyle(fontSize: 8, color: PdfColors.teal900)),
          pw.SizedBox(height: 2),
          pw.Text(valor, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
        ],
      ),
    );
  }

  static pw.Widget _celdaHeader(String texto, {double fontSize = 8}) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(
        horizontal: fontSize < 8 ? 2 : 4,
        vertical: 3,
      ),
      child: pw.Text(
        texto,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.teal900,
        ),
      ),
    );
  }

  static pw.Widget _celda(
    String texto, {
    bool bold = false,
    PdfColor color = PdfColors.black,
    double fontSize = 8,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(
        horizontal: fontSize < 8 ? 2 : 4,
        vertical: 2,
      ),
      child: pw.Text(
        texto,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      ),
    );
  }

  static pw.Widget _tablaGarantiasPdf({
    required String titulo,
    required String etiquetaAprobadas,
    required Map<TipoEquipo, ResumenReporte> porEquipo,
  }) {
    if (porEquipo.isEmpty) {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(titulo, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text('Sin garantías de este tipo en el rango.', style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9)),
          pw.SizedBox(height: 12),
        ],
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(titulo, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.teal50),
              children: [
                _celdaHeader('Equipo', fontSize: 7),
                _celdaHeader('Entraron', fontSize: 7),
                _celdaHeader('Con prof.', fontSize: 7),
                _celdaHeader('Con OV', fontSize: 7),
                _celdaHeader('Facturados', fontSize: 7),
                _celdaHeader(r'$ OV', fontSize: 7),
                _celdaHeader(r'$ Facturado', fontSize: 7),
                _celdaHeader(r'$ Por fact.', fontSize: 7),
                _celdaHeader('Aprob. ($etiquetaAprobadas)', fontSize: 7),
                _celdaHeader('Rech. (Cliente)', fontSize: 7),
                _celdaHeader('Sin dict.', fontSize: 7),
                _celdaHeader('Con rep. tec.', fontSize: 7),
              ],
            ),
            for (final e in porEquipo.entries)
              pw.TableRow(
                children: [
                  _celda(e.key.nombreLegible, fontSize: 7),
                  _celda('${e.value.entraron}', fontSize: 7),
                  _celda('${e.value.conProforma}', fontSize: 7),
                  _celda('${e.value.conOv}', fontSize: 7),
                  _celda('${e.value.facturados}', fontSize: 7),
                  _celda(_fmtMonto(e.value.montoOv), fontSize: 7),
                  _celda(_fmtMonto(e.value.montoFacturado), fontSize: 7),
                  _celda(_fmtMonto(e.value.porFacturar), fontSize: 7),
                  _celda('${e.value.aprobadas}', fontSize: 7),
                  _celda('${e.value.rechazadas}', fontSize: 7),
                  _celda('${e.value.sinDictaminar}', fontSize: 7),
                  _celda('${e.value.conReporteTecnico}', fontSize: 7),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 12),
      ],
    );
  }
}
