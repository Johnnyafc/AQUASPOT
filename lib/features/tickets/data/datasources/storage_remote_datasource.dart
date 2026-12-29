import 'dart:io';

import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

abstract class StorageRemoteDataSource {
  /// Sube un archivo físico al servidor y retorna la URL de descarga.
  Future<String> subirEvidencia(XFile file, String ticketId);

  /// Sube bytes a `tickets/{ticketId}/{carpeta}/` y retorna la URL de descarga.
  /// [alAvanzar] recibe el avance (0 a 1); si devuelve false, se cancela.
  Future<String> subirBytes({
    required Uint8List bytes,
    required String nombre,
    String? tipoContenido,
    required String ticketId,
    required String carpeta,
    bool Function(double avance)? alAvanzar,
  });
}