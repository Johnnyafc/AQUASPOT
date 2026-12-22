// lib/features/asistencia_sitio/presentation/cubit/asistencia_sitio_evaluacion_cubit.dart
//
// 🧭 Cubit de Asistencia en Sitio y Viáticos para Evaluación Técnica.
// Orquesta los streams reactivos de Sectores y Tarifas vigentes para el equipo,
// mantiene la selección operativa del técnico y calcula automáticamente el
// desglose y totales de costo y PVP.

import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enum/rol_usuario.dart';
import '../../domain/entities/asistencia_sitio_evaluacion_entity.dart';
import '../../domain/entities/sector_asistencia_entity.dart';
import '../../domain/entities/tarifas_asistencia_entity.dart';
import '../../domain/services/calculo_asistencia_sitio_service.dart';
import '../../domain/services/sectores_asistencia_service.dart';
import '../../domain/usecases/sectores_asistencia_usecases.dart';

const Object _sinCambio = Object();

class AsistenciaSitioEvaluacionState extends Equatable {
  final String equipo;
  final bool cargando;
  final List<SectorAsistencia> sectoresActivos;
  final TarifasAsistencia tarifas;
  final AsistenciaSitioEvaluacion? seleccion;
  final DesgloseAsistenciaSitio? desglose;
  final String? error;
  final bool guardandoCatalogo;
  final String? errorAccion;

  const AsistenciaSitioEvaluacionState({
    required this.equipo,
    this.cargando = true,
    this.sectoresActivos = const [],
    required this.tarifas,
    this.seleccion,
    this.desglose,
    this.error,
    this.guardandoCatalogo = false,
    this.errorAccion,
  });

  List<SectorAsistencia> get sectoresDisponibles => sectoresActivos;

  SectorAsistencia? get sectorSeleccionado {
    if (seleccion == null) return null;
    return sectoresActivos
        .where(
          (s) =>
              (seleccion!.sectorId.isNotEmpty && s.id == seleccion!.sectorId) ||
              (seleccion!.sectorNombre.isNotEmpty &&
                  s.nombre.toLowerCase() == seleccion!.sectorNombre.toLowerCase()),
        )
        .firstOrNull;
  }

  List<CamaroneraAsistencia> get camaronerasActivas =>
      sectorSeleccionado?.camaronerasActivas ?? const [];

  CamaroneraAsistencia? get camaroneraSeleccionada {
    if (seleccion == null) return null;
    final encontrada = camaronerasActivas
        .where((c) => c.nombre.toLowerCase() == seleccion!.camaroneraNombre.toLowerCase())
        .firstOrNull;
    return encontrada ?? seleccion!.camaroneraSnapshot;
  }

  double? get horasSugeridas => camaroneraSeleccionada != null
      ? SectoresAsistenciaService.horasSugeridas(camaroneraSeleccionada!)
      : null;

  AsistenciaSitioEvaluacionState copyWith({
    String? equipo,
    bool? cargando,
    List<SectorAsistencia>? sectoresActivos,
    TarifasAsistencia? tarifas,
    AsistenciaSitioEvaluacion? seleccion,
    DesgloseAsistenciaSitio? desglose,
    String? error,
    bool? guardandoCatalogo,
    Object? errorAccion = _sinCambio,
  }) {
    return AsistenciaSitioEvaluacionState(
      equipo: equipo ?? this.equipo,
      cargando: cargando ?? this.cargando,
      sectoresActivos: sectoresActivos ?? this.sectoresActivos,
      tarifas: tarifas ?? this.tarifas,
      seleccion: seleccion ?? this.seleccion,
      desglose: desglose ?? this.desglose,
      error: error,
      guardandoCatalogo: guardandoCatalogo ?? this.guardandoCatalogo,
      errorAccion: identical(errorAccion, _sinCambio) ? this.errorAccion : errorAccion as String?,
    );
  }

  @override
  List<Object?> get props => [
        equipo,
        cargando,
        sectoresActivos,
        tarifas,
        seleccion,
        desglose,
        error,
        guardandoCatalogo,
        errorAccion,
      ];
}

class AsistenciaSitioEvaluacionCubit extends Cubit<AsistenciaSitioEvaluacionState> {
  final EscucharSectoresAsistenciaUseCase escucharSectores;
  final EscucharTarifasAsistenciaUseCase escucharTarifas;
  final String equipo;
  // Alta de sectores / camaroneras desde la evaluación (solo supervisor y admin).
  final GuardarSectorAsistenciaUseCase? guardarSector;

  StreamSubscription? _sectoresSub;
  StreamSubscription? _tarifasSub;
  // Todos los sectores del equipo (también inactivos): para validar duplicados al guardar.
  List<SectorAsistencia> _todosSectores = const [];

  AsistenciaSitioEvaluacionCubit({
    required this.escucharSectores,
    required this.escucharTarifas,
    required this.equipo,
    this.guardarSector,
  }) : super(AsistenciaSitioEvaluacionState(
          equipo: equipo,
          cargando: true,
          sectoresActivos: const [],
          tarifas: TarifasAsistencia.vacia(equipo),
          seleccion: null,
          desglose: null,
          error: null,
        ));

