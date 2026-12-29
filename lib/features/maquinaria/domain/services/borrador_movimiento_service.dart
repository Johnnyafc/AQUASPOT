// lib/features/maquinaria/domain/services/borrador_movimiento_service.dart
//
// 💾 Borrador de la SALIDA y del RETORNO de maquinaria: convierte lo llenado del
// formulario (DatosMovimiento) y el punto donde iba el usuario (vista y sección) a un
// BorradorLocal (datos simples + archivos aparte) y de vuelta, para que no se pierda si se
// sale de la pantalla o se recarga la página. Servicio puro Dart: sin Flutter ni Firebase.
// Reutiliza IBorradorRepository (el mismo de Mantenimiento interno).
//
// - Una clave por usuario y tipo: la salida y el retorno tienen borradores separados.
// - Los archivos (foto del horómetro, evidencias, video final) se identifican con
//   BorradorMantenimientoService.idArchivo: el mismo archivo conserva su id y no se vuelve
//   a escribir en cada guardado.
// - La vista se guarda como texto (el enum de la pantalla vive en presentation).

import '../../../tickets/domain/entities/archivo_adjunto.dart';
import '../../../tickets/domain/repositories/borrador_repository.dart';
import '../../../tickets/domain/services/borrador_mantenimiento_service.dart';
import '../entities/activos_viaje.dart';
import '../entities/datos_movimiento.dart';
import '../entities/estado_item.dart';
import '../entities/persona_movimiento.dart';
import '../entities/respuesta_item.dart';
import '../entities/tipo_movimiento.dart';

/// Lo que se recupera de un borrador: los datos y dónde iba el usuario.
typedef BorradorMovimiento = ({
  DatosMovimiento datos,
  String vista,
  String? seccionAbierta,
});

class BorradorMovimientoService {
  static const String prefijoClaves = 'draft_maquinaria_';

  /// Un borrador por usuario y tipo (PC compartida): salida y retorno van aparte.
  static String clave(TipoMovimiento tipo, String uid) => '$prefijoClaves${tipo.name}_$uid';

  /// Nada que guardar todavía: sin activos, lecturas, responsables, notas ni respuestas.
  /// La fecha y quien reporta vienen por defecto y no cuentan.
  static bool vacio(DatosMovimiento d) =>
      !d.activos.haySeleccion &&
      d.horometro == null &&
      d.fotoHorometro == null &&
      d.camaronera.trim().isEmpty &&
      d.recibe == null &&
      d.observaciones.trim().isEmpty &&
      d.videoFinal == null &&
      !d.respuestas.values.any(_tieneContenido);

  static bool _tieneContenido(RespuestaItem r) =>
      r.estado != null || r.cantidad != null || r.comentario.trim().isNotEmpty || r.evidencias.isNotEmpty;

  /// Deja solo los activos del borrador que siguen disponibles (la lista de la configuración
  /// en salida; los que están en camaronera en retorno). Un activo que ya no está se quita.
  static ActivosViaje filtrarActivos(
    ActivosViaje activos, {
    required List<String> maquinas,
    required List<String> caracoles,
    required List<String> contadores,
  }) =>
      ActivosViaje(
        serieMaquina: _siEsta(activos.serieMaquina, maquinas),
        serieCaracol: _siEsta(activos.serieCaracol, caracoles),
        serieContador: _siEsta(activos.serieContador, contadores),
      );

  static String? _siEsta(String? serie, List<String> disponibles) =>
      serie != null && disponibles.contains(serie) ? serie : null;

