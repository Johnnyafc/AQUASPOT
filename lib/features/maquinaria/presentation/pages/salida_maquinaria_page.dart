// lib/features/maquinaria/presentation/pages/salida_maquinaria_page.dart
//
// Pantalla "Salida de máquina" (blueprint 1c, sección 3). Toma el usuario de AuthBloc,
// crea el SalidaMaquinariaCubit con los casos de uso de injection_container y muestra
// la vista que toca: datos, tarjetas por sistema, checklist de una sección o cierre.
// Al registrar avisa con un SnackBar y vuelve atrás; si falla, muestra el motivo.
// Con tipo retorno (blueprint 2b) cambia el título, los casos de uso de camaronera y el
// aviso de accesorios; la referencia y la camaronera vienen del cubit.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/hallazgos_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/horometro_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_activos_en_camaronera_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_personal_por_rol_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_salidas_referencia_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_ultimo_horometro_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/registrar_movimiento_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/pages/generar_requerimiento_page.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/aviso_accesorios_widget.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/aviso_hallazgos_dialog.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/barra_guardar_widget.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/cierre_view.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/datos_logisticos_form.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/seccion_checklist_view.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/tarjeta_sistema_widget.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/borrador_usecases.dart';

import '../../../../injection_container.dart' as di;

class SalidaMaquinariaPage extends StatelessWidget {
  const SalidaMaquinariaPage({super.key, this.tipo = TipoMovimiento.salida});

  /// Salida a camaronera (por defecto) o retorno de camaronera.
  final TipoMovimiento tipo;

  @override
  Widget build(BuildContext context) {
    final esRetorno = tipo == TipoMovimiento.retorno;
    final titulo = esRetorno ? 'Retorno de máquina' : 'Salida de máquina';
    final sesion = context.read<AuthBloc>().state;
    if (sesion is! Authenticated) {
      return TemaMaquinaria(
        child: Scaffold(
          appBar: AppBar(title: Text(titulo)),
          body: const EstadoVacioMaquinaria(
            icono: Icons.lock_outline,
            titulo: 'Inicia sesión',
            mensaje: 'Inicia sesión para registrar un movimiento.',
          ),
        ),
      );
    }
    final usuario = PersonaMovimiento(
      uid: sesion.usuario.uid,
      nombre: sesion.usuario.nombre,
      rol: sesion.usuario.rol.name,
    );
    return BlocProvider(
      create: (_) => SalidaMaquinariaCubit(
        obtenerConfiguracion: di.sl<ObtenerConfiguracionMaquinariaUseCase>(),
        obtenerPersonal: di.sl<ObtenerPersonalPorRolUseCase>(),
        obtenerUltimoHorometro: di.sl<ObtenerUltimoHorometroUseCase>(),
        registrar: di.sl<RegistrarMovimientoUseCase>(),
        usuario: usuario,
        ahora: DateTime.now,
        tipo: tipo,
        listarEnCamaronera: esRetorno ? di.sl<ListarActivosEnCamaroneraUseCase>() : null,
        obtenerSalidasReferencia: esRetorno ? di.sl<ObtenerSalidasReferenciaUseCase>() : null,
        listarEstados: esRetorno ? null : di.sl<ListarEstadosActivosUseCase>(),
        guardarBorrador: di.sl<GuardarBorradorUseCase>(),
        obtenerBorrador: di.sl<ObtenerBorradorUseCase>(),
        eliminarBorrador: di.sl<EliminarBorradorUseCase>(),
      )..cargar(),
      child: _SalidaScaffold(titulo: titulo),
    );
  }
}

/// Scaffold con el AppBar fijo; solo el cuerpo se reconstruye con el estado.
class _SalidaScaffold extends StatelessWidget {
  const _SalidaScaffold({required this.titulo});

  final String titulo;

