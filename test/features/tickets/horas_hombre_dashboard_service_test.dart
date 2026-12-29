// test/features/tickets/horas_hombre_dashboard_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/horas_hombre_dashboard_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/horas_hombre_dashboard_service.dart';

void main() {
  group('HorasHombreDashboardService', () {
    group('etapaDe', () {
      test('etapaDe: por estado', () {
        // Arrange & Act & Assert
        final estadosAntesDeCostos = [
          EstadoTicket.creado,
          EstadoTicket.enCamino,
          EstadoTicket.recepcionFisica,
          EstadoTicket.revisionGarantia,
          EstadoTicket.cotizandoRepuesto,
          EstadoTicket.comercial,
          EstadoTicket.cotizado,
        ];
        for (final estado in estadosAntesDeCostos) {
          expect(
            HorasHombreDashboardService.etapaDe(estado, enProcesoTrabajo: false),
            EtapaTrabajo.antesDeCostos,
          );
        }

        for (final estado in [EstadoTicket.costos, EstadoTicket.compras]) {
          expect(
            HorasHombreDashboardService.etapaDe(estado, enProcesoTrabajo: false),
            EtapaTrabajo.despuesDeCostos,
          );
        }
        expect(
          HorasHombreDashboardService.etapaDe(EstadoTicket.bodega, enProcesoTrabajo: false),
          EtapaTrabajo.despuesDeCostos,
        );

        expect(
          HorasHombreDashboardService.etapaDe(EstadoTicket.procesoTrabajo, enProcesoTrabajo: false),
          EtapaTrabajo.enProcesoTrabajo,
        );

        final estadosTerminado = [
          EstadoTicket.validacionFacturacion,
          EstadoTicket.entrega,
          EstadoTicket.finalizado,
        ];
        for (final estado in estadosTerminado) {
          expect(
            HorasHombreDashboardService.etapaDe(estado, enProcesoTrabajo: false),
            EtapaTrabajo.terminado,
          );
        }

        expect(
          HorasHombreDashboardService.etapaDe(EstadoTicket.anulado, enProcesoTrabajo: false),
          isNull,
        );
      });

      test('etapaDe: flag enProcesoTrabajo', () {
        // Arrange & Act & Assert
        expect(
          HorasHombreDashboardService.etapaDe(EstadoTicket.compras, enProcesoTrabajo: true),
          EtapaTrabajo.enProcesoTrabajo,
        );
        expect(
          HorasHombreDashboardService.etapaDe(EstadoTicket.bodega, enProcesoTrabajo: true),
          EtapaTrabajo.enProcesoTrabajo,
        );
      });
    });

    group('calcular', () {
      test('calcular: requerimientos y con horas', () {
        // Arrange
        final t1 = _fila(id: 'T1', estado: EstadoTicket.creado, horasHombre: 5.0, evaluado: true);
        final t2 = _fila(id: 'T2', estado: EstadoTicket.creado, horasHombre: 3.0, evaluado: true);
        final t3 = _fila(id: 'T3', estado: EstadoTicket.creado, horasHombre: null, evaluado: true);
        final filtradas = [t1, t2, t3];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: filtradas,
        );

        // Assert
        final etapa = resultado.etapas[EtapaTrabajo.antesDeCostos];
        expect(etapa?.requerimientos, 3);
        expect(etapa?.conHoras, 2);
        expect(etapa?.horas, closeTo(8.0, 0.0001));
        expect(resultado.totalRequerimientos, 3);
      });

      test('calcular: exclusiones', () {
        // Arrange
        final filtradas = [
          _fila(id: 'T1', esVenta: true, horasHombre: 10.0, evaluado: true),
          _fila(id: 'T2', estado: EstadoTicket.anulado, horasHombre: 10.0, evaluado: true),
        ];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: filtradas,
        );

        // Assert
        for (final etapa in resultado.etapas.values) {
          expect(etapa.requerimientos, 0);
          expect(etapa.conHoras, 0);
          expect(etapa.horas, closeTo(0.0, 0.0001));
        }
        expect(resultado.totalRequerimientos, 0);
      });

      test('calcular: trabajoIniciado no influye', () {
        // Arrange
        final filtradas = [
          _fila(id: 'T1', estado: EstadoTicket.procesoTrabajo, enProcesoTrabajo: false, horasHombre: 5.0),
        ];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: filtradas,
        );

        // Assert
        expect(resultado.etapas[EtapaTrabajo.enProcesoTrabajo]?.requerimientos, 1);
        expect(resultado.etapas[EtapaTrabajo.enProcesoTrabajo]?.horas, closeTo(5.0, 0.0001));
      });

      test('calcular: contadores de cobertura', () {
        // Arrange
        final filtradas = [
          _fila(id: 'T1', horasHombre: 5.0, evaluado: true),
          _fila(id: 'T2', horasHombre: 3.0, evaluado: true),
          _fila(id: 'T3', horasHombre: null, evaluado: true),
          _fila(id: 'T4', horasHombre: null, evaluado: false),
          _fila(id: 'T5', horasHombre: 4.0, evaluado: true, esMantenimientoInterno: true),
        ];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: filtradas,
        );

        // Assert
        expect(resultado.totalConHoras, 3);
        expect(resultado.ticketsEnFiltro, 5);
        expect(resultado.evaluadosSinHoras, 1);
        expect(resultado.sinEvaluar, 1);
        expect(resultado.ticketsMantenimientoInterno, 1);
      });

      test('calcular: totales y valor', () {
        // Arrange
        final filtradas = [
          _fila(id: 'T1', horasHombre: 10.0),
          _fila(id: 'T2', horasHombre: 5.0),
          _fila(id: 'T3', horasHombre: 4.0, esMantenimientoInterno: true),
        ];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: filtradas,
        );

        // Assert
        expect(resultado.totalHoras, closeTo(19.0, 0.0001));
        expect(resultado.totalRequerimientos, 3);
        expect(resultado.valorTotal, closeTo(375.0, 0.0001));
      });

      test('calcular: por equipo', () {
        // Arrange
        final filtradas = [
          _fila(id: 'T1', equipo: 'Caracol', horasHombre: 12.0),
          _fila(id: 'T2', equipo: 'Caracol', horasHombre: 8.0),
          _fila(id: 'T3', equipo: 'Contador', horasHombre: 6.0),
        ];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: filtradas,
        );

        // Assert
        expect(resultado.equipos.length, 2);
        expect(resultado.equipos[0].equipo, 'Caracol');
        expect(resultado.equipos[0].horas, closeTo(20.0, 0.0001));
        expect(resultado.equipos[0].requerimientos, 2);
        expect(resultado.equipos[1].equipo, 'Contador');
        expect(resultado.equipos[1].horas, closeTo(6.0, 0.0001));
        expect(resultado.equipos[1].requerimientos, 1);
      });

      test('calcular: equipo nuevo con horas', () {
        // Arrange
        final filtradas = [
          _fila(id: 'T1', equipo: 'Vehículo', horasHombre: 5.0),
          _fila(id: 'T2', equipo: 'Caracol', horasHombre: 10.0),
          _fila(id: 'T3', equipo: 'Contador', horasHombre: null),
        ];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: filtradas,
        );

        // Assert
        final nombresEquipos = resultado.equipos.map((e) => e.equipo).toList();
        expect(nombresEquipos, containsAll(['Vehículo', 'Caracol']));
        expect(nombresEquipos, isNot(contains('Contador')));
      });

      test('calcular: ranking de actividades', () {
        // Arrange
        final filtradas = [
          _fila(
            id: 'T1',
            actividades: const [
              ActividadHoras('Cambio de serpentín', 2.5),
              ActividadHoras('Soldadura', 20.0),
              ActividadHoras('Actividad 3', 15.0),
              ActividadHoras('Actividad 4', 14.0),
            ],
          ),
          _fila(
            id: 'T2',
            actividades: const [
              ActividadHoras('Cambio de serpentín', 2.5),
              ActividadHoras('Actividad 5', 13.0),
              ActividadHoras('Actividad 6', 12.0),
            ],
          ),
          _fila(
            id: 'T3',
            actividades: const [
              ActividadHoras('cambio de serpentín', 3.0),
              ActividadHoras('Actividad 7', 11.0),
              ActividadHoras('Actividad 8', 10.0),
              ActividadHoras('Actividad 9', 2.0),
              ActividadHoras('Actividad 10', 1.0),
            ],
          ),
        ];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: filtradas,
        );

        // Assert
        expect(resultado.actividades.length, 8);
        expect(resultado.actividades[0].nombre, 'Soldadura');
        expect(resultado.actividades[0].horas, closeTo(20.0, 0.0001));
        expect(resultado.actividades[7].nombre, 'Cambio de serpentín');
        expect(resultado.actividades[7].horas, closeTo(8.0, 0.0001));
        expect(resultado.actividades[7].requerimientos, 3);
      });

      test('calcular: aviso de cobertura', () {
        // Arrange
        final ticketConHoras = _fila(
          id: 'REQ-00200',
          equipo: 'Contador',
          evaluado: true,
          horasHombre: 5.0,
          fechaEvaluacion: DateTime(2026, 11, 1),
        );
        final ticketSinHoras = _fila(
          id: 'REQ-00201',
          equipo: 'Contador',
          evaluado: true,
          horasHombre: null,
          fechaEvaluacion: DateTime(2026, 11, 2),
        );
        final ticketAntiguoConHoras = _fila(
          id: 'REQ-00109',
          equipo: 'Contador',
          evaluado: true,
          horasHombre: 6.0,
          fechaEvaluacion: DateTime(2026, 10, 29),
        );

        final filtradas = [ticketConHoras, ticketSinHoras];
        final todas = [ticketConHoras, ticketSinHoras, ticketAntiguoConHoras];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: todas,
        );

        // Assert
        expect(resultado.avisos.length, 1);
        final aviso = resultado.avisos.first;
        expect(aviso.equipo, 'Contador');
        expect(aviso.desdeTicketId, 'REQ-00109');
        expect(aviso.conHoras, 1);
        expect(aviso.evaluados, 2);
        expect(
          resultado.textoAvisos,
          'Contador: solo suma desde REQ-00109 (1 de 2 evaluados)',
        );
      });

      test('calcular: sin aviso', () {
        // Arrange
        final filtradas = [
          _fila(id: 'T1', equipo: 'Contador', evaluado: true, horasHombre: 5.0),
          _fila(id: 'T2', equipo: 'Contador', evaluado: true, horasHombre: 3.0),
        ];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: filtradas,
        );

        // Assert
        expect(resultado.avisos, isEmpty);
        expect(resultado.textoAvisos, isNull);
      });

      test('calcular: desde sin fecha', () {
        // Arrange
        final t50 = _fila(
          id: 'REQ-00050',
          equipo: 'Contador',
          evaluado: true,
          horasHombre: 5.0,
          fechaEvaluacion: null,
        );
        final t49 = _fila(
          id: 'REQ-00049',
          equipo: 'Contador',
          evaluado: true,
          horasHombre: 5.0,
          fechaEvaluacion: null,
        );
        final tSinHoras = _fila(
          id: 'REQ-00100',
          equipo: 'Contador',
          evaluado: true,
          horasHombre: null,
          fechaEvaluacion: null,
        );

        final filtradas = [t50, tSinHoras];
        final todas = [t50, t49, tSinHoras];

        // Act
        final resultado = HorasHombreDashboardService.calcular(
          filtradas: filtradas,
          todas: todas,
        );

        // Assert
        expect(resultado.avisos.length, 1);
        expect(resultado.avisos.first.desdeTicketId, 'REQ-00049');
      });
    });

    group('textoHorasTotales', () {
      test('textoHorasTotales: texto completo', () {
        // Arrange
        final resumen = _resumen(
          totalHoras: 92.25,
          totalConHoras: 11,
          ticketsEnFiltro: 16,
          evaluadosSinHoras: 3,
          sinEvaluar: 2,
        );

        // Act
        final texto = HorasHombreDashboardService.textoHorasTotales(resumen);

        // Assert
        expect(texto.contains('92.3 h') || texto.contains('92.2 h'), isTrue);
        expect(texto, contains('11 tickets que tienen horas-hombre'));
        expect(texto, contains('de 16 tickets'));
      });

      test('textoHorasTotales: singular y vacío', () {
        // Arrange
        final resumenUno = _resumen(
          totalHoras: 5.0,
          totalConHoras: 1,
          ticketsEnFiltro: 1,
        );
        final resumenVacio = _resumen(
          totalHoras: 0.0,
          totalConHoras: 0,
          ticketsEnFiltro: 0,
        );

        // Act
        final textoUno = HorasHombreDashboardService.textoHorasTotales(resumenUno);
        final textoVacio = HorasHombreDashboardService.textoHorasTotales(resumenVacio);

        // Assert
        expect(textoUno, contains('1 ticket que tiene horas-hombre'));
        expect(textoVacio, 'No hay tickets en el filtro actual.');
      });
    });

    group('textoHorasEtapa', () {
      test('textoHorasEtapa: con y sin faltantes', () {
        // Arrange
        const etapaFaltantes = TotalEtapa(requerimientos: 3, conHoras: 2, horas: 10.0, valor: 250.0);
        const etapaCompleta = TotalEtapa(requerimientos: 2, conHoras: 2, horas: 10.0, valor: 250.0);
        const etapaVacia = TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0.0, valor: 0.0);

        // Act
        final textoFaltantes = HorasHombreDashboardService.textoHorasEtapa(etapaFaltantes);
        final textoCompleta = HorasHombreDashboardService.textoHorasEtapa(etapaCompleta);
        final textoVacia = HorasHombreDashboardService.textoHorasEtapa(etapaVacia);

        // Assert
        expect(textoFaltantes, contains('Los otros 1 de esta etapa'));
        expect(textoCompleta, isNot(contains('Los otros')));
        expect(textoVacia, 'No hay tickets en esta etapa.');
      });
    });

    group('textoValor', () {
      test('textoValor: sin OT y con OT', () {
        // Arrange
        final resumenSinOt = _resumen(
          ticketsMantenimientoInterno: 0,
          horasMantenimientoInterno: 0.0,
        );
        final resumenConOt = _resumen(
          ticketsMantenimientoInterno: 2,
          horasMantenimientoInterno: 8.0,
        );

        // Act
        final textoSinOt = HorasHombreDashboardService.textoValor(resumenSinOt);
        final textoConOt = HorasHombreDashboardService.textoValor(resumenConOt);

        // Assert
        expect(textoSinOt, contains(r'$25'));
        expect(textoConOt, contains(r'$25'));
        expect(textoConOt, contains('2 tickets'));
        expect(textoConOt, contains('8.0 h'));
      });
    });
  });
}

