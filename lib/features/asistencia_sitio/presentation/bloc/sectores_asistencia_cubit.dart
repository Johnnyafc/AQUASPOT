// lib/features/asistencia_sitio/presentation/bloc/sectores_asistencia_cubit.dart
//
// Estado de "Sectores y viáticos": equipo elegido, sus sectores y tarifas
// en TIEMPO REAL (una suscripción a cada uno, se cancelan al cambiar de
// equipo y al cerrar) y el guardado. Las reglas están en
// SectoresAsistenciaService.

import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/enum/rol_usuario.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/sector_asistencia_entity.dart';
import '../../domain/entities/tarifas_asistencia_entity.dart';
import '../../domain/services/sectores_asistencia_service.dart';
import '../../domain/usecases/sectores_asistencia_usecases.dart';

typedef _S = SectoresAsistenciaService;

enum CargaSectores { cargando, lista, error }

class SectoresAsistenciaState extends Equatable {
  final String equipo;
  final CargaSectores carga;
  final List<SectorAsistencia> sectores; // todos los del equipo (activos e inactivos)
  final TarifasAsistencia tarifas;
  final bool tarifasCargadas;
  final String errorCarga;
  final bool incluirInactivos;
  final bool guardando;
  final String mensaje; // último resultado (éxito o error)
  final bool mensajeEsError;
  final int aviso; // sube con cada mensaje (para mostrar el mismo dos veces)

  SectoresAsistenciaState({
    this.equipo = 'Cosechadora',
    this.carga = CargaSectores.cargando,
    this.sectores = const [],
    TarifasAsistencia? tarifas,
    this.tarifasCargadas = false,
    this.errorCarga = '',
    this.incluirInactivos = false,
    this.guardando = false,
    this.mensaje = '',
    this.mensajeEsError = false,
    this.aviso = 0,
  }) : tarifas = tarifas ?? TarifasAsistencia.vacia(equipo);

  List<SectorAsistencia> get visibles => _S.visibles(sectores, incluirInactivos: incluirInactivos);

  SectoresAsistenciaState copyWith({
    String? equipo,
    CargaSectores? carga,
    List<SectorAsistencia>? sectores,
    TarifasAsistencia? tarifas,
    bool? tarifasCargadas,
    String? errorCarga,
    bool? incluirInactivos,
    bool? guardando,
    String? mensaje,
    bool? mensajeEsError,
    int? aviso,
  }) {
    return SectoresAsistenciaState(
      equipo: equipo ?? this.equipo,
      carga: carga ?? this.carga,
      sectores: sectores ?? this.sectores,
      tarifas: tarifas ?? this.tarifas,
      tarifasCargadas: tarifasCargadas ?? this.tarifasCargadas,
      errorCarga: errorCarga ?? this.errorCarga,
      incluirInactivos: incluirInactivos ?? this.incluirInactivos,
      guardando: guardando ?? this.guardando,
      mensaje: mensaje ?? this.mensaje,
      mensajeEsError: mensajeEsError ?? this.mensajeEsError,
      aviso: aviso ?? this.aviso,
    );
  }

  @override
  List<Object?> get props => [
        equipo,
        carga,
        sectores,
        tarifas,
        tarifasCargadas,
        errorCarga,
        incluirInactivos,
        guardando,
        mensaje,
        mensajeEsError,
        aviso,
      ];
}

class SectoresAsistenciaCubit extends Cubit<SectoresAsistenciaState> {
  final EscucharSectoresAsistenciaUseCase escucharSectores;
  final EscucharTarifasAsistenciaUseCase escucharTarifas;
  final GuardarSectorAsistenciaUseCase guardarSectorUseCase;
  final CambiarActivoSectorAsistenciaUseCase cambiarActivoUseCase;
  final GuardarTarifasAsistenciaUseCase guardarTarifasUseCase;

  StreamSubscription<Either<Failure, List<SectorAsistencia>>>? _subSectores;
  StreamSubscription<Either<Failure, TarifasAsistencia>>? _subTarifas;
  int _generacion = 0; // sube en cada cambio de equipo (evita suscripciones duplicadas)