  void iniciar({AsistenciaSitioEvaluacion? borradorInicial}) {
    if (borradorInicial != null) {
      final desglose = CalculoAsistenciaSitioService.calcularDesglose(borradorInicial);
      emit(state.copyWith(
        seleccion: borradorInicial,
        desglose: desglose,
      ));
    }

    _sectoresSub?.cancel();
    _tarifasSub?.cancel();

    _sectoresSub = escucharSectores(equipo).listen((res) {
      res.fold(
        (failure) => emit(state.copyWith(cargando: false, error: failure.message)),
        (lista) {
          _todosSectores = lista;
          final activos = SectoresAsistenciaService.visibles(lista, incluirInactivos: false);
          emit(state.copyWith(cargando: false, sectoresActivos: activos));
        },
      );
    });

    _tarifasSub = escucharTarifas(equipo).listen((res) {
      res.fold(
        (failure) => emit(state.copyWith(cargando: false, error: failure.message)),
        (tarifas) {
          final sel = state.seleccion;
          if (sel != null && sel.tarifasSnapshot.isEmpty) {
            final recal = CalculoAsistenciaSitioService.recalcular(sel, nuevasTarifas: tarifas.rubros);
            final desglose = CalculoAsistenciaSitioService.calcularDesglose(recal);
            emit(state.copyWith(
              tarifas: tarifas,
              seleccion: recal,
              desglose: desglose,
            ));
          } else {
            emit(state.copyWith(tarifas: tarifas));
          }
        },
      );
    });
  }

  void restaurarBorrador(AsistenciaSitioEvaluacion borrador) {
    var sel = borrador;
    if (sel.tarifasSnapshot.isEmpty && state.tarifas.rubros.isNotEmpty) {
      sel = CalculoAsistenciaSitioService.recalcular(sel, nuevasTarifas: state.tarifas.rubros);
    }
    final desglose = CalculoAsistenciaSitioService.calcularDesglose(sel);
    final selConTotales = sel.copyWith(
      totalCosto: desglose.totalCosto,
      totalPvp: desglose.totalPvp,
    );
    emit(state.copyWith(
      seleccion: selConTotales,
      desglose: desglose,
    ));
  }

  void seleccionarSector(String sectorId) {
    final sector = state.sectoresActivos.where((s) => s.id == sectorId).firstOrNull;
    if (sector == null) return;

    if (sector.camaronerasActivas.isNotEmpty) {
      final primera = sector.camaronerasActivas.first;
      final nuevaSel = CalculoAsistenciaSitioService.proponerDesdeSeleccion(
        sector: sector,
        camaronera: primera,
        tarifas: state.tarifas,
        numeroTecnicos: state.seleccion?.numeroTecnicos ?? 1,
        numeroDias: state.seleccion?.numeroDias ?? 1,
      );
      emit(state.copyWith(
        seleccion: nuevaSel,
        desglose: CalculoAsistenciaSitioService.calcularDesglose(nuevaSel),
      ));
    } else {
      final nuevaSel = AsistenciaSitioEvaluacion(
        equipo: state.equipo,
        sectorId: sector.id,
        sectorNombre: sector.nombre,
        camaroneraNombre: '',
        numeroTecnicos: state.seleccion?.numeroTecnicos ?? 1,
        numeroDias: state.seleccion?.numeroDias ?? 1,
        horasViaje: sector.valores.horasViaje ?? 0.0,
        km: sector.valores.km ?? 0.0,
        peajes: sector.valores.peajes ?? 0.0,
        incluyeDesayuno: sector.comidas.desayuno,
        incluyeAlmuerzo: sector.comidas.almuerzo,
        incluyeMerienda: sector.comidas.merienda,
        tarifasSnapshot: Map<RubroAsistencia, TarifaRubro>.from(state.tarifas.rubros),
        camaroneraSnapshot: null,
        comidasPorDefectoSnapshot: sector.comidas,
      );
      final recal = CalculoAsistenciaSitioService.recalcular(nuevaSel);
      emit(state.copyWith(
        seleccion: recal,
        desglose: CalculoAsistenciaSitioService.calcularDesglose(recal),
      ));
    }
  }

