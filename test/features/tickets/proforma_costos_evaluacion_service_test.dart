// test/features/tickets/proforma_costos_evaluacion_service_test.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/asistencia_sitio_evaluacion_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/sector_asistencia_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/tarifas_asistencia_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/services/calculo_asistencia_sitio_service.dart';
import 'package:aquaspot_postventa/features/catalogo/domain/entities/actividad_catalogo_entity.dart';
import 'package:aquaspot_postventa/features/catalogo/domain/entities/item_catalogo_entity.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/actividad_registrada_model.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/repuesto_registrado_model.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/actividad_evaluacion_seleccionada.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/actividad_registrada_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evaluacion_tecnica_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/repuesto_registrado_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/proforma_costos_evaluacion_service.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/services/generador_excel_evaluacion.dart';

TicketEntity _crearTicketPrueba({required TipoEquipo equipo}) {
  return TicketEntity(
    id: 'TICK-${equipo.name.toUpperCase()}-01',
    estadoActual: EstadoTicket.creado,
    sede: Sede.DURAN,
    clienteId: 'CLI-01',
    campamento: 'Campamento Central',
    nombreContacto: 'Ing. Supervisor',
    emailContacto: 'supervisor@test.com',
    telefonoContacto: '0999999999',
    equipoDetalle: 'Equipo en taller',
    accesoriosRecibidos: const {},
    equipo: equipo,
    fallaReportada: 'Mantenimiento Preventivo',
    numeroSerie: 'SN-00123',
    historialEventos: const [],
    tipoRequerimiento: TipoRequerimiento.reparacion,
    lugarAtencion: LugarAtencion.campo,
    esRegistroCompleto: true,
    usaFlujoReportesAutomaticos: true,
  );
}

