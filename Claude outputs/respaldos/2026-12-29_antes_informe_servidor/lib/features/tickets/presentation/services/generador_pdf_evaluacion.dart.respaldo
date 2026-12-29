// lib/features/tickets/presentation/services/generador_pdf_evaluacion.dart
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/services/flujo_reportes_automaticos_service.dart';
import '../../domain/entities/ticket_entity.dart';
import '../../domain/entities/actividad_evaluacion_seleccionada.dart';

class GeneradorPdfEvaluacion {
  static const List<String> _meses = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
  ];

  static String _fechaEspanol(DateTime dt) {
    final dia = dt.day;
    final mes = _meses[dt.month - 1];
    final anio = dt.year;
    return '$dia de $mes de $anio';
  }

  // NUEVO: el informe de evaluacion tecnica siempre cierra con "Ing." antes
  // del nombre de quien firma. Si el nombre ya viene con ese prefijo (ej.
  // alguien lo guardo asi manualmente como "ING." o "Ing"), no se duplica y
  // se escribe como "Ing.".
  static String _conPrefijoIng(String nombre) {
    final sinPrefijo = nombre.trim().replaceFirst(RegExp(r'^ing(\.\s*|\s+)', caseSensitive: false), '');
    return 'Ing. $sinPrefijo';
  }

  /// Horómetro del informe de Cosechadora: "1250 HRS" o "S/R" si no se registró.
  static String textoHorometro(double? horometro) {
    if (horometro == null) return 'S/R';
    final v = horometro % 1 == 0 ? horometro.toInt().toString() : horometro.toString();
    return '$v HRS';
  }

  /// Título de la sección de actividades:
  /// Si la atención fue en campo -> 'ACTIVIDADES REALIZADAS'.
  /// En cualquier otro caso -> 'ACTIVIDADES A REALIZAR'.
  static String tituloSeccionActividades(TicketEntity ticket) {
    if (ticket.lugarAtencion == LugarAtencion.campo) {
      return 'ACTIVIDADES REALIZADAS';
    }
    return 'ACTIVIDADES A REALIZAR';
  }

  /// Texto del campo ACTIVIDAD en la cabecera del informe:
  /// Para Contador, Cosechadora y Bomba de transferencia:
  /// - Si es mantenimiento interno -> 'MANTENIMIENTO'.
  /// - De lo contrario (reparación o reclamo de garantía) -> 'REPARACIÓN'.
  /// Para Caracol u otros equipos -> 'MANTENIMIENTO'.
  static String textoActividadCabecera(TicketEntity ticket) {
    if (ticket.esMantenimientoInterno ||
        ticket.tipoRequerimiento == TipoRequerimiento.mantenimientoInterno) {
      return 'MANTENIMIENTO';
    }
    if (ticket.equipo.esTipoCosechadora || ticket.equipo == TipoEquipo.Contador) {
      return 'REPARACIÓN';
    }
    return 'MANTENIMIENTO';
  }

  /// Texto del campo GARANTÍA en la cabecera:
  /// Aplica a Contador, Cosechadora y Bomba de transferencia cuando es garantía.
  /// Si no es garantía (o es otro equipo) retorna null y no se muestra en el PDF.
  static String? textoGarantiaCabecera(TicketEntity ticket) {
    final aplica = ticket.equipo.esTipoCosechadora || ticket.equipo == TipoEquipo.Contador;
    if (!aplica) return null;

    if (ticket.tipoRequerimiento == TipoRequerimiento.reclamoGarantia ||
        ticket.esGarantia == true) {
      return 'GARANTÍA';
    }
    return null;
  }

  static const String _notaDaniosOcultos =
      'NOTA: Al desarmar los componentes (motor, carcasa, etc.) podrían aparecer daños ocultos no '
      'detectables en la inspección visual inicial; el cliente acepta esta posibilidad, la cual podría '
      'afectar el alcance y el monto del presupuesto.';

  static Future<Uint8List> generarPdf({
    required TicketEntity ticket,
    required List<ActividadEvaluacionSeleccionada> actividadesSeleccionadas,
    required String nombreTecnico,
  }) async {
    final pdf = pw.Document();

    // Cargar Logo institucional
    pw.MemoryImage? logoImage;
    try {
      final logoBytes = await rootBundle.load('assets/images/logo.png');
      logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (_) {}

    // Cargar todas las imágenes de evidencias por actividad
    final Map<int, List<pw.MemoryImage>> mapaFotos = {};
    for (int i = 0; i < actividadesSeleccionadas.length; i++) {
      final act = actividadesSeleccionadas[i];
      final fotosCargadas = <pw.MemoryImage>[];
      for (final xfile in act.fotos) {
        try {
          final b = await xfile.readAsBytes();
          fotosCargadas.add(pw.MemoryImage(b));
        } catch (_) {}
      }
      mapaFotos[i] = fotosCargadas;
    }

    final fechaStr = _fechaEspanol(DateTime.now());
    final esTipoCosechadora = ticket.equipo.esTipoCosechadora;

    // =========================================================================
    // 📄 PÁGINA 1: CABECERA Y PRIMEROS HALLAZGOS
    // =========================================================================
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (logoImage != null)
                  pw.Image(logoImage, width: 140)
                else
                  pw.Text('AQUASPOT', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18, color: PdfColors.blue800)),
                pw.Text(
                  'REVISIÓN TÉCNICA #${ticket.id}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16, color: PdfColors.blue800),
                ),
              ],
            ),
            pw.Divider(thickness: 1.5, color: PdfColors.blue800),
            pw.SizedBox(height: 8),
          ],
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
          ),
        ),
        build: (context) => [
          // Metadatos de Cabecera
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Column(
              children: [
                _buildFilaDato('FECHA:', fechaStr),
                _buildFilaDato('INGRESO:', ticket.id),
                _buildFilaDato('CLIENTE:', ticket.clienteId.isNotEmpty ? ticket.clienteId : 'NO REGISTRADO'),
                _buildFilaDato('ACTIVIDAD:', textoActividadCabecera(ticket)),
                if (textoGarantiaCabecera(ticket) != null)
                  _buildFilaDato('GARANTÍA:', textoGarantiaCabecera(ticket)!),
                _buildFilaDato('EQUIPO:', ticket.equipo.nombreMayusculas),
                _buildFilaDato('MARCA:', ticket.marca.isNotEmpty ? ticket.marca : 'IOSA'),
                _buildFilaDato('N° SERIE:', ticket.numeroSerie ?? 'S/N'),
                if (esTipoCosechadora) _buildFilaDato('HORÓMETRO:', textoHorometro(ticket.horometro)),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Título de HALLAZGOS
          pw.Text(
            'HALLAZGOS',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14, color: PdfColors.blue900),
          ),
          pw.SizedBox(height: 10),

          // Lista de Hallazgos con fotos
          ...actividadesSeleccionadas.asMap().entries.map((entry) {
            final idx = entry.key;
            final actSel = entry.value;
            final fotos = mapaFotos[idx] ?? [];

            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 16),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '${idx + 1}. ${actSel.observacion.isNotEmpty ? actSel.observacion : actSel.actividad.nombre}',
                    style: const pw.TextStyle(fontSize: 11, lineSpacing: 2),
                  ),
                  if (fotos.isNotEmpty) ...[
                    pw.SizedBox(height: 8),
                    pw.Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: fotos.map((foto) {
                        return pw.Container(
                          width: 220,
                          height: 150,
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: PdfColors.grey300),
                            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                          ),
                          // FIX: BoxFit.cover recortaba la foto para llenar el
                          // recuadro de 220x150. BoxFit.contain la muestra
                          // completa, escalada para entrar entera (puede
                          // quedar mas chica o con espacio a los lados, pero
                          // nunca cortada) y centrada en el recuadro.
                          child: pw.Center(
                            child: pw.ClipRRect(
                              horizontalRadius: 4,
                              verticalRadius: 4,
                              child: pw.Image(foto, fit: pw.BoxFit.contain),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            );
          }),

          pw.SizedBox(height: 16),
          pw.Divider(thickness: 1, color: PdfColors.grey400),
          pw.SizedBox(height: 8),

          // Sección ACTIVIDADES A REALIZAR / ACTIVIDADES REALIZADAS
          pw.Text(
            tituloSeccionActividades(ticket),
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14, color: PdfColors.blue900),
          ),
          pw.SizedBox(height: 10),

          ...actividadesSeleccionadas.asMap().entries.map((entry) {
            final idx = entry.key;
            final actSel = entry.value;
            // Cosechadora / Contador: sin propuesta comercial → repuestos Taller / Bodega.
            final textoIncluye = actSel.textoIncluye(
                sinPropuestaComercial: FlujoReportesAutomaticosService.sinPropuestaComercial(ticket));
            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '${idx + 1}  ${actSel.actividad.nombre.toUpperCase()}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
                  ),
                  if (textoIncluye.isNotEmpty)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 2, left: 16),
                      child: pw.Text(
                        textoIncluye,
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
                      ),
                    ),
                ],
              ),
            );
          }),

          pw.SizedBox(height: 20),

          // Nota de daños ocultos (Cosechadora y Bomba de transferencia no la llevan)
          if (!esTipoCosechadora) ...[
            pw.Text(_notaDaniosOcultos, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
            pw.SizedBox(height: 20),
          ],

          // Firma de Cierre
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Cordialmente,', style: const pw.TextStyle(fontSize: 11)),
              pw.SizedBox(height: 4),
              pw.Text(
                _conPrefijoIng(nombreTecnico.isNotEmpty ? nombreTecnico : 'Técnico de Servicio'),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
              ),
              pw.Text('AQUASPOT', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11, color: PdfColors.blue800)),
            ],
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildFilaDato(String label, String valor) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 100,
            child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.grey700)),
          ),
          pw.Expanded(
            child: pw.Text(valor, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.black)),
          ),
        ],
      ),
    );
  }
}
