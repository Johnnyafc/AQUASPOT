// lib/features/tickets/presentation/pages/dashboards_page.dart
//
// 📊 Entrada a los dashboards: Reparaciones, Mantenimiento interno y Venta de
// repuestos, con un selector debajo del título. Los tres usan los tickets ya
// cargados en Requerimientos (lo que cada usuario puede ver).

import 'package:flutter/material.dart';
import '../../domain/entities/ticket_entity.dart';
import 'dashboard_mantenimiento_page.dart';
import 'dashboard_tickets_page.dart';
import 'dashboard_ventas_page.dart';

enum TipoDashboard {
  reparaciones('Reparaciones'),
  mantenimiento('Mantenimiento interno'),
  ventas('Venta de repuestos');

  final String etiqueta;
  const TipoDashboard(this.etiqueta);
}

class DashboardsPage extends StatefulWidget {
  final List<TicketEntity> tickets;

  const DashboardsPage({super.key, required this.tickets});

  @override
  State<DashboardsPage> createState() => _DashboardsPageState();
}

class _DashboardsPageState extends State<DashboardsPage> {
  TipoDashboard _tipo = TipoDashboard.reparaciones;

  @override
  Widget build(BuildContext context) {
    final selector = SelectorDashboard(actual: _tipo, onElegir: (t) => setState(() => _tipo = t));
    return switch (_tipo) {
      TipoDashboard.reparaciones => DashboardTicketsPage(tickets: widget.tickets, selector: selector),
      TipoDashboard.mantenimiento => DashboardMantenimientoPage(tickets: widget.tickets, selector: selector),
      TipoDashboard.ventas => DashboardVentasPage(tickets: widget.tickets, selector: selector),
    };
  }
}

class SelectorDashboard extends StatelessWidget implements PreferredSizeWidget {
  final TipoDashboard actual;
  final ValueChanged<TipoDashboard> onElegir;

  const SelectorDashboard({super.key, required this.actual, required this.onElegir});

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          for (final t in TipoDashboard.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: t == actual,
                child: InkWell(
                  onTap: t == actual ? null : () => onElegir(t),
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(width: 3, color: t == actual ? const Color(0xFFF47230) : Colors.transparent),
                      ),
                    ),
                    child: Text(
                      t.etiqueta,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.15,
                        color: t == actual ? Colors.white : Colors.white70,
                        fontWeight: t == actual ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
