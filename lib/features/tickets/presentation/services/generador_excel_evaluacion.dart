// lib/features/tickets/presentation/services/generador_excel_evaluacion.dart
import 'dart:typed_data';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;

import '../../../../features/asistencia_sitio/domain/entities/asistencia_sitio_evaluacion_entity.dart';
import '../../../../features/asistencia_sitio/domain/services/calculo_asistencia_sitio_service.dart';
import '../../../../features/catalogo/domain/entities/item_catalogo_entity.dart';
import '../../../../features/catalogo/domain/services/costo_repuesto_service.dart';
import '../../domain/entities/actividad_evaluacion_seleccionada.dart';
import '../../domain/entities/evaluacion_tecnica_entity.dart';
import '../../domain/entities/repuesto_registrado_entity.dart';
import '../../domain/entities/ticket_entity.dart';
import '../../domain/services/flujo_reportes_automaticos_service.dart';
import '../../domain/services/proforma_costos_evaluacion_service.dart';

class GeneradorExcelEvaluacion {
  /// Genera el libro Excel de evaluación.
  /// Si el equipo es Cosechadora o Contador, crea 3 hojas: PROFORMA, MATERIAL y ACTIVIDADES.
  /// Si es Caracol u otro, mantiene las 2 hojas originales: MATERIAL y ACTIVIDADES.
  static Uint8List generarExcel({
    required TicketEntity ticket,
    required List<ActividadEvaluacionSeleccionada> actividadesSeleccionadas,
    AsistenciaSitioEvaluacion? asistenciaSitio,
  }) {
    final aplicaProforma = CostoRepuestoService.aplicaParaEquipo(ticket.equipo.name);
    final xlsio.Workbook workbook = xlsio.Workbook(aplicaProforma ? 3 : 2);
    final sinPropuesta = FlujoReportesAutomaticosService.sinPropuestaComercial(ticket);

    int idxMaterial = 0;
    int idxActividades = 1;

    if (aplicaProforma) {
      final sheetProforma = workbook.worksheets[0];
      final resumen = ProformaCostosEvaluacionService.calcularDesdeSeleccion(
        actividades: actividadesSeleccionadas,
        asistenciaSitio: asistenciaSitio,
      );
      _escribirHojaProforma(sheetProforma, resumen);
      idxMaterial = 1;
      idxActividades = 2;
    }

    final sheetMaterial = workbook.worksheets[idxMaterial];
    _escribirHojaMaterialDesdeSeleccion(
      sheetMaterial,
      ticket,
      actividadesSeleccionadas,
      sinPropuesta,
      asistenciaSitio,
    );

    final sheetActividades = workbook.worksheets[idxActividades];
    _escribirHojaActividadesDesdeSeleccion(
      sheetActividades,
      actividadesSeleccionadas,
      sinPropuesta,
    );

    final List<int> bytes = workbook.saveAsStream();
    workbook.dispose();
    return Uint8List.fromList(bytes);
  }

  /// Permite generar el Excel directamente desde una EvaluacionTecnicaEntity guardada
  /// (usado en GenerarCotizacionPage por Comercial).
  static Uint8List generarExcelDesdeEvaluacion({
    required TicketEntity ticket,
    required EvaluacionTecnicaEntity evaluacion,
    List<RepuestoRegistradoEntity>? repuestosTallerOverride,
    double? totalHorasHombreOverride,
  }) {
    final aplicaProforma = CostoRepuestoService.aplicaParaEquipo(ticket.equipo.name);
    final xlsio.Workbook workbook = xlsio.Workbook(aplicaProforma ? 3 : 2);
    final sinPropuesta = FlujoReportesAutomaticosService.sinPropuestaComercial(ticket);

    int idxMaterial = 0;
    int idxActividades = 1;

    if (aplicaProforma) {
      final sheetProforma = workbook.worksheets[0];
      final resumen = ProformaCostosEvaluacionService.calcularDesdeEvaluacion(
        evaluacion: evaluacion,
        repuestosTallerOverride: repuestosTallerOverride,
        totalHorasHombreOverride: totalHorasHombreOverride,
      );
      _escribirHojaProforma(sheetProforma, resumen);
      idxMaterial = 1;
      idxActividades = 2;
    }

    final sheetMaterial = workbook.worksheets[idxMaterial];
    _escribirHojaMaterialDesdeEvaluacion(
      sheetMaterial,
      ticket,
      evaluacion,
      repuestosTallerOverride,
      totalHorasHombreOverride,
      sinPropuesta,
    );

    final sheetActividades = workbook.worksheets[idxActividades];
    _escribirHojaActividadesDesdeEvaluacion(sheetActividades, evaluacion, sinPropuesta);

    final List<int> bytes = workbook.saveAsStream();
    workbook.dispose();
    return Uint8List.fromList(bytes);
  }

