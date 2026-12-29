// lib/features/maquinaria/presentation/pages/generar_requerimiento_page.dart
//
// Pantalla "Generar requerimiento" de un movimiento con hallazgos: una tarjeta
// por activo con daño (componentes, descripción y evidencias extra). Toma el
// usuario de AuthBloc; las reglas viven en el cubit y en los casos de uso.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/generar_requerimiento_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/preparar_requerimientos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/generar_requerimiento_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/tarjeta_propuesta_requerimiento_widget.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

import '../../../../injection_container.dart' as di;

class GenerarRequerimientoPage extends StatelessWidget {
  final MovimientoMaquinaria movimiento;

  const GenerarRequerimientoPage({super.key, required this.movimiento});

  @override
  Widget build(BuildContext context) {
    final sesion = context.read<AuthBloc>().state;
    if (sesion is! Authenticated) {
      return TemaMaquinaria(
        child: Scaffold(
          appBar: AppBar(title: const Text('Generar requerimiento')),
          body: const EstadoVacioMaquinaria(
            icono: Icons.lock_outline,
            titulo: 'Inicia sesión',
            mensaje: 'Inicia sesión para generar el requerimiento.',
          ),
        ),
      );
    }
    return BlocProvider(
      create: (_) => GenerarRequerimientoCubit(
        preparar: di.sl<PrepararRequerimientosUseCase>(),
        generar: di.sl<GenerarRequerimientoUseCase>(),
        movimiento: movimiento,
        usuarioNombre: sesion.usuario.nombre,
        rol: sesion.usuario.rol,
      )..cargar(),
      child: _GenerarScaffold(codigo: movimiento.codigo),
    );
  }
}

/// Scaffold con el AppBar fijo; solo el cuerpo se reconstruye con el estado.
class _GenerarScaffold extends StatelessWidget {
  const _GenerarScaffold({required this.codigo});

  /// Código del movimiento del que salen los hallazgos (MOV-00001).
  final String codigo;

  @override
  Widget build(BuildContext context) {
    return TemaMaquinaria(
      child: Scaffold(
        appBar: AppBar(title: const Text('Generar requerimiento')),
        body: BlocListener<GenerarRequerimientoCubit, GenerarRequerimientoState>(
          listenWhen: (antes, ahora) =>
              ahora.mensaje.isNotEmpty && ahora.mensaje != antes.mensaje,
          listener: (context, state) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(behavior: SnackBarBehavior.floating, content: Text(state.mensaje)),
            );
          },
          child: BlocBuilder<GenerarRequerimientoCubit, GenerarRequerimientoState>(
            builder: (context, state) => _CuerpoGenerar(
              state: state,
              codigo: codigo,
              cubit: context.read<GenerarRequerimientoCubit>(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cuerpo: cargando, error, vacío o la lista de tarjetas por activo.
class _CuerpoGenerar extends StatelessWidget {
  final GenerarRequerimientoState state;
  final String codigo;
  final GenerarRequerimientoCubit cubit;

  const _CuerpoGenerar({required this.state, required this.codigo, required this.cubit});

  @override
  Widget build(BuildContext context) {
    return switch (state.carga) {
      Carga.cargando => const Center(child: CircularProgressIndicator()),
      Carga.error => ErrorMaquinaria(
          titulo: 'No se pudo preparar',
          mensaje: state.mensajeError.isEmpty
              ? 'No se pudieron preparar los requerimientos.'
              : state.mensajeError,
          onReintentar: cubit.cargar,
        ),
      Carga.lista => state.propuestas.isEmpty
          ? const EstadoVacioMaquinaria(
              icono: Icons.fact_check_outlined,
              titulo: 'No hay hallazgos para generar requerimiento',
              mensaje: 'Este movimiento no tiene componentes en mal estado.',
            )
          : _ListaPropuestas(state: state, codigo: codigo, cubit: cubit),
    };
  }
}

/// Una tarjeta por activo con hallazgos.
class _ListaPropuestas extends StatelessWidget {
  final GenerarRequerimientoState state;
  final String codigo;
  final GenerarRequerimientoCubit cubit;

  const _ListaPropuestas({required this.state, required this.codigo, required this.cubit});

  @override
  Widget build(BuildContext context) {
    // Más aire en escritorio y márgenes menores en 360 px.
    final cantidad = state.propuestas.length;
    return LayoutBuilder(
      builder: (context, constraints) => ContenidoCentradoMaquinaria(
        child: ListView.builder(
            padding: rellenoPaginaMaquinaria(constraints.maxWidth),
            itemCount: cantidad + 1,
            itemBuilder: (context, posicion) {
              if (posicion == 0) {
                return EncabezadoMaquinaria(
                  icono: Icons.build_outlined,
                  titulo: 'Requerimiento de mantenimiento',
                  subtitulo: cantidad == 1
                      ? '$codigo · 1 activo con hallazgos'
                      : '$codigo · $cantidad activos con hallazgos',
                );
              }
              final indice = posicion - 1;
              final propuesta = state.propuestas[indice];
              final serie = propuesta.grupo.serie;
              return TarjetaPropuestaRequerimientoWidget(
                key: ValueKey('propuesta_$serie'),
                propuesta: propuesta,
                seleccion: state.seleccion[serie] ?? const <String>{},
                detalle: state.detalles[serie] ?? '',
                extras: state.extras[serie] ?? const <ArchivoAdjunto>[],
                generando: state.generandoSerie == serie,
                puedeGenerar: state.puedeGenerar(serie),
                generado: state.generados[serie],
                onAlternar: (itemId) => cubit.alternarComponente(serie, itemId),
                onDetalle: (texto) => cubit.cambiarDetalle(serie, texto),
                onAgregarExtra: (archivo) => cubit.agregarExtra(serie, archivo),
                onQuitarExtra: (posicion) => cubit.quitarExtra(serie, posicion),
                onGenerar: () => cubit.generar(serie),
              );
            },
          ),
      ),
    );
  }
}
