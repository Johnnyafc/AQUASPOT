// lib/core/services/acceso_temporal_bodega_service.dart

import 'dart:math';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../../features/tickets/data/models/evento_auditoria_model.dart';
import '../../features/tickets/data/models/orden_recepcion_repuestos_model.dart';
import '../enum/proceso_auditoria.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aquaspot_postventa/core/services/lectura_servidor.dart';
import '../../features/tickets/data/models/token_recepcion_externa_model.dart';
import '../../features/tickets/data/models/ticket_model.dart';
import '../../features/tickets/domain/entities/orden_recepcion_repuestos_entity.dart';
import '../../features/tickets/domain/entities/evento_auditoria_entity.dart';

class AccesoTemporalBodegaService {
  final FirebaseFirestore _firestore;
  final FirebaseStorage? _storage;

  AccesoTemporalBodegaService({FirebaseFirestore? firestore, FirebaseStorage? storage})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage;

  /// 📸 Sube una foto de evidencia del retiro del técnico externo (sin
  /// sesión). La regla de Storage solo permite crear imágenes en
  /// tickets/{ticket}/retiros_externos/{token}/ mientras el token exista,
  /// sea de ese ticket y no se haya usado. Devuelve la URL de descarga.
  Future<String> subirFotoRetiroExterno({
    required String token,
    required String ticketId,
    required String tipo, // 'hoja' | 'materiales'
    required XFile foto,
  }) async {
    final bytes = await foto.readAsBytes();
    final nombre = foto.name.isNotEmpty ? foto.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_') : 'foto.jpg';
    final ref = (_storage ?? FirebaseStorage.instance)
        .ref('tickets/$ticketId/retiros_externos/$token/${tipo}_${DateTime.now().microsecondsSinceEpoch}_$nombre');
    await ref.putData(bytes, SettableMetadata(contentType: tipoImagen(foto.mimeType, nombre)));
    return ref.getDownloadURL();
  }

