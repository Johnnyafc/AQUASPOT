// test/features/catalogo/item_costos_serializacion_test.dart

import 'package:aquaspot_postventa/core/enum/segmento_operativo.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/services/calculo_asistencia_sitio_service.dart';
import 'package:aquaspot_postventa/features/catalogo/data/models/item_catalogo_model.dart';
import 'package:aquaspot_postventa/features/catalogo/domain/services/costo_repuesto_service.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/repuesto_registrado_model.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/flujo_reportes_automaticos_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/visibilidad_segmento_service.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/services/generador_pdf_evaluacion.dart';
import 'package:flutter_test/flutter_test.dart';

TicketEntity _crearTicketPrueba({
  required TipoEquipo equipo,
  LugarAtencion lugarAtencion = LugarAtencion.taller,
  TipoRequerimiento tipoRequerimiento = TipoRequerimiento.reparacion,
  bool? esGarantia,
}) {
  return TicketEntity(
    id: 'TICK-TEST-01',
    estadoActual: EstadoTicket.creado,
    sede: Sede.DURAN,
    clienteId: 'CLI-01',
    campamento: 'Campamento 1',
    nombreContacto: 'Contacto Test',
    emailContacto: 'test@test.com',
    telefonoContacto: '0999999999',
    equipoDetalle: 'Detalle',
    accesoriosRecibidos: const {},
    equipo: equipo,
    fallaReportada: 'Falla test',
    numeroSerie: 'SN-TEST',
    historialEventos: const [],
    tipoRequerimiento: tipoRequerimiento,
    lugarAtencion: lugarAtencion,
    esRegistroCompleto: true,
    esGarantia: esGarantia,
  );
}

