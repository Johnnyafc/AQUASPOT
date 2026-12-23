// lib/features/maquinaria/presentation/cubit/estados_activos_cubit.dart
//
// Cubit de la pantalla "Estado inicial de maquinaria" (blueprint 2b, sección 3). Carga la
// configuración y los estados registrados, y guarda el estado de un activo. Las filas se
// arman con FilasEstadoActivosService. Recibe los casos de uso por constructor; sin
// Firebase ni Flutter UI.

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/configuracion_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/estado_activo_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/filas_estado_activos_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/guardar_estado_activo_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';

class EstadosActivosState extends Equatable {
  final Carga carga;
  final String mensajeError;
  final ConfiguracionMaquinaria? config;
  final List<EstadoActivo> estados;

  /// Serie que se está guardando; null si no se guarda nada.
  final String? guardandoSerie;

  /// Último mensaje para la pantalla (p. ej. 'Guardado' o el error).
  final String mensaje;

  const EstadosActivosState({
    this.carga = Carga.cargando,
    this.mensajeError = '',
    this.config,
    this.estados = const [],
    this.guardandoSerie,
    this.mensaje = '',
  });

  /// Filas de la pantalla; vacía sin configuración.
  List<FilaEstadoActivo> get filas {
    final configuracion = config;
    if (configuracion == null) return const [];
    return FilasEstadoActivosService.armar(configuracion, estados);
  }

  /// quitarGuardandoSerie deja en null la serie que se estaba guardando.
  EstadosActivosState copyWith({
    Carga? carga,
    String? mensajeError,
    ConfiguracionMaquinaria? config,
    List<EstadoActivo>? estados,
    String? guardandoSerie,
    String? mensaje,
    bool quitarGuardandoSerie = false,
  }) =>
      EstadosActivosState(
        carga: carga ?? this.carga,
        mensajeError: mensajeError ?? this.mensajeError,
        config: config ?? this.config,
        estados: estados ?? this.estados,
        guardandoSerie: quitarGuardandoSerie ? null : (guardandoSerie ?? this.guardandoSerie),
        mensaje: mensaje ?? this.mensaje,
      );

  @override
  List<Object?> get props => [carga, mensajeError, config, estados, guardandoSerie, mensaje];
}

class EstadosActivosCubit extends Cubit<EstadosActivosState> {
  final ObtenerConfiguracionMaquinariaUseCase obtenerConfiguracion;
  final ListarEstadosActivosUseCase listarEstados;
  final GuardarEstadoActivoUseCase guardarEstado;

  EstadosActivosCubit({
    required this.obtenerConfiguracion,
    required this.listarEstados,
    required this.guardarEstado,
  }) : super(const EstadosActivosState());

  /// Configuración + estados registrados. Error -> Carga.error con el mensaje.
  Future<void> cargar() async {
    emit(state.copyWith(carga: Carga.cargando, mensajeError: ''));
    final resConfig = await obtenerConfiguracion();
    final resEstados = await listarEstados();
    if (isClosed) return;

    final config = _valor(resConfig);
    final estados = _valor(resEstados);
    if (config == null || estados == null) {
      final error = _falla(resConfig) ??
          _falla(resEstados) ??
          'No se pudo cargar el estado de maquinaria.';
      emit(state.copyWith(carga: Carga.error, mensajeError: error));
      return;
    }
    emit(state.copyWith(carga: Carga.lista, config: config, estados: estados));
  }

  /// Marca guardandoSerie. Right -> reemplaza el estado de esa serie (o lo agrega),
  /// limpia guardandoSerie y deja mensaje = 'Guardado'. Left -> mensaje con el error
  /// y guardandoSerie en null.
  Future<void> guardar(EstadoActivo estado) async {
    emit(state.copyWith(guardandoSerie: estado.serie, mensaje: ''));
    final resultado = await guardarEstado(estado);
    if (isClosed) return;
    resultado.fold(
      (fallo) => emit(state.copyWith(quitarGuardandoSerie: true, mensaje: fallo.message)),
      (_) => emit(state.copyWith(
        estados: _conEstado(state.estados, estado),
        quitarGuardandoSerie: true,
        mensaje: 'Guardado',
      )),
    );
  }
}

/// Valor del resultado, o null si falló.
T? _valor<T>(Either<Failure, T> resultado) => resultado.fold<T?>((_) => null, (valor) => valor);

/// Mensaje del fallo, o null si el resultado es correcto.
String? _falla<T>(Either<Failure, T> resultado) =>
    resultado.fold<String?>((fallo) => fallo.message, (_) => null);

/// Lista con el estado de esa serie reemplazado, o con el estado agregado al final.
/// La serie se compara sin distinguir mayúsculas ni espacios.
List<EstadoActivo> _conEstado(List<EstadoActivo> estados, EstadoActivo nuevo) {
  final clave = EstadoActivoService.claveActivo(nuevo.serie, nuevo.tipo);
  final lista = [...estados];
  final indice =
      lista.indexWhere((e) => EstadoActivoService.claveActivo(e.serie, e.tipo) == clave);
  if (indice >= 0) {
    lista[indice] = nuevo;
  } else {
    lista.add(nuevo);
  }
  return lista;
}
