// test/features/reportes/facturacion_ticket_model_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/reportes/data/models/facturacion_ticket_model.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/reporte_semanal_entity.dart';

void main() {
  group('FacturacionTicketModel', () {
    group('fromFirestore', () {
      test('fromFirestore: completo', () {
        // Arrange
        final json = <String, dynamic>{
          'proforma': {'existe': true},
          'ov_subtotal': 250.0,
          'factura_subtotal': 250.0,
          'estado': 'facturado',
          'ovs': [
            {'numero': 'OV-001', 'fecha': '2026-11-06'},
          ],
          'factura': {
            'numero': 'FAC-001',
            'fecha': '2026-11-09',
          },
        };

        // Act
        final modelo = FacturacionTicketModel.fromFirestore('REQ-00095', json);

        // Assert
        expect(modelo.ticketId, equals('REQ-00095'));
        expect(modelo.proformaExiste, isTrue);
        expect(modelo.ovSubtotal, closeTo(250.0, 0.0001));
        expect(modelo.facturaSubtotal, closeTo(250.0, 0.0001));
        expect(modelo.ovFecha, equals(DateTime(2026, 11, 6)));
        expect(modelo.facturaFecha, equals(DateTime(2026, 11, 9)));
        expect(modelo.ovNumeros, equals(['OV-001']));
        expect(modelo.facturaNumero, equals('FAC-001'));
        expect(modelo.estado, equals(EstadoFacturacion.facturado));
      });

      test('fromFirestore: ausentes', () {
        // Arrange
        final json = <String, dynamic>{};

        // Act
        final modelo = FacturacionTicketModel.fromFirestore('REQ-00095', json);

        // Assert
        expect(modelo.ticketId, equals('REQ-00095'));
        expect(modelo.proformaExiste, isFalse);
        expect(modelo.ovSubtotal, isNull);
        expect(modelo.facturaSubtotal, isNull);
        expect(modelo.ovFecha, isNull);
        expect(modelo.facturaFecha, isNull);
        expect(modelo.facturaNumero, isNull);
        expect(modelo.ovNumeros, isEmpty);
        expect(modelo.estado, equals(EstadoFacturacion.sinProforma));
      });

      test('fromFirestore: estado desconocido / int', () {
        // Arrange
        final json = <String, dynamic>{
          'estado': 'x',
          'ov_subtotal': 250,
        };

        // Act
        final modelo = FacturacionTicketModel.fromFirestore('REQ-00095', json);

        // Assert
        expect(modelo.estado, equals(EstadoFacturacion.sinProforma));
        expect(modelo.ovSubtotal, closeTo(250.0, 0.0001));
      });
    });
  });
}
