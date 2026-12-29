// lib/core/services/interruptores_app.dart

/// Funciones nuevas que se encienden cuando su parte del servidor ya está
/// publicada (nacen apagadas), y [copiaLocal].
class InterruptoresApp {
  const InterruptoresApp._();

  /// Acta de recepción generada por la Function `generarActaRecepcion`.
  /// Apagado: la app genera y sube el PDF, como siempre.
  /// Para encenderlo: publicar primero las Functions y luego cambiar
  /// `defaultValue` a true (o compilar con --dart-define=ACTA_EN_SERVIDOR=true).
  static const bool actaEnServidor = bool.fromEnvironment('ACTA_EN_SERVIDOR', defaultValue: false);

  /// Copia local de los datos en el navegador (CopiaLocalService). Apagarla
  /// deja la app como antes: todo se descarga en cada apertura.
  static const bool copiaLocal = bool.fromEnvironment('COPIA_LOCAL', defaultValue: true);
}
