import 'dart:async';
import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/enum/segmento_operativo.dart';
import 'package:aquaspot_postventa/core/services/borrador_storage_service.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_state.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_bloc.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_event.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_state.dart';
import 'package:aquaspot_postventa/features/tecnicos/data/datasources/tecnico_remote_datasource.dart';
import 'package:aquaspot_postventa/features/tecnicos/domain/entities/tecnico_entity.dart';
import 'package:aquaspot_postventa/features/fallas/data/datasources/metrica_falla_remote_datasource.dart';
import 'package:aquaspot_postventa/features/fallas/data/models/metrica_falla_model.dart';
import 'package:aquaspot_postventa/features/fallas/domain/entities/metrica_falla_entity.dart';
import '../widgets/resumen_mantenimiento_widget.dart';
import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/utils/limites_foto.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/check_liberacion_widget.dart';
import '../widgets/copy_icon_button_widget.dart';
import '../widgets/tarjeta_no_requiere_compras_widget.dart';
import '../../domain/services/estado_despacho_service.dart';
import 'package:aquaspot_postventa/core/utils/descargador_archivos.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/borrador_trabajo_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/limite_video_service.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/subida_trabajo_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/util/lector_archivo_util.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/borrador_usecases.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_ticket_por_id_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_check_liberacion_usecase.dart';
import '../../../../injection_container.dart' as di;

class SubirEvidenciaTrabajoPage extends StatefulWidget {
  final TicketEntity ticket;
  const SubirEvidenciaTrabajoPage({super.key, required this.ticket});

  @override
  State<SubirEvidenciaTrabajoPage> createState() => _SubirEvidenciaTrabajoPageState();
}

class _SubirEvidenciaTrabajoPageState extends State<SubirEvidenciaTrabajoPage> {
  final List<PlatformFile> _fotosSeleccionadas = [];
  final List<PlatformFile> _videosSeleccionados = [];
  final TextEditingController _notasController = TextEditingController();
  final TextEditingController _tecnicoController = TextEditingController();

  final TecnicoRemoteDataSource _tecnicosDataSource = TecnicoRemoteDataSource();
  final MetricaFallaRemoteDataSource _fallasDataSource = MetricaFallaRemoteDataSource();
  final List<String> _tecnicosAsignados = [];
  final List<DiagnosticoFallaEntity> _diagnosticoFallas = [];
  PlatformFile? _archivoInformeTecnico;
  String? _urlInformeTecnicoExistente;
  String? _urlCheckLiberacion;
  bool _subiendoCheck = false;
  Timer? _debounceAutoSave;
  // Guardados del borrador en fila (web): uno espera al anterior, y borrar espera a todos.
  Future<void> _colaBorrador = Future.value();
  // true mientras se lee el ticket del servidor antes de registrar.
  bool _verificando = false;
  // Fotos y videos: suben apenas se eligen (ver SubidaTrabajoCubit).
  late final SubidaTrabajoCubit _subidas;
  StreamSubscription<SubidaTrabajoState>? _escuchaSubidas;
  // true mientras se espera que termine de subir lo que falta para registrar.
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _subidas = di.sl<SubidaTrabajoCubit>(param1: widget.ticket.id);
    // Cada archivo que termina de subir queda anotado en el borrador.
    var subidos = 0;
    _escuchaSubidas = _subidas.stream.listen((s) {
      if (s.subidos > subidos) _guardarBorrador();
      subidos = s.subidos;
    });
    _tecnicosAsignados.addAll(widget.ticket.tecnicosAsignados);
    _diagnosticoFallas.addAll(widget.ticket.diagnosticoFallas);
    _urlInformeTecnicoExistente = widget.ticket.urlInformeTecnico;
    _urlCheckLiberacion = widget.ticket.urlCheckLiberacion;

