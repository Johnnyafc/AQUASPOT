// lib/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart
//
// Estado de la pantalla "Salida de máquina" (blueprint 1c, sección 1). Las listas
// derivadas (secciones, resúmenes, faltantes) son getters: no se guardan y se
// recalculan con los servicios de dominio. Sin Firebase ni Flutter UI.
//
// Elecciones del contrato (el plano no las fija):
// - Sin configuración cargada, las capacidades son las de por defecto
//   (CapacidadesMaquinariaService.defecto). La pantalla no muestra el checklist
//   antes de cargar, así que en la práctica no se nota.

import 'package:equatable/equatable.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/configuracion_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/datos_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/opciones_retorno.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/referencia_salida.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/horometro_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/regla_movimiento_activos_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/regla_retorno_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_tarjeta_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/retorno_activos_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/validacion_movimiento_service.dart';

/// Carga inicial de la pantalla.
enum Carga { cargando, lista, error }

/// Vista que se muestra en el cuerpo de la pantalla.
enum Vista { datos, tarjetas, seccion, cierre }

/// Estado del envío de la salida.
enum Envio { inactivo, enviando, exito, error }

class SalidaMaquinariaState extends Equatable {
  final Carga carga;
  final String mensajeError;
  final ConfiguracionMaquinaria? config;
  final List<PersonaMovimiento> tecnicos;
  final List<PersonaMovimiento> operadores;
  final DatosMovimiento datos;
  final double? ultimoHorometro;
  final Vista vista;
  final SeccionChecklist? seccionAbierta;
  final Envio envio;
  final String mensajeEnvio;
  final MovimientoMaquinaria? registrado;

  /// Errores de la validación logística que dejó "Continuar" (vacía = sin errores).
  final List<String> erroresDatos;

  /// Estados registrados de los activos (solo se usa en retorno).
  final List<EstadoActivo> estados;

  /// Lo que salió de la camaronera para los activos elegidos (solo retorno; vacía en salida).
  final ReferenciaSalida referencia;

  /// Sube cada vez que el formulario se reemplaza entero (borrador recuperado o
  /// descartado): la pantalla lo usa para reconstruir los campos con texto.
  final int versionFormulario;

  /// true si el formulario actual salió de un borrador guardado.
  final bool borradorRecuperado;

  const SalidaMaquinariaState({
    this.carga = Carga.cargando,
    this.mensajeError = '',
    this.config,
    this.tecnicos = const [],
    this.operadores = const [],
    this.datos = const DatosMovimiento(),
    this.ultimoHorometro,
    this.vista = Vista.datos,
    this.seccionAbierta,
    this.envio = Envio.inactivo,
    this.mensajeEnvio = '',
    this.registrado,
    this.erroresDatos = const [],
    this.estados = const [],
    this.referencia = ReferenciaSalida.vacia,
    this.versionFormulario = 0,
    this.borradorRecuperado = false,
  });

  /// Capacidades efectivas: las de la configuración o, sin configuración, las de por defecto.
  CapacidadesPorSerie get _capacidades =>
      config?.capacidades ?? CapacidadesMaquinariaService.defecto;

  /// Secciones del checklist que aplican a los activos elegidos, en orden del catálogo.
  List<SeccionAplicable> get secciones =>
      ChecklistMaquinariaService.seccionesAplicables(datos.activos, _capacidades);

  /// Resumen de cada tarjeta: una por sección aplicable.
  List<ResumenTarjeta> get resumenes => [
        for (final s in secciones) ResumenTarjetaService.calcular(s, datos.respuestas),
      ];

  /// Lo que falta para poder guardar, en el orden en que se muestra. Vacía = se puede guardar.
  List<String> get faltantes => ValidacionMovimientoService.validar(
        datos,
        capacidades: _capacidades,
        ultimoHorometro: ultimoHorometro,
        referencia: referencia,
      );

  bool get puedeGuardar => faltantes.isEmpty;

  /// Horas de trabajo desde el último registro si pasan de 200 (pide confirmar sin bloquear).
  double? get horasAConfirmar => datos.activos.tieneMaquina
      ? HorometroMaquinariaService.horasAConfirmar(datos.horometro, ultimoHorometro)
      : null;