FilaHorasHombre _fila({
  String id = 'REQ-001',
  String equipo = 'Caracol',
  EstadoTicket estado = EstadoTicket.creado,
  bool enProcesoTrabajo = false,
  bool esMantenimientoInterno = false,
  bool esVenta = false,
  bool evaluado = true,
  double? horasHombre = 10.0,
  DateTime? fechaEvaluacion,
  List<ActividadHoras> actividades = const [],
}) {
  return FilaHorasHombre(
    id: id,
    equipo: equipo,
    estado: estado,
    enProcesoTrabajo: enProcesoTrabajo,
    esMantenimientoInterno: esMantenimientoInterno,
    esVenta: esVenta,
    evaluado: evaluado,
    horasHombre: horasHombre,
    fechaEvaluacion: fechaEvaluacion,
    actividades: actividades,
  );
}

ResumenHorasHombre _resumen({
  double totalHoras = 0.0,
  int totalRequerimientos = 0,
  double valorTotal = 0.0,
  int totalConHoras = 0,
  int ticketsEnFiltro = 0,
  int evaluadosSinHoras = 0,
  int sinEvaluar = 0,
  int ticketsMantenimientoInterno = 0,
  double horasMantenimientoInterno = 0.0,
  Map<EtapaTrabajo, TotalEtapa>? etapas,
  List<TotalEquipo>? equipos,
  List<TotalActividad>? actividades,
  List<AvisoCobertura>? avisos,
}) {
  return ResumenHorasHombre(
    totalHoras: totalHoras,
    totalRequerimientos: totalRequerimientos,
    valorTotal: valorTotal,
    totalConHoras: totalConHoras,
    ticketsEnFiltro: ticketsEnFiltro,
    evaluadosSinHoras: evaluadosSinHoras,
    sinEvaluar: sinEvaluar,
    ticketsMantenimientoInterno: ticketsMantenimientoInterno,
    horasMantenimientoInterno: horasMantenimientoInterno,
    etapas: etapas ??
        {
          for (final e in EtapaTrabajo.values)
            e: const TotalEtapa(requerimientos: 0, conHoras: 0, horas: 0, valor: 0),
        },
    equipos: equipos ?? const [],
    actividades: actividades ?? const [],
    avisos: avisos ?? const [],
  );
}
