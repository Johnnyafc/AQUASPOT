// lib/features/maquinaria/presentation/cubit/salida_maquinaria_cubit.dart
//
// Cubit de la pantalla "Salida de máquina" (blueprint 1c, sección 1). Recibe los casos
// de uso por constructor (sin GetIt). Las reglas viven en los servicios de dominio: aquí
// solo se orquesta el estado.
//
// Decisiones de implementación:
// - continuarATarjetas valida solo lo logístico. El validador de dominio también mira el
//   checklist y el video; por eso, en una copia que solo sirve para validar, los
//   obligatorios del checklist se dan por cubiertos y el video se quita.
// - Al pasar un ítem a buen estado se limpian su comentario y sus evidencias: solo los
//   hallazgos los llevan, y el registro los subiría si quedaran.
// - Retorno (blueprint 2b, tipo == retorno): cargar lista los activos en camaronera; la
//   referencia de lo que salió y la camaronera salen de los activos elegidos; elegirReporta
//   y elegirRecibe usan state.candidatosReporta y state.candidatosRecibe. En salida, igual
//   que hoy.
// - Borrador (opcional: sin los tres casos de uso no hay borrador): lo llenado se guarda solo,
//   unos segundos después de cada cambio, y se recupera al abrir la pantalla. Se borra al
//   registrar o al descartarlo. No se guarda hasta intentar recuperar, para no borrar un
//   borrador existente con el formulario recién abierto.

import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/datos_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/referencia_salida.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/borrador_movimiento_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/referencia_salida_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/regla_retorno_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/retorno_activos_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/validacion_movimiento_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_activos_en_camaronera_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_personal_por_rol_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_salidas_referencia_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_ultimo_horometro_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/registrar_movimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/borrador_usecases.dart';

import 'salida_maquinaria_state.dart';

class SalidaMaquinariaCubit extends Cubit<SalidaMaquinariaState> {
  static const String _rolTecnico = 'tecnico';
  static const String _rolOperador = 'operador';
  static const String _mensajeCamaronerasDistintas =
      'Los activos elegidos están en camaroneras distintas.';

  final ObtenerConfiguracionMaquinariaUseCase _obtenerConfiguracion;
  final ObtenerPersonalPorRolUseCase _obtenerPersonal;
  final ObtenerUltimoHorometroUseCase _obtenerUltimoHorometro;
  final RegistrarMovimientoUseCase _registrar;

  /// Quien usa la pantalla: reporta por defecto si es técnico y firma el registro.
  final PersonaMovimiento usuario;

  /// Salida a camaronera (por defecto) o retorno de camaronera.
  final TipoMovimiento tipo;

  /// Solo en retorno: activos que están en camaronera y salidas de referencia.
  final ListarActivosEnCamaroneraUseCase? listarEnCamaronera;
  final ObtenerSalidasReferenciaUseCase? obtenerSalidasReferencia;

  /// Solo en salida: estados de todos los activos, para no ofrecer los que ya están en
  /// camaronera o no están disponibles. Si falla la lectura se ofrece todo (el candado de
  /// guardado vuelve a revisar).
  final ListarEstadosActivosUseCase? listarEstados;

  final DateTime Function() _ahora;

  /// Borrador local (null = esta pantalla no guarda borrador).
  final GuardarBorradorUseCase? guardarBorrador;
  final ObtenerBorradorUseCase? obtenerBorrador;
  final EliminarBorradorUseCase? eliminarBorrador;

  /// Pausa antes de guardar el borrador (se guarda una vez, no en cada cambio).
  static const Duration pausaBorrador = Duration(seconds: 2);

  Timer? _timerBorrador;
  // Guardados en fila: uno espera al anterior, y borrar espera a ambos.
  Future<void> _guardando = Future.value();
  bool _borradorActivo = true; // false desde que se registra el movimiento
  bool _restaurado = false; // true cuando ya se intentó recuperar el borrador

