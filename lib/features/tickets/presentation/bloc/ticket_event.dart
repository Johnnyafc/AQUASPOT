import '../../domain/entities/cambio_material_entity.dart';
import 'package:aquaspot_postventa/core/enum/marca_equipo.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/item_compra_entity.dart';
import 'package:equatable/equatable.dart';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:image_picker/image_picker.dart';
import '../../domain/entities/archivo_adjunto.dart';
import '../../domain/entities/ticket_entity.dart';
import '../../domain/entities/evento_auditoria_entity.dart';
import '../../domain/entities/item_despacho_bodega_entity.dart';
import '../../domain/entities/registro_despacho_entity.dart';
import '../../domain/entities/orden_recepcion_repuestos_entity.dart';
import '../../domain/entities/linea_repuesto_venta_entity.dart';
import '../models/archivos_linea_venta.dart';
import '../../domain/usecases/registrar_codigos_creados_usecase.dart' show CodigoCreado;
import '../../../../core/enum/ticket_enums.dart'; 
import '../../../../core/enum/proceso_auditoria.dart';
import '../../../../core/enum/segmento_operativo.dart';
import 'package:file_picker/file_picker.dart';
import '../../domain/entities/actividad_evaluacion_seleccionada.dart';
import '../../../asistencia_sitio/domain/entities/asistencia_sitio_evaluacion_entity.dart';
import '../../../fallas/domain/entities/metrica_falla_entity.dart';

abstract class TicketEvent extends Equatable {
  const TicketEvent();

  @override
  List<Object?> get props => [];
}

// ==========================================
// MÓDULO DE RECEPCIÓN Y EVIDENCIAS
// ==========================================
class SubirEvidenciaEvent extends TicketEvent {
  final XFile file;
  final String ticketId;

  const SubirEvidenciaEvent({required this.file, required this.ticketId});

  @override
  List<Object> get props => [file, ticketId];
}

// ⚙️ SEÑALES CRUDAS AISLADAS: La UI envía los datos sin procesar, el BLoC los ensambla.
class ConfirmarRecepcionEvent extends TicketEvent {
  final TicketEntity ticket; // 🚀 El estado previo del equipo
  final String numeroSerie;     // 🚀 La lectura del escáner en taller
  final String fallaReportada;
  final Map<String, bool> accesoriosRecibidos;
  final String nombreUsuario;
  final String rolUsuario;
  final String tipoRequerimiento; 
  final Prioridad prioridad;      
  final String notasRecepcion;
  final List<XFile> evidencias; 
  final bool esRegistroCompleto;

  const ConfirmarRecepcionEvent({
    required this.ticket,
    required this.numeroSerie,
    required this.fallaReportada,
    required this.accesoriosRecibidos,
    required this.nombreUsuario,
    required this.rolUsuario,
    required this.tipoRequerimiento,
    required this.prioridad,
    this.notasRecepcion = '',
    this.evidencias = const [],
    this.esRegistroCompleto = true,
    
  });

  @override
  // 🛑 IMPORTANTE: Equatable necesita todas las variables de instancia aquí para el comparador de memoria.
  List<Object> get props => [
    ticket, 
    numeroSerie,
    fallaReportada,
    accesoriosRecibidos,
    nombreUsuario, 
    rolUsuario, 
    tipoRequerimiento, 
    prioridad, 
    notasRecepcion, 
    evidencias,
  ]; 
}

// ==========================================
// MÓDULO ERP Y CONTROL DE FLUJO
// ==========================================

// 1. Pulsador de Arranque: Carga inicial de datos del ERP
class ObtenerClientesEvent extends TicketEvent {}

// 2. Etapa 1: Comercial ingresa un equipo nuevo
class CrearTicketEvent extends TicketEvent {
  final Sede sede;
  final String clienteId;
  final String campamento;
  final String nombreContacto;
  final String telefonoContacto;
  final String emailContacto;
  final TipoEquipo equipo;
  final String? equipoDetalle;
  final String fallaReportada;
  final String nombreUsuario;
  final String rolUsuario;
  final List<XFile> evidencias;
  
  // 🚀 LOS DOS NUEVOS SENSORES
  final TipoRequerimiento tipoRequerimiento;
  final LugarAtencion lugarAtencion;
  final String? numeroSerie;
  final Map<String, bool>? accesoriosRecibidos;
  final bool esRegistroCompleto;
   final String? notasRecepcion;
   final MarcaEquipo? marcaEquipo;
   final String? tipoGarantia;
   final String? resposableFacturacion;
   final double? horometro; 
  final List<XFile>? evidenciasGarantia;
  
   

