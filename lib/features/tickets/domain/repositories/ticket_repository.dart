// lib/features/tickets/domain/repositories/ticket_repository.dart

import 'package:dartz/dartz.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/errors/failures.dart';
import '../entities/archivo_adjunto.dart';
import '../entities/cliente_entity.dart';
import '../entities/evento_auditoria_entity.dart';
import '../entities/origen_inspeccion.dart';
import '../entities/ticket_entity.dart';
import '../entities/cambio_venta_repuesto.dart';
import '../entities/cambio_despacho.dart';
import '../entities/cambio_mantenimiento_interno.dart';
import '../entities/cambio_taller.dart';
import 'dart:io';
import 'dart:typed_data';
import '../../../../core/enum/segmento_operativo.dart';

abstract class ITicketRepository {
  Future<Either<Failure, List<ClienteEntity>>> obtenerClientes();
  Future<Either<Failure, List<TicketEntity>>> obtenerTickets(SegmentoOperativo segmento);
  Future<Either<Failure, TicketEntity>> crearTicket(TicketEntity ticket);
  
  // ✅ EL ÚNICO CONDUCTO DE ACTUALIZACIÓN PERMITIDO
  Future<Either<Failure, TicketEntity>> actualizarTicket(TicketEntity ticket);
  // Lee UN ticket tal como está hoy en el servidor (no la copia en memoria del bloc).
  Future<Either<Failure, TicketEntity>> obtenerTicketPorId(String ticketId);
  // NUEVO: escritura parcial por campos (ver ITicketRepository / datasource).
  Future<Either<Failure, TicketEntity>> actualizarCampos(String ticketId, Map<String, dynamic> campos);
  // NUEVO: escritura parcial con candado de estado (ver datasource).
  Future<Either<Failure, void>> actualizarCamposConGuardaEstado({
    required String ticketId,
    required Map<String, dynamic> campos,
    required List<String> estadosPermitidos,
  });
  // NUEVO: validación simple de Despacho Bodega (ver datasource).
  Future<Either<Failure, TicketEntity>> actualizarCamposConGuardaValidacionSimpleBodega({
    required String ticketId,
    required Map<String, dynamic> campos,
  });

  // NUEVO: evidencias de despacho de bodega + descuento automatico de
  // stock (ver datasource / ticket_bloc._onActualizarEvidenciasDespacho).
  // Las fotos se agregan al despacho tal como está en el servidor.
  Future<Either<Failure, TicketEntity>> guardarEvidenciasDespachoConDescuentoStock({
    required String ticketId,
    required String despachoId,
    required List<String> fotosNuevas,
    required Map<String, dynamic> campos,
    required bool liberarReserva,
  });

  // NUEVO: reserva de stock (Caracol) -- ver datasource.
  Future<Either<Failure, void>> guardarEvaluacionTecnicaConReservaStock({
    required TicketEntity ticket,
    required List<Map<String, dynamic>> itemsAReservar,
  });

  // 🛠️ Mantenimiento interno: igual (aparta stock en la misma transacción)
  // y además [ajustarConStock] decide el ticket a guardar con el stock neto
  // ACTUAL (código en MAYÚSCULAS → disponible − apartado, antes de
  // apartar). Devuelve el ticket guardado.
  Future<Either<Failure, TicketEntity>> guardarEvaluacionConReservaYDestino({
    required TicketEntity ticket,
    required List<Map<String, dynamic>> itemsAReservar,
    required TicketEntity Function(Map<String, double> stockNeto) ajustarConStock,
  });

  Future<Either<Failure, void>> actualizarCamposConGuardaEstadoYAjusteReserva({
    required String ticketId,
    required Map<String, dynamic> campos,
    required List<String> estadosPermitidos,
    required List<Map<String, dynamic>> repuestosTallerNuevos,
  });

  Future<Either<Failure, void>> anularTicketConLiberacionReserva({
    required TicketEntity ticket,
  });

  /// Al cerrar Proceso de Trabajo: libera de la reserva lo que quedó apartado
  /// sin despachar. Idempotente (nunca libera dos veces).
  Future<Either<Failure, void>> liberarReservaPendiente({required String ticketId});

  /// Reserva OFICIAL: suma lo pendiente del ticket a `stockReservadoAprobado`
  /// y lo marca (`reservaAprobadaAplicada` + fecha). Idempotente (nunca suma
  /// dos veces). Quién y cuándo lo decide `ReservaAprobadaService`.
  Future<Either<Failure, void>> aplicarReservaAprobada({required String ticketId});

  /// Tickets activos (no anulados ni finalizados) en tiempo real.
  Stream<Either<Failure, List<TicketEntity>>> escucharTicketsActivos();