  SalidaMaquinariaCubit({
    required ObtenerConfiguracionMaquinariaUseCase obtenerConfiguracion,
    required ObtenerPersonalPorRolUseCase obtenerPersonal,
    required ObtenerUltimoHorometroUseCase obtenerUltimoHorometro,
    required RegistrarMovimientoUseCase registrar,
    required this.usuario,
    required DateTime Function() ahora,
    this.tipo = TipoMovimiento.salida,
    this.listarEnCamaronera,
    this.obtenerSalidasReferencia,
    this.listarEstados,
    this.guardarBorrador,
    this.obtenerBorrador,
    this.eliminarBorrador,
  })  : _obtenerConfiguracion = obtenerConfiguracion,
        _obtenerPersonal = obtenerPersonal,
        _obtenerUltimoHorometro = obtenerUltimoHorometro,
        _registrar = registrar,
        _ahora = ahora,
        super(const SalidaMaquinariaState());

  /// Capacidades efectivas: las de la configuración o, sin configuración, las de por defecto.
  CapacidadesPorSerie get _capacidades =>
      state.config?.capacidades ?? CapacidadesMaquinariaService.defecto;

  /// Solo retorno: el movimiento se registra como retorno y los activos se buscan en camaronera.
  bool get _esRetorno => tipo == TipoMovimiento.retorno;

  /// Configuración + técnicos ('tecnico') + operadores ('operador'). La fecha es
  /// ahora(); reporta = usuario si está entre los técnicos (salida) o entre los operadores
  /// (retorno). Retorno: también los activos en camaronera. Error -> Carga.error.
  Future<void> cargar() async {
    emit(state.copyWith(carga: Carga.cargando, mensajeError: ''));
    final resConfig = await _obtenerConfiguracion();
    final resTecnicos = await _obtenerPersonal(_rolTecnico);
    final resOperadores = await _obtenerPersonal(_rolOperador);
    final listar = listarEnCamaronera;
    final Either<Failure, List<EstadoActivo>>? resEstados =
        _esRetorno && listar != null ? await listar() : null;
    final todosLosEstados = _esRetorno ? null : listarEstados;
    final resEstadosSalida = todosLosEstados == null ? null : await todosLosEstados();
    if (isClosed) return;

    final config = _valor(resConfig);
    final tecnicos = _valor(resTecnicos);
    final operadores = _valor(resOperadores);
    final estados = resEstados != null
        ? _valor(resEstados)
        : (resEstadosSalida == null
            ? const <EstadoActivo>[]
            : (_valor(resEstadosSalida) ?? const <EstadoActivo>[]));
    if (config == null || tecnicos == null || operadores == null || estados == null) {
      final error = _falla(resConfig) ??
          _falla(resTecnicos) ??
          _falla(resOperadores) ??
          (resEstados == null ? null : _falla(resEstados)) ??
          'No se pudo cargar la salida de maquinaria.';
      emit(state.copyWith(carga: Carga.error, mensajeError: error));
      return;
    }
    emit(state.copyWith(
      carga: Carga.lista,
      config: config,
      tecnicos: tecnicos,
      operadores: operadores,
      estados: estados,
      datos: state.datos.copyWith(
        tipo: tipo,
        fecha: _ahora(),
        reporta: _buscarPersona(_esRetorno ? operadores : tecnicos, usuario.uid),
      ),
    ));
    await _restaurarBorrador();
  }

  // ------------------------------------------------------------ Borrador
  String get _clave => BorradorMovimientoService.clave(tipo, usuario.uid);

  bool get _conBorrador =>
      guardarBorrador != null && obtenerBorrador != null && eliminarBorrador != null;

  @override
  void onChange(Change<SalidaMaquinariaState> change) {
    super.onChange(change);
    final antes = change.currentState, despues = change.nextState;
    final cambioFormulario = antes.datos != despues.datos ||
        antes.vista != despues.vista ||
        antes.seccionAbierta != despues.seccionAbierta;
    if (_conBorrador && _borradorActivo && _restaurado && cambioFormulario) {
      _timerBorrador?.cancel();
      _timerBorrador = Timer(pausaBorrador, guardarBorradorAhora);
    }
  }

  /// Guarda lo llenado (o borra el borrador si el formulario está vacío).
  Future<void> guardarBorradorAhora() {
    _timerBorrador?.cancel();
    return _guardando = _guardando.then((_) => _guardarBorrador()).catchError((_) {});
  }

