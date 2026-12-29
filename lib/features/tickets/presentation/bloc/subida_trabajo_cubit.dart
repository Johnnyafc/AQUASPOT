// lib/features/tickets/presentation/bloc/subida_trabajo_cubit.dart
//
// 📤 Fotos y videos de Proceso de Trabajo: suben apenas se eligen, mientras la
// persona llena el formulario. Hasta 3 fotos a la vez y los videos de uno en
// uno, después de las fotos. Lo que ya subió no se repite: si algo falla, al
// reintentar solo va lo que falta.
//
// Cada archivo se identifica por su contenido (el mismo Uint8List).

import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/subida_multiple_service.dart';
import '../../domain/entities/archivo_adjunto.dart';
import '../../domain/usecases/subir_archivo_adjunto_usecase.dart';

class SubidaArchivo {
  final ArchivoAdjunto archivo;
  final bool esVideo;

  /// Enlace del archivo ya subido.
  final String? url;
  final bool fallo;

  /// De 0 a 1.
  final double avance;

  const SubidaArchivo(this.archivo, {required this.esVideo, this.url, this.fallo = false, this.avance = 0});

  bool get listo => url != null;
  int get porcentaje => (avance * 100).floor();
}

class SubidaTrabajoState {
  final Map<Uint8List, SubidaArchivo> archivos;
  const SubidaTrabajoState(this.archivos);

  int get subidos => archivos.values.where((a) => a.listo).length;
  bool get hayPendientes => archivos.values.any((a) => !a.listo && !a.fallo);

  /// "Subiendo 3 de 8 · video 45 %".
  String get resumen {
    final video = archivos.values.where((a) => a.esVideo && !a.listo && !a.fallo && a.avance > 0).firstOrNull;
    return 'Subiendo $subidos de ${archivos.length}${video == null ? '' : ' · video ${video.porcentaje} %'}';
  }
}

class SubidaTrabajoCubit extends Cubit<SubidaTrabajoState> {
  final String ticketId;
  final SubirArchivoAdjuntoUseCase subirArchivo;
  final List<Duration> esperas;

  SubidaTrabajoCubit({
    required this.ticketId,
    required this.subirArchivo,
    this.esperas = SubidaMultipleService.esperasReintento,
  }) : super(SubidaTrabajoState(LinkedHashMap.identity()));

  static const int _videosALaVez = 1;

  final Set<Uint8List> _enCurso = LinkedHashSet.identity();
  final List<Completer<void>> _esperando = [];

  SubidaArchivo? de(Uint8List? contenido) => contenido == null ? null : state.archivos[contenido];
  String? urlDe(Uint8List? contenido) => de(contenido)?.url;

  /// [url]: el archivo ya se había subido (borrador recuperado).
  void agregar(ArchivoAdjunto archivo, {required bool esVideo, String? url}) {
    if (state.archivos.containsKey(archivo.bytes)) return;
    _poner(SubidaArchivo(archivo, esVideo: esVideo, url: url, avance: url == null ? 0 : 1));
    _seguir();
  }

  /// Si estaba subiendo, se cancela y deja su lugar al siguiente.
  void quitar(Uint8List? contenido) {
    if (contenido == null || !state.archivos.containsKey(contenido)) return;
    _enCurso.remove(contenido);
    _emitir(LinkedHashMap.identity()..addAll(state.archivos)..remove(contenido));
    _seguir();
  }

  void quitarTodo() {
    _enCurso.clear();
    _emitir(LinkedHashMap.identity());
    _seguir();
  }

  void reintentar() {
    for (final a in state.archivos.values.where((a) => a.fallo).toList()) {
      _poner(SubidaArchivo(a.archivo, esVideo: a.esVideo));
    }
    _seguir();
  }

  /// Reintenta lo que falló y espera a que no quede nada por subir. Devuelve
  /// el nombre del primer archivo que no se pudo subir, o null si subió todo.
  Future<String?> esperarTodo() async {
    reintentar();
    if (state.hayPendientes) {
      final fin = Completer<void>();
      _esperando.add(fin);
      await fin.future;
    }
    return state.archivos.values.where((a) => a.fallo).firstOrNull?.archivo.nombre;
  }

  void _seguir() {
    if (isClosed) return;
    List<SubidaArchivo> enCola(bool video) => [
          for (final e in state.archivos.entries)
            if (e.value.esVideo == video && !e.value.listo && !e.value.fallo && !_enCurso.contains(e.key)) e.value,
        ];
    int activos(bool video) => _enCurso.where((c) => state.archivos[c]?.esVideo == video).length;

    enCola(false).take(SubidaMultipleService.maximoSimultaneas - activos(false)).forEach(_subir);
    if (activos(false) == 0) enCola(true).take(_videosALaVez - activos(true)).forEach(_subir);

    if (!state.hayPendientes) {
      for (final c in _esperando) {
        c.complete();
      }
      _esperando.clear();
    }
  }

  Future<void> _subir(SubidaArchivo a) async {
    final archivo = a.archivo;
    // Falso si la persona lo quitó o salió de la pantalla: la subida se cancela.
    bool vigente() => !isClosed && state.archivos.containsKey(archivo.bytes);

    _enCurso.add(archivo.bytes);
    final r = await SubidaMultipleService.subir<ArchivoAdjunto>(
      [archivo],
      nombre: (x) => x.nombre,
      esperas: esperas,
      subir: (x) => subirArchivo(
        x,
        ticketId,
        carpeta: a.esVideo ? 'evidencia_trabajo/videos' : 'evidencia_trabajo/fotos',
        alAvanzar: (avance) {
          if (!vigente()) return false;
          final antes = state.archivos[archivo.bytes]!;
          final ahora = SubidaArchivo(archivo, esVideo: a.esVideo, avance: avance);
          if (ahora.porcentaje != antes.porcentaje) _poner(ahora);
          return true;
        },
      ),
    );
    if (!vigente()) return;
    _enCurso.remove(archivo.bytes);
    _poner(r.fold(
      (_) => SubidaArchivo(archivo, esVideo: a.esVideo, fallo: true),
      (urls) => SubidaArchivo(archivo, esVideo: a.esVideo, url: urls.single, avance: 1),
    ));
    _seguir();
  }

  void _poner(SubidaArchivo a) => _emitir(LinkedHashMap.identity()..addAll(state.archivos)..[a.archivo.bytes] = a);

  void _emitir(Map<Uint8List, SubidaArchivo> archivos) {
    if (!isClosed) emit(SubidaTrabajoState(archivos));
  }

  @override
  Future<void> close() {
    for (final c in _esperando) {
      c.complete();
    }
    _esperando.clear();
    return super.close();
  }
}
