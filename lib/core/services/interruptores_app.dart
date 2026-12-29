// lib/core/services/interruptores_app.dart

/// Funciones nuevas que se encienden cuando su parte del servidor ya está
/// publicada (nacen apagadas), y [copiaLocal].
class InterruptoresApp {
  const InterruptoresApp._();

  /// Acta de recepción generada por la Function `generarActaRecepcion`.
  /// Encendido desde 2026-12-29, con las Functions ya publicadas. Con
  /// `defaultValue` en false la app vuelve a generar y subir el PDF.
  static const bool actaEnServidor = bool.fromEnvironment('ACTA_EN_SERVIDOR', defaultValue: true);

  /// Informe de Evaluación Técnica y Orden de trabajo generados por la Function
  /// `generarInformeEvaluacion`. Apagado: el teléfono arma y sube el PDF, como
  /// siempre. Antes de encenderlo hay que publicar las Functions; si no, los
  /// informes quedarían "generándose" sin llegar.
  static const bool informeEnServidor = bool.fromEnvironment('INFORME_EN_SERVIDOR', defaultValue: false);

  /// Copia local de los datos en el navegador (CopiaLocalService). Apagarla
  /// deja la app como antes: todo se descarga en cada apertura.
  static const bool copiaLocal = bool.fromEnvironment('COPIA_LOCAL', defaultValue: true);
}