  const CrearTicketEvent({
    required this.sede,
    required this.clienteId,
    required this.campamento,
    required this.nombreContacto,
    required this.telefonoContacto,
    required this.emailContacto,
    required this.equipo,
    this.equipoDetalle,
    required this.fallaReportada,
    required this.nombreUsuario,
    required this.rolUsuario,
    this.evidencias = const [],
    // 🚀 OBLIGATORIOS EN LA TRANSMISIÓN
    required this.tipoRequerimiento,
    required this.lugarAtencion,
    this.numeroSerie,
    this.accesoriosRecibidos,
    required this.esRegistroCompleto,
    this.marcaEquipo,
    this.notasRecepcion,
    this.tipoGarantia,
    this.resposableFacturacion,
    this.horometro,
    this.evidenciasGarantia,
  });

  @override
  List<Object?> get props => [
        sede, clienteId, campamento, nombreContacto, telefonoContacto, 
        emailContacto, equipo, equipoDetalle, fallaReportada, 
        nombreUsuario, rolUsuario, evidencias,
        tipoRequerimiento, lugarAtencion,numeroSerie,accesoriosRecibidos,esRegistroCompleto,marcaEquipo,notasRecepcion, tipoGarantia,resposableFacturacion, horometro,
    evidenciasGarantia, // 🚀 Añadidos a las props
      ];
}

// 🛒 Creación de un requerimiento de Venta de Repuesto. Usa el mismo
// contador consecutivo (metadata/contadores) que Reparación/Garantía, pero
// sin acta PDF. El estado destino lo decide RuteoVentaRepuestoService:
//   - alguna línea por determinar → recepcionFisica (Evaluación técnica)
//   - todas las líneas con stock → comercial
//   - alguna sin stock / fuera del sistema → cotizandoRepuesto
// Las líneas ya vienen con stockDisponibleAlEvaluar llenado por la pantalla.
class CrearVentaRepuestoEvent extends TicketEvent {
  final String clienteId;
  final String campamento;
  final String nombreContacto;
  final String telefonoContacto;
  final String emailContacto;
  final MedioContacto medioContacto;
  final TipoEquipo segmento; // "Este repuesto es de:"
  final List<LineaRepuestoVentaEntity> lineas;
  final List<ArchivosLineaVenta> archivosPorLinea;
  final String nombreUsuario;
  final String rolUsuario;

