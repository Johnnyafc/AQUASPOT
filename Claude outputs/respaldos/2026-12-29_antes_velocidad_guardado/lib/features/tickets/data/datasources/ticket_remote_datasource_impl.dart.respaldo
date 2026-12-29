// lib/features/tickets/data/datasources/ticket_remote_datasource.dart

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/utils/marca_unica.dart';
import '../../../clientes/data/models/cliente_model.dart';
import '../models/ticket_model.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../../../core/enum/segmento_operativo.dart';
import '../../../../core/services/emulador_firebase.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:typed_data'; // <-- Ruta de tu nuevo Enum       // <-- Ruta de tu Enum de máquinas
import '../datasources/lista_tickets_en_vivo.dart';
import '../datasources/ticket_remote_datasource.dart';
import '../../../../core/services/copia_local_service.dart';
import '../../../../core/services/lectura_servidor.dart';
import '../../domain/services/codigo_requerimiento_service.dart';
import '../../domain/services/visibilidad_segmento_service.dart';
import '../../domain/services/costo_desde_inventario_service.dart';
import '../../domain/entities/evento_auditoria_entity.dart';
import '../../domain/entities/mantenimiento_interno_entity.dart';
import '../../domain/entities/origen_inspeccion.dart';
import '../models/evento_auditoria_model.dart';
import '../models/origen_inspeccion_model.dart';

class TicketRemoteDataSourceImpl implements TicketRemoteDataSource {
  final FirebaseFirestore firestore;
  final CopiaLocalService? copiaLocal;

  TicketRemoteDataSourceImpl({required this.firestore, this.copiaLocal});


 Future<List<ClienteModel>> obtenerClientes() async {
    try {
      // ⚙️ VÁLVULA ABIERTA: Extrae toda la colección sin filtros
      final snapshot = await firestore.collection('clientes').get();

      return snapshot.docs.map((doc) {
        // ⚙️ INYECCIÓN LIMPIA: Pasamos la data pura y el ID como argumentos separados
        return ClienteModel.fromJson(doc.data(), doc.id);
      }).toList();
      
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Fallo de conexión con Firestore');
    } catch (e) {
      throw ServerException(e.toString());
    }
  }


  @override
  Future<String> subirActaPdfStorage(String ticketId, Uint8List pdfBytes) async {
    try {
      // 1. Apuntamos al directorio de actas
      final storageRef = FirebaseStorage.instance.ref().child('actas_recepcion/acta_$ticketId.pdf');
      
      // 2. Metadatos vitales para que el navegador sepa que es un PDF
      final metadata = SettableMetadata(contentType: 'application/pdf');

      // 3. Bombeo de datos
      final uploadTask = await storageRef.putData(pdfBytes, metadata);

      // 4. Extracción de la telemetría (URL)
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      print("🚨 ERROR CRUDO DE FIREBASE (STORAGE PDF): $e");
      throw ServerException(e.toString());
    }
  }


// --- Subir Orden de Venta ---
Future<String> subirOrdenVenta(XFile file, String ticketId) async {
  return _subirA("ordenes_venta", file, ticketId);
}

// --- Subir Orden de Compra ---
Future<String> subirOrdenCompra(XFile file, String ticketId) async {
  return _subirA("ordenes_compra", file, ticketId);
}

// --- Motor privado de subida (La lógica es idéntica, solo cambia el destino) ---
Future<String> _subirA(String carpetaDestino, XFile file, String ticketId) async {
  try {
    final fileName = '${MarcaUnica.siguiente()}_${file.name}';
    final ref = FirebaseStorage.instance.ref().child('tickets/$ticketId/$carpetaDestino/$fileName');

    final uploadTask = await ref.putData(
      await file.readAsBytes(),
      SettableMetadata(contentType: 'application/pdf')
    );
    
    return await uploadTask.ref.getDownloadURL();
  } catch (e) {
    throw ServerException('Falla en subida a $carpetaDestino: $e');
  }
}

@override
Future<void> anularTicket(String ticketId, Map<String, dynamic> data) async {
  try {
    await firestore.collection('tickets').doc(ticketId).update(data);
  } catch (e) {
    // Si falla la escritura, lanzamos la excepción que el Repo atrapará
    throw ServerException('Error al anular en Firestore: $e');
  }
}


Stream<String?> escucharEstadoExcel(String ticketId) {
  return FirebaseFirestore.instance
      .collection('tickets')
      .doc(ticketId)
      .snapshotsDeServidor() // <--- Este es el sensor en tiempo real
      .map((snapshot) {
        if (!snapshot.exists || snapshot.data() == null) return null;
        
        // Extraemos solo la variable de control que inyecta nuestro backend Node.js
        return snapshot.data()!['estadoProcesamientoExcel'] as String?;
      });
}

@override
  Future<String> subirArchivoDocumental(PlatformFile archivo, String ticketId, String subcarpeta) async {
    try {
      final timestamp = MarcaUnica.siguiente();
      // Normalizamos el nombre para evitar caracteres extraños en la URL
      final nombreSeguro = archivo.name.replaceAll(RegExp(r'[^a-zA-Z0-9\.]'), '_');
      final nombreUnico = '${timestamp}_$nombreSeguro';
      final ref = FirebaseStorage.instance.ref().child('tickets/$ticketId/$subcarpeta/$nombreUnico');
      
      // 🏷️ ETIQUETADO INDUSTRIAL (MIME TYPE)
      // Extraemos la extensión para decirle al Storage qué tipo de archivo es.
      final extension = archivo.extension?.toLowerCase() ?? '';
      final String contentType = _determinarContentType(extension);
      
      final metadata = SettableMetadata(
        contentType: contentType,
        customMetadata: {
          'subido_por': 'sistema_tecnico',
          'fecha': DateTime.now().toIso8601String(),
        }
      );

      UploadTask uploadTask;

      // ⚙️ COMPUERTA LÓGICA DE ENTORNO
      if (kIsWeb) {
        if (archivo.bytes == null) throw ServerException('Fallo de sensor: Bytes nulos en entorno WEB');
        
        // ⚠️ ALERTA DE CARGA: Si suben videos pesados en WEB, esto consumirá mucha RAM local.
        uploadTask = ref.putData(archivo.bytes!, metadata);
      } else {
        if (archivo.path == null) throw ServerException('Fallo de sensor: Ruta nula en entorno MOBILE');
        
        uploadTask = ref.putFile(File(archivo.path!), metadata);
      }
      
      return await (await uploadTask).ref.getDownloadURL();
    } catch (e) {
      throw ServerException('Error catastrófico de telemetría en Storage: $e'); 
    }
  }

