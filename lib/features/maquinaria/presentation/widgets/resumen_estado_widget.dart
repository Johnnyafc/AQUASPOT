// lib/features/maquinaria/presentation/widgets/resumen_estado_widget.dart
//
// Resumen de la pantalla de estado de activos (blueprint 4b, sección 5): cuatro
// indicadores (Total, En taller, En camaronera, Sin registrar) y, si hay, la
// cantidad por camaronera. Dos columnas en teléfono y cuatro en pantallas anchas.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/categoria_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/resumen_estado_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

class ResumenEstadoWidget extends StatelessWidget {
  const ResumenEstadoWidget(this.resumen, {super.key, this.porCategoria = const {}});

  final ResumenEstadoMaquinaria resumen;

  /// Cantidad de activos por categoría; vacío = no se muestra esa fila de tarjetas.
  final Map<CategoriaActivo, int> porCategoria;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columnas = constraints.maxWidth >= 560 ? 4 : 2;
            final ancho = (constraints.maxWidth - 12 * (columnas - 1)) / columnas;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _Indicador(
                  ancho: ancho,
                  etiqueta: 'Total',
                  valor: resumen.total,
                  color: kTicketAcento,
                  icono: Icons.inventory_2_outlined,
                ),
                _Indicador(
                  ancho: ancho,
                  etiqueta: 'En bodega',
                  valor: resumen.enTaller,
                  color: kTicketTextoSecundario,
                  icono: Icons.build_outlined,
                ),
                _Indicador(
                  ancho: ancho,
                  etiqueta: 'En camaronera',
                  valor: resumen.enCamaronera,
                  color: kTicketExito,
                  icono: Icons.location_on_outlined,
                ),
                _Indicador(
                  ancho: ancho,
                  etiqueta: 'Sin registrar',
                  valor: resumen.sinRegistrar,
                  color: kTicketAlerta,
                  icono: Icons.help_outline,
                ),
              ],
            );
          },
        ),
        if (porCategoria.isNotEmpty) ...[
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columnas = constraints.maxWidth >= 560 ? 4 : 2;
              final ancho = (constraints.maxWidth - 12 * (columnas - 1)) / columnas;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final categoria in CategoriaActivo.values)
                    _Indicador(
                      ancho: ancho,
                      etiqueta: categoria.etiqueta,
                      valor: porCategoria[categoria] ?? 0,
                      color: kTicketAcento,
                      icono: _iconoDe(categoria),
                    ),
                ],
              );
            },
          ),
        ],
        if (resumen.porCamaronera.isNotEmpty) ...[
          const SizedBox(height: 12),
          PanelMaquinaria(
            margen: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TituloSeccionMaquinaria('Por camaronera', icono: Icons.place_outlined),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entrada in resumen.porCamaronera.entries)
                      PildoraMaquinaria(
                        color: kTicketAcento,
                        texto: '${entrada.key}: ${entrada.value}',
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Ícono de cada categoría.
IconData _iconoDe(CategoriaActivo categoria) => switch (categoria) {
      CategoriaActivo.maquinasAlquiler => Icons.precision_manufacturing_outlined,
      CategoriaActivo.caracolesAlquiler => Icons.settings_suggest_outlined,
      CategoriaActivo.caracolesPrestamo => Icons.handshake_outlined,
      CategoriaActivo.contadores => Icons.electric_meter_outlined,
    };

/// Un indicador: ícono, el número grande y su etiqueta debajo.
class _Indicador extends StatelessWidget {
  const _Indicador({
    required this.ancho,
    required this.etiqueta,
    required this.valor,
    required this.color,
    required this.icono,
  });

  final double ancho;
  final String etiqueta;
  final int valor;
  final Color color;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ancho,
      child: PanelMaquinaria(
        margen: EdgeInsets.zero,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            AvatarSuave(color: color, icono: icono, radio: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$valor',
                    style: const TextStyle(
                      color: kTicketTextoPrincipal,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    etiqueta,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kTicketTextoSecundario, fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
