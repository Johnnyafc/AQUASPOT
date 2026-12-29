// lib/features/maquinaria/presentation/pages/accesorios_faltantes_page.dart
//
// Pantalla "Discrepancias de accesorios" de Logística (y el administrador): retornos donde
// volvieron menos accesorios de los que salieron. Dos pestañas (pendientes y revisados);
// al tocar una tarjeta se abre el detalle con quién entregó, los datos de la máquina y
// cuántos salieron y cuántos entraron de cada accesorio. Logística marca como revisado.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/accesorios_faltantes_usecases.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/accesorios_faltantes_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

import '../../../../injection_container.dart' as di;
import '../../../../core/widgets/buscador_bandeja.dart';
import '../../domain/services/busqueda_movimientos_service.dart';

class AccesoriosFaltantesPage extends StatelessWidget {
  const AccesoriosFaltantesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.read<AuthBloc>().state;
    if (sesion is! Authenticated) {
      return TemaMaquinaria(
        child: Scaffold(
          appBar: AppBar(title: const Text('Discrepancias de accesorios')),
          body: const EstadoVacioMaquinaria(
            icono: Icons.lock_outline,
            titulo: 'Inicia sesión',
            mensaje: 'Inicia sesión para ver las discrepancias de accesorios.',
          ),
        ),
      );
    }
    return BlocProvider(
      create: (_) => AccesoriosFaltantesCubit(
        listar: di.sl<ListarAccesoriosFaltantesUseCase>(),
        marcar: di.sl<MarcarAccesoriosRevisadosUseCase>(),
        usuario: PersonaMovimiento(
          uid: sesion.usuario.uid,
          nombre: sesion.usuario.nombre,
          rol: sesion.usuario.rol.name,
        ),
      )..cargar(),
      child: const _Scaffold(),
    );
  }
}

class _Scaffold extends StatelessWidget {
  const _Scaffold();

