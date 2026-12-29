// lib/features/maquinaria/domain/services/filas_estado_activos_service.dart
//
// Arma las filas de la pantalla de estado inicial: primero las máquinas, luego los
// caracoles y al final los contadores de la configuración. Cada grupo va ordenado
// alfabéticamente sin distinguir mayúsculas y sin series vacías ni repetidas. El estado
// de cada fila es el registrado para esa serie (sin distinguir mayúsculas ni espacios).
// Servicio puro Dart.

import '../entities/configuracion_maquinaria.dart';
import '../entities/estado_activo.dart';
import '../entities/fila_estado_activo.dart';
import 'capacidades_maquinaria_service.dart';
import 'estado_activo_service.dart';

class FilasEstadoActivosService {
  /// Una fila por serie configurada, en el orden de la descripción de arriba.
  static List<FilaEstadoActivo> armar(
    ConfiguracionMaquinaria config,
    List<EstadoActivo> estados,
  ) {
    final porClave = <String, EstadoActivo>{};
    for (final estado in estados) {
      porClave.putIfAbsent(EstadoActivoService.claveActivo(estado.serie, estado.tipo), () => estado);
    }
    return [
      ..._filas(config.maquinas, TipoActivoMaquinaria.maquina, porClave),
      ..._filas(config.caracoles, TipoActivoMaquinaria.caracol, porClave),
      ..._filas(config.contadores, TipoActivoMaquinaria.contador, porClave),
    ];
  }

  /// Filas de un grupo: sin vacías ni repetidas (sin distinguir mayúsculas), ordenadas.
  static List<FilaEstadoActivo> _filas(
    List<String> series,
    TipoActivoMaquinaria tipo,
    Map<String, EstadoActivo> porClave,
  ) {
    final unicas = <String, String>{};
    for (final serie in series) {
      final clave = CapacidadesMaquinariaService.clave(serie);
      if (clave.isNotEmpty) unicas.putIfAbsent(clave, () => serie.trim());
    }
    final ordenadas = unicas.values.toList()..sort(_comparar);
    return [
      for (final serie in ordenadas)
        FilaEstadoActivo(
          serie: serie,
          tipo: tipo,
          estado: porClave[EstadoActivoService.claveActivo(serie, tipo)],
        ),
    ];
  }

  /// Orden alfabético sin distinguir mayúsculas; con empate, el texto exacto.
  static int _comparar(String a, String b) {
    final sinMayusculas = a.toLowerCase().compareTo(b.toLowerCase());
    return sinMayusculas != 0 ? sinMayusculas : a.compareTo(b);
  }
}
