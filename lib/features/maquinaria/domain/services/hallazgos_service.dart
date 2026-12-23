// lib/features/maquinaria/domain/services/hallazgos_service.dart
//
// Reglas puras de los hallazgos de un movimiento de maquinaria: qué ítems
// cuentan como daño, de qué activo son, cuáles ya están reportados y cómo se
// arman el detalle, los componentes y los datos de la OT. Sin Flutter ni Firebase.

import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/formulario_mantenimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/origen_inspeccion_service.dart';

import '../entities/activos_viaje.dart';
import '../entities/estado_activo.dart';
import '../entities/estado_item.dart';
import '../entities/hallazgo_inspeccion.dart';
import '../entities/movimiento_maquinaria.dart';
import '../entities/seccion_checklist.dart';
import '../entities/tipo_movimiento.dart';

class HallazgosService {
  static const List<String> _extensionesVideo = ['.mp4', '.mov', '.webm', '.m4v', '.avi', '.mkv'];

  /// Hallazgos del movimiento: ítems con estado de hallazgo, fuera del kit de
  /// accesorios y de los activos sin serie.
  static List<HallazgoInspeccion> extraer(MovimientoMaquinaria m) {
    final hallazgos = <HallazgoInspeccion>[];
    for (final seccion in m.secciones) {
      final activo = _activoDe(seccion.seccion.origen);
      if (activo == null) continue; // kit de accesorios: no genera requerimiento
      final serie = (_serieDe(m.activos, activo) ?? '').trim();
      if (serie.isEmpty) continue;
      for (final item in seccion.items) {
        final estado = item.estado;
        if (estado == null || !estado.esHallazgo) continue;
        hallazgos.add(HallazgoInspeccion(
          activo: activo,
          serie: serie,
          seccion: seccion.seccion,
          itemId: item.itemId,
          nombre: item.nombre,
          estado: estado,
          comentario: item.comentario,
          evidenciasUrls: item.evidenciasUrls,
        ));
      }
    }
    return hallazgos;
  }

  /// Un grupo por activo con hallazgos, en el orden máquina, caracol, contador.
  static List<GrupoHallazgos> agruparPorActivo(MovimientoMaquinaria m) {
    final hallazgos = extraer(m);
    final grupos = <GrupoHallazgos>[];
    for (final activo in TipoActivoMaquinaria.values) {
      final delActivo = [for (final h in hallazgos) if (h.activo == activo) h];
      if (delActivo.isEmpty) continue;
      grupos.add(GrupoHallazgos(
        activo: activo,
        serie: delActivo.first.serie,
        hallazgos: delActivo,
      ));
    }
    return grupos;
  }

  /// Separa los hallazgos del grupo en nuevos y ya reportados en [existente].
  static ({List<HallazgoInspeccion> nuevos, List<HallazgoInspeccion> duplicados}) filtrarNuevos(
    GrupoHallazgos g,
    OrigenInspeccion? existente,
  ) {
    final nuevos = <HallazgoInspeccion>[];
    final duplicados = <HallazgoInspeccion>[];
    for (final h in g.hallazgos) {
      if (OrigenInspeccionService.yaReportado(existente, h.itemId)) {
        duplicados.add(h);
      } else {
        nuevos.add(h);
      }
    }
    return (nuevos: nuevos, duplicados: duplicados);
  }

  /// Texto del detalle de la OT: `<Salida|Retorno> <codigo> en <camaronera>: ...`.
  static String detalleDefecto(MovimientoMaquinaria m, GrupoHallazgos g) {
    final tipo = m.tipo == TipoMovimiento.retorno ? 'Retorno' : 'Salida';
    final partes = [
      for (final h in g.hallazgos) '${h.nombre} (${h.seccion.etiqueta}) — ${h.estado.etiqueta}',
    ];
    return '$tipo ${m.codigo} en ${m.camaronera}: ${partes.join('; ')}.';
  }