  Future<void> _guardarBorrador() async {
    final guardar = guardarBorrador, eliminar = eliminarBorrador;
    if (guardar == null || eliminar == null || !_borradorActivo || !_restaurado) return;
    final s = state;
    if (s.carga != Carga.lista) return;
    if (BorradorMovimientoService.vacio(s.datos)) {
      await eliminar(_clave);
      return;
    }
    await guardar(
      _clave,
      BorradorMovimientoService.aBorrador(
        s.datos,
        vista: s.vista.name,
        seccionAbierta: s.seccionAbierta?.name,
      ),
    );
  }

  /// Deja de guardar y borra el borrador, después del guardado en curso.
  Future<void> _terminarBorrador() async {
    _borradorActivo = false;
    _timerBorrador?.cancel();
    await _guardando;
    await eliminarBorrador?.call(_clave);
  }

  /// Recupera lo que este usuario dejó llenado la última vez. Los activos que ya no están
  /// disponibles se quitan; si mientras se leía ya empezó a llenar el formulario, no se pisa.
  Future<void> _restaurarBorrador() async {
    final obtener = obtenerBorrador;
    if (obtener == null || _restaurado) {
      _restaurado = true;
      return;
    }
    final antes = state.datos;
    final guardado = await obtener(_clave);
    if (isClosed) return;
    final b = guardado == null ? null : BorradorMovimientoService.desdeBorrador(guardado);
    if (b == null || b.datos.tipo != tipo || !identical(state.datos, antes)) {
      _restaurado = true;
      return;
    }
    final opciones = _esRetorno ? state.opcionesRetorno : state.opcionesSalida;
    final activos = BorradorMovimientoService.filtrarActivos(
      b.datos.activos,
      maquinas: opciones.maquinas,
      caracoles: opciones.caracoles,
      contadores: opciones.contadores,
    );
    final conMaquina = activos.tieneMaquina;
    final datos = DatosMovimiento(
      tipo: tipo,
      fecha: b.datos.fecha ?? state.datos.fecha,
      activos: activos,
      horometro: conMaquina ? b.datos.horometro : null,
      fotoHorometro: conMaquina ? b.datos.fotoHorometro : null,
      camaronera: _esRetorno
          ? (RetornoActivosService.camaronera(activos, state.estados) ?? '')
          : b.datos.camaronera,
      reporta: _personaVigente(state.candidatosReporta, b.datos.reporta) ?? state.datos.reporta,
      recibe: _personaVigente(state.candidatosRecibe, b.datos.recibe),
      observaciones: b.datos.observaciones,
      videoFinal: b.datos.videoFinal,
      duracionVideoFinal: b.datos.duracionVideoFinal,
      respuestas: b.datos.respuestas,
    );
    final recuperado = state.copyWith(datos: datos);
    final seccion = SeccionChecklist.values.where((s) => s.name == b.seccionAbierta).firstOrNull;
    var vista = Vista.values.where((v) => v.name == b.vista).firstOrNull ?? Vista.datos;
    if (!activos.haySeleccion) {
      vista = Vista.datos;
    } else if (vista == Vista.seccion &&
        (seccion == null || !recuperado.secciones.any((s) => s.seccion == seccion))) {
      vista = Vista.tarjetas;
    }
    emit(recuperado.copyWith(
      vista: vista,
      seccionAbierta: vista == Vista.seccion ? seccion : null,
      quitarSeccionAbierta: vista != Vista.seccion,
      erroresDatos: const [],
      versionFormulario: state.versionFormulario + 1,
      borradorRecuperado: true,
    ));
    _restaurado = true;
    if (conMaquina) await _cargarUltimoHorometro(activos.serieMaquina!);
    if (_esRetorno && !isClosed) await _actualizarReferencia();
  }

  /// La persona de la lista con el mismo uid (datos al día), o null si ya no está.
  PersonaMovimiento? _personaVigente(
          List<PersonaMovimiento> candidatos, PersonaMovimiento? guardada) =>
      guardada == null ? null : _buscarPersona(candidatos, guardada.uid);

  /// Último horómetro de la serie, si la máquina elegida no cambió mientras llegaba.
  Future<void> _cargarUltimoHorometro(String serie) async {
    final resultado = await _obtenerUltimoHorometro(serie);
    if (isClosed || state.datos.activos.serieMaquina != serie) return;
    final ultimo = _valor(resultado);
    emit(state.copyWith(ultimoHorometro: ultimo, quitarUltimoHorometro: ultimo == null));
  }

