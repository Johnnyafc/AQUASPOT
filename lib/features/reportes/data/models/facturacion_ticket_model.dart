// lib/features/reportes/data/models/facturacion_ticket_model.dart
import '../../domain/entities/facturacion_ticket_entity.dart';
import '../../domain/entities/reporte_semanal_entity.dart';

class FacturacionTicketModel extends FacturacionTicketEntity {
  const FacturacionTicketModel({
    required super.ticketId,
    super.proformaExiste = false,
    super.ovNumeros = const [],
    super.ovFecha,
    super.ovSubtotal,
    super.facturaNumero,
    super.facturaFecha,
    super.facturaSubtotal,
    super.estado = EstadoFacturacion.sinProforma,
  });

  factory FacturacionTicketModel.fromFirestore(String id, Map<dynamic, dynamic>? json) {
    if (json == null) {
      return FacturacionTicketModel(ticketId: id);
    }

    // proforma.existe
    bool proformaExiste = false;
    final proformaRaw = json['proforma'];
    if (proformaRaw is Map && proformaRaw['existe'] == true) {
      proformaExiste = true;
    }

    // ov_subtotal, factura_subtotal
    final ovSubtotal = _toDouble(json['ov_subtotal']);
    final facturaSubtotal = _toDouble(json['factura_subtotal']);

    // estado
    final estadoRaw = json['estado']?.toString();
    final estado = EstadoFacturacion.desdeTexto(estadoRaw);

    // ovs (lista: numero, fecha 'YYYY-MM-DD' -> ovNumeros, ovFecha = la más antigua)
    final ovNumeros = <String>[];
    DateTime? ovFecha;
    final ovsRaw = json['ovs'];
    if (ovsRaw is List) {
      for (final item in ovsRaw) {
        if (item is Map) {
          final num = item['numero']?.toString();
          if (num != null && num.isNotEmpty) {
            ovNumeros.add(num);
          }
          final f = _toDateTime(item['fecha']);
          if (f != null) {
            if (ovFecha == null || f.isBefore(ovFecha)) {
              ovFecha = f;
            }
          }
        }
      }
    }

    // factura (numero, fecha)
    String? facturaNumero;
    DateTime? facturaFecha;
    final facturaRaw = json['factura'];
    if (facturaRaw is Map) {
      final num = facturaRaw['numero']?.toString();
      if (num != null && num.isNotEmpty) {
        facturaNumero = num;
      }
      facturaFecha = _toDateTime(facturaRaw['fecha']);
    }

    return FacturacionTicketModel(
      ticketId: id,
      proformaExiste: proformaExiste,
      ovNumeros: ovNumeros,
      ovFecha: ovFecha,
      ovSubtotal: ovSubtotal,
      facturaNumero: facturaNumero,
      facturaFecha: facturaFecha,
      facturaSubtotal: facturaSubtotal,
      estado: estado,
    );
  }

  static double? _toDouble(dynamic val) {
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val);
    return null;
  }

  static DateTime? _toDateTime(dynamic val) {
    if (val == null) return null;
    if (val is String) return DateTime.tryParse(val);
    // Para soporte de Timestamp de Cloud Firestore sin importar el paquete aquí si viniera ya convertido
    try {
      final dynamic dyn = val;
      if (dyn.toDate is Function) {
        return dyn.toDate() as DateTime;
      }
    } catch (_) {}
    return null;
  }
}
