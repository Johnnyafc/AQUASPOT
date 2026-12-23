// lib/features/maquinaria/presentation/cubit/generar_requerimiento_cubit.dart
//
// Estado y cubit de la pantalla "Generar requerimiento": una tarjeta por activo
// con hallazgos, con sus componentes elegidos, la descripción y las evidencias
// extra. Las reglas de negocio viven en los casos de uso (preparar y generar) y
// en HallazgosService; aquí solo se guarda lo que el usuario va eligiendo.

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/propuesta_requerimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/hallazgos_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/generar_requerimiento_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/preparar_requerimientos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

class GenerarRequerimientoState extends Equatable {
  final Carga carga;
  final String mensajeError;
  final MovimientoMaquinaria? movimiento;
  final List<PropuestaRequerimiento> propuestas;

  /// serie -> itemIds elegidos.
  final Map<String, Set<String>> seleccion;

  /// serie -> descripción de la OT.
  final Map<String, String> detalles;

  /// serie -> evidencias extra (fotos y videos).
  final Map<String, List<ArchivoAdjunto>> extras;

  /// Serie que se está generando ahora (null = ninguna).
  final String? generandoSerie;

  /// serie -> requerimiento ya generado.
  final Map<String, RequerimientoGenerado> generados;
  final String mensaje;

  const GenerarRequerimientoState({
    this.carga = Carga.cargando,
    this.mensajeError = '',
    this.movimiento,
    this.propuestas = const [],
    this.seleccion = const {},
    this.detalles = const {},
    this.extras = const {},
    this.generandoSerie,
    this.generados = const {},
    this.mensaje = '',
  });

  /// true si ninguna serie está generando, la serie tiene al menos un componente
  /// elegido y la descripción tiene 10 caracteres o más.
  bool puedeGenerar(String serie) {
    final elegidos = seleccion[serie] ?? const <String>{};
    final descripcion = detalles[serie] ?? '';
    return generandoSerie == null && elegidos.isNotEmpty && descripcion.trim().length >= 10;
  }

  GenerarRequerimientoState copyWith({
    Carga? carga,
    String? mensajeError,
    MovimientoMaquinaria? movimiento,
    List<PropuestaRequerimiento>? propuestas,
    Map<String, Set<String>>? seleccion,
    Map<String, String>? detalles,
    Map<String, List<ArchivoAdjunto>>? extras,
    String? generandoSerie,
    bool quitarGenerando = false,
    Map<String, RequerimientoGenerado>? generados,
    String? mensaje,
  }) =>
      GenerarRequerimientoState(
        carga: carga ?? this.carga,
        mensajeError: mensajeError ?? this.mensajeError,
        movimiento: movimiento ?? this.movimiento,
        propuestas: propuestas ?? this.propuestas,
        seleccion: seleccion ?? this.seleccion,
        detalles: detalles ?? this.detalles,
        extras: extras ?? this.extras,
        generandoSerie: quitarGenerando ? null : (generandoSerie ?? this.generandoSerie),
        generados: generados ?? this.generados,
        mensaje: mensaje ?? this.mensaje,
      );

  @override
  List<Object?> get props => [
        carga,
        mensajeError,
        movimiento,
        propuestas,
        seleccion,
        detalles,
        extras,
        generandoSerie,
        generados,
        mensaje,
      ];
}

class GenerarRequerimientoCubit extends Cubit<GenerarRequerimientoState> {
  final PrepararRequerimientosUseCase preparar;
  final GenerarRequerimientoUseCase generarRequerimiento;
  final MovimientoMaquinaria movimiento;
  final String usuarioNombre;
  final RolUsuario rol;

  GenerarRequerimientoCubit({
    required this.preparar,
    required GenerarRequerimientoUseCase generar,
    required this.movimiento,
    required this.usuarioNombre,
    required this.rol,
  })  : generarRequerimiento = generar,
        super(GenerarRequerimientoState(movimiento: movimiento));

  /// El movimiento con los requerimientos generados en esta pantalla.
  MovimientoMaquinaria get _movimiento => state.movimiento ?? movimiento;

  /// Prepara las propuestas del movimiento y los valores por defecto.
  Future<void> cargar() async {
    emit(state.copyWith(carga: Carga.cargando, mensajeError: ''));
    final resultado = await _seguro(() => preparar(_movimiento));
    if (isClosed) return;
    resultado.fold(
      (falla) => emit(state.copyWith(carga: Carga.error, mensajeError: falla.message)),
      (propuestas) => emit(_cargado(propuestas)),
    );
  }