  // ==========================================
  // 🔬 SENSOR AUXILIAR: ANALIZADOR DE ESPECTRO (MIME)
  // ==========================================
  String _determinarContentType(String extension) {
    switch (extension) {
      // 📷 Fotos
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      // 🎥 Videos
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      // 🎙️ Audios (notas de voz de Venta de Repuesto)
      case 'mp3':
        return 'audio/mpeg';
      case 'm4a':
        return 'audio/mp4';
      case 'aac':
        return 'audio/aac';
      case 'wav':
        return 'audio/wav';
      case 'ogg':
        return 'audio/ogg';
      // 📄 Documentos
      case 'pdf':
        return 'application/pdf';
      case 'xls':
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      default:
        // Si no lo reconoce, usa el estándar genérico
        return 'application/octet-stream';
    }
  }




@override
  Future<TicketModel> crearTicket(TicketModel ticket) async {
    try {
      final counterRef = firestore.collection('metadata').doc('contadores');

      final ticketGenerado = await firestore.runTransaction<TicketModel>((transaction) async {
        
        final snapshot = await transaction.get(counterRef);
        int currentCount = 0;
        // Mantenimiento interno: numeración propia OT-00001 (ot_count); el
        // resto, REQ-00001 (ticket_count). CodigoRequerimientoService.
        final campoContador = CodigoRequerimientoService.campoContador(ticket.tipoRequerimiento);

        if (snapshot.exists && snapshot.data() != null && snapshot.data()!.containsKey(campoContador)) {
          currentCount = snapshot.data()![campoContador] as int;
        }

        final nextCount = currentCount + 1;

        // ⚙️ TROQUELADO LÓGICO
        final nuevoId = CodigoRequerimientoService.codigo(ticket.tipoRequerimiento, nextCount);
        
        // 🔌 LA LÍNEA CRÍTICA: Apuntamos al nuevo ID, NO a ticket.id
        final docRef = firestore.collection('tickets').doc(nuevoId); 

        // Inyección directa para esquivar el error de copyWith
        final Map<String, dynamic> ticketJson = ticket.toJson();
        ticketJson['id'] = nuevoId; 

        // Escritura síncrona
        transaction.set(counterRef, {campoContador: nextCount}, SetOptions(merge: true));
        transaction.set(docRef, ticketJson);

        return TicketModel.fromJson(ticketJson);
      });

      return ticketGenerado;
      
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<TicketModel> actualizarTicket(TicketModel ticket) async {
    try {
      final Map<String, dynamic> json = ticket.toJson();

      // PROTECCION MINIMA: si esta escritura trae el codigo de proyecto
      // vacio/nulo, no lo mandamos -- asi una copia local desactualizada
      // (ej. una pantalla que se abrio antes de que Costos lo generara)
      // nunca puede borrar un codigo de proyecto que el servidor ya tiene.
      // Si de verdad se quiere limpiar el codigo, usar actualizarCampos()
      // mandando explicitamente 'codigoProyecto': null.
      if (ticket.codigoProyecto == null || ticket.codigoProyecto!.trim().isEmpty) {
        json.remove('codigoProyecto');
      }
      // Igual con el check de liberación: una copia abierta antes de subirlo no lo borra.
      if (ticket.urlCheckLiberacion == null) json.remove('urlCheckLiberacion');
      // Y con el acta, que el servidor escribe después de guardar el ticket.
      if (ticket.pdfActaUrl == null || ticket.pdfActaUrl!.isEmpty) json.remove('pdfActaUrl');

      await firestore.collection('tickets').doc(ticket.id).update(json);
      return ticket;
    } catch (e) {
      print("🚨 ERROR CRUDO DE FIREBASE (ACTUALIZACIÓN): $e");
      throw ServerException(e.toString());
    }
  }

  // Lee UN ticket directo del servidor (no de la caché local): así se ven los cambios que
  // hizo otra pestaña u otro usuario.
  @override
  Future<TicketModel> obtenerTicketPorId(String ticketId) async {
    try {
      final snapshot = await firestore
          .collection('tickets')
          .doc(ticketId)
          .get(const GetOptions(source: Source.server));
      final data = snapshot.data();
      if (data == null) throw ServerException('El ticket $ticketId no existe.');
      data['id'] = snapshot.id;
      return TicketModel.fromJson(data);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  // NUEVO: escritura parcial por campos. Cada handler del bloc decide
  // explicitamente que campos manda -- nada mas se toca en el documento.
  // Se usa sobre todo para los flujos que pueden operar con una copia
  // vieja del ticket en memoria (ej. despacho de bodega) y para la via
  // administrativa (ForzarCambioEstadoAdminEvent), que si puede mandar
  // cualquier campo, incluidos los protegidos arriba.
  @override
  Future<TicketModel> actualizarCampos(String ticketId, Map<String, dynamic> campos) async {
    try {
      final docRef = firestore.collection('tickets').doc(ticketId);
      await docRef.update(campos);

      // Releemos el documento para devolver el estado real y completo que
      // quedo en el servidor (no una copia local reconstruida a mano),
      // asi el bloc puede sincronizar su estado en memoria con precision.
      final snapshot = await docRef.get();
      final data = snapshot.data();
      if (data == null) {
        throw ServerException('El ticket $ticketId no existe tras actualizar campos.');
      }
      data['id'] = snapshot.id;
      return TicketModel.fromJson(data);
    } catch (e) {
      print("🚨 ERROR CRUDO DE FIREBASE (ACTUALIZACION PARCIAL): $e");
      throw ServerException(e.toString());
    }
  }

  // 🛠️ Maquinaria 3a: lee las OT de correctivo de esa serie (dos igualdades,
  // sin orderBy para no pedir índice) y filtra en memoria: no anuladas ni
  // finalizadas, que sigan en Evaluación Técnica (si ya pasó a otra área, el hallazgo
  // nuevo va en una OT distinta), con origen de inspección. Devuelve la de id mayor.
  @override
  Future<TicketModel?> buscarOtAbiertaPorSerie(String serie) async {
    try {
      final snapshot = await firestore
          .collection('tickets')
          .where('tipoRequerimiento', isEqualTo: TipoRequerimiento.mantenimientoInterno.name)
          .where('numeroSerie', isEqualTo: serie)
          .get(soloServidor);
      TicketModel? abierta;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        final ticket = TicketModel.fromJson(data);
        final mantenimiento = ticket.mantenimientoInterno;
        final cerrada = ticket.estadoActual != EstadoTicket.recepcionFisica;
        final correctivoDeInspeccion =
            mantenimiento?.tipoMantenimiento == TipoMantenimiento.correctivo &&
                mantenimiento?.origenInspeccion != null;
        if (cerrada || !correctivoDeInspeccion) continue;
        if (abierta == null || ticket.id.compareTo(abierta.id) > 0) abierta = ticket;
      }
      return abierta;
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  // 🛠️ Maquinaria 3a: escribe solo el origen de inspección, el evento de
  // auditoría y las URLs de evidencia (arrayUnion); el resto del ticket no se toca.
  @override
  Future<void> actualizarOrigenInspeccion({
    required String ticketId,
    required OrigenInspeccion origen,
    required EventoAuditoriaEntity evento,
    List<String> fotosUrls = const [],
    List<String> videosUrls = const [],
  }) async {
    try {
      await firestore.collection('tickets').doc(ticketId).update({
        'mantenimientoInterno.origenInspeccion': OrigenInspeccionModel.toJson(origen),
        'historialEventos':
            FieldValue.arrayUnion([EventoAuditoriaModel.fromEntity(evento).toJson()]),
        if (fotosUrls.isNotEmpty) 'fotosUrls': FieldValue.arrayUnion(fotosUrls),
        if (videosUrls.isNotEmpty)
          'mantenimientoInterno.videosUrls': FieldValue.arrayUnion(videosUrls),
      });
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  // NUEVO: escritura parcial DENTRO de una transaccion, que primero lee
  // el estado real (fresco) del ticket en Firestore y solo aplica los
  // campos si 'estadoActual' esta en la lista permitida. Si el ticket ya
  // avanzo de etapa, no escribe nada y lanza un error claro. Pensado para
  // el requerimiento (repuestosTaller) editable por comercial en Caracol,
  // para que el candado de etapa no dependa de un objeto local que puede
  // estar desactualizado.
  @override
  Future<void> actualizarCamposConGuardaEstado({
    required String ticketId,
    required Map<String, dynamic> campos,
    required List<String> estadosPermitidos,
  }) async {
    try {
      final docRef = firestore.collection('tickets').doc(ticketId);
      await firestore.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (!snap.exists) {
          throw ServerException('El ticket $ticketId no existe.');
        }
        final estadoActual = snap.data()?['estadoActual'] as String?;
        if (!estadosPermitidos.contains(estadoActual)) {
          throw ServerException(
            'El ticket ya no esta en una etapa editable (estado actual: $estadoActual). No se guardo el cambio.',
          );
        }
        tx.update(docRef, campos);
      });
    } catch (e) {
      print("🚨 ERROR CRUDO DE FIREBASE (GUARDA DE ESTADO): $e");
      if (e is ServerException) rethrow;
      throw ServerException(e.toString());
    }
  }

  @override
  Future<TicketModel> actualizarEnTransaccion({
    required String ticketId,
    required ({
      Map<String, dynamic> campos,
      List<Map<String, dynamic>> inventarioNuevos,
      Map<String, double> reservas,
    }) Function(TicketModel actual)
        calcular,
  }) async {
    final docRef = firestore.collection('tickets').doc(ticketId);
    try {
      await firestore.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        final data = snap.data();
        if (!snap.exists || data == null) {
          throw ServerException('El ticket $ticketId no existe.');
        }
        data['id'] = snap.id;
        final r = calcular(TicketModel.fromJson(data));

        // Todas las lecturas antes de escribir (regla de las transacciones).
        final nuevos = <DocumentReference<Map<String, dynamic>>, Map<String, dynamic>>{};
        for (final inv in r.inventarioNuevos) {
          final docId = _idInventarioDesdeCodigo((inv['codigo'] as String?) ?? '');
          if (docId.isEmpty) continue;
          final ref = firestore.collection('inventario_bodega').doc(docId);
          final invSnap = await tx.get(ref);
          if (!invSnap.exists) nuevos[ref] = inv; // nunca se pisa uno existente
        }
        // Reservas (Caracol): se suman al stockReservado del código (y al
        // oficial si la reserva del ticket ya está aprobada).
        final bool sumaAprobado = data['reservaAprobadaAplicada'] == true;
        final reservasExistentes = <DocumentReference<Map<String, dynamic>>, double>{};
        for (final e in r.reservas.entries) {
          final docId = _idInventarioDesdeCodigo(e.key);
          if (docId.isEmpty || e.value <= 0) continue;
          final ref = firestore.collection('inventario_bodega').doc(docId);
          if (nuevos.containsKey(ref)) {
            nuevos[ref] = {
              ...nuevos[ref]!,
              'stockReservado': e.value,
              if (sumaAprobado) 'stockReservadoAprobado': e.value,
            };
            continue;
          }
          final invSnap = await tx.get(ref);
          if (invSnap.exists) reservasExistentes[ref] = e.value;
        }

        if (r.campos.isNotEmpty) tx.update(docRef, r.campos); // nada que cambiar: no escribe
        nuevos.forEach((ref, inv) => tx.set(ref, inv));
        reservasExistentes.forEach((ref, cantidad) => tx.update(ref, {
              'stockReservado': FieldValue.increment(cantidad),
              if (sumaAprobado) 'stockReservadoAprobado': FieldValue.increment(cantidad),
            }));
      });
    } on FirebaseException catch (e) {
      throw ServerException(e.toString());
    }

    final snapshot = await docRef.get();
    final data = snapshot.data();
    if (data == null) {
      throw ServerException('El ticket $ticketId no existe tras actualizar.');
    }
    data['id'] = snapshot.id;
    return TicketModel.fromJson(data);
  }

  @override
  Future<TicketModel> actualizarCamposConGuardaValidacionSimpleBodega({
    required String ticketId,
    required Map<String, dynamic> campos,
  }) async {
    try {
      final docRef = firestore.collection('tickets').doc(ticketId);
      await firestore.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        final data = snap.data();
        if (!snap.exists || data == null) {
          throw ServerException('El ticket $ticketId no existe.');
        }
        data['id'] = snap.id;
        if (!TicketModel.fromJson(data).requiereValidacionSimpleBodega) {
          throw ServerException(
            'El ticket $ticketId cambió desde que se abrió la bandeja y ya no aplica validación simple. Actualice la bandeja.',
          );
        }
        tx.update(docRef, campos);
      });

      final snapshot = await docRef.get();
      final data = snapshot.data();
      if (data == null) {
        throw ServerException('El ticket $ticketId no existe tras actualizar campos.');
      }
      data['id'] = snapshot.id;
      return TicketModel.fromJson(data);
    } catch (e) {
      print("🚨 ERROR CRUDO DE FIREBASE (VALIDACION SIMPLE BODEGA): $e");
      if (e is ServerException) rethrow;
      throw ServerException(e.toString());
    }
  }

  // NUEVO: mismo id de documento que usa la carga masiva por Excel
  // (guardarLoteInventario) para que el descuento apunte SIEMPRE al mismo
  // documento en inventario_bodega que un codigo determinado.
  String _idInventarioDesdeCodigo(String codigo) {
    return codigo
        .trim()
        .replaceAll('/', '_')
        .replaceAll('.', '_')
        .replaceAll('#', '_')
        .replaceAll(' ', '_');
  }

  // NUEVO: guarda evidencias de un despacho de bodega y descuenta stock de
  // inventario_bodega para ese despacho puntual, dentro de UNA sola
  // transaccion (o se guarda todo, o no se guarda nada).
  //
  // Idempotencia: se lee el ticket TAL COMO ESTA en el servidor (no lo que
  // llego del cliente) y se revisa el campo stockDescontado del despacho
  // con id == despachoId. Si ya es true, no se toca ningun documento de
  // inventario -- solo se guarda 'campos' (fotos nuevas, evento de
  // auditoria, posible cambio de estadoActual) tal cual llego. Si es
  // false, se resta 'cantidad' de 'stockDisponible' por cada item de
  // itemsADescontar (tope en cero, nunca negativo), y se marca ese
  // despacho puntual (dentro de campos['historialDespachos']) como
  // stockDescontado: true antes de escribir el ticket.
  @override
  Future<void> guardarEvidenciasDespachoConDescuentoStock({
    required String ticketId,
    required String despachoId,
    required Map<String, dynamic> campos,
    required List<Map<String, dynamic>> itemsADescontar,
    required bool liberarReserva,
  }) async {
    try {
      final ticketRef = firestore.collection('tickets').doc(ticketId);
      await firestore.runTransaction((tx) async {
        final ticketSnap = await tx.get(ticketRef);
        if (!ticketSnap.exists) {
          throw ServerException('El ticket $ticketId no existe.');
        }

        final historialServidor =
            (ticketSnap.data()?['historialDespachos'] as List<dynamic>?) ?? [];
        bool yaDescontado = false;
        for (final d in historialServidor) {
          if (d is Map && d['id'] == despachoId) {
            yaDescontado = (d['stockDescontado'] as bool?) ?? false;
            break;
          }
        }

        // 1. TODAS las lecturas de inventario van ANTES de cualquier
        // escritura: es un requisito de las transacciones de Firestore.
        final Map<String, DocumentSnapshot<Map<String, dynamic>>> inventarioSnaps = {};
        if (!yaDescontado) {
          for (final item in itemsADescontar) {
            final codigo = (item['codigo'] as String?)?.trim() ?? '';
            final docId = _idInventarioDesdeCodigo(codigo);
            if (docId.isEmpty || inventarioSnaps.containsKey(docId)) continue;
            final ref = firestore.collection('inventario_bodega').doc(docId);
            inventarioSnaps[docId] = await tx.get(ref);
          }
        }

        // 2. Escrituras de descuento de stock (solo la primera vez).
        // Si liberarReserva es true (ticket Caracol), en el mismo paso se
        // libera de stockReservado lo mismo que se resta de
        // stockDisponible -- lo que estaba apartado ya se consumio de
        // verdad, deja de estar "pendiente".
        if (!yaDescontado) {
          for (final item in itemsADescontar) {
            final codigo = (item['codigo'] as String?)?.trim() ?? '';
            final cantidad = (item['cantidad'] as num?)?.toDouble() ?? 0.0;
            final docId = _idInventarioDesdeCodigo(codigo);
            if (docId.isEmpty || cantidad <= 0) continue;
            final snap = inventarioSnaps[docId];
            if (snap == null || !snap.exists) {
              // Sin documento de inventario para este codigo: se omite,
              // no se frena el resto del descuento ni el guardado.
              continue;
            }
            final stockActual = (snap.data()?['stockDisponible'] as num?)?.toDouble() ?? 0.0;
            final nuevoStock = stockActual - cantidad;
            final Map<String, dynamic> ajusteInventario = {
              // Tope en cero: nunca queda negativo.
              'stockDisponible': nuevoStock < 0 ? 0.0 : nuevoStock,
            };
            if (liberarReserva) {
              ajusteInventario.addAll(_restaReservas(
                snap.data(),
                cantidad,
                aprobadoTambien: ticketSnap.data()?['reservaAprobadaAplicada'] == true,
              ));
            }
            tx.update(snap.reference, ajusteInventario);
          }
        }

        // 3. Marca stockDescontado:true en el despacho correspondiente,
        // dentro del historialDespachos que se va a escribir en el ticket.
        final historialAEscribir = (campos['historialDespachos'] as List<dynamic>?) ?? [];
        final historialConFlag = historialAEscribir.map((d) {
          final mapa = Map<String, dynamic>.from(d as Map);
          if (mapa['id'] == despachoId) {
            mapa['stockDescontado'] = true;
          }
          return mapa;
        }).toList();

        final camposFinal = Map<String, dynamic>.from(campos);
        camposFinal['historialDespachos'] = historialConFlag;

        // 4. Escritura del ticket (evidencias + auditoria + estado).
        tx.update(ticketRef, camposFinal);
      });
    } catch (e) {
      print("🚨 ERROR CRUDO DE FIREBASE (DESCUENTO DE STOCK): $e");
      if (e is ServerException) rethrow;
      throw ServerException(e.toString());
    }
  }

  // NUEVO: evaluacion tecnica del supervisor + reserva de stock (Caracol),
  // en una sola transaccion. Candado de idempotencia: si el ticket YA
  // tenia evaluacionTecnica guardada en el servidor, no se vuelve a
  // reservar (protege contra doble clic / reintento de red en el boton
  // "Confirmar y Subir").
  @override
  Future<TicketModel> guardarEvaluacionTecnicaConReservaStock({
    required TicketModel ticket,
    required List<Map<String, dynamic>> itemsAReservar,
    TicketModel Function(Map<String, double> stockNeto)? ajustarConStock,
  }) async {
    var aGuardar = ticket;
    final Map<DocumentReference<Map<String, dynamic>>, double> pendientesCosto = {};
    try {
      final ticketRef = firestore.collection('tickets').doc(ticket.id);
      await firestore.runTransaction((tx) async {
        pendientesCosto.clear();
        aGuardar = ticket;
        final ticketSnap = await tx.get(ticketRef);
        if (!ticketSnap.exists) {
          throw ServerException('El ticket ${ticket.id} no existe.');
        }

        final yaTeniaEvaluacion = ticketSnap.data()?['evaluacionTecnica'] != null;

        // 1. Lecturas de inventario ANTES de cualquier escritura.
        final Map<String, DocumentSnapshot<Map<String, dynamic>>> inventarioSnaps = {};
        if (!yaTeniaEvaluacion) {
          for (final item in itemsAReservar) {
            final codigo = (item['codigo'] as String?)?.trim() ?? '';
            final docId = _idInventarioDesdeCodigo(codigo);
            if (docId.isEmpty || inventarioSnaps.containsKey(docId)) continue;
            final ref = firestore.collection('inventario_bodega').doc(docId);
            inventarioSnaps[docId] = await tx.get(ref);
          }
        }

        // 1b. Stock neto ACTUAL (antes de apartar) para decidir el destino.
        // Si ya tenía evaluación (reintento tras un error de red, o dos
        // personas a la vez) no se vuelve a decidir: el destino ya quedó.
        if (ajustarConStock != null && yaTeniaEvaluacion) {
          throw ServerException('Este requerimiento ya tiene su evaluación guardada. Cierre y recargue la bandeja.');
        }
        if (ajustarConStock != null) {
          final stockNeto = <String, double>{};
          for (final item in itemsAReservar) {
            final codigo = (item['codigo'] as String?)?.trim() ?? '';
            final snap = inventarioSnaps[_idInventarioDesdeCodigo(codigo)];
            if (codigo.isEmpty || snap == null || !snap.exists) continue;
            final disponible = (snap.data()?['stockDisponible'] as num?)?.toDouble() ?? 0.0;
            // Disponibilidad OFICIAL: solo resta lo reservado por
            // requerimientos aprobados (lo demás es guía de compra).
            final reservado = (snap.data()?['stockReservadoAprobado'] as num?)?.toDouble() ?? 0.0;
            stockNeto[codigo.toUpperCase()] = disponible - reservado;
          }
          aGuardar = ajustarConStock(stockNeto);
        }

        // 2. Reserva (solo la primera vez que este ticket guarda su
        // evaluacion tecnica) y deteccion de actualizacion de costo.
        if (!yaTeniaEvaluacion) {
          final bool aplicaEquipo = CostoDesdeInventarioService.aplica(ticket.equipo.name);
          for (final item in itemsAReservar) {
            final codigo = (item['codigo'] as String?)?.trim() ?? '';
            final cantidad = (item['cantidad'] as num?)?.toDouble() ?? 0.0;
            final docId = _idInventarioDesdeCodigo(codigo);
            if (docId.isEmpty) continue;
            final snap = inventarioSnaps[docId];
            if (snap == null || !snap.exists) {
              // Sin documento de inventario para este codigo: no hay
              // nada que apartar, se omite (no frena el guardado).
              continue;
            }

            // Anotar costo pendiente si aplica (fuera de la tx, la cantidad no lo frena)
            if (aplicaEquipo) {
              final costoEval = (item['costoUnitario'] as num?)?.toDouble();
              final costoInv = (snap.data()?['costoUnitario'] as num?)?.toDouble();
              if (CostoDesdeInventarioService.debeActualizarInventario(costoInventario: costoInv, costoEvaluacion: costoEval)) {
                pendientesCosto[snap.reference] = costoEval!;
              }
            }

            if (cantidad <= 0) continue;
            final reservadoActual = (snap.data()?['stockReservado'] as num?)?.toDouble() ?? 0.0;
            tx.update(snap.reference, {
              'stockReservado': reservadoActual + cantidad,
            });
          }
        }

        // 3. Escritura del ticket -- mismo criterio que actualizarTicket
        // (proteger codigoProyecto si viene vacio/nulo en esta copia).
        final Map<String, dynamic> json = aGuardar.toJson();
        if (aGuardar.codigoProyecto == null || aGuardar.codigoProyecto!.trim().isEmpty) {
          json.remove('codigoProyecto');
        }
        tx.update(ticketRef, json);
      });

      // 4. Escritura de costoUnitario FUERA de la transaccion (seguridad y desacople)
      if (pendientesCosto.isNotEmpty) {
        for (final entry in pendientesCosto.entries) {
          try {
            await entry.key.update({'costoUnitario': entry.value});
          } catch (e) {
            debugPrint('⚠️ costoUnitario no actualizado ${entry.key.id}: $e');
          }
        }
      }
    } catch (e) {
      print("🚨 ERROR CRUDO DE FIREBASE (RESERVA EVALUACION TECNICA): $e");
      if (e is ServerException) rethrow;
      throw ServerException(e.toString());
    }
    return aGuardar;
  }

  // NUEVO: guardado de campos con candado de estado (igual que
  // actualizarCamposConGuardaEstado) MAS el ajuste de stockReservado
  // segun el delta entre lo que el servidor tenia guardado en
  // evaluacionTecnica.repuestosTaller y la nueva lista -- todo leido
  // fresco dentro de la misma transaccion, para no depender de una copia
  // vieja en el celular de quien esta editando.
  @override
  Future<void> actualizarCamposConGuardaEstadoYAjusteReserva({
    required String ticketId,
    required Map<String, dynamic> campos,
    required List<String> estadosPermitidos,
    required List<Map<String, dynamic>> repuestosTallerNuevos,
  }) async {
    try {
      final ticketRef = firestore.collection('tickets').doc(ticketId);
      await firestore.runTransaction((tx) async {
        final ticketSnap = await tx.get(ticketRef);
        if (!ticketSnap.exists) {
          throw ServerException('El ticket $ticketId no existe.');
        }
        final estadoActual = ticketSnap.data()?['estadoActual'] as String?;
        if (!estadosPermitidos.contains(estadoActual)) {
          throw ServerException(
            'El ticket ya no esta en una etapa editable (estado actual: $estadoActual). No se guardo el cambio.',
          );
        }

        // 1. Cantidad actual (segun el servidor, no el celular) por codigo.
        final Map<String, double> cantidadActualPorCodigo = {};
        final evalServidor = ticketSnap.data()?['evaluacionTecnica'] as Map<String, dynamic>?;
        final repuestosServidor = evalServidor?['repuestosTaller'] as List<dynamic>? ?? [];
        for (final r in repuestosServidor) {
          if (r is Map) {
            final cod = (r['codigo'] as String?)?.trim() ?? '';
            if (cod.isEmpty) continue;
            final cant = (r['cantidad'] as num?)?.toDouble() ?? 0.0;
            cantidadActualPorCodigo[cod] = (cantidadActualPorCodigo[cod] ?? 0.0) + cant;
          }
        }

        // 2. Cantidad nueva (lo que se esta por guardar) por codigo.
        final Map<String, double> cantidadNuevaPorCodigo = {};
        for (final r in repuestosTallerNuevos) {
          final cod = (r['codigo'] as String?)?.trim() ?? '';
          if (cod.isEmpty) continue;
          final cant = (r['cantidad'] as num?)?.toDouble() ?? 0.0;
          cantidadNuevaPorCodigo[cod] = (cantidadNuevaPorCodigo[cod] ?? 0.0) + cant;
        }

        // 3. Deltas por codigo (positivo = reservar mas, negativo =
        // liberar). Se ignoran los codigos sin cambio.
        final Set<String> todosLosCodigos = {
          ...cantidadActualPorCodigo.keys,
          ...cantidadNuevaPorCodigo.keys,
        };
        final Map<String, double> deltasPorCodigo = {};
        for (final cod in todosLosCodigos) {
          final delta = (cantidadNuevaPorCodigo[cod] ?? 0.0) - (cantidadActualPorCodigo[cod] ?? 0.0);
          if (delta != 0) deltasPorCodigo[cod] = delta;
        }

        // 4. TODAS las lecturas de inventario antes de cualquier escritura.
        final Map<String, DocumentSnapshot<Map<String, dynamic>>> inventarioSnaps = {};
        for (final cod in deltasPorCodigo.keys) {
          final docId = _idInventarioDesdeCodigo(cod);
          if (docId.isEmpty) continue;
          final ref = firestore.collection('inventario_bodega').doc(docId);
          inventarioSnaps[docId] = await tx.get(ref);
        }

        // 5. Aplica los ajustes de stockReservado (y del oficial si la
        // reserva del ticket ya está aprobada). Tope en cero como red de
        // seguridad -- no deberia activarse nunca porque el candado de estado
        // ya impide editar una vez que bodega empezo a despachar.
        final bool ajustaAprobado = ticketSnap.data()?['reservaAprobadaAplicada'] == true;
        deltasPorCodigo.forEach((cod, delta) {
          final docId = _idInventarioDesdeCodigo(cod);
          final snap = inventarioSnaps[docId];
          if (snap == null || !snap.exists) return; // nada que ajustar
          tx.update(snap.reference, _restaReservas(snap.data(), -delta, aprobadoTambien: ajustaAprobado));
        });

        // 6. Escritura del ticket (igual que actualizarCamposConGuardaEstado).
        tx.update(ticketRef, campos);
      });
    } catch (e) {
      print("🚨 ERROR CRUDO DE FIREBASE (AJUSTE DE RESERVA): $e");
      if (e is ServerException) rethrow;
      throw ServerException(e.toString());
    }
  }

  // NUEVO: anula el ticket y libera lo que quedaba pendiente de
  // stockReservado (repuestosTaller actual del servidor menos lo ya
  // despachado, leido fresco dentro de la transaccion) -- solo se llama
  // para tickets Caracol desde el bloc.
  // Pendiente por codigo = repuestosTaller del servidor menos lo ya
  // despachado (itemsDespachoBodega). Nunca negativo.
  Map<String, double> _pendientePorCodigo(Map<String, dynamic>? data) {
    final Map<String, double> reservado = {};
    final eval = data?['evaluacionTecnica'] as Map<String, dynamic>?;
    for (final r in (eval?['repuestosTaller'] as List<dynamic>? ?? const [])) {
      if (r is! Map) continue;
      final cod = (r['codigo'] as String?)?.trim() ?? '';
      if (cod.isEmpty) continue;
      reservado[cod] = (reservado[cod] ?? 0.0) + ((r['cantidad'] as num?)?.toDouble() ?? 0.0);
    }
    final Map<String, double> despachado = {};
    for (final it in (data?['itemsDespachoBodega'] as List<dynamic>? ?? const [])) {
      if (it is! Map) continue;
      final cod = (it['codigo'] as String?)?.trim() ?? '';
      if (cod.isEmpty) continue;
      despachado[cod] = (despachado[cod] ?? 0.0) + ((it['cantidadDespachada'] as num?)?.toDouble() ?? 0.0);
    }
    final Map<String, double> pendiente = {};
    reservado.forEach((cod, cant) {
      final p = cant - (despachado[cod] ?? 0.0);
      if (p > 0) pendiente[cod] = p;
    });
    return pendiente;
  }

  // NUEVO (2026-11-17): tickets activos (no anulados ni finalizados) en
  // tiempo real, para repartir el stock apartado por orden de llegada.
  // Un documento que no se pueda leer se omite (no corta la escucha).
  @override
  Stream<List<TicketModel>> escucharTicketsActivos() {
    return firestore
        .collection('tickets')
        .where('estadoActual', whereNotIn: const ['anulado', 'finalizado'])
        .snapshotsDeServidor()
        .map((snap) {
      final List<TicketModel> tickets = [];
      for (final d in snap.docs) {
        try {
          final data = d.data();
          data['id'] = d.id;
          tickets.add(TicketModel.fromJson(data));
        } catch (e) {
          debugPrint('⚠️ Ticket ${d.id} omitido al escuchar activos: $e');
        }
      }
      return tickets;
    });
  }

  // Misma consulta que obtenerTickets sin segmento: mientras se escucha, esa
  // lectura la responde el SDK con lo que ya tiene. includeMetadataChanges:
  // sin él, si el servidor solo confirma lo que había en caché, no avisa.
  @override
  Stream<List<TicketModel>> escucharTickets() {
    final lista = ListaTicketsEnVivo(
      completosEnCopia: copiaLocal?.requerimientosCompletos,
      alConfirmar: copiaLocal?.guardarRequerimientosCompletos,
    );
    return EmuladorFirebase.porIdDescendente(firestore.collection('tickets'))
        .snapshots(includeMetadataChanges: true)
        .map((snap) => lista.aplicar(
              docs: snap.docs.map((d) => DocTicketVivo(id: d.id, datos: d.data, pendiente: d.metadata.hasPendingWrites)),
              cambiados: {for (final c in snap.docChanges) c.doc.id},
              deCache: snap.metadata.isFromCache,
            ))
        .where((tickets) => tickets != null)
        .cast<List<TicketModel>>();
  }

  // NUEVO (2026-11-17): al cerrar Proceso de Trabajo, libera de stockReservado
  // lo que quedo apartado sin despachar. Idempotente: marca el ticket con
  // reservaPendienteLiberada=true en la MISMA transaccion y, si ya estaba
  // marcado, no hace nada (nunca libera dos veces).
  @override
  Future<void> liberarReservaPendiente({required String ticketId}) async {
    try {
      final ticketRef = firestore.collection('tickets').doc(ticketId);
      await firestore.runTransaction((tx) async {
        final ticketSnap = await tx.get(ticketRef);
        if (!ticketSnap.exists) {
          throw ServerException('El ticket $ticketId no existe.');
        }
        final data = ticketSnap.data();
        if (data?['reservaPendienteLiberada'] == true) return;

        final pendientePorCodigo = _pendientePorCodigo(data);

        // Todas las lecturas de inventario antes de cualquier escritura.
        final Map<String, DocumentSnapshot<Map<String, dynamic>>> inventarioSnaps = {};
        for (final cod in pendientePorCodigo.keys) {
          final docId = _idInventarioDesdeCodigo(cod);
          if (docId.isEmpty || inventarioSnaps.containsKey(docId)) continue;
          inventarioSnaps[docId] = await tx.get(firestore.collection('inventario_bodega').doc(docId));
        }

        final bool liberaAprobado = data?['reservaAprobadaAplicada'] == true;
        pendientePorCodigo.forEach((cod, pendiente) {
          final snap = inventarioSnaps[_idInventarioDesdeCodigo(cod)];
          if (snap == null || !snap.exists) return;
          tx.update(snap.reference, _restaReservas(snap.data(), pendiente, aprobadoTambien: liberaAprobado));
        });

        tx.update(ticketRef, {'reservaPendienteLiberada': true});
      });
    } catch (e) {
      debugPrint("🚨 ERROR CRUDO DE FIREBASE (LIBERACION DE RESERVA PENDIENTE): $e");
      if (e is ServerException) rethrow;
      throw ServerException(e.toString());
    }
  }

  // NUEVO (2026-11-19): reserva OFICIAL. Suma lo pendiente del ticket
  // (repuestosTaller del servidor menos lo despachado) a
  // stockReservadoAprobado y marca el ticket en la MISMA transaccion. Si ya
  // estaba marcado, o su reserva ya se libero, no hace nada (nunca suma dos
  // veces). Quien decide cuando corresponde es ReservaAprobadaService.
  @override
  Future<void> aplicarReservaAprobada({required String ticketId}) async {
    try {
      final ticketRef = firestore.collection('tickets').doc(ticketId);
      await firestore.runTransaction((tx) async {
        final ticketSnap = await tx.get(ticketRef);
        if (!ticketSnap.exists) {
          throw ServerException('El ticket $ticketId no existe.');
        }
        final data = ticketSnap.data();
        if (data?['reservaAprobadaAplicada'] == true || data?['reservaPendienteLiberada'] == true) return;

        final pendientePorCodigo = _pendientePorCodigo(data);

        // Todas las lecturas de inventario antes de cualquier escritura.
        final Map<String, DocumentSnapshot<Map<String, dynamic>>> inventarioSnaps = {};
        for (final cod in pendientePorCodigo.keys) {
          final docId = _idInventarioDesdeCodigo(cod);
          if (docId.isEmpty || inventarioSnaps.containsKey(docId)) continue;
          inventarioSnaps[docId] = await tx.get(firestore.collection('inventario_bodega').doc(docId));
        }

        pendientePorCodigo.forEach((cod, pendiente) {
          final snap = inventarioSnaps[_idInventarioDesdeCodigo(cod)];
          if (snap == null || !snap.exists) return;
          tx.update(snap.reference, {'stockReservadoAprobado': FieldValue.increment(pendiente)});
        });

        tx.update(ticketRef, {
          'reservaAprobadaAplicada': true,
          'fechaReservaAprobada': Timestamp.now(),
        });
      });
    } catch (e) {
      debugPrint("🚨 ERROR CRUDO DE FIREBASE (RESERVA APROBADA): $e");
      if (e is ServerException) rethrow;
      throw ServerException(e.toString());
    }
  }

  // Resta [cantidad] de stockReservado (y de stockReservadoAprobado si
  // [aprobadoTambien]) a partir del documento de inventario leido. Tope en
  // cero. Con cantidad negativa suma (ajuste por delta).
  Map<String, dynamic> _restaReservas(
    Map<String, dynamic>? inventario,
    double cantidad, {
    required bool aprobadoTambien,
  }) {
    double restar(String campo) {
      final actual = (inventario?[campo] as num?)?.toDouble() ?? 0.0;
      final nuevo = actual - cantidad;
      return nuevo < 0 ? 0.0 : nuevo;
    }

    return {
      'stockReservado': restar('stockReservado'),
      if (aprobadoTambien) 'stockReservadoAprobado': restar('stockReservadoAprobado'),
    };
  }

  @override
  Future<void> anularTicketConLiberacionReserva({
    required TicketModel ticket,
  }) async {
    try {
      final ticketRef = firestore.collection('tickets').doc(ticket.id);
      await firestore.runTransaction((tx) async {
        final ticketSnap = await tx.get(ticketRef);
        if (!ticketSnap.exists) {
          throw ServerException('El ticket ${ticket.id} no existe.');
        }

        // 1. Cantidad reservada por codigo (repuestosTaller del servidor).
        final Map<String, double> reservadoPorCodigo = {};
        final evalServidor = ticketSnap.data()?['evaluacionTecnica'] as Map<String, dynamic>?;
        final repuestosServidor = evalServidor?['repuestosTaller'] as List<dynamic>? ?? [];
        for (final r in repuestosServidor) {
          if (r is Map) {
            final cod = (r['codigo'] as String?)?.trim() ?? '';
            if (cod.isEmpty) continue;
            final cant = (r['cantidad'] as num?)?.toDouble() ?? 0.0;
            reservadoPorCodigo[cod] = (reservadoPorCodigo[cod] ?? 0.0) + cant;
          }
        }

        // 2. Cantidad ya despachada por codigo (itemsDespachoBodega del
        // servidor) -- eso ya se libero en su momento, no se vuelve a tocar.
        final Map<String, double> despachadoPorCodigo = {};
        final itemsServidor = ticketSnap.data()?['itemsDespachoBodega'] as List<dynamic>? ?? [];
        for (final it in itemsServidor) {
          if (it is Map) {
            final cod = (it['codigo'] as String?)?.trim() ?? '';
            if (cod.isEmpty) continue;
            final cant = (it['cantidadDespachada'] as num?)?.toDouble() ?? 0.0;
            despachadoPorCodigo[cod] = (despachadoPorCodigo[cod] ?? 0.0) + cant;
          }
        }

        // 3. Pendiente a liberar por codigo (nunca negativo).
        final Map<String, double> pendientePorCodigo = {};
        reservadoPorCodigo.forEach((cod, reservado) {
          final despachado = despachadoPorCodigo[cod] ?? 0.0;
          final pendiente = reservado - despachado;
          if (pendiente > 0) pendientePorCodigo[cod] = pendiente;
        });

        // 4. TODAS las lecturas de inventario antes de cualquier escritura.
        final Map<String, DocumentSnapshot<Map<String, dynamic>>> inventarioSnaps = {};
        for (final cod in pendientePorCodigo.keys) {
          final docId = _idInventarioDesdeCodigo(cod);
          if (docId.isEmpty) continue;
          final ref = firestore.collection('inventario_bodega').doc(docId);
          inventarioSnaps[docId] = await tx.get(ref);
        }

        // 5. Libera stockReservado (y el oficial si estaba aprobada). Si
        // ya se habia liberado (fin de Proceso de Trabajo), no se repite.
        final bool yaLiberada = ticketSnap.data()?['reservaPendienteLiberada'] == true;
        final bool liberaAprobado = ticketSnap.data()?['reservaAprobadaAplicada'] == true;
        if (!yaLiberada) {
          pendientePorCodigo.forEach((cod, pendiente) {
            final docId = _idInventarioDesdeCodigo(cod);
            final snap = inventarioSnaps[docId];
            if (snap == null || !snap.exists) return;
            tx.update(snap.reference, _restaReservas(snap.data(), pendiente, aprobadoTambien: liberaAprobado));
          });
        }

        // 6. Escritura del ticket como anulado (mismo criterio que
        // actualizarTicket).
        final Map<String, dynamic> json = ticket.toJson();
        if (ticket.codigoProyecto == null || ticket.codigoProyecto!.trim().isEmpty) {
          json.remove('codigoProyecto');
        }
        // Marca la reserva como liberada: ninguna otra via la vuelve a soltar.
        json['reservaPendienteLiberada'] = true;
        tx.update(ticketRef, json);
      });
    } catch (e) {
      print("🚨 ERROR CRUDO DE FIREBASE (ANULACION CON LIBERACION DE RESERVA): $e");
      if (e is ServerException) rethrow;
      throw ServerException(e.toString());
    }
  }

  // ✅ NUEVO: Implementación de la lectura de historial
@override
  Future<String> subirDocumentoComercial(String ticketId, PlatformFile archivo, String tipoDocumento) async {
    try {
      final timestamp = MarcaUnica.siguiente();
      // Añadimos el tipoDocumento (ej. proforma_pdf) como prefijo para identificar rápido la telemetría
      final nombreUnico = '${tipoDocumento}_${timestamp}_${archivo.name}';
      
      // 🔧 Ruteo estricto a la celda comercial
      final ref = FirebaseStorage.instance.ref().child('tickets/$ticketId/comercial/$nombreUnico');
      
      UploadTask uploadTask;

      // ⚙️ COMPUERTA LÓGICA DE ENTORNO (Matriz Estandarizada)
      if (kIsWeb) {
        // En WEB no hay rutas del sistema operativo, inyectamos los bytes crudos
        uploadTask = ref.putData(archivo.bytes!);
      } else {
        // En MOBILE leemos la ruta física del almacenamiento local
        uploadTask = ref.putFile(File(archivo.path!));
      }
      
      return await (await uploadTask).ref.getDownloadURL();
    } catch (e) {
      throw ServerException('Fallo en la válvula de inyección comercial: $e'); 
    }
  }




@override
  Future<List<TicketModel>> obtenerTickets(SegmentoOperativo segmentoUsuario) async {
    try {
      // 1. Instanciamos la tubería principal (Query base)
      Query query = firestore.collection('tickets');
      

      // 2. Aplicamos la válvula de segmentación (Filtro por Tenant)
      
      if (segmentoUsuario != null && segmentoUsuario != SegmentoOperativo.general && segmentoUsuario != SegmentoOperativo.ninguno ) {
        print('Entramos al if si tenemos algo en segmento');
        print(segmentoUsuario);
        // Equipos del segmento (VisibilidadSegmentoService).
        final List<String> maquinasPermitidas =
            VisibilidadSegmentoService.equiposDe(segmentoUsuario).map((e) => e.name).toList();


        if (maquinasPermitidas.isNotEmpty) {
          query = query.where('equipo', whereIn: maquinasPermitidas);

        } else {
          // Bloqueo de seguridad: Si su segmento es inválido, retornamos lista vacía
          return []; 
        }
      }

// 3. Extracción ordenada
// 3. Extracción ordenada por ID de Requerimiento
// FieldPath.documentId es la clave interna que Firestore usa para identificar el documento
final ordenados = await EmuladorFirebase.docsPorIdDescendente(query);

// OT de otras máquinas que también le llegan a este segmento (Caracol:
// cosechadora, bomba, vehículo…): se traen los mantenimientos internos y la
// regla de VisibilidadSegmentoService decide cuáles ve.
final docs = [...ordenados];
if (VisibilidadSegmentoService.consultaMantenimientos(segmentoUsuario)) {
  final mantenimientos = await firestore
      .collection('tickets')
      .where('tipoRequerimiento', isEqualTo: TipoRequerimiento.mantenimientoInterno.name)
      .get();
  final ya = {for (final d in docs) d.id};
  docs.addAll(mantenimientos.docs.where((d) => !ya.contains(d.id)));
  docs.sort((a, b) => b.id.compareTo(a.id));
}

// --- [DEBUG] PUNTO DE INSPECCIÓN ---
print("🔍 [DEBUG] Consulta ejecutada. Total de documentos recibidos: ${docs.length}");

// Si este número es 0, el problema es el filtro de la query (el .where)
if (docs.isEmpty) {
  print("⚠️ [DEBUG] La consulta no trajo nada. Revisa tus filtros o el nombre de la colección.");
}
      // 4. Mapeo seguro
return docs.map((doc) {
  final data = doc.data() as Map<String, dynamic>;
  data['id'] = doc.id;
  
  try {
    return TicketModel.fromJson(data);
  } catch (e, stackTrace) {
    // Si falla aquí, tu TicketModel no está preparado para los datos que vienen de la DB
    print("🚨 [ERROR CRÍTICO] Falla al convertir a TicketModel:");
    print("Datos que causaron el error: $data");
    print("Detalle: $e");
    print("Stacktrace: $stackTrace");
    rethrow; // Esto detiene la ejecución para que veas el error en la consola
  }
}).where((t) => VisibilidadSegmentoService.ve(segmentoUsuario, t)).toList();
      
    } catch (e) {
      print("🚨 ERROR CRUDO DE FIREBASE (LECTURA HISTORIAL): $e");
      throw ServerException(e.toString());
    }
  }
}
