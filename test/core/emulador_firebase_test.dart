import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/services/emulador_firebase.dart';

void main() {
  const reales = FirebaseOptions(
    apiKey: 'x',
    appId: 'x',
    messagingSenderId: 'x',
    projectId: 'proyecto-real',
  );

  test('sin --dart-define el emulador está apagado y se usa el proyecto real', () {
    expect(EmuladorFirebase.activo, isFalse);
    expect(EmuladorFirebase.opciones(reales), same(reales));
  });

  test('con el emulador, el proyecto siempre es uno ficticio (demo-)', () {
    final o = EmuladorFirebase.opciones(reales, usarEmulador: true);
    expect(o.projectId, startsWith('demo-'));
    expect(o.storageBucket, startsWith('demo-'));
  });
}
