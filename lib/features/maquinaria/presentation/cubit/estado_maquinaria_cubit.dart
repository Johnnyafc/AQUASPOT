// lib/features/maquinaria/presentation/cubit/estado_maquinaria_cubit.dart
//
// Pantalla "Estado de maquinaria" (blueprint 4b, sección 2). El cubit carga la
// configuración y los estados registrados, y filtra por tipo, ubicación y texto.
// El estado guarda solo lo pedido: filas, filasFiltradas y resumen son getters
// que usan los servicios de dominio. Sin Flutter UI ni Firebase.

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/categoria_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/configuracion_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/grupo_estado_activos.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/resumen_estado_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/categoria_activo_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/filas_estado_activos_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_estado_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/permisos_disponibilidad_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/cambiar_disponibilidad_activo_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';

class EstadoMaquinariaState extends Equatable {
  final Carga carga;
  final String mensajeError;
  final ConfiguracionMaquinaria? config;
  final List<EstadoActivo> estados;

  /// Filtro de tipo; null = todos.
  final TipoActivoMaquinaria? tipo;
  final UbicacionFiltro ubicacion;
  final String texto;

  const EstadoMaquinariaState({
    this.carga = Carga.cargando,
    this.mensajeError = '',
    this.config,
    this.estados = const [],
    this.tipo,
    this.ubicacion = UbicacionFiltro.todas,
    this.texto = '',
  });

  /// Una fila por serie configurada; vacía sin configuración.
  List<FilaEstadoActivo> get filas {
    final configurada = config;
    if (configurada == null) return const [];
    return FilasEstadoActivosService.armar(configurada, estados);
  }

  /// Filas que pasan los filtros de tipo, ubicación y texto.
  List<FilaEstadoActivo> get filasFiltradas => ResumenEstadoMaquinariaService.filtrar(
        filas,
        tipo: tipo,
        ubicacion: ubicacion,
        texto: texto,
      );

  /// Filas filtradas agrupadas por categoría (máquinas de alquiler, caracoles de alquiler,
  /// caracoles de préstamo y contadores); solo los grupos con activos.
  List<GrupoEstadoActivos> get grupos => CategoriaActivoService.agrupar(
        filasFiltradas,
        config?.capacidades ?? CapacidadesMaquinariaService.defecto,
      );

  /// Cantidad de activos por categoría, de TODAS las filas (sin filtros).
  Map<CategoriaActivo, int> get conteoCategorias => CategoriaActivoService.contar(
        filas,
        config?.capacidades ?? CapacidadesMaquinariaService.defecto,
      );

  /// Resumen de TODAS las filas, sin filtros.
  ResumenEstadoMaquinaria get resumen => ResumenEstadoMaquinariaService.resumen(filas);

  /// quitarTipo deja en null el filtro de tipo (copyWith no puede ponerlo en null).
  EstadoMaquinariaState copyWith({
    Carga? carga,
    String? mensajeError,
    ConfiguracionMaquinaria? config,
    List<EstadoActivo>? estados,
    TipoActivoMaquinaria? tipo,
    UbicacionFiltro? ubicacion,
    String? texto,
    bool quitarTipo = false,
  }) =>
      EstadoMaquinariaState(
        carga: carga ?? this.carga,
        mensajeError: mensajeError ?? this.mensajeError,
        config: config ?? this.config,
        estados: estados ?? this.estados,
        tipo: quitarTipo ? null : (tipo ?? this.tipo),
        ubicacion: ubicacion ?? this.ubicacion,
        texto: texto ?? this.texto,
      );

  @override
  List<Object?> get props => [carga, mensajeError, config, estados, tipo, ubicacion, texto];
}

class EstadoMaquinariaCubit extends Cubit<EstadoMaquinariaState> {
  final ObtenerConfiguracionMaquinariaUseCase obtenerConfiguracion;
  final ListarEstadosActivosUseCase listarEstados;
  final DateTime Function() ahora;

  /// Solo la pantalla de estado de maquinaria los pasa: sin ellos no hay cambio de disponibilidad.
  final CambiarDisponibilidadActivoUseCase? cambiarDisponibilidadUseCase;
  final PersonaMovimiento? usuario;

  EstadoMaquinariaCubit({
    required this.obtenerConfiguracion,
    required this.listarEstados,
    required this.ahora,
    this.cambiarDisponibilidadUseCase,
    this.usuario,
  }) : super(const EstadoMaquinariaState());

  /// El supervisor y el administrador pueden marcar Disponible / No disponible.
  bool get puedeCambiarDisponibilidad {
    final u = usuario;
    return cambiarDisponibilidadUseCase != null &&
        u != null &&
        PermisosDisponibilidadService.puedeCambiar(u.rol);
  }

  /// Cambia la disponibilidad del activo y recarga la lista. Devuelve el mensaje de error, o
  /// null si salió bien.
  Future<String?> cambiarDisponibilidad(
    FilaEstadoActivo fila, {
    required bool disponible,
    String motivo = '',
  }) async {
    final caso = cambiarDisponibilidadUseCase;
    final u = usuario;
    if (caso == null || u == null) return 'No se puede cambiar la disponibilidad.';
    final resultado = await caso(
      serie: fila.serie,
      tipo: fila.tipo,
      disponible: disponible,
      motivo: motivo,
      por: u,
    );
    if (isClosed) return null;
    final error = _falla(resultado);
    if (error != null) return error;
    await cargar();
    return null;
  }

  /// Carga la configuración y los estados; si cualquiera falla -> Carga.error con su mensaje.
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

  /// Filtro de tipo; null = todos.
  void cambiarTipo(TipoActivoMaquinaria? tipo) {
    emit(state.copyWith(tipo: tipo, quitarTipo: tipo == null));
  }

  void cambiarUbicacion(UbicacionFiltro ubicacion) {
    emit(state.copyWith(ubicacion: ubicacion));
  }

  void cambiarTexto(String texto) {
    emit(state.copyWith(texto: texto));
  }

  /// Quita el tipo, la ubicación y el texto.
  void limpiarFiltros() {
    emit(state.copyWith(quitarTipo: true, ubicacion: UbicacionFiltro.todas, texto: ''));
  }

  /// Días desde la última actualización del estado de la fila; null si no tiene estado.
  int? dias(FilaEstadoActivo fila) {
    final estado = fila.estado;
    if (estado == null) return null;
    return ResumenEstadoMaquinariaService.diasEnUbicacion(estado, ahora());
  }
}

/// Valor del resultado, o null si falló.
T? _valor<T>(Either<Failure, T> resultado) => resultado.fold<T?>((_) => null, (valor) => valor);

/// Mensaje del fallo, o null si el resultado es correcto.
String? _falla<T>(Either<Failure, T> resultado) =>
    resultado.fold<String?>((fallo) => fallo.message, (_) => null);
