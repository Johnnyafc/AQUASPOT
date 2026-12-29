// lib/features/reportes/domain/services/reporte_semanal_service.dart
import '../../../../core/enum/marca_equipo.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../../tickets/domain/entities/ticket_entity.dart';
import '../../../tickets/domain/services/indicadores_postventa_service.dart';
import '../entities/facturacion_ticket_entity.dart';
import '../entities/reporte_semanal_entity.dart';
import 'entrega_facturacion_service.dart';
import 'garantias_reporte_service.dart';

class ReporteSemanalService {
  ReporteSemanalService._();

  static const Map<String, String> textoAyuda = {
    'conProforma': 'Tickets con proforma generada en el sistema.',
    'conOv': 'Tickets con al menos una Orden de Venta registrada.',
    'montoOv': 'Suma del Valor Total de las Órdenes de Venta (con IVA).',
    'montoFacturado': 'Suma del Valor Total facturado (con IVA).',
    'porFacturar': 'Suma de OV pendientes de facturación.',
    'diferencia': 'Diferencia = Facturado - OV.',
    'diasOvAFactura': 'Días transcurridos desde la OV más antigua hasta la factura.',
    'diasSinFacturar': 'Días transcurridos desde la OV sin haberse facturado.',
    'entrada': 'Fecha de creación del requerimiento en el taller.',
  };

  // Nombre legible de cada clave de [textoAyuda], solo para mostrar (glosario
  // del PDF). Las claves de [textoAyuda] NO cambian: las usan los Tooltip de
  // la pantalla (tarjetas_resumen, tabla_detalle, tabla_pendientes, tabla_por_equipo).
  static const Map<String, String> etiquetasAyuda = {
    'conProforma': 'Con proforma',
    'conOv': 'Con OV',
    'montoOv': '\$ OV (Valor Total, con IVA)',
    'montoFacturado': '\$ Facturado (Valor Total, con IVA)',
    'porFacturar': '\$ Por facturar',
    'diferencia': 'Diferencia',
    'diasOvAFactura': 'Días OV a factura',
    'diasSinFacturar': 'Días sin facturar',
    'entrada': 'Entrada',
  };

  static (DateTime desde, DateTime hasta) semanaAnterior(DateTime hoy) {
    final lunesAnterior = DateTime(
      hoy.year,
      hoy.month,
      hoy.day - (hoy.weekday - 1) - 7,
      0,
      0,
      0,
      0,
    );
    final domingoAnterior = DateTime(
      lunesAnterior.year,
      lunesAnterior.month,
      lunesAnterior.day + 6,
      23,
      59,
      59,
      999,
    );
    return (lunesAnterior, domingoAnterior);
  }

