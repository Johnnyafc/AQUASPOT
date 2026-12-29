// lib/core/services/emulador_firebase.dart
//
// 🧪 Conexión a los emuladores locales de Firebase (skill probar-app).
// Apagado por defecto: solo se enciende al compilar con
// --dart-define=USAR_EMULADOR=true. Encendido, la app usa el proyecto ficticio
// "demo-aquaspot", así que nunca puede leer ni escribir en la base real.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/semantics.dart';

import '../network/network_info.dart';

class EmuladorFirebase {
  EmuladorFirebase._();

  static const bool activo = bool.fromEnvironment('USAR_EMULADOR');

  static const String _host = 'localhost';

  /// Firebase reserva el prefijo "demo-" para proyectos que no existen en la nube.
  static const FirebaseOptions _opcionesDemo = FirebaseOptions(
    apiKey: 'demo',
    appId: '1:1:web:1',
    messagingSenderId: '1',
    projectId: 'demo-aquaspot',
    storageBucket: 'demo-aquaspot.appspot.com',
  );

  static FirebaseOptions opciones(FirebaseOptions reales, {bool usarEmulador = activo}) =>
      usarEmulador ? _opcionesDemo : reales;

  /// Va justo después de Firebase.initializeApp, antes de cualquier consulta.
  static Future<void> conectar() async {
    if (!activo) return;
    FirebaseFirestore.instance.useFirestoreEmulator(_host, 8080);
    await FirebaseAuth.instance.useAuthEmulator(_host, 9099);
    await FirebaseStorage.instance.useStorageEmulator(_host, 9199);
    // Publica botones y campos para que el navegador de pruebas los encuentre.
    SemanticsBinding.instance.ensureSemantics();
  }

  /// La consulta ordenada por id, del último al primero. En el emulador va sin
  /// ordenar (no lo admite): quien la use ordena en memoria.
  static Query<T> porIdDescendente<T>(Query<T> query) =>
      activo ? query : query.orderBy(FieldPath.documentId, descending: true);

  /// Documentos por id, del último al primero. El emulador rechaza ese orden
  /// ("does not support descending key scans"), así que ahí se ordena en memoria.
  static Future<List<QueryDocumentSnapshot<T>>> docsPorIdDescendente<T>(Query<T> query) async {
    if (!activo) {
      return (await porIdDescendente(query).get()).docs;
    }
    return (await query.get()).docs.toList()..sort((a, b) => b.id.compareTo(a.id));
  }
}

/// El navegador de pruebas no tiene salida a internet y la app la exige para
/// guardar: con el emulador siempre hay "conexión".
class RedEmulador implements NetworkInfo {
  const RedEmulador();

  @override
  Future<bool> get isConnected async => true;
}