  // ===========================================================================
  // 📄 HOJA 0: PROFORMA (10 Columnas)
  // ===========================================================================
  static void _escribirHojaProforma(
    xlsio.Worksheet sheetProforma,
    ResumenProformaCostos resumen,
  ) {
    sheetProforma.name = 'PROFORMA';

    // Encabezados fila 2 (A2:J2)
    sheetProforma.getRangeByName('A2').setText('PUNTO');
    sheetProforma.getRangeByName('B2').setText('CODIGO');
    sheetProforma.getRangeByName('C2').setText('DESCRIPCION');
    sheetProforma.getRangeByName('D2').setText('UNIDAD');
    sheetProforma.getRangeByName('E2').setText('CANTIDAD');
    sheetProforma.getRangeByName('F2').setText('COSTO U');
    sheetProforma.getRangeByName('G2').setText('COSTO TOTAL');
    sheetProforma.getRangeByName('H2').setText('PVP U');
    sheetProforma.getRangeByName('I2').setText('PVP TOTAL');
    sheetProforma.getRangeByName('J2').setText('COMENTARIO');

    sheetProforma.getRangeByName('A2:J2').cellStyle.bold = true;

    int r = 3;
    for (final f in resumen.filas) {
      if (f.punto != null) {
        sheetProforma.getRangeByName('A$r').setNumber(f.punto!.toDouble());
      }
      if (f.codigo.isNotEmpty) {
        sheetProforma.getRangeByName('B$r').setText(f.codigo);
      }
      if (f.descripcion.isNotEmpty) {
        sheetProforma.getRangeByName('C$r').setText(f.descripcion);
      }
      if (f.unidad.isNotEmpty) {
        sheetProforma.getRangeByName('D$r').setText(f.unidad);
      }
      if (f.cantidad != null) {
        sheetProforma.getRangeByName('E$r').setNumber(f.cantidad!);
      }
      if (f.costoUnitario != null) {
        sheetProforma.getRangeByName('F$r').setNumber(f.costoUnitario!);
      }
      if (f.costoTotal != null) {
        sheetProforma.getRangeByName('G$r').setNumber(f.costoTotal!);
      }
      if (f.pvpUnitario != null) {
        sheetProforma.getRangeByName('H$r').setNumber(f.pvpUnitario!);
      }
      if (f.pvpTotal != null) {
        sheetProforma.getRangeByName('I$r').setNumber(f.pvpTotal!);
      }
      if (f.comentario.isNotEmpty) {
        sheetProforma.getRangeByName('J$r').setText(f.comentario);
      }

      if (f.tipo == TipoFilaProforma.cabeceraActividad ||
          f.tipo == TipoFilaProforma.manoObraActividad ||
          f.tipo == TipoFilaProforma.subtotalAsistenciaSitio) {
        sheetProforma.getRangeByName('A$r:J$r').cellStyle.bold = true;
      }

      r++;
    }

    // Bloque de resumen al pie
    sheetProforma.getRangeByName('A$r').setText('Total :');
    sheetProforma.getRangeByName('A$r').cellStyle.bold = true;
    sheetProforma.getRangeByName('G$r').setNumber(resumen.totalCosto);
    sheetProforma.getRangeByName('G$r').cellStyle.bold = true;
    sheetProforma.getRangeByName('I$r').setNumber(resumen.totalPvp);
    sheetProforma.getRangeByName('I$r').cellStyle.bold = true;

    final int rOperativo = r + 3;
    sheetProforma.getRangeByName('G$rOperativo').setText('Total Operativo');
    sheetProforma.getRangeByName('G$rOperativo').cellStyle.bold = true;
    sheetProforma.getRangeByName('I$rOperativo').setNumber(resumen.totalOperativo);
    sheetProforma.getRangeByName('I$rOperativo').cellStyle.bold = true;

    final int rRecomendado = r + 5;
    sheetProforma.getRangeByName('G$rRecomendado').setText('Total Recomendado');
    sheetProforma.getRangeByName('G$rRecomendado').cellStyle.bold = true;
    sheetProforma.getRangeByName('I$rRecomendado').setNumber(resumen.totalRecomendado);
    sheetProforma.getRangeByName('I$rRecomendado').cellStyle.bold = true;

    final int rGeneral = r + 7;
    sheetProforma.getRangeByName('G$rGeneral').setText('Total General');
    sheetProforma.getRangeByName('G$rGeneral').cellStyle.bold = true;
    sheetProforma.getRangeByName('I$rGeneral').setNumber(resumen.totalGeneral);
    sheetProforma.getRangeByName('I$rGeneral').cellStyle.bold = true;

    final int rCostoTot = r + 9;
    sheetProforma.getRangeByName('H$rCostoTot').setText('COSTO TOTAL');
    sheetProforma.getRangeByName('H$rCostoTot').cellStyle.bold = true;
    sheetProforma.getRangeByName('I$rCostoTot').setNumber(resumen.totalCosto);
    sheetProforma.getRangeByName('I$rCostoTot').cellStyle.bold = true;

    final int rUtilidad = r + 10;
    sheetProforma.getRangeByName('H$rUtilidad').setText('UTILIDAD');
    sheetProforma.getRangeByName('H$rUtilidad').cellStyle.bold = true;
    sheetProforma.getRangeByName('I$rUtilidad').setNumber(resumen.utilidad);
    sheetProforma.getRangeByName('I$rUtilidad').cellStyle.bold = true;

    final int rPct = r + 11;
    sheetProforma.getRangeByName('H$rPct').setText('% GANANCIA');
    sheetProforma.getRangeByName('H$rPct').cellStyle.bold = true;
    final pctTexto = '${(resumen.porcentajeGanancia * 100).toStringAsFixed(1)}%';
    sheetProforma.getRangeByName('I$rPct').setText(pctTexto);
    sheetProforma.getRangeByName('I$rPct').cellStyle.bold = true;

    for (int col = 1; col <= 10; col++) {
      sheetProforma.autoFitColumn(col);
    }
  }

