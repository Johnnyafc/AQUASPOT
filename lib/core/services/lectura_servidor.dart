// lib/core/services/lectura_servidor.dart
//
// Escuchas y lecturas que no aceptan la copia local mientras haya red: stock,
// reservas, técnicos, órdenes. Con la copia activa, `snapshots()` avisa primero
// con lo guardado, que puede ser viejo o solo una parte.

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

const GetOptions soloServidor = GetOptions(source: Source.server);

/// Sin respuesta del servidor en este tiempo se entrega lo guardado, igual que
/// hace Firestore cuando no hay red.
const Duration esperaServidor = Duration(seconds: 10);

/// Descarta los avisos de la copia hasta que responda el servidor.
Stream<T> trasServidor<T>(
  Stream<T> origen, {
  required bool Function(T) esDeCopia,
  bool Function(T)? soloMetadatos,
  Duration espera = esperaServidor,
}) {
  late final StreamController<T> salida;
  StreamSubscription<T>? sub;
  Timer? limite;
  T? guardado;
  var abierto = false;

  void abrir() {
    abierto = true;
    limite?.cancel();
  }

  salida = StreamController<T>(
    onListen: () {
      limite = Timer(espera, () {
        abrir();
        final ultimo = guardado;
        if (ultimo != null) salida.add(ultimo);
      });
      sub = origen.listen(
        (dato) {
          if (abierto) {
            if (soloMetadatos == null || !soloMetadatos(dato)) salida.add(dato);
          } else if (esDeCopia(dato)) {
            guardado = dato;
          } else {
            abrir();
            salida.add(dato);
          }
        },
        onError: salida.addError,
        onDone: salida.close,
      );
    },
    onCancel: () {
      limite?.cancel();
      return sub?.cancel();
    },
  );
  return salida.stream;
}

extension ConsultaDeServidor<T> on Query<T> {
  Stream<QuerySnapshot<T>> snapshotsDeServidor() => trasServidor(
        snapshots(includeMetadataChanges: true),
        esDeCopia: (s) => s.metadata.isFromCache,
        soloMetadatos: (s) => s.docChanges.isEmpty,
      );
}

extension DocumentoDeServidor<T> on DocumentReference<T> {
  Stream<DocumentSnapshot<T>> snapshotsDeServidor() =>
      trasServidor(snapshots(includeMetadataChanges: true), esDeCopia: (s) => s.metadata.isFromCache);
}
