// lib/features/tickets/presentation/widgets/barra_progreso_tickets_widget.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/ticket_bloc.dart';
import '../bloc/ticket_state.dart';

/// Franja inferior con lo que se está haciendo ("Subiendo evidencias: 3 de 8...").
/// Solo aparece mientras se guarda.
class BarraProgresoTicketsWidget extends StatelessWidget {
  const BarraProgresoTicketsWidget({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<TicketBloc, TicketState>(
        buildWhen: (a, b) => a.status != b.status || a.message != b.message,
        builder: (context, state) {
          if (state.status != TicketStatus.loading || state.message.isEmpty) return const SizedBox.shrink();
          return Material(
            color: const Color(0xFF005A9C),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(state.message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
}
