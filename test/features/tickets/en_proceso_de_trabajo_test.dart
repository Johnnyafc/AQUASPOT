// test/features/tickets/en_proceso_de_trabajo_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evaluacion_tecnica_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/item_despacho_bodega_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/flujo_reportes_automaticos_service.dart';

void main() {
  group('FlujoReportesAutomaticosService', () {
    group('estaEnProcesoDeTrabajo', () {
      test('estaEnProcesoDeTrabajo: estado procesoTrabajo', () {
        // Arrange
        final t = _ticket(
          equipo: TipoEquipo.Caracol,
          estado: EstadoTicket.procesoTrabajo,
          trabajoIniciado: false,
        );

        // Act
        final resultado = FlujoReportesAutomaticosService.estaEnProcesoDeTrabajo(t);

        // Assert
        expect(resultado, isTrue);
      });

      test('estaEnProcesoDeTrabajo: paralelo por proyecto', () {
        // Arrange
        final ticketCompras = _ticket(
          estado: EstadoTicket.compras,
          codigoProyecto: 'P1',
        );
        final ticketBodega = _ticket(
          estado: EstadoTicket.bodega,
          codigoProyecto: 'P1',
        );

        // Act
        final resCompras = FlujoReportesAutomaticosService.estaEnProcesoDeTrabajo(ticketCompras);
        final resBodega = FlujoReportesAutomaticosService.estaEnProcesoDeTrabajo(ticketBodega);

        // Assert
        expect(resCompras, isTrue);
        expect(resBodega, isTrue);
      });

      test('estaEnProcesoDeTrabajo: compras sin proyecto ni despacho', () {
        // Arrange
        final t = _ticket(
          estado: EstadoTicket.compras,
          codigoProyecto: null,
          itemsDespachoBodega: const [],
        );

        // Act
        final resultado = FlujoReportesAutomaticosService.estaEnProcesoDeTrabajo(t);

        // Assert
        expect(resultado, isFalse);
      });

      test('estaEnProcesoDeTrabajo: despacho temprano', () {
        // Arrange
        final t = _ticket(
          estado: EstadoTicket.bodega,
          codigoProyecto: null,
          itemsDespachoBodega: const [
            ItemDespachoBodegaEntity(
              codigo: 'R1',
              descripcion: 'Repuesto 1',
              unidad: 'UND',
              cantidadSolicitada: 1.0,
              stockDisponibleAlEvaluar: 1.0,
              cantidadDespachada: 1.0,
            ),
          ],
        );

        // Act
        final resultado = FlujoReportesAutomaticosService.estaEnProcesoDeTrabajo(t);

        // Assert
        expect(resultado, isTrue);
      });

      test('estaEnProcesoDeTrabajo: mantenimiento interno evaluado', () {
        // Arrange
        final t = _ticket(
          tipo: TipoRequerimiento.mantenimientoInterno,
          flujo: true,
          estado: EstadoTicket.compras,
          evaluacionTecnica: const EvaluacionTecnicaEntity(
            urlsAdjuntosPdf: [],
          ),
        );

        // Act
        final resultado = FlujoReportesAutomaticosService.estaEnProcesoDeTrabajo(t);

        // Assert
        expect(resultado, isTrue);
      });

      test('estaEnProcesoDeTrabajo: estados terminales', () {
        // Arrange
        final estadosTerminales = [
          EstadoTicket.entrega,
          EstadoTicket.finalizado,
          EstadoTicket.validacionFacturacion,
          EstadoTicket.anulado,
        ];

        // Act & Assert
        for (final estado in estadosTerminales) {
          final t = _ticket(
            estado: estado,
            codigoProyecto: 'P1',
          );
          expect(
            FlujoReportesAutomaticosService.estaEnProcesoDeTrabajo(t),
            isFalse,
          );
        }
      });
    });
  });
}

TicketEntity _ticket({
  TipoEquipo equipo = TipoEquipo.Caracol,
  bool flujo = false,
  TipoRequerimiento tipo = TipoRequerimiento.reparacion,
  EstadoTicket estado = EstadoTicket.creado,
  String? codigoProyecto,
  bool trabajoIniciado = false,
  EvaluacionTecnicaEntity? evaluacionTecnica,
  List<ItemDespachoBodegaEntity> itemsDespachoBodega = const [],
}) {
  return TicketEntity(
    id: 'REQ-1',
    estadoActual: estado,
    sede: Sede.DURAN,
    clienteId: 'c1',
    campamento: 'x',
    nombreContacto: 'x',
    emailContacto: 'x@x.com',
    telefonoContacto: '1',
    equipoDetalle: 'x',
    accesoriosRecibidos: const {},
    equipo: equipo,
    fallaReportada: 'x',
    numeroSerie: 'x',
    historialEventos: const [],
    tipoRequerimiento: tipo,
    lugarAtencion: LugarAtencion.taller,
    esRegistroCompleto: true,
    usaFlujoReportesAutomaticos: flujo,
    codigoProyecto: codigoProyecto,
    trabajoIniciado: trabajoIniciado,
    evaluacionTecnica: evaluacionTecnica,
    itemsDespachoBodega: itemsDespachoBodega,
  );
}
