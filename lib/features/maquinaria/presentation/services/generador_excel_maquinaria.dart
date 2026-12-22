// lib/features/maquinaria/presentation/services/generador_excel_maquinaria.dart
//
// Excel del reporte de maquinaria (blueprint 4b, sección 1): un libro con las hojas
// Resumen y Detalle, encabezados en la fila 1 y una fila por cada fila de la tabla.
// Solo presentación: convierte las tablas del dominio en bytes xlsx.

import 'dart:typed_data';

import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tabla_reporte.dart';

class GeneradorExcelMaquinaria {
  /// Libro xlsx con las hojas Resumen y Detalle; devuelve sus bytes.
  static Uint8List generar(TablaReporte resumen, TablaReporte detalle) {
    final libro = xlsio.Workbook(2);
    try {
      _llenarHoja(libro.worksheets[0], 'Resumen', resumen);
      _llenarHoja(libro.worksheets[1], 'Detalle', detalle);
      return Uint8List.fromList(libro.saveAsStream());
    } finally {
      libro.dispose();
    }
  }

  /// Encabezados en negrita con fondo gris claro; texto con setText, números con
  /// setNumber y nulos vacíos. Congela la fila 1 y ajusta el ancho de las columnas.
  static void _llenarHoja(xlsio.Worksheet hoja, String nombre, TablaReporte tabla) {
    hoja.name = nombre;
    for (var c = 0; c < tabla.encabezados.length; c++) {
      final encabezado = hoja.getRangeByIndex(1, c + 1);
      encabezado.setText(tabla.encabezados[c]);
      encabezado.cellStyle.bold = true;
      encabezado.cellStyle.backColor = '#D9D9D9';
    }
    var columnas = tabla.encabezados.length;
    for (var f = 0; f < tabla.filas.length; f++) {
      final fila = tabla.filas[f];
      if (fila.length > columnas) columnas = fila.length;
      for (var c = 0; c < fila.length; c++) {
        final valor = fila[c];
        if (valor == null) continue;
        final celda = hoja.getRangeByIndex(f + 2, c + 1);
        if (valor is num) {
          celda.setNumber(valor.toDouble());
        } else {
          celda.setText(valor.toString());
        }
      }
    }
    for (var c = 1; c <= columnas; c++) {
      hoja.autoFitColumn(c);
    }
    hoja.getRangeByIndex(2, 1).freezePanes();
  }
}
