// lib/core/services/copia_local_navegador.dart
//
// Lo que CopiaLocalService necesita del navegador. En Android `disponible` es
// false y Firestore queda como siempre.
export 'copia_local_navegador_stub.dart'
    if (dart.library.js_interop) 'copia_local_navegador_web.dart';
