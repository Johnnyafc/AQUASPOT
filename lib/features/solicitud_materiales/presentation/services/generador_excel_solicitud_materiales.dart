// lib/features/solicitud_materiales/presentation/services/generador_excel_solicitud_materiales.dart
//
// 📊 Excel del formato oficial SOLICITUD DE MATERIALES armado a mano (sin
// ticket). Mismo diseño que el de Despacho de Bodega: título azul, encabezado,
// tabla "Partes y repuestos requeridos" y firmas. "Entregado" queda vacío para
// llenarlo a mano. Solo da formato: las reglas están en el servicio de dominio.

import 'dart:typed_data';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import '../../domain/entities/solicitud_materiales.dart';
import '../../domain/services/solicitud_materiales_service.dart';

class GeneradorExcelSolicitudMateriales {
  static Uint8List generar(SolicitudMateriales solicitud) {
    final libro = xlsio.Workbook(1);
    final hoja = libro.worksheets[0];
    hoja.name = 'SOLICITUD';
    final enc = solicitud.encabezado;

    // Título
    hoja.getRangeByName('C1:H1').merge();
    final titulo = hoja.getRangeByName('C1');
    titulo.setText('SOLICITUD DE MATERIALES');
    titulo.cellStyle.bold = true;
    titulo.cellStyle.fontSize = 14;
    titulo.cellStyle.hAlign = xlsio.HAlignType.center;
    titulo.cellStyle.vAlign = xlsio.VAlignType.center;
    titulo.cellStyle.backColor = '#005A9C';
    titulo.cellStyle.fontColor = '#FFFFFF';

    // Encabezado: etiqueta en A/D, valor combinado en B:C / E:H
    void dato(int fila, String etiquetaIzq, String valorIzq, String etiquetaDer, String valorDer) {
      void par(String celdaEtiqueta, String etiqueta, String rango, String celdaValor, String valor) {
        hoja.getRangeByName(celdaEtiqueta).setText(etiqueta);
        hoja.getRangeByName(celdaEtiqueta).cellStyle.bold = true;
        if (rango.isNotEmpty) hoja.getRangeByName(rango).merge();
        if (valor.trim().isNotEmpty) hoja.getRangeByName(celdaValor).setText(valor.trim());
      }

      par('A$fila', etiquetaIzq, 'B$fila:C$fila', 'B$fila', valorIzq);
      par('D$fila', etiquetaDer, 'E$fila:H$fila', 'E$fila', valorDer);
    }

    dato(2, 'REVISIÓN TÉCNICA:', enc.revisionTecnica, 'FECHA:', SolicitudMaterialesService.formatearFecha(solicitud.fecha));
    dato(3, 'CENTRO DE COSTO:', enc.centroCosto, 'EQUIPO:', enc.equipo);
    dato(4, 'PROYECTO:', enc.proyecto, 'CARGO:', enc.cargo);
    dato(5, 'SERIE:', enc.serie, 'CONSUMO/TRANSFERENCIA:', enc.consumoTransferencia);

    // Sección de repuestos
    hoja.getRangeByName('A6:H6').merge();
    final seccion = hoja.getRangeByName('A6');
    seccion.setText('PARTES Y REPUESTOS REQUERIDOS');
    seccion.cellStyle.bold = true;
    seccion.cellStyle.fontSize = 11;
    seccion.cellStyle.hAlign = xlsio.HAlignType.center;
    seccion.cellStyle.backColor = '#E0E0E0';

    // Cabeceras de la tabla
    hoja.getRangeByName('A7:A8').merge();
    hoja.getRangeByName('A7').setText('ITEM');
    hoja.getRangeByName('B7:B8').merge();
    hoja.getRangeByName('B7').setText('CODIGO SISTEMA');
    hoja.getRangeByName('C7:E8').merge();
    hoja.getRangeByName('C7').setText('DESCRIPCION ITEM');
    hoja.getRangeByName('F7:F8').merge();
    hoja.getRangeByName('F7').setText('UN/MED.');
    hoja.getRangeByName('G7:H7').merge();
    hoja.getRangeByName('G7').setText('CANTIDAD');
    hoja.getRangeByName('G8').setText('Requerido');
    hoja.getRangeByName('H8').setText('Entregado');
    final cabecera = hoja.getRangeByName('A7:H8');
    cabecera.cellStyle.bold = true;
    cabecera.cellStyle.backColor = '#CFD8DC';
    cabecera.cellStyle.hAlign = xlsio.HAlignType.center;
    cabecera.cellStyle.vAlign = xlsio.VAlignType.center;

    // Repuestos
    var fila = 9;
    var numero = 1;
    for (final l in solicitud.lineas) {
      hoja.getRangeByIndex(fila, 1).setNumber(numero.toDouble());
      hoja.getRangeByIndex(fila, 1).cellStyle.hAlign = xlsio.HAlignType.center;

      final codigo = hoja.getRangeByIndex(fila, 2);
      codigo.setText(l.esSinCodigo ? 'SIN CÓDIGO' : l.codigo);
      codigo.cellStyle.hAlign = xlsio.HAlignType.center;
      if (l.esSinCodigo) {
        codigo.cellStyle.bold = true;
        codigo.cellStyle.fontColor = '#E65100';
      }

      hoja.getRangeByName('C$fila:E$fila').merge();
      hoja.getRangeByIndex(fila, 3).setText(l.descripcion);
      hoja.getRangeByIndex(fila, 3).cellStyle.hAlign = xlsio.HAlignType.left;

      hoja.getRangeByIndex(fila, 6).setText(l.unidad.toUpperCase());
      hoja.getRangeByIndex(fila, 6).cellStyle.hAlign = xlsio.HAlignType.center;

      hoja.getRangeByIndex(fila, 7).setNumber(l.cantidad);
      hoja.getRangeByIndex(fila, 7).cellStyle.hAlign = xlsio.HAlignType.right;
      // Col H (Entregado): vacía, se llena a mano.

      numero++;
      fila++;
    }

    // Firmas
    fila++;
    final filaFirmas = fila;
    hoja.getRangeByName('B$filaFirmas:D$filaFirmas').merge();
    hoja.getRangeByName('B$filaFirmas').setText('ENTREGUÉ CONFORME\nBODEGA');
    hoja.getRangeByName('B$filaFirmas').cellStyle.bold = true;
    hoja.getRangeByName('B$filaFirmas').cellStyle.hAlign = xlsio.HAlignType.center;
    hoja.getRangeByName('F$filaFirmas:H$filaFirmas').merge();
    hoja.getRangeByName('F$filaFirmas').setText('RECIBÍ CONFORME\nTÉCNICO / RESPONSABLE');
    hoja.getRangeByName('F$filaFirmas').cellStyle.bold = true;
    hoja.getRangeByName('F$filaFirmas').cellStyle.hAlign = xlsio.HAlignType.center;

    final filaNombres = filaFirmas + 1;
    hoja.getRangeByName('B$filaNombres:D$filaNombres').merge();
    hoja.getRangeByName('B$filaNombres').setText('NOMBRE: ___________________________');
    hoja.getRangeByName('F$filaNombres:H$filaNombres').merge();
    hoja.getRangeByName('F$filaNombres').setText('NOMBRE: ___________________________');

    final filaRaya = filaNombres + 1;
    hoja.getRangeByName('B$filaRaya:D$filaRaya').merge();
    hoja.getRangeByName('B$filaRaya').setText('FIRMA: ___________________________');
    hoja.getRangeByName('F$filaRaya:H$filaRaya').merge();
    hoja.getRangeByName('F$filaRaya').setText('FIRMA: ___________________________');

    for (var c = 1; c <= 8; c++) {
      hoja.autoFitColumn(c);
    }

    final bytes = libro.saveAsStream();
    libro.dispose();
    return Uint8List.fromList(bytes);
  }
}