  /// Estado con todos los componentes nuevos elegidos, la descripción por
  /// defecto y los activos que ya tienen su requerimiento.
  GenerarRequerimientoState _cargado(List<PropuestaRequerimiento> propuestas) {
    final seleccion = <String, Set<String>>{};
    final detalles = <String, String>{};
    final generados = <String, RequerimientoGenerado>{};
    for (final propuesta in propuestas) {
      final serie = propuesta.grupo.serie;
      final nuevos = propuesta.grupo.hallazgos;
      final ids = [for (final h in nuevos) h.itemId];
      seleccion[serie] = ids.toSet();
      detalles[serie] =
          nuevos.isEmpty ? '' : HallazgosService.detalleDefecto(_movimiento, propuesta.grupo);
      final previo = _requerimientoDe(_movimiento, serie, ids);
      if (previo != null) generados[serie] = previo;
    }
    return state.copyWith(
      carga: Carga.lista,
      propuestas: propuestas,
      seleccion: seleccion,
      detalles: detalles,
      generados: generados,
    );
  }

  /// Marca o desmarca un componente de la serie.
  void alternarComponente(String serie, String itemId) {
    final elegidos = <String>{...?state.seleccion[serie]};
    if (!elegidos.remove(itemId)) elegidos.add(itemId);
    emit(state.copyWith(seleccion: {...state.seleccion, serie: elegidos}));
  }

  /// Guarda la descripción de la OT de la serie.
  void cambiarDetalle(String serie, String texto) =>
      emit(state.copyWith(detalles: {...state.detalles, serie: texto}));

  /// Agrega una evidencia extra a la serie.
  void agregarExtra(String serie, ArchivoAdjunto archivo) => emit(state.copyWith(
        extras: {
          ...state.extras,
          serie: [...?state.extras[serie], archivo],
        },
      ));

  /// Quita la evidencia extra de esa posición.
  void quitarExtra(String serie, int indice) {
    final lista = <ArchivoAdjunto>[...?state.extras[serie]];
    if (indice < 0 || indice >= lista.length) return;
    lista.removeAt(indice);
    emit(state.copyWith(extras: {...state.extras, serie: lista}));
  }

  /// Genera el requerimiento de la serie (solo si puedeGenerar).
  Future<void> generar(String serie) async {
    if (!state.puedeGenerar(serie)) return;
    final propuesta = _propuestaDe(serie);
    if (propuesta == null) return;
    final elegidos = state.seleccion[serie] ?? const <String>{};
    final hallazgos = [
      for (final h in propuesta.grupo.hallazgos)
        if (elegidos.contains(h.itemId)) h,
    ];
    emit(state.copyWith(generandoSerie: serie, mensaje: ''));
    final resultado = await _seguro(() => generarRequerimiento(
          _movimiento,
          propuesta,
          elegidos: hallazgos,
          detalle: (state.detalles[serie] ?? '').trim(),
          evidenciasExtra: state.extras[serie] ?? const <ArchivoAdjunto>[],
          usuarioNombre: usuarioNombre,
          rol: rol,
        ));
    if (isClosed) return;
    resultado.fold(
      (falla) => emit(state.copyWith(quitarGenerando: true, mensaje: falla.message)),
      (generado) {
        final actual = _movimiento;
        emit(state.copyWith(
          quitarGenerando: true,
          movimiento: actual.copyWith(
            requerimientosGenerados: [...actual.requerimientosGenerados, generado],
          ),
          generados: {...state.generados, serie: generado},
          mensaje: generado.creada
              ? 'Requerimiento ${generado.ticketCodigo} generado'
              : 'Se agregó a ${generado.ticketCodigo}',
        ));
      },
    );
  }

  /// Ejecuta un caso de uso: una excepción no controlada se vuelve un fallo, para
  /// que la pantalla no se quede cargando ni generando.
  Future<Either<Failure, T>> _seguro<T>(Future<Either<Failure, T>> Function() caso) async {
    try {
      return await caso();
    } catch (error) {
      debugPrint('GenerarRequerimientoCubit: $error');
      return Left(ServerFailure('Ocurrió un error inesperado. Intenta de nuevo.'));
    }
  }

  PropuestaRequerimiento? _propuestaDe(String serie) {
    for (final propuesta in state.propuestas) {
      if (propuesta.grupo.serie == serie) return propuesta;
    }
    return null;
  }
}

/// Requerimiento ya generado de esa serie que cubre todos los itemIds dados
/// (si hay varios, el último). Sin itemIds, cualquiera de la serie sirve.
RequerimientoGenerado? _requerimientoDe(
  MovimientoMaquinaria m,
  String serie,
  Iterable<String> itemIds,
) {
  final ids = itemIds.toList();
  RequerimientoGenerado? encontrado;
  for (final requerimiento in m.requerimientosGenerados) {
    final cubre = ids.every((id) => requerimiento.itemIds.contains(id));
    if (requerimiento.serie == serie && cubre) encontrado = requerimiento;
  }
  return encontrado;
}

/// true si los requerimientos ya generados de la salida cubren todos los
/// hallazgos de cada activo: la pantalla de confirmación muestra entonces
/// "Requerimiento generado" en lugar del botón.
bool requerimientosCubrenHallazgos(MovimientoMaquinaria m) {
  final grupos = HallazgosService.agruparPorActivo(m);
  return grupos.isNotEmpty &&
      grupos.every((g) => _requerimientoDe(m, g.serie, [for (final h in g.hallazgos) h.itemId]) != null);
}
