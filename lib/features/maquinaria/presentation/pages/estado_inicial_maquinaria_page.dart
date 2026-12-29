// lib/features/maquinaria/presentation/pages/estado_inicial_maquinaria_page.dart
//
// Pantalla "Estado inicial de maquinaria" (blueprint 2b, sección 3). Lista máquinas,
// caracoles y contadores agrupados por tipo, con su estado; tocar uno abre el diálogo
// para registrarlo. Sin parámetros: el cubit se crea con los casos de uso de la
// inyección de dependencias.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/guardar_estado_activo_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/estados_activos_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/editar_estado_activo_dialog.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/tarjeta_estado_activo_widget.dart';

import '../../../../injection_container.dart' as di;

class EstadoInicialMaquinariaPage extends StatelessWidget {
  const EstadoInicialMaquinariaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => EstadosActivosCubit(
        obtenerConfiguracion: di.sl<ObtenerConfiguracionMaquinariaUseCase>(),
        listarEstados: di.sl<ListarEstadosActivosUseCase>(),
        guardarEstado: di.sl<GuardarEstadoActivoUseCase>(),
      )..cargar(),
      child: const _EstadoScaffold(),
    );
  }
}

/// Scaffold con el AppBar fijo; solo el cuerpo se reconstruye con el estado.
class _EstadoScaffold extends StatelessWidget {
  const _EstadoScaffold();

  @override
  Widget build(BuildContext context) {
    return TemaMaquinaria(
      child: Scaffold(
        appBar: AppBar(title: const Text('Estado inicial de maquinaria')),
        body: BlocListener<EstadosActivosCubit, EstadosActivosState>(
          listenWhen: (antes, ahora) =>
              ahora.mensaje.isNotEmpty && antes.mensaje != ahora.mensaje,
          listener: (context, state) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(behavior: SnackBarBehavior.floating, content: Text(state.mensaje)),
            );
          },
          child: BlocBuilder<EstadosActivosCubit, EstadosActivosState>(
            builder: (context, state) => _CuerpoEstados(
              state: state,
              cubit: context.read<EstadosActivosCubit>(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cuerpo según la carga: indicador, error con reintento o la lista.
class _CuerpoEstados extends StatelessWidget {
  const _CuerpoEstados({required this.state, required this.cubit});

  final EstadosActivosState state;
  final EstadosActivosCubit cubit;

  @override
  Widget build(BuildContext context) {
    return switch (state.carga) {
      Carga.cargando => const Center(child: CircularProgressIndicator()),
      Carga.error => ErrorMaquinaria(
          titulo: 'No se pudo cargar',
          mensaje: state.mensajeError.isEmpty
              ? 'No se pudo cargar el estado de maquinaria.'
              : state.mensajeError,
          onReintentar: () => cubit.cargar(),
        ),
      Carga.lista => _ListaEstados(state: state, cubit: cubit),
    };
  }
}

/// Lista agrupada por tipo; cada grupo aparece solo si tiene activos.
class _ListaEstados extends StatelessWidget {
  const _ListaEstados({required this.state, required this.cubit});

  final EstadosActivosState state;
  final EstadosActivosCubit cubit;

  @override
  Widget build(BuildContext context) {
    final filas = state.filas;
    if (filas.isEmpty) {
      return const EstadoVacioMaquinaria(
        icono: Icons.precision_manufacturing_outlined,
        titulo: 'Sin activos configurados',
        mensaje: 'No hay máquinas, caracoles ni contadores configurados.',
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => ContenidoCentradoMaquinaria(
        maxWidth: 1000,
        child: ListView(
          padding: rellenoPaginaMaquinaria(constraints.maxWidth),
          children: [
            const EncabezadoMaquinaria(
              icono: Icons.edit_location_alt_outlined,
              titulo: 'Dónde está hoy cada activo',
              subtitulo: 'Toca un activo para registrar si está en bodega o en una camaronera.',
            ),
            for (final tipo in TipoActivoMaquinaria.values)
              if (filas.any((fila) => fila.tipo == tipo))
                _GrupoActivos(
                  titulo: _tituloDe(tipo),
                  filas: [
                    for (final fila in filas)
                      if (fila.tipo == tipo) fila,
                  ],
                  guardandoSerie: state.guardandoSerie,
                  onTocar: (fila) => _editarFila(context, cubit, fila),
                ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// Encabezado del grupo y una tarjeta por activo.
class _GrupoActivos extends StatelessWidget {
  const _GrupoActivos({
    required this.titulo,
    required this.filas,
    required this.guardandoSerie,
    required this.onTocar,
  });

  final String titulo;
  final List<FilaEstadoActivo> filas;

  /// Serie que se está guardando (muestra el indicador en su tarjeta); null si ninguna.
  final String? guardandoSerie;
  final ValueChanged<FilaEstadoActivo> onTocar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TituloSeccionMaquinaria(titulo, icono: iconoTipoActivo(filas.first.tipo)),
        LayoutBuilder(
          builder: (context, constraints) {
            final dosColumnas = constraints.maxWidth >= 640;
            final ancho = dosColumnas ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final fila in filas)
                  SizedBox(
                    width: ancho,
                    child: TarjetaEstadoActivoWidget(
                      fila,
                      guardandoSerie == fila.serie,
                      () => onTocar(fila),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// Encabezado de cada grupo según el tipo de activo.
String _tituloDe(TipoActivoMaquinaria tipo) => switch (tipo) {
      TipoActivoMaquinaria.maquina => 'Máquinas',
      TipoActivoMaquinaria.caracol => 'Caracoles',
      TipoActivoMaquinaria.contador => 'Contadores',
    };

/// Abre el diálogo de la fila y, si se confirma, guarda el estado registrado.
Future<void> _editarFila(
  BuildContext context,
  EstadosActivosCubit cubit,
  FilaEstadoActivo fila,
) async {
  final camaroneras = cubit.state.config?.camaroneras ?? const <String>[];
  final estado = await mostrarEditarEstadoActivo(context, fila, camaroneras);
  if (estado == null || !context.mounted) return;
  await cubit.guardar(estado);
}
