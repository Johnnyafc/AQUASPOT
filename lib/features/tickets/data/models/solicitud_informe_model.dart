// lib/features/tickets/data/models/solicitud_informe_model.dart

import '../../domain/entities/solicitud_informe_entity.dart';

/// Campo `solicitudInforme` del ticket: lo lee la Function
/// `generarInformeEvaluacion` (functions/src/informe_evaluacion.ts).
class SolicitudInformeModel {
  static Map<String, dynamic> toJson(SolicitudInformeEntity s) => {
        'id': s.id,
        'titulo': s.titulo,
        'datos': [for (final d in s.datos) {'etiqueta': d.etiqueta, 'valor': d.valor}],
        'hallazgos': [for (final h in s.hallazgos) {'texto': h.texto, 'fotosUrls': h.fotosUrls}],
        'tituloActividades': s.tituloActividades,
        'actividades': [
          for (final a in s.actividades)
            {'nombre': a.nombre, 'incluye': a.incluye, 'observacion': a.observacion, 'fotosUrls': a.fotosUrls},
        ],
        'nota': s.nota,
        'firma': s.firma,
      };

  static SolicitudInformeEntity? fromJson(Object? dato) {
    if (dato is! Map || dato['id'] is! String) return null;
    String texto(Map m, String campo) => '${m[campo] ?? ''}';
    Iterable<Map> mapas(String campo) => (dato[campo] as List? ?? const []).whereType<Map>();
    List<String> fotos(Map m) => [for (final u in (m['fotosUrls'] as List? ?? const [])) '$u'];
    return SolicitudInformeEntity(
      id: dato['id'] as String,
      titulo: texto(dato, 'titulo'),
      datos: [for (final d in mapas('datos')) (etiqueta: texto(d, 'etiqueta'), valor: texto(d, 'valor'))],
      hallazgos: [for (final h in mapas('hallazgos')) HallazgoInforme(texto: texto(h, 'texto'), fotosUrls: fotos(h))],
      tituloActividades: texto(dato, 'tituloActividades'),
      actividades: [
        for (final a in mapas('actividades'))
          ActividadInforme(
            nombre: texto(a, 'nombre'),
            incluye: texto(a, 'incluye'),
            observacion: texto(a, 'observacion'),
            fotosUrls: fotos(a),
          ),
      ],
      nota: dato['nota'] as String?,
      firma: texto(dato, 'firma'),
    );
  }

  /// Resultado del servidor para el último pedido (null si aún no responde).
  static String? estado(Map<String, dynamic> ticket) {
    final servidor = ticket['informeServidor'], pedido = ticket['solicitudInforme'];
    if (servidor is! Map || pedido is! Map || servidor['solicitud'] != pedido['id']) return null;
    return servidor['estado'] as String?;
  }
}
