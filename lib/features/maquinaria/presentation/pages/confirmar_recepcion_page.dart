// lib/features/maquinaria/presentation/pages/confirmar_recepcion_page.dart
//
// Pantalla "Confirmar recepción" (blueprint 1c, sección 3). Toma el usuario de AuthBloc,
// crea el ConfirmarRecepcionCubit con los casos de uso de injection_container y muestra
// las salidas que esperan su confirmación: código, tipo, activos, camaronera, fecha,
// quién reporta y hallazgos. Si una confirmación falla, avisa con un SnackBar.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/confirmar_recepcion_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_recepciones_pendientes_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/reportar_discrepancia_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/hallazgos_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/confirmar_recepcion_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/generar_requerimiento_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/pages/generar_requerimiento_page.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/discrepancia_recepcion_widgets.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

import '../../../../injection_container.dart' as di;
import '../../../../core/widgets/buscador_bandeja.dart';
import '../../domain/services/busqueda_movimientos_service.dart';

class ConfirmarRecepcionPage extends StatelessWidget {
  const ConfirmarRecepcionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.read<AuthBloc>().state;
    if (sesion is! Authenticated) {
      return TemaMaquinaria(
        child: Scaffold(
          appBar: AppBar(title: const Text('Confirmar recepción')),
          body: const EstadoVacioMaquinaria(
            icono: Icons.lock_outline,
            titulo: 'Inicia sesión',
            mensaje: 'Inicia sesión para confirmar recepciones.',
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
      create: (_) => ConfirmarRecepcionCubit(
        listar: di.sl<ListarRecepcionesPendientesUseCase>(),
        confirmar: di.sl<ConfirmarRecepcionUseCase>(),
        usuario: usuario,
        reportarDiscrepancia: di.sl<ReportarDiscrepanciaUseCase>(),
      )..cargar(),
      child: const _RecepcionesScaffold(),
    );
  }
}

/// Scaffold con el AppBar fijo y el botón de actualizar; el cuerpo sigue al estado.
class _RecepcionesScaffold extends StatelessWidget {
  const _RecepcionesScaffold();

  @override
  Widget build(BuildContext context) {
    return TemaMaquinaria(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Confirmar recepción'),
          actions: [
            IconButton(
              tooltip: 'Actualizar',
              icon: const Icon(Icons.refresh),
              onPressed: () => context.read<ConfirmarRecepcionCubit>().cargar(),
            ),
          ],
        ),
        body: BlocListener<ConfirmarRecepcionCubit, ConfirmarRecepcionState>(
          listenWhen: (antes, ahora) =>
              antes.confirmandoId != null &&
              ahora.confirmandoId == null &&
              ahora.mensaje.isNotEmpty,
          listener: (context, state) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                backgroundColor: kTicketError,
                content: Text(state.mensaje),
              ),
            );
          },
          child: BlocBuilder<ConfirmarRecepcionCubit, ConfirmarRecepcionState>(
            builder: (context, state) => _CuerpoRecepciones(
              state: state,
              cubit: context.read<ConfirmarRecepcionCubit>(),
            ),
          ),
        ),
      ),
    );
  }
}

class _CuerpoRecepciones extends StatelessWidget {
  const _CuerpoRecepciones({required this.state, required this.cubit});

  final ConfirmarRecepcionState state;
  final ConfirmarRecepcionCubit cubit;

  @override
  Widget build(BuildContext context) {
    return switch (state.carga) {
      CargaRecepcion.cargando => const Center(child: CircularProgressIndicator()),
      CargaRecepcion.error => ErrorMaquinaria(
          titulo: 'No se pudieron cargar',
          mensaje: state.mensaje.isEmpty
              ? 'No se pudieron cargar las recepciones.'
              : state.mensaje,
          onReintentar: () => cubit.cargar(),
        ),
      CargaRecepcion.lista => state.pendientes.isEmpty
          ? EstadoVacioMaquinaria(
              icono: Icons.inbox_outlined,
              titulo: 'No tienes recepciones pendientes',
              mensaje: 'Cuando alguien te entregue una máquina, aparecerá aquí.',
              textoBoton: 'Actualizar',
              onBoton: () => cubit.cargar(),
            )
          : _ListaPendientes(state: state, cubit: cubit),
    };
  }
}

/// Ancho desde el que las tarjetas se acomodan en dos columnas.
const double _anchoDosColumnas = 760;
const double _espacio = 12;

class _ListaPendientes extends StatelessWidget {
  const _ListaPendientes({required this.state, required this.cubit});

  final ConfirmarRecepcionState state;
  final ConfirmarRecepcionCubit cubit;

