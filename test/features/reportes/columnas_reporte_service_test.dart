// test/features/reportes/columnas_reporte_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/reporte_semanal_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/services/columnas_reporte_service.dart';

void main() {
  group('ColumnasReporteService', () {
    group('catálogos', () {
      test('catálogos: detalle y pendientes', () {
        // Arrange
        String nombreCliente(String id) => 'Cliente $id';

        // Act
        final detalle = ColumnasReporteService.detalle(nombreCliente);
        final pendientes = ColumnasReporteService.pendientes(nombreCliente);

        // Assert
        expect(
          detalle.map((c) => c.id).toList(),
          equals([
            'codigo',
            'entrada',
            'tipo',
            'equipo',
            'cliente',
            'estadoFacturacion',
            'proforma',
            'ovSubtotal',
            'facturaSubtotal',
            'diferencia',
            'diasOvAFactura',
            'fechaTerminado',
            'fechaGuia',
            'fechaFactura',
            'tiempoFacturacion',
            'guiaAFactura',
            'facturaAGuia',
            'estadoEntrega',
          ]),
        );
        expect(
          pendientes.map((c) => c.id).toList(),
          equals([
            'codigo',
            'entrada',
            'equipo',
            'cliente',
            'estadoActual',
            'ovNumeros',
            'ovFecha',
            'ovSubtotal',
            'diasSinFacturar',
          ]),
        );
      });
    });

    group('detalle', () {
      test('detalle: columnas nuevas', () {
        // Arrange
        final filaCompleta = _fila(
          entrega: const DatosEntrega(
            estado: EstadoEntrega.completo,
            tiempoFacturacionDias: 2,
            tiempoFacturacionEnCurso: false,
            diasGuiaAFactura: 7,
          ),
        );
        final filaEnCurso = _fila(
          entrega: const DatosEntrega(
            estado: EstadoEntrega.sinGuiaNiFactura,
            tiempoFacturacionDias: 6,
            tiempoFacturacionEnCurso: true,
          ),
        );
        final filaNoAplica = _fila(
          entrega: const DatosEntrega(
            estado: EstadoEntrega.noAplica,
          ),
        );

        // Act
        final columnas = ColumnasReporteService.detalle((_) => 'Cliente');
        final ids = columnas.map((c) => c.id).toList();

        // Assert
        expect(
          ids.sublist(ids.length - 7),
          equals([
            'fechaTerminado',
            'fechaGuia',
            'fechaFactura',
            'tiempoFacturacion',
            'guiaAFactura',
            'facturaAGuia',
            'estadoEntrega',
          ]),
        );

        final colEstadoEntrega = columnas.firstWhere((c) => c.id == 'estadoEntrega');
        final colTiempoFacturacion = columnas.firstWhere((c) => c.id == 'tiempoFacturacion');

        expect(colEstadoEntrega.texto(filaCompleta), 'Completo');
        expect(colTiempoFacturacion.texto(filaEnCurso), '6 días · en curso');
        expect(colEstadoEntrega.texto(filaNoAplica), '-');
      });
    });
  });
}

FilaReporteSemanal _fila({required DatosEntrega entrega}) => FilaReporteSemanal(
      ticketId: 'REQ-1',
      equipo: TipoEquipo.Caracol,
      clienteId: 'c1',
      estadoActual: EstadoTicket.entrega,
      entrega: entrega,
    );
