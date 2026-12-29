// lib/features/maquinaria/presentation/pages/estado_maquinaria_page.dart
//
// Pantalla "Estado de maquinaria" (blueprint 4b, sección 5). Muestra el resumen, los
// filtros y una tarjeta por activo; tocar una tarjeta abre su historial. Sin
// parámetros: el cubit se crea con los casos de uso de la inyección de dependencias.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/grupo_estado_activos.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/resumen_estado_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/cambiar_disponibilidad_activo_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/estado_maquinaria_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/pages/historial_activo_page.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/cambiar_disponibilidad_dialog.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/resumen_estado_widget.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/tarjeta_activo_estado_widget.dart';

import '../../../../injection_container.dart' as di;

class EstadoMaquinariaPage extends StatelessWidget {
  const EstadoMaquinariaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.read<AuthBloc>().state;
    final usuario = sesion is Authenticated
        ? PersonaMovimiento(
            uid: sesion.usuario.uid,
            nombre: sesion.usuario.nombre,
            rol: sesion.usuario.rol.name,
          )
        : null;
    return BlocProvider(
      create: (_) => EstadoMaquinariaCubit(
        obtenerConfiguracion: di.sl<ObtenerConfiguracionMaquinariaUseCase>(),
        listarEstados: di.sl<ListarEstadosActivosUseCase>(),
        ahora: DateTime.now,
        cambiarDisponibilidadUseCase: di.sl<CambiarDisponibilidadActivoUseCase>(),
        usuario: usuario,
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
        appBar: AppBar(
          title: const Text('Estado de maquinaria'),
          actions: [
            IconButton(
              tooltip: 'Actualizar',
              icon: const Icon(Icons.refresh),
              onPressed: () => context.read<EstadoMaquinariaCubit>().cargar(),
            ),
          ],
        ),
        body: BlocBuilder<EstadoMaquinariaCubit, EstadoMaquinariaState>(
          builder: (context, state) => _CuerpoEstado(
            state: state,
            cubit: context.read<EstadoMaquinariaCubit>(),
          ),
        ),
      ),
    );
  }
}

/// Cuerpo según la carga: indicador, error con reintento o la lista.
class _CuerpoEstado extends StatelessWidget {
  const _CuerpoEstado({required this.state, required this.cubit});

  final EstadoMaquinariaState state;
  final EstadoMaquinariaCubit cubit;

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
      Carga.lista => _ListaEstado(state: state, cubit: cubit),
    };
  }
}

/// Resumen, filtros y tarjetas de los activos que pasan los filtros.
class _ListaEstado extends StatelessWidget {
  const _ListaEstado({required this.state, required this.cubit});

  final EstadoMaquinariaState state;
  final EstadoMaquinariaCubit cubit;