  // ===========================================================================
  // 📄 HOJA MATERIAL
  // ===========================================================================
  static void _escribirHojaMaterialDesdeSeleccion(
    xlsio.Worksheet sheetMaterial,
    TicketEntity ticket,
    List<ActividadEvaluacionSeleccionada> actividadesSeleccionadas,
    bool sinPropuesta,
    AsistenciaSitioEvaluacion? asistenciaSitio,
  ) {
    final Map<String, ItemCatalogoEntity> mapaInternos = {};
    for (final actSel in actividadesSeleccionadas) {
      for (final it in actSel.itemsInternos) {
        if (it.cantidad <= 0) continue;
        final cod = it.codigo.trim().toUpperCase();
        final key = cod.isNotEmpty ? cod : it.descripcion.trim().toUpperCase();
        if (mapaInternos.containsKey(key)) {
          final anterior = mapaInternos[key]!;
          mapaInternos[key] = anterior.copyWith(cantidad: anterior.cantidad + it.cantidad);
        } else {
          mapaInternos[key] = it;
        }
      }
    }

    final Map<String, ItemCatalogoEntity> mapaComerciales = {};
    double totalHorasHombre = 0.0;
    for (final actSel in actividadesSeleccionadas) {
      totalHorasHombre += CalculoAsistenciaSitioService.horasHombreConTecnicos(actSel.horasHombre, asistenciaSitio);
      for (final it in actSel.itemsComerciales) {
        if (it.cantidad <= 0) continue;
        final cod = it.codigo.trim().toUpperCase();
        final key = cod.isNotEmpty ? cod : it.descripcion.trim().toUpperCase();
        if (mapaComerciales.containsKey(key)) {
          final anterior = mapaComerciales[key]!;
          mapaComerciales[key] = anterior.copyWith(cantidad: anterior.cantidad + it.cantidad);
        } else {
          mapaComerciales[key] = it;
        }
      }
    }

    _escribirContenidoHojaMaterial(
      sheetMaterial,
      ticket,
      mapaInternos,
      mapaComerciales,
      totalHorasHombre,
      sinPropuesta,
    );
  }