  /// La serie es de préstamo (caracoles CP1 a CP7 por defecto).
  bool esPrestamo(String serie) => CapacidadesMaquinariaService.esPrestamo(_capacidades, serie);

  /// true si el movimiento es un retorno de camaronera.
  bool get esRetorno => datos.tipo == TipoMovimiento.retorno;

  /// Series que están en camaronera y pueden regresar, por tipo (solo retorno).
  OpcionesRetorno get opcionesRetorno => RetornoActivosService.opciones(estados);

  /// Series que se ofrecen en la salida: las del catálogo menos las que ya están en
  /// camaronera o no están disponibles.
  OpcionesRetorno get opcionesSalida => ReglaMovimientoActivosService.opcionesSalida(
        maquinas: config?.maquinas ?? const [],
        caracoles: config?.caracoles ?? const [],
        contadores: config?.contadores ?? const [],
        estados: estados,
      );

  /// Series en camaronera cuya salida aún no confirma el operador (aviso en el retorno).
  List<String> get pendientesDeConfirmar =>
      ReglaMovimientoActivosService.pendientesDeConfirmar(estados);

  /// Quién puede reportar: operadores en retorno, técnicos en salida.
  List<PersonaMovimiento> get candidatosReporta => esRetorno ? operadores : tecnicos;

  /// Quién puede recibir: técnicos en retorno, operadores en salida.
  List<PersonaMovimiento> get candidatosRecibe => esRetorno ? tecnicos : operadores;

  /// Avisos informativos de accesorios que vuelven con menos cantidad (solo retorno).
  List<String> get avisosAccesorios => esRetorno
      ? ReglaRetornoService.accesoriosFaltantes(datos.respuestas, referencia)
      : const [];

  /// quitarUltimoHorometro, quitarSeccionAbierta y quitarRegistrado dejan en null esos campos.
  SalidaMaquinariaState copyWith({
    Carga? carga,
    String? mensajeError,
    ConfiguracionMaquinaria? config,
    List<PersonaMovimiento>? tecnicos,
    List<PersonaMovimiento>? operadores,
    DatosMovimiento? datos,
    double? ultimoHorometro,
    Vista? vista,
    SeccionChecklist? seccionAbierta,
    Envio? envio,
    String? mensajeEnvio,
    MovimientoMaquinaria? registrado,
    List<String>? erroresDatos,
    List<EstadoActivo>? estados,
    ReferenciaSalida? referencia,
    int? versionFormulario,
    bool? borradorRecuperado,
    bool quitarUltimoHorometro = false,
    bool quitarSeccionAbierta = false,
    bool quitarRegistrado = false,
  }) =>
      SalidaMaquinariaState(
        carga: carga ?? this.carga,
        mensajeError: mensajeError ?? this.mensajeError,
        config: config ?? this.config,
        tecnicos: tecnicos ?? this.tecnicos,
        operadores: operadores ?? this.operadores,
        datos: datos ?? this.datos,
        ultimoHorometro:
            quitarUltimoHorometro ? null : (ultimoHorometro ?? this.ultimoHorometro),
        vista: vista ?? this.vista,
        seccionAbierta:
            quitarSeccionAbierta ? null : (seccionAbierta ?? this.seccionAbierta),
        envio: envio ?? this.envio,
        mensajeEnvio: mensajeEnvio ?? this.mensajeEnvio,
        registrado: quitarRegistrado ? null : (registrado ?? this.registrado),
        erroresDatos: erroresDatos ?? this.erroresDatos,
        estados: estados ?? this.estados,
        referencia: referencia ?? this.referencia,
        versionFormulario: versionFormulario ?? this.versionFormulario,
        borradorRecuperado: borradorRecuperado ?? this.borradorRecuperado,
      );

  @override
  List<Object?> get props => [
        carga,
        mensajeError,
        config,
        tecnicos,
        operadores,
        datos,
        ultimoHorometro,
        vista,
        seccionAbierta,
        envio,
        mensajeEnvio,
        registrado,
        erroresDatos,
        estados,
        referencia,
        versionFormulario,
        borradorRecuperado,
      ];
}
