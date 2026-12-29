// lib/features/reportes/domain/entities/reporte_semanal_entity.dart
import 'package:equatable/equatable.dart';
import '../../../../core/enum/marca_equipo.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../services/entrega_facturacion_service.dart';

export '../services/entrega_facturacion_service.dart'
    show DatosEntrega, EstadoEntrega;

enum TipoGarantiaReporte {
  servicio,
  maquinaNueva;

  String get etiqueta => switch (this) {
        TipoGarantiaReporte.servicio => 'Garantía de servicio',
        TipoGarantiaReporte.maquinaNueva => 'Garantía de máquina nueva',
      };
}

enum DictamenGarantia {
  aprobada,
  rechazada,
  sinDictaminar;

  String get etiqueta => switch (this) {
        DictamenGarantia.aprobada => 'Aprobada',
        DictamenGarantia.rechazada => 'Rechazada',
        DictamenGarantia.sinDictaminar => 'Sin dictaminar',
      };
}

enum EstadoFacturacion {
  facturado,
  conOvSinFacturar,
  proformadoSinOv,
  sinProforma;

  String get etiqueta => switch (this) {
        EstadoFacturacion.facturado => 'Facturado',
        EstadoFacturacion.conOvSinFacturar => 'Con OV sin facturar',
        EstadoFacturacion.proformadoSinOv => 'Proformado sin OV',
        EstadoFacturacion.sinProforma => 'Sin proforma',
      };

  static EstadoFacturacion desdeTexto(String? texto) {
    return switch (texto) {
      'facturado' => EstadoFacturacion.facturado,
      'aprobado_sin_facturar' => EstadoFacturacion.conOvSinFacturar,
      'proformado_sin_ov' => EstadoFacturacion.proformadoSinOv,
      'sin_proforma' => EstadoFacturacion.sinProforma,
      _ => EstadoFacturacion.sinProforma,
    };
  }
}

class FiltroReporte extends Equatable {
  final DateTime desde;
  final DateTime hasta;
  final Set<TipoEquipo> equipos;
  final Set<TipoRequerimiento> tiposRequerimiento;
  final Set<Sede> sedes;
  final Set<MarcaEquipo> marcas;
  final (TipoEquipo? equipo, EstadoFacturacion estado)? filtroPastel;

  const FiltroReporte({
    required this.desde,
    required this.hasta,
    this.equipos = const {},
    this.tiposRequerimiento = const {},
    this.sedes = const {},
    this.marcas = const {},
    this.filtroPastel,
  });

  FiltroReporte copyWith({
    DateTime? desde,
    DateTime? hasta,
    Set<TipoEquipo>? equipos,
    Set<TipoRequerimiento>? tiposRequerimiento,
    Set<Sede>? sedes,
    Set<MarcaEquipo>? marcas,
    (TipoEquipo? equipo, EstadoFacturacion estado)? Function()? filtroPastel,
  }) {
    return FiltroReporte(
      desde: desde ?? this.desde,
      hasta: hasta ?? this.hasta,
      equipos: equipos ?? this.equipos,
      tiposRequerimiento: tiposRequerimiento ?? this.tiposRequerimiento,
      sedes: sedes ?? this.sedes,
      marcas: marcas ?? this.marcas,
      filtroPastel: filtroPastel != null ? filtroPastel() : this.filtroPastel,
    );
  }

  @override
  List<Object?> get props => [desde, hasta, equipos, tiposRequerimiento, sedes, marcas, filtroPastel];
}

class FilaReporteSemanal extends Equatable {
  final String ticketId;
  final DateTime? fechaEntrada;
  final String tipo;
  final TipoEquipo equipo;
  final String clienteId;
  final EstadoTicket estadoActual;
  final EstadoFacturacion estado;
  final bool proformaExiste;
  final double? ovSubtotal;
  final double? facturaSubtotal;
  final double? diferencia;
  final int? diasOvAFactura;
  final TipoGarantiaReporte? tipoGarantia;
  final DictamenGarantia dictamen;
  final bool tieneInformeTecnico;
  final DatosEntrega entrega;

  const FilaReporteSemanal({
    required this.ticketId,
    this.fechaEntrada,
    this.tipo = '',
    required this.equipo,
    required this.clienteId,
    required this.estadoActual,
    this.estado = EstadoFacturacion.sinProforma,
    this.proformaExiste = false,
    this.ovSubtotal,
    this.facturaSubtotal,
    this.diferencia,
    this.diasOvAFactura,
    this.tipoGarantia,
    this.dictamen = DictamenGarantia.sinDictaminar,
    this.tieneInformeTecnico = false,
    this.entrega = const DatosEntrega(estado: EstadoEntrega.noAplica),
  });

