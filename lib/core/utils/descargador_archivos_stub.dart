// lib/core/utils/descargador_archivos_stub.dart
//
// Versión para Android/iOS: sin descarga directa (haría falta una librería para guardar en
// la galería o compartir). Devuelve false y la pantalla lo avisa.

import 'dart:typed_data';

bool get soportaDescarga => false;

Future<bool> descargarArchivo({
  required Uint8List bytes,
  required String nombre,
  String? tipoContenido,
}) async =>
    false;