  static void _escribirHojaMaterialDesdeEvaluacion(
    xlsio.Worksheet sheetMaterial,
    TicketEntity ticket,
    EvaluacionTecnicaEntity evaluacion,
    List<RepuestoRegistradoEntity>? repuestosTallerOverride,
    double? totalHorasHombreOverride,
    bool sinPropuesta,
  ) {
    final Map<String, ItemCatalogoEntity> mapaInternos = {};
    final repuestosTaller = repuestosTallerOverride ?? evaluacion.repuestosTaller;

    for (final r in repuestosTaller) {
      if (r.cantidad <= 0) continue;
      final cod = r.codigo.trim().toUpperCase();
      final key = cod.isNotEmpty ? cod : r.descripcion.trim().toUpperCase();
      final item = ItemCatalogoEntity(
        codigo: r.codigo,
        descripcion: r.descripcion,
        unidad: r.unidad,
        cantidad: r.cantidad,
        costoUnitario: r.costoUnitario,
        factorPvp: r.factorPvp,
        pvpUnitario: r.pvpUnitario,
      );
      if (mapaInternos.containsKey(key)) {
        final anterior = mapaInternos[key]!;
        mapaInternos[key] = anterior.copyWith(cantidad: anterior.cantidad + item.cantidad);
      } else {
        mapaInternos[key] = item;
      }
    }

    final Map<String, ItemCatalogoEntity> mapaComerciales = {};
    for (final r in evaluacion.repuestosComercial) {
      if (r.cantidad <= 0) continue;
      final cod = r.codigo.trim().toUpperCase();
      final key = cod.isNotEmpty ? cod : r.descripcion.trim().toUpperCase();
      final item = ItemCatalogoEntity(
        codigo: r.codigo,
        descripcion: r.descripcion,
        unidad: r.unidad,
        cantidad: r.cantidad,
        costoUnitario: r.costoUnitario,
        factorPvp: r.factorPvp,
        pvpUnitario: r.pvpUnitario,
      );
      if (mapaComerciales.containsKey(key)) {
        final anterior = mapaComerciales[key]!;
        mapaComerciales[key] = anterior.copyWith(cantidad: anterior.cantidad + item.cantidad);
      } else {
        mapaComerciales[key] = item;
      }
    }

    final totalHoras = totalHorasHombreOverride ?? evaluacion.totalHorasHombre ?? 0.0;

    _escribirContenidoHojaMaterial(
      sheetMaterial,
      ticket,
      mapaInternos,
      mapaComerciales,
      totalHoras,
      sinPropuesta,
    );
  }