  /// Empieza de cero: borra el borrador y vacía el formulario.
  Future<void> descartarBorrador() async {
    _timerBorrador?.cancel();
    await _guardando;
    await eliminarBorrador?.call(_clave);
    if (isClosed) return;
    emit(state.copyWith(
      datos: DatosMovimiento(
        tipo: tipo,
        fecha: _ahora(),
        reporta: _buscarPersona(state.candidatosReporta, usuario.uid),
      ),
      vista: Vista.datos,
      quitarSeccionAbierta: true,
      erroresDatos: const [],
      referencia: ReferenciaSalida.vacia,
      quitarUltimoHorometro: true,
      versionFormulario: state.versionFormulario + 1,
      borradorRecuperado: false,
    ));
  }

  /// Al salir se guarda lo de los últimos segundos (si había un guardado pendiente).
  @override
  Future<void> close() {
    if (_timerBorrador?.isActive ?? false) guardarBorradorAhora();
    _timerBorrador?.cancel();
    return super.close();
  }

  /// Elige la máquina (null la quita y limpia horómetro y foto). Al elegir,
  /// busca el último horómetro de esa serie.
  Future<void> elegirMaquina(String? serie) async {
    final activos = state.datos.activos;
    if (serie == null) {
      emit(state.copyWith(
        datos: state.datos.copyWith(
          activos: activos.copyWith(quitarMaquina: true),
          quitarHorometro: true,
          quitarFotoHorometro: true,
        ),
        quitarUltimoHorometro: true,
      ));
      if (_esRetorno) await _actualizarReferencia();
      return;
    }
    emit(state.copyWith(
      datos: state.datos.copyWith(activos: activos.copyWith(serieMaquina: serie)),
      quitarUltimoHorometro: true,
    ));
    // Si mientras tanto eligió otra máquina, el resultado ya no aplica.
    await _cargarUltimoHorometro(serie);
    if (isClosed || state.datos.activos.serieMaquina != serie) return;
    if (_esRetorno) await _actualizarReferencia();
  }

  Future<void> elegirCaracol(String? serie) async {
    final activos = state.datos.activos;
    emit(state.copyWith(
      datos: state.datos.copyWith(
        activos: serie == null
            ? activos.copyWith(quitarCaracol: true)
            : activos.copyWith(serieCaracol: serie),
      ),
    ));
    if (_esRetorno) await _actualizarReferencia();
  }

  Future<void> elegirContador(String? serie) async {
    final activos = state.datos.activos;
    emit(state.copyWith(
      datos: state.datos.copyWith(
        activos: serie == null
            ? activos.copyWith(quitarContador: true)
            : activos.copyWith(serieContador: serie),
      ),
    ));
    if (_esRetorno) await _actualizarReferencia();
  }

  void cambiarFecha(DateTime fecha) {
    emit(state.copyWith(datos: state.datos.copyWith(fecha: fecha)));
  }

  /// En retorno la camaronera no se escribe: se toma del estado de los activos.
  void cambiarCamaronera(String camaronera) {
    if (_esRetorno) return;
    emit(state.copyWith(datos: state.datos.copyWith(camaronera: camaronera)));
  }

  void cambiarHorometro(double? horometro) {
    emit(state.copyWith(
      datos: state.datos.copyWith(horometro: horometro, quitarHorometro: horometro == null),
    ));
  }

  void ponerFotoHorometro(ArchivoAdjunto? foto) {
    emit(state.copyWith(
      datos: state.datos.copyWith(fotoHorometro: foto, quitarFotoHorometro: foto == null),
    ));
  }

  /// Busca uid entre state.candidatosReporta: técnicos en salida, operadores en retorno.
  void elegirReporta(String uid) {
    final persona = _buscarPersona(state.candidatosReporta, uid);
    if (persona == null) return;
    emit(state.copyWith(datos: state.datos.copyWith(reporta: persona)));
  }

  /// Busca uid entre state.candidatosRecibe: operadores en salida, técnicos en retorno.
  void elegirRecibe(String uid) {
    final persona = _buscarPersona(state.candidatosRecibe, uid);
    if (persona == null) return;
    emit(state.copyWith(datos: state.datos.copyWith(recibe: persona)));
  }