  @override
  Widget build(BuildContext context) {
    return TemaMaquinaria(
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Discrepancias de accesorios'),
            actions: [
              IconButton(
                tooltip: 'Actualizar',
                icon: const Icon(Icons.refresh),
                onPressed: () => context.read<AccesoriosFaltantesCubit>().cargar(),
              ),
            ],
            bottom: const TabBar(
              tabs: [Tab(text: 'Pendientes'), Tab(text: 'Revisados')],
            ),
          ),
          body: BlocConsumer<AccesoriosFaltantesCubit, AccesoriosFaltantesState>(
            listenWhen: (antes, ahora) => antes.mensaje != ahora.mensaje && ahora.mensaje.isNotEmpty,
            listener: (context, state) => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                backgroundColor: kTicketError,
                content: Text(state.mensaje),
              ),
            ),
            builder: (context, state) => switch (state.carga) {
              CargaAccesoriosFaltantes.cargando => const Center(child: CircularProgressIndicator()),
              CargaAccesoriosFaltantes.error => ErrorMaquinaria(
                  titulo: 'No se pudieron cargar',
                  mensaje: state.mensaje.isEmpty
                      ? 'No se pudieron cargar las discrepancias de accesorios.'
                      : state.mensaje,
                  onReintentar: () => context.read<AccesoriosFaltantesCubit>().cargar(),
                ),
              CargaAccesoriosFaltantes.lista => TabBarView(
                  children: [
                    _Lista(movimientos: state.pendientes, pendientes: true),
                    _Lista(movimientos: state.revisados, pendientes: false),
                  ],
                ),
            },
          ),
        ),
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.movimientos, required this.pendientes});

  final List<MovimientoMaquinaria> movimientos;
  final bool pendientes;

  @override
  Widget build(BuildContext context) {
    if (movimientos.isEmpty) {
      return EstadoVacioMaquinaria(
        icono: Icons.inventory_2_outlined,
        titulo: pendientes ? 'No hay discrepancias pendientes' : 'Todavía no hay revisados',
        mensaje: pendientes
            ? 'Cuando un retorno vuelva con menos accesorios de los que salieron, aparecerá aquí.'
            : 'Los retornos que marques como revisados aparecerán aquí.',
      );
    }
    final cubit = context.read<AccesoriosFaltantesCubit>();
    return BuscadorBandeja<MovimientoMaquinaria>(
      items: movimientos,
      textoDe: BusquedaMovimientosService.texto,
      ayuda: BusquedaMovimientosService.ayuda,
      builder: (_, visibles) => LayoutBuilder(
      builder: (context, constraints) => ContenidoCentradoMaquinaria(
        maxWidth: 800,
        child: ListView(
          padding: rellenoPaginaMaquinaria(constraints.maxWidth),
          children: [
            for (final m in visibles)
              _Tarjeta(
                movimiento: m,
                onTap: () => mostrarDetalleAccesorios(context, cubit, m),
              ),
          ],
        ),
      ),
    ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.movimiento, required this.onTap});

  final MovimientoMaquinaria movimiento;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = movimiento;
    final revisado = m.revisionAccesorios != null;
    final piezas = m.accesoriosFaltantes.fold<int>(0, (n, f) => n + f.faltan);
    return PanelMaquinaria(
      acento: revisado ? kTicketAcento : kTicketAlerta,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${m.codigo} · ${_seriePrincipal(m)}',
            style: const TextStyle(
              color: kTicketTextoPrincipal,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          DatoIconoMaquinaria(icono: Icons.place_outlined, texto: m.camaronera),
          const SizedBox(height: 4),
          DatoIconoMaquinaria(icono: Icons.person_outline, texto: 'Entregó: ${m.reporta.nombre}'),
          const SizedBox(height: 4),
          DatoIconoMaquinaria(icono: Icons.event_outlined, texto: formatearFechaAccesorios(m.fecha)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              PildoraMaquinaria(
                color: kTicketAlerta,
                icono: Icons.inventory_2_outlined,
                texto:
                    '${m.accesoriosFaltantes.length} ${m.accesoriosFaltantes.length == 1 ? 'accesorio' : 'accesorios'} · faltan $piezas',
              ),
              if (revisado)
                PildoraMaquinaria(
                  color: kTicketAcento,
                  icono: Icons.check_circle_outline,
                  texto: 'Revisado por ${m.revisionAccesorios!.porNombre}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String _seriePrincipal(MovimientoMaquinaria m) =>
    m.activos.serieMaquina ?? m.activos.serieCaracol ?? m.activos.serieContador ?? '—';

/// dd/MM/aaaa HH:mm (sin depender de intl).
String formatearFechaAccesorios(DateTime f) {
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(f.day)}/${dos(f.month)}/${f.year} ${dos(f.hour)}:${dos(f.minute)}';
}

/// Ventana con el detalle del retorno: quién entregó y recibió, los datos de la máquina y
/// la tabla de accesorios (salieron, entraron, faltan). Con el botón de revisado si falta.
Future<void> mostrarDetalleAccesorios(
  BuildContext context,
  AccesoriosFaltantesCubit cubit,
  MovimientoMaquinaria m,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => BlocProvider.value(
      value: cubit,
      child: TemaMaquinaria(child: DetalleAccesoriosDialog(movimiento: m)),
    ),
  );
}

class DetalleAccesoriosDialog extends StatelessWidget {
  const DetalleAccesoriosDialog({super.key, required this.movimiento});

  final MovimientoMaquinaria movimiento;

  @override
  Widget build(BuildContext context) {
    final m = movimiento;
    final revision = m.revisionAccesorios;
    return AlertDialog(
      title: Text('Retorno ${m.codigo}'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TituloSeccionMaquinaria('Entrega', icono: Icons.person_outline),
              _Fila('Operador que entregó', m.reporta.nombre),
              _Fila('Recibió', m.recibe.nombre),
              _Fila('Fecha', formatearFechaAccesorios(m.fecha)),
              const TituloSeccionMaquinaria('Equipo', icono: Icons.precision_manufacturing_outlined),
              _Fila('Camaronera', m.camaronera),
              if (m.activos.tieneMaquina) _Fila('Máquina', m.activos.serieMaquina!),
              if (m.activos.tieneCaracol) _Fila('Caracol', m.activos.serieCaracol!),
              if (m.activos.tieneContador) _Fila('Contador', m.activos.serieContador!),
              if (m.horometro != null) _Fila('Horómetro', '${m.horometro}'),
              const TituloSeccionMaquinaria('Accesorios', icono: Icons.inventory_2_outlined),
              Table(
                columnWidths: const {
                  0: FlexColumnWidth(3),
                  1: FlexColumnWidth(1),
                  2: FlexColumnWidth(1),
                  3: FlexColumnWidth(1),
                },
                children: [
                  const TableRow(children: [
                    _Celda('Accesorio', negrita: true),
                    _Celda('Salieron', negrita: true),
                    _Celda('Entraron', negrita: true),
                    _Celda('Faltan', negrita: true),
                  ]),
                  for (final f in m.accesoriosFaltantes)
                    TableRow(children: [
                      _Celda(f.nombre),
                      _Celda('${f.salieron}'),
                      _Celda('${f.vuelven}'),
                      _Celda('${f.faltan}', color: kTicketError, negrita: true),
                    ]),
                ],
              ),
              if (revision != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Revisado por ${revision.porNombre} el ${formatearFechaAccesorios(revision.fecha)}.',
                  style: const TextStyle(color: kTicketTextoSecundario),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
        if (revision == null)
          BlocBuilder<AccesoriosFaltantesCubit, AccesoriosFaltantesState>(
            builder: (context, state) => FilledButton.icon(
              key: const Key('marcar_revisado'),
              onPressed: state.marcandoId != null
                  ? null
                  : () async {
                      // Éxito o no (p. ej. otra persona ya lo marcó), la ventana se cierra: la
                      // lista se refresca y el aviso del error sale en la pantalla.
                      await context.read<AccesoriosFaltantesCubit>().marcarRevisado(m);
                      if (context.mounted) Navigator.of(context).pop();
                    },
              icon: const Icon(Icons.check),
              label: const Text('Marcar como revisado'),
            ),
          ),
      ],
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila(this.titulo, this.valor);

  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              child: Text(titulo, style: const TextStyle(color: kTicketTextoSecundario)),
            ),
            Expanded(
              child: Text(
                valor,
                style: const TextStyle(
                  color: kTicketTextoPrincipal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
}

class _Celda extends StatelessWidget {
  const _Celda(this.texto, {this.negrita = false, this.color = kTicketTextoPrincipal});

  final String texto;
  final bool negrita;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          texto,
          style: TextStyle(
            color: color,
            fontWeight: negrita ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      );
}