  /// Tipo de imagen para Storage. En la web el selector a veces entrega el
  /// tipo vacío; la regla exige `image/...`, así que se deduce por la
  /// extensión y, si no, se usa image/jpeg.
  static String tipoImagen(String? mimeType, String nombreArchivo) {
    final mime = mimeType?.trim() ?? '';
    if (mime.startsWith('image/')) return mime;
    final ext = nombreArchivo.contains('.') ? nombreArchivo.split('.').last.toLowerCase() : '';
    return switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      _ => 'image/jpeg',
    };
  }

  CollectionReference<Map<String, dynamic>> get _tokensCol =>
      _firestore.collection('tokens_recepcion_externa');

  /// Genera un token aleatorio seguro de 16 caracteres alfanuméricos
  static String generarTokenAleatorio() {
    const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    return List.generate(24, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  /// Construye la URL completa para el técnico externo
  static String construirUrlAcceso(String token, {String? baseOrigin}) {
    final origin = baseOrigin ?? Uri.base.origin;
    return '$origin/#/recepcion-externa?token=$token';
  }

  /// Crea un nuevo token temporal en Firestore y retorna el modelo creado
  Future<TokenRecepcionExternaModel> generarTokenParaOrden({
    required String ticketId,
    required String ordenId,
    required String tecnicoNombre,
    required String tecnicoId,
    required String creadoPor,
    Duration duracionValidez = const Duration(hours: 24),
  }) async {
    final token = generarTokenAleatorio();
    final ahora = DateTime.now();
    final expiracion = ahora.add(duracionValidez);

    final model = TokenRecepcionExternaModel(
      token: token,
      ticketId: ticketId,
      ordenId: ordenId,
      tecnicoNombre: tecnicoNombre,
      tecnicoId: tecnicoId,
      fechaCreacion: ahora,
      fechaExpiracion: expiracion,
      usado: false,
      creadoPor: creadoPor,
    );

    await _tokensCol.doc(token).set(model.toJson());
    return model;
  }

  /// Consulta y valida un token en Firestore
  Future<TokenRecepcionExternaModel?> obtenerToken(String token) async {
    if (token.trim().isEmpty) return null;
    final doc = await _tokensCol.doc(token.trim()).get(soloServidor);
    if (!doc.exists || doc.data() == null) return null;
    return TokenRecepcionExternaModel.fromJson(doc.data()!, docId: doc.id);
  }

  /// Quema el token temporal y actualiza la orden de recepción en el ticket
  Future<void> consumirTokenYConfirmarRecepcion({
    required String token,
    required String ticketId,
    required String ordenId,
    required List<ItemRecepcionRepuestoEntity> itemsValidados,
    required String nombreTecnico,
    String? notas,
    // 📸 Evidencia obligatoria del retiro (URLs ya subidas).
    required List<String> urlsHojaFirmada,
    required List<String> urlsFotosMateriales,
  }) async {
    if (urlsHojaFirmada.isEmpty || urlsFotosMateriales.isEmpty) {
      throw Exception('Suba la foto de la hoja de materiales firmada y la de los materiales retirados.');
    }
    final ticketRef = _firestore.collection('tickets').doc(ticketId);
    final tokenRef = _tokensCol.doc(token);

    await _firestore.runTransaction((transaction) async {
      // 1. Validar el token dentro de la transacción
      final tokenSnap = await transaction.get(tokenRef);
      if (!tokenSnap.exists) {
        throw Exception('El enlace de acceso temporal no existe.');
      }
      final tokenData = tokenSnap.data()!;
      if (tokenData['usado'] == true) {
        throw Exception('Este enlace ya ha sido utilizado previamente.');
      }

      // 2. Leer el ticket
      final ticketSnap = await transaction.get(ticketRef);
      if (!ticketSnap.exists || ticketSnap.data() == null) {
        throw Exception('El ticket $ticketId no fue encontrado.');
      }

      final ticketModel = TicketModel.fromJson(ticketSnap.data()!);

      // 🚫 Una orden anulada ya no se puede confirmar.
      for (final ord in ticketModel.ordenesRecepcion) {
        if (ord.id == ordenId && ord.estaAnulada) {
          throw Exception('Esta orden de retiro fue anulada por el supervisor. Solicite un nuevo enlace.');
        }
      }

      // 3. Validar integridad de cantidades y determinar si la orden es total o parcial
      for (final item in itemsValidados) {
        if (item.cantidadRecibidaTecnico < 0 ||
            item.cantidadRecibidaTecnico > item.cantidadDespachadaBodega) {
          throw Exception(
              'Error de validación: La cantidad recibida de ${item.codigo} (${item.cantidadRecibidaTecnico}) no puede superar el máximo alistado por bodega (${item.cantidadDespachadaBodega} ${item.unidad}).');
        }
      }

      bool esTotal = true;
      for (final item in itemsValidados) {
        if (!item.validado || item.cantidadRecibidaTecnico != item.cantidadDespachadaBodega) {
          esTotal = false;
          break;
        }
      }

      final ahora = DateTime.now();
      final estadoFinal = esTotal
          ? EstadoOrdenRecepcion.recibidoTotal
          : EstadoOrdenRecepcion.recibidoParcial;

      // 4. Actualizar la orden correspondiente
      final ordenesActualizadas = ticketModel.ordenesRecepcion.map((ord) {
        if (ord.id == ordenId) {
          return ord.copyWith(
            estado: estadoFinal,
            fechaRecepcion: ahora,
            items: itemsValidados,
            urlsHojaFirmada: [...ord.urlsHojaFirmada, ...urlsHojaFirmada],
            urlsFotosMateriales: [...ord.urlsFotosMateriales, ...urlsFotosMateriales],
          );
        }
        return ord;
      }).toList();

      // 5. Preparar la auditoría forense
      final detalleItems = itemsValidados
          .map((i) => '${i.codigo}: ${i.cantidadRecibidaTecnico}/${i.cantidadDespachadaBodega} ${i.unidad}')
          .join(', ');
      final eventoLog = EventoAuditoriaEntity(
        accion: 'TALLER: REPUESTOS RETIRADOS EN BODEGA POR TÉCNICO EXTERNO $nombreTecnico VÍA ENLACE TEMPORAL [$ordenId]. ESTADO: ${esTotal ? "TOTAL 100%" : "PARCIAL"}. DETALLE: ($detalleItems). '
            'EVIDENCIA: ${urlsHojaFirmada.length} foto(s) de hoja firmada y ${urlsFotosMateriales.length} de materiales.',
        usuarioNombre: nombreTecnico,
        usuarioRol: 'TECNICO_EXTERNO',
        timestamp: ahora,
        proceso: ProcesoAuditoria.taller,
        hito: HitoProceso.avance,
      );

      final historialActualizado = [...ticketModel.historialEventos, eventoLog];

      // 6. Quema del token (usado = true)
      transaction.update(tokenRef, {
        'usado': true,
        'fechaUso': FieldValue.serverTimestamp(),
        'notasUso': notas ?? '',
      });

      // 7. Guardar en el ticket
      transaction.update(ticketRef, {
        // Con el modelo completo: antes se armaban a mano y se perdían
        // observacion y la certificación del supervisor de TODAS las órdenes.
        'ordenesRecepcion': ordenesActualizadas
            .map((e) => OrdenRecepcionRepuestosModel.fromEntity(e).toJson())
            .toList(),
        // Se serializa con el modelo para conservar TODOS los campos de cada
        // evento (incluidas las etiquetas de proceso/hito/habilita).
        'historialEventos': historialActualizado
            .map((e) => EventoAuditoriaModel.fromEntity(e).toJson())
            .toList(),
        'fechaUltimaModificacion': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Busca un token no utilizado y no expirado para una orden específica
  /// 🚫 Quema los enlaces aún sin usar de una orden (al anularla), para que
  /// el técnico externo ya no pueda confirmar ni subir fotos con ellos.
  Future<void> quemarTokensDeOrden(String ordenId, {String nota = 'ORDEN ANULADA'}) async {
    final query = await _tokensCol.where('ordenId', isEqualTo: ordenId).get(soloServidor);
    for (final doc in query.docs) {
      if (doc.data()['usado'] == true) continue;
      await doc.reference.update({
        'usado': true,
        'fechaUso': FieldValue.serverTimestamp(),
        'notasUso': nota,
      });
    }
  }

  Future<TokenRecepcionExternaModel?> obtenerTokenValidoParaOrden(String ordenId) async {
    final query = await _tokensCol.where('ordenId', isEqualTo: ordenId).get(soloServidor);
    for (final doc in query.docs) {
      final token = TokenRecepcionExternaModel.fromJson(doc.data(), docId: doc.id);
      if (!token.usado && !token.estaExpirado) {
        return token;
      }
    }
    return null;
  }

  /// Obtiene el token activo existente o genera uno nuevo si no existe o expiró
  Future<TokenRecepcionExternaModel> obtenerOGenerarTokenParaOrden({
    required String ticketId,
    required String ordenId,
    required String tecnicoNombre,
    required String tecnicoId,
    required String creadoPor,
    Duration duracionValidez = const Duration(hours: 24),
  }) async {
    final existente = await obtenerTokenValidoParaOrden(ordenId);
    if (existente != null) {
      return existente;
    }
    return generarTokenParaOrden(
      ticketId: ticketId,
      ordenId: ordenId,
      tecnicoNombre: tecnicoNombre,
      tecnicoId: tecnicoId,
      creadoPor: creadoPor,
      duracionValidez: duracionValidez,
    );
  }
}

