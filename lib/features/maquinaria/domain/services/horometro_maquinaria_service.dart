// lib/features/maquinaria/domain/services/horometro_maquinaria_service.dart
//
// Validación del horómetro (o kilometraje) que se captura al salir o retornar
// una máquina: no negativo y no menor al último registrado (blueprint 1a,
// sección 3). Servicio puro Dart.

class HorometroMaquinariaService {
  /// Horas de trabajo entre dos registros a partir de las cuales se pide confirmar (no bloquea).
  static const double umbralHorasViaje = 200;

  /// Horas transcurridas desde el último registro si superan el umbral; si no, null.
  /// Sirve para avisar de un horómetro con un dígito de más o mal digitado.
  static double? horasAConfirmar(double? nuevo, double? ultimo) {
    if (nuevo == null || ultimo == null) return null;
    final horas = nuevo - ultimo;
    return horas > umbralHorasViaje ? horas : null;
  }

  /// null si el horómetro es válido; si no, el mensaje para el usuario.
  static String? validar(double nuevo, double? ultimo) {
    if (nuevo < 0) return 'El horómetro no puede ser negativo.';
    if (ultimo != null && nuevo < ultimo) {
      return 'El horómetro (${_numero(nuevo)}) no puede ser menor al último '
          'registrado (${_numero(ultimo)}).';
    }
    return null;
  }

  /// Mensaje de la confirmación de horas exageradas.
  static String mensajeConfirmar(double horas) =>
      'Este movimiento suma ${_numero(horas)} horas de trabajo desde el último registro '
      '(más de ${_numero(umbralHorasViaje)}). ¿El horómetro está bien digitado?';

  /// Entero sin decimales (2618) o decimal con su punto (2618.5).
  static String _numero(double valor) =>
      valor == valor.truncateToDouble() ? valor.toInt().toString() : valor.toString();
}
