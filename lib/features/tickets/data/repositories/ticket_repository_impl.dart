// lib/features/tickets/data/repositories/ticket_repository_impl.dart

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aquaspot_postventa/core/services/lectura_servidor.dart';
import 'package:dartz/dartz.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/archivo_adjunto.dart';
import '../../domain/entities/cliente_entity.dart';
import '../../domain/entities/evento_auditoria_entity.dart';
import '../../domain/entities/origen_inspeccion.dart';
import '../../domain/entities/ticket_entity.dart';
import '../../domain/repositories/ticket_repository.dart';
import '../datasources/webhook_remote_datasource.dart';
import '../models/ticket_model.dart';
import '../models/evento_auditoria_model.dart';
import '../models/linea_repuesto_venta_model.dart';
import '../../domain/entities/cambio_venta_repuesto.dart';
import '../../domain/entities/cambio_mantenimiento_interno.dart';
import '../../domain/entities/cambio_despacho.dart';
import '../../domain/entities/cambio_taller.dart';
import '../../../fallas/data/models/metrica_falla_model.dart';
import '../models/evidencia_trabajo_model.dart';
import '../models/orden_recepcion_repuestos_model.dart';
import '../models/GestionComprasModel.dart';
import '../models/item_despacho_bodega_model.dart';
import '../models/registro_despacho_model.dart';
import '../models/tiempos_operativos_model.dart';
import '../models/mantenimiento_interno_model.dart';
import '../models/repuesto_registrado_model.dart';
import '../datasources/storage_remote_datasource.dart';
import '../../../../core/enum/segmento_operativo.dart';
import '../../../../core/services/pdf_service.dart';
import '../datasources/ticket_remote_datasource.dart';
import 'dart:typed_data';


class TicketRepositoryImpl implements ITicketRepository {
  final TicketRemoteDataSource firebaseDataSource;
  final WebhookRemoteDataSource webhookDataSource;
  final StorageRemoteDataSource storageDataSource;
  final NetworkInfo networkInfo;
  final PdfService pdfService;

TicketRepositoryImpl({
    required this.firebaseDataSource,
    required this.webhookDataSource,
    required this.storageDataSource,
    required this.networkInfo, // ⚙️ Lo agregamos al constructor
    required this.pdfService,
  });

