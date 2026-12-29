// lib/features/tickets/presentation/pages/dashboard_ventas_page.dart
//
// 🛒 Dashboard de Venta de repuestos. Los números salen de
// DashboardVentasService. Sin dólares ni motivos de pérdida: no se registran.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/ticket_entity.dart';
import '../bloc/dashboard_ventas_cubit.dart';
import '../widgets/dashboard_comun_widgets.dart';
import 'detalle_ticket_page.dart';

class DashboardVentasPage extends StatelessWidget {
  final List<TicketEntity> tickets;
  final PreferredSizeWidget? selector;

  const DashboardVentasPage({super.key, required this.tickets, this.selector});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DashboardVentasCubit(tickets),
      child: BlocBuilder<DashboardVentasCubit, DashboardVentasState>(builder: _contenido),
    );
  }

  Widget _contenido(BuildContext context, DashboardVentasState estado) {
    final cubit = context.read<DashboardVentasCubit>();
    final d = estado.datos;
    BarraDash paso(String nombre, int n) =>
        BarraDash(nombre, n.toDouble(), '$n (${FormatoDash.porcentaje(n * 100 / d.solicitudes)})');
    return PaginaDash(
      titulo: 'Venta de repuestos',
      selector: selector,
      filtros: [
        FiltroDash<TipoEquipo?>(
          etiqueta: 'Repuesto para',
          valor: estado.equipo,
          opciones: [(null, 'Todos'), for (final e in TipoEquipo.values) (e, e.nombreLegible)],
          onElegir: cubit.elegirEquipo,
        ),
        FiltroPeriodoDash(valor: estado.periodo, onElegir: cubit.elegirPeriodo),
      ],
      indicadores: [
        IndicadorDash(
          titulo: 'Proformas que se vuelven venta',
          valor: FormatoDash.porcentaje(d.porcentajeVenta),
          nota: '${d.ordenes} de ${d.proformas} proformas',
        ),
        IndicadorDash(titulo: 'Esperando al cliente', valor: '${d.esperando.length}', nota: 'Proformas sin respuesta'),
        IndicadorDash(
          titulo: 'De la solicitud a la entrega',
          valor: FormatoDash.dias(d.diasHastaEntrega),
          unidad: 'días',
          nota: d.entregasMedidas == 0 ? 'Sin ventas entregadas' : 'Promedio de ${d.entregasMedidas} ${d.entregasMedidas == 1 ? 'venta entregada' : 'ventas entregadas'}',
        ),
        IndicadorDash(
          titulo: 'Pedidos sin stock',
          valor: FormatoDash.porcentaje(d.porcentajeSinStock),
          nota: '${d.sinStock} de ${d.conStockRevisado} con stock revisado',
        ),
      ],
      tarjetas: [
        TarjetaDash(
          titulo: '¿Cuántas solicitudes se vuelven venta?',
          nota: 'Hasta dónde llegó cada solicitud. Las anuladas cuentan hasta la última etapa que alcanzaron.',
          child: d.solicitudes == 0
              ? null
              : BarrasDash([
                  paso('Solicitudes', d.solicitudes),
                  paso('Proforma enviada', d.proformas),
                  paso('Orden de venta', d.ordenes),
                  paso('Entregada', d.entregadas),
                ]),
        ),
        TarjetaDash(
          titulo: '¿Dónde se demora?',
          nota: 'Promedio de días por etapa ya terminada, solo ventas que pasaron por ella y sin anuladas. '
              '"Compras" suma cotizar y comprar.',
          child: barrasPorEtapa(d.etapas),
        ),
        TarjetaDash(
          titulo: '¿A quién dar seguimiento?',
          nota: 'Proformas sin respuesta y días desde el último envío, la más antigua primero. No incluye anuladas ni '
              'las que el cliente ya aceptó. Toca una venta para ver su detalle.',
          ancha: true,
          child: d.esperando.isEmpty
              ? null
              : TablaDash(
                  columnas: const [
                    ColumnaDash('Venta', flex: 4, izquierda: true),
                    ColumnaDash('Días'),
                    ColumnaDash('Cliente', flex: 5, izquierda: true),
                    ColumnaDash('Repuesto', flex: 4, izquierda: true),
                  ],
                  filas: [
                    for (final e in d.esperando)
                      FilaDash(
                        [
                          e.id,
                          '${e.dias ?? FormatoDash.sinDato}',
                          e.cliente.isEmpty ? FormatoDash.sinDato : e.cliente,
                          e.repuesto.isEmpty ? FormatoDash.sinDato : e.repuesto,
                        ],
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => DetalleTicketPage(ticket: tickets.firstWhere((t) => t.id == e.id)),
                        )),
                      ),
                  ],
                ),
        ),
        TarjetaDash(
          titulo: '¿Qué repuestos conviene tener?',
          nota: 'Más pedidos, y en cuántas solicitudes el stock no alcanzaba. Incluye anuladas.',
          child: d.repuestos.isEmpty
              ? null
              : TablaDash(
                  columnas: const [
                    ColumnaDash('Repuesto', flex: 5, izquierda: true),
                    ColumnaDash('Pedidos', flex: 3),
                    ColumnaDash('Unid.'),
                    ColumnaDash('Sin stock'),
                  ],
                  filas: [
                    for (final r in d.repuestos.take(8))
                      FilaDash([r.nombre, '${r.pedidos}', FormatoDash.cantidad(r.unidades), '${r.sinStock ?? FormatoDash.sinDato}']),
                  ],
                ),
        ),
        TarjetaDash(
          titulo: '¿Quién compra más?',
          nota: 'Órdenes de venta de cada cliente, sobre todas sus solicitudes (incluye anuladas).',
          child: d.clientes.isEmpty
              ? null
              : BarrasDash([
                  for (final c in d.clientes.take(8))
                    BarraDash(c.cliente, c.ordenes.toDouble(), '${c.ordenes} de ${c.solicitudes}'),
                ]),
        ),
        TarjetaDash(
          titulo: 'Solicitudes y ventas por mes',
          nota: 'Según el mes en que se creó la solicitud (incluye anuladas).',
          ancha: true,
          child: d.porMes.isEmpty
              ? null
              : BarrasPorMesDash(meses: d.porMes, primero: 'Solicitudes', segundo: 'Con orden de venta'),
        ),
      ],
    );
  }
}