  // ------------------------------------------------------------ A borrador
  static BorradorLocal aBorrador(DatosMovimiento d, {String vista = 'datos', String? seccionAbierta}) {
    final archivos = <String, ArchivoAdjunto>{};
    return BorradorLocal(
      datos: {
        'tipo': d.tipo.name,
        'fecha': d.fecha?.toIso8601String(),
        'serieMaquina': d.activos.serieMaquina,
        'serieCaracol': d.activos.serieCaracol,
        'serieContador': d.activos.serieContador,
        'horometro': d.horometro,
        'fotoHorometro': d.fotoHorometro == null ? null : _agregar(archivos, 'horometro', d.fotoHorometro!),
        'camaronera': d.camaronera,
        'reporta': _personaAJson(d.reporta),
        'recibe': _personaAJson(d.recibe),
        'observaciones': d.observaciones,
        'videoFinal': d.videoFinal == null ? null : _agregar(archivos, 'video', d.videoFinal!),
        'duracionVideoMs': d.duracionVideoFinal?.inMilliseconds,
        'respuestas': [
          for (final r in d.respuestas.values.where(_tieneContenido))
            {
              'itemId': r.itemId,
              'estado': r.estado?.name,
              'cantidad': r.cantidad,
              'comentario': r.comentario,
              'evidencias': [for (final e in r.evidencias) _agregar(archivos, 'ev', e)],
            },
        ],
        'vista': vista,
        'seccionAbierta': seccionAbierta,
      },
      archivos: archivos,
    );
  }

  /// Agrega el archivo y devuelve su id. Dos archivos distintos con el mismo nombre y
  /// tamaño se numeran.
  static String _agregar(Map<String, ArchivoAdjunto> archivos, String grupo, ArchivoAdjunto a) {
    final base = BorradorMantenimientoService.idArchivo(grupo, a);
    var id = base;
    for (var n = 2; archivos.containsKey(id) && !identical(archivos[id], a); n++) {
      id = '$base-$n';
    }
    archivos[id] = a;
    return id;
  }

  static Map<String, dynamic>? _personaAJson(PersonaMovimiento? p) =>
      p == null ? null : {'uid': p.uid, 'nombre': p.nombre, 'rol': p.rol};

  // ------------------------------------------------------------ Desde borrador
  /// null si el borrador está dañado. Los archivos que ya no estén se omiten.
  static BorradorMovimiento? desdeBorrador(BorradorLocal b) {
    try {
      final m = b.datos;
      final tipo = TipoMovimiento.desdeTexto(m['tipo']) ?? TipoMovimiento.salida;
      final respuestas = <String, RespuestaItem>{};
      for (final raw in (m['respuestas'] as List? ?? const [])) {
        final r = Map<String, dynamic>.from(raw as Map);
        final itemId = r['itemId'] as String;
        respuestas[itemId] = RespuestaItem(
          itemId: itemId,
          estado: EstadoItem.desdeTexto(r['estado']),
          cantidad: (r['cantidad'] as num?)?.toInt(),
          comentario: r['comentario'] as String? ?? '',
          evidencias: [
            for (final id in (r['evidencias'] as List? ?? const [])) ?b.archivos[id.toString()],
          ],
        );
      }
      final duracion = m['duracionVideoMs'] as num?;
      final video = m['videoFinal'] == null ? null : b.archivos[m['videoFinal'].toString()];
      final foto = m['fotoHorometro'] == null ? null : b.archivos[m['fotoHorometro'].toString()];
      return (
        datos: DatosMovimiento(
          tipo: tipo,
          fecha: m['fecha'] is String ? DateTime.tryParse(m['fecha'] as String) : null,
          activos: ActivosViaje(
            serieMaquina: m['serieMaquina'] as String?,
            serieCaracol: m['serieCaracol'] as String?,
            serieContador: m['serieContador'] as String?,
          ),
          horometro: (m['horometro'] as num?)?.toDouble(),
          fotoHorometro: foto,
          camaronera: m['camaronera'] as String? ?? '',
          reporta: _personaDesdeJson(m['reporta']),
          recibe: _personaDesdeJson(m['recibe']),
          observaciones: m['observaciones'] as String? ?? '',
          videoFinal: video,
          // Sin video no tiene sentido conservar la duración.
          duracionVideoFinal: video == null || duracion == null ? null : Duration(milliseconds: duracion.toInt()),
          respuestas: respuestas,
        ),
        vista: m['vista'] as String? ?? 'datos',
        seccionAbierta: m['seccionAbierta'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  static PersonaMovimiento? _personaDesdeJson(dynamic raw) {
    if (raw is! Map) return null;
    final uid = raw['uid'];
    if (uid is! String || uid.isEmpty) return null;
    return PersonaMovimiento(
      uid: uid,
      nombre: raw['nombre'] as String? ?? '',
      rol: raw['rol'] as String? ?? '',
    );
  }
}
