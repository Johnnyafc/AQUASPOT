// lib/core/utils/descargador_archivos.dart
//
// 💾 Descarga un archivo (foto, video) al dispositivo del usuario. Import condicional:
// en Web crea el archivo en el navegador y lo manda a la carpeta de descargas; en nativo
// (Android/iOS) no hay descarga directa sin una librería extra y devuelve false.
//
// `soportaDescarga` indica si la plataforma puede descargar: la pantalla lo usa para
// mostrar el botón o avisar.
export 'descargador_archivos_stub.dart'
    if (dart.library.js_interop) 'descargador_archivos_web.dart';
