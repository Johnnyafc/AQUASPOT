// lib/core/network/red_dispositivo.dart
//
// `sinRed()`: true solo si el equipo SABE que no tiene red. En Android no hay
// un aviso equivalente y responde false.
export 'red_dispositivo_stub.dart'
    if (dart.library.js_interop) 'red_dispositivo_web.dart';