  static void _escribirContenidoHojaMaterial(
    xlsio.Worksheet sheetMaterial,
    TicketEntity ticket,
    Map<String, ItemCatalogoEntity> mapaInternos,
    Map<String, ItemCatalogoEntity> mapaComerciales,
    double totalHorasHombre,
    bool sinPropuesta,
  ) {
    sheetMaterial.name = 'MATERIAL';

    // Estilos Base
    sheetMaterial.getRangeByName('A1:M1').cellStyle.bold = true;
    sheetMaterial.getRangeByName('A1:M1').cellStyle.fontSize = 14;

    // Encabezado principal
    sheetMaterial.getRangeByName('C1').setText('SOLICITUD DE MATERIALES');
    sheetMaterial.getRangeByName('C1').cellStyle.bold = true;

    // Metadatos del ticket
    sheetMaterial.getRangeByName('A2').setText('REVISIÓN TÉCNICA:');
    sheetMaterial.getRangeByName('B2').setText(ticket.id);
    sheetMaterial.getRangeByName('D2').setText('FECHA:');
    final fecha = DateTime.now();
    sheetMaterial.getRangeByName('E2').setText(
      '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year}',
    );

    sheetMaterial.getRangeByName('A3').setText('SERIE:');
    sheetMaterial.getRangeByName('B3').setText(ticket.numeroSerie ?? 'S/N');
    sheetMaterial.getRangeByName('D3').setText('EQUIPO:');
    sheetMaterial.getRangeByName('E3').setText(ticket.equipo.name.toUpperCase());

    sheetMaterial.getRangeByName('A4').setText('PROYECTO:');
    sheetMaterial.getRangeByName('B4').setText(
      ticket.campamento.isNotEmpty ? ticket.campamento : ticket.clienteId,
    );
    sheetMaterial.getRangeByName('D4').setText('CARGO:');
    sheetMaterial.getRangeByName('E4').setText('CONSUMO SERVICIOS DE MANTENIMIENTO TALLER');

    sheetMaterial.getRangeByName('A5').setText('CENTRO DE COSTO:');
    sheetMaterial.getRangeByName('B5').setText('REPARACIÓN CLIENTE');
    sheetMaterial.getRangeByName('D5').setText('CONSUMO/TRANSFERENCIA:');
    sheetMaterial.getRangeByName('E5').setText('CONSUMO');

    sheetMaterial.getRangeByName('A6').setText('PARTES Y REPUESTOS REQUERIDOS');
    sheetMaterial.getRangeByName('A6').cellStyle.bold = true;

    // Encabezados de Tabla de Materiales Internos (Taller/Bodega)
    sheetMaterial.getRangeByName('A7').setText('ITEM');
    sheetMaterial.getRangeByName('B7').setText('CODIGO SISTEMA');
    sheetMaterial.getRangeByName('C7').setText('DESCRIPCION ITEM');
    sheetMaterial.getRangeByName('F7').setText('UN/MED.');
    sheetMaterial.getRangeByName('G7').setText('CANTIDAD');
    sheetMaterial.getRangeByName('A7:G7').cellStyle.bold = true;
    sheetMaterial.getRangeByName('G8').setText('Requerido');
    sheetMaterial.getRangeByName('H8').setText('Entregado');
    sheetMaterial.getRangeByName('G8:H8').cellStyle.bold = true;

    // Encabezados de Tabla Comercial (Cols J-M)
    if (!sinPropuesta) {
      sheetMaterial.getRangeByName('J8').setText('PROPUESTA COMERCIAL');
      sheetMaterial.getRangeByName('J8:M8').cellStyle.bold = true;
      sheetMaterial.getRangeByName('J7').setText('CODIGO');
      sheetMaterial.getRangeByName('K7').setText('DESCRIPCION');
      sheetMaterial.getRangeByName('L7').setText('UNIDAD');
      sheetMaterial.getRangeByName('M7').setText('CANTIDAD');
      sheetMaterial.getRangeByName('J7:M7').cellStyle.bold = true;
    }

    // Llenar tabla de Materiales Internos
    int rowInternos = 9;
    int itemNum = 1;
    for (final it in mapaInternos.values) {
      sheetMaterial.getRangeByName('A$rowInternos').setNumber(itemNum.toDouble());
      sheetMaterial.getRangeByName('B$rowInternos').setText(it.codigo);
      sheetMaterial.getRangeByName('C$rowInternos').setText(it.descripcion);
      sheetMaterial.getRangeByName('F$rowInternos').setText(it.unidad);
      sheetMaterial.getRangeByName('G$rowInternos').setNumber(it.cantidad);
      itemNum++;
      rowInternos++;
    }

    // Llenar tabla Comercial
    int rowComercial = 9;
    for (final it in sinPropuesta ? const <ItemCatalogoEntity>[] : mapaComerciales.values) {
      sheetMaterial.getRangeByName('J$rowComercial').setText(it.codigo);
      sheetMaterial.getRangeByName('K$rowComercial').setText(it.descripcion);
      sheetMaterial.getRangeByName('L$rowComercial').setText(it.unidad);
      sheetMaterial.getRangeByName('M$rowComercial').setNumber(it.cantidad);
      rowComercial++;
    }

    // Fila final de Mano de Obra en la propuesta comercial
    if (!sinPropuesta) {
      sheetMaterial.getRangeByName('K$rowComercial').setText('MANO DE OBRA');
      sheetMaterial.getRangeByName('K$rowComercial').cellStyle.bold = true;
      sheetMaterial.getRangeByName('L$rowComercial').setText('HH');
      sheetMaterial.getRangeByName('M$rowComercial').setNumber(totalHorasHombre);
      sheetMaterial.getRangeByName('M$rowComercial').cellStyle.bold = true;
    }

    // Firmas al pie
    final int rowFirmas = (rowInternos > rowComercial ? rowInternos : rowComercial) + 3;
    sheetMaterial.getRangeByName('B$rowFirmas').setText('ENTREGUE CONFORME\nBODEGA');
    sheetMaterial.getRangeByName('F$rowFirmas').setText('RECIBI CONFORME');
    sheetMaterial.getRangeByName('B${rowFirmas + 1}').setText('NOMBRE:');
    sheetMaterial.getRangeByName('F${rowFirmas + 1}').setText('NOMBRE:');

    // Auto-ajuste de columnas principales
    sheetMaterial.autoFitColumn(1);
    sheetMaterial.autoFitColumn(2);
    sheetMaterial.autoFitColumn(3);
    sheetMaterial.autoFitColumn(6);
    sheetMaterial.autoFitColumn(7);
    sheetMaterial.autoFitColumn(10);
    sheetMaterial.autoFitColumn(11);
  }

