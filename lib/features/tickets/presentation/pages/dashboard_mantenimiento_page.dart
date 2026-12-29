// lib/features/tickets/presentation/pages/dashboard_mantenimiento_page.dart
//
// 🛠️ Dashboard de Mantenimiento interno. Nunca muestra cliente, contacto ni
// proyecto (regla 12). Los números salen de DashboardMantenimientoService.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/mantenimiento_interno_entity.dart';
import '../../domain/entities/ticket_entity.dart';
import '../bloc/dashboard_mantenimiento_cubit.dart';
import '../widgets/dashboard_comun_widgets.dart';
import 'detalle_ticket_page.dart';

class DashboardMantenimientoPage extends StatelessWidget {
  final List<TicketEntity> tickets;
  final PreferredSizeWidget? selector;

  const DashboardMantenimientoPage({super.key, required this.tickets, this.selector});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DashboardMantenimientoCubit(tickets),
      child: BlocBuilder<DashboardMantenimientoCubit, DashboardMantenimientoState>(builder: _contenido),
    );
  }

  Widget _contenido(BuildContext context, DashboardMantenimientoState estado) {
    final cubit = context.read<DashboardMantenimientoCubit>();
    final d = estado.datos;
    final sinSerie = d.correctivasSinSerie;
    // Lo que el filtro ya dice no se repite: con una máquina elegida sobran
    // la comparación, el detalle por máquina y su columna; con un tipo, el tipo.
    final unaMaquina = estado.maquina != null;
    final verTipo = estado.tipo == null;
    final horas = unaMaquina ? d.maquinas.firstOrNull?.horasHombre : null;
    return PaginaDash(
      titulo: 'Mantenimiento interno',
      selector: selector,
      filtros: [
        FiltroDash<TipoActivoMantenimiento?>(
          etiqueta: 'Tipo de máquina',
          valor: estado.tipo,
          opciones: [(null, 'Todas'), for (final t in TipoActivoMantenimiento.values) (t, t.etiqueta)],
          onElegir: cubit.elegirTipo,
        ),
        FiltroDash<String?>(
          etiqueta: 'Máquina (serie o placa)',
          valor: estado.maquina,
          opciones: [
            (null, 'Todas'),
            for (final m in estado.maquinas) (m.clave, estado.tipo == null ? '${m.serie} · ${m.tipo}' : m.serie),
          ],
          onElegir: cubit.elegirMaquina,
        ),
        FiltroPeriodoDash(valor: estado.periodo, onElegir: cubit.elegirPeriodo),
      ],
      indicadores: [
        IndicadorDash(
          titulo: 'Tiempo medio de reparación',
          valor: FormatoDash.dias(d.diasReparacion),
          unidad: 'días',
          nota: d.reparacionesMedidas == 0
              ? 'Sin correctivas terminadas'
              : 'De crear a finalizar, ${d.reparacionesMedidas} ${d.reparacionesMedidas == 1 ? 'correctiva terminada' : 'correctivas terminadas'}',
        ),
        IndicadorDash(
          titulo: 'Tiempo medio entre fallas',
          valor: FormatoDash.dias(d.diasEntreFallas),
          unidad: 'días',
          nota: d.intervalosMedidos == 0
              ? 'Hacen falta 2 correctivas de ${unaMaquina ? 'esta' : 'la misma'} máquina'
              : 'Entre correctivas seguidas de ${unaMaquina ? 'esta' : 'la misma'} máquina',
        ),
        IndicadorDash(titulo: 'Órdenes abiertas', valor: '${d.abiertas.length}', nota: 'de ${d.total} creadas'),
        IndicadorDash(
          titulo: 'Correctivas',
          valor: FormatoDash.porcentaje(d.porcentajeCorrectivas),
          nota: '${d.correctivas} correctivas, ${d.preventivas} preventivas'
              '${horas == null ? '' : '. ${FormatoDash.cantidad(horas)} horas hombre evaluadas'}',
        ),
      ],
      tarjetas: [
        if (!unaMaquina)
          TarjetaDash(
            titulo: '¿Qué máquina falla más?',
            nota: 'Correctivas por máquina.'
                '${sinSerie == 0 ? '' : ' $sinSerie ${sinSerie == 1 ? 'correctiva no tiene' : 'correctivas no tienen'} serie ni placa y no ${sinSerie == 1 ? 'sale' : 'salen'} aquí.'}',
            child: d.queFallan.isEmpty
                ? null
                : BarrasDash([
                    for (final m in d.queFallan.take(8))
                      BarraDash(m.serie!, m.correctivas.toDouble(), '${m.correctivas}', detalle: verTipo ? m.tipo : null),
                  ]),
          ),
        TarjetaDash(
          titulo: '¿Qué trabajo se repite?',
          nota: 'En cuántas correctivas se hizo cada actividad: candidatas a prevenir.',
          child: d.actividades.isEmpty
              ? null
              : BarrasDash([
                  for (final a in d.actividades.take(6))
                    BarraDash(a.nombre, a.veces.toDouble(), a.veces == 1 ? '1 vez' : '${a.veces} veces'),
                ]),
        ),
        TarjetaDash(
          titulo: '¿Dónde se demora?',
          nota: 'Promedio de días por etapa en órdenes terminadas. Cada etapa cuenta solo las que pasaron por ahí.',
          child: barrasPorEtapa(d.etapas),
        ),
        TarjetaDash(
          titulo: '¿Qué repuestos tener siempre?',
          nota: 'Unidades despachadas (si aún no se despacha, las solicitadas) y en cuántas órdenes faltaba stock '
              'o lo tuvo que recibir Compras.',
          child: d.repuestos.isEmpty
              ? null
              : TablaDash(
                  columnas: const [
                    ColumnaDash('Repuesto', flex: 5, izquierda: true),
                    ColumnaDash('Usados'),
                    ColumnaDash('Veces que faltó', flex: 3),
                  ],
                  filas: [
                    for (final r in d.repuestos.take(7))
                      FilaDash([r.nombre, FormatoDash.cantidad(r.usados), '${r.vecesQueFalto}']),
                  ],
                ),
        ),
        TarjetaDash(
          titulo: '¿Prevenimos o apagamos incendios?',
          nota: 'Órdenes según el mes en que se crearon.',
          ancha: true,
          child: d.porMes.isEmpty
              ? null
              : BarrasPorMesDash(meses: d.porMes, primero: 'Correctivas', segundo: 'Preventivas'),
        ),
        if (!unaMaquina)
          TarjetaDash(
            titulo: 'Detalle por máquina',
            nota: 'Horas hombre: las ingresadas en la evaluación. Reparación y entre fallas: solo correctivas.',
            ancha: true,
            child: d.maquinas.isEmpty
                ? null
                : TablaDash(
                    fichas: true,
                    columnas: [
                      const ColumnaDash('Máquina', flex: 3, izquierda: true),
                      if (verTipo) const ColumnaDash('Tipo', flex: 3, izquierda: true),
                      const ColumnaDash('Correctivas'),
                      const ColumnaDash('Preventivas'),
                      const ColumnaDash('Horas hombre'),
                      const ColumnaDash('Reparación (días)'),
                      const ColumnaDash('Entre fallas (días)'),
                    ],
                    filas: [
                      for (final m in d.maquinas)
                        FilaDash([
                          m.serie ?? 'Sin serie',
                          if (verTipo) m.tipo,
                          '${m.correctivas}',
                          '${m.preventivas}',
                          FormatoDash.cantidad(m.horasHombre),
                          FormatoDash.dias(m.diasReparacion),
                          FormatoDash.dias(m.diasEntreFallas),
                        ]),
                    ],
                  ),
          ),
        if (!unaMaquina || d.abiertas.isNotEmpty)
          TarjetaDash(
            titulo: 'Órdenes abiertas',
            nota: 'La más antigua primero. Toca una orden para ver su detalle.',
            ancha: true,
            child: d.abiertas.isEmpty
                ? null
                : TablaDash(
                    columnas: [
                      const ColumnaDash('Orden', flex: 3, izquierda: true),
                      if (!unaMaquina) const ColumnaDash('Máquina', flex: 3, izquierda: true),
                      const ColumnaDash('Etapa actual', flex: 3, izquierda: true),
                      const ColumnaDash('Días abierta'),
                    ],
                    filas: [
                      for (final o in d.abiertas)
                        FilaDash(
                          [o.id, if (!unaMaquina) o.maquina, o.etapa, '${o.dias ?? FormatoDash.sinDato}'],
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => DetalleTicketPage(ticket: tickets.firstWhere((t) => t.id == o.id)),
                          )),
                        ),
                    ],
                  ),
          ),
      ],
    );
  }
}