void main() {
  group('ProformaCostosEvaluacionService & GeneradorExcelEvaluacion Tests', () {
    test('Cálculo realista de Punto 1 con repuesto y mano de obra', () {
      const itemEje = ItemCatalogoEntity(
        codigo: 'REP-001',
        descripcion: "EJE DE ACERO 1018 DIAMETRO 7''",
        unidad: 'PZA',
        cantidad: 2.0,
        costoUnitario: 7.49,
        factorPvp: 0.5,
        pvpUnitario: 14.98,
      );

      final actSel = ActividadEvaluacionSeleccionada(
        actividad: const ActividadCatalogoEntity(
          id: 'act_1',
          codigo: 'ACT-01',
          nombre: 'CAMBIO DE EJES Y BOCINAS',
          equipo: 'cosechadora',
          esVariable: false,
          horasHombre: 4.0,
        ),
        horasHombre: 4.0,
        observacion: 'Desgaste severo',
        itemsInternos: [itemEje],
      );

      final resumen = ProformaCostosEvaluacionService.calcularDesdeSeleccion(
        actividades: [actSel],
      );

      // Verificamos filas
      expect(resumen.filas.length, 3); // Cabecera, Repuesto, Mano de Obra

      // Fila 1: Cabecera
      final fCabecera = resumen.filas[0];
      expect(fCabecera.tipo, TipoFilaProforma.cabeceraActividad);
      expect(fCabecera.punto, 1);
      expect(fCabecera.codigo, 'CAMBIO DE EJES Y BOCINAS');

      // Fila 2: Repuesto
      final fRep = resumen.filas[1];
      expect(fRep.tipo, TipoFilaProforma.repuestoActividad);
      expect(fRep.codigo, 'REP-001');
      expect(fRep.descripcion, "EJE DE ACERO 1018 DIAMETRO 7''");
      expect(fRep.cantidad, 2.0);
      expect(fRep.costoUnitario, 7.49);
      expect(fRep.costoTotal, 14.98);
      expect(fRep.pvpUnitario, 14.98);
      expect(fRep.pvpTotal, 29.96);

      // Fila 3: Mano de Obra
      final fMo = resumen.filas[2];
      expect(fMo.tipo, TipoFilaProforma.manoObraActividad);
      expect(fMo.punto, 1);
      expect(fMo.descripcion, 'MANO DE OBRA: CAMBIO DE EJES Y BOCINAS');
      expect(fMo.cantidad, 4.0);
      expect(fMo.costoUnitario, 6.25);
      expect(fMo.costoTotal, 25.0);
      expect(fMo.pvpUnitario, 12.50);
      expect(fMo.pvpTotal, 50.0);

      // Resumen financiero
      expect(resumen.totalOperativo, 79.96); // 29.96 + 50.0
      expect(resumen.totalGeneral, 79.96);
      expect(resumen.totalCosto, 39.98); // 14.98 + 25.0
      expect(resumen.utilidad, 39.98); // 79.96 - 39.98
      expect(resumen.porcentajeGanancia, closeTo(0.5, 0.001)); // 39.98 / 79.96
    });

    test('Logística Asistencia en Sitio: 7 rubros + 1 subtotal sin duplicar totalCosto ni totalPvp', () {
      final actSel = ActividadEvaluacionSeleccionada(
        actividad: const ActividadCatalogoEntity(
          id: 'act_2',
          codigo: 'ACT-02',
          nombre: 'REVISION GENERAL',
          equipo: 'cosechadora',
          esVariable: false,
          horasHombre: 2.0,
        ),
        horasHombre: 2.0,
        observacion: 'Inspeccion visual',
        itemsInternos: const [],
      );

      const camaronera = CamaroneraAsistencia(
        id: 'cam_1',
        nombre: 'Camaronera San Vicente',
        kmIdaVuelta: 120.0,
        minutosIdaVuelta: 180.0,
        peajes: 4.0,
        desayunos: 2.0,
        almuerzos: 2.0,
        meriendas: 2.0,
      );

      const sector = SectorAsistencia(
        id: 'sec_1',
        equipo: 'Cosechadora',
        nombre: 'CHURUTE',
        camaroneras: [camaronera],
        comidas: ComidasPorDefecto(desayuno: true, almuerzo: true, merienda: true),
      );

      const tarifas = TarifasAsistencia(
        equipo: 'Cosechadora',
        rubros: {
          RubroAsistencia.horaHombre: TarifaRubro(costo: 6.25, pvp: 12.50, unidad: 'HORA/HOMBRE'),
          RubroAsistencia.desayuno: TarifaRubro(costo: 3.50, pvp: 5.00, unidad: 'UNIDAD'),
          RubroAsistencia.almuerzo: TarifaRubro(costo: 4.50, pvp: 6.00, unidad: 'UNIDAD'),
          RubroAsistencia.merienda: TarifaRubro(costo: 4.50, pvp: 6.00, unidad: 'UNIDAD'),
          RubroAsistencia.peaje: TarifaRubro(costo: 1.00, pvp: 1.00, unidad: 'UNIDAD'),
          RubroAsistencia.vehiculoDia: TarifaRubro(costo: 40.00, pvp: 60.00, unidad: 'DIA'),
          RubroAsistencia.vehiculoKm: TarifaRubro(costo: 0.25, pvp: 0.40, unidad: 'KM'),
        },
      );

      final asistencia = CalculoAsistenciaSitioService.proponerDesdeSeleccion(
        sector: sector,
        camaronera: camaronera,
        tarifas: tarifas,
        numeroTecnicos: 2,
        numeroDias: 1,
      );

      final resumen = ProformaCostosEvaluacionService.calcularDesdeSeleccion(
        actividades: [actSel],
        asistenciaSitio: asistencia,
      );

      final filasAsistencia = resumen.filas.where((f) =>
          f.tipo == TipoFilaProforma.rubroAsistenciaSitio ||
          f.tipo == TipoFilaProforma.subtotalAsistenciaSitio).toList();

      // Debe haber exactamente 7 rubros + 1 subtotal = 8 filas
      expect(filasAsistencia.length, 8);
      expect(filasAsistencia.last.tipo, TipoFilaProforma.subtotalAsistenciaSitio);
      expect(filasAsistencia.last.codigo, 'TOTAL DE ASISTENCIA EN SITIO');
      expect(filasAsistencia.last.descripcion, contains('ASISTENCIA EN SITIO: CAMARONERA SAN VICENTE'));

      // Validamos que el totalCosto es la suma exacta de las 7 filas individuales + MO
      final costoRubros = filasAsistencia
          .where((f) => f.tipo == TipoFilaProforma.rubroAsistenciaSitio)
          .fold<double>(0.0, (acc, f) => acc + (f.costoTotal ?? 0.0));
      final moCosto = 2.0 * 2 * 6.25; // 2 HH de la actividad x 2 técnicos = 25.00
      expect(resumen.totalCosto, closeTo(moCosto + costoRubros, 0.01));

      // El subtotal visual coincide exactamente con la suma de PVP de los 7 rubros
      final pvpRubros = filasAsistencia
          .where((f) => f.tipo == TipoFilaProforma.rubroAsistenciaSitio)
          .fold<double>(0.0, (acc, f) => acc + (f.pvpTotal ?? 0.0));
      expect(filasAsistencia.last.pvpTotal, closeTo(pvpRubros, 0.01));

      // totalGeneral no duplica el subtotal de asistencia en sitio
      final moPvp = 2.0 * 2 * 12.50; // 2 HH x 2 técnicos = 50.0
      expect(resumen.totalGeneral, closeTo(moPvp + pvpRubros, 0.01));
    });

    test('Generación de TSV para portapapeles Excel', () {
      final actSel = ActividadEvaluacionSeleccionada(
        actividad: const ActividadCatalogoEntity(
          id: 'act_3',
          codigo: 'ACT-03',
          nombre: 'LIMPIEZA',
          equipo: 'cosechadora',
          esVariable: false,
          horasHombre: 1.0,
        ),
        horasHombre: 1.0,
        observacion: 'Limpieza de cabina',
        itemsInternos: const [],
      );

      final resumen = ProformaCostosEvaluacionService.calcularDesdeSeleccion(
        actividades: [actSel],
      );

      final tsv = ProformaCostosEvaluacionService.generarTsv(resumen);

      expect(tsv, contains("PUNTO\tCODIGO\tDESCRIPCION\tUNIDAD\tCANTIDAD\tCOSTO U\tCOSTO TOTAL\tPVP U\tPVP TOTAL\tCOMENTARIO"));
      expect(tsv, contains("1\tLIMPIEZA\t\t\t\t\t\t\t\t"));
      expect(tsv, contains("MANO DE OBRA: LIMPIEZA"));
      expect(tsv, contains("Total Operativo\t\t12.50"));
      expect(tsv, contains("Total General\t\t12.50"));
    });

    test('GeneradorExcelEvaluacion: 3 hojas para Cosechadora y 2 hojas para Caracol', () {
      final ticketCosechadora = _crearTicketPrueba(equipo: TipoEquipo.Cosechadora);
      final ticketCaracol = _crearTicketPrueba(equipo: TipoEquipo.Caracol);

      final actSel = ActividadEvaluacionSeleccionada(
        actividad: const ActividadCatalogoEntity(
          id: 'act_4',
          codigo: 'ACT-04',
          nombre: 'DESARME',
          equipo: 'cosechadora',
          esVariable: false,
          horasHombre: 2.0,
        ),
        horasHombre: 2.0,
        observacion: 'Desarme preliminar',
        itemsInternos: const [],
      );

      // Cosechadora: 3 hojas (PROFORMA, MATERIAL, ACTIVIDADES)
      final bytesCos = GeneradorExcelEvaluacion.generarExcel(
        ticket: ticketCosechadora,
        actividadesSeleccionadas: [actSel],
      );
      expect(bytesCos, isNotEmpty);
      final archiveCos = ZipDecoder().decodeBytes(bytesCos);
      final wbXmlCos = archiveCos.findFile('xl/workbook.xml');
      expect(wbXmlCos, isNotNull);
      final xmlCos = utf8.decode(wbXmlCos!.content as List<int>);
      expect(xmlCos, contains('name="PROFORMA"'));
      expect(xmlCos, contains('name="MATERIAL"'));
      expect(xmlCos, contains('name="ACTIVIDADES"'));

      // Caracol: 2 hojas (MATERIAL, ACTIVIDADES)
      final bytesCar = GeneradorExcelEvaluacion.generarExcel(
        ticket: ticketCaracol,
        actividadesSeleccionadas: [actSel],
      );
      expect(bytesCar, isNotEmpty);
      final archiveCar = ZipDecoder().decodeBytes(bytesCar);
      final wbXmlCar = archiveCar.findFile('xl/workbook.xml');
      expect(wbXmlCar, isNotNull);
      final xmlCar = utf8.decode(wbXmlCar!.content as List<int>);
      expect(xmlCar, isNot(contains('name="PROFORMA"')));
      expect(xmlCar, contains('name="MATERIAL"'));
      expect(xmlCar, contains('name="ACTIVIDADES"'));
    });

    test('ActividadRegistradaModel con repuestos y retrocompatibilidad con nulos', () {
      const repModel = RepuestoRegistradoModel(
        codigo: 'REP-01',
        descripcion: 'RODAMIENTO 6205',
        unidad: 'PZA',
        cantidad: 2.0,
        costoUnitario: 10.0,
        factorPvp: 0.5,
        pvpUnitario: 20.0,
      );

      const actModel = ActividadRegistradaModel(
        codigo: 'MO-01',
        nombre: 'CAMBIO RODAMIENTOS',
        horasHombre: 3.0,
        observacion: 'Completado',
        repuestos: [repModel],
      );

      final map = actModel.toMap();
      expect(map['repuestos'], isA<List>());
      expect((map['repuestos'] as List).length, 1);

      // Deserialización completa
      final des = ActividadRegistradaModel.fromMap(map);
      expect(des.repuestos.length, 1);
      expect(des.repuestos[0].codigo, 'REP-01');
      expect(des.repuestos[0].costoUnitario, 10.0);
      expect(des.repuestos[0].pvpUnitario, 20.0);

      // Retrocompatibilidad con documentos de tickets antiguos sin 'repuestos'
      final mapAntiguo = {
        'codigo': 'MO-02',
        'nombre': 'LAVADO',
        'horasHombre': 1.0,
        'fotosUrls': <String>[],
        'observacion': 'Ok',
        // 'repuestos' ausente
      };
      final desAntiguo = ActividadRegistradaModel.fromMap(mapAntiguo);
      expect(desAntiguo.repuestos, isEmpty);
    });

    test('calcularDesdeEvaluacion: bloque de adicionales', () {
      // Arrange
      final evaluacion = _evaluacionConActividadA();
      final tallerGlobal = [
        const RepuestoRegistradoEntity(codigo: 'ELC1', descripcion: 'Repuesto ELC1', cantidad: 2, costoUnitario: 1, pvpUnitario: 2),
        const RepuestoRegistradoEntity(codigo: 'ELC9', descripcion: 'Repuesto ELC9', cantidad: 3, costoUnitario: 2, pvpUnitario: 4),
      ];

      // Act
      final resumen = ProformaCostosEvaluacionService.calcularDesdeEvaluacion(
        evaluacion: evaluacion,
        repuestosTallerOverride: tallerGlobal,
      );

      // Assert
      final filas = resumen.filas;
      final i = filas.indexWhere((f) => f.codigo == 'REPUESTOS ADICIONALES (COMERCIAL)');
      expect(i, greaterThan(0));
      expect(filas[i - 1].tipo, TipoFilaProforma.manoObraActividad);
      expect(filas[i].tipo, TipoFilaProforma.cabeceraActividad);
      expect(filas[i + 1].tipo, TipoFilaProforma.repuestoActividad);
      expect(filas[i + 1].codigo, 'ELC9');
      expect(filas[i + 1].costoTotal, closeTo(6.0, 0.0001));
      expect(filas[i + 1].pvpTotal, closeTo(12.0, 0.0001));
    });

    test('calcularDesdeEvaluacion: sin adicionales no hay bloque', () {
      // Arrange
      final evaluacion = _evaluacionConActividadA();
      final tallerGlobal = [
        const RepuestoRegistradoEntity(codigo: 'ELC1', descripcion: 'Repuesto ELC1', cantidad: 2, costoUnitario: 1, pvpUnitario: 2),
      ];

      // Act
      final resumen = ProformaCostosEvaluacionService.calcularDesdeEvaluacion(
        evaluacion: evaluacion,
        repuestosTallerOverride: tallerGlobal,
      );

      // Assert
      expect(
        resumen.filas.any((f) => f.codigo == 'REPUESTOS ADICIONALES (COMERCIAL)'),
        isFalse,
      );
    });

    test('tarifasHoraHombre: por defecto', () {
      // Arrange
      final evaluacion = _evaluacionConActividadA();

      // Act
      final tarifas = ProformaCostosEvaluacionService.tarifasHoraHombre(evaluacion);

      // Assert
      expect(tarifas.costoHH, closeTo(6.25, 0.0001));
      expect(tarifas.pvpHH, closeTo(12.50, 0.0001));
    });

    group('Mano de obra de las actividades x número de técnicos', () {
      ActividadEvaluacionSeleccionada actividad3h() => ActividadEvaluacionSeleccionada(
            actividad: const ActividadCatalogoEntity(
              id: 'act_mo',
              codigo: 'ACT-MO',
              nombre: 'CAMBIO DE SELLO',
              equipo: 'cosechadora',
              esVariable: false,
              horasHombre: 3.0,
            ),
            horasHombre: 3.0,
            observacion: '',
            itemsInternos: const [],
          );

      AsistenciaSitioEvaluacion asistenciaCon(int tecnicos) => AsistenciaSitioEvaluacion(
            equipo: 'Cosechadora',
            sectorId: 's',
            sectorNombre: 'Sector',
            camaroneraNombre: 'Cam',
            numeroTecnicos: tecnicos,
          );

      double horasMO(ResumenProformaCostos r) =>
          r.filas.firstWhere((f) => f.tipo == TipoFilaProforma.manoObraActividad).cantidad ?? 0;

      test('2 técnicos: las 3 HH de la actividad pasan a 6 HH y su costo y PVP también', () {
        final r = ProformaCostosEvaluacionService.calcularDesdeSeleccion(
          actividades: [actividad3h()],
          asistenciaSitio: asistenciaCon(2),
        );
        final fila = r.filas.firstWhere((f) => f.tipo == TipoFilaProforma.manoObraActividad);
        expect(fila.cantidad, 6.0);
        expect(fila.costoTotal, closeTo(6 * 6.25, 0.001));
        expect(fila.pvpTotal, closeTo(6 * 12.50, 0.001));
      });

      test('la suma de las filas de mano de obra coincide con lo que se guarda (helper de dominio)', () {
        final acts = [actividad3h(), actividad3h()];
        for (final tecnicos in [0, 1, 2, 3]) {
          final asis = asistenciaCon(tecnicos);
          final r = ProformaCostosEvaluacionService.calcularDesdeSeleccion(actividades: acts, asistenciaSitio: asis);
          final enFilas = r.filas
              .where((f) => f.tipo == TipoFilaProforma.manoObraActividad)
              .fold<double>(0.0, (a, f) => a + (f.cantidad ?? 0));
          final guardado = acts.fold<double>(
              0.0, (a, x) => a + CalculoAsistenciaSitioService.horasHombreConTecnicos(x.horasHombre, asis));
          expect(enFilas, guardado, reason: '$tecnicos técnicos');
        }
      });

      test('1 técnico, 0 técnicos o sin asistencia en sitio: queda igual (3 HH)', () {
        expect(horasMO(ProformaCostosEvaluacionService.calcularDesdeSeleccion(
            actividades: [actividad3h()], asistenciaSitio: asistenciaCon(1))), 3.0);
        expect(horasMO(ProformaCostosEvaluacionService.calcularDesdeSeleccion(
            actividades: [actividad3h()], asistenciaSitio: asistenciaCon(0))), 3.0);
        expect(horasMO(ProformaCostosEvaluacionService.calcularDesdeSeleccion(actividades: [actividad3h()])), 3.0);
      });
    });
  });
}

// Evaluación con una actividad A (CSC1, 2 h) que lleva ELC1 x2 (costo 1, PVP 2).
EvaluacionTecnicaEntity _evaluacionConActividadA() {
  return EvaluacionTecnicaEntity(
    urlsAdjuntosPdf: const [],
    actividades: const [
      ActividadRegistradaEntity(
        codigo: 'CSC1',
        nombre: 'Actividad A',
        horasHombre: 2.0,
        observacion: '',
        repuestos: [
          RepuestoRegistradoEntity(codigo: 'ELC1', descripcion: 'Repuesto ELC1', cantidad: 2, costoUnitario: 1, pvpUnitario: 2),
        ],
      ),
    ],
  );
}
