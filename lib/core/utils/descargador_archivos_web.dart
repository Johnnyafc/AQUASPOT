// lib/core/utils/descargador_archivos_web.dart
//
// Versión Web: arma un Blob con los bytes, crea un enlace temporal con el atributo
// `download` y lo pulsa; el navegador lo guarda en Descargas. Solo `package:web`.

import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

bool get soportaDescarga => true;

Future<bool> descargarArchivo({
  required Uint8List bytes,
  required String nombre,
  String? tipoContenido,
}) async {
  try {
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: tipoContenido ?? 'application/octet-stream'),
    );
    final url = web.URL.createObjectURL(blob);
    final enlace = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = nombre;
    web.document.body?.append(enlace);
    enlace.click();
    enlace.remove();
    // Se libera un poco después: algunos navegadores aún están leyendo el Blob al pulsar.
    Timer(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
    return true;
  } catch (_) {
    return false;
  }
}
