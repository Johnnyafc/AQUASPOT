// lib/features/maquinaria/domain/services/resumen_estado_maquinaria_service.dart
//
// Reglas puras de la pantalla de estado de activos: resumen por ubicación y
// camaronera, filtros (tipo, ubicación y texto) y días en la ubicación actual.
// Sin Flutter ni Firebase.

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/resumen_estado_maquinaria.dart';

class ResumenEstadoMaquinariaService {
  /// Cuenta taller, camaronera y sin registrar, y agrupa las camaroneras
  /// (sin distinguir mayúsculas), ordenadas de mayor a menor cantidad.
  static ResumenEstadoMaquinaria resumen(List<FilaEstadoActivo> filas) {
    var enTaller = 0;
    var enCamaronera = 0;
    var sinRegistrar = 0;
    // Clave en minúsculas -> nombre con la escritura de la primera vez.
    final nombres = <String, String>{};
    final cantidades = <String, int>{};
    for (final fila in filas) {
      final estado = fila.estado;
      if (estado == null) {
        sinRegistrar++;
      } else if (estado.ubicacion == UbicacionActivo.taller) {
        enTaller++;
      } else if (estado.ubicacion == UbicacionActivo.camaronera) {
        enCamaronera++;
        final nombre = _nombreCamaronera(estado.camaronera);
        final clave = nombre.toLowerCase();
        nombres.putIfAbsent(clave, () => nombre);
        cantidades.update(clave, (cantidad) => cantidad + 1, ifAbsent: () => 1);
      }
    }
    // Mayor cantidad primero; a igual cantidad, alfabético sin distinguir mayúsculas.
    final claves = cantidades.keys.toList()
      ..sort((a, b) {
        final porCantidad = cantidades[b]!.compareTo(cantidades[a]!);
        return porCantidad != 0 ? porCantidad : a.compareTo(b);
      });
    return ResumenEstadoMaquinaria(
      total: filas.length,
      enTaller: enTaller,
      enCamaronera: enCamaronera,
      sinRegistrar: sinRegistrar,
      porCamaronera: {
        for (final clave in claves) nombres[clave]!: cantidades[clave]!,
      },
    );
  }

  /// Conserva el orden de [filas]; filtra por tipo, por ubicación y por texto
  /// (contenido en la serie o en la camaronera, sin distinguir mayúsculas).
  static List<FilaEstadoActivo> filtrar(
    List<FilaEstadoActivo> filas, {
    TipoActivoMaquinaria? tipo,
    UbicacionFiltro ubicacion = UbicacionFiltro.todas,
    String texto = '',
  }) {
    final buscado = texto.trim().toLowerCase();
    return [
      for (final fila in filas)
        if ((tipo == null || fila.tipo == tipo) &&
            _cumpleUbicacion(fila, ubicacion) &&
            (buscado.isEmpty || _contieneTexto(fila, buscado)))
          fila,
    ];
  }

  static bool _cumpleUbicacion(FilaEstadoActivo fila, UbicacionFiltro ubicacion) {
    final estado = fila.estado;
    return switch (ubicacion) {
      UbicacionFiltro.todas => true,
      UbicacionFiltro.taller => estado?.ubicacion == UbicacionActivo.taller,
      UbicacionFiltro.camaronera => estado?.ubicacion == UbicacionActivo.camaronera,
      UbicacionFiltro.sinRegistrar => estado == null,
    };
  }

  static bool _contieneTexto(FilaEstadoActivo fila, String buscado) {
    final camaronera = fila.estado?.camaronera ?? '';
    return fila.serie.toLowerCase().contains(buscado) ||
        camaronera.toLowerCase().contains(buscado);
  }

  /// Días desde [e.actualizadoEn] hasta [ahora] (mínimo 0); null si no hay fecha.
  static int? diasEnUbicacion(EstadoActivo e, DateTime ahora) {
    final desde = e.actualizadoEn;
    if (desde == null) return null;
    final dias = ahora.difference(desde).inDays;
    return dias < 0 ? 0 : dias;
  }

  /// Nombre recortado de la camaronera; vacío o ausente = 'Sin nombre'.
  static String _nombreCamaronera(String? camaronera) {
    final limpio = (camaronera ?? '').trim();
    return limpio.isEmpty ? 'Sin nombre' : limpio;
  }
}