  static ReporteSemanalResultado calcular({
    required List<TicketEntity> tickets,
    required Map<String, FacturacionTicketEntity> facturacion,
    required FiltroReporte filtro,
    required DateTime hoy,
  }) {
    // 1. Base por filtros de equipo, tipo de requerimiento, sede y marca (AND, vacío = todos)
    final baseTickets = tickets.where((t) {
      // Los mantenimientos internos (OT) no se facturan: no entran al reporte.
      if (t.esMantenimientoInterno) return false;
      if (filtro.equipos.isNotEmpty && !filtro.equipos.contains(t.equipo)) return false;
      if (filtro.tiposRequerimiento.isNotEmpty && !filtro.tiposRequerimiento.contains(t.tipoRequerimiento)) {
        return false;
      }
      if (filtro.sedes.isNotEmpty && !filtro.sedes.contains(t.sede)) return false;
      if (filtro.marcas.isNotEmpty && !filtro.marcas.contains(MarcaEquipoExtension.fromString(t.marca))) {
        return false;
      }
      return true;
    }).toList();

    // 2. Filas (con fechaCreacionTicket en [desde, hasta])
    final List<FilaReporteSemanal> filas = [];
    for (final t in baseTickets) {
      final fEntrada = t.fechaCreacionTicket;
      if (fEntrada == null) continue;
      if (fEntrada.isBefore(filtro.desde) || fEntrada.isAfter(filtro.hasta)) {
        continue;
      }

      final fac = facturacion[t.id];
      final estadoFila = fac?.estado ?? EstadoFacturacion.sinProforma;
      final proformaExiste = fac?.proformaExiste ?? false;
      final ovSubtotal = fac?.ovSubtotal;
      final facturaSubtotal = fac?.facturaSubtotal;

      double? diferencia;
      if (ovSubtotal != null && facturaSubtotal != null) {
        diferencia = double.parse((facturaSubtotal - ovSubtotal).toStringAsFixed(2));
      }

      int? diasOvAFactura;
      if (fac?.ovFecha != null && fac?.facturaFecha != null) {
        diasOvAFactura = fac!.facturaFecha!.difference(fac.ovFecha!).inDays;
      }

      final tipoGarantia = GarantiasReporteService.tipoDe(t);
      final dictamen = GarantiasReporteService.dictamenDe(t);
      final tieneInformeTecnico = GarantiasReporteService.tieneInformeTecnico(t);
      final entrega = EntregaFacturacionService.calcular(t, hoy);

      filas.add(
        FilaReporteSemanal(
          ticketId: t.id,
          fechaEntrada: fEntrada,
          tipo: IndicadoresPostventaService.etiquetaTipo(t),
          equipo: t.equipo,
          clienteId: t.clienteId,
          estadoActual: t.estadoActual,
          estado: estadoFila,
          proformaExiste: proformaExiste,
          ovSubtotal: ovSubtotal,
          facturaSubtotal: facturaSubtotal,
          diferencia: diferencia,
          diasOvAFactura: diasOvAFactura,
          tipoGarantia: tipoGarantia,
          dictamen: dictamen,
          tieneInformeTecnico: tieneInformeTecnico,
          entrega: entrega,
        ),
      );
    }

    // 3. Resumen
    final resumen = calcularResumen(filas);

    // 4. Por equipo
    final Map<TipoEquipo, ResumenReporte> porEquipo = {};
    final equiposConFilas = filas.map((f) => f.equipo).toSet().toList();
    for (final eq in equiposConFilas) {
      final filasEquipo = filas.where((f) => f.equipo == eq).toList();
      porEquipo[eq] = calcularResumen(filasEquipo);
    }

    // 5. Pasteles
    final List<PastelEquipo> pasteles = [];
    if (equiposConFilas.length == 1) {
      // Un solo equipo: solo el pastel de ese equipo
      final eq = equiposConFilas.first;
      pasteles.add(_crearPastel(filas, equipo: eq));
    } else if (equiposConFilas.length > 1) {
      // General + uno por cada equipo con filas
      pasteles.add(_crearPastel(filas, equipo: null));
      for (final eq in equiposConFilas) {
        final filasEquipo = filas.where((f) => f.equipo == eq).toList();
        pasteles.add(_crearPastel(filasEquipo, equipo: eq));
      }
    }

    // 6. Detalle (filas filtradas adicionalmente por filtroPastel)
    List<FilaReporteSemanal> detalle;
    if (filtro.filtroPastel == null) {
      detalle = List.of(filas);
    } else {
      final (eqPastel, estadoPastel) = filtro.filtroPastel!;
      detalle = filas.where((f) {
        final matchEq = eqPastel == null || f.equipo == eqPastel;
        final matchEstado = f.estado == estadoPastel;
        return matchEq && matchEstado;
      }).toList();
    }

    // 7. Pendientes de facturar (sobre baseTickets, SIN filtro de fechas)
    final List<PendienteFacturar> pendientes = [];
    double totalPendientesMonto = 0.0;
    for (final t in baseTickets) {
      final fac = facturacion[t.id];
      if (fac != null && fac.ovSubtotal != null && fac.facturaSubtotal == null) {
        int? diasSinFacturar;
        if (fac.ovFecha != null) {
          diasSinFacturar = hoy.difference(fac.ovFecha!).inDays;
        }
        final alerta = diasSinFacturar != null && diasSinFacturar > 30;
        pendientes.add(
          PendienteFacturar(
            ticketId: t.id,
            equipo: t.equipo,
            clienteId: t.clienteId,
            estadoActual: t.estadoActual,
            ovNumeros: fac.ovNumeros,
            ovFecha: fac.ovFecha,
            ovSubtotal: fac.ovSubtotal,
            diasSinFacturar: diasSinFacturar,
            alerta: alerta,
            fechaEntrada: t.fechaCreacionTicket,
          ),
        );
        totalPendientesMonto += fac.ovSubtotal!;
      }
    }

    // Orden pendientes: días desc, nulos al final
    pendientes.sort((a, b) {
      if (a.diasSinFacturar == null && b.diasSinFacturar == null) return 0;
      if (a.diasSinFacturar == null) return 1;
      if (b.diasSinFacturar == null) return -1;
      return b.diasSinFacturar!.compareTo(a.diasSinFacturar!);
    });

    totalPendientesMonto = double.parse(totalPendientesMonto.toStringAsFixed(2));

    final garantiasServicio = GarantiasReporteService.resumirPorEquipo(
      filas,
      TipoGarantiaReporte.servicio,
    );
    final garantiasMaquinaNueva = GarantiasReporteService.resumirPorEquipo(
      filas,
      TipoGarantiaReporte.maquinaNueva,
    );

    return ReporteSemanalResultado(
      filas: filas,
      detalle: detalle,
      resumen: resumen,
      porEquipo: porEquipo,
      pasteles: pasteles,
      pendientes: pendientes,
      totalPendientesMonto: totalPendientesMonto,
      garantiasServicio: garantiasServicio,
      garantiasMaquinaNueva: garantiasMaquinaNueva,
    );
  }

