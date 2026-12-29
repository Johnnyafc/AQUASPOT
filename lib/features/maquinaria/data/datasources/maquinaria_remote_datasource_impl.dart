// lib/features/maquinaria/data/datasources/maquinaria_remote_datasource_impl.dart
//
// Firestore y Storage de maquinaria. Es la única capa que escribe en
// movimientos_maquinaria, estado_maquinaria y el contador metadata/contadores.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aquaspot_postventa/core/services/lectura_servidor.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

import '../../../../core/utils/marca_unica.dart';
import '../../domain/entities/accesorio_faltante.dart';
import '../../domain/entities/activos_viaje.dart';
import '../../domain/entities/estado_activo.dart';
import '../../domain/entities/movimiento_maquinaria.dart';
import '../../domain/entities/persona_movimiento.dart';
import '../../domain/entities/propuesta_requerimiento.dart';
import '../../domain/entities/tipo_movimiento.dart';
import '../../domain/entities/discrepancia_movimiento.dart';
import '../../domain/services/codigo_movimiento_service.dart';
import '../../domain/services/discrepancia_service.dart';
import '../../domain/services/estado_activo_service.dart';
import '../../domain/services/horometro_maquinaria_service.dart';
import '../../domain/services/regla_movimiento_activos_service.dart';
import '../models/estado_activo_model.dart';
import '../models/movimiento_maquinaria_model.dart';
import 'maquinaria_remote_datasource.dart';

class MaquinariaRemoteDataSourceImpl implements MaquinariaRemoteDataSource {
  final FirebaseFirestore firestore;
  final FirebaseStorage storage;

  MaquinariaRemoteDataSourceImpl({required this.firestore, required this.storage});

  @override
  Future<Map<String, dynamic>?> leerCapacidades() async {
    final doc = await firestore.collection('catalogos').doc('capacidades_maquinaria').get();
    return doc.data();
  }

  @override
  Future<List<PersonaMovimiento>> personalPorRol(String rol) async {
    final snap = await firestore
        .collection('usuarios')
        .where('rol', whereIn: {rol, rol.toUpperCase()}.toList())
        .get();
    final personas = [
      for (final doc in snap.docs)
        PersonaMovimiento(uid: doc.id, nombre: _nombreDe(doc.data()), rol: rol),
    ];
    personas.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return personas;
  }

  @override
  Future<List<String>> camaroneras() async {
    final snap = await firestore.collection('sectores_asistencia').get();
    final vistas = <String>{};
    final nombres = <String>[];
    for (final doc in snap.docs) {
      final lista = doc.data()['camaroneras'];
      if (lista is! List) continue;
      for (final c in lista) {
        final nombre = c is Map ? c['nombre'] : null;
        if (nombre is! String) continue;
        final limpio = nombre.trim();
        if (limpio.isNotEmpty && vistas.add(limpio.toUpperCase())) nombres.add(limpio);
      }
    }
    nombres.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return nombres;
  }

  @override
  Future<List<String>> camaronerasMaquinaria() async {
    final doc = await firestore.collection('catalogos').doc('camaroneras_maquinaria').get();
    final lista = doc.data()?['nombres'];
    if (lista is! List) return const [];
    return [for (final n in lista) if (n is String && n.trim().isNotEmpty) n.trim()];
  }

  @override
  Future<double?> ultimoHorometro(String serie) async {
    final doc = await firestore
        .collection('estado_maquinaria')
        .doc(EstadoActivoService.idDoc(serie, TipoActivoMaquinaria.maquina))
        .get();
    return _numero(doc.data()?['ultimoHorometro']);
  }

  @override
  String nuevoId() => firestore.collection('movimientos_maquinaria').doc().id;

  @override
  Future<String> subir(
    ArchivoAdjunto archivo, {
    required String movimientoId,
    required String carpeta,
  }) async {
    final marca = MarcaUnica.siguiente();
    final ref = storage.ref().child('maquinaria/$movimientoId/$carpeta/${marca}_${archivo.nombre}');
    await ref.putData(archivo.bytes, SettableMetadata(contentType: archivo.tipoContenido));
    return ref.getDownloadURL();
  }