  const CrearVentaRepuestoEvent({
    required this.clienteId,
    required this.campamento,
    required this.nombreContacto,
    required this.telefonoContacto,
    required this.emailContacto,
    required this.medioContacto,
    required this.segmento,
    required this.lineas,
    this.archivosPorLinea = const [],
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [
        clienteId, campamento, nombreContacto, telefonoContacto, emailContacto,
        medioContacto, segmento, lineas, archivosPorLinea,
        nombreUsuario, rolUsuario,
      ];
}

// 🛒 Compras adjunta la cotización de una Venta de Repuesto sin stock
// (estado cotizandoRepuesto) → el requerimiento pasa a comercial (Proforma).
class AdjuntarCotizacionVentaRepuestoEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<PlatformFile> archivos;
  final String nombreUsuario;
  final String rolUsuario;

  const AdjuntarCotizacionVentaRepuestoEvent({
    required this.ticket,
    required this.archivos,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, archivos, nombreUsuario, rolUsuario];
}

// 🔧 Evaluación de Venta de Repuesto (supervisor): `lineas` ya viene con
// todas las líneas definidas (ninguna por determinar) y el stock recalculado
// por la pantalla. `cotizacionesPorLinea` va en la misma posición que su
// línea: archivos de la cotización del proveedor (repuesto fuera del
// sistema). El destino lo decide RuteoVentaRepuestoService.
class FinalizarEvaluacionVentaRepuestoEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<LineaRepuestoVentaEntity> lineas;
  final List<List<PlatformFile>> cotizacionesPorLinea;
  final String nombreUsuario;
  final String rolUsuario;

  const FinalizarEvaluacionVentaRepuestoEvent({
    required this.ticket,
    required this.lineas,
    this.cotizacionesPorLinea = const [],
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, lineas, cotizacionesPorLinea, nombreUsuario, rolUsuario];
}

// 🛒 Comercial guarda la lista de repuestos editada de una Venta de Repuesto
// (agregar desde el sistema, quitar, cambiar cantidad).
class GuardarRepuestosVentaComercialEvent extends TicketEvent {
  final String ticketId;
  final List<LineaRepuestoVentaEntity> lineas;
  final String nombreUsuario;
  final String rolUsuario;

  const GuardarRepuestosVentaComercialEvent({
    required this.ticketId,
    required this.lineas,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticketId, lineas, nombreUsuario, rolUsuario];
}

// 🧾 Proformas enviadas: el cliente aceptó la proforma de una venta con
// repuestos que no están en el sistema → pasa a Costos (crear códigos).
class ConfirmarAceptacionClienteVentaEvent extends TicketEvent {
  final String ticketId;
  final String nombreUsuario;
  final String rolUsuario;

  const ConfirmarAceptacionClienteVentaEvent({
    required this.ticketId,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticketId, nombreUsuario, rolUsuario];
}

// 🧾 Costos registra los códigos oficiales creados en el ERP.
class RegistrarCodigosCreadosEvent extends TicketEvent {
  final String ticketId;
  final List<CodigoCreado> codigos;
  final String nombreUsuario;
  final String rolUsuario;

  const RegistrarCodigosCreadosEvent({
    required this.ticketId,
    required this.codigos,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticketId, codigos, nombreUsuario, rolUsuario];
}

// 🔎 El administrador marca una inconsistencia de trazabilidad como revisada
// (correcta); deja de mostrarse en la sección del dashboard.
class MarcarInconsistenciaRevisadaEvent extends TicketEvent {
  final String ticketId;
  final String clave;

  const MarcarInconsistenciaRevisadaEvent({required this.ticketId, required this.clave});

  @override
  List<Object?> get props => [ticketId, clave];
}

// 📦 Despacho Bodega -- validación simple: tickets en bodega que no pueden
// seguir el despacho por ítems (ver TicketEntity.requiereValidacionSimpleBodega).
// Bodega confirma y el ticket pasa a Proceso de Trabajo.
class ValidarDespachoSimpleBodegaEvent extends TicketEvent {
  final TicketEntity ticket;
  final String nombreUsuario;
  final String rolUsuario;

  const ValidarDespachoSimpleBodegaEvent({
    required this.ticket,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, nombreUsuario, rolUsuario];
}

// 3. Etapa 2: Técnico en el taller emite su diagnóstico
class ActualizarEvaluacionEvent extends TicketEvent {
  final TicketEntity ticket;
  // NUEVO: si viene, se agrega via arrayUnion a historialEventos en Firestore
  // (solo se usa en el camino con candado de estado -- ver ticket_bloc.dart).
  final EventoAuditoriaEntity? eventoAuditoria;
  // 🧾 Cambios de materiales de Comercial (registro aparte de la auditoría).
  final List<CambioMaterialEntity> cambiosMateriales;

  const ActualizarEvaluacionEvent({required this.ticket, this.eventoAuditoria, this.cambiosMateriales = const []});

  @override
  List<Object?> get props => [ticket, eventoAuditoria, cambiosMateriales];
}

// 4. Etapa 3: Gatillo final para Firebase y el Webhook de Python
class NotificarYGenerarActaEvent extends TicketEvent {
  final TicketEntity ticket;

  const NotificarYGenerarActaEvent(this.ticket);

  @override
  List<Object> get props => [ticket];
}

class ObtenerHistorialTicketsEvent extends TicketEvent {
  final SegmentoOperativo segmento;

  const ObtenerHistorialTicketsEvent({required this.segmento});

  @override
  List<Object> get props => [segmento];
}

/// Abre la escucha en tiempo real para este usuario. Repetirlo no la duplica.
class EscucharTicketsEvent extends TicketEvent {
  final String uid;

  const EscucharTicketsEvent({required this.uid});

  @override
  List<Object> get props => [uid];
}

/// Corta la escucha y vacía las listas (cierre de sesión).
class DetenerEscuchaTicketsEvent extends TicketEvent {
  const DetenerEscuchaTicketsEvent();
}

/// Interno del TicketBloc: llegó una lista nueva, o la escucha falló (null).
/// [turno] identifica la escucha: lo de una ya cerrada se descarta.
class TicketsEnVivoEvent extends TicketEvent {
  final int turno;
  final List<TicketEntity>? tickets;

  const TicketsEnVivoEvent({required this.turno, required this.tickets});

  @override
  List<Object?> get props => [turno, tickets];
}

class SeleccionarTipoRequerimientoEvent extends TicketEvent {
  final TipoRequerimiento tipo;

  const SeleccionarTipoRequerimientoEvent(this.tipo);

  @override
  List<Object> get props => [tipo];
}

// ⚙️ COMANDO 2: Selección de submenú (Taller/Campo)
class SeleccionarLugarAtencionEvent extends TicketEvent {
  final LugarAtencion lugar;

  const SeleccionarLugarAtencionEvent(this.lugar);

  @override
  List<Object> get props => [lugar];
}
// 🚀 EVENTO: Procesar la evaluación técnica y subir documentos
class ProcesarEvaluacionDocumentalEvent extends TicketEvent {
  final TicketEntity ticket;
  final fp.PlatformFile? proformaExcel; // 📦 Canal exclusivo (Opcional)
  final List<fp.PlatformFile> documentosPdf; // 📂 Canal general
  final String observacion;
  final String nombreUsuario; 
  final String rolUsuario;
  final String? numeroOVGarantia;
  final List<fp.PlatformFile>? documentosPdfGarantia;
  final fp.PlatformFile? documentoRevisionAntigua; // 🆕 PDF de revisión técnica antigua (Garantía servicio)
  final bool noRequiereCompras; // 🛑 Check de si necesita compras o no
  final String? motivoNoRequiereCompras;
  final List<ActividadEvaluacionSeleccionada>? actividadesSeleccionadas; // 🚀 Actividades del Plan Maestro y Repuestos
  final AsistenciaSitioEvaluacion? asistenciaSitio;
  /// true = el informe lo genera el servidor (documentosPdf va vacío).
  final bool pedirInformeAlServidor;

  const ProcesarEvaluacionDocumentalEvent({
    required this.ticket,
    required this.proformaExcel,
    required this.documentosPdf,
    required this.observacion,
    required this.nombreUsuario,
    required this.rolUsuario,
    required this.documentosPdfGarantia,
    required this.numeroOVGarantia,
    this.documentoRevisionAntigua,
    this.noRequiereCompras = false,
    this.motivoNoRequiereCompras,
    this.actividadesSeleccionadas,
    this.asistenciaSitio,
    this.pedirInformeAlServidor = false,
  });

@override
  List<Object?> get props => [
        ticket, 
        proformaExcel, 
        documentosPdf, 
        observacion, 
        nombreUsuario, 
        rolUsuario,
        documentosPdfGarantia,
        numeroOVGarantia,
        documentoRevisionAntigua,
        noRequiereCompras,
        motivoNoRequiereCompras,
        actividadesSeleccionadas,
        asistenciaSitio,
        pedirInformeAlServidor,
      ];
}

class ProcesarCotizacionEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<PlatformFile> archivosPdf; // 📦 Actualizado a Lista
  final List<PlatformFile> archivosExcel; // 📦 Actualizado a Lista
  final String observacion;
  final String nombreUsuario;
  final String rolUsuario;
  // 🧾 Cambios de materiales aún no guardados (registro aparte de la auditoría).
  final List<CambioMaterialEntity> cambiosMateriales;
  // Si el ticket regresó a Comercial: total de cambios de materiales desde
  // que se abrió la pantalla (va en el único evento de auditoría). null si no.
  final int? cambiosTrasRegreso;

  const ProcesarCotizacionEvent({
    required this.ticket,
    required this.archivosPdf,
    required this.archivosExcel,
    required this.observacion,
    required this.nombreUsuario,
    required this.rolUsuario,
    this.cambiosMateriales = const [],
    this.cambiosTrasRegreso,
  });

  @override
  List<Object?> get props => [
    ticket, archivosPdf, archivosExcel, observacion, nombreUsuario, rolUsuario, cambiosMateriales, cambiosTrasRegreso
  ];
}
class ObtenerTicketsEvent extends TicketEvent {
  final EstadoTicket? estadoFiltro; // ⚙️ Válvula reguladora opcional

  const ObtenerTicketsEvent({this.estadoFiltro});

  @override
  List<Object?> get props => [estadoFiltro];
}
class ReversarAComercialEvent extends TicketEvent {
  final TicketEntity ticketActual;
  final String nombreUsuario;
  final String rolUsuario;
  final String observacion;

  const ReversarAComercialEvent({
    required this.ticketActual,
    required this.nombreUsuario,
    required this.rolUsuario,
    required this.observacion,
  });

  @override
  List<Object?> get props => [ticketActual, nombreUsuario, rolUsuario, observacion];
}
class AprobarProformaComercialEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<dynamic> ordenesVentaArchivos; // Archivos físicos (File o XFile)
  final List<dynamic> ordenesCompraArchivos; // Archivos físicos opcionales
  final String nombreUsuario; // Para la baliza de auditoría
  final String rolUsuario;
  final String numeroOrdenVenta;

  const AprobarProformaComercialEvent({
    required this.ticket,
    required this.ordenesVentaArchivos,
    required this.ordenesCompraArchivos,
    required this.nombreUsuario,
    required this.rolUsuario,
    required this.numeroOrdenVenta,
  });

  @override
  List<Object?> get props => [
        ticket,
        ordenesVentaArchivos,
        ordenesCompraArchivos,
        nombreUsuario,
        rolUsuario,
        numeroOrdenVenta,
      ];
}

// ⚙️ EVENTO PARA EL TABLERO DE COSTOS
class CompletarFaseCostosEvent extends TicketEvent {
  final TicketEntity ticket;
  final String codigoProyecto;
  final String nombreUsuario;
  final String rolUsuario;

  const CompletarFaseCostosEvent({
    required this.ticket,
    required this.codigoProyecto,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, codigoProyecto, nombreUsuario, rolUsuario];
}

// ⚙️ EVENTO PARA EL TABLERO DE COMPRAS
class CompletarFaseComprasEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<dynamic> ordenesCompraInternaArchivos; // Los PDFs que sube Compras
  final String nombreUsuario;
  final String rolUsuario;

  const CompletarFaseComprasEvent({
    required this.ticket,
    required this.ordenesCompraInternaArchivos,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, ordenesCompraInternaArchivos, nombreUsuario, rolUsuario];
}

class ConsumirRepuestosBodegaEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<ItemCompraEntity> itemsActualizados;
  final String nombreUsuario;
  final String rolUsuario;

  const ConsumirRepuestosBodegaEvent({
    required this.ticket,
    required this.itemsActualizados,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, itemsActualizados, nombreUsuario, rolUsuario];
}

class CompletarProcesoTrabajoEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<dynamic> evidenciasFinales; // Archivos físicos (Fotos/Videos)
  final String notasFinales;
  final String nombreUsuario;
  final String rolUsuario;

  const CompletarProcesoTrabajoEvent({
    required this.ticket,
    required this.evidenciasFinales,
    this.notasFinales = '',
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, evidenciasFinales, notasFinales, nombreUsuario, rolUsuario];
}
class AnularTicketEvent extends TicketEvent {
  final TicketEntity ticket;
  final String nombreUsuario;
  final String rolUsuario;

  const AnularTicketEvent({
    required this.ticket, 
    required this.nombreUsuario, 
    required this.rolUsuario
  });
}

// lib/features/tickets/presentation/bloc/ticket_event.dart



class ProcesarGestionComprasEvent extends TicketEvent {
  final TicketEntity ticket;
  // ⚙️ CALIBRE RECTIFICADO: Ahora transporta una matriz de archivos
  final List<XFile> archivosOrdenCompra; 
  final String observacion;
  final String nombreUsuario;
  final String rolUsuario;
  final List<ItemDespachoBodegaEntity>? itemsActualizados;

  const ProcesarGestionComprasEvent({
    required this.ticket,
    required this.archivosOrdenCompra,
    required this.observacion,
    required this.nombreUsuario,
    required this.rolUsuario,
    this.itemsActualizados,
  });

  @override
  List<Object?> get props => [
        ticket, 
        archivosOrdenCompra, 
        observacion, 
        nombreUsuario, 
        rolUsuario,
        itemsActualizados,
      ];
}
// Añada esta clase a su archivo de eventos
class ProcesarBodegaEvent extends TicketEvent {
  final TicketEntity ticket;
  final String nombreUsuario;
  final String rolUsuario;

  const ProcesarBodegaEvent({
    required this.ticket,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object> get props => [ticket, nombreUsuario, rolUsuario];
}



class ProcesarEvidenciaTrabajoEvent extends TicketEvent {
  final TicketEntity ticket;
  // Ya subidos por SubidaTrabajoCubit.
  final List<String> fotosUrls;
  final List<String> videosUrls;
  final String? notasTecnicas;
  final String nombreTecnico;
  final String nombreUsuario;
  final String rolUsuario;

  const ProcesarEvidenciaTrabajoEvent({
    required this.ticket,
    required this.fotosUrls,
    required this.videosUrls,
    this.notasTecnicas,
    required this.nombreTecnico,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, fotosUrls, videosUrls, notasTecnicas, nombreTecnico, nombreUsuario, rolUsuario];
}

class ActualizarEstadoTicketEvent extends TicketEvent {
  final TicketEntity ticket; // ⚙️ Recibimos el equipo completo
  final EstadoTicket nuevoEstado;
  final String accionAuditoria;
  final String nombreUsuario;
  final String rolUsuario;
  // 🏷️ Trazabilidad por proceso (opcional, ver proceso_auditoria.dart).
  final ProcesoAuditoria? proceso;
  final HitoProceso? hito;
  final List<ProcesoAuditoria> habilita;

  const ActualizarEstadoTicketEvent({
    required this.ticket,
    required this.nuevoEstado,
    required this.accionAuditoria,
    required this.nombreUsuario,
    required this.rolUsuario,
    this.proceso,
    this.hito,
    this.habilita = const [],
  });

  @override
  List<Object?> get props => [ticket, nuevoEstado, accionAuditoria, nombreUsuario, rolUsuario, proceso, hito, habilita];
}

class SeleccionarTipoGarantiaEvent extends TicketEvent {
  final TipoGarantia tipo;

  const SeleccionarTipoGarantiaEvent(this.tipo);

  @override
  List<Object?> get props => [tipo];
}

/// Evento disparado para purgar el panel y volver al inicio
class ResetearRequerimientoEvent extends TicketEvent {
  // Un evento de reseteo no necesita payload
  @override
  List<Object?> get props => [];
}

class DictaminarGarantiaEvent extends TicketEvent {
  final TicketEntity ticket;
  final bool esGarantia; // true = Aprobado (Garantía válida), false = Rechazado (Pasa a cobro cliente)
  final String nombreUsuario;
  final String rolUsuario;

  const DictaminarGarantiaEvent({
    required this.ticket,
    required this.esGarantia,
    required this.nombreUsuario,
    required this.rolUsuario,
  });
}
class ProcesarFacturacionEvent extends TicketEvent {
  final String ticketId;
  final bool aprobado; // true = Facturado, false = Devuelto/Rechazado
  final String nombreUsuario;
  final String rolUsuario;
  final String? observaciones;

  const ProcesarFacturacionEvent({
    required this.ticketId,
    required this.aprobado,
    required this.nombreUsuario,
    required this.rolUsuario,
    this.observaciones,
  });

  @override
  List<Object?> get props => [
        ticketId, 
        aprobado, 
        nombreUsuario, 
        rolUsuario, 
        observaciones
      ];
}

// --------------------------------------------------------
// 🚀 EVENTOS DE DESPACHO LOGÍSTICO (CINTA DE SALIDA)
// --------------------------------------------------------

class ProcesarEntregaGuiaEvent extends TicketEvent {
  final TicketEntity ticket;
  final fp.PlatformFile guiaRemision;
  final String observacion;
  final String nombreUsuario;
  final String rolUsuario;

  const ProcesarEntregaGuiaEvent({
    required this.ticket,
    required this.guiaRemision,
    required this.observacion,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, guiaRemision, observacion, nombreUsuario, rolUsuario];
}

class ProcesarEntregaFacturaEvent extends TicketEvent {
  final TicketEntity ticket;
  final fp.PlatformFile factura;
  final String observacion;
  final String nombreUsuario;
  final String rolUsuario;

  const ProcesarEntregaFacturaEvent({
    required this.ticket,
    required this.factura,
    required this.observacion,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, factura, observacion, nombreUsuario, rolUsuario];
}

class IniciarTrabajoFisicoEvent extends TicketEvent {
  final TicketEntity ticket;
  final String nombreUsuario;
  final String rolUsuario;

  const IniciarTrabajoFisicoEvent({
    required this.ticket,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, nombreUsuario, rolUsuario];
}

class ReportarIncidenciaComercialEvent extends TicketEvent {
  final TicketEntity ticket;
  final String reporteComercial; // ⚙️ La variable solicitada
  final String nombreUsuario;
  final String rolUsuario;

  const ReportarIncidenciaComercialEvent({
    required this.ticket,
    required this.reporteComercial,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, reporteComercial, nombreUsuario, rolUsuario];
}

class DeclararNoRequiereComprasEvent extends TicketEvent {
  final TicketEntity ticket;
  final bool noRequiereCompras;
  final String? motivo;
  final String nombreUsuario;
  final String rolUsuario;

  const DeclararNoRequiereComprasEvent({
    required this.ticket,
    required this.noRequiereCompras,
    this.motivo,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, noRequiereCompras, motivo, nombreUsuario, rolUsuario];
}

class GuardarValidacionBodegaComprasEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<ItemDespachoBodegaEntity> items;
  final bool transferirABodega;
  final bool transferirDirectoATaller;
  final String nombreUsuario;
  final String rolUsuario;

  const GuardarValidacionBodegaComprasEvent({
    required this.ticket,
    required this.items,
    this.transferirABodega = false,
    this.transferirDirectoATaller = false,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, items, transferirABodega, transferirDirectoATaller, nombreUsuario, rolUsuario];
}

class SincronizarStockDespachoBodegaEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<ItemDespachoBodegaEntity> itemsActualizados;

  const SincronizarStockDespachoBodegaEvent({
    required this.ticket,
    required this.itemsActualizados,
  });

  @override
  List<Object?> get props => [ticket, itemsActualizados];
}

class RegistrarDespachoBodegaEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<ItemDespachoBodegaEntity> itemsActualizados;
  final RegistroDespachoEntity nuevoRegistro;
  final String nombreUsuario;
  final String rolUsuario;

  const RegistrarDespachoBodegaEvent({
    required this.ticket,
    required this.itemsActualizados,
    required this.nuevoRegistro,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, itemsActualizados, nuevoRegistro, nombreUsuario, rolUsuario];
}

// 📦 PICKING EN BODEGA (ver EstadoDespachoService)
class IniciarPickingEvent extends TicketEvent {
  final TicketEntity ticket;
  final String nombreUsuario;
  final String rolUsuario;

  const IniciarPickingEvent({
    required this.ticket,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, nombreUsuario, rolUsuario];
}

/// Cierra el picking (todo despachado y con evidencia) y pasa el ticket a
/// Proceso de Trabajo.
class FinalizarPickingEvent extends TicketEvent {
  final TicketEntity ticket;
  final String nombreUsuario;
  final String rolUsuario;

  const FinalizarPickingEvent({
    required this.ticket,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, nombreUsuario, rolUsuario];
}

/// Escribe en Firestore el estado de despacho deducido de los tickets que
/// aún no tienen el campo `estadoDespacho` (ticketId → estado).
class SincronizarEstadoDespachoEvent extends TicketEvent {
  final Map<String, String> estadosPorTicket;

  const SincronizarEstadoDespachoEvent(this.estadosPorTicket);

  @override
  List<Object?> get props => [estadosPorTicket];
}

class ActualizarEvidenciasDespachoEvent extends TicketEvent {
  final TicketEntity ticket;
  final String despachoId;
  final List<XFile> fotosEvidencias;
  final String nombreUsuario;
  final String rolUsuario;

  const ActualizarEvidenciasDespachoEvent({
    required this.ticket,
    required this.despachoId,
    required this.fotosEvidencias,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [
        ticket,
        despachoId,
        fotosEvidencias,
        nombreUsuario,
        rolUsuario,
      ];
}

// ==========================================
// MÓDULO DE PROCESO DE TRABAJO (TALLER)
// ==========================================
class AsignarTecnicosTrabajoEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<String> tecnicos;
  final String nombreUsuario;
  final String rolUsuario;

  const AsignarTecnicosTrabajoEvent({
    required this.ticket,
    required this.tecnicos,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, tecnicos, nombreUsuario, rolUsuario];
}

class GuardarDiagnosticoFallasEvent extends TicketEvent {
  final TicketEntity ticket;
  final List<DiagnosticoFallaEntity> fallas;
  final String nombreUsuario;
  final String rolUsuario;

  const GuardarDiagnosticoFallasEvent({
    required this.ticket,
    required this.fallas,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, fallas, nombreUsuario, rolUsuario];
}

class SubirCheckLiberacionEvent extends TicketEvent {
  final String ticketId;
  final ArchivoAdjunto archivo;
  final String nombreUsuario;
  final String rolUsuario;

  const SubirCheckLiberacionEvent({
    required this.ticketId,
    required this.archivo,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticketId, archivo, nombreUsuario, rolUsuario];
}

class SubirInformeTecnicoEvent extends TicketEvent {
  final TicketEntity ticket;
  final PlatformFile archivo;
  final String nombreUsuario;
  final String rolUsuario;

  const SubirInformeTecnicoEvent({
    required this.ticket,
    required this.archivo,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, archivo, nombreUsuario, rolUsuario];
}

class AsignarTecnicoRecepcionBodegaEvent extends TicketEvent {
  final TicketEntity ticket;
  final String tecnicoId;
  final String tecnicoNombre;
  final String nombreSupervisor;
  final String rolSupervisor;
  final String? ordenId;
  // 📦 Picking que se envía a retirar (cada retiro = un picking). null solo
  // en tickets antiguos sin pickings registrados.
  final String? pickingId;

  const AsignarTecnicoRecepcionBodegaEvent({
    required this.ticket,
    required this.tecnicoId,
    required this.tecnicoNombre,
    required this.nombreSupervisor,
    required this.rolSupervisor,
    this.ordenId,
    this.pickingId,
  });

  @override
  List<Object?> get props => [ticket, tecnicoId, tecnicoNombre, nombreSupervisor, rolSupervisor, ordenId, pickingId];
}

/// 🚫 Anula una orden de retiro pendiente (motivo obligatorio). Su picking
/// vuelve a quedar listo para retiro.
class AnularOrdenRecepcionEvent extends TicketEvent {
  final TicketEntity ticket;
  final String ordenId;
  final String motivo;
  final String nombreUsuario;
  final String rolUsuario;

  const AnularOrdenRecepcionEvent({
    required this.ticket,
    required this.ordenId,
    required this.motivo,
    required this.nombreUsuario,
    required this.rolUsuario,
  });

  @override
  List<Object?> get props => [ticket, ordenId, motivo, nombreUsuario, rolUsuario];
}

class ConfirmarRecepcionRepuestosTecnicoEvent extends TicketEvent {
  final TicketEntity ticket;
  final String ordenId;
  final List<ItemRecepcionRepuestoEntity> itemsValidados;
  final String nombreTecnico;
  final String rolTecnico;
  final String? observacion;
  // 📸 Evidencia obligatoria del retiro.
  final List<XFile> fotosHojaFirmada;
  final List<XFile> fotosMateriales;

  const ConfirmarRecepcionRepuestosTecnicoEvent({
    required this.ticket,
    required this.ordenId,
    required this.itemsValidados,
    required this.nombreTecnico,
    required this.rolTecnico,
    this.observacion,
    required this.fotosHojaFirmada,
    required this.fotosMateriales,
  });

  @override
  List<Object?> get props =>
      [ticket, ordenId, itemsValidados, nombreTecnico, rolTecnico, observacion, fotosHojaFirmada, fotosMateriales];
}

class ValidarMaterialesRecibidosSupervisorEvent extends TicketEvent {
  final TicketEntity ticket;
  final String nombreSupervisor;
  final String rolSupervisor;

  const ValidarMaterialesRecibidosSupervisorEvent({
    required this.ticket,
    required this.nombreSupervisor,
    required this.rolSupervisor,
  });

  @override
  List<Object?> get props => [ticket, nombreSupervisor, rolSupervisor];
}

class ValidarConsumoOrdenTallerEvent extends TicketEvent {
  final TicketEntity ticket;
  final String ordenId;
  final String nombreSupervisor;
  final String rolSupervisor;

  const ValidarConsumoOrdenTallerEvent({
    required this.ticket,
    required this.ordenId,
    required this.nombreSupervisor,
    required this.rolSupervisor,
  });

  @override
  List<Object?> get props => [ticket, ordenId, nombreSupervisor, rolSupervisor];
}

// ==========================================
// MODULO ADMIN: CAMBIO DE ESTADO MANUAL SIN RESTRICCIONES
// ==========================================
// Via explicita para mover un ticket de cualquier estado a cualquier otro,
// resetear los hitos de costos/compras, o corregir cualquier otro campo
// (via camposExtra). Queda auditado siempre con motivo + quien lo hizo.
// A diferencia del resto de eventos, esta via NO pasa por las protecciones
// de actualizarTicket() -- usa actualizarCampos() sin restricciones.
class ForzarCambioEstadoAdminEvent extends TicketEvent {
  final TicketEntity ticket;
  final EstadoTicket nuevoEstado;
  final String motivo;
  final String nombreAdmin;
  final String rolAdmin;
  final bool resetearCostos;
  final bool resetearCompras;
  final String? nuevoCodigoProyecto; // null = no tocar el campo
  final Map<String, dynamic>? camposExtra; // via de escape para cualquier otro campo

  const ForzarCambioEstadoAdminEvent({
    required this.ticket,
    required this.nuevoEstado,
    required this.motivo,
    required this.nombreAdmin,
    required this.rolAdmin,
    this.resetearCostos = false,
    this.resetearCompras = false,
    this.nuevoCodigoProyecto,
    this.camposExtra,
  });

  @override
  List<Object?> get props => [
        ticket,
        nuevoEstado,
        motivo,
        nombreAdmin,
        rolAdmin,
        resetearCostos,
        resetearCompras,
        nuevoCodigoProyecto,
        camposExtra,
      ];
}
