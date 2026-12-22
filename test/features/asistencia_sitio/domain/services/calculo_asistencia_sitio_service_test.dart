// test/features/asistencia_sitio/domain/services/calculo_asistencia_sitio_service_test.dart
//
// Pruebas unitarias de CalculoAsistenciaSitioService y AsistenciaSitioEvaluacionModel:
// 1. Condición de aplicabilidad (aplicaParaTicket).
// 2. Proposición inicial desde sector, camaronera y tarifas.
// 3. Cálculo de desglose línea por línea y recálculo con/sin actualización de tarifas.
// 4. Inmutabilidad de snapshots históricos de tarifas.
// 5. Validación exhaustiva de contratos (validar / esValida).
// 6. Serialización / Deserialización round-trip de AsistenciaSitioEvaluacionModel.

import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/data/models/asistencia_sitio_evaluacion_model.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/asistencia_sitio_evaluacion_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/sector_asistencia_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/tarifas_asistencia_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/services/calculo_asistencia_sitio_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evaluacion_tecnica_entity.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/evaluacion_tecnica_model.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/borrador_evaluacion_codec.dart';
import 'package:flutter_test/flutter_test.dart';

typedef C = CalculoAsistenciaSitioService;

TicketEntity _crearTicket({
  TipoEquipo equipo = TipoEquipo.Cosechadora,
  LugarAtencion lugarAtencion = LugarAtencion.campo,
  TipoRequerimiento tipoRequerimiento = TipoRequerimiento.reparacion,
}) {
  return TicketEntity(
    id: 'TICK-TEST-001',
    estadoActual: EstadoTicket.creado,
    sede: Sede.DURAN,
    clienteId: 'CLI-01',
    campamento: 'Campamento Central',
    nombreContacto: 'Ing. Perez',
    emailContacto: 'perez@test.com',
    telefonoContacto: '0999999999',
    equipoDetalle: 'Detalle de prueba',
    accesoriosRecibidos: null,
    equipo: equipo,
    fallaReportada: 'Revisión en sitio',
    numeroSerie: 'SN-999',
    marca: 'Aquaspot',
    codigoOrdenVenta: const [],
    codigoOrdenCompra: const [],
    procesoTrabajoUrls: const [],
    isCostosCompletado: false,
    isComprasCompletado: false,
    esRegistroCompleto: true,
    fotosUrls: const [],
    historialEventos: const [],
    tipoRequerimiento: tipoRequerimiento,
    lugarAtencion: lugarAtencion,
  );
}

TarifasAsistencia _tarifasPrueba(String equipo) {
  return TarifasAsistencia(
    equipo: equipo,
    rubros: const {
      RubroAsistencia.horaHombre: TarifaRubro(costo: 10.0, pvp: 25.0, unidad: 'HORA/HOMBRE'),
      RubroAsistencia.desayuno: TarifaRubro(costo: 4.0, pvp: 6.0, unidad: 'UNIDAD'),
      RubroAsistencia.almuerzo: TarifaRubro(costo: 5.0, pvp: 8.0, unidad: 'UNIDAD'),
      RubroAsistencia.merienda: TarifaRubro(costo: 4.5, pvp: 7.0, unidad: 'UNIDAD'),
      RubroAsistencia.peaje: TarifaRubro(costo: 1.0, pvp: 1.0, unidad: 'UNIDAD'),
      RubroAsistencia.vehiculoDia: TarifaRubro(costo: 30.0, pvp: 50.0, unidad: 'DIA'),
      RubroAsistencia.vehiculoKm: TarifaRubro(costo: 0.25, pvp: 0.40, unidad: 'KM'),
    },
  );
}