void main() {
  group('Serialización y Modelos de Costos de Repuestos', () {
    test('ItemCatalogoModel serializa y deserializa con costoUnitario, factorPvp y pvpUnitario', () {
      final mapaOriginal = <String, dynamic>{
        'codigo': 'REP-001',
        'descripcion': 'Bomba de agua',
        'unidad': 'UNIDAD',
        'cantidad': 2.0,
        'costoUnitario': 7.49,
        'factorPvp': 0.5,
        'pvpUnitario': 14.98,
      };

      final modelo = ItemCatalogoModel.fromMap(mapaOriginal);

      expect(modelo.codigo, 'REP-001');
      expect(modelo.descripcion, 'Bomba de agua');
      expect(modelo.unidad, 'UNIDAD');
      expect(modelo.cantidad, 2.0);
      expect(modelo.costoUnitario, 7.49);
      expect(modelo.factorPvp, 0.5);
      expect(modelo.pvpUnitario, 14.98);

      final toMap = modelo.toMap();
      expect(toMap['codigo'], 'REP-001');
      expect(toMap['costoUnitario'], 7.49);
      expect(toMap['factorPvp'], 0.5);
      expect(toMap['pvpUnitario'], 14.98);
    });

    test('ItemCatalogoModel mantiene retrocompatibilidad con mapas antiguos sin costos', () {
      final mapaAntiguo = <String, dynamic>{
        'codigo': 'OLD-123',
        'descripcion': 'Repuesto antiguo',
        'unidad': 'JUEGO',
        'cantidad': 1.0,
      };

      final modelo = ItemCatalogoModel.fromMap(mapaAntiguo);

      expect(modelo.codigo, 'OLD-123');
      expect(modelo.costoUnitario, isNull);
      expect(modelo.factorPvp, 0.5); // Factor por defecto
      expect(modelo.pvpUnitario, isNull);

      final toMap = modelo.toMap();
      expect(toMap.containsKey('costoUnitario'), isFalse);
      expect(toMap.containsKey('pvpUnitario'), isFalse);
      expect(toMap.containsKey('factorPvp'), isFalse);
    });

    test('RepuestoRegistradoModel serializa, deserializa y calcula costoTotal y pvpTotal', () {
      final mapaRepuesto = <String, dynamic>{
        'codigo': 'R-01',
        'descripcion': 'Filtro de aire',
        'unidad': 'UNIDAD',
        'cantidad': 3.0,
        'costoUnitario': 10.0,
        'factorPvp': 0.5,
        'pvpUnitario': 20.0,
      };

      final modelo = RepuestoRegistradoModel.fromMap(mapaRepuesto);

      expect(modelo.codigo, 'R-01');
      expect(modelo.cantidad, 3.0);
      expect(modelo.costoUnitario, 10.0);
      expect(modelo.factorPvp, 0.5);
      expect(modelo.pvpUnitario, 20.0);

      // Getters calculados
      expect(modelo.costoTotal, 30.0);
      expect(modelo.pvpTotal, 60.0);

      final toMap = modelo.toMap();
      expect(toMap['costoUnitario'], 10.0);
      expect(toMap['pvpUnitario'], 20.0);
      expect(toMap['factorPvp'], 0.5);
    });

    test('RepuestoRegistradoModel retorna null en totales si no tiene costo o pvp', () {
      final modeloSinPrecios = const RepuestoRegistradoModel(
        codigo: 'R-SIN',
        descripcion: 'Tornillo',
        cantidad: 5.0,
      );

      expect(modeloSinPrecios.costoTotal, isNull);
      expect(modeloSinPrecios.pvpTotal, isNull);
      expect(modeloSinPrecios.factorPvp, 0.5);
    });

    test('GeneradorPdfEvaluacion.textoHorometro formatea valores correctamente', () {
      expect(GeneradorPdfEvaluacion.textoHorometro(null), 'S/R');
      expect(GeneradorPdfEvaluacion.textoHorometro(1250.5), '1250.5 HRS');
      expect(GeneradorPdfEvaluacion.textoHorometro(1200.0), '1200 HRS');
    });

    test('GeneradorPdfEvaluacion.tituloSeccionActividades diferencia campo de taller', () {
      final ticketCampo = _crearTicketPrueba(
        equipo: TipoEquipo.Cosechadora,
        lugarAtencion: LugarAtencion.campo,
      );
      final ticketTaller = _crearTicketPrueba(
        equipo: TipoEquipo.Cosechadora,
        lugarAtencion: LugarAtencion.taller,
      );

      expect(GeneradorPdfEvaluacion.tituloSeccionActividades(ticketCampo), 'ACTIVIDADES REALIZADAS');
      expect(GeneradorPdfEvaluacion.tituloSeccionActividades(ticketTaller), 'ACTIVIDADES A REALIZAR');
    });

    test('GeneradorPdfEvaluacion.textoActividadCabecera clasifica según equipo y tipo de requerimiento', () {
      final mantInterno = _crearTicketPrueba(
        equipo: TipoEquipo.Cosechadora,
        tipoRequerimiento: TipoRequerimiento.mantenimientoInterno,
      );
      final repCosechadora = _crearTicketPrueba(
        equipo: TipoEquipo.Cosechadora,
        tipoRequerimiento: TipoRequerimiento.reparacion,
      );
      final repBomba = _crearTicketPrueba(
        equipo: TipoEquipo.BombaTransferencia,
        tipoRequerimiento: TipoRequerimiento.reparacion,
      );
      final repContador = _crearTicketPrueba(
        equipo: TipoEquipo.Contador,
        tipoRequerimiento: TipoRequerimiento.reparacion,
      );
      final repCaracol = _crearTicketPrueba(
        equipo: TipoEquipo.Caracol,
        tipoRequerimiento: TipoRequerimiento.reparacion,
      );

      expect(GeneradorPdfEvaluacion.textoActividadCabecera(mantInterno), 'MANTENIMIENTO');
      expect(GeneradorPdfEvaluacion.textoActividadCabecera(repCosechadora), 'REPARACIÓN');
      expect(GeneradorPdfEvaluacion.textoActividadCabecera(repBomba), 'REPARACIÓN');
      expect(GeneradorPdfEvaluacion.textoActividadCabecera(repContador), 'REPARACIÓN');
      expect(GeneradorPdfEvaluacion.textoActividadCabecera(repCaracol), 'MANTENIMIENTO');
    });

    test('GeneradorPdfEvaluacion.textoGarantiaCabecera retorna GARANTÍA solo cuando aplica', () {
      final garCosechadora = _crearTicketPrueba(
        equipo: TipoEquipo.Cosechadora,
        tipoRequerimiento: TipoRequerimiento.reclamoGarantia,
      );
      final garBomba = _crearTicketPrueba(
        equipo: TipoEquipo.BombaTransferencia,
        tipoRequerimiento: TipoRequerimiento.reclamoGarantia,
      );
      final garContador = _crearTicketPrueba(
        equipo: TipoEquipo.Contador,
        tipoRequerimiento: TipoRequerimiento.reclamoGarantia,
      );
      final repCosechadora = _crearTicketPrueba(
        equipo: TipoEquipo.Cosechadora,
        tipoRequerimiento: TipoRequerimiento.reparacion,
      );
      final garCaracol = _crearTicketPrueba(
        equipo: TipoEquipo.Caracol,
        tipoRequerimiento: TipoRequerimiento.reclamoGarantia,
      );

      expect(GeneradorPdfEvaluacion.textoGarantiaCabecera(garCosechadora), 'GARANTÍA');
      expect(GeneradorPdfEvaluacion.textoGarantiaCabecera(garBomba), 'GARANTÍA');
      expect(GeneradorPdfEvaluacion.textoGarantiaCabecera(garContador), 'GARANTÍA');
      expect(GeneradorPdfEvaluacion.textoGarantiaCabecera(repCosechadora), isNull);
      expect(GeneradorPdfEvaluacion.textoGarantiaCabecera(garCaracol), isNull);
    });

    test('TipoEquipo.BombaTransferencia se comporta idéntico a Cosechadora en servicios', () {
      expect(TipoEquipo.BombaTransferencia.nombreMayusculas, 'BOMBA DE TRANSFERENCIA');
      expect(TipoEquipo.BombaTransferencia.nombreLegible, 'Bomba de transferencia');
      expect(TipoEquipo.BombaTransferencia.esTipoCosechadora, isTrue);

      // Flujo de reportes automáticos
      expect(FlujoReportesAutomaticosService.equipoPlanMaestro(TipoEquipo.BombaTransferencia), 'cosechadora');
      expect(FlujoReportesAutomaticosService.equiposReparacion.contains(TipoEquipo.BombaTransferencia), isTrue);

      // Costos y Proforma
      expect(CostoRepuestoService.aplicaParaEquipo('BombaTransferencia'), isTrue);
      expect(CostoRepuestoService.aplicaParaEquipo('bomba de transferencia'), isTrue);
      expect(CostoRepuestoService.aplicaParaEquipo('bomba_transferencia'), isTrue);

      // Asistencia en Sitio
      final ticketBombaCampo = _crearTicketPrueba(
        equipo: TipoEquipo.BombaTransferencia,
        lugarAtencion: LugarAtencion.campo,
      );
      expect(CalculoAsistenciaSitioService.aplicaParaTicket(ticketBombaCampo), isTrue);
      expect(CalculoAsistenciaSitioService.equipoCatalogoAsistencia(TipoEquipo.BombaTransferencia), 'Cosechadora');

      // Visibilidad y Segmentos
      expect(VisibilidadSegmentoService.segmentosDe(ticketBombaCampo), {SegmentoOperativo.cosechadora});
      expect(VisibilidadSegmentoService.equiposDe(SegmentoOperativo.cosechadora), contains(TipoEquipo.BombaTransferencia));

      // Parsing robusto
      expect(TipoEquipoExtension.fromString('bomba_transferencia'), TipoEquipo.BombaTransferencia);
      expect(TipoEquipoExtension.fromString('BOMBA DE TRANSFERENCIA'), TipoEquipo.BombaTransferencia);
      expect(TipoEquipoExtension.fromString('bombaTransferencia'), TipoEquipo.BombaTransferencia);
    });
  });
}