  @override
  Future<MovimientoMaquinaria> registrar(MovimientoMaquinaria m) {
    final contadorRef = firestore.collection('metadata').doc('contadores');
    final estadosRef = firestore.collection('estado_maquinaria');
    final movimientoRef = firestore.collection('movimientos_maquinaria').doc(m.id);

    return firestore.runTransaction<MovimientoMaquinaria>((tx) async {
      // 1) Todas las lecturas primero: una transacción no lee después de escribir.
      final contadorSnap = await tx.get(contadorRef);
      final serieMaquina = m.activos.tieneMaquina ? m.activos.serieMaquina : null;
      double? ultimoHorometro;
      // Estados actuales de los activos del viaje (todas las lecturas antes de escribir).
      final estadosActuales = <EstadoActivo>[];
      for (final a in [
        if (serieMaquina != null) (serie: serieMaquina, tipo: TipoActivoMaquinaria.maquina),
        if (m.activos.tieneCaracol)
          (serie: m.activos.serieCaracol!, tipo: TipoActivoMaquinaria.caracol),
        if (m.activos.tieneContador)
          (serie: m.activos.serieContador!, tipo: TipoActivoMaquinaria.contador),
      ]) {
        final snap = await tx.get(estadosRef.doc(EstadoActivoService.idDoc(a.serie, a.tipo)));
        final datos = snap.data();
        if (datos == null) continue;
        estadosActuales.add(EstadoActivoModel.desdeFirestore(datos));
        if (a.tipo == TipoActivoMaquinaria.maquina) {
          ultimoHorometro = _numero(datos['ultimoHorometro']);
        }
      }
      final rechazo = ReglaMovimientoActivosService.validar(m.tipo, m.activos, estadosActuales);
      if (rechazo != null) throw ValidacionMaquinariaException(rechazo);

      // 2) Regla: el horómetro no puede ser menor al último registrado.
      final horometro = m.horometro;
      if (serieMaquina != null && horometro != null) {
        final mensaje = HorometroMaquinariaService.validar(horometro, ultimoHorometro);
        if (mensaje != null) throw ValidacionMaquinariaException(mensaje);
      }

      // 3) Código correlativo: MOV-00001, MOV-00002...
      final siguiente =
          CodigoMovimientoService.siguiente(_entero(contadorSnap.data()?['mov_count']));
      final conCodigo = m.copyWith(codigo: CodigoMovimientoService.codigo(siguiente));

      // 4) Escrituras: contador, movimiento y estado de cada activo presente.
      tx.set(contadorRef, {'mov_count': siguiente}, SetOptions(merge: true));
      tx.set(movimientoRef, MovimientoMaquinariaModel.aFirestore(conCodigo));
      for (final estado in EstadoActivoService.tras(conCodigo)) {
        tx.set(
          estadosRef.doc(EstadoActivoService.idDoc(estado.serie, estado.tipo)),
          {
            ...EstadoActivoModel.aFirestore(estado),
            'recepcionPendiente': estado.recepcionPendiente,
            // Al volver al taller se borra la camaronera de la salida anterior.
            if (estado.camaronera == null) 'camaronera': FieldValue.delete(),
          },
          SetOptions(merge: true),
        );
      }
      return conCodigo;
    });
  }

  @override
  Future<List<MovimientoMaquinaria>> pendientes(String uid, {bool todas = false}) async {
    var consulta = firestore.collection('movimientos_maquinaria').where('confirmacion.confirmada', isEqualTo: false);
    if (!todas) consulta = consulta.where('recibeUid', isEqualTo: uid);
    final snap = await consulta.get();
    final movimientos = [
      for (final doc in snap.docs) MovimientoMaquinariaModel.desdeFirestore(doc.data(), doc.id),
    ];
    // Sin orderBy en la consulta (no pide índice compuesto): se ordena aquí.
    movimientos.sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
    return movimientos.take(50).toList();
  }

