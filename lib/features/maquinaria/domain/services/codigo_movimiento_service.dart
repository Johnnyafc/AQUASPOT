// lib/features/maquinaria/domain/services/codigo_movimiento_service.dart
//
// Código correlativo de un movimiento de maquinaria ('MOV-00001'). Servicio
// puro Dart: sin Flutter ni Firebase.

class CodigoMovimientoService {
  /// 'MOV-' + n con al menos 5 dígitos (relleno con ceros). Más de 5 dígitos no se recorta.
  static String codigo(int n) => 'MOV-${n.toString().padLeft(5, '0')}';

  /// Siguiente número del contador: actual + 1, o 1 si no hay contador (null).
  static int siguiente(int? actual) => (actual ?? 0) + 1;
}