  /// Todos los tickets en tiempo real, del último al primero.
  Stream<Either<Failure, List<TicketEntity>>> escucharTickets();

  
  Future<Either<Failure, TicketEntity>> notificarYGenerarActa(TicketEntity ticket);
  // Añade esta línea dentro de tu abstract class TicketRepository:
Future<Either<Failure, String>> subirActaPdfStorage(String ticketId, Uint8List pdfBytes);
  // Añadir en ITicketRepository
  Future<Either<Failure, String>> subirEvidencia(XFile file, String ticketId);
  /// Sube un archivo a `tickets/{ticketId}/{carpeta}/` y devuelve su URL
  /// (código nuevo: sin XFile en el dominio).
  Future<Either<Failure, String>> subirArchivoAdjunto(
    ArchivoAdjunto archivo,
    String ticketId,
    String carpeta, {
    // Recibe el avance (0 a 1); si devuelve false, la subida se cancela.
    bool Function(double avance)? alAvanzar,
  });
  Future<Either<Failure, Uint8List>> generarActaPdf({
    required TicketEntity ticket,
    required String tipoRequerimiento,
    required String descripcion,
    required List<XFile> evidencias,
  });
  Future<Either<Failure, String>> subirArchivoDocumental(PlatformFile archivo, String ticketId, String subcarpeta);
  // 🔧 NUEVO CONTRATO COMERCIAL
  Future<Either<Failure, String>> subirDocumentoComercial(String ticketId, PlatformFile archivo, String tipoDocumento);
  Future<Either<Failure, String>> subirOrdenCompra(XFile file, String ticketId);
  Future<Either<Failure, String>> subirOrdenVenta(XFile file, String ticketId);
  Future<Either<Failure, void>> anularTicket(String ticketId, Map<String, dynamic> data);
  Stream<String?> escucharEstadoProcesamientoExcel(String ticketId);

  // 🛒 Venta de Repuesto: relee el ticket dentro de una transacción, le
  // aplica la regla [aplicar] (use case) y guarda solo lo que cambió
  // (líneas, estado, auditoría y enlaces de Compras). Si [aplicar] lanza
  // CambioVentaRechazado → ValidationFailure. Devuelve el ticket guardado.
  Future<Either<Failure, TicketEntity>> actualizarVentaRepuestoEnTransaccion({
    required String ticketId,
    required CambioVentaRepuesto Function(TicketEntity actual) aplicar,
  });

  // 🛠️ Mantenimiento interno: igual, pero guarda el mantenimiento, los
  // repuestos de despacho, los de la evaluación y el estado del ticket que
  // devuelve [aplicar]. Si [aplicar] lanza CambioMantenimientoRechazado →
  // ValidationFailure.
  Future<Either<Failure, TicketEntity>> actualizarMantenimientoEnTransaccion({
    required String ticketId,
    required CambioMantenimientoInterno Function(TicketEntity actual) aplicar,
  });

  // 📦 Compras y Bodega en paralelo: igual, y guarda solo lo que [aplicar]
  // devuelve. Si lanza CambioDespachoRechazado → ValidationFailure.
  Future<Either<Failure, TicketEntity>> actualizarDespachoEnTransaccion({
    required String ticketId,
    required CambioDespacho Function(TicketEntity actual) aplicar,
  });

  // 🔧 Proceso de Trabajo: igual que el despacho.
  Future<Either<Failure, TicketEntity>> actualizarTallerEnTransaccion({
    required String ticketId,
    required CambioTaller Function(TicketEntity actual) aplicar,
  });

  // ✅ Guarda el enlace del check de liberación y su evento, sin tocar el
  // resto del ticket. Devuelve el ticket como quedó en el servidor.
  Future<Either<Failure, TicketEntity>> guardarCheckLiberacion(
    String ticketId,
    String url,
    EventoAuditoriaEntity evento,
  );

  // 🛠️ Maquinaria 3a: OT abierta (no anulada ni finalizada) de correctivo con
  // origen de inspección, de esa serie; la de id mayor. Null si no hay ninguna.
  Future<Either<Failure, TicketEntity?>> buscarOtAbiertaPorSerie(String serie);

  // 🛠️ Maquinaria 3a: guarda el origen de inspección de la OT, el evento de
  // auditoría y las URLs de evidencia en una sola escritura.
  Future<Either<Failure, void>> actualizarOrigenInspeccion(
    String ticketId,
    OrigenInspeccion origen,
    EventoAuditoriaEntity evento, {
    List<String> fotosUrls = const [],
    List<String> videosUrls = const [],
  });
}