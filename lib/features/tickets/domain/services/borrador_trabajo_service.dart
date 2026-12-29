// lib/features/tickets/domain/services/borrador_trabajo_service.dart
//
// 💾 Borrador de PROCESO DE TRABAJO (evidencias del taller): convierte lo llenado (técnicos,
// notas, diagnóstico de fallas, informe, fotos y videos) a un BorradorLocal y de vuelta.
// Los archivos van aparte (IndexedDB en la web, sin el límite de ~5 MB del almacenamiento
// normal), así un video grande no se pierde al salir o recargar. Reutiliza
// IBorradorRepository. Servicio puro Dart: sin Flutter ni Firebase.
//
// El diagnóstico de fallas viaja como mapas simples: la pantalla los arma y los lee con su
// propio modelo.

import '../entities/archivo_adjunto.dart';
import '../repositories/borrador_repository.dart';
import 'borrador_mantenimiento_service.dart';

/// Lo que se recupera de un borrador de trabajo.
typedef BorradorTrabajo = ({
  String nombreTecnico,
  String notas,
  List<String> tecnicos,
  List<Map<String, dynamic>> diagnosticoFallas,
  List<ArchivoAdjunto> fotos,
  List<ArchivoAdjunto> videos,
  ArchivoAdjunto? informe,
  // Fotos y videos que ya se habían subido: no se suben otra vez.
  Map<ArchivoAdjunto, String> urls,
});

class BorradorTrabajoService {
  /// Una clave por ticket. Distinta de la antigua (`draft_trabajo_<id>`, con base64): así
  /// los dos formatos no se pisan.
  static String clave(String ticketId) => 'draft_trabajo_web_$ticketId';

  static BorradorLocal aBorrador({
    required String nombreTecnico,
    required String notas,
    required List<String> tecnicos,
    required List<Map<String, dynamic>> diagnosticoFallas,
    required List<ArchivoAdjunto> fotos,
    required List<ArchivoAdjunto> videos,
    ArchivoAdjunto? informe,
    String? Function(ArchivoAdjunto archivo)? urlDe,
  }) {
    final archivos = <String, ArchivoAdjunto>{};
    final urls = <String, String>{};
    String agregar(String grupo, ArchivoAdjunto a) {
      final id = BorradorMantenimientoService.agregarArchivo(archivos, grupo, a);
      if (urlDe?.call(a) case final url?) urls[id] = url;
      return id;
    }

    return BorradorLocal(
      datos: {
        'nombreTecnico': nombreTecnico,
        'notas': notas,
        'tecnicos': tecnicos,
        'diagnosticoFallas': diagnosticoFallas,
        'fotos': [for (final a in fotos) agregar('foto', a)],
        'videos': [for (final a in videos) agregar('video', a)],
        'informe': informe == null ? null : BorradorMantenimientoService.agregarArchivo(archivos, 'informe', informe),
        'urls': urls,
      },
      archivos: archivos,
    );
  }

  /// null si el borrador está dañado. Los archivos que ya no estén se omiten.
  static BorradorTrabajo? desdeBorrador(BorradorLocal b) {
    try {
      final m = b.datos;
      List<ArchivoAdjunto> archivos(dynamic ids) => [
            for (final id in (ids as List? ?? const [])) ?b.archivos[id.toString()],
          ];
      return (
        nombreTecnico: m['nombreTecnico'] as String? ?? '',
        notas: m['notas'] as String? ?? '',
        tecnicos: [for (final t in (m['tecnicos'] as List? ?? const [])) t.toString()],
        diagnosticoFallas: [
          for (final f in (m['diagnosticoFallas'] as List? ?? const [])) Map<String, dynamic>.from(f as Map),
        ],
        fotos: archivos(m['fotos']),
        videos: archivos(m['videos']),
        informe: m['informe'] == null ? null : b.archivos[m['informe'].toString()],
        // Por identidad: la misma foto elegida dos veces son dos archivos.
        urls: Map.identity()
          ..addEntries([
            for (final e in (m['urls'] as Map? ?? const {}).entries)
              if (b.archivos[e.key.toString()] case final a?) MapEntry(a, e.value.toString()),
          ]),
      );
    } catch (_) {
      return null;
    }
  }
}