  @override
  Widget build(BuildContext context) {
    return TemaMaquinaria(
      child: Scaffold(
        appBar: AppBar(title: Text(titulo)),
        body: BlocListener<SalidaMaquinariaCubit, SalidaMaquinariaState>(
          listenWhen: (antes, ahora) => antes.envio != ahora.envio,
          listener: _avisarEnvio,
          child: BlocListener<SalidaMaquinariaCubit, SalidaMaquinariaState>(
            // Borrador recuperado: aviso con opción de empezar de cero.
            listenWhen: (antes, ahora) =>
                antes.versionFormulario != ahora.versionFormulario && ahora.borradorRecuperado,
            listener: _avisarBorrador,
            child: BlocBuilder<SalidaMaquinariaCubit, SalidaMaquinariaState>(
              // Al recuperar o descartar el borrador se reconstruyen los campos con texto.
              builder: (context, state) => KeyedSubtree(
                key: ValueKey(state.versionFormulario),
                child: _CuerpoSalida(
                  state: state,
                  cubit: context.read<SalidaMaquinariaCubit>(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void _avisarBorrador(BuildContext context, SalidaMaquinariaState state) {
  final cubit = context.read<SalidaMaquinariaCubit>();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 10),
        content: const Text('Borrador recuperado: sigues donde lo dejaste.'),
        action: SnackBarAction(label: 'DESCARTAR', onPressed: cubit.descartarBorrador),
      ),
    );
}

void _avisarEnvio(BuildContext context, SalidaMaquinariaState state) {
  final mensajero = ScaffoldMessenger.of(context);
  if (state.envio == Envio.exito) {
    final etiqueta = state.esRetorno ? 'Retorno registrado' : 'Salida registrada';
    mensajero.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: kTicketExito,
        content: Text('$etiqueta: ${state.registrado?.codigo ?? ''}'),
      ),
    );
    _cerrarOGenerarRequerimiento(context, state);
  } else if (state.envio == Envio.error) {
    mensajero.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: kTicketError,
        content: Text(
          state.mensajeEnvio.isEmpty
              ? (state.esRetorno ? 'No se pudo registrar el retorno.' : 'No se pudo registrar la salida.')
              : state.mensajeEnvio,
        ),
      ),
    );
  }
}

/// Tras registrar: si hay hallazgos que generan requerimiento, pregunta antes de
/// cerrar; si acepta, abre la generación en lugar de la salida.
Future<void> _cerrarOGenerarRequerimiento(BuildContext context, SalidaMaquinariaState state) async {
  final registrado = state.registrado;
  if (registrado == null || HallazgosService.agruparPorActivo(registrado).isEmpty) {
    Navigator.of(context).pop();
    return;
  }
  final generar = await preguntarGenerarRequerimiento(
    context,
    hallazgos: HallazgosService.extraer(registrado).length,
  );
  if (!context.mounted) return;
  if (generar) {
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => GenerarRequerimientoPage(movimiento: registrado),
    ));
  } else {
    Navigator.of(context).pop();
  }
}

class _CuerpoSalida extends StatelessWidget {
  const _CuerpoSalida({required this.state, required this.cubit});

  final SalidaMaquinariaState state;
  final SalidaMaquinariaCubit cubit;

  @override
  Widget build(BuildContext context) {
    return switch (state.carga) {
      Carga.cargando => const Center(child: CircularProgressIndicator()),
      Carga.error => _ErrorCarga(
          mensaje: state.mensajeError,
          onReintentar: () => cubit.cargar(),
        ),
      Carga.lista => _VistaSalida(state: state, cubit: cubit),
    };
  }
}

class _ErrorCarga extends StatelessWidget {
  const _ErrorCarga({required this.mensaje, required this.onReintentar});

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return ErrorMaquinaria(
      titulo: 'No se pudo cargar',
      mensaje: mensaje.isEmpty ? 'No se pudo cargar la salida.' : mensaje,
      onReintentar: onReintentar,
    );
  }
}

class _VistaSalida extends StatelessWidget {
  const _VistaSalida({required this.state, required this.cubit});

  final SalidaMaquinariaState state;
  final SalidaMaquinariaCubit cubit;

  @override
  Widget build(BuildContext context) {
    return switch (state.vista) {
      Vista.datos => DatosLogisticosForm(state, cubit),
      Vista.tarjetas => _VistaTarjetas(state: state, cubit: cubit),
      Vista.seccion => _VistaSeccion(state: state, cubit: cubit),
      Vista.cierre => _VistaCierre(state: state, cubit: cubit),
    };
  }
}

/// Tarjetas: datos logísticos, una por sistema, observaciones y video, y abajo guardar.
class _VistaTarjetas extends StatelessWidget {
  const _VistaTarjetas({required this.state, required this.cubit});

  final SalidaMaquinariaState state;
  final SalidaMaquinariaCubit cubit;

  @override
  Widget build(BuildContext context) {
    final datos = state.datos;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => ContenidoCentradoMaquinaria(
              child: ListView(
                padding: rellenoPaginaMaquinaria(constraints.maxWidth),
                children: [
                  _TarjetaDatos(state: state, onTap: cubit.irADatos),
                  const TituloSeccionMaquinaria(
                    'Inspección por sistema',
                    icono: Icons.fact_check_outlined,
                  ),
                  for (final resumen in state.resumenes)
                    TarjetaSistemaWidget(
                      resumen,
                      () => cubit.abrirSeccion(resumen.seccion),
                    ),
                  _TarjetaCierre(
                    observaciones: datos.observaciones,
                    tieneVideo: datos.videoFinal != null,
                    onTap: cubit.abrirCierre,
                  ),
                ],
              ),
            ),
          ),
        ),
        AvisoAccesoriosWidget(state.avisosAccesorios),
        BarraGuardarWidget(
          state.puedeGuardar,
          state.faltantes,
          state.envio == Envio.enviando,
          () => _guardarConfirmando(context, state, cubit),
          avance: state.mensajeEnvio,
        ),
      ],
    );
  }
}