    if (widget.ticket.evidenciaTrabajo?.nombreTecnico != null) {
      _tecnicoController.text = widget.ticket.evidenciaTrabajo!.nombreTecnico!;
    } else if (_tecnicosAsignados.isNotEmpty) {
      _tecnicoController.text = _tecnicosAsignados.join(', ');
    }
    if (widget.ticket.evidenciaTrabajo?.notasTecnicas != null) {
      _notasController.text = widget.ticket.evidenciaTrabajo!.notasTecnicas!;
    }
    _cargarBorradorLocal();
    _tecnicoController.addListener(_onTextoModificado);
    _notasController.addListener(_onTextoModificado);
  }

  /// Pone a subir las fotos y videos que aún no están en la cola.
  void _subirPendientes() {
    for (final (video, lista) in [(false, _fotosSeleccionadas), (true, _videosSeleccionados)]) {
      for (final f in lista) {
        final bytes = f.bytes;
        if (bytes == null || bytes.isEmpty) continue;
        _subidas.agregar(
          ArchivoAdjunto(bytes: bytes, nombre: f.name, tipoContenido: _tipoContenidoDe(f.name)),
          esVideo: video,
        );
      }
    }
  }

  void _onTextoModificado() {
    _debounceAutoSave?.cancel();
    _debounceAutoSave = Timer(const Duration(milliseconds: 600), () {
      _guardarBorrador();
    });
  }

  bool _puedeSubirInforme(AuthState authState) {
    if (authState is! Authenticated) return false;
    final user = authState.usuario;
    final esAdminOSupervisor = user.rol == RolUsuario.admin || user.rol == RolUsuario.supervisor;
    final esSegmentoContadorOCosechadora =
        user.segmento == SegmentoOperativo.contador || user.segmento == SegmentoOperativo.cosechadora;
    return esAdminOSupervisor || esSegmentoContadorOCosechadora;
  }

  bool get _esEquipoContadorOCosechadora {
    final eq = widget.ticket.equipo;
    final detalle = (widget.ticket.equipoDetalle ?? '').toLowerCase();
    return eq == TipoEquipo.Contador ||
        eq.esTipoCosechadora ||
        // La bomba de transferencia se trabaja como una cosechadora.
        widget.ticket.mantenimientoInterno?.tipoActivo == TipoActivoMantenimiento.bombaTransferencia ||
        detalle.contains('contador') ||
        detalle.contains('cosechadora');
  }

  /// Web: el borrador con los archivos en IndexedDB. Si no hay, se intenta el formato
  /// antiguo (el que guardaba los archivos en base64 y perdía los videos grandes).
  Future<void> _cargarBorradorLocal() async {
    if (kIsWeb && await _cargarBorradorWeb()) return;
    await _cargarBorradorLegacy();
  }

  /// true si había un borrador web (aunque estuviera vacío).
  Future<bool> _cargarBorradorWeb() async {
    final guardado = await di.sl<ObtenerBorradorUseCase>()(BorradorTrabajoService.clave(widget.ticket.id));
    if (guardado == null || !mounted) return false;
    final b = BorradorTrabajoService.desdeBorrador(guardado);
    if (b == null) return false;
    PlatformFile comoPlatform(ArchivoAdjunto a) =>
        PlatformFile(name: a.nombre, size: a.bytes.length, bytes: a.bytes);
    var huboCambios = false;
    setState(() {
      if (b.nombreTecnico.isNotEmpty && _tecnicoController.text.isEmpty) {
        _tecnicoController.text = b.nombreTecnico;
        huboCambios = true;
      }
      if (b.notas.isNotEmpty && _notasController.text.isEmpty) {
        _notasController.text = b.notas;
        huboCambios = true;
      }
      if (b.fotos.isNotEmpty) {
        _fotosSeleccionadas
          ..clear()
          ..addAll(b.fotos.map(comoPlatform));
        huboCambios = true;
      }
      if (b.videos.isNotEmpty) {
        _videosSeleccionados
          ..clear()
          ..addAll(b.videos.map(comoPlatform));
        huboCambios = true;
      }
      if (b.tecnicos.isNotEmpty) {
        _tecnicosAsignados
          ..clear()
          ..addAll(b.tecnicos);
        _tecnicoController.text = _tecnicosAsignados.join(', ');
        huboCambios = true;
      }
      if (b.diagnosticoFallas.isNotEmpty) {
        _diagnosticoFallas
          ..clear()
          ..addAll(b.diagnosticoFallas.map(DiagnosticoFallaModel.fromJson));
        huboCambios = true;
      }
      if (b.informe != null) {
        _archivoInformeTecnico = comoPlatform(b.informe!);
        huboCambios = true;
      }
    });
    // Lo que ya se había subido no se sube otra vez.
    for (final (video, lista) in [(false, b.fotos), (true, b.videos)]) {
      for (final a in lista) {
        _subidas.agregar(a, esVideo: video, url: b.urls[a]);
      }
    }
    if (huboCambios && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('💾 Se restauró el borrador guardado en el dispositivo.'),
          backgroundColor: Color(0xFF005A9C),
          duration: Duration(seconds: 3),
        ),
      );
    }
    return true;
  }

  Future<void> _cargarBorradorLegacy() async {
    final draft = await BorradorStorageService.obtenerBorrador(
      BorradorStorageService.claveDraftTrabajo(widget.ticket.id),
    );
    if (draft != null && mounted) {
      final String? tec = draft['nombreTecnico'] as String?;
      final String? notas = draft['notasTecnicas'] as String?;
      bool huboCambios = false;

      if (tec != null && tec.isNotEmpty && _tecnicoController.text.isEmpty) {
        _tecnicoController.text = tec;
        huboCambios = true;
      }
      if (notas != null && notas.isNotEmpty && _notasController.text.isEmpty) {
        _notasController.text = notas;
        huboCambios = true;
      }

      // 1. Fotos: Soporte nativo + Base64 en Web con fallback a paths
      if (draft['fotos'] != null && draft['fotos'] is List) {
        final fotos = BorradorStorageService.jsonToPlatformFiles(draft['fotos'] as List);
        if (fotos.isNotEmpty) {
          _fotosSeleccionadas.clear();
          _fotosSeleccionadas.addAll(fotos);
          huboCambios = true;
        }
      } else if (draft['fotosPaths'] != null && draft['fotosPaths'] is List) {
        final fotos = BorradorStorageService.pathsToPlatformFiles(draft['fotosPaths'] as List);
        if (fotos.isNotEmpty) {
          _fotosSeleccionadas.clear();
          _fotosSeleccionadas.addAll(fotos);
          huboCambios = true;
        }
      }

      // 2. Videos: Soporte nativo + Base64 en Web con fallback a paths
      if (draft['videos'] != null && draft['videos'] is List) {
        final videos = BorradorStorageService.jsonToPlatformFiles(draft['videos'] as List);
        if (videos.isNotEmpty) {
          _videosSeleccionados.clear();
          _videosSeleccionados.addAll(videos);
          huboCambios = true;
        }
      } else if (draft['videosPaths'] != null && draft['videosPaths'] is List) {
        final videos = BorradorStorageService.pathsToPlatformFiles(draft['videosPaths'] as List);
        if (videos.isNotEmpty) {
          _videosSeleccionados.clear();
          _videosSeleccionados.addAll(videos);
          huboCambios = true;
        }
      }

      // 3. Técnicos asignados
      if (draft['tecnicosAsignados'] != null && draft['tecnicosAsignados'] is List) {
        final tecs = (draft['tecnicosAsignados'] as List).map((e) => e.toString()).toList();
        if (tecs.isNotEmpty) {
          _tecnicosAsignados.clear();
          _tecnicosAsignados.addAll(tecs);
          _tecnicoController.text = _tecnicosAsignados.join(', ');
          huboCambios = true;
        }
      }

      // 4. Diagnóstico de fallas
      if (draft['diagnosticoFallas'] != null && draft['diagnosticoFallas'] is List) {
        final fallas = (draft['diagnosticoFallas'] as List)
            .map((e) => DiagnosticoFallaModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (fallas.isNotEmpty) {
          _diagnosticoFallas.clear();
          _diagnosticoFallas.addAll(fallas);
          huboCambios = true;
        }
      }

      // 5. Informe Técnico (PDF/Excel)
      if (draft['informeTecnico'] != null) {
        final informe = BorradorStorageService.jsonToPlatformFile(draft['informeTecnico']);
        if (informe != null) {
          _archivoInformeTecnico = informe;
          huboCambios = true;
        }
      } else if (draft['informeTecnicoPath'] != null) {
        final informe = BorradorStorageService.pathToPlatformFile(draft['informeTecnicoPath'] as String);
        if (informe != null) {
          _archivoInformeTecnico = informe;
          huboCambios = true;
        }
      }

      if (huboCambios) {
        _subirPendientes();
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('💾 Se restauró el borrador guardado en el dispositivo.'),
            backgroundColor: Color(0xFF005A9C),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Web: toma YA una foto del formulario y la guarda en fila. Los archivos van a IndexedDB
  /// (sin límite de tamaño); los que no tienen contenido (restos de un borrador viejo) no
  /// se guardan.
  void _guardarBorradorWeb() {
    ArchivoAdjunto? comoAdjunto(PlatformFile f) {
      final bytes = f.bytes;
      if (bytes == null || bytes.isEmpty) return null;
      return ArchivoAdjunto(bytes: bytes, nombre: f.name, tipoContenido: _tipoContenidoDe(f.name));
    }

    List<ArchivoAdjunto> comoAdjuntos(List<PlatformFile> lista) =>
        [for (final f in lista) ?comoAdjunto(f)];

    final borrador = BorradorTrabajoService.aBorrador(
      nombreTecnico: _tecnicoController.text,
      notas: _notasController.text,
      tecnicos: List<String>.of(_tecnicosAsignados),
      diagnosticoFallas: [for (final f in _diagnosticoFallas) f.toJson()],
      fotos: comoAdjuntos(_fotosSeleccionadas),
      videos: comoAdjuntos(_videosSeleccionados),
      informe: _archivoInformeTecnico == null ? null : comoAdjunto(_archivoInformeTecnico!),
      urlDe: (a) => _subidas.urlDe(a.bytes),
    );
    final guardar = di.sl<GuardarBorradorUseCase>();
    _colaBorrador = _colaBorrador
        .then((_) => guardar(BorradorTrabajoService.clave(widget.ticket.id), borrador))
        .catchError((_) {});
  }

  /// Borra el borrador (los dos formatos) después del guardado en curso.
  Future<void> _eliminarBorradores() async {
    final eliminar = di.sl<EliminarBorradorUseCase>();
    await _colaBorrador;
    await BorradorStorageService.eliminarBorrador(
      BorradorStorageService.claveDraftTrabajo(widget.ticket.id),
    );
    await eliminar(BorradorTrabajoService.clave(widget.ticket.id));
  }

  void _guardarBorrador() {
    _debounceAutoSave?.cancel();
    if (kIsWeb) {
      _guardarBorradorWeb();
      return;
    }
    BorradorStorageService.guardarBorrador(
      clave: BorradorStorageService.claveDraftTrabajo(widget.ticket.id),
      datos: {
        'nombreTecnico': _tecnicoController.text,
        'notasTecnicas': _notasController.text,
        'fotos': BorradorStorageService.platformFilesToJson(_fotosSeleccionadas),
        'videos': BorradorStorageService.platformFilesToJson(_videosSeleccionados),
        'fotosPaths': BorradorStorageService.platformFilesToPaths(_fotosSeleccionadas),
        'videosPaths': BorradorStorageService.platformFilesToPaths(_videosSeleccionados),
        'tecnicosAsignados': _tecnicosAsignados,
        'diagnosticoFallas': _diagnosticoFallas.map((f) => f.toJson()).toList(),
        'informeTecnico': _archivoInformeTecnico != null
            ? BorradorStorageService.platformFileToJson(_archivoInformeTecnico!)
            : null,
        'informeTecnicoPath': _archivoInformeTecnico?.path,
      },
    );
  }

  void _mostrarModalAsignarTecnicos() {
    final Set<String> seleccionados = Set<String>.from(_tecnicosAsignados);
    String busqueda = '';

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setModalState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  const Icon(Icons.group_add_outlined, color: Color(0xFF005A9C)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Asignar Técnicos (${widget.ticket.id})',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 400,
                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Buscar técnico...',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onChanged: (val) {
                        setModalState(() {
                          busqueda = val.trim().toLowerCase();
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: StreamBuilder<List<TecnicoEntity>>(
                        stream: _tecnicosDataSource.escucharTecnicos(),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return Center(child: Text('Error: ${snapshot.error}'));
                          }
                          if (!snapshot.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }

                          final tecnicos = snapshot.data!.where((t) {
                            final match = busqueda.isEmpty ||
                                t.nombre.toLowerCase().contains(busqueda) ||
                                t.rol.toLowerCase().contains(busqueda);
                            return match && (t.activo || seleccionados.contains(t.nombre));
                          }).toList();

                          if (tecnicos.isEmpty) {
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.person_off_outlined, size: 40, color: Colors.grey.shade400),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No hay técnicos disponibles',
                                    style: TextStyle(color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            );
                          }

                          return ListView.builder(
                            itemCount: tecnicos.length,
                            itemBuilder: (context, idx) {
                              final tec = tecnicos[idx];
                              final isSelected = seleccionados.contains(tec.nombre);
                              return CheckboxListTile(
                                value: isSelected,
                                title: Text(tec.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(tec.rol, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                secondary: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: const Color(0xFF005A9C).withValues(alpha: 0.1),
                                  child: const Icon(Icons.person, size: 18, color: Color(0xFF005A9C)),
                                ),
                                activeColor: const Color(0xFF005A9C),
                                onChanged: (val) {
                                  setModalState(() {
                                    if (val == true) {
                                      seleccionados.add(tec.nombre);
                                    } else {
                                      seleccionados.remove(tec.nombre);
                                    }
                                  });
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF005A9C),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () {
                    setState(() {
                      _tecnicosAsignados.clear();
                      _tecnicosAsignados.addAll(seleccionados);
                      _tecnicoController.text = _tecnicosAsignados.join(', ');
                    });
                    _guardarBorrador();
                    Navigator.pop(ctx);
                  },
                  child: Text('Guardar (${seleccionados.length})'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _agregarRazonAlCatalogo({
    required String tipoEquipo,
    required String nombreCategoria,
    required String nombreSubcategoria,
    required String falla,
    required List<String> razonesActualesCatalogo,
    required String nuevaRazon,
  }) async {
    try {
      await _fallasDataSource.actualizarRazonesFalla(
        tipoEquipo: tipoEquipo,
        nombreCategoria: nombreCategoria,
        nombreSubcategoria: nombreSubcategoria,
        falla: falla,
        razones: [...razonesActualesCatalogo, nuevaRazon],
      );
    } catch (_) {
      // Si falla el guardado en catálogo, la razón igual queda aplicada a
      // este ticket; no se bloquea el flujo del técnico/supervisor por esto.
    }
  }

  void _mostrarModalDiagnosticoFallas() {
    final List<DiagnosticoFallaEntity> seleccionadas =
        List<DiagnosticoFallaEntity>.from(_diagnosticoFallas);
    final Map<String, TextEditingController> otraRazonCtrls = {};

    Widget construirSelectorRazones({
      required StateSetter setSheetState,
      required String tipoEquipo,
      required String nombreCategoria,
      required String nombreSubcategoria,
      required String falla,
      required List<String> opcionesCatalogo,
      required DiagnosticoFallaEntity diagnostico,
    }) {
      final opciones = <String>[
        ...opcionesCatalogo,
        ...diagnostico.razonesProblema.where((r) => !opcionesCatalogo.contains(r)),
      ];
      final claveCtrl = '$nombreCategoria|$nombreSubcategoria|$falla';
      final otraRazonCtrl = otraRazonCtrls.putIfAbsent(claveCtrl, () => TextEditingController());

      void actualizarRazones(List<String> nuevasRazones) {
        setSheetState(() {
          final idx = seleccionadas.indexWhere(
            (f) => f.categoria == nombreCategoria && f.subcategoria == nombreSubcategoria && f.falla == falla,
          );
          if (idx >= 0) {
            seleccionadas[idx] = seleccionadas[idx].copyWith(razonesProblema: nuevasRazones);
          }
        });
      }

      void agregarOtraRazon() {
        final texto = otraRazonCtrl.text.trim();
        if (texto.isEmpty) return;
        final yaExiste = diagnostico.razonesProblema.any((r) => r.toLowerCase() == texto.toLowerCase());
        if (!yaExiste) {
          actualizarRazones([...diagnostico.razonesProblema, texto]);
          _agregarRazonAlCatalogo(
            tipoEquipo: tipoEquipo,
            nombreCategoria: nombreCategoria,
            nombreSubcategoria: nombreSubcategoria,
            falla: falla,
            razonesActualesCatalogo: opcionesCatalogo,
            nuevaRazon: texto,
          );
        }
        otraRazonCtrl.clear();
      }

      return Container(
        margin: const EdgeInsets.only(top: 2, bottom: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.deepOrange.shade50,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.deepOrange.shade100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Razón del problema',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.deepOrange),
            ),
            const SizedBox(height: 4),
            if (opciones.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  'Esta falla no tiene razones configuradas todavía. Agrégalas desde '
                  '"Métricas y Causas de Fallas", o escribe una abajo.',
                  style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
                ),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 2,
                children: opciones.map((razon) {
                  final marcada = diagnostico.razonesProblema.contains(razon);
                  return FilterChip(
                    label: Text(razon, style: const TextStyle(fontSize: 11)),
                    selected: marcada,
                    selectedColor: Colors.deepOrange.shade200,
                    backgroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                    onSelected: (sel) {
                      final nuevas = List<String>.from(diagnostico.razonesProblema);
                      if (sel) {
                        if (!nuevas.contains(razon)) nuevas.add(razon);
                      } else {
                        nuevas.remove(razon);
                      }
                      actualizarRazones(nuevas);
                    },
                  );
                }).toList(),
              ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: otraRazonCtrl,
                    style: const TextStyle(fontSize: 12),
                    decoration: InputDecoration(
                      hintText: 'Otra razón...',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    onSubmitted: (_) => agregarOtraRazon(),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.add_circle, color: Colors.deepOrange, size: 20),
                  tooltip: 'Agregar razón',
                  onPressed: agregarOtraRazon,
                ),
              ],
            ),
          ],
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (bottomSheetCtx, setSheetState) {
            return Container(
              height: MediaQuery.of(ctx).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: const BoxDecoration(
                      color: Color(0xFF003057),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.troubleshoot, color: Colors.amber),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Diagnóstico de Fallas: ${widget.ticket.equipo.name}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                'Ticket ${widget.ticket.id}',
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder<MatrizFallasEquipoEntity>(
                      stream: _fallasDataSource.escucharMatrizEquipo(widget.ticket.equipo.name),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(child: Text('Error: ${snapshot.error}'));
                        }
                        if (!snapshot.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        final matriz = snapshot.data!;
                        final categorias = matriz.categorias;

                        if (categorias.isEmpty) {
                          return const Center(
                            child: Text('No hay catálogo de fallas configurado para este equipo.'),
                          );
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: categorias.length,
                          itemBuilder: (context, catIdx) {
                            final cat = categorias[catIdx];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 1,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(color: Colors.grey.shade300),
                              ),
                              child: ExpansionTile(
                                initiallyExpanded: true,
                                title: Text(
                                  cat.nombre,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Color(0xFF003057),
                                  ),
                                ),
                                children: [
                                  if (cat.subcategorias.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: Text(
                                        'Sin partes configuradas en esta categoría.',
                                        style: TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic),
                                      ),
                                    )
                                  else
                                    ...cat.subcategorias.map((sub) {
                                      return Container(
                                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF9FBFC),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: Colors.blueGrey.shade100),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: Colors.blueGrey.shade50,
                                                borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.device_hub, size: 15, color: Color(0xFF003057)),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    sub.nombre,
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 13,
                                                      color: Color(0xFF003057),
                                                    ),
                                                  ),
                                                  const Spacer(),
                                                  Text(
                                                    '${sub.fallas.length} fallas',
                                                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (sub.fallas.isEmpty)
                                              const Padding(
                                                padding: EdgeInsets.all(8.0),
                                                child: Text(
                                                  'Sin fallas definidas en esta parte.',
                                                  style: TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic),
                                                ),
                                              )
                                            else
                                              ...sub.fallas.map((falla) {
                                                final idxSel = seleccionadas.indexWhere(
                                                  (f) =>
                                                      f.categoria == cat.nombre &&
                                                      f.subcategoria == sub.nombre &&
                                                      f.falla == falla,
                                                );
                                                final isChecked = idxSel >= 0;

                                                return Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    CheckboxListTile(
                                                      dense: true,
                                                      value: isChecked,
                                                      title: Text(falla, style: const TextStyle(fontSize: 13)),
                                                      activeColor: Colors.deepOrange,
                                                      onChanged: (val) {
                                                        setSheetState(() {
                                                          if (val == true) {
                                                            seleccionadas.add(DiagnosticoFallaEntity(
                                                              categoria: cat.nombre,
                                                              subcategoria: sub.nombre,
                                                              falla: falla,
                                                            ));
                                                          } else {
                                                            seleccionadas.removeWhere(
                                                              (f) =>
                                                                  f.categoria == cat.nombre &&
                                                                  f.subcategoria == sub.nombre &&
                                                                  f.falla == falla,
                                                            );
                                                          }
                                                        });
                                                      },
                                                    ),
                                                    if (isChecked)
                                                      Padding(
                                                        padding: const EdgeInsets.only(left: 28, right: 12, bottom: 10),
                                                        child: construirSelectorRazones(
                                                          setSheetState: setSheetState,
                                                          tipoEquipo: widget.ticket.equipo.name,
                                                          nombreCategoria: cat.nombre,
                                                          nombreSubcategoria: sub.nombre,
                                                          falla: falla,
                                                          opcionesCatalogo: sub.razonesPorFalla[falla] ?? const [],
                                                          diagnostico: seleccionadas[idxSel],
                                                        ),
                                                      ),
                                                  ],
                                                );
                                              }),
                                          ],
                                        ),
                                      );
                                    }),
                                  const SizedBox(height: 6),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          offset: const Offset(0, -2),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${seleccionadas.length} fallas seleccionadas',
                            style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.blueGrey),
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Guardar Diagnóstico'),
                          onPressed: () {
                            setState(() {
                              _diagnosticoFallas.clear();
                              _diagnosticoFallas.addAll(seleccionadas);
                            });
                            _guardarBorrador();
                            Navigator.pop(ctx);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      for (final ctrl in otraRazonCtrls.values) {
        ctrl.dispose();
      }
    });
  }

  Future<void> _seleccionarInformeTecnico() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx'],
      withData: true,
    );

    if (result != null && result.files.isNotEmpty) {
      if (!mounted) return;
      final archivo = result.files.first;
      setState(() {
        _archivoInformeTecnico = archivo;
      });
      _guardarBorrador();

      final authState = context.read<AuthBloc>().state;
      String operador = 'OPERADOR';
      String rol = 'TECNICO';
      if (authState is Authenticated) {
        operador = authState.usuario.nombre;
        rol = authState.usuario.rol.name.toUpperCase();
      }

      // El ticket de hoy: con la copia de cuando se abrió la pantalla se
      // borraría de la auditoría lo registrado después (ej. el check).
      final ticketVivo = await _ticketActual();
      if (!mounted) return;
      context.read<TicketBloc>().add(
        SubirInformeTecnicoEvent(
          ticket: ticketVivo,
          archivo: archivo,
          nombreUsuario: operador,
          rolUsuario: rol,
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('📄 Subiendo informe técnico: ${archivo.name}...'),
            backgroundColor: Colors.teal,
          ),
        );
      }
    }
  }

  /// ✅ Elige el check de liberación (PDF o foto) y lo guarda en el momento.
  Future<void> _seleccionarCheckLiberacion() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: SubirCheckLiberacionUseCase.extensiones,
      withData: true,
    );
    if (!mounted || result == null || result.files.isEmpty) return;
    final archivo = result.files.first;
    final authState = context.read<AuthBloc>().state;
    if (archivo.bytes == null || authState is! Authenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo leer el archivo. Intente de nuevo.'), backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => _subiendoCheck = true);
    context.read<TicketBloc>().add(
          SubirCheckLiberacionEvent(
            ticketId: widget.ticket.id,
            archivo: ArchivoAdjunto(bytes: archivo.bytes!, nombre: archivo.name),
            nombreUsuario: authState.usuario.nombre,
            rolUsuario: authState.usuario.rol.name.toUpperCase(),
          ),
        );
  }

  /// 📷 Toma una foto o graba un video con la cámara y lo agrega a la misma
  /// lista que lo elegido desde archivos (el envío no cambia).
  Future<void> _tomarConCamara({required bool video}) async {
    try {
      final picker = ImagePicker();
      final XFile? x = video
          ? await picker.pickVideo(source: ImageSource.camera, maxDuration: LimiteVideoService.duracionMaxima)
          : await picker.pickImage(source: ImageSource.camera, maxWidth: ladoMaximoFoto, maxHeight: ladoMaximoFoto, imageQuality: 75);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      final nombre = x.name.isNotEmpty
          ? x.name
          : '${video ? 'video' : 'foto'}_${DateTime.now().millisecondsSinceEpoch}.${video ? 'mp4' : 'jpg'}';
      // Fuera de web la subida usa la ruta del archivo; en web, los bytes.
      final archivo = PlatformFile(name: nombre, size: bytes.length, bytes: bytes, path: kIsWeb ? null : x.path);
      // El navegador no respeta la duración máxima al grabar: se revisa aquí.
      if (video && !await _aceptaVideo(archivo, duracion: await LectorArchivoUtil.duracionVideo(x))) return;
      if (!mounted) return;
      setState(() => (video ? _videosSeleccionados : _fotosSeleccionadas).add(archivo));
      _subirPendientes();
      _guardarBorrador();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('🛑 No se pudo usar la cámara: $e. Use "Desde archivos".'), backgroundColor: Colors.red),
      );
    }
  }

  /// Si el video es muy largo o pesado, pregunta antes de adjuntarlo.
  Future<bool> _aceptaVideo(PlatformFile video, {Duration? duracion}) async {
    final aviso = LimiteVideoService.aviso(bytes: video.size, duracion: duracion);
    if (aviso == null) return true;
    if (!mounted) return false;
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Video muy grande'),
            content: Text('${video.name}\n\n$aviso'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No adjuntar')),
              ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Adjuntar igual')),
            ],
          ),
        ) ??
        false;
  }

  /// Fotos de la galería, reducidas igual que las de la cámara.
  Future<void> _elegirFotos() async {
    try {
      final elegidas = await ImagePicker()
          .pickMultiImage(maxWidth: ladoMaximoFoto, maxHeight: ladoMaximoFoto, imageQuality: 75);
      final fotos = <PlatformFile>[];
      for (final x in elegidas) {
        final bytes = await x.readAsBytes();
        fotos.add(PlatformFile(name: x.name, size: bytes.length, bytes: bytes, path: kIsWeb ? null : x.path));
      }
      if (fotos.isEmpty || !mounted) return;
      setState(() => _fotosSeleccionadas.addAll(fotos));
      _subirPendientes();
      _guardarBorrador();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('🛑 No se pudieron adjuntar las fotos: $e'), backgroundColor: Colors.red),
      );
    }
  }

  /// Botones de una sección de evidencia: cámara y almacenamiento.
  Widget _botonesEvidencia({required bool video}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          ElevatedButton.icon(
            onPressed: () => _tomarConCamara(video: video),
            icon: Icon(video ? Icons.videocam : Icons.photo_camera),
            label: Text(video ? 'Grabar video' : 'Tomar foto'),
          ),
          OutlinedButton.icon(
            onPressed: video ? _elegirVideos : _elegirFotos,
            icon: Icon(video ? Icons.video_library_outlined : Icons.photo_library_outlined),
            label: const Text('Desde archivos'),
          ),
        ]),
      );

  /// Tipo de contenido según la extensión (para que el navegador lo guarde bien).
  static String? _tipoContenidoDe(String nombre) {
    final punto = nombre.lastIndexOf('.');
    final extension = punto < 0 ? '' : nombre.substring(punto + 1).toLowerCase();
    return switch (extension) {
      'mp4' => 'video/mp4',
      'mov' => 'video/quicktime',
      'webm' => 'video/webm',
      '3gp' => 'video/3gpp',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'heic' => 'image/heic',
      'webp' => 'image/webp',
      'pdf' => 'application/pdf',
      _ => null,
    };
  }

  /// Descarga los archivos al dispositivo (carpeta de descargas del navegador). Avisa una
  /// sola vez con el resultado; los que no tienen contenido se cuentan aparte.
  Future<void> _descargarArchivos(List<PlatformFile> archivos) async {
    final mensajero = ScaffoldMessenger.of(context);
    void avisar(String texto, {bool error = false}) => mensajero.showSnackBar(
          SnackBar(content: Text(texto), backgroundColor: error ? Colors.red : Colors.green.shade700),
        );
    if (!soportaDescarga) {
      avisar('La descarga está disponible desde el navegador.', error: true);
      return;
    }
    var descargados = 0;
    var sinContenido = 0;
    for (final f in archivos) {
      final bytes = f.bytes;
      if (bytes == null || bytes.isEmpty) {
        sinContenido++;
        continue;
      }
      if (await descargarArchivo(bytes: bytes, nombre: f.name, tipoContenido: _tipoContenidoDe(f.name))) {
        descargados++;
      }
    }
    if (!mounted) return;
    final partes = [
      if (descargados > 0) 'Descargados: $descargados',
      if (sinContenido > 0) '$sinContenido sin contenido (se perdieron del borrador)',
    ];
    avisar(
      partes.isEmpty ? 'No se pudo descargar.' : partes.join(' · '),
      error: descargados == 0,
    );
  }

  Future<void> _elegirVideos() async {
    final result = await FilePicker.pickFiles(
      type: FileType.video,
      allowMultiple: true,
      withData: true, // ⚠️ CRÍTICO: Debe ser true para que funcione su validación kIsWeb en el DataSource
    );

    if (result == null) return;
    for (final video in result.files) {
      if (!await _aceptaVideo(video)) continue;
      if (!mounted) return;
      setState(() => _videosSeleccionados.add(video));
    }
    if (!mounted) return;
    _subirPendientes();
    _guardarBorrador();
  }

  /// El ticket como está hoy en el servidor; si no se puede leer, la copia en memoria. Así
  /// no se decide (ni se escribe) con una copia vieja si otra pestaña u otro usuario ya
  /// validó el despacho.
  Future<TicketEntity> _ticketActual() async {
    final ticketState = context.read<TicketBloc>().state;
    final enMemoria = ticketState.tickets.firstWhere(
      (t) => t.id == widget.ticket.id,
      orElse: () => ticketState.historial.firstWhere(
        (t) => t.id == widget.ticket.id,
        orElse: () => widget.ticket,
      ),
    );
    final resultado = await di.sl<ObtenerTicketPorIdUseCase>()(widget.ticket.id);
    return resultado.fold((_) => enMemoria, (fresco) => fresco);
  }

  /// Por qué no se puede registrar el trabajo todavía, o null si se puede.
  static String? _motivoNoRegistra(TicketEntity t) {
    if (!t.trabajoIniciado) return '⚠️ Debe iniciar el trabajo físico antes de registrar evidencias.';
    if (!t.puedeLiberarEnTaller) {
      return '⚠️ Para finalizar el trabajo, se requiere que al menos un lote de repuestos haya sido recibido en taller y validado su consumo por el supervisor.';
    }
    // 📦 PICKING: no se finaliza el trabajo mientras Bodega no haya
    // despachado todos los materiales (picking finalizado).
    if (!EstadoDespachoService.materialesDespachados(t)) {
      return '⚠️ Bodega aún no despacha todos los materiales (picking sin finalizar). No se puede finalizar el trabajo.';
    }
    return null;
  }

  Future<TicketEntity> _leerTicket() async {
    setState(() => _verificando = true);
    try {
      return await _ticketActual();
    } finally {
      if (mounted) setState(() => _verificando = false);
    }
  }

  Future<void> _ejecutarEnvio() async {
    if (_verificando || _enviando) return;
    void avisar(String texto, [Color color = Colors.red]) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto), backgroundColor: color));

    var liveTicket = await _leerTicket();
    if (!mounted) return;
    final antes = _motivoNoRegistra(liveTicket);
    if (antes != null) return avisar(antes);

    if (_fotosSeleccionadas.isEmpty && _videosSeleccionados.isEmpty) {
      return avisar('Debe adjuntar al menos una evidencia visual.', Colors.orange);
    }
    final vacio = [..._fotosSeleccionadas, ..._videosSeleccionados]
        .where((f) => f.bytes == null || f.bytes!.isEmpty)
        .firstOrNull;
    if (vacio != null) return avisar('"${vacio.name}" se perdió del borrador. Quítelo y vuelva a adjuntarlo.');

    // Espera lo que falte por subir (casi siempre ya subió mientras llenaba).
    if (_subidas.state.subidos < _fotosSeleccionadas.length + _videosSeleccionados.length) {
      setState(() => _enviando = true);
      final falla = await _subidas.esperarTodo();
      if (!mounted) return;
      setState(() => _enviando = false);
      if (falla != null) {
        return avisar('No se pudo subir "$falla". Lo demás ya quedó subido: vuelva a intentarlo y solo irá lo que falta.');
      }
      // Pudo pasar un rato: se vuelve a revisar con el ticket de ahora.
      liveTicket = await _leerTicket();
      if (!mounted) return;
      final despues = _motivoNoRegistra(liveTicket);
      if (despues != null) return avisar(despues);
    }
    final fotosUrls = [for (final f in _fotosSeleccionadas) ?_subidas.urlDe(f.bytes)];
    final videosUrls = [for (final f in _videosSeleccionados) ?_subidas.urlDe(f.bytes)];
    if (fotosUrls.length + videosUrls.length < _fotosSeleccionadas.length + _videosSeleccionados.length) {
      return avisar('Todavía se está subiendo un archivo. Vuelva a intentarlo.', Colors.orange);
    }
    final authState = context.read<AuthBloc>().state;
    String nombreOperario = 'SISTEMA';
    String rolOperario = 'DESCONOCIDO';
    
    if (authState is Authenticated) {
      nombreOperario = authState.usuario.nombre; 
      rolOperario = authState.usuario.rol.name.toUpperCase();
    }

    final String nombreTecnico = _tecnicosAsignados.isNotEmpty
        ? _tecnicosAsignados.join(', ')
        : (liveTicket.evidenciaTrabajo?.nombreTecnico?.isNotEmpty == true
            ? liveTicket.evidenciaTrabajo!.nombreTecnico!
            : nombreOperario);
    final ticketConDatosActuales = liveTicket.copyWith(
      tecnicosAsignados: _tecnicosAsignados,
      diagnosticoFallas: _diagnosticoFallas,
      urlInformeTecnico: _urlInformeTecnicoExistente,
    );
    context.read<TicketBloc>().add(
      ProcesarEvidenciaTrabajoEvent(
        ticket: ticketConDatosActuales,
        fotosUrls: fotosUrls,
        videosUrls: videosUrls,
        notasTecnicas: _notasController.text,
        nombreTecnico: nombreTecnico,
        nombreUsuario: nombreOperario, 
        rolUsuario:  rolOperario,            
      )
    );
  }

  Future<void> _confirmarSalida() async {
    final salir = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('El trabajo aún se está enviando'),
        content: const Text('Si sale ahora, el trabajo NO queda registrado. Lo que ya subió se conserva en el borrador.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salir')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Seguir esperando')),
        ],
      ),
    );
    if (salir == true && mounted) Navigator.pop(context);
  }

  Future<void> _confirmarDescartarBorrador() async {
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Text('Descartar Borrador'),
          ],
        ),
        content: const Text(
          '¿Desea eliminar el borrador de trabajo guardado localmente? Se restablecerán las fotos, notas y asignaciones.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      await _eliminarBorradores();
      if (!mounted) return;
      setState(() {
        _subidas.quitarTodo();
        _fotosSeleccionadas.clear();
        _videosSeleccionados.clear();
        _archivoInformeTecnico = null;
        _notasController.clear();
        if (widget.ticket.evidenciaTrabajo?.notasTecnicas != null) {
          _notasController.text = widget.ticket.evidenciaTrabajo!.notasTecnicas!;
        }
        _tecnicosAsignados.clear();
        _tecnicosAsignados.addAll(widget.ticket.tecnicosAsignados);
        if (_tecnicosAsignados.isNotEmpty) {
          _tecnicoController.text = _tecnicosAsignados.join(', ');
        } else {
          _tecnicoController.clear();
        }
        _diagnosticoFallas.clear();
        _diagnosticoFallas.addAll(widget.ticket.diagnosticoFallas);
        _urlInformeTecnicoExistente = widget.ticket.urlInformeTecnico;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🗑️ Borrador de trabajo descartado.'),
            backgroundColor: Colors.blueGrey,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _debounceAutoSave?.cancel();
    _escuchaSubidas?.cancel();
    _subidas.close();
    _tecnicoController.removeListener(_onTextoModificado);
    _notasController.removeListener(_onTextoModificado);
    _tecnicoController.dispose();
    _notasController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;

    return PopScope(
      canPop: !_enviando,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) _confirmarSalida();
      },
      child: Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ejecución: ${widget.ticket.id}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Text('Autoguardado local activo 💾', style: TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        backgroundColor: Colors.blueGrey.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Descartar Borrador',
            onPressed: _enviando ? null : _confirmarDescartarBorrador,
          ),
        ],
      ),
      body: BlocListener<TicketBloc, TicketState>(
        listenWhen: TicketState.esCambioPropio,
        listener: (context, state) {
          if (_subiendoCheck &&
              (state.status == TicketStatus.operationSuccess || state.status == TicketStatus.error)) {
            setState(() => _subiendoCheck = false);
          }
          final vivo = state.currentTicket;
          if (vivo?.id == widget.ticket.id && vivo?.urlCheckLiberacion != null) {
            setState(() => _urlCheckLiberacion = vivo!.urlCheckLiberacion);
          }
          if (state.status == TicketStatus.operationSuccess) {
            if (state.message.contains('Evidencia procesada') || state.message.contains('finalizar')) {
              _eliminarBorradores();
              Navigator.pop(context);
            } else {
              // Notificaciones de éxito para Asignar Técnicos, Diagnóstico o Informe Técnico
              if (state.currentTicket?.urlInformeTecnico != null) {
                setState(() {
                  _urlInformeTecnicoExistente = state.currentTicket!.urlInformeTecnico;
                  _archivoInformeTecnico = null;
                });
                _guardarBorrador();
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.green.shade700,
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          } else if (state.status == TicketStatus.error) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message), backgroundColor: Colors.red));
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TarjetaNoRequiereComprasWidget(ticket: widget.ticket),
              const Text("Datos del Equipo (Bloqueado)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
              const SizedBox(height: 12),
              _buildDataCardBloqueada(),
              
              const SizedBox(height: 20),
              // 🛠️ SECCIÓN DE GESTIÓN OPERATIVA: Técnicos, Diagnóstico e Informe Técnico
              _buildControlOperativoSection(authState),

              const SizedBox(height: 24),
              const Text("Evidencia Multimedia", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
              const SizedBox(height: 12),
              
              // Selector de Fotos
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.blueGrey.shade200)),
                clipBehavior: Clip.antiAlias,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ListTile(
                    leading: const Icon(Icons.add_a_photo, color: Colors.blueGrey),
                    title: const Text('Adjuntar Fotografías'),
                    subtitle: Text('${_fotosSeleccionadas.length} fotos seleccionadas'),
                    trailing: IconButton(
                      icon: const Icon(Icons.download_outlined),
                      tooltip: 'Descargar todas las fotos',
                      onPressed: _fotosSeleccionadas.isEmpty ? null : () => _descargarArchivos(_fotosSeleccionadas),
                    ),
                  ),
                  _botonesEvidencia(video: false),
                ]),
              ),
              _buildGaleriaFotos(),
              const SizedBox(height: 12),
              
              // Selector de Videos
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.blueGrey.shade200)),
                clipBehavior: Clip.antiAlias,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ListTile(
                    leading: const Icon(Icons.video_call, color: Colors.blueGrey),
                    title: const Text('Adjuntar Videos'),
                    subtitle: Text('${_videosSeleccionados.length} videos seleccionados'),
                    trailing: IconButton(
                      icon: const Icon(Icons.download_outlined),
                      tooltip: 'Descargar todos los videos',
                      onPressed: _videosSeleccionados.isEmpty ? null : () => _descargarArchivos(_videosSeleccionados),
                    ),
                  ),
                  _botonesEvidencia(video: true),
                ]),
              ),
              _buildGaleriaVideos(),

              const SizedBox(height: 20),
              TextField(
                controller: _notasController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Notas Técnicas de Reparación',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),

              const SizedBox(height: 32),
              BlocBuilder<TicketBloc, TicketState>(
                builder: (context, state) {
                  final procesando = state.status == TicketStatus.loading;
                  return SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: (procesando || _verificando || _enviando) ? null : _ejecutarEnvio,
                      icon: procesando || _enviando
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Icon(Icons.cloud_upload),
                      label: _enviando
                          ? BlocBuilder<SubidaTrabajoCubit, SubidaTrabajoState>(
                              bloc: _subidas,
                              builder: (context, s) => Text('${s.resumen}...'),
                            )
                          : Text(procesando ? state.message : 'REGISTRAR TRABAJO Y FINALIZAR'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueGrey.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                      ),
                    ),
                  );
                }
              )
            ],
          ),
        ),
      ),
      ),
    );
  }

  // Componente de solo lectura actualizado (Soporte dinámico y fallback de Excel)
  Widget _buildDataCardBloqueada() {
    // ⚙️ RUTINA DE ENRUTAMIENTO (Fallback) PARA EL EXCEL
    // Si la matriz principal de proforma no lo tiene, intentamos rescatarlo de evaluacionTecnica.
    String? urlExcelDefinitiva;
    if (widget.ticket.proforma != null && widget.ticket.proforma!.excelUrls.isNotEmpty) {
      urlExcelDefinitiva = widget.ticket.proforma!.excelUrls.first;
    } else if (widget.ticket.evaluacionTecnica != null && 
               widget.ticket.evaluacionTecnica!.urlProformaExcel != null && 
               widget.ticket.evaluacionTecnica!.urlProformaExcel!.isNotEmpty) {
      urlExcelDefinitiva = widget.ticket.evaluacionTecnica!.urlProformaExcel;
    }

    // Validación booleana rápida para saber si imprimimos el Divider inferior
    bool tienePdf = widget.ticket.proforma != null && widget.ticket.proforma!.pdfUrls.isNotEmpty;
    bool tieneDocumentosComerciales = (widget.ticket.numeroOrdenVenta != null && widget.ticket.numeroOrdenVenta!.isNotEmpty) || 
                                      tienePdf || 
                                      urlExcelDefinitiva != null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6F9), 
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 📦 NUEVO: Código de Proyecto insertado en la cabecera operativa
          if (widget.ticket.codigoProyecto != null && widget.ticket.codigoProyecto!.isNotEmpty)
            _buildInfoRow(context, 'Código de Proyecto:', widget.ticket.codigoProyecto!.toUpperCase()),

          _buildInfoRow(context, 'Estado Actual:', widget.ticket.estadoActual.nombreMayusculas),
          _buildInfoRow(
            context,
            'Tipo de requerimiento:',
            widget.ticket.esMantenimientoInterno ? 'MANTENIMIENTO INTERNO' : widget.ticket.tipoRequerimiento.name.toUpperCase(),
          ),
          const Divider(height: 24, color: Colors.black12),

          // 🛠️ Mantenimiento interno: datos con los que se creó (sin cliente).
          if (widget.ticket.esMantenimientoInterno) ...[
            ResumenMantenimientoWidget(ticket: widget.ticket),
            const Divider(height: 24, color: Colors.black12),
          ] else ...[
            _buildInfoRow(context, 'Equipo:', widget.ticket.equipo.name.toUpperCase()),
            _buildInfoRow(context, 'Lugar de recepción:', widget.ticket.lugarAtencion.name.toUpperCase()),
            _buildInfoRow(context, 'Marca:', widget.ticket.marca.toUpperCase()),
            const Divider(height: 24, color: Colors.black12),

            _buildInfoRow(context, 'Cliente:', widget.ticket.clienteId.toUpperCase()),
            _buildInfoRow(context, 'Campamento:', widget.ticket.campamento.toUpperCase()),
            _buildInfoRow(context, 'Contacto:', '${widget.ticket.nombreContacto} (${widget.ticket.telefonoContacto})'),
            const Divider(height: 24, color: Colors.black12),

            _buildInfoRow(context, 'Número de Serie:', widget.ticket.numeroSerie ?? 'No especificado'),
            const Divider(height: 24, color: Colors.black12),
          ],

          // ==================================================================
          // 📦 BLOQUE DE DOCUMENTACIÓN COMERCIAL (Orden de Venta / Compras)
          // ==================================================================
          
          if (widget.ticket.numeroOrdenVenta != null && widget.ticket.numeroOrdenVenta!.isNotEmpty) ...[
            _buildInfoRow(context, 'Orden de Venta:', widget.ticket.numeroOrdenVenta!),
            
            // ⚙️ MATRIZ MULTI-ARCHIVO: Iteramos sobre el List<String>
            if (widget.ticket.gestionCompras?.urlsOrdenCompra != null && widget.ticket.gestionCompras!.urlsOrdenCompra.isNotEmpty)
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: widget.ticket.gestionCompras!.urlsOrdenCompra.asMap().entries.map((entry) {
                  int idx = entry.key + 1; // Para enumerar los archivos
                  String url = entry.value;
                  return _buildDocumentoLink(
                    'Descargar Orden $idx', 
                    url, 
                    Icons.receipt_long, 
                    Colors.blueGrey
                  );
                }).toList(),
              ),
              
            const SizedBox(height: 12),
          ],

          // Renderizado condicional Híbrido (Proforma + Evaluación Técnica para Excel)
          if (tienePdf || urlExcelDefinitiva != null) ...[
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                if (tienePdf)
                  _buildDocumentoLink('Proforma (PDF)', widget.ticket.proforma!.pdfUrls.first, Icons.picture_as_pdf, Colors.red.shade700),
                if (urlExcelDefinitiva != null)
                  _buildDocumentoLink('Proforma (Excel)', urlExcelDefinitiva, Icons.table_view, Colors.green.shade700),
              ],
            ),
            const SizedBox(height: 12),
          ],
          
          if (tieneDocumentosComerciales)
            const Divider(height: 24, color: Colors.black12),

          // ==================================================================
          
          // En mantenimiento el detalle ya va en los datos de la creación.
          if (!widget.ticket.esMantenimientoInterno) ...[
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Falla Reportada e Inspección:',
                    style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600)
                  ),
                ),
                CopyIconButtonWidget(
                  etiqueta: 'Falla Reportada e Inspección',
                  valor: widget.ticket.fallaReportada,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Text(
                widget.ticket.fallaReportada, 
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87)
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 500) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600)),
                    ),
                    CopyIconButtonWidget(etiqueta: label, valor: value),
                  ],
                ),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 180,
                child: Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600)),
              ),
              Expanded(
                child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
              ),
              CopyIconButtonWidget(etiqueta: label, valor: value),
            ],
          );
        },
      ),
    );
  }

  // ⚙️ SUBRUTINA: Renderizador de botones de enlaces web (Tubería de salida)
  Widget _buildDocumentoLink(String etiqueta, String url, IconData icono, Color colorIcono) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: InkWell(
        onTap: () async {
          final Uri uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('💥 Error crítico: Tubería de red rota o URL inválida para $etiqueta'), backgroundColor: Colors.red),
              );
            }
          }
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, color: colorIcono, size: 20),
              const SizedBox(width: 8),
              Text(
                etiqueta, 
                style: const TextStyle(
                  fontSize: 13, 
                  fontWeight: FontWeight.w600, 
                  color: Colors.blueAccent, 
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 🛠️ COMPONENTE: Sección de Asignación de Técnicos, Diagnóstico e Informe Técnico
  Widget _buildControlOperativoSection(AuthState authState) {
    final puedeSubirInforme = _puedeSubirInforme(authState);
    final esContadorOCosechadora = _esEquipoContadorOCosechadora;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blueGrey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.settings_suggest, color: Color(0xFF003057), size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Control Operativo del Trabajo',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF003057)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Asigne los técnicos encargados, configure el diagnóstico de fallas y cargue el informe técnico correspondiente.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 14),

          // Botones de acción principales
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              // 1. ASIGNAR TÉCNICOS
              ElevatedButton.icon(
                icon: const Icon(Icons.person_add_alt_1, size: 18),
                label: Text(
                  _tecnicosAsignados.isEmpty
                      ? 'Asignar Técnicos'
                      : 'Técnicos (${_tecnicosAsignados.length})',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF005A9C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _mostrarModalAsignarTecnicos,
              ),

              // 2. DIAGNÓSTICO DE FALLAS
              ElevatedButton.icon(
                icon: const Icon(Icons.troubleshoot, size: 18),
                label: Text(
                  _diagnosticoFallas.isEmpty
                      ? 'Diagnóstico de Fallas'
                      : 'Diagnóstico (${_diagnosticoFallas.length})',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange.shade800,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _mostrarModalDiagnosticoFallas,
              ),

              // 3. SUBIR INFORME TÉCNICO (Condicional según equipo y rol)
              if (puedeSubirInforme && esContadorOCosechadora)
                ElevatedButton.icon(
                  icon: Icon(
                    (_archivoInformeTecnico != null || (_urlInformeTecnicoExistente != null && _urlInformeTecnicoExistente!.isNotEmpty))
                        ? Icons.refresh
                        : Icons.upload_file,
                    size: 18,
                  ),
                  label: Text(
                    (_archivoInformeTecnico != null || (_urlInformeTecnicoExistente != null && _urlInformeTecnicoExistente!.isNotEmpty))
                        ? 'Actualizar Informe'
                        : 'Subir Informe Técnico',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _seleccionarInformeTecnico,
                ),

              // 4. CHECK DE LIBERACIÓN (opcional, todos los equipos)
              BotonCheckLiberacion(
                registrado: _urlCheckLiberacion?.isNotEmpty ?? false,
                subiendo: _subiendoCheck,
                alPulsar: _seleccionarCheckLiberacion,
              ),
            ],
          ),

          if (_urlCheckLiberacion?.isNotEmpty ?? false) ...[
            const SizedBox(height: 14),
            EnlaceCheckLiberacion(url: _urlCheckLiberacion!),
          ],

          // VISTA DE TÉCNICOS ASIGNADOS
          if (_tecnicosAsignados.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.people_outline, size: 16, color: Color(0xFF005A9C)),
                const SizedBox(width: 6),
                const Text(
                  'Técnicos Asignados:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF005A9C)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _tecnicosAsignados.map((tec) {
                return Chip(
                  avatar: CircleAvatar(
                    backgroundColor: const Color(0xFF005A9C).withValues(alpha: 0.15),
                    child: const Icon(Icons.person, size: 14, color: Color(0xFF005A9C)),
                  ),
                  label: Text(tec, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  backgroundColor: const Color(0xFF005A9C).withValues(alpha: 0.08),
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () {
                    setState(() {
                      _tecnicosAsignados.remove(tec);
                      _tecnicoController.text = _tecnicosAsignados.join(', ');
                    });
                    _guardarBorrador();
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: const Color(0xFF005A9C).withValues(alpha: 0.3)),
                  ),
                );
              }).toList(),
            ),
          ],

          // VISTA DE FALLAS SELECCIONADAS
          if (_diagnosticoFallas.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.troubleshoot, size: 16, color: Colors.deepOrange),
                const SizedBox(width: 6),
                const Text(
                  'Diagnóstico de Fallas Registrado:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.deepOrange),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _diagnosticoFallas.map((falla) {
                return Chip(
                  label: Text(
                    falla.subcategoria.isNotEmpty
                        ? '${falla.categoria} > ${falla.subcategoria}: ${falla.falla}'
                        : '${falla.categoria}: ${falla.falla}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.deepOrange),
                  ),
                  backgroundColor: Colors.deepOrange.withValues(alpha: 0.08),
                  deleteIcon: const Icon(Icons.close, size: 14, color: Colors.deepOrange),
                  onDeleted: () {
                    setState(() {
                      _diagnosticoFallas.remove(falla);
                    });
                    _guardarBorrador();
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: Colors.deepOrange.withValues(alpha: 0.3)),
                  ),
                );
              }).toList(),
            ),
          ],

          // VISTA DE INFORME TÉCNICO
          if (_archivoInformeTecnico != null || (_urlInformeTecnicoExistente != null && _urlInformeTecnicoExistente!.isNotEmpty)) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.teal.shade300),
              ),
              child: Row(
                children: [
                  const Icon(Icons.description, size: 20, color: Colors.teal),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Informe Técnico:',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.teal),
                        ),
                        Text(
                          _archivoInformeTecnico != null
                              ? 'Archivo listo: ${_archivoInformeTecnico!.name}'
                              : 'Informe técnico registrado en el ticket',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (_urlInformeTecnicoExistente != null && _urlInformeTecnicoExistente!.isNotEmpty)
                    IconButton(
                      tooltip: 'Ver Informe',
                      icon: const Icon(Icons.open_in_new, size: 18, color: Colors.teal),
                      onPressed: () async {
                        final uri = Uri.parse(_urlInformeTecnicoExistente!);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        }
                      },
                    ),
                  if (_archivoInformeTecnico != null)
                    IconButton(
                      tooltip: 'Quitar archivo seleccionado',
                      icon: const Icon(Icons.close, size: 18, color: Colors.red),
                      onPressed: () {
                        setState(() {
                          _archivoInformeTecnico = null;
                        });
                        _guardarBorrador();
                      },
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Estado de subida de una foto o un video: avance, listo o falló (tocar
  /// para reintentar).
  Widget _insigniaSubida(Uint8List? bytes, {IconData alTerminar = Icons.cloud_done}) =>
      BlocBuilder<SubidaTrabajoCubit, SubidaTrabajoState>(
        bloc: _subidas,
        buildWhen: (a, b) => bytes != null && a.archivos[bytes] != b.archivos[bytes],
        builder: (context, _) {
          final s = _subidas.de(bytes);
          Widget circulo(Color color, Widget hijo) => Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: hijo,
              );
          if (s == null || s.fallo) {
            return Tooltip(
              message: s == null ? 'Archivo sin contenido' : 'No se pudo subir. Toque para reintentar.',
              child: GestureDetector(
                onTap: s == null ? null : _subidas.reintentar,
                child: circulo(Colors.red.shade700, Icon(s == null ? Icons.error : Icons.refresh, color: Colors.white, size: 18)),
              ),
            );
          }
          if (s.listo) {
            return Tooltip(
              message: 'Ya se subió',
              child: circulo(Colors.green.shade700.withValues(alpha: 0.85), Icon(alTerminar, color: Colors.white, size: 18)),
            );
          }
          return circulo(
            Colors.black.withValues(alpha: 0.6),
            Text('${s.porcentaje}%', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
          );
        },
      );

  Widget _buildGaleriaFotos() {
    if (_fotosSeleccionadas.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 4),
      height: 110,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _fotosSeleccionadas.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final foto = _fotosSeleccionadas[index];
          final bytes = foto.bytes;
          final kb = (foto.size / 1024).toStringAsFixed(0);

          return Stack(
            children: [
              Container(
                width: 100,
                height: 100,
                margin: const EdgeInsets.only(top: 6, right: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.blueGrey.shade300),
                  color: Colors.grey.shade100,
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (bytes != null && bytes.isNotEmpty)
                      Image.memory(
                        bytes,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => const Center(
                          child: Icon(Icons.broken_image, color: Colors.grey),
                        ),
                      )
                    else
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.image, color: Colors.blueGrey, size: 28),
                            const SizedBox(height: 4),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                foto.name,
                                style: const TextStyle(fontSize: 9),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                        color: Colors.black.withValues(alpha: 0.65),
                        child: Text(
                          '${foto.name.split('.').last.toUpperCase()} • $kb KB',
                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(top: 38, left: 32, child: _insigniaSubida(bytes)),
              Positioned(
                top: 12,
                left: 6,
                child: GestureDetector(
                  onTap: () => _descargarArchivos([foto]),
                  child: Container(
                    decoration: BoxDecoration(color: Colors.blueGrey.shade800, shape: BoxShape.circle),
                    padding: const EdgeInsets.all(4),
                    child: const Icon(Icons.download, size: 14, color: Colors.white),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: GestureDetector(
                  onTap: () {
                    _subidas.quitar(bytes);
                    setState(() {
                      _fotosSeleccionadas.removeAt(index);
                    });
                    _guardarBorrador();
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.red.shade700,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(4),
                    child: const Icon(Icons.close, size: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGaleriaVideos() {
    if (_videosSeleccionados.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _videosSeleccionados.asMap().entries.map((entry) {
          final idx = entry.key;
          final video = entry.value;
          final sizeMb = (video.size / (1024 * 1024)).toStringAsFixed(1);
          final chip = Chip(
            label: Text(
              '${video.name} ($sizeMb MB)',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
            backgroundColor: Colors.white,
            deleteIcon: const Icon(Icons.close, size: 16, color: Colors.red),
            onDeleted: () {
              _subidas.quitar(video.bytes);
              setState(() {
                _videosSeleccionados.removeAt(idx);
              });
              _guardarBorrador();
            },
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: Colors.blueGrey.shade200),
            ),
          );
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _insigniaSubida(video.bytes, alTerminar: Icons.videocam),
              const SizedBox(width: 6),
              Flexible(child: chip),
              IconButton(
                icon: const Icon(Icons.download_outlined, size: 20),
                tooltip: 'Descargar video',
                visualDensity: VisualDensity.compact,
                onPressed: () => _descargarArchivos([video]),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
