// lib/features/tickets/domain/services/codigo_requerimiento_service.dart
//
// 🔢 Código con el que se crea un requerimiento. Cada tipo con numeración
// propia lleva su contador en metadata/contadores:
// - MANTENIMIENTO INTERNO: "OT-00001" (contador ot_count).
// - VENTA DE REPUESTO (desde 2026-11-17): "VENT-00001" (contador vent_count).
// - El resto: "REQ-00001" (contador ticket_count).
// Solo reglas puras; probado en test/codigo_requerimiento_test.dart.

import '../../../../core/enum/ticket_enums.dart';

class CodigoRequerimientoService {
  /// Campo del documento metadata/contadores que lleva la numeración.
  static String campoContador(TipoRequerimiento? tipo) => switch (tipo) {
        TipoRequerimiento.mantenimientoInterno => 'ot_count',
        TipoRequerimiento.ventaRepuesto => 'vent_count',
        _ => 'ticket_count',
      };

  static String prefijo(TipoRequerimiento? tipo) => switch (tipo) {
        TipoRequerimiento.mantenimientoInterno => 'OT',
        TipoRequerimiento.ventaRepuesto => 'VENT',
        _ => 'REQ',
      };

  /// Código del requerimiento número [numero] (5 dígitos): OT-00001 / VENT-00001 / REQ-00001.
  static String codigo(TipoRequerimiento? tipo, int numero) => '${prefijo(tipo)}-${numero.toString().padLeft(5, '0')}';
}