  static ResumenReporte calcularResumen(List<FilaReporteSemanal> filas) {
    if (filas.isEmpty) return const ResumenReporte.vacio();

    final entraron = filas.length;
    final conProforma = filas.where((f) => f.proformaExiste).length;
    final conOv = filas.where((f) => f.ovSubtotal != null).length;
    final facturados = filas.where((f) => f.estado == EstadoFacturacion.facturado).length;
    final conReporteTecnico = filas.where((f) => f.tieneInformeTecnico).length;

    double montoOv = 0.0;
    double montoFacturado = 0.0;
    double porFacturar = 0.0;
    double diferencia = 0.0;

    for (final f in filas) {
      if (f.ovSubtotal != null) {
        montoOv += f.ovSubtotal!;
        if (f.facturaSubtotal == null) {
          porFacturar += f.ovSubtotal!;
        }
      }
      if (f.facturaSubtotal != null) {
        montoFacturado += f.facturaSubtotal!;
      }
      if (f.diferencia != null) {
        diferencia += f.diferencia!;
      }
    }

    return ResumenReporte(
      entraron: entraron,
      conProforma: conProforma,
      conOv: conOv,
      facturados: facturados,
      montoOv: double.parse(montoOv.toStringAsFixed(2)),
      montoFacturado: double.parse(montoFacturado.toStringAsFixed(2)),
      porFacturar: double.parse(porFacturar.toStringAsFixed(2)),
      diferencia: double.parse(diferencia.toStringAsFixed(2)),
      conReporteTecnico: conReporteTecnico,
    );
  }

  static PastelEquipo _crearPastel(
    List<FilaReporteSemanal> filas, {
    required TipoEquipo? equipo,
  }) {
    final conteos = <EstadoFacturacion, int>{};
    final montos = <EstadoFacturacion, double>{};

    for (final e in EstadoFacturacion.values) {
      conteos[e] = 0;
      montos[e] = 0.0;
    }

    for (final f in filas) {
      conteos[f.estado] = (conteos[f.estado] ?? 0) + 1;
      if (f.ovSubtotal != null) {
        montos[f.estado] = (montos[f.estado] ?? 0.0) + f.ovSubtotal!;
      }
    }

    for (final e in EstadoFacturacion.values) {
      montos[e] = double.parse((montos[e] ?? 0.0).toStringAsFixed(2));
    }

    return PastelEquipo(
      equipo: equipo,
      conteos: conteos,
      total: filas.length,
      montos: montos,
    );
  }
}