  /// Tipo de activo de mantenimiento: una máquina cuya serie está en [seriesBomba]
  /// (sin distinguir mayúsculas) es bomba de transferencia; si no, cosechadora.
  static TipoActivoMantenimiento tipoActivoMantenimiento(
    TipoActivoMaquinaria activo,
    String serie,
    Set<String> seriesBomba,
  ) {
    return switch (activo) {
      TipoActivoMaquinaria.maquina => _esSerieDeBomba(serie, seriesBomba)
          ? TipoActivoMantenimiento.bombaTransferencia
          : TipoActivoMantenimiento.cosechadora,
      TipoActivoMaquinaria.caracol => TipoActivoMantenimiento.caracol,
      TipoActivoMaquinaria.contador => TipoActivoMantenimiento.contador,
    };
  }

  /// true si la URL apunta a un video (mp4, mov, webm, m4v, avi o mkv).
  static bool esVideo(String url) {
    final ruta = _decodificar(url).split('?').first.toLowerCase();
    return _extensionesVideo.any(ruta.endsWith);
  }

  /// Separa las URLs en fotos y videos: ignora vacías y repetidas, conserva el orden.
  static ({List<String> fotos, List<String> videos}) clasificarEvidencias(Iterable<String> urls) {
    final vistas = <String>{};
    final fotos = <String>[];
    final videos = <String>[];
    for (final bruta in urls) {
      final url = bruta.trim();
      if (url.isEmpty || !vistas.add(url)) continue;
      if (esVideo(url)) {
        videos.add(url);
      } else {
        fotos.add(url);
      }
    }
    return (fotos: fotos, videos: videos);
  }

  /// Un componente por hallazgo elegido, con los datos del movimiento, sin baja.
  static List<ComponenteInspeccion> componentesDe(
    MovimientoMaquinaria m,
    List<HallazgoInspeccion> elegidos,
  ) =>
      [
        for (final h in elegidos)
          ComponenteInspeccion(
            movimientoId: m.id,
            movimientoCodigo: m.codigo,
            itemId: h.itemId,
            nombre: h.nombre,
            seccion: h.seccion.etiqueta,
            estado: h.estado.clave,
            comentario: h.comentario,
          ),
      ];

  /// Datos del formulario de mantenimiento interno (correctivo) para la OT del grupo.
  static DatosMantenimientoInterno datosParaOt(
    MovimientoMaquinaria m,
    GrupoHallazgos g, {
    required String detalle,
    required List<HallazgoInspeccion> elegidos,
    required TipoActivoMantenimiento tipoActivo,
    int fotosExtra = 0,
    int videosExtra = 0,
  }) {
    final evidencias = clasificarEvidencias([for (final h in elegidos) ...h.evidenciasUrls]);
    final esMaquina = g.activo == TipoActivoMaquinaria.maquina;
    return DatosMantenimientoInterno(
      tipoMantenimiento: TipoMantenimiento.correctivo,
      tipoActivo: tipoActivo,
      serieOPlaca: g.serie,
      horometro: esMaquina ? m.horometro : null,
      fechaHora: m.fecha,
      detalle: detalle,
      cantidadFotos: evidencias.fotos.length + fotosExtra,
      cantidadVideos: evidencias.videos.length + videosExtra,
      tieneFotoLectura: esMaquina && m.urlFotoHorometro != null,
    );
  }

  static TipoActivoMaquinaria? _activoDe(OrigenSeccion origen) => switch (origen) {
        OrigenSeccion.maquina => TipoActivoMaquinaria.maquina,
        OrigenSeccion.caracol => TipoActivoMaquinaria.caracol,
        OrigenSeccion.contador => TipoActivoMaquinaria.contador,
        OrigenSeccion.kit => null,
      };

  static String? _serieDe(ActivosViaje activos, TipoActivoMaquinaria activo) => switch (activo) {
        TipoActivoMaquinaria.maquina => activos.serieMaquina,
        TipoActivoMaquinaria.caracol => activos.serieCaracol,
        TipoActivoMaquinaria.contador => activos.serieContador,
      };

  static bool _esSerieDeBomba(String serie, Set<String> seriesBomba) {
    final buscada = serie.trim().toLowerCase();
    return buscada.isNotEmpty && seriesBomba.any((s) => s.trim().toLowerCase() == buscada);
  }

  /// La URL decodificada; si no se puede decodificar, tal cual.
  static String _decodificar(String url) {
    try {
      return Uri.decodeFull(url);
    } catch (_) {
      return url;
    }
  }
}
