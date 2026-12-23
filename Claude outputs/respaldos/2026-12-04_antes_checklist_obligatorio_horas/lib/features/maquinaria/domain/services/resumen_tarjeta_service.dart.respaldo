// lib/features/maquinaria/domain/services/resumen_tarjeta_service.dart
//
// Resumen de la tarjeta de una sección del checklist: cuántos ítems hay, cuántos
// están respondidos, cuántos son hallazgos y qué obligatorios faltan (blueprint
// 1a, sección 3). Servicio puro Dart.

import 'package:equatable/equatable.dart';

import '../entities/definicion_item.dart';
import '../entities/estado_item.dart';
import '../entities/respuesta_item.dart';
import '../entities/seccion_checklist.dart';
import 'checklist_maquinaria_service.dart';

/// Una tarjeta está completa cuando no le falta ningún obligatorio.
enum EstadoTarjeta { pendiente, completa }

class ResumenTarjeta extends Equatable {
  final SeccionChecklist seccion;
  final int total;
  final int respondidos;
  final int hallazgos;
  final List<String> obligatoriosFaltantes;
  final EstadoTarjeta estado;

  const ResumenTarjeta({
    required this.seccion,
    required this.total,
    required this.respondidos,
    required this.hallazgos,
    required this.obligatoriosFaltantes,
    required this.estado,
  });

  @override
  List<Object?> get props => [seccion, total, respondidos, hallazgos, obligatoriosFaltantes, estado];
}

class ResumenTarjetaService {
  /// Cuenta solo los ítems de la sección: las respuestas de otros ítems se ignoran.
  static ResumenTarjeta calcular(SeccionAplicable s, Map<String, RespuestaItem> r) {
    var respondidos = 0;
    var hallazgos = 0;
    final faltantes = <String>[];
    for (final item in s.items) {
      final respuesta = r[item.id];
      final estado = respuesta?.estado;
      if (estado != null) {
        respondidos++;
        if (estado.esHallazgo) hallazgos++;
      }
      if (item.obligatorio && _falta(item, respuesta)) {
        faltantes.add(item.nombre);
      }
    }
    return ResumenTarjeta(
      seccion: s.seccion,
      total: s.items.length,
      respondidos: respondidos,
      hallazgos: hallazgos,
      obligatoriosFaltantes: faltantes,
      estado: faltantes.isEmpty ? EstadoTarjeta.completa : EstadoTarjeta.pendiente,
    );
  }

  /// Un obligatorio falta sin estado o, si pide cantidad, sin cantidad.
  static bool _falta(DefinicionItem item, RespuestaItem? respuesta) {
    if (respuesta == null || respuesta.estado == null) return true;
    return item.conCantidad && respuesta.cantidad == null;
  }
}