  void cambiarObservaciones(String texto) {
    emit(state.copyWith(datos: state.datos.copyWith(observaciones: texto)));
  }

  /// Video final opcional; la duración la mide el selector.
  void ponerVideoFinal(ArchivoAdjunto? video, Duration? duracion) {
    final sinVideo = state.datos.copyWith(quitarVideoFinal: true);
    final datos = video == null
        ? sinVideo
        : sinVideo.copyWith(videoFinal: video, duracionVideoFinal: duracion);
    emit(state.copyWith(datos: datos));
  }

  /// Valida SOLO lo logístico (activos, fecha, camaronera, reporta, recibe, distintos,
  /// horómetro y su foto). En retorno, además, que los activos vengan de una sola camaronera.
  /// Con errores los deja en erroresDatos y no avanza; sin errores pasa a Vista.tarjetas.
  void continuarATarjetas() {
    final errores = [
      ..._erroresLogisticos(),
      if (_esRetorno &&
          RetornoActivosService.hayConflicto(state.datos.activos, state.estados))
        _mensajeCamaronerasDistintas,
    ];
    if (errores.isNotEmpty) {
      emit(state.copyWith(erroresDatos: errores));
      return;
    }
    emit(state.copyWith(vista: Vista.tarjetas, erroresDatos: const []));
  }

  void irADatos() {
    emit(state.copyWith(vista: Vista.datos));
  }

  void abrirSeccion(SeccionChecklist seccion) {
    emit(state.copyWith(vista: Vista.seccion, seccionAbierta: seccion));
  }

  void abrirCierre() {
    emit(state.copyWith(vista: Vista.cierre));
  }

  void volverATarjetas() {
    emit(state.copyWith(vista: Vista.tarjetas, quitarSeccionAbierta: true));
  }

  /// Tocar el mismo estado de nuevo deja el ítem sin responder.
  void responder(String itemId, EstadoItem estado) {
    // En retorno no se puede mejorar lo que salió (la pantalla ya bloquea ese estado).
    if (_esRetorno &&
        !ReglaRetornoService.puedeElegir(state.referencia.estadoDe(itemId), estado)) {
      return;
    }
    final actual = _respuestaDe(itemId);
    final RespuestaItem nueva;
    if (actual.estado == estado) {
      nueva = RespuestaItem(itemId: itemId);
    } else if (estado.esHallazgo) {
      nueva = actual.copyWith(estado: estado);
    } else {
      nueva = actual.copyWith(estado: estado, comentario: '', evidencias: const []);
    }
    _guardarRespuesta(itemId, nueva);
  }

  /// Accesorio "No lleva" (solo salida): tocar de nuevo lo deja sin responder.
  void marcarNoLleva(String itemId) {
    if (_esRetorno) return;
    _guardarRespuesta(
      itemId,
      _respuestaDe(itemId).noLleva
          ? RespuestaItem(itemId: itemId)
          : ReglaRetornoService.respuestaNoLleva(itemId),
    );
  }

  void cambiarCantidad(String itemId, int? cantidad) {
    final actual = _respuestaDe(itemId);
    _guardarRespuesta(
      itemId,
      actual.copyWith(cantidad: cantidad, quitarCantidad: cantidad == null),
    );
  }

  void cambiarComentario(String itemId, String texto) {
    _guardarRespuesta(itemId, _respuestaDe(itemId).copyWith(comentario: texto));
  }

  void agregarEvidencia(String itemId, ArchivoAdjunto archivo) {
    final actual = _respuestaDe(itemId);
    _guardarRespuesta(
      itemId,
      actual.copyWith(evidencias: [...actual.evidencias, archivo]),
    );
  }

  /// Quita la evidencia en esa posición de la lista del ítem.
  void quitarEvidencia(String itemId, int indice) {
    final actual = state.datos.respuestas[itemId];
    if (actual == null || indice < 0 || indice >= actual.evidencias.length) return;
    final restantes = [...actual.evidencias]..removeAt(indice);
    _guardarRespuesta(itemId, actual.copyWith(evidencias: restantes));
  }