void main() {
  group('CalculoAsistenciaSitioService.aplicaParaTicket', () {
    test('retorna true para Cosechadora en campo y reparación estándar', () {
      final ticket = _crearTicket(
        equipo: TipoEquipo.Cosechadora,
        lugarAtencion: LugarAtencion.campo,
        tipoRequerimiento: TipoRequerimiento.reparacion,
      );
      expect(C.aplicaParaTicket(ticket), isTrue);
    });

    test('retorna true para Contador en campo y reclamo de garantía', () {
      final ticket = _crearTicket(
        equipo: TipoEquipo.Contador,
        lugarAtencion: LugarAtencion.campo,
        tipoRequerimiento: TipoRequerimiento.reclamoGarantia,
      );
      expect(C.aplicaParaTicket(ticket), isTrue);
    });

    test('retorna false para Caracol o Otros en campo', () {
      final caracol = _crearTicket(
        equipo: TipoEquipo.Caracol,
        lugarAtencion: LugarAtencion.campo,
      );
      final otros = _crearTicket(
        equipo: TipoEquipo.Otros,
        lugarAtencion: LugarAtencion.campo,
      );
      expect(C.aplicaParaTicket(caracol), isFalse);
      expect(C.aplicaParaTicket(otros), isFalse);
    });

    test('retorna false si el lugar de atención es taller o pendiente', () {
      final taller = _crearTicket(
        equipo: TipoEquipo.Cosechadora,
        lugarAtencion: LugarAtencion.taller,
      );
      final pendiente = _crearTicket(
        equipo: TipoEquipo.Contador,
        lugarAtencion: LugarAtencion.pendiente,
      );
      expect(C.aplicaParaTicket(taller), isFalse);
      expect(C.aplicaParaTicket(pendiente), isFalse);
    });

    test('retorna false si corresponde a mantenimiento interno', () {
      final mantCosechadora = _crearTicket(
        equipo: TipoEquipo.Cosechadora,
        lugarAtencion: LugarAtencion.campo,
        tipoRequerimiento: TipoRequerimiento.mantenimientoInterno,
      );
      final mantContador = _crearTicket(
        equipo: TipoEquipo.Contador,
        lugarAtencion: LugarAtencion.campo,
        tipoRequerimiento: TipoRequerimiento.mantenimientoInterno,
      );
      expect(C.aplicaParaTicket(mantCosechadora), isFalse);
      expect(C.aplicaParaTicket(mantContador), isFalse);
    });
  });

  group('CalculoAsistenciaSitioService.proponerDesdeSeleccion', () {
    test('propone horas desde minutos/60, km y peajes de la camaronera, y comidas del sector', () {
      const sector = SectorAsistencia(
        id: 'cosechadora_sector_norte',
        equipo: 'Cosechadora',
        nombre: 'Sector Norte',
        comidas: ComidasPorDefecto(desayuno: true, almuerzo: true, merienda: false),
        valores: ValoresSector(horasViaje: 3.0, km: 100.0, peajes: 5.0),
      );

      const camaronera = CamaroneraAsistencia(
        nombre: 'Camaronera San Pedro',
        minutosIdaVuelta: 90.0, // 90 / 60 = 1.5 horas
        kmIdaVuelta: 120.0,
        peajes: 4.0,
      );

      final tarifas = _tarifasPrueba('Cosechadora');

      final propuesta = C.proponerDesdeSeleccion(
        sector: sector,
        camaronera: camaronera,
        tarifas: tarifas,
        numeroTecnicos: 2,
        numeroDias: 3,
      );

      expect(propuesta.equipo, 'Cosechadora');
      expect(propuesta.sectorId, 'cosechadora_sector_norte');
      expect(propuesta.sectorNombre, 'Sector Norte');
      expect(propuesta.camaroneraNombre, 'Camaronera San Pedro');
      expect(propuesta.numeroTecnicos, 2);
      expect(propuesta.numeroDias, 3);
      expect(propuesta.horasViaje, 1.5);
      expect(propuesta.km, 120.0);
      expect(propuesta.peajes, 4.0);
      expect(propuesta.incluyeDesayuno, isTrue);
      expect(propuesta.incluyeAlmuerzo, isTrue);
      expect(propuesta.incluyeMerienda, isFalse);

      expect(propuesta.camaroneraSnapshot, camaronera);
      expect(propuesta.comidasPorDefectoSnapshot, sector.comidas);
      expect(propuesta.tarifasSnapshot, tarifas.rubros);

      // Verificamos que totalCosto y totalPvp hayan sido calculados
      expect(propuesta.totalCosto, greaterThan(0.0));
      expect(propuesta.totalPvp, greaterThan(0.0));
    });

    test('realiza fallback a valoresSector cuando la camaronera no tiene valores', () {
      const sector = SectorAsistencia(
        id: 'contador_sector_sur',
        equipo: 'Contador',
        nombre: 'Sector Sur',
        comidas: ComidasPorDefecto(desayuno: false, almuerzo: true, merienda: true),
        valores: ValoresSector(horasViaje: 2.5, km: 80.0, peajes: 2.0),
      );

      const camaroneraSinDatos = CamaroneraAsistencia(
        nombre: 'Camaronera El Triunfo',
        minutosIdaVuelta: null,
        kmIdaVuelta: null,
        peajes: null,
      );

      final tarifas = _tarifasPrueba('Contador');

      final propuesta = C.proponerDesdeSeleccion(
        sector: sector,
        camaronera: camaroneraSinDatos,
        tarifas: tarifas,
      );

      expect(propuesta.horasViaje, 2.5);
      expect(propuesta.km, 80.0);
      expect(propuesta.peajes, 2.0);
      expect(propuesta.incluyeDesayuno, isFalse);
      expect(propuesta.incluyeAlmuerzo, isTrue);
      expect(propuesta.incluyeMerienda, isTrue);
    });
  });

  group('CalculoAsistenciaSitioService.calcularDesglose y recalcular', () {
    test('calcula cantidades, costos y pvp exactos según fórmulas del blueprint', () {
      final tarifas = _tarifasPrueba('Cosechadora');

      final datos = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'cosechadora_sector_a',
        sectorNombre: 'Sector A',
        camaroneraNombre: 'Camaronera Alfa',
        numeroTecnicos: 2,
        numeroDias: 3,
        horasViaje: 2.0,
        km: 100.0,
        peajes: 6.0,
        incluyeDesayuno: true,
        incluyeAlmuerzo: true,
        incluyeMerienda: false,
        tarifasSnapshot: tarifas.rubros,
      );

      final desglose = C.calcularDesglose(datos);
      final lineasPorRubro = {for (final l in desglose.lineas) l.rubro: l};

      // 1. Hora Hombre: horasViaje (2.0) * numeroTecnicos (2) = 4.0 HH
      // Costo: 4 * 10 = 40.0; PVP: 4 * 25 = 100.0
      final hh = lineasPorRubro[RubroAsistencia.horaHombre]!;
      expect(hh.cantidad, 4.0);
      expect(hh.costoTotal, 40.0);
      expect(hh.pvpTotal, 100.0);

      // 2. Desayuno (marcado): 2 tecnicos * 3 dias = 6
      // Costo: 6 * 4.0 = 24.0; PVP: 6 * 6.0 = 36.0
      final des = lineasPorRubro[RubroAsistencia.desayuno]!;
      expect(des.cantidad, 6.0);
      expect(des.costoTotal, 24.0);
      expect(des.pvpTotal, 36.0);

      // 3. Almuerzo (marcado): 2 tecnicos * 3 dias = 6
      // Costo: 6 * 5.0 = 30.0; PVP: 6 * 8.0 = 48.0
      final alm = lineasPorRubro[RubroAsistencia.almuerzo]!;
      expect(alm.cantidad, 6.0);
      expect(alm.costoTotal, 30.0);
      expect(alm.pvpTotal, 48.0);

      // 4. Merienda (desmarcada): cantidad 0
      final mer = lineasPorRubro[RubroAsistencia.merienda]!;
      expect(mer.cantidad, 0.0);
      expect(mer.costoTotal, 0.0);
      expect(mer.pvpTotal, 0.0);

      // 5. Peajes: 6.0 (1 sola vez, no multiplicado por tecnicos ni dias)
      // Costo: 6 * 1.0 = 6.0; PVP: 6 * 1.0 = 6.0
      final pej = lineasPorRubro[RubroAsistencia.peaje]!;
      expect(pej.cantidad, 6.0);
      expect(pej.costoTotal, 6.0);
      expect(pej.pvpTotal, 6.0);

      // 6. Camioneta día: 3 dias (no multiplicado por tecnicos)
      // Costo: 3 * 30.0 = 90.0; PVP: 3 * 50.0 = 150.0
      final vDia = lineasPorRubro[RubroAsistencia.vehiculoDia]!;
      expect(vDia.cantidad, 3.0);
      expect(vDia.costoTotal, 90.0);
      expect(vDia.pvpTotal, 150.0);

      // 7. Camioneta km: 100.0 km (1 sola vez)
      // Costo: 100 * 0.25 = 25.0; PVP: 100 * 0.40 = 40.0
      final vKm = lineasPorRubro[RubroAsistencia.vehiculoKm]!;
      expect(vKm.cantidad, 100.0);
      expect(vKm.costoTotal, 25.0);
      expect(vKm.pvpTotal, 40.0);

      // Totales:
      // Costo: 40 + 24 + 30 + 0 + 6 + 90 + 25 = 215.0
      // PVP: 100 + 36 + 48 + 0 + 6 + 150 + 40 = 380.0
      expect(desglose.totalCosto, 215.0);
      expect(desglose.totalPvp, 380.0);
    });

    test('recalcular sin nuevasTarifas preserva el snapshot histórico aunque las tarifas globales cambien', () {
      final tarifasOriginales = _tarifasPrueba('Cosechadora');

      final inicial = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector 1',
        camaroneraNombre: 'Camaronera 1',
        numeroTecnicos: 1,
        numeroDias: 1,
        horasViaje: 1.0,
        km: 50.0,
        peajes: 0.0,
        tarifasSnapshot: tarifasOriginales.rubros,
      );

      final recalculado = C.recalcular(inicial);

      // El snapshot sigue siendo exactamente el original
      expect(recalculado.tarifasSnapshot, equals(tarifasOriginales.rubros));
      expect(recalculado.tarifasSnapshot[RubroAsistencia.horaHombre]?.costo, 10.0);
      expect(recalculado.totalCosto, greaterThan(0.0));
    });

    test('recalcular con nuevasTarifas actualiza snapshot y refleja nuevos totales', () {
      final tarifasOriginales = _tarifasPrueba('Cosechadora');

      final inicial = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector 1',
        camaroneraNombre: 'Camaronera 1',
        numeroTecnicos: 1,
        numeroDias: 1,
        horasViaje: 2.0, // 2 HH
        tarifasSnapshot: tarifasOriginales.rubros,
      );

      final nuevoMapaTarifas = Map<RubroAsistencia, TarifaRubro>.from(tarifasOriginales.rubros);
      nuevoMapaTarifas[RubroAsistencia.horaHombre] =
          const TarifaRubro(costo: 50.0, pvp: 100.0, unidad: 'HORA/HOMBRE');

      final actualizado = C.recalcular(inicial, nuevasTarifas: nuevoMapaTarifas);

      expect(actualizado.tarifasSnapshot[RubroAsistencia.horaHombre]?.costo, 50.0);
      expect(actualizado.tarifasSnapshot[RubroAsistencia.horaHombre]?.pvp, 100.0);
      // Costo HH anterior era 2 * 10 = 20, ahora es 2 * 50 = 100
      expect(actualizado.totalCosto, greaterThan(inicial.totalCosto));
    });
  });

  group('CalculoAsistenciaSitioService.validar y esValida', () {
    test('rechaza null', () {
      expect(C.validar(null), isNotNull);
      expect(C.esValida(null), isFalse);
    });

    test('rechaza sector vacío', () {
      const invalido = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: '',
        sectorNombre: '   ',
        camaroneraNombre: 'Camaronera A',
      );
      expect(C.validar(invalido), contains('sector'));
      expect(C.esValida(invalido), isFalse);
    });

    test('rechaza camaronera vacía', () {
      const invalido = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector 1',
        camaroneraNombre: '   ',
      );
      expect(C.validar(invalido), contains('camaronera'));
      expect(C.esValida(invalido), isFalse);
    });

    test('acepta 0 en tecnicos, dias, horas, km y peajes (sin viaticos)', () {
      const todoCero = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector 1',
        camaroneraNombre: 'Cam 1',
        numeroTecnicos: 0,
        numeroDias: 0,
        horasViaje: 0,
        km: 0,
        peajes: 0,
      );
      expect(C.validar(todoCero), isNull);
      expect(C.esValida(todoCero), isTrue);
      final desglose = C.calcularDesglose(todoCero);
      expect(desglose.totalCosto, 0.0);
      expect(desglose.totalPvp, 0.0);
    });

    test('rechaza tecnicos < 0 o dias < 0', () {
      const tecInvalido = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector 1',
        camaroneraNombre: 'Cam 1',
        numeroTecnicos: -1,
        numeroDias: 1,
      );
      expect(C.validar(tecInvalido), contains('técnicos'));

      const diaInvalido = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector 1',
        camaroneraNombre: 'Cam 1',
        numeroTecnicos: 1,
        numeroDias: -2,
      );
      expect(C.validar(diaInvalido), contains('días'));
    });

    test('rechaza montos o distancias negativas o NaN', () {
      const horasNeg = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector 1',
        camaroneraNombre: 'Cam 1',
        horasViaje: -1.0,
      );
      expect(C.validar(horasNeg), contains('horas de viaje'));

      const kmNeg = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector 1',
        camaroneraNombre: 'Cam 1',
        km: -50.0,
      );
      expect(C.validar(kmNeg), contains('kilómetros'));

      const peajesNeg = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector 1',
        camaroneraNombre: 'Cam 1',
        peajes: -2.0,
      );
      expect(C.validar(peajesNeg), contains('peajes'));

      const totalNeg = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector 1',
        camaroneraNombre: 'Cam 1',
        totalCosto: -10.0,
      );
      expect(C.validar(totalNeg), contains('totales'));
    });

    test('acepta un caso completo y coherente', () {
      final tarifas = _tarifasPrueba('Cosechadora');
      final valido = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'sec-1',
        sectorNombre: 'Sector Norte',
        camaroneraNombre: 'Camaronera La Paz',
        numeroTecnicos: 1,
        numeroDias: 1,
        horasViaje: 1.5,
        km: 60.0,
        peajes: 2.0,
        totalCosto: 50.0,
        totalPvp: 95.0,
        tarifasSnapshot: tarifas.rubros,
      );

      expect(C.validar(valido), isNull);
      expect(C.esValida(valido), isTrue);
    });
  });

  group('AsistenciaSitioEvaluacionModel round-trip y serialización', () {
    test('toMap y fromMap preservan íntegramente todos los datos y snapshots', () {
      final tarifas = _tarifasPrueba('Contador');
      const camaronera = CamaroneraAsistencia(
        nombre: 'Camaronera Mar Bella',
        kmIdaVuelta: 140.0,
        minutosIdaVuelta: 120.0,
        peajes: 3.0,
        activa: true,
      );
      const comidas = ComidasPorDefecto(desayuno: true, almuerzo: true, merienda: false);

      final original = AsistenciaSitioEvaluacion(
        equipo: 'Contador',
        sectorId: 'contador_sector_b',
        sectorNombre: 'Sector Golfo',
        camaroneraNombre: 'Camaronera Mar Bella',
        numeroTecnicos: 2,
        numeroDias: 2,
        horasViaje: 2.0,
        km: 140.0,
        peajes: 3.0,
        incluyeDesayuno: true,
        incluyeAlmuerzo: true,
        incluyeMerienda: false,
        tarifasSnapshot: tarifas.rubros,
        camaroneraSnapshot: camaronera,
        comidasPorDefectoSnapshot: comidas,
        totalCosto: 180.50,
        totalPvp: 320.00,
      );

      final map = AsistenciaSitioEvaluacionModel.toMap(original);
      final restaurado = AsistenciaSitioEvaluacionModel.fromMap(map);

      expect(restaurado, isNotNull);
      expect(restaurado, equals(original));
      expect(restaurado!.camaroneraSnapshot, equals(camaronera));
      expect(restaurado.comidasPorDefectoSnapshot, equals(comidas));
      expect(restaurado.tarifasSnapshot[RubroAsistencia.horaHombre]?.costo, 10.0);
      expect(restaurado.totalCosto, 180.50);
      expect(restaurado.totalPvp, 320.00);
    });

    test('fromMap maneja tipos nulos o inválidos devolviendo null de forma segura', () {
      expect(AsistenciaSitioEvaluacionModel.fromMap(null), isNull);
      expect(AsistenciaSitioEvaluacionModel.fromMap('invalido'), isNull);
      expect(AsistenciaSitioEvaluacionModel.fromMap(1234), isNull);
    });
  });

  group('BorradorEvaluacionCodec con AsistenciaSitioEvaluacion', () {
    test('asistenciaSitioToJson y asistenciaSitioFromJson serializan y deserializan fielmente', () {
      final original = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'cosechadora_sector_b',
        sectorNombre: 'Sector B',
        camaroneraNombre: 'Camaronera Real',
        numeroTecnicos: 3,
        numeroDias: 2,
        horasViaje: 1.5,
        km: 80.0,
        peajes: 5.0,
        incluyeDesayuno: true,
        incluyeAlmuerzo: true,
        incluyeMerienda: true,
        totalCosto: 250.0,
        totalPvp: 450.0,
      );

      final json = BorradorEvaluacionCodec.asistenciaSitioToJson(original);
      expect(json, isNotNull);
      final restaurado = BorradorEvaluacionCodec.asistenciaSitioFromJson(json);
      expect(restaurado, equals(original));
    });

    test('asistenciaSitioToJson y asistenciaSitioFromJson manejan null de forma segura', () {
      expect(BorradorEvaluacionCodec.asistenciaSitioToJson(null), isNull);
      expect(BorradorEvaluacionCodec.asistenciaSitioFromJson(null), isNull);
      expect(BorradorEvaluacionCodec.asistenciaSitioFromJson('no_map'), isNull);
    });
  });

  group('EvaluacionTecnicaModel con AsistenciaSitioEvaluacion', () {
    test('serializa y deserializa asistenciaSitio correctamente en fromJson y toJson', () {
      final asistencia = AsistenciaSitioEvaluacion(
        equipo: 'Contador',
        sectorId: 'contador_sector_norte',
        sectorNombre: 'Sector Norte',
        camaroneraNombre: 'Camaronera Norte',
        numeroTecnicos: 1,
        numeroDias: 1,
        horasViaje: 2.0,
        km: 50.0,
        peajes: 2.5,
        incluyeDesayuno: false,
        incluyeAlmuerzo: true,
        incluyeMerienda: false,
        totalCosto: 100.0,
        totalPvp: 180.0,
      );

      final evaluacion = EvaluacionTecnicaModel(
        urlsAdjuntosPdf: const ['https://fake.url/eval.pdf'],
        observacion: 'Evaluación técnica con asistencia en sitio',
        asistenciaSitio: asistencia,
      );

      final json = evaluacion.toJson();
      expect(json['asistenciaSitio'], isNotNull);
      expect(json['asistenciaSitio']['equipo'], 'Contador');

      final deserializado = EvaluacionTecnicaModel.fromJson(json);
      expect(deserializado.asistenciaSitio, equals(asistencia));
    });

    test('fromEntity propaga asistenciaSitio', () {
      final asistencia = AsistenciaSitioEvaluacion(
        equipo: 'Cosechadora',
        sectorId: 'cosechadora_sector_sur',
        sectorNombre: 'Sector Sur',
        camaroneraNombre: 'Camaronera Sur',
        numeroTecnicos: 2,
        numeroDias: 3,
        horasViaje: 3.0,
        km: 120.0,
        peajes: 4.0,
      );

      final entidad = EvaluacionTecnicaEntity(
        urlsAdjuntosPdf: const ['https://fake.url/eval.pdf'],
        asistenciaSitio: asistencia,
      );

      final modelo = EvaluacionTecnicaModel.fromEntity(entidad);
      expect(modelo.asistenciaSitio, equals(asistencia));
    });
  });

  group('Días con decimales y factor de mano de obra', () {
    AsistenciaSitioEvaluacion conDias(double dias, {int tecnicos = 2, bool almuerzo = true}) =>
        AsistenciaSitioEvaluacion(
          equipo: 'Cosechadora',
          sectorId: 'sec-1',
          sectorNombre: 'Sector 1',
          camaroneraNombre: 'Cam 1',
          numeroTecnicos: tecnicos,
          numeroDias: dias,
          incluyeAlmuerzo: almuerzo,
          tarifasSnapshot: _tarifasPrueba('Cosechadora').rubros,
        );

    double cantidad(AsistenciaSitioEvaluacion a, RubroAsistencia r) =>
        C.calcularDesglose(a).lineas.firstWhere((l) => l.rubro == r).cantidad;

    test('0.5 días = medio día de vehículo y de comidas (2 técnicos, 1 almuerzo)', () {
      final a = conDias(0.5);
      expect(C.validar(a.copyWith(sectorId: 'x')), isNull);
      expect(cantidad(a, RubroAsistencia.vehiculoDia), 0.5);
      expect(cantidad(a, RubroAsistencia.almuerzo), 1.0);
    });

    test('1.5 días con 3 técnicos: 4.5 almuerzos y 1.5 días de vehículo', () {
      final a = conDias(1.5, tecnicos: 3);
      expect(cantidad(a, RubroAsistencia.almuerzo), 4.5);
      expect(cantidad(a, RubroAsistencia.vehiculoDia), 1.5);
    });

    test('0 días: no se cobra vehículo-día ni comidas, y es válido', () {
      final a = conDias(0);
      expect(C.validar(a), isNull);
      expect(cantidad(a, RubroAsistencia.vehiculoDia), 0.0);
      expect(cantidad(a, RubroAsistencia.almuerzo), 0.0);
    });

    test('días NaN o negativos no son válidos', () {
      expect(C.validar(conDias(double.nan)), isNotNull);
      expect(C.validar(conDias(-0.5)), isNotNull);
      expect(C.validar(conDias(double.infinity)), isNotNull);
    });

    test('proponerDesdeSeleccion acepta días decimales', () {
      final sector = SectorAsistencia(
        id: 'sec-1',
        equipo: 'Cosechadora',
        nombre: 'Sector 1',
        camaroneras: const [],
        valores: const ValoresSector(horasViaje: 1.0, km: 10.0, peajes: 0.0),
        comidas: const ComidasPorDefecto(),
      );
      final p = C.proponerDesdeSeleccion(
        sector: sector,
        camaronera: const CamaroneraAsistencia(nombre: 'Cam 1'),
        tarifas: _tarifasPrueba('Cosechadora'),
        numeroDias: 0.5,
      );
      expect(p.numeroDias, 0.5);
    });

    test('guardado y lectura conservan 0.5; un número entero antiguo se lee como decimal', () {
      final a = conDias(0.5);
      final leido = AsistenciaSitioEvaluacionModel.fromMap(AsistenciaSitioEvaluacionModel.toMap(a))!;
      expect(leido.numeroDias, 0.5);
      final antiguo = AsistenciaSitioEvaluacionModel.toMap(a)..['numeroDias'] = 2; // int, como se guardaba antes
      expect(AsistenciaSitioEvaluacionModel.fromMap(antiguo)!.numeroDias, 2.0);
    });

    test('factorManoObra: técnicos; 1 si no hay asistencia o hay 0 técnicos', () {
      expect(C.factorManoObra(null), 1.0);
      expect(C.factorManoObra(conDias(1, tecnicos: 0)), 1.0);
      expect(C.factorManoObra(conDias(1, tecnicos: 1)), 1.0);
      expect(C.factorManoObra(conDias(1, tecnicos: 3)), 3.0);
      expect(C.horasHombreConTecnicos(3.0, conDias(1, tecnicos: 2)), 6.0);
      expect(C.horasHombreConTecnicos(3.0, null), 3.0);
    });
  });
}