/// Si las horas desde el último registro pasan del umbral, pide confirmar antes de guardar;
/// no bloquea: quien confirma guarda con el horómetro tal cual.
Future<void> _guardarConfirmando(
  BuildContext context,
  SalidaMaquinariaState state,
  SalidaMaquinariaCubit cubit,
) async {
  final horas = state.horasAConfirmar;
  if (horas != null) {
    final seguir = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revisa el horómetro'),
        content: Text(HorometroMaquinariaService.mensajeConfirmar(horas)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Corregir'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Está bien, guardar'),
          ),
        ],
      ),
    );
    if (seguir != true) return;
  }
  cubit.guardar();
}

class _VistaSeccion extends StatelessWidget {
  const _VistaSeccion({required this.state, required this.cubit});

  final SalidaMaquinariaState state;
  final SalidaMaquinariaCubit cubit;

  @override
  Widget build(BuildContext context) {
    final seccion = _seccionAbierta(state);
    if (seccion == null) return _VistaTarjetas(state: state, cubit: cubit);
    return SeccionChecklistView(
      seccion,
      state.datos.respuestas,
      onEstado: cubit.responder,
      onCantidad: cubit.cambiarCantidad,
      onNoLleva: state.esRetorno ? null : cubit.marcarNoLleva,
      onComentario: cubit.cambiarComentario,
      onEvidencia: cubit.agregarEvidencia,
      onQuitarEvidencia: cubit.quitarEvidencia,
      onVolver: cubit.volverATarjetas,
      referencia: state.referencia,
    );
  }
}

class _VistaCierre extends StatelessWidget {
  const _VistaCierre({required this.state, required this.cubit});

  final SalidaMaquinariaState state;
  final SalidaMaquinariaCubit cubit;

  @override
  Widget build(BuildContext context) {
    return CierreView(
      state.datos.observaciones,
      state.datos.videoFinal,
      onObservaciones: cubit.cambiarObservaciones,
      onVideo: (video, duracion) => cubit.ponerVideoFinal(video, duracion),
      onQuitarVideo: () => cubit.ponerVideoFinal(null, null),
      onVolver: cubit.volverATarjetas,
    );
  }
}

/// Tarjeta del resumen logístico; tocarla vuelve a la vista de datos.
class _TarjetaDatos extends StatelessWidget {
  const _TarjetaDatos({required this.state, required this.onTap});

  final SalidaMaquinariaState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final datos = state.datos;
    final activos = datos.activos;
    final resumen = [
      if (activos.tieneMaquina) 'Máquina ${activos.serieMaquina}',
      if (activos.tieneCaracol) 'Caracol ${activos.serieCaracol}',
      if (activos.tieneContador) 'Contador ${activos.serieContador}',
      if (datos.camaronera.isNotEmpty) datos.camaronera,
    ].join(' · ');
    return PanelMaquinaria(
      onTap: onTap,
      child: Row(
        children: [
          const AvatarSuave(color: kTicketAcento, icono: Icons.assignment_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Datos logísticos',
                  style: TextStyle(
                    color: kTicketTextoPrincipal,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  resumen.isEmpty ? 'Sin datos todavía' : resumen,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kTicketTextoSecundario),
                ),
              ],
            ),
          ),
          const Icon(Icons.edit_outlined, color: kTicketIcono),
        ],
      ),
    );
  }
}

/// Tarjeta de observaciones y video (opcionales); abre el cierre.
class _TarjetaCierre extends StatelessWidget {
  const _TarjetaCierre({
    required this.observaciones,
    required this.tieneVideo,
    required this.onTap,
  });

  final String observaciones;
  final bool tieneVideo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texto = observaciones.trim();
    final detalle = [
      if (tieneVideo) 'Video adjunto',
      if (texto.isNotEmpty) texto,
    ].join(' · ');
    return PanelMaquinaria(
      onTap: onTap,
      child: Row(
        children: [
          const AvatarSuave(color: kTicketIcono, icono: Icons.videocam_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Observaciones y video',
                  style: TextStyle(
                    color: kTicketTextoPrincipal,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detalle.isEmpty ? 'Opcional' : detalle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kTicketTextoSecundario),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: kTicketIcono),
        ],
      ),
    );
  }
}

/// La sección que está abierta, o null si no hay ninguna que aplique.
SeccionAplicable? _seccionAbierta(SalidaMaquinariaState state) {
  final abierta = state.seccionAbierta;
  for (final seccion in state.secciones) {
    if (seccion.seccion == abierta) return seccion;
  }
  return null;
}