  /// Crea un sector nuevo y lo deja seleccionado. Devuelve null si salió bien
  /// o el mensaje de error.
  Future<String?> crearSector({
    SectorAsistencia? sector,
    String? nombreSector,
    String usuarioNombre = 'Supervisor',
    RolUsuario rol = RolUsuario.supervisor,
  }) async {
    final uc = guardarSector;
    if (uc == null) return 'No se puede guardar sectores desde aquí.';

    emit(state.copyWith(guardandoCatalogo: true, errorAccion: null));

    final nombreFinal = (sector?.nombre ?? nombreSector ?? '').trim();
    if (nombreFinal.isEmpty) {
      const err = 'El nombre del sector no puede estar vacío.';
      emit(state.copyWith(guardandoCatalogo: false, errorAccion: err));
      return err;
    }

    final sectorACrear = sector ??
        SectorAsistencia(
          id: SectoresAsistenciaService.idPara(equipo, nombreFinal),
          equipo: equipo,
          nombre: nombreFinal,
          activo: true,
          valores: const ValoresSector(),
          comidas: const ComidasPorDefecto(),
          camaroneras: const [],
        );

    final res = await uc(sectorACrear, existentes: _todosSectores, usuarioNombre: usuarioNombre, rol: rol);
    return res.fold(
      (f) {
        emit(state.copyWith(guardandoCatalogo: false, errorAccion: f.message));
        return f.message;
      },
      (guardado) {
        _mezclarSector(guardado);
        seleccionarSector(guardado.id);
        emit(state.copyWith(guardandoCatalogo: false, errorAccion: null));
        return null;
      },
    );
  }

  /// Agrega una camaronera al sector elegido y la deja seleccionada.
  /// Devuelve null si salió bien o el mensaje de error.
  Future<String?> agregarCamaronera(
    CamaroneraAsistencia camaronera, {
    String usuarioNombre = 'Supervisor',
    RolUsuario rol = RolUsuario.supervisor,
  }) async {
    final uc = guardarSector;
    if (uc == null) return 'No se puede guardar camaroneras desde aquí.';
    final sector = state.sectorSeleccionado;
    if (sector == null) return 'Primero elija un sector.';

    emit(state.copyWith(guardandoCatalogo: true, errorAccion: null));

    final errores = SectoresAsistenciaService.validarCamaronera(camaronera);
    if (errores.isNotEmpty) {
      final err = errores.first;
      emit(state.copyWith(guardandoCatalogo: false, errorAccion: err));
      return err;
    }
    final nombreNuevo = SectoresAsistenciaService.normalizar(camaronera.nombre);
    if (sector.camaroneras.any((c) => SectoresAsistenciaService.normalizar(c.nombre) == nombreNuevo)) {
      final err = 'El sector ${sector.nombre} ya tiene una camaronera "${camaronera.nombre.trim()}".';
      emit(state.copyWith(guardandoCatalogo: false, errorAccion: err));
      return err;
    }
    final actualizado = sector.copyWith(camaroneras: [...sector.camaroneras, camaronera.copyWith(activa: true)]);
    final res = await uc(actualizado, existentes: _todosSectores, usuarioNombre: usuarioNombre, rol: rol);
    return res.fold(
      (f) {
        emit(state.copyWith(guardandoCatalogo: false, errorAccion: f.message));
        return f.message;
      },
      (guardado) {
        _mezclarSector(guardado);
        seleccionarCamaronera(camaronera.nombre.trim());
        emit(state.copyWith(guardandoCatalogo: false, errorAccion: null));
        return null;
      },
    );
  }

  /// Refleja de inmediato el sector guardado (el stream de Firestore lo confirmará).
  void _mezclarSector(SectorAsistencia guardado) {
    _todosSectores = [
      for (final s in _todosSectores)
        if (s.id != guardado.id) s,
      guardado,
    ];
    emit(state.copyWith(
      sectoresActivos: SectoresAsistenciaService.visibles(_todosSectores, incluirInactivos: false),
    ));
  }

  void seleccionarCamaronera(String camaroneraNombre) {
    final sector = state.sectorSeleccionado;
    if (sector == null) return;
    final camaronera = sector.camaronerasActivas.where((c) => c.nombre == camaroneraNombre).firstOrNull;
    if (camaronera == null) return;

    final nuevaSel = CalculoAsistenciaSitioService.proponerDesdeSeleccion(
      sector: sector,
      camaronera: camaronera,
      tarifas: state.tarifas,
      numeroTecnicos: state.seleccion?.numeroTecnicos ?? 1,
      numeroDias: state.seleccion?.numeroDias ?? 1,
    );
    emit(state.copyWith(
      seleccion: nuevaSel,
      desglose: CalculoAsistenciaSitioService.calcularDesglose(nuevaSel),
    ));
  }

  void actualizarCampos({
    int? numeroTecnicos,
    double? numeroDias,
    double? horasViaje,
    double? km,
    double? peajes,
    bool? incluyeDesayuno,
    bool? incluyeAlmuerzo,
    bool? incluyeMerienda,
  }) {
    final actual = state.seleccion;
    if (actual == null) return;

    final modificado = actual.copyWith(
      numeroTecnicos: numeroTecnicos,
      numeroDias: numeroDias,
      horasViaje: horasViaje,
      km: km,
      peajes: peajes,
      incluyeDesayuno: incluyeDesayuno,
      incluyeAlmuerzo: incluyeAlmuerzo,
      incluyeMerienda: incluyeMerienda,
    );

    final recal = CalculoAsistenciaSitioService.recalcular(modificado);
    emit(state.copyWith(
      seleccion: recal,
      desglose: CalculoAsistenciaSitioService.calcularDesglose(recal),
    ));
  }

  @override
  Future<void> close() {
    _sectoresSub?.cancel();
    _tarifasSub?.cancel();
    return super.close();
  }
}