  /// Solo si puedeGuardar: envio = enviando; registrar(...). Éxito -> exito y
  /// registrado; fallo -> error con el mensaje.
  Future<void> guardar() async {
    if (!state.puedeGuardar || state.envio == Envio.enviando) return;
    emit(state.copyWith(envio: Envio.enviando, mensajeEnvio: ''));
    final resultado = await _registrar(
      state.datos,
      capacidades: _capacidades,
      ultimoHorometro: state.ultimoHorometro,
      usuario: usuario,
      referencia: state.referencia,
      alAvanzar: (subidos, total) {
        if (isClosed) return;
        emit(state.copyWith(mensajeEnvio: 'Subiendo archivos: $subidos de $total...'));
      },
    );
    if (isClosed) return;
    resultado.fold(
      (fallo) => emit(state.copyWith(envio: Envio.error, mensajeEnvio: fallo.message)),
      (movimiento) {
        // Ya está registrado: el borrador no debe volver a recuperarse.
        _borradorActivo = false;
        emit(state.copyWith(envio: Envio.exito, mensajeEnvio: '', registrado: movimiento));
      },
    );
    if (resultado.isRight()) await _terminarBorrador();
  }

  /// Solo retorno: lo que salió de la camaronera para los activos elegidos y la camaronera de
  /// la que vienen (la del primer activo que la tenga). Sin activos, la referencia queda
  /// vacía. Si la selección cambió mientras llega el resultado, se descarta. Si falla, la
  /// referencia queda vacía y no cambia nada más.
  Future<void> _actualizarReferencia() async {
    final activos = state.datos.activos;
    final camaronera = RetornoActivosService.camaronera(activos, state.estados) ?? '';
    if (!activos.haySeleccion) {
      emit(state.copyWith(
        referencia: ReferenciaSalida.vacia,
        datos: state.datos.copyWith(camaronera: camaronera),
      ));
      return;
    }
    final obtener = obtenerSalidasReferencia;
    if (obtener == null) return;
    final resultado = await obtener(activos);
    if (isClosed || state.datos.activos != activos) return;
    final salidas = _valor(resultado);
    if (salidas == null) {
      emit(state.copyWith(referencia: ReferenciaSalida.vacia));
      return;
    }
    final referencia = ReferenciaSalidaService.armar(salidas, activos);
    emit(state.copyWith(
      referencia: referencia,
      datos: state.datos.copyWith(
        camaronera: camaronera,
        respuestas: ReglaRetornoService.conNoLlevaDeLaSalida(state.datos.respuestas, referencia),
      ),
    ));
  }

  /// Errores de lo logístico. Ver la nota de cabecera: los obligatorios del checklist
  /// se dan por cubiertos y el video se quita, solo en la copia que se valida.
  List<String> _erroresLogisticos() {
    final datos = state.datos;
    final respuestas = Map<String, RespuestaItem>.of(datos.respuestas);
    for (final item in ChecklistMaquinariaService.obligatoriosAplicables(
      datos.activos,
      _capacidades,
    )) {
      respuestas[item.id] = RespuestaItem(
        itemId: item.id,
        estado: EstadoItem.buenEstado,
        cantidad: item.conCantidad ? 1 : null,
      );
    }
    return ValidacionMovimientoService.validar(
      datos.copyWith(respuestas: respuestas, quitarVideoFinal: true),
      capacidades: _capacidades,
      ultimoHorometro: state.ultimoHorometro,
    );
  }

  RespuestaItem _respuestaDe(String itemId) =>
      state.datos.respuestas[itemId] ?? RespuestaItem(itemId: itemId);

  void _guardarRespuesta(String itemId, RespuestaItem respuesta) {
    emit(state.copyWith(
      datos: state.datos.copyWith(
        respuestas: {...state.datos.respuestas, itemId: respuesta},
      ),
    ));
  }
}

/// Valor del resultado, o null si falló.
T? _valor<T>(Either<Failure, T> resultado) => resultado.fold<T?>((_) => null, (valor) => valor);

/// Mensaje del fallo, o null si el resultado es correcto.
String? _falla<T>(Either<Failure, T> resultado) =>
    resultado.fold<String?>((fallo) => fallo.message, (_) => null);

/// La persona con ese uid, o null si no está en la lista.
PersonaMovimiento? _buscarPersona(List<PersonaMovimiento> personas, String uid) {
  for (final persona in personas) {
    if (persona.uid == uid) return persona;
  }
  return null;
}