  // ===========================================================================
  // 📄 HOJA ACTIVIDADES
  // ===========================================================================
  static void _escribirHojaActividadesDesdeSeleccion(
    xlsio.Worksheet sheetActividades,
    List<ActividadEvaluacionSeleccionada> actividadesSeleccionadas,
    bool sinPropuesta,
  ) {
    sheetActividades.name = 'ACTIVIDADES';

    sheetActividades.getRangeByName('A1').setText('ITEM');
    sheetActividades.getRangeByName('B1').setText('DESCRIPCIÓN');
    sheetActividades.getRangeByName('A1:B1').cellStyle.bold = true;

    int rowAct = 2;
    int numAct = 1;
    for (final actSel in actividadesSeleccionadas) {
      sheetActividades.getRangeByName('A$rowAct').setNumber(numAct.toDouble());
      sheetActividades.getRangeByName('B$rowAct').setText(actSel.actividad.nombre);
      sheetActividades.getRangeByName('A$rowAct:B$rowAct').cellStyle.bold = true;
      rowAct++;

      final textoIncluye = actSel.textoIncluye(sinPropuestaComercial: sinPropuesta);
      if (textoIncluye.isNotEmpty) {
        sheetActividades.getRangeByName('B$rowAct').setText(textoIncluye);
        sheetActividades.getRangeByName('B$rowAct').cellStyle.italic = true;
        rowAct++;
      }
      numAct++;
    }

    sheetActividades.autoFitColumn(1);
    sheetActividades.autoFitColumn(2);
  }

  static void _escribirHojaActividadesDesdeEvaluacion(
    xlsio.Worksheet sheetActividades,
    EvaluacionTecnicaEntity evaluacion,
    bool sinPropuesta,
  ) {
    sheetActividades.name = 'ACTIVIDADES';

    sheetActividades.getRangeByName('A1').setText('ITEM');
    sheetActividades.getRangeByName('B1').setText('DESCRIPCIÓN');
    sheetActividades.getRangeByName('A1:B1').cellStyle.bold = true;

    int rowAct = 2;
    int numAct = 1;
    for (final act in evaluacion.actividades) {
      sheetActividades.getRangeByName('A$rowAct').setNumber(numAct.toDouble());
      sheetActividades.getRangeByName('B$rowAct').setText(act.nombre);
      sheetActividades.getRangeByName('A$rowAct:B$rowAct').cellStyle.bold = true;
      rowAct++;

      final textoIncluye = act.incluye ?? '';
      if (textoIncluye.isNotEmpty) {
        sheetActividades.getRangeByName('B$rowAct').setText(textoIncluye);
        sheetActividades.getRangeByName('B$rowAct').cellStyle.italic = true;
        rowAct++;
      }
      numAct++;
    }

    sheetActividades.autoFitColumn(1);
    sheetActividades.autoFitColumn(2);
  }
}