  @override
  Future<void> confirmar({
    required String movimientoId,
    required PersonaMovimiento por,
    PersonaMovimiento? enNombreDe,
  }) {
    final movimientoRef = firestore.collection('movimientos_maquinaria').doc(movimientoId);
    final estadosRef = firestore.collection('estado_maquinaria');
    return firestore.runTransaction<void>((tx) async {
      final snap = await tx.get(movimientoRef);
      final datos = snap.data();
      if (datos == null) throw const ValidacionMaquinariaException('El movimiento ya no existe.');
      final m = MovimientoMaquinariaModel.desdeFirestore(datos, movimientoId);
      if (m.confirmacion.confirmada) {
        throw const ValidacionMaquinariaException('Esta recepción ya fue confirmada.');
      }
      if (DiscrepanciaService.bloqueaConfirmacion(m)) {
        throw const ValidacionMaquinariaException(
          'La recepción tiene una discrepancia pendiente de validar por el supervisor.',
        );
      }

      // Lecturas primero: estados de los activos cuyo último movimiento es este.
      final liberar = <DocumentReference<Map<String, dynamic>>>[];
      for (final a in [
        if (m.activos.tieneMaquina) (serie: m.activos.serieMaquina!, tipo: TipoActivoMaquinaria.maquina),
        if (m.activos.tieneCaracol) (serie: m.activos.serieCaracol!, tipo: TipoActivoMaquinaria.caracol),
        if (m.activos.tieneContador) (serie: m.activos.serieContador!, tipo: TipoActivoMaquinaria.contador),
      ]) {
        final ref = estadosRef.doc(EstadoActivoService.idDoc(a.serie, a.tipo));
        final estado = await tx.get(ref);
        if (estado.data()?['ultimoMovimientoId'] == movimientoId) liberar.add(ref);
      }

      tx.update(movimientoRef, {
        'confirmacion': {
          'confirmada': true,
          'porUid': por.uid,
          'porNombre': por.nombre,
          'fecha': FieldValue.serverTimestamp(),
          if (enNombreDe != null) 'enNombreDeUid': enNombreDe.uid,
          if (enNombreDe != null) 'enNombreDeNombre': enNombreDe.nombre,
        },
        'actualizadoEn': FieldValue.serverTimestamp(),
      });
      for (final ref in liberar) {
        tx.set(ref, {'recepcionPendiente': false}, SetOptions(merge: true));
      }
    });
  }

  @override
  Future<void> reportarDiscrepancia(String movimientoId, DiscrepanciaMovimiento d) {
    final ref = firestore.collection('movimientos_maquinaria').doc(movimientoId);
    return firestore.runTransaction<void>((tx) async {
      final snap = await tx.get(ref);
      final datos = snap.data();
      if (datos == null) throw const ValidacionMaquinariaException('El movimiento ya no existe.');
      final m = MovimientoMaquinariaModel.desdeFirestore(datos, movimientoId);
      if (!DiscrepanciaService.puedeReportar(m)) {
        throw const ValidacionMaquinariaException(
          'Este movimiento ya está confirmado o ya tiene una discrepancia.',
        );
      }
      tx.update(ref, {
        'discrepancia': MovimientoMaquinariaModel.discrepanciaAFirestore(d),
        'actualizadoEn': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> resolverDiscrepancia({
    required String movimientoId,
    String? ticketId,
    required EstadoDiscrepancia estado,
    required String porNombre,
    required String nota,
  }) {
    final ref = firestore.collection('movimientos_maquinaria').doc(movimientoId);
    return firestore.runTransaction<void>((tx) async {
      final snap = await tx.get(ref);
      final datos = snap.data();
      if (datos == null) throw const ValidacionMaquinariaException('El movimiento ya no existe.');
      final m = MovimientoMaquinariaModel.desdeFirestore(datos, movimientoId);
      final d = m.discrepancia;
      if (d == null || !DiscrepanciaService.bloqueaConfirmacion(m)) {
        throw const ValidacionMaquinariaException('Esa discrepancia ya fue resuelta.');
      }
      final ahora = DateTime.now();
      final DiscrepanciaMovimiento nueva;
      if (ticketId == null) {
        if (d.ots.isNotEmpty) {
          throw const ValidacionMaquinariaException('Decide la discrepancia OT por OT.');
        }
        nueva = d.copyWith(
          estadoSinOt: estado,
          resueltaPorNombre: porNombre,
          resueltaEn: ahora,
          nota: nota,
        );
      } else {
        final ot = d.ots.where((o) => o.ticketId == ticketId).firstOrNull;
        if (ot == null || !ot.estaPendiente) {
          throw const ValidacionMaquinariaException('Esa OT ya fue decidida.');
        }
        nueva = d.copyWith(ots: [
          for (final o in d.ots)
            o.ticketId == ticketId
                ? o.copyWith(
                    estado: estado,
                    resueltaPorNombre: porNombre,
                    resueltaEn: ahora,
                    nota: nota,
                  )
                : o,
        ]);
      }
      tx.update(ref, {
        'discrepancia': MovimientoMaquinariaModel.discrepanciaAFirestore(nueva),
        'actualizadoEn': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<List<MovimientoMaquinaria>> discrepanciasPendientes() async {
    final snap = await firestore
        .collection('movimientos_maquinaria')
        .where('discrepancia.estado', isEqualTo: EstadoDiscrepancia.pendiente.name)
        .get();
    final movimientos = [
      for (final doc in snap.docs) MovimientoMaquinariaModel.desdeFirestore(doc.data(), doc.id),
    ];
    movimientos.sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
    return movimientos.take(50).toList();
  }

  @override
  Future<List<MovimientoMaquinaria>> accesoriosFaltantes() async {
    // Pendientes: todos (igualdades, sin índice compuesto). Revisados: los 50 más recientes
    // por la fecha de revisión (solo salen los que ya tienen revisión).
    final pendientes = await firestore
        .collection('movimientos_maquinaria')
        .where('tieneAccesoriosFaltantes', isEqualTo: true)
        .where('accesoriosRevisados', isEqualTo: false)
        .get();
    final revisados = await firestore
        .collection('movimientos_maquinaria')
        .orderBy('revisionAccesorios.fecha', descending: true)
        .limit(50)
        .get();
    final movimientos = [
      for (final doc in [...pendientes.docs, ...revisados.docs])
        MovimientoMaquinariaModel.desdeFirestore(doc.data(), doc.id),
    ];
    movimientos.sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
    return movimientos;
  }

  @override
  Future<void> marcarAccesoriosRevisados({
    required String movimientoId,
    required PersonaMovimiento por,
  }) {
    final ref = firestore.collection('movimientos_maquinaria').doc(movimientoId);
    return firestore.runTransaction<void>((tx) async {
      final datos = (await tx.get(ref)).data();
      if (datos == null) throw const ValidacionMaquinariaException('El movimiento ya no existe.');
      final m = MovimientoMaquinariaModel.desdeFirestore(datos, movimientoId);
      if (m.revisionAccesorios != null) {
        throw const ValidacionMaquinariaException('Otra persona ya lo marcó como revisado.');
      }
      tx.update(ref, {
        'revisionAccesorios': MovimientoMaquinariaModel.revisionAFirestore(
          RevisionAccesorios(porUid: por.uid, porNombre: por.nombre, fecha: DateTime.now()),
        ),
        'accesoriosRevisados': true,
        'actualizadoEn': Timestamp.now(),
      });
    });
  }

  @override
  Future<List<EstadoActivo>> activosEnCamaronera() async {
    final snap = await firestore
        .collection('estado_maquinaria')
        .where('ubicacion', isEqualTo: UbicacionActivo.camaronera.name)
        .get();
    return [for (final doc in snap.docs) EstadoActivoModel.desdeFirestore(doc.data())];
  }

  @override
  Future<List<MovimientoMaquinaria>> salidasReferencia(ActivosViaje activos) async {
    final estadosRef = firestore.collection('estado_maquinaria');
    final movimientosRef = firestore.collection('movimientos_maquinaria');
    final vistos = <String>{};
    final salidas = <MovimientoMaquinaria>[];
    final elegidos = <(String, TipoActivoMaquinaria)>[
      if (activos.tieneMaquina) (activos.serieMaquina!, TipoActivoMaquinaria.maquina),
      if (activos.tieneCaracol) (activos.serieCaracol!, TipoActivoMaquinaria.caracol),
      if (activos.tieneContador) (activos.serieContador!, TipoActivoMaquinaria.contador),
    ];
    for (final (serie, tipo) in elegidos) {
      final estado = await estadosRef.doc(EstadoActivoService.idDoc(serie, tipo)).get(soloServidor);
      final id = estado.data()?['ultimoMovimientoId'];
      if (id is! String || id.isEmpty || !vistos.add(id)) continue;
      final movimiento = await movimientosRef.doc(id).get(soloServidor);
      final datos = movimiento.data();
      if (datos == null || datos['tipo'] != TipoMovimiento.salida.clave) continue;
      salidas.add(MovimientoMaquinariaModel.desdeFirestore(datos, movimiento.id));
    }
    return salidas;
  }

  @override
  Future<List<EstadoActivo>> estados() async {
    final snap = await firestore.collection('estado_maquinaria').get();
    final lista = [for (final doc in snap.docs) EstadoActivoModel.desdeFirestore(doc.data())];
    lista.sort((a, b) => a.serie.toLowerCase().compareTo(b.serie.toLowerCase()));
    return lista;
  }

  @override
  Future<void> guardarEstado(EstadoActivo e) {
    return firestore
        .collection('estado_maquinaria')
        .doc(EstadoActivoService.idDoc(e.serie, e.tipo))
        .set(
          {
            ...EstadoActivoModel.aFirestore(e),
            // recepcionPendiente no se escribe aquí: lo fija la salida y lo quita la confirmación.
            // Al volver al taller se borra la camaronera de la salida anterior.
            if (e.camaronera == null) 'camaronera': FieldValue.delete(),
            'actualizadoEn': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
  }

  @override
  Future<void> cambiarDisponibilidad({
    required String serie,
    required TipoActivoMaquinaria tipo,
    required bool disponible,
    required String motivo,
    required PersonaMovimiento por,
  }) {
    final ref = firestore
        .collection('estado_maquinaria')
        .doc(EstadoActivoService.idDoc(serie, tipo));
    final texto = motivo.trim();
    return ref.update({
      'disponible': disponible,
      'disponibilidadMotivo': texto.isEmpty ? FieldValue.delete() : texto,
      'disponibilidadPor': por.nombre,
      'disponibilidadEn': FieldValue.serverTimestamp(),
      'disponibilidadHistorial': FieldValue.arrayUnion([
        {
          'disponible': disponible,
          if (texto.isNotEmpty) 'motivo': texto,
          'porUid': por.uid,
          'porNombre': por.nombre,
          'en': Timestamp.now(),
        },
      ]),
    });
  }

  @override
  Future<void> registrarRequerimientoGenerado(String movimientoId, RequerimientoGenerado r) {
    return firestore.collection('movimientos_maquinaria').doc(movimientoId).update({
      'requerimientosGenerados':
          FieldValue.arrayUnion([MovimientoMaquinariaModel.requerimientoAFirestore(r)]),
      'actualizadoEn': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<List<MovimientoMaquinaria>> movimientosDeActivo(String serie) async {
    final movimientosRef = firestore.collection('movimientos_maquinaria');
    // Tres consultas de igualdad, una por rol del activo: no piden índice compuesto.
    final consultas = await Future.wait([
      for (final campo in const [
        'activos.serieMaquina',
        'activos.serieCaracol',
        'activos.serieContador',
      ])
        movimientosRef.where(campo, isEqualTo: serie).get(),
    ]);
    // Un movimiento puede salir en más de una consulta: se toma una vez por id.
    final porId = <String, MovimientoMaquinaria>{};
    for (final snap in consultas) {
      for (final doc in snap.docs) {
        porId.putIfAbsent(
          doc.id,
          () => MovimientoMaquinariaModel.desdeFirestore(doc.data(), doc.id),
        );
      }
    }
    final movimientos = porId.values.toList()
      ..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
    return movimientos.take(100).toList();
  }

  @override
  Future<List<MovimientoMaquinaria>> movimientosEntre(DateTime desde, DateTime hasta) async {
    // Días completos: desde las 00:00 de desde hasta el último instante de hasta.
    final inicio = DateTime(desde.year, desde.month, desde.day);
    final fin = DateTime(hasta.year, hasta.month, hasta.day, 23, 59, 59, 999, 999);
    final snap = await firestore
        .collection('movimientos_maquinaria')
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .where('fecha', isLessThanOrEqualTo: Timestamp.fromDate(fin))
        .get();
    final movimientos = [
      for (final doc in snap.docs) MovimientoMaquinariaModel.desdeFirestore(doc.data(), doc.id),
    ];
    // Sin orderBy en la consulta (no pide índice compuesto): se ordena aquí.
    movimientos.sort((a, b) {
      final porFecha = a.fecha.compareTo(b.fecha);
      return porFecha != 0 ? porFecha : a.creadoEn.compareTo(b.creadoEn);
    });
    return movimientos.take(2000).toList();
  }
}

/// Nombre de la persona: el campo `nombre` o, si falta, `Nombre`. Vacío si no hay.
String _nombreDe(Map<String, dynamic> datos) {
  for (final clave in const ['nombre', 'Nombre']) {
    final valor = datos[clave];
    if (valor is String && valor.trim().isNotEmpty) return valor.trim();
  }
  return '';
}

double? _numero(Object? valor) => valor is num ? valor.toDouble() : null;

int? _entero(Object? valor) => valor is num ? valor.toInt() : null;
