// lib/features/maquinaria/presentation/pages/historial_activo_page.dart
//
// Historial de un activo (blueprint 4b, sección 5): sus movimientos de salida y retorno,
// del más reciente al más antiguo. Recibe la serie; el cubit se crea con el caso de uso
// de la inyección de dependencias.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_historial_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_movimientos_activo_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/historial_activo_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/fila_historial_widget.dart';

import '../../../../injection_container.dart' as di;

class HistorialActivoPage extends StatelessWidget {
  const HistorialActivoPage({super.key, required this.serie, this.tipo});

  final String serie;

  /// Tipo del activo (máquina, caracol o contador); sin tipo, el historial mezcla los roles.
  final TipoActivoMaquinaria? tipo;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HistorialActivoCubit(
        listarMovimientos: di.sl<ListarMovimientosActivoUseCase>(),
        serie: serie,
        tipo: tipo,
      )..cargar(),
      child: _HistorialScaffold(serie: serie, tipo: tipo),
    );
  }
}

/// Scaffold con el AppBar fijo; solo el cuerpo se reconstruye con el estado.
class _HistorialScaffold extends StatelessWidget {
  const _HistorialScaffold({required this.serie, this.tipo});

  final String serie;
  final TipoActivoMaquinaria? tipo;

  @override
  Widget build(BuildContext context) {
    final titulo = tipo == null ? 'Historial $serie' : 'Historial $serie · ${etiquetaTipoActivo(tipo!)}';
    return TemaMaquinaria(
      child: Scaffold(
        appBar: AppBar(title: Text(titulo)),
        body: BlocBuilder<HistorialActivoCubit, HistorialActivoState>(
          builder: (context, state) => _CuerpoHistorial(
            state: state,
            serie: serie,
            cubit: context.read<HistorialActivoCubit>(),
          ),
        ),
      ),
    );
  }
}

/// Cuerpo según la carga: indicador, error con reintento o la lista.
class _CuerpoHistorial extends StatelessWidget {
  const _CuerpoHistorial({required this.state, required this.serie, required this.cubit});

  final HistorialActivoState state;
  final String serie;
  final HistorialActivoCubit cubit;

  @override
  Widget build(BuildContext context) {
    return switch (state.carga) {
      Carga.cargando => const Center(child: CircularProgressIndicator()),
      Carga.error => ErrorMaquinaria(
          titulo: 'No se pudo cargar',
          mensaje: state.mensajeError.isEmpty
              ? 'No se pudo cargar el historial.'
              : state.mensajeError,
          onReintentar: () => cubit.cargar(),
        ),
      Carga.lista => state.filas.isEmpty
          ? const EstadoVacioMaquinaria(
              icono: Icons.history,
              titulo: 'Sin movimientos registrados',
              mensaje: 'Las salidas y retornos de este activo aparecerán aquí.',
            )
          : _ListaHistorial(filas: state.filas, serie: serie),
    };
  }
}

/// Encabezado con el total de viajes y la lista de movimientos, del más reciente al más antiguo.
class _ListaHistorial extends StatelessWidget {
  const _ListaHistorial({required this.filas, required this.serie});

  final List<FilaHistorialActivo> filas;
  final String serie;

  @override
  Widget build(BuildContext context) {
    final cantidad = filas.length;
    return LayoutBuilder(
      builder: (context, constraints) => ContenidoCentradoMaquinaria(
        child: ListView.builder(
          padding: rellenoPaginaMaquinaria(constraints.maxWidth),
          itemCount: cantidad + 1,
          itemBuilder: (context, indice) {
            if (indice == 0) {
              return EncabezadoMaquinaria(
                icono: Icons.history,
                titulo: serie,
                subtitulo: cantidad == 1
                    ? '1 movimiento registrado'
                    : '$cantidad movimientos registrados',
              );
            }
            return FilaHistorialWidget(filas[indice - 1]);
          },
        ),
      ),
    );
  }
}
