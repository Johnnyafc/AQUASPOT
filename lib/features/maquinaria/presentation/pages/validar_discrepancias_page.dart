// lib/features/maquinaria/presentation/pages/validar_discrepancias_page.dart
//
// Pantalla "Discrepancias de recepción" del supervisor y el administrador: cada tarjeta
// muestra quién no está de acuerdo, su mensaje y las fotos, y una fila por OT (una por
// activo) con sus botones Validar y Rechazar (la OT se anula y queda lo que registró el
// técnico). Con varias OT pendientes también se puede validar o rechazar todo de una vez.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/discrepancia_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_discrepancias_pendientes_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/resolver_discrepancia_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/validar_discrepancias_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

import '../../../../injection_container.dart' as di;
import '../../../../core/widgets/buscador_bandeja.dart';
import '../../domain/services/busqueda_movimientos_service.dart';

class ValidarDiscrepanciasPage extends StatelessWidget {
  const ValidarDiscrepanciasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.read<AuthBloc>().state;
    if (sesion is! Authenticated) {
      return TemaMaquinaria(
        child: Scaffold(
          appBar: AppBar(title: const Text('Discrepancias de recepción')),
          body: const EstadoVacioMaquinaria(
            icono: Icons.lock_outline,
            titulo: 'Inicia sesión',
            mensaje: 'Inicia sesión para validar discrepancias.',
          ),
        ),
      );
    }
    return BlocProvider(
      create: (_) => ValidarDiscrepanciasCubit(
        listar: di.sl<ListarDiscrepanciasPendientesUseCase>(),
        resolver: di.sl<ResolverDiscrepanciaUseCase>(),
        usuarioNombre: sesion.usuario.nombre,
        rol: sesion.usuario.rol.name,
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
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Discrepancias de recepción'),
          actions: [
            IconButton(
              tooltip: 'Actualizar',
              icon: const Icon(Icons.refresh),
              onPressed: () => context.read<ValidarDiscrepanciasCubit>().cargar(),
            ),
          ],
        ),
        body: BlocListener<ValidarDiscrepanciasCubit, ValidarDiscrepanciasState>(
          listenWhen: (antes, ahora) =>
              antes.resolviendoId != null && ahora.resolviendoId == null && ahora.mensaje.isNotEmpty,
          listener: (context, state) => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: kTicketError,
              content: Text(state.mensaje),
            ),
          ),
          child: BlocBuilder<ValidarDiscrepanciasCubit, ValidarDiscrepanciasState>(
            builder: (context, state) => _Cuerpo(
              state: state,
              cubit: context.read<ValidarDiscrepanciasCubit>(),
            ),
          ),
        ),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.state, required this.cubit});

  final ValidarDiscrepanciasState state;
  final ValidarDiscrepanciasCubit cubit;

  @override
  Widget build(BuildContext context) {
    return switch (state.carga) {
      CargaDiscrepancias.cargando => const Center(child: CircularProgressIndicator()),
      CargaDiscrepancias.error => ErrorMaquinaria(
          titulo: 'No se pudieron cargar',
          mensaje: state.mensaje.isEmpty ? 'No se pudieron cargar las discrepancias.' : state.mensaje,
          onReintentar: () => cubit.cargar(),
        ),
      CargaDiscrepancias.lista => state.pendientes.isEmpty
          ? EstadoVacioMaquinaria(
              icono: Icons.inbox_outlined,
              titulo: 'No hay discrepancias pendientes',
              mensaje: 'Cuando alguien no esté de acuerdo con el estado de un activo, aparecerá aquí.',
              textoBoton: 'Actualizar',
              onBoton: () => cubit.cargar(),
            )
          : BuscadorBandeja<MovimientoMaquinaria>(
            items: state.pendientes,
            textoDe: BusquedaMovimientosService.texto,
            ayuda: BusquedaMovimientosService.ayuda,
            builder: (_, visibles) => LayoutBuilder(
              builder: (context, constraints) => ContenidoCentradoMaquinaria(
                maxWidth: 800,
                child: ListView(
                  padding: rellenoPaginaMaquinaria(constraints.maxWidth),
                  children: [
                    EncabezadoMaquinaria(
                      icono: Icons.report_problem_outlined,
                      titulo: 'Discrepancias pendientes',
                      subtitulo: state.pendientes.length == 1
                          ? 'Hay 1 discrepancia por validar.'
                          : 'Hay ${state.pendientes.length} discrepancias por validar.',
                    ),
                    for (final m in visibles) ...[
                      _Tarjeta(
                        movimiento: m,
                        resolviendo: state.resolviendoId == m.id,
                        deshabilitada: state.resolviendoId != null,
                        onValidar: (ticketId) => cubit.resolver(m, validar: true, ticketId: ticketId),
                        onRechazar: (ticketId) => _rechazar(context, cubit, m, ticketId),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          ),
    };
  }
}

/// Confirma el rechazo (la OT se anula) y pide una nota opcional. [ticketId] null = todas las
/// OT pendientes del movimiento.
Future<void> _rechazar(
  BuildContext context,
  ValidarDiscrepanciasCubit cubit,
  MovimientoMaquinaria m,
  String? ticketId,
) async {
  final nota = TextEditingController();
  final codigos = ticketId ?? (m.discrepancia?.otsPendientes.map((o) => o.ticketId).join(', ') ?? '');
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Rechazar la discrepancia'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            codigos.isEmpty
                ? 'Se rechazará la discrepancia.'
                : 'Se anulará la OT $codigos y quedará lo que registró el técnico.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: nota,
            minLines: 1,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Nota (opcional)'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Rechazar')),
      ],
    ),
  );
  final texto = nota.text;
  if (ok == true) await cubit.resolver(m, validar: false, ticketId: ticketId, nota: texto);
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.movimiento,
    required this.resolviendo,
    required this.deshabilitada,
    required this.onValidar,
    required this.onRechazar,
  });

  final MovimientoMaquinaria movimiento;
  final bool resolviendo;
  final bool deshabilitada;

  /// Reciben el código de la OT; null = todas las pendientes.
  final void Function(String? ticketId) onValidar;
  final void Function(String? ticketId) onRechazar;

  @override
  Widget build(BuildContext context) {
    final m = movimiento;
    final d = m.discrepancia!;
    final pendientes = d.otsPendientes;
    return PanelMaquinaria(
      margen: EdgeInsets.zero,
      acento: kTicketAlerta,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AvatarSuave(color: kTicketAlerta, icono: Icons.report_problem_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.series.isEmpty ? m.codigo : '${m.codigo} · ${d.series}',
                      style: const TextStyle(
                        color: kTicketTextoPrincipal,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      d.ots.isEmpty
                          ? 'Reporta ${d.porNombre} · sin OT (solo accesorios)'
                          : 'Reporta ${d.porNombre} · OT ${d.codigosOt}',
                      style: const TextStyle(color: kTicketTextoSecundario, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(d.observacion),
          if (d.fotosUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final url in d.fotosUrls)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          url,
                          width: 96,
                          height: 96,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox(
                            width: 96,
                            height: 96,
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (d.ots.isEmpty)
            _BotonesDecision(
              claveId: m.id,
              resolviendo: resolviendo,
              deshabilitada: deshabilitada,
              onValidar: () => onValidar(null),
              onRechazar: () => onRechazar(null),
            )
          else ...[
            for (final o in d.ots) ...[
              _FilaOt(
                ot: o,
                resolviendo: resolviendo,
                deshabilitada: deshabilitada,
                onValidar: () => onValidar(o.ticketId),
                onRechazar: () => onRechazar(o.ticketId),
              ),
              const SizedBox(height: 8),
            ],
            if (pendientes.length > 1) ...[
              const Divider(),
              const Text(
                'O decide todas las pendientes a la vez:',
                style: TextStyle(color: kTicketTextoSecundario, fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              _BotonesDecision(
                claveId: '${m.id}_todas',
                textoValidar: 'Validar todas',
                textoRechazar: 'Rechazar todas',
                resolviendo: resolviendo,
                deshabilitada: deshabilitada,
                onValidar: () => onValidar(null),
                onRechazar: () => onRechazar(null),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Una OT de la discrepancia: su activo, su estado y, si sigue pendiente, sus botones.
class _FilaOt extends StatelessWidget {
  const _FilaOt({
    required this.ot,
    required this.resolviendo,
    required this.deshabilitada,
    required this.onValidar,
    required this.onRechazar,
  });

  final OtDiscrepancia ot;
  final bool resolviendo;
  final bool deshabilitada;
  final VoidCallback onValidar;
  final VoidCallback onRechazar;

  @override
  Widget build(BuildContext context) {
    final color = switch (ot.estado) {
      EstadoDiscrepancia.pendiente => kTicketAlerta,
      EstadoDiscrepancia.validada => kTicketExito,
      EstadoDiscrepancia.rechazada => kTicketTextoSecundario,
    };
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${ot.serie} · OT ${ot.ticketId} · ${ot.estado.etiqueta}',
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
          if (ot.nota.isNotEmpty)
            Text('Nota: ${ot.nota}',
                style: const TextStyle(color: kTicketTextoSecundario, fontSize: 12.5)),
          if (ot.estaPendiente) ...[
            const SizedBox(height: 8),
            _BotonesDecision(
              claveId: ot.ticketId,
              resolviendo: resolviendo,
              deshabilitada: deshabilitada,
              onValidar: onValidar,
              onRechazar: onRechazar,
            ),
          ],
        ],
      ),
    );
  }
}

class _BotonesDecision extends StatelessWidget {
  const _BotonesDecision({
    required this.claveId,
    required this.resolviendo,
    required this.deshabilitada,
    required this.onValidar,
    required this.onRechazar,
    this.textoValidar = 'Validar',
    this.textoRechazar = 'Rechazar',
  });

  final String claveId;
  final bool resolviendo;
  final bool deshabilitada;
  final VoidCallback onValidar;
  final VoidCallback onRechazar;
  final String textoValidar;
  final String textoRechazar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: Key('rechazar_$claveId'),
            onPressed: deshabilitada ? null : onRechazar,
            icon: const Icon(Icons.close),
            label: Text(textoRechazar),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton.icon(
            key: Key('validar_$claveId'),
            onPressed: deshabilitada ? null : onValidar,
            icon: resolviendo
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.check),
            label: Text(textoValidar),
          ),
        ),
      ],
    );
  }
}
