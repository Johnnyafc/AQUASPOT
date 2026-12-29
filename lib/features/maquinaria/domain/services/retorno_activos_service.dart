// lib/features/maquinaria/domain/services/retorno_activos_service.dart
//
// Qué activos pueden regresar de la camaronera y de cuál camaronera vienen.
// Servicio puro Dart.

import '../entities/activos_viaje.dart';
import '../entities/estado_activo.dart';
import '../entities/opciones_retorno.dart';
import 'capacidades_maquinaria_service.dart';

class RetornoActivosService {
  /// Series que están en camaronera, repartidas por tipo y ordenadas alfabéticamente.
  static OpcionesRetorno opciones(List<EstadoActivo> estados) {
    final maquinas = <String>[];
    final caracoles = <String>[];
    final contadores = <String>[];
    for (final e in estados) {
      final serie = e.serie.trim();
      // Solo regresan los que están en camaronera y cuya salida ya se confirmó.
      if (e.ubicacion != UbicacionActivo.camaronera || serie.isEmpty || e.recepcionPendiente) continue;
      if (e.tipo == TipoActivoMaquinaria.maquina) {
        maquinas.add(serie);
      } else if (e.tipo == TipoActivoMaquinaria.caracol) {
        caracoles.add(serie);
      } else if (e.tipo == TipoActivoMaquinaria.contador) {
        contadores.add(serie);
      }
    }
    return OpcionesRetorno(
      maquinas: _ordenar(maquinas),
      caracoles: _ordenar(caracoles),
      contadores: _ordenar(contadores),
    );
  }

  /// Camaronera (recortada) del primer activo elegido, en orden máquina, caracol y
  /// contador, que la tenga; null si ninguno.
  static String? camaronera(ActivosViaje activos, List<EstadoActivo> estados) {
    for (final activo in _activosElegidos(activos)) {
      final lugar = _recortado(_estadoDe(activo.serie, activo.tipo, estados)?.camaronera);
      if (lugar != null) return lugar;
    }
    return null;
  }

  /// true si los activos elegidos que están en camaronera vienen de camaroneras distintas.
  static bool hayConflicto(ActivosViaje activos, List<EstadoActivo> estados) {
    final camaroneras = <String>{};
    for (final activo in _activosElegidos(activos)) {
      final estado = _estadoDe(activo.serie, activo.tipo, estados);
      if (estado == null || estado.ubicacion != UbicacionActivo.camaronera) continue;
      final lugar = _recortado(estado.camaronera);
      if (lugar != null) camaroneras.add(lugar.toUpperCase());
    }
    return camaroneras.length > 1;
  }

  /// Último horómetro de la serie; null si la serie no tiene estado.
  static double? horometroDe(String? serieMaquina, List<EstadoActivo> estados) {
    if (serieMaquina == null) return null;
    return _estadoDe(serieMaquina, TipoActivoMaquinaria.maquina, estados)?.ultimoHorometro;
  }

  /// Activos elegidos con su tipo, en orden máquina, caracol y contador.
  static List<({String serie, TipoActivoMaquinaria tipo})> _activosElegidos(
    ActivosViaje activos,
  ) =>
      [
        if (activos.tieneMaquina)
          (serie: activos.serieMaquina!, tipo: TipoActivoMaquinaria.maquina),
        if (activos.tieneCaracol)
          (serie: activos.serieCaracol!, tipo: TipoActivoMaquinaria.caracol),
        if (activos.tieneContador)
          (serie: activos.serieContador!, tipo: TipoActivoMaquinaria.contador),
      ];

  /// Estado de la serie y el tipo (sin distinguir mayúsculas ni espacios); null si no
  /// existe. La máquina y su caracol pueden compartir serie: se distinguen por tipo.
  static EstadoActivo? _estadoDe(
    String serie,
    TipoActivoMaquinaria tipo,
    List<EstadoActivo> estados,
  ) {
    final clave = CapacidadesMaquinariaService.clave(serie);
    if (clave.isEmpty) return null;
    for (final e in estados) {
      if (e.tipo == tipo && CapacidadesMaquinariaService.clave(e.serie) == clave) return e;
    }
    return null;
  }

  /// Texto recortado; null si queda vacío.
  static String? _recortado(String? texto) {
    final limpio = texto?.trim();
    return (limpio == null || limpio.isEmpty) ? null : limpio;
  }

  /// Orden alfabético sin distinguir mayúsculas; con empate, el texto exacto.
  static List<String> _ordenar(List<String> series) {
    series.sort((a, b) {
      final sinMayusculas = a.toLowerCase().compareTo(b.toLowerCase());
      return sinMayusculas != 0 ? sinMayusculas : a.compareTo(b);
    });
    return series;
  }
}