  // --- Subrutina de Conversión Universal ---
 TicketModel _entityToModel(TicketEntity entity) {
    // Usamos el Factory constructor que ya tenemos en el modelo
    // Esto garantiza que todas las variables (incluyendo las nuevas) se mapeen correctamente.
    return TicketModel.fromEntity(entity);
  }
  // --- Operaciones CRUD ---


@override
  Stream<String?> escucharEstadoProcesamientoExcel(String ticketId) {
    return FirebaseFirestore.instance
        .collection('tickets')
        .doc(ticketId)
        .snapshotsDeServidor()
        .map((snapshot) {
          if (!snapshot.exists || snapshot.data() == null) return null;
          // Extraemos estrictamente la variable de estado inyectada por el motor Node.js
          return snapshot.data()!['estadoProcesamientoExcel'] as String?;
        });
  }

@override
Future<Either<Failure, void>> anularTicket(String ticketId, Map<String, dynamic> data) async {
  try {
    await firebaseDataSource.anularTicket(ticketId, data);
    return const Right(null); // Retornamos éxito (vacío porque solo actualizamos)
  } on ServerException catch (e) {
    return Left(ServerFailure(e.message));
  } catch (e) {
    return Left(ServerFailure('Error inesperado: $e'));
  }
}

@override
  Future<Either<Failure, String>> subirDocumentoComercial(
      String ticketId, PlatformFile archivo, String tipoDocumento) async {
    try {
      // 🔌 Pasamos la señal hacia la capa de datos externa
      final url = await firebaseDataSource.subirDocumentoComercial(ticketId, archivo, tipoDocumento);
      return Right(url);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure('Fallo catastrófico en la válvula de subida comercial: $e'));
    }
  }

  @override
  Future<Either<Failure, List<ClienteEntity>>> obtenerClientes() async {
    if (await networkInfo.isConnected) {
      try {
        final modelos = await firebaseDataSource.obtenerClientes();
        return Right(modelos.cast<ClienteEntity>()); 
      } on ServerException {
        return const Left(ServerFailure('Error al leer la matriz de clientes desde el servidor.'));
      }
    } else {
      return const Left(NetworkFailure('Sin conexión a internet en el campamento.'));
    }
  }

  // En lib/features/tickets/data/repositories/ticket_repository_impl.dart
  
  @override
  Future<Either<Failure, String>> subirArchivoDocumental(PlatformFile archivo, String ticketId, String subcarpeta) async {
    try {
      final url = await firebaseDataSource.subirArchivoDocumental(archivo, ticketId, subcarpeta);
      return Right(url);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }


@override
  Future<Either<Failure, Uint8List>> generarActaPdf({
    required TicketEntity ticket,
    required String tipoRequerimiento,
    required String descripcion,
    required List<XFile> evidencias, // Mantenemos la tubería en File (dart:io)
  }) async {
    try {
      // Delegamos toda la lógica gráfica a tu clase especializada
      final Uint8List pdfBytes = await pdfService.generateActaRecepcion(
        ticket: ticket,
        tipoRequerimiento: tipoRequerimiento,
        evidencias: evidencias,
      );

      // Control de calidad post-fabricación
      if (pdfBytes.isEmpty) {
         return Left(ServerFailure('Falla mecánica: El servicio PDF devolvió un flujo de bytes vacío.'));
      }

      // Despacho exitoso hacia el UseCase -> BLoC
      return Right(pdfBytes);

    } catch (e) {
      // Cualquier excepción de memoria, formato corrupto o fallo de la librería 'pdf' queda atrapada aquí.
      return Left(ServerFailure('Colapso en el renderizado del PDF: ${e.toString()}'));
    }
  }



@override
// 🔧 CABLEADO CORREGIDO: Sin llaves {}, sin el '?' y con el nombre estándar
Future<Either<Failure, List<TicketEntity>>> obtenerTickets(SegmentoOperativo segmento) async {
  try {
    // 🔌 Conexión directa y sólida al DataSource
    final modelos = await firebaseDataSource.obtenerTickets(segmento);
    // FIX: sin este .cast<TicketEntity>() la lista sigue siendo, en tiempo
    // de ejecucion, una List<TicketModel> real (aunque el campo se declare
    // como List<TicketEntity>). Eso hace que cualquier .firstWhere(orElse:
    // () => algunTicketEntity) sobre state.tickets/state.historial explote
    // en runtime con un TypeError de covarianza en cuanto ese 'orElse' se
    // invoca de verdad. Mismo patron que ya se usaba para obtenerClientes.
    return Right(modelos.cast<TicketEntity>());
  } on ServerException catch (e) {
    return Left(ServerFailure(e.message));
  } catch (e) {
    return Left(ServerFailure('Error inesperado al leer el historial SCADA: $e'));
  }
}

  @override
  Future<Either<Failure, String>> subirActaPdfStorage(String ticketId, Uint8List pdfBytes) async {
    try {
      // remoteDataSource es la instancia que ya tienes inyectada en tu clase
      final url = await firebaseDataSource.subirActaPdfStorage(ticketId, pdfBytes);
      return Right(url);
    } catch (e) {
      return Left(ServerFailure("Hubo un error en subir el pdf"));
    }
  }


  @override
  Future<Either<Failure, String>> subirArchivoAdjunto(
    ArchivoAdjunto archivo,
    String ticketId,
    String carpeta, {
    bool Function(double avance)? alAvanzar,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('Operación abortada: No hay conexión a internet para subir archivos pesados.'));
    }
    try {
      return Right(await storageDataSource.subirBytes(
        bytes: archivo.bytes,
        nombre: archivo.nombre,
        tipoContenido: archivo.tipoContenido,
        ticketId: ticketId,
        carpeta: carpeta,
        alAvanzar: alAvanzar,
      ));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure('Fallo catastrófico del sistema de archivos: $e'));
    }
  }

  @override
  Future<Either<Failure, String>> subirEvidencia(XFile file, String ticketId) async {
    // 1. Verificación de enlace de red (telemetría)
    if (await networkInfo.isConnected) {
      try {
        // 2. Disparamos la subida a través del DataSource
        final urlDescarga = await storageDataSource.subirEvidencia(file, ticketId);
        return Right(urlDescarga); // Éxito: Retornamos la URL
      } on ServerException catch (e) {
        // Fallo en Firebase
        return Left(ServerFailure(e.message ?? 'Error en la transmisión de datos al bucket.'));
      } catch (e) {
        // Fallo crítico no esperado
        return Left(ServerFailure('Fallo catastrófico del sistema de archivos: $e'));
      }
    } else {
      // Sin internet (Campamento off-grid)
      return const Left(NetworkFailure('Operación abortada: No hay conexión a internet para subir archivos pesados.'));
    }
  }

  // En TicketRepositoryImpl
