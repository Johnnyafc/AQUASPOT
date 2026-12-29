// test/features/solicitud_materiales/generador_excel_solicitud_materiales_test.dart
//
// El Excel de la solicitud de materiales: es un .xlsx válido con el título, la
// fecha, el encabezado escrito, los repuestos (los sin código marcados) y las
// firmas.

import 'dart:convert';

import 'package:aquaspot_postventa/features/solicitud_materiales/domain/entities/solicitud_materiales.dart';
import 'package:aquaspot_postventa/features/solicitud_materiales/presentation/services/generador_excel_solicitud_materiales.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

/// Todo el texto del libro (textos compartidos + hoja).
String textoDelLibro(List<int> bytes) {
  final zip = ZipDecoder().decodeBytes(bytes);
  final b = StringBuffer();
  for (final f in zip.files) {
    if (f.isFile && (f.name.contains('sharedStrings') || f.name.contains('worksheets/sheet1'))) {
      b.write(utf8.decode(f.content as List<int>));
    }
  }
  return b.toString();
}

void main() {
  final solicitud = SolicitudMateriales(
    encabezado: const EncabezadoSolicitud(
      revisionTecnica: 'RT-77',
      centroCosto: 'TALLER',
      equipo: 'COSECHADORA',
      serie: 'AQ8',
    ),
    fecha: DateTime(2026, 12, 3, 14, 5),
    lineas: const [
      LineaSolicitud(codigo: 'FIL-001', descripcion: 'FILTRO HIDRAULICO', unidad: 'UNIDAD', cantidad: 2, stockDisponible: 5),
      LineaSolicitud(codigo: '', descripcion: 'MANGUERA 2 PULG', unidad: 'MTR', cantidad: 3.5),
    ],
  );

  test('genera un xlsx con el encabezado, la fecha del día y los repuestos', () {
    final bytes = GeneradorExcelSolicitudMateriales.generar(solicitud);
    expect(bytes.length, greaterThan(1000));
    expect(bytes.sublist(0, 2), [0x50, 0x4B]); // "PK": un zip, como todo .xlsx

    final t = textoDelLibro(bytes);
    expect(t, contains('SOLICITUD DE MATERIALES'));
    expect(t, contains('03/12/2026'));
    for (final texto in ['RT-77', 'TALLER', 'COSECHADORA', 'AQ8', 'FIL-001', 'FILTRO HIDRAULICO', 'MANGUERA 2 PULG']) {
      expect(t, contains(texto), reason: texto);
    }
    expect(t, contains('SIN CÓDIGO'));
    expect(t, contains('ENTREGUÉ CONFORME'));
    expect(t, contains('RECIBÍ CONFORME'));
  });

  test('con el encabezado vacío igual genera el archivo (los campos se dejan en blanco)', () {
    final bytes = GeneradorExcelSolicitudMateriales.generar(SolicitudMateriales(
      encabezado: const EncabezadoSolicitud(),
      fecha: DateTime(2026, 12, 3),
      lineas: const [LineaSolicitud(codigo: 'A', descripcion: 'X', cantidad: 1)],
    ));
    final t = textoDelLibro(bytes);
    expect(t, contains('03/12/2026'));
    expect(t, contains('REVISIÓN TÉCNICA'));
  });
}
