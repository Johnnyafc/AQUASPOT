// lib/features/reportes/presentation/widgets/resumen_filtros_tabla_widget.dart
import 'package:flutter/material.dart';
import '../../domain/services/filtro_tabla_service.dart';
import 'encabezado_filtrable_widget.dart';

class ResumenFiltrosTablaWidget<T> extends StatelessWidget {
  final ControlFiltrosTabla<T> control;

  const ResumenFiltrosTablaWidget({
    super.key,
    required this.control,
  });

  @override
  Widget build(BuildContext context) {
    final hayAlgo = control.estado.hayAlgo;
    final descripcion = hayAlgo
        ? FiltroTablaService.describir(control.columnas, control.estado)
        : '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: [
          Text(
            'Mostrando ${control.visibles} de ${control.total}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          if (descripcion.isNotEmpty)
            Text(
              descripcion,
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: Colors.grey.shade700,
              ),
            ),
          if (hayAlgo)
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: control.onQuitarTodos,
              child: const Text(
                'Quitar todos',
                style: TextStyle(fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