  @override
  Widget build(BuildContext context) {
    final filtradas = state.filasFiltradas;
    return LayoutBuilder(
      builder: (context, constraints) => ContenidoCentradoMaquinaria(
        maxWidth: 1000,
        child: ListView(
          padding: rellenoPaginaMaquinaria(constraints.maxWidth),
          children: [
            const EncabezadoMaquinaria(
              icono: Icons.precision_manufacturing_outlined,
              titulo: 'Dónde está cada activo',
              subtitulo: 'Máquinas, caracoles y contadores, con su ubicación y último movimiento.',
            ),
            ResumenEstadoWidget(state.resumen, porCategoria: state.conteoCategorias),
            const SizedBox(height: 16),
            _FiltrosEstado(state: state, cubit: cubit),
            if (filtradas.isEmpty)
              const _SinResultados()
            else
              _Grupos(grupos: state.grupos, cubit: cubit),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// Una sección por categoría (máquinas de alquiler, caracoles de alquiler, caracoles de
/// préstamo y contadores) con una tarjeta por activo; en pantallas anchas, dos columnas.
class _Grupos extends StatelessWidget {
  const _Grupos({required this.grupos, required this.cubit});

  final List<GrupoEstadoActivos> grupos;
  final EstadoMaquinariaCubit cubit;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dosColumnas = constraints.maxWidth >= 640;
        final ancho = dosColumnas ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final grupo in grupos) ...[
              TituloSeccionMaquinaria(
                '${grupo.categoria.etiqueta} · ${grupo.filas.length}',
                icono: iconoTipoActivo(grupo.filas.first.tipo),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final fila in grupo.filas)
                    SizedBox(
                      width: ancho,
                      child: TarjetaActivoEstadoWidget(
                        fila,
                        cubit.dias(fila),
                        () => _abrirHistorial(context, fila.serie, fila.tipo),
                        onDisponibilidad: cubit.puedeCambiarDisponibilidad
                            ? () => _cambiarDisponibilidad(context, cubit, fila)
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

/// Pide el cambio al supervisor / administrador y lo guarda; avisa si falla.
Future<void> _cambiarDisponibilidad(
  BuildContext context,
  EstadoMaquinariaCubit cubit,
  FilaEstadoActivo fila,
) async {
  final cambio = await mostrarCambiarDisponibilidad(context, fila);
  if (cambio == null || !context.mounted) return;
  final error = await cubit.cambiarDisponibilidad(
    fila,
    disponible: cambio.disponible,
    motivo: cambio.motivo,
  );
  if (error != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }
}

/// Buscador, chips de ubicación, selector de tipo y "Limpiar filtros" si hay alguno.
class _FiltrosEstado extends StatelessWidget {
  const _FiltrosEstado({required this.state, required this.cubit});

  final EstadoMaquinariaState state;
  final EstadoMaquinariaCubit cubit;

  @override
  Widget build(BuildContext context) {
    final hayFiltros = state.tipo != null ||
        state.ubicacion != UbicacionFiltro.todas ||
        state.texto.trim().isNotEmpty;
    return PanelMaquinaria(
      margen: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BuscadorActivos(texto: state.texto, onCambio: cubit.cambiarTexto),
          const SizedBox(height: 14),
          const Text(
            'Ubicación',
            style: TextStyle(color: kTicketTextoSecundario, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final ubicacion in UbicacionFiltro.values)
                ChoiceChip(
                  label: Text(ubicacion.etiqueta),
                  selected: state.ubicacion == ubicacion,
                  onSelected: (_) => cubit.cambiarUbicacion(ubicacion),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Tipo',
            style: TextStyle(color: kTicketTextoSecundario, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          _SelectorTipo(tipo: state.tipo, onCambio: cubit.cambiarTipo),
          if (hayFiltros) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: cubit.limpiarFiltros,
                icon: const Icon(Icons.clear),
                label: const Text('Limpiar filtros'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Campo de búsqueda con su propio controlador; se vacía cuando se quitan los filtros.
class _BuscadorActivos extends StatefulWidget {
  const _BuscadorActivos({required this.texto, required this.onCambio});

  final String texto;
  final ValueChanged<String> onCambio;

  @override
  State<_BuscadorActivos> createState() => _BuscadorActivosState();
}

class _BuscadorActivosState extends State<_BuscadorActivos> {
  final TextEditingController _controlador = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controlador.text = widget.texto;
  }

  @override
  void didUpdateWidget(covariant _BuscadorActivos oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Solo se vacía cuando los filtros se quitan desde fuera; al escribir no se toca el texto.
    if (widget.texto.isEmpty && _controlador.text.isNotEmpty) {
      _controlador.clear();
    }
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controlador,
      onChanged: widget.onCambio,
      decoration: const InputDecoration(
        labelText: 'Buscar',
        prefixIcon: Icon(Icons.search),
        hintText: 'Serie o camaronera',
      ),
    );
  }
}

/// Selector del tipo de activo; la primera opción es 'Todos' (null).
class _SelectorTipo extends StatelessWidget {
  const _SelectorTipo({required this.tipo, required this.onCambio});

  final TipoActivoMaquinaria? tipo;
  final ValueChanged<TipoActivoMaquinaria?> onCambio;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          label: const Text('Todos'),
          selected: tipo == null,
          onSelected: (_) => onCambio(null),
        ),
        for (final opcion in TipoActivoMaquinaria.values)
          ChoiceChip(
            avatar: Icon(iconoTipoActivo(opcion), size: 18),
            label: Text(_etiquetaTipo(opcion)),
            selected: tipo == opcion,
            onSelected: (_) => onCambio(opcion),
          ),
      ],
    );
  }
}

/// Estado vacío cuando ningún activo pasa los filtros.
class _SinResultados extends StatelessWidget {
  const _SinResultados();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: EstadoVacioMaquinaria(
        icono: Icons.search_off,
        titulo: 'No hay activos con esos filtros',
        mensaje: 'Prueba con otra ubicación, otro tipo o limpia la búsqueda.',
      ),
    );
  }
}

/// Abre el historial del activo.
void _abrirHistorial(BuildContext context, String serie, TipoActivoMaquinaria tipo) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => HistorialActivoPage(serie: serie, tipo: tipo)),
  );
}

/// Etiqueta del tipo de activo para el selector.
String _etiquetaTipo(TipoActivoMaquinaria tipo) => switch (tipo) {
      TipoActivoMaquinaria.maquina => 'Máquina',
      TipoActivoMaquinaria.caracol => 'Caracol',
      TipoActivoMaquinaria.contador => 'Contador',
    };
