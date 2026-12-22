// lib/features/maquinaria/presentation/widgets/estilo_maquinaria.dart
//
// Estilo visual compartido de todas las pantallas de Maquinaria: tema (campos con
// la etiqueta siempre arriba y borde completo, botones, barra superior), tarjeta base,
// encabezado, estados vacío y de error, y contenedor centrado y responsivo.
// Usa la paleta única de la app (core/theme/ticket_visual_theme.dart). Solo presentación.

import 'package:flutter/material.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';

/// Fondo suave de las pantallas.
const Color kMaqFondo = Color(0xFFF4F7FA);

/// Borde neutro de campos y tarjetas.
const Color kMaqBorde = Color(0xFFD9E0E8);

/// Radio de tarjetas y campos.
const double kMaqRadio = 14;

/// Ancho máximo del contenido en pantallas anchas.
const double kMaqAnchoMaximo = 760;

/// Envuelve una pantalla con el tema de Maquinaria. Arregla de una vez los campos:
/// etiqueta siempre arriba (no se encima con el valor), borde completo y relleno.
class TemaMaquinaria extends StatelessWidget {
  const TemaMaquinaria({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    return Theme(
      data: base.copyWith(
        scaffoldBackgroundColor: kMaqFondo,
        appBarTheme: const AppBarTheme(
          backgroundColor: kTicketAcento,
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          labelStyle: const TextStyle(color: kTicketTextoSecundario),
          floatingLabelStyle: const TextStyle(
            color: kTicketAcento,
            fontWeight: FontWeight.w600,
          ),
          hintStyle: const TextStyle(color: kTicketIcono),
          helperStyle: const TextStyle(color: kTicketTextoSecundario),
          border: _borde(kMaqBorde),
          enabledBorder: _borde(kMaqBorde),
          focusedBorder: _borde(kTicketAcento, ancho: 2),
          errorBorder: _borde(kTicketError),
          focusedErrorBorder: _borde(kTicketError, ancho: 2),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kTicketAcento,
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 48),
            shape: forma,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: kTicketAcento,
            minimumSize: const Size(48, 48),
            side: const BorderSide(color: kTicketAcento),
            shape: forma,
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: kTicketAcento,
            minimumSize: const Size(48, 48),
            shape: forma,
          ),
        ),
        chipTheme: base.chipTheme.copyWith(
          selectedColor: kTicketAcento.withValues(alpha: 0.14),
          checkmarkColor: kTicketAcento,
          side: const BorderSide(color: kMaqBorde),
          shape: const StadiumBorder(),
        ),
      ),
      child: child,
    );
  }
}

OutlineInputBorder _borde(Color color, {double ancho = 1}) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: ancho),
    );