@override
Future<Either<Failure, String>> subirOrdenVenta(XFile file, String ticketId) async {
  try {
    final url = await firebaseDataSource.subirOrdenVenta(file, ticketId);
    return Right(url);
  } catch (e) {
    return Left(ServerFailure(e.toString()));
  }
}

@override
Future<Either<Failure, String>> subirOrdenCompra(XFile file, String ticketId) async {
  try {
    final url = await firebaseDataSource.subirOrdenCompra(file, ticketId);
    return Right(url);
  } catch (e) {
    return Left(ServerFailure(e.toString()));
  }
}


  @override
  Future<Either<Failure, TicketEntity>> crearTicket(TicketEntity ticket) async {
    if (await networkInfo.isConnected) {
      try {
        final ticketModel = _entityToModel(ticket);
        final resultado = await firebaseDataSource.crearTicket(ticketModel);
        return Right(resultado);
      } catch (e) { 
        print("🚨 ERROR CRUDO EN REPOSITORIO (CREAR): ${e.toString()}");
        return Left(ServerFailure(e.toString()));
      }
    } else {
      return const Left(NetworkFailure('Operación abortada: No hay señal de red.'));
    }
  }

  // ✅ CANAL UNIFICADO PARA TODAS LAS ACTUALIZACIONES (Evaluación, Recepción, etc.)
  @override
  Future<Either<Failure, TicketEntity>> actualizarTicket(TicketEntity ticket) async {
    if (await networkInfo.isConnected) {
      try {
        final ticketModel = _entityToModel(ticket);
        final resultado = await firebaseDataSource.actualizarTicket(ticketModel);
        return Right(resultado);
      } catch (e) {
        print("🚨 ERROR CRUDO EN REPOSITORIO (ACTUALIZAR): ${e.toString()}");
        return Left(ServerFailure('Fallo de sincronización: No se pudo actualizar el estado del equipo. Error: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operación abortada: No hay señal de red.'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity>> obtenerTicketPorId(String ticketId) async {
    if (await networkInfo.isConnected) {
      try {
        return Right(await firebaseDataSource.obtenerTicketPorId(ticketId));
      } catch (e) {
        return Left(ServerFailure('No se pudo leer el ticket: $e'));
      }
    } else {
      return const Left(NetworkFailure('No hay señal de red.'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarCampos(String ticketId, Map<String, dynamic> campos) async {
    if (await networkInfo.isConnected) {
      try {
        final resultado = await firebaseDataSource.actualizarCampos(ticketId, campos);
        return Right(resultado);
      } catch (e) {
        print("🚨 ERROR CRUDO EN REPOSITORIO (ACTUALIZAR CAMPOS): ${e.toString()}");
        return Left(ServerFailure('Fallo de sincronizacion parcial: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity>> guardarCheckLiberacion(
    String ticketId,
    String url,
    EventoAuditoriaEntity evento,
  ) =>
      actualizarCampos(ticketId, {
        'urlCheckLiberacion': url,
        'historialEventos': FieldValue.arrayUnion([EventoAuditoriaModel.fromEntity(evento).toJson()]),
      });

  @override
  Future<Either<Failure, void>> actualizarCamposConGuardaEstado({
    required String ticketId,
    required Map<String, dynamic> campos,
    required List<String> estadosPermitidos,
  }) async {
    if (await networkInfo.isConnected) {
      try {
        await firebaseDataSource.actualizarCamposConGuardaEstado(
          ticketId: ticketId,
          campos: campos,
          estadosPermitidos: estadosPermitidos,
        );
        return const Right(null);
      } catch (e) {
        print("🚨 ERROR CRUDO EN REPOSITORIO (GUARDA DE ESTADO): ${e.toString()}");
        return Left(ServerFailure('No se pudo guardar el requerimiento: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarCamposConGuardaValidacionSimpleBodega({
    required String ticketId,
    required Map<String, dynamic> campos,
  }) async {
    if (await networkInfo.isConnected) {
      try {
        final resultado = await firebaseDataSource.actualizarCamposConGuardaValidacionSimpleBodega(
          ticketId: ticketId,
          campos: campos,
        );
        return Right(resultado);
      } catch (e) {
        print("🚨 ERROR CRUDO EN REPOSITORIO (VALIDACION SIMPLE BODEGA): ${e.toString()}");
        return Left(ServerFailure(e is ServerException ? e.message : 'No se pudo validar el despacho: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity>> guardarEvidenciasDespachoConDescuentoStock({
    required String ticketId,
    required String despachoId,
    required List<String> fotosNuevas,
    required Map<String, dynamic> campos,
    required bool liberarReserva,
  }) async {
    if (await networkInfo.isConnected) {
      try {
        return Right(await firebaseDataSource.guardarEvidenciasDespachoConDescuentoStock(
          ticketId: ticketId,
          despachoId: despachoId,
          fotosNuevas: fotosNuevas,
          campos: campos,
          liberarReserva: liberarReserva,
        ));
      } catch (e) {
        print("🚨 ERROR CRUDO EN REPOSITORIO (DESCUENTO DE STOCK): ${e.toString()}");
        return Left(ServerFailure('No se pudo guardar la evidencia con descuento de stock: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Future<Either<Failure, void>> guardarEvaluacionTecnicaConReservaStock({
    required TicketEntity ticket,
    required List<Map<String, dynamic>> itemsAReservar,
  }) async {
    if (await networkInfo.isConnected) {
      try {
        final ticketModel = _entityToModel(ticket);
        await firebaseDataSource.guardarEvaluacionTecnicaConReservaStock(
          ticket: ticketModel,
          itemsAReservar: itemsAReservar,
        );
        return const Right(null);
      } catch (e) {
        print("🚨 ERROR CRUDO EN REPOSITORIO (RESERVA EVALUACION TECNICA): ${e.toString()}");
        return Left(ServerFailure('No se pudo guardar la evaluacion tecnica con reserva de stock: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity>> guardarEvaluacionConReservaYDestino({
    required TicketEntity ticket,
    required List<Map<String, dynamic>> itemsAReservar,
    required TicketEntity Function(Map<String, double> stockNeto) ajustarConStock,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
    try {
      final guardado = await firebaseDataSource.guardarEvaluacionTecnicaConReservaStock(
        ticket: _entityToModel(ticket),
        itemsAReservar: itemsAReservar,
        ajustarConStock: (stock) => _entityToModel(ajustarConStock(stock)),
      );
      return Right(guardado);
    } catch (e) {
      return Left(ServerFailure('No se pudo guardar la evaluacion tecnica con reserva de stock: $e'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarVentaRepuestoEnTransaccion({
    required String ticketId,
    required CambioVentaRepuesto Function(TicketEntity actual) aplicar,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('Sin conexión a internet.'));
    }
    try {
      final guardado = await firebaseDataSource.actualizarEnTransaccion(
        ticketId: ticketId,
        // Firestore solo en data: modelos a JSON y auditoría/enlaces con arrayUnion.
        calcular: (actual) {
          final cambio = aplicar(actual);
          final campos = <String, dynamic>{
            if (cambio.lineas != null)
              'lineasRepuestoVenta': cambio.lineas!.map((l) => LineaRepuestoVentaModel.fromEntity(l).toJson()).toList(),
            if (cambio.urlGuiaRemision != null) 'urlGuiaRemision': cambio.urlGuiaRemision,
            if (cambio.urlFactura != null) 'urlFactura': cambio.urlFactura,
            if (cambio.estadoNuevo != null) 'estadoActual': cambio.estadoNuevo!.name,
            if (cambio.evento != null)
              'historialEventos': FieldValue.arrayUnion([EventoAuditoriaModel.fromEntity(cambio.evento!).toJson()]),
            if (cambio.cambiosMateriales.isNotEmpty)
              'historialCambiosMateriales': FieldValue.arrayUnion(cambio.cambiosMateriales.map((c) => c.toJson()).toList()),
            if (cambio.urlsCotizacionComprasNuevas.isNotEmpty)
              'urlsCotizacionCompras': FieldValue.arrayUnion(cambio.urlsCotizacionComprasNuevas),
          };
          // Repuestos con código recién creado por Costos → inventario con stock 0.
          final ahora = Timestamp.now();
          final inventarioNuevos = [
            for (final r in cambio.inventarioNuevos)
              {
                'codigo': r.codigo,
                'descripcion': r.descripcion,
                'stockDisponible': 0.0,
                'stockReservado': 0.0,
                'stockReservadoAprobado': 0.0,
                'unidad': r.unidad,
                'ubicacion': null,
                'fechaActualizacion': ahora,
              },
          ];
          return (campos: campos, inventarioNuevos: inventarioNuevos, reservas: const <String, double>{});
        },
      );
      return Right(guardado);
    } on CambioVentaRechazado catch (e) {
      return Left(ValidationFailure(e.mensaje));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure('No se pudo guardar el requerimiento: $e'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarMantenimientoEnTransaccion({
    required String ticketId,
    required CambioMantenimientoInterno Function(TicketEntity actual) aplicar,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('Sin conexión a internet.'));
    }
    try {
      final guardado = await firebaseDataSource.actualizarEnTransaccion(
        ticketId: ticketId,
        calcular: (actual) {
          final cambio = aplicar(actual);
          final t = cambio.ticket;
          final campos = <String, dynamic>{
            if (t.mantenimientoInterno != null)
              'mantenimientoInterno': MantenimientoInternoModel.toJson(t.mantenimientoInterno!),
            'itemsDespachoBodega': t.itemsDespachoBodega.map((e) => ItemDespachoBodegaModel.fromEntity(e).toJson()).toList(),
            if (t.evaluacionTecnica != null)
              'evaluacionTecnica.repuestosTaller':
                  t.evaluacionTecnica!.repuestosTaller.map((r) => RepuestoRegistradoModel.fromEntity(r).toJson()).toList(),
            if (t.estadoActual != actual.estadoActual) 'estadoActual': t.estadoActual.name,
            'historialEventos': FieldValue.arrayUnion([EventoAuditoriaModel.fromEntity(cambio.evento).toJson()]),
          };
          final ahora = Timestamp.now();
          final inventarioNuevos = [
            for (final r in cambio.inventarioNuevos)
              {
                'codigo': r.codigo,
                'descripcion': r.descripcion,
                'stockDisponible': 0.0,
                'stockReservado': 0.0,
                'stockReservadoAprobado': 0.0,
                'unidad': r.unidad,
                'ubicacion': null,
                'fechaActualizacion': ahora,
              },
          ];
          return (campos: campos, inventarioNuevos: inventarioNuevos, reservas: cambio.reservas);
        },
      );
      return Right(guardado);
    } on CambioMantenimientoRechazado catch (e) {
      return Left(ValidationFailure(e.mensaje));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure('No se pudo guardar el requerimiento: $e'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarDespachoEnTransaccion({
    required String ticketId,
    required CambioDespacho Function(TicketEntity actual) aplicar,
  }) =>
      _enTransaccion(ticketId, (actual) {
        final c = aplicar(actual);
        return {
        if (c.items != null)
          'itemsDespachoBodega': c.items!.map((i) => ItemDespachoBodegaModel.fromEntity(i).toJson()).toList(),
        if (c.despachoNuevo != null)
          'historialDespachos': FieldValue.arrayUnion([RegistroDespachoModel.fromEntity(c.despachoNuevo!).toJson()]),
        if (c.tiempos != null) 'tiemposOperativos': TiemposOperativosModel.fromEntity(c.tiempos!).toJson(),
        if (c.gestionCompras != null) ...{
          'gestionCompras': GestionComprasModel.fromEntity(c.gestionCompras!).toJson(),
          'isComprasCompletado': true,
        },
        if (c.estadoNuevo != null) 'estadoActual': c.estadoNuevo!.name,
        if (c.estadoDespacho != null) 'estadoDespacho': c.estadoDespacho,
        if (c.pickingIniciado != null) ...{
          'pickingIniciadoPor': c.pickingIniciado!.nombre,
          'pickingIniciadoEn': Timestamp.fromDate(c.pickingIniciado!.fecha),
        },
        if (c.pickingFinalizado != null) ...{
          'pickingFinalizadoPor': c.pickingFinalizado!.nombre,
          'pickingFinalizadoEn': Timestamp.fromDate(c.pickingFinalizado!.fecha),
        },
        if (c.evento != null)
          'historialEventos': FieldValue.arrayUnion([EventoAuditoriaModel.fromEntity(c.evento!).toJson()]),
        };
      });

  @override
  Future<Either<Failure, TicketEntity>> actualizarTallerEnTransaccion({
    required String ticketId,
    required CambioTaller Function(TicketEntity actual) aplicar,
  }) =>
      _enTransaccion(ticketId, (actual) {
        final c = aplicar(actual);
        return {
          if (c.ordenes != null)
            'ordenesRecepcion': c.ordenes!.map((o) => OrdenRecepcionRepuestosModel.fromEntity(o).toJson()).toList(),
          if (c.materialesValidados != null) ...{
            'materialesValidadosEnTaller': true,
            'supervisorValidoMateriales': c.materialesValidados!.supervisor,
            'fechaValidacionMaterialesTaller': Timestamp.fromDate(c.materialesValidados!.fecha),
          },
          if (c.iniciaTrabajo) 'trabajoIniciado': true,
          if (c.tiempos != null) 'tiemposOperativos': TiemposOperativosModel.fromEntity(c.tiempos!).toJson(),
          if (c.evidencia != null) 'evidenciaTrabajo': EvidenciaTrabajoModel.fromEntity(c.evidencia!).toJson(),
          if (c.tecnicos != null) 'tecnicosAsignados': c.tecnicos,
          if (c.diagnostico != null) ...{
            'diagnosticoFallas': c.diagnostico!.fallas.map((f) => DiagnosticoFallaModel.fromEntity(f).toJson()).toList(),
            if (c.diagnostico!.ronda != null) 'rondaDiagnosticoFallas': c.diagnostico!.ronda,
          },
          if (c.urlInformeTecnico != null) 'urlInformeTecnico': c.urlInformeTecnico,
          if (c.estadoNuevo != null) 'estadoActual': c.estadoNuevo!.name,
          if (c.evento != null)
            'historialEventos': FieldValue.arrayUnion([EventoAuditoriaModel.fromEntity(c.evento!).toJson()]),
        };
      });

  /// Relee el ticket, calcula [campos] sobre él y escribe solo eso.
  Future<Either<Failure, TicketEntity>> _enTransaccion(
    String ticketId,
    Map<String, dynamic> Function(TicketEntity actual) campos,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('Sin conexión a internet.'));
    }
    try {
      return Right(await firebaseDataSource.actualizarEnTransaccion(
        ticketId: ticketId,
        calcular: (actual) =>
            (campos: campos(actual), inventarioNuevos: const [], reservas: const <String, double>{}),
      ));
    } on CambioDespachoRechazado catch (e) {
      return Left(ValidationFailure(e.mensaje));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure('No se pudo guardar el requerimiento: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> actualizarCamposConGuardaEstadoYAjusteReserva({
    required String ticketId,
    required Map<String, dynamic> campos,
    required List<String> estadosPermitidos,
    required List<Map<String, dynamic>> repuestosTallerNuevos,
  }) async {
    if (await networkInfo.isConnected) {
      try {
        await firebaseDataSource.actualizarCamposConGuardaEstadoYAjusteReserva(
          ticketId: ticketId,
          campos: campos,
          estadosPermitidos: estadosPermitidos,
          repuestosTallerNuevos: repuestosTallerNuevos,
        );
        return const Right(null);
      } catch (e) {
        print("🚨 ERROR CRUDO EN REPOSITORIO (AJUSTE DE RESERVA): ${e.toString()}");
        return Left(ServerFailure('No se pudo guardar el requerimiento con ajuste de reserva: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Future<Either<Failure, void>> anularTicketConLiberacionReserva({
    required TicketEntity ticket,
  }) async {
    if (await networkInfo.isConnected) {
      try {
        final ticketModel = _entityToModel(ticket);
        await firebaseDataSource.anularTicketConLiberacionReserva(ticket: ticketModel);
        return const Right(null);
      } catch (e) {
        print("🚨 ERROR CRUDO EN REPOSITORIO (ANULACION CON LIBERACION DE RESERVA): ${e.toString()}");
        return Left(ServerFailure('No se pudo anular el ticket con liberacion de reserva: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Stream<Either<Failure, List<TicketEntity>>> escucharTicketsActivos() {
    return firebaseDataSource.escucharTicketsActivos().transform(
          StreamTransformer.fromHandlers(
            handleData: (tickets, sink) => sink.add(Right<Failure, List<TicketEntity>>(tickets)),
            handleError: (error, _, sink) =>
                sink.add(Left<Failure, List<TicketEntity>>(ServerFailure('Error al escuchar tickets activos: $error'))),
          ),
        );
  }

  @override
  Stream<Either<Failure, List<TicketEntity>>> escucharTickets() {
    return firebaseDataSource.escucharTickets().transform(
          StreamTransformer.fromHandlers(
            // List.of: una List<TicketModel> disfrazada rompe los firstWhere(orElse:).
            handleData: (tickets, sink) =>
                sink.add(Right<Failure, List<TicketEntity>>(List<TicketEntity>.of(tickets))),
            handleError: (error, _, sink) =>
                sink.add(Left<Failure, List<TicketEntity>>(ServerFailure('Error al escuchar los tickets: $error'))),
          ),
        );
  }

  @override
  Future<Either<Failure, void>> liberarReservaPendiente({required String ticketId}) async {
    if (await networkInfo.isConnected) {
      try {
        await firebaseDataSource.liberarReservaPendiente(ticketId: ticketId);
        return const Right(null);
      } catch (e) {
        return Left(ServerFailure('No se pudo liberar la reserva pendiente: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Future<Either<Failure, void>> aplicarReservaAprobada({required String ticketId}) async {
    if (await networkInfo.isConnected) {
      try {
        await firebaseDataSource.aplicarReservaAprobada(ticketId: ticketId);
        return const Right(null);
      } catch (e) {
        return Left(ServerFailure('No se pudo aplicar la reserva aprobada: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity?>> buscarOtAbiertaPorSerie(String serie) async {
    if (await networkInfo.isConnected) {
      try {
        final ticket = await firebaseDataSource.buscarOtAbiertaPorSerie(serie);
        return Right<Failure, TicketEntity?>(ticket);
      } catch (e) {
        return Left(ServerFailure('No se pudo buscar la OT de la serie $serie: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Future<Either<Failure, void>> actualizarOrigenInspeccion(
    String ticketId,
    OrigenInspeccion origen,
    EventoAuditoriaEntity evento, {
    List<String> fotosUrls = const [],
    List<String> videosUrls = const [],
  }) async {
    if (await networkInfo.isConnected) {
      try {
        await firebaseDataSource.actualizarOrigenInspeccion(
          ticketId: ticketId,
          origen: origen,
          evento: evento,
          fotosUrls: fotosUrls,
          videosUrls: videosUrls,
        );
        return const Right(null);
      } catch (e) {
        return Left(ServerFailure('No se pudo guardar el origen de la inspección: $e'));
      }
    } else {
      return const Left(NetworkFailure('Operacion abortada: No hay senal de red.'));
    }
  }

  @override
  Future<Either<Failure, TicketEntity>> notificarYGenerarActa(TicketEntity ticket) async {
    if (await networkInfo.isConnected) {
      try {
        final ticketModel = _entityToModel(ticket);
        
        // 1. Guardar el estado final en Firebase
        final ticketActualizado = await firebaseDataSource.actualizarTicket(ticketModel);
        
        // 2. Disparar el Webhook a Python para generar el PDF
        await webhookDataSource.notificarBackendPython(ticketActualizado);

        return Right(ticketActualizado);
      } on ServerException {
        return const Left(ServerFailure('Error en la consolidación del acta. Verifique los servicios.'));
      }
    } else {
      return const Left(NetworkFailure('Operación abortada: No hay señal de red.'));
    }
  } 
  }