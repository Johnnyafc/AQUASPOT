// lib/features/maquinaria/data/models/movimiento_maquinaria_model.dart
//
// Conversión entre MovimientoMaquinaria y su documento de Firestore
// (movimientos_maquinaria). Es la única capa que conoce las claves del documento.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/accesorio_faltante.dart';
import '../../domain/entities/activos_viaje.dart';
import '../../domain/entities/confirmacion_recepcion.dart';
import '../../domain/entities/discrepancia_movimiento.dart';
import '../../domain/entities/estado_item.dart';
import '../../domain/entities/item_inspeccion.dart';
import '../../domain/entities/movimiento_maquinaria.dart';
import '../../domain/entities/persona_movimiento.dart';
import '../../domain/entities/propuesta_requerimiento.dart';
import '../../domain/entities/seccion_checklist.dart';
import '../../domain/entities/seccion_inspeccion.dart';
import '../../domain/entities/tipo_movimiento.dart';
import '../../domain/services/resumen_inspeccion_service.dart';

class MovimientoMaquinariaModel {
  /// Fecha de respaldo para un documento sin fechas (no debería ocurrir).
  static final DateTime _sinFecha = DateTime.fromMillisecondsSinceEpoch(0);

  /// Documento de Firestore a partir del movimiento. Incluye recibeUid de nivel
  /// superior (para consultar) y la confirmación anidada.
  static Map<String, dynamic> aFirestore(MovimientoMaquinaria m) {
    return {
      'codigo': m.codigo,
      'tipo': m.tipo.clave,
      'fecha': Timestamp.fromDate(m.fecha),
      'activos': {
        if (m.activos.serieMaquina != null) 'serieMaquina': m.activos.serieMaquina,
        if (m.activos.serieCaracol != null) 'serieCaracol': m.activos.serieCaracol,
        if (m.activos.serieContador != null) 'serieContador': m.activos.serieContador,
      },
      'horometro': m.horometro,
      'urlFotoHorometro': m.urlFotoHorometro,
      'camaronera': m.camaronera,
      'reporta': _personaAFirestore(m.reporta),
      'recibe': _personaAFirestore(m.recibe),
      'recibeUid': m.recibe.uid,
      'observaciones': m.observaciones,
      'urlVideoFinal': m.urlVideoFinal,
      'secciones': [for (final s in m.secciones) _seccionAFirestore(s)],
      'resumen': {
        'buenos': m.resumen.buenos,
        'malos': m.resumen.malos,
        'noOperativos': m.resumen.noOperativos,
        'sinRevisar': m.resumen.sinRevisar,
      },
      'confirmacion': {
        'confirmada': m.confirmacion.confirmada,
        'porUid': m.confirmacion.porUid,
        'porNombre': m.confirmacion.porNombre,
        'fecha': _fechaAFirestore(m.confirmacion.fecha),
        if (m.confirmacion.enNombreDeUid != null) 'enNombreDeUid': m.confirmacion.enNombreDeUid,
        if (m.confirmacion.enNombreDeNombre != null) 'enNombreDeNombre': m.confirmacion.enNombreDeNombre,
      },
      'requerimientosGenerados': [for (final r in m.requerimientosGenerados) requerimientoAFirestore(r)],
      if (m.discrepancia != null) 'discrepancia': discrepanciaAFirestore(m.discrepancia!),
      if (m.accesoriosFaltantes.isNotEmpty) ...{
        'tieneAccesoriosFaltantes': true,
        'accesoriosRevisados': m.revisionAccesorios != null,
        'accesoriosFaltantes': [for (final f in m.accesoriosFaltantes) _faltanteAFirestore(f)],
      },
      'creadoEn': Timestamp.fromDate(m.creadoEn),
      'actualizadoEn': Timestamp.fromDate(m.creadoEn),
    };
  }

  /// Movimiento a partir del documento. Tolerante a campos faltantes; acepta las
  /// fechas como Timestamp, DateTime o texto ISO; un estado desconocido es null.
  /// Un tipo desconocido se lee como salida.
  static MovimientoMaquinaria desdeFirestore(Map<String, dynamic> d, String id) {
    final activos = _mapa(d['activos']);
    final resumen = _mapa(d['resumen']);
    final confirmacion = _mapa(d['confirmacion']);
    return MovimientoMaquinaria(
      id: id,
      codigo: _texto(d['codigo']),
      tipo: TipoMovimiento.desdeTexto(d['tipo']) ?? TipoMovimiento.salida,
      fecha: _fecha(d['fecha']) ?? _fecha(d['creadoEn']) ?? _sinFecha,
      activos: ActivosViaje(
        serieMaquina: _textoOpcional(activos['serieMaquina']),
        serieCaracol: _textoOpcional(activos['serieCaracol']),
        serieContador: _textoOpcional(activos['serieContador']),
      ),
      horometro: _numero(d['horometro']),
      urlFotoHorometro: _textoOpcional(d['urlFotoHorometro']),
      camaronera: _texto(d['camaronera']),
      reporta: _persona(d['reporta']),
      recibe: _persona(d['recibe']),
      observaciones: _texto(d['observaciones']),
      urlVideoFinal: _textoOpcional(d['urlVideoFinal']),
      secciones: _secciones(d['secciones']),
      resumen: ResumenInspeccion(
        buenos: _entero(resumen['buenos']) ?? 0,
        malos: _entero(resumen['malos']) ?? 0,
        noOperativos: _entero(resumen['noOperativos']) ?? 0,
        sinRevisar: _entero(resumen['sinRevisar']) ?? 0,
      ),
      confirmacion: ConfirmacionRecepcion(
        confirmada: confirmacion['confirmada'] == true,
        porUid: _textoOpcional(confirmacion['porUid']),
        porNombre: _textoOpcional(confirmacion['porNombre']),
        fecha: _fecha(confirmacion['fecha']),
        enNombreDeUid: _textoOpcional(confirmacion['enNombreDeUid']),
        enNombreDeNombre: _textoOpcional(confirmacion['enNombreDeNombre']),
      ),
      creadoEn: _fecha(d['creadoEn']) ?? _fecha(d['fecha']) ?? _sinFecha,
      requerimientosGenerados: _requerimientos(d['requerimientosGenerados']),
      discrepancia: _discrepancia(d['discrepancia']),
      accesoriosFaltantes: _faltantes(d['accesoriosFaltantes']),
      revisionAccesorios: _revision(d['revisionAccesorios']),
    );
  }

  static Map<String, dynamic> _faltanteAFirestore(AccesorioFaltante f) => {
        'itemId': f.itemId,
        'nombre': f.nombre,
        'salieron': f.salieron,
        'vuelven': f.vuelven,
      };

  /// Revisión de Logística a Firestore (el datasource la escribe al marcar).
  static Map<String, dynamic> revisionAFirestore(RevisionAccesorios r) => {
        'porUid': r.porUid,
        'porNombre': r.porNombre,
        'fecha': Timestamp.fromDate(r.fecha),
      };

  static List<AccesorioFaltante> _faltantes(Object? valor) {
    if (valor is! List) return const [];
    return [
      for (final e in valor)
        if (e is Map)
          AccesorioFaltante(
            itemId: _texto(e['itemId']),
            nombre: _texto(e['nombre']),
            salieron: _entero(e['salieron']) ?? 0,
            vuelven: _entero(e['vuelven']) ?? 0,
          ),
    ];
  }

  static RevisionAccesorios? _revision(Object? valor) {
    if (valor is! Map) return null;
    final x = _mapa(valor);
    return RevisionAccesorios(
      porUid: _texto(x['porUid']),
      porNombre: _texto(x['porNombre']),
      fecha: _fecha(x['fecha']) ?? _sinFecha,
    );
  }

  /// Discrepancia a Firestore (el datasource la usa al reportarla y al resolverla). El
  /// 'estado' general se guarda aparte para poder buscar las pendientes.
  static Map<String, dynamic> discrepanciaAFirestore(DiscrepanciaMovimiento x) => {
        'observacion': x.observacion,
        'fotosUrls': x.fotosUrls,
        'accesorios': x.accesorios,
        'ots': [for (final o in x.ots) _otAFirestore(o)],
        'porUid': x.porUid,
        'porNombre': x.porNombre,
        'fecha': Timestamp.fromDate(x.fecha),
        'estado': x.estado.name,
        if (x.resueltaPorNombre != null) 'resueltaPorNombre': x.resueltaPorNombre,
        if (x.resueltaEn != null) 'resueltaEn': Timestamp.fromDate(x.resueltaEn!),
        'nota': x.nota,
      };

  static Map<String, dynamic> _otAFirestore(OtDiscrepancia o) => {
        'activoTipo': o.activoTipo,
        'serie': o.serie,
        'ticketId': o.ticketId,
        'itemIds': o.itemIds,
        'estado': o.estado.name,
        if (o.resueltaPorNombre != null) 'resueltaPorNombre': o.resueltaPorNombre,
        if (o.resueltaEn != null) 'resueltaEn': Timestamp.fromDate(o.resueltaEn!),
        'nota': o.nota,
      };

  static DiscrepanciaMovimiento? _discrepancia(Object? valor) {
    if (valor is! Map) return null;
    final x = _mapa(valor);
    final fotos = x['fotosUrls'];
    final accesorios = x['accesorios'];
    final lista = x['ots'];
    final estado = EstadoDiscrepancia.desdeTexto(_textoOpcional(x['estado']));
    final List<OtDiscrepancia> ots;
    if (lista is List) {
      ots = [
        for (final e in lista)
          if (e is Map) _ot(_mapa(e)),
      ];
    } else {
      // Discrepancia antigua: una sola OT con los campos en la raíz.
      final ticketId = _texto(x['ticketId']);
      ots = ticketId.isEmpty
          ? const []
          : [
        OtDiscrepancia(
          activoTipo: _texto(x['activoTipo']),
          serie: _texto(x['serie']),
          ticketId: ticketId,
          estado: estado,
          resueltaPorNombre: _textoOpcional(x['resueltaPorNombre']),
          resueltaEn: _fecha(x['resueltaEn']),
          nota: _texto(x['nota']),
        ),
      ];
    }
    return DiscrepanciaMovimiento(
      observacion: _texto(x['observacion']),
      fotosUrls: fotos is List ? [for (final f in fotos) if (f is String) f] : const [],
      accesorios:
          accesorios is List ? [for (final a in accesorios) if (a is String) a] : const [],
      ots: ots,
      porUid: _texto(x['porUid']),
      porNombre: _texto(x['porNombre']),
      fecha: _fecha(x['fecha']) ?? _sinFecha,
      estadoSinOt: estado,
      resueltaPorNombre: _textoOpcional(x['resueltaPorNombre']),
      resueltaEn: _fecha(x['resueltaEn']),
      nota: _texto(x['nota']),
    );
  }

  static OtDiscrepancia _ot(Map<String, dynamic> x) {
    final ids = x['itemIds'];
    return OtDiscrepancia(
      activoTipo: _texto(x['activoTipo']),
      serie: _texto(x['serie']),
      ticketId: _texto(x['ticketId']),
      itemIds: ids is List ? [for (final i in ids) if (i is String) i] : const [],
      estado: EstadoDiscrepancia.desdeTexto(_textoOpcional(x['estado'])),
      resueltaPorNombre: _textoOpcional(x['resueltaPorNombre']),
      resueltaEn: _fecha(x['resueltaEn']),
      nota: _texto(x['nota']),
    );
  }

  /// Requerimiento generado a Firestore (el datasource lo usa al registrarlo).
  static Map<String, dynamic> requerimientoAFirestore(RequerimientoGenerado r) => {
        'ticketId': r.ticketId,
        'ticketCodigo': r.ticketCodigo,
        'activoTipo': r.activoTipo,
        'serie': r.serie,
        'creada': r.creada,
        'itemIds': r.itemIds,
        'fecha': Timestamp.fromDate(r.fecha),
      };

  /// Requerimientos del movimiento. Tolerante: lo que no es un mapa se omite.
  static List<RequerimientoGenerado> _requerimientos(Object? valor) {
    if (valor is! List) return const <RequerimientoGenerado>[];
    return [
      for (final bruto in valor)
        if (bruto is Map) _requerimientoDesde(Map<String, dynamic>.from(bruto)),
    ];
  }

  static RequerimientoGenerado _requerimientoDesde(Map<String, dynamic> r) => RequerimientoGenerado(
        ticketId: _texto(r['ticketId']),
        ticketCodigo: _texto(r['ticketCodigo']),
        activoTipo: _texto(r['activoTipo']),
        serie: _texto(r['serie']),
        creada: r['creada'] == true,
        itemIds: _textos(r['itemIds']),
        fecha: _fecha(r['fecha']) ?? _sinFecha,
      );

  static Map<String, dynamic> _personaAFirestore(PersonaMovimiento p) => {
        'uid': p.uid,
        'nombre': p.nombre,
        'rol': p.rol,
      };

  static Map<String, dynamic> _seccionAFirestore(SeccionInspeccion s) => {
        'seccion': s.seccion.clave,
        'items': [for (final i in s.items) _itemAFirestore(i)],
      };

  static Map<String, dynamic> _itemAFirestore(ItemInspeccion i) => {
        'itemId': i.itemId,
        'nombre': i.nombre,
        'estado': i.estado?.clave,
        'cantidad': i.cantidad,
        'comentario': i.comentario,
        'evidenciasUrls': i.evidenciasUrls,
      };

  static Timestamp? _fechaAFirestore(DateTime? f) => f == null ? null : Timestamp.fromDate(f);

  static PersonaMovimiento _persona(Object? valor) {
    final p = _mapa(valor);
    return PersonaMovimiento(
      uid: _texto(p['uid']),
      nombre: _texto(p['nombre']),
      rol: _texto(p['rol']),
    );
  }

  /// Secciones con sus ítems. Una sección de clave desconocida se omite.
  static List<SeccionInspeccion> _secciones(Object? valor) {
    if (valor is! List) return const <SeccionInspeccion>[];
    final secciones = <SeccionInspeccion>[];
    for (final bruta in valor) {
      final s = _mapa(bruta);
      final seccion = _seccionDesde(s['seccion']);
      if (seccion == null) continue;
      final items = <ItemInspeccion>[];
      final itemsBrutos = s['items'];
      if (itemsBrutos is List) {
        for (final bruto in itemsBrutos) {
          final i = _mapa(bruto);
          items.add(ItemInspeccion(
            itemId: _texto(i['itemId']),
            nombre: _texto(i['nombre']),
            estado: EstadoItem.desdeTexto(i['estado']),
            cantidad: _entero(i['cantidad']),
            comentario: _texto(i['comentario']),
            evidenciasUrls: _textos(i['evidenciasUrls']),
          ));
        }
      }
      secciones.add(SeccionInspeccion(seccion: seccion, items: items));
    }
    return secciones;
  }

  static SeccionChecklist? _seccionDesde(Object? clave) {
    for (final s in SeccionChecklist.values) {
      if (s.clave == clave) return s;
    }
    return null;
  }

  static Map<String, dynamic> _mapa(Object? valor) =>
      valor is Map ? Map<String, dynamic>.from(valor) : <String, dynamic>{};

  static List<String> _textos(Object? valor) =>
      valor is List ? [for (final v in valor) if (v is String) v] : <String>[];

  static String _texto(Object? valor) => valor is String ? valor : '';

  static String? _textoOpcional(Object? valor) => valor is String ? valor : null;

  static double? _numero(Object? valor) => valor is num ? valor.toDouble() : null;

  static int? _entero(Object? valor) => valor is num ? valor.toInt() : null;

  static DateTime? _fecha(Object? valor) {
    if (valor is Timestamp) return valor.toDate();
    if (valor is DateTime) return valor;
    if (valor is String) return DateTime.tryParse(valor);
    return null;
  }
}