  SectoresAsistenciaCubit({
    required this.escucharSectores,
    required this.escucharTarifas,
    required this.guardarSectorUseCase,
    required this.cambiarActivoUseCase,
    required this.guardarTarifasUseCase,
  }) : super(SectoresAsistenciaState());

  void iniciar() => elegirEquipo(_S.equipos.first, forzar: true);

  /// Cambia de equipo: cancela las suscripciones anteriores y escucha las
  /// del nuevo (sectores y tarifas).
  Future<void> elegirEquipo(String equipo, {bool forzar = false}) async {
    if (equipo == state.equipo && !forzar && _subSectores != null) return;
    final generacion = ++_generacion;
    await _cancelar();
    // Otro toque llegó mientras se cancelaba: ese se encarga.
    if (isClosed || generacion != _generacion) return;
    emit(SectoresAsistenciaState(equipo: equipo, incluirInactivos: state.incluirInactivos, aviso: state.aviso));
    _subSectores = escucharSectores(equipo).listen((r) {
      if (isClosed || state.equipo != equipo) return;
      r.fold(
        (f) => emit(state.copyWith(carga: CargaSectores.error, errorCarga: f.message)),
        (lista) => emit(state.copyWith(carga: CargaSectores.lista, sectores: lista, errorCarga: '')),
      );
    });
    _subTarifas = escucharTarifas(equipo).listen((r) {
      if (isClosed || state.equipo != equipo) return;
      r.fold(
        (f) => _avisar(f.message, error: true),
        (t) => emit(state.copyWith(tarifas: t, tarifasCargadas: true)),
      );
    });
  }

  void mostrarInactivos(bool v) => emit(state.copyWith(incluirInactivos: v));

  /// Sector vacío del equipo actual (al final de la lista).
  SectorAsistencia nuevo() => _S.nuevo(state.equipo, state.sectores);

  /// true si se guardó. La lista se actualiza sola (tiempo real).
  Future<bool> guardarSector(SectorAsistencia s, {required String usuarioNombre, required RolUsuario rol}) async {
    emit(state.copyWith(guardando: true));
    final r = await guardarSectorUseCase(s, existentes: state.sectores, usuarioNombre: usuarioNombre, rol: rol);
    if (isClosed) return r.isRight();
    emit(state.copyWith(guardando: false));
    r.fold((f) => _avisar(f.message, error: true), (g) => _avisar('${g.nombre} guardado.'));
    return r.isRight();
  }

  Future<bool> cambiarActivo(SectorAsistencia s, bool activo,
      {required String usuarioNombre, required RolUsuario rol}) async {
    emit(state.copyWith(guardando: true));
    final r = await cambiarActivoUseCase(s, activo, usuarioNombre: usuarioNombre, rol: rol);
    if (isClosed) return r.isRight();
    emit(state.copyWith(guardando: false));
    r.fold(
      (f) => _avisar(f.message, error: true),
      (_) => _avisar('${s.nombre} ${activo ? 'activado' : 'desactivado'}.'),
    );
    return r.isRight();
  }

  Future<bool> guardarTarifas(TarifasAsistencia t, {required String usuarioNombre, required RolUsuario rol}) async {
    emit(state.copyWith(guardando: true));
    final r = await guardarTarifasUseCase(t, usuarioNombre: usuarioNombre, rol: rol);
    if (isClosed) return r.isRight();
    emit(state.copyWith(guardando: false));
    r.fold((f) => _avisar(f.message, error: true), (_) => _avisar('Tarifas de ${t.equipo} guardadas.'));
    return r.isRight();
  }

  void _avisar(String m, {bool error = false}) =>
      emit(state.copyWith(mensaje: m, mensajeEsError: error, aviso: state.aviso + 1));

  Future<void> _cancelar() async {
    final viejas = [_subSectores, _subTarifas];
    _subSectores = null;
    _subTarifas = null;
    for (final s in viejas) {
      await s?.cancel();
    }
  }

  @override
  Future<void> close() async {
    await _cancelar();
    return super.close();
  }
}