  @override
  Widget build(BuildContext context) {
    final enCurso = state.confirmandoId != null;
    final cantidad = state.pendientes.length;
    return BuscadorBandeja<MovimientoMaquinaria>(
      items: state.pendientes,
      textoDe: BusquedaMovimientosService.texto,
      ayuda: BusquedaMovimientosService.ayuda,
      builder: (_, visibles) => LayoutBuilder(
      builder: (context, constraints) {
        final relleno = rellenoPaginaMaquinaria(constraints.maxWidth);
        final disponible = constraints.maxWidth - relleno.horizontal;
        final dosColumnas = disponible >= _anchoDosColumnas;
        final ancho = dosColumnas ? (disponible - _espacio) / 2 : disponible;
        return ContenidoCentradoMaquinaria(
          maxWidth: 1000,
          child: ListView(
            padding: relleno,
            children: [
              EncabezadoMaquinaria(
                icono: Icons.task_alt,
                titulo: 'Recepciones pendientes',
                subtitulo: cubit.veTodas
                    ? (cantidad == 1
                        ? 'Hay 1 movimiento por confirmar.'
                        : 'Hay $cantidad movimientos por confirmar.')
                    : (cantidad == 1
                        ? 'Tienes 1 movimiento por confirmar.'
                        : 'Tienes $cantidad movimientos por confirmar.'),
              ),
              Wrap(
                spacing: _espacio,
                runSpacing: _espacio,
                children: [
                  for (final movimiento in visibles)
                    SizedBox(
                      width: ancho,
                      child: _TarjetaRecepcion(
                        movimiento: movimiento,
                        confirmando: state.confirmandoId == movimiento.id,
                        deshabilitada: enCurso,
                        mostrarDesignado: cubit.veTodas,
                        puedeConfirmar: cubit.puedeConfirmar(movimiento),
                        esperaValidacion: cubit.esperaValidacion(movimiento),
                        puedeDiscrepar: cubit.puedeReportarDiscrepancia(movimiento),
                        onConfirmar: () => cubit.confirmar(movimiento.id),
                        onDiscrepancia: () => _reportarDiscrepancia(context, cubit, movimiento),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    ),
    );
  }
}

/// Pide los datos de la discrepancia y la reporta; avisa si falla.
Future<void> _reportarDiscrepancia(
  BuildContext context,
  ConfirmarRecepcionCubit cubit,
  MovimientoMaquinaria m,
) async {
  final datos = await mostrarDialogoDiscrepancia(context, m);
  if (datos == null || !context.mounted) return;
  final error = await cubit.reportarDiscrepancia(
    m,
    itemIds: datos.itemIds,
    observacion: datos.observacion,
    fotos: datos.fotos,
  );
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: error == null ? kTicketExito : kTicketError,
      content: Text(error ?? 'Discrepancia reportada: se crearon las OT y se avisó al supervisor.'),
    ),
  );
}

/// Una salida pendiente de confirmar. Mientras se confirma otra, su botón está apagado.
class _TarjetaRecepcion extends StatelessWidget {
  const _TarjetaRecepcion({
    required this.movimiento,
    required this.confirmando,
    required this.deshabilitada,
    required this.onConfirmar,
    this.mostrarDesignado = false,
    this.puedeConfirmar = true,
    this.esperaValidacion = false,
    this.puedeDiscrepar = false,
    this.onDiscrepancia,
  });

  final MovimientoMaquinaria movimiento;
  final bool confirmando;
  final bool deshabilitada;
  final VoidCallback onConfirmar;

  /// Admin y supervisor ven a quién está asignada la recepción.
  final bool mostrarDesignado;

  /// false para el supervisor: ve la tarjeta pero no confirma.
  final bool puedeConfirmar;

  /// Hay una discrepancia pendiente: no se puede confirmar hasta que el supervisor decida.
  final bool esperaValidacion;

  /// Muestra el botón "No estoy de acuerdo con el estado".
  final bool puedeDiscrepar;
  final VoidCallback? onDiscrepancia;

  @override
  Widget build(BuildContext context) {
    final m = movimiento;
    final activos = [
      if (m.activos.tieneMaquina) 'Máquina ${m.activos.serieMaquina}',
      if (m.activos.tieneCaracol) 'Caracol ${m.activos.serieCaracol}',
      if (m.activos.tieneContador) 'Contador ${m.activos.serieContador}',
    ];
    final hallazgos = m.resumen.hallazgos;
    final esRetorno = m.tipo == TipoMovimiento.retorno;
    return PanelMaquinaria(
      margen: EdgeInsets.zero,
      acento: hallazgos == 0 ? kTicketExito : kTicketAlerta,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarSuave(
                color: kTicketAcento,
                icono: esRetorno
                    ? Icons.assignment_return_outlined
                    : Icons.local_shipping_outlined,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.codigo,
                      style: const TextStyle(
                        color: kTicketTextoPrincipal,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      _formatoFechaHora(m.fecha),
                      style: const TextStyle(color: kTicketTextoSecundario, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              InsigniaSuave(color: kTicketAcento, texto: m.tipo.etiqueta, tamanoTexto: 12),
            ],
          ),
          const SizedBox(height: 12),
          if (activos.isEmpty)
            const Text('Sin activos', style: TextStyle(color: kTicketTextoSecundario))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final activo in activos) _ChipActivo(texto: activo)],
            ),
          const SizedBox(height: 12),
          _Dato(
            icono: Icons.place_outlined,
            etiqueta: 'Camaronera',
            valor: m.camaronera.isEmpty ? 'Sin camaronera' : m.camaronera,
          ),
          _Dato(icono: Icons.person_outline, etiqueta: 'Quién reporta', valor: m.reporta.nombre),
          if (mostrarDesignado)
            _Dato(icono: Icons.how_to_reg_outlined, etiqueta: 'Asignada a', valor: m.recibe.nombre),
          _Dato(
            icono: Icons.fact_check_outlined,
            etiqueta: 'Hallazgos',
            valor: hallazgos == 0
                ? 'Sin hallazgos'
                : '$hallazgos (malos ${m.resumen.malos}, no operativos ${m.resumen.noOperativos})',
            color: hallazgos == 0 ? kTicketExito : kTicketAlerta,
          ),
          const SizedBox(height: 12),
          if (HallazgosService.agruparPorActivo(m).isNotEmpty) ...[
            SizedBox(width: double.infinity, child: _AccionRequerimiento(movimiento: m)),
            const SizedBox(height: 8),
          ],
          if (m.discrepancia != null) ...[
            AvisoDiscrepancia(m.discrepancia!),
            const SizedBox(height: 8),
          ],
          if (puedeDiscrepar) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: Key('discrepancia_${m.id}'),
                onPressed: deshabilitada ? null : onDiscrepancia,
                icon: const Icon(Icons.report_problem_outlined),
                label: const Text('No estoy de acuerdo con el estado'),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (esperaValidacion)
            const Text(
              'Esperando que el supervisor valide la discrepancia.',
              style: TextStyle(color: kTicketTextoSecundario, fontSize: 12.5),
            )
          else if (!puedeConfirmar)
            const Text(
              'Solo el designado o un administrador puede confirmar esta recepción.',
              style: TextStyle(color: kTicketTextoSecundario, fontSize: 12.5),
            )
          else
            SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: deshabilitada ? null : onConfirmar,
              icon: confirmando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.task_alt),
              label: const Text('Confirmar recepción'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Activo del movimiento en una píldora neutra.
class _ChipActivo extends StatelessWidget {
  const _ChipActivo({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: kMaqFondo,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kMaqBorde),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          color: kTicketTextoPrincipal,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Botón "Generar requerimiento" de una salida con hallazgos; si sus
/// requerimientos ya cubren todo, muestra "Requerimiento generado". Al volver de
/// la pantalla de generación recarga la lista.
class _AccionRequerimiento extends StatelessWidget {
  const _AccionRequerimiento({required this.movimiento});

  final MovimientoMaquinaria movimiento;

  @override
  Widget build(BuildContext context) {
    if (requerimientosCubrenHallazgos(movimiento)) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: InsigniaSuave(
          color: kTicketExito,
          icono: Icons.check_circle_outline,
          texto: 'Requerimiento generado',
          tamanoTexto: 12,
        ),
      );
    }
    return OutlinedButton.icon(
      key: Key('generar_req_${movimiento.id}'),
      onPressed: () => _abrirGeneracion(context),
      icon: const Icon(Icons.build_outlined),
      label: const Text('Generar requerimiento'),
    );
  }

  Future<void> _abrirGeneracion(BuildContext context) async {
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => GenerarRequerimientoPage(movimiento: movimiento),
    ));
    if (!context.mounted) return;
    context.read<ConfirmarRecepcionCubit>().cargar();
  }
}

/// Una línea de la tarjeta: ícono, etiqueta en gris y valor.
class _Dato extends StatelessWidget {
  const _Dato({
    required this.icono,
    required this.etiqueta,
    required this.valor,
    this.color = kTicketTextoPrincipal,
  });

  final IconData icono;
  final String etiqueta;
  final String valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 18, color: kTicketIcono),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$etiqueta  ',
                    style: const TextStyle(color: kTicketTextoSecundario),
                  ),
                  TextSpan(
                    text: valor,
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatoFechaHora(DateTime fecha) =>
    '${_dosDigitos(fecha.day)}/${_dosDigitos(fecha.month)}/${fecha.year} '
    '${_dosDigitos(fecha.hour)}:${_dosDigitos(fecha.minute)}';

String _dosDigitos(int numero) => numero.toString().padLeft(2, '0');