/// Contenido centrado con ancho máximo y relleno lateral que crece con la pantalla.
class ContenidoCentradoMaquinaria extends StatelessWidget {
  const ContenidoCentradoMaquinaria({
    super.key,
    required this.child,
    this.maxWidth = kMaqAnchoMaximo,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Relleno de página: 16 px en teléfono, 24 px desde 600 px de ancho.
EdgeInsets rellenoPaginaMaquinaria(double ancho) =>
    EdgeInsets.all(ancho >= 600 ? 24 : 16);

/// Tarjeta base: fondo blanco, borde fino, sombra suave y, si se pide, una franja de color
/// a la izquierda que indica estado. Tocable cuando recibe onTap.
class PanelMaquinaria extends StatelessWidget {
  const PanelMaquinaria({
    super.key,
    required this.child,
    this.onTap,
    this.acento,
    this.padding = const EdgeInsets.all(16),
    this.margen = const EdgeInsets.only(bottom: 12),
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Color de la franja lateral; null para no mostrarla.
  final Color? acento;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margen;

  @override
  Widget build(BuildContext context) {
    final radio = BorderRadius.circular(kMaqRadio + 2);
    final franja = acento;
    return Padding(
      padding: margen,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radio,
          border: Border.all(color: kMaqBorde),
          boxShadow: const [
            BoxShadow(color: Color(0x0F101828), blurRadius: 14, offset: Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: radio,
          child: Stack(
            children: [
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: franja == null
                        ? padding
                        : padding.add(const EdgeInsets.only(left: 4)),
                    child: SizedBox(width: double.infinity, child: child),
                  ),
                ),
              ),
              if (franja != null)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: ColoredBox(color: franja),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Encabezado de pantalla: banda de color de marca con ícono, título, subtítulo y,
/// debajo, un grupo opcional de datos (chips o insignias).
class EncabezadoMaquinaria extends StatelessWidget {
  const EncabezadoMaquinaria({
    super.key,
    required this.icono,
    required this.titulo,
    this.subtitulo,
    this.datos = const [],
  });

  final IconData icono;
  final String titulo;
  final String? subtitulo;
  final List<Widget> datos;

  @override
  Widget build(BuildContext context) {
    final detalle = subtitulo;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kMaqRadio + 6),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kTicketAcento, Color(0xFF0B4F66)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x290F6E6B), blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                child: Icon(icono, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (detalle != null && detalle.isNotEmpty)
                      Text(
                        detalle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (datos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: datos),
          ],
        ],
      ),
    );
  }
}

/// Dato pequeño dentro del encabezado: ícono y texto en una píldora translúcida.
class DatoEncabezadoMaquinaria extends StatelessWidget {
  const DatoEncabezadoMaquinaria({super.key, required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              texto,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// Título de sección dentro de una pantalla.
class TituloSeccionMaquinaria extends StatelessWidget {
  const TituloSeccionMaquinaria(this.texto, {super.key, this.icono});

  final String texto;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Row(
        children: [
          if (icono != null) ...[
            Icon(icono, size: 18, color: kTicketAcento),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                color: kTicketTextoPrincipal,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Estado vacío: ícono, título, mensaje y un botón opcional.
class EstadoVacioMaquinaria extends StatelessWidget {
  const EstadoVacioMaquinaria({
    super.key,
    required this.icono,
    required this.titulo,
    this.mensaje,
    this.textoBoton,
    this.onBoton,
  });

  final IconData icono;
  final String titulo;
  final String? mensaje;
  final String? textoBoton;
  final VoidCallback? onBoton;

  @override
  Widget build(BuildContext context) {
    return _EstadoCentrado(
      color: kTicketIcono,
      icono: icono,
      titulo: titulo,
      mensaje: mensaje,
      textoBoton: textoBoton,
      onBoton: onBoton,
    );
  }
}

/// Estado de error: mismo diseño en rojo suave y botón para reintentar.
class ErrorMaquinaria extends StatelessWidget {
  const ErrorMaquinaria({
    super.key,
    required this.mensaje,
    required this.onReintentar,
    this.titulo = 'Algo salió mal',
  });

  final String titulo;
  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return _EstadoCentrado(
      color: kTicketError,
      icono: Icons.error_outline,
      titulo: titulo,
      mensaje: mensaje,
      textoBoton: 'Reintentar',
      onBoton: onReintentar,
      iconoBoton: Icons.refresh,
    );
  }
}

class _EstadoCentrado extends StatelessWidget {
  const _EstadoCentrado({
    required this.color,
    required this.icono,
    required this.titulo,
    this.mensaje,
    this.textoBoton,
    this.onBoton,
    this.iconoBoton,
  });

  final Color color;
  final IconData icono;
  final String titulo;
  final String? mensaje;
  final String? textoBoton;
  final VoidCallback? onBoton;
  final IconData? iconoBoton;

  @override
  Widget build(BuildContext context) {
    final detalle = mensaje;
    final boton = textoBoton;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AvatarSuave(color: color, icono: icono, radio: 34),
              const SizedBox(height: 16),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: kTicketTextoPrincipal,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (detalle != null && detalle.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  detalle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kTicketTextoSecundario),
                ),
              ],
              if (boton != null && onBoton != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onBoton,
                  icon: Icon(iconoBoton ?? Icons.add),
                  label: Text(boton),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Píldora de color suave con ícono y texto; el texto largo se recorta sin desbordar.
class PildoraMaquinaria extends StatelessWidget {
  const PildoraMaquinaria({
    super.key,
    required this.color,
    required this.texto,
    this.icono,
    this.tamanoTexto = 12.5,
  });

  final Color color;
  final String texto;
  final IconData? icono;
  final double tamanoTexto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, color: color, size: 14),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: tamanoTexto,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dato corto con ícono: "Horómetro: 120". El texto pasa a la línea siguiente si no cabe.
class DatoIconoMaquinaria extends StatelessWidget {
  const DatoIconoMaquinaria({
    super.key,
    required this.icono,
    required this.texto,
    this.color = kTicketTextoSecundario,
    this.negrita = false,
  });

  final IconData icono;
  final String texto;
  final Color color;
  final bool negrita;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 16, color: kTicketIcono),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            texto,
            style: TextStyle(
              color: color,
              fontSize: 13.5,
              fontWeight: negrita ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Ícono de cada tipo de activo.
IconData iconoTipoActivo(TipoActivoMaquinaria tipo) => switch (tipo) {
      TipoActivoMaquinaria.maquina => Icons.precision_manufacturing_outlined,
      TipoActivoMaquinaria.caracol => Icons.settings_suggest_outlined,
      TipoActivoMaquinaria.contador => Icons.electric_meter_outlined,
    };

/// Etiqueta de cada tipo de activo.
String etiquetaTipoActivo(TipoActivoMaquinaria tipo) => switch (tipo) {
      TipoActivoMaquinaria.maquina => 'Máquina',
      TipoActivoMaquinaria.caracol => 'Caracol',
      TipoActivoMaquinaria.contador => 'Contador',
    };