  EstadoFacturacion get estadoFacturacion => estado;

  @override
  List<Object?> get props => [
        ticketId,
        fechaEntrada,
        tipo,
        equipo,
        clienteId,
        estadoActual,
        estado,
        proformaExiste,
        ovSubtotal,
        facturaSubtotal,
        diferencia,
        diasOvAFactura,
        tipoGarantia,
        dictamen,
        tieneInformeTecnico,
        entrega,
      ];
}

class ResumenReporte extends Equatable {
  final int entraron;
  final int conProforma;
  final int conOv;
  final int facturados;
  final double montoOv;
  final double montoFacturado;
  final double porFacturar;
  final double diferencia;
  final int conReporteTecnico;
  final int aprobadas;
  final int rechazadas;
  final int sinDictaminar;

  const ResumenReporte({
    required this.entraron,
    required this.conProforma,
    required this.conOv,
    required this.facturados,
    required this.montoOv,
    required this.montoFacturado,
    required this.porFacturar,
    this.diferencia = 0.0,
    this.conReporteTecnico = 0,
    this.aprobadas = 0,
    this.rechazadas = 0,
    this.sinDictaminar = 0,
  });

  const ResumenReporte.vacio()
      : entraron = 0,
        conProforma = 0,
        conOv = 0,
        facturados = 0,
        montoOv = 0.0,
        montoFacturado = 0.0,
        porFacturar = 0.0,
        diferencia = 0.0,
        conReporteTecnico = 0,
        aprobadas = 0,
        rechazadas = 0,
        sinDictaminar = 0;

  @override
  List<Object?> get props => [
        entraron,
        conProforma,
        conOv,
        facturados,
        montoOv,
        montoFacturado,
        porFacturar,
        diferencia,
        conReporteTecnico,
        aprobadas,
        rechazadas,
        sinDictaminar,
      ];
}

class PastelEquipo extends Equatable {
  final TipoEquipo? equipo; // null = general
  final Map<EstadoFacturacion, int> conteos;
  final int total;
  final Map<EstadoFacturacion, double> montos;

  const PastelEquipo({
    this.equipo,
    required this.conteos,
    required this.total,
    this.montos = const {},
  });

  @override
  List<Object?> get props => [equipo, conteos, total, montos];
}

class PendienteFacturar extends Equatable {
  final String ticketId;
  final TipoEquipo equipo;
  final String clienteId;
  final EstadoTicket estadoActual;
  final List<String> ovNumeros;
  final DateTime? ovFecha;
  final double? ovSubtotal;
  final int? diasSinFacturar;
  final bool alerta;
  final DateTime? fechaEntrada;

  const PendienteFacturar({
    required this.ticketId,
    required this.equipo,
    required this.clienteId,
    required this.estadoActual,
    this.ovNumeros = const [],
    this.ovFecha,
    this.ovSubtotal,
    this.diasSinFacturar,
    this.alerta = false,
    this.fechaEntrada,
  });

  @override
  List<Object?> get props => [
        ticketId,
        equipo,
        clienteId,
        estadoActual,
        ovNumeros,
        ovFecha,
        ovSubtotal,
        diasSinFacturar,
        alerta,
        fechaEntrada,
      ];
}

class ReporteSemanalResultado extends Equatable {
  final List<FilaReporteSemanal> filas;
  final List<FilaReporteSemanal> detalle;
  final ResumenReporte resumen;
  final Map<TipoEquipo, ResumenReporte> porEquipo;
  final List<PastelEquipo> pasteles;
  final List<PendienteFacturar> pendientes;
  final double totalPendientesMonto;
  final Map<TipoEquipo, ResumenReporte> garantiasServicio;
  final Map<TipoEquipo, ResumenReporte> garantiasMaquinaNueva;

  const ReporteSemanalResultado({
    required this.filas,
    required this.detalle,
    required this.resumen,
    required this.porEquipo,
    required this.pasteles,
    required this.pendientes,
    this.totalPendientesMonto = 0.0,
    this.garantiasServicio = const {},
    this.garantiasMaquinaNueva = const {},
  });

  @override
  List<Object?> get props => [
        filas,
        detalle,
        resumen,
        porEquipo,
        pasteles,
        pendientes,
        totalPendientesMonto,
        garantiasServicio,
        garantiasMaquinaNueva,
      ];
}
