// lib/features/maquinaria/domain/services/estado_activo_service.dart
//
// Estado de cada activo después de un movimiento: un EstadoActivo por activo
// presente en el movimiento. Servicio puro Dart: sin Flutter ni Firebase.

import '../entities/estado_activo.dart';
import '../entities/movimiento_maquinaria.dart';
import '../entities/tipo_movimiento.dart';
import 'capacidades_maquinaria_service.dart';

class EstadoActivoService {
  /// Id del documento de estado_maquinaria: la serie normalizada con la barra
  /// cambiada por guion ('a/b' -> 'A-B'). La máquina y su caracol pueden llevar
  /// la misma serie (AQ8 y AQ8), así que cada tipo tiene su propio documento:
  /// la máquina usa la serie sola ('AQ8') y los demás agregan el tipo
  /// ('AQ8__caracol', 'AQ8__contador').
  static String idDoc(String serie, TipoActivoMaquinaria tipo) {
    final base = CapacidadesMaquinariaService.clave(serie).replaceAll('/', '-');
    return tipo == TipoActivoMaquinaria.maquina ? base : '${base}__${tipo.name}';
  }

  /// Clave para comparar un activo en listas: tipo y serie normalizada.
  static String claveActivo(String serie, TipoActivoMaquinaria tipo) =>
      '${tipo.name}:${CapacidadesMaquinariaService.clave(serie)}';

  /// Estados tras el movimiento: máquina, caracol y contador (en ese orden),
  /// solo de los activos presentes.
  static List<EstadoActivo> tras(MovimientoMaquinaria m) {
    final activos = m.activos;
    final salida = m.tipo == TipoMovimiento.salida;
    final ubicacion = salida ? UbicacionActivo.camaronera : UbicacionActivo.taller;
    final camaronera = salida ? m.camaronera.trim() : null;

    EstadoActivo estadoDe(
      String serie,
      TipoActivoMaquinaria tipo, {
      double? horometro,
    }) =>
        EstadoActivo(
          serie: serie.trim(),
          tipo: tipo,
          ubicacion: ubicacion,
          camaronera: camaronera,
          ultimoHorometro: horometro,
          ultimoMovimientoId: m.id,
          ultimoMovimientoCodigo: m.codigo,
          actualizadoEn: m.creadoEn,
          // Tras una salida, el retorno espera a que se confirme la recepción.
          recepcionPendiente: salida,
        );

    return [
      if (activos.tieneMaquina)
        estadoDe(activos.serieMaquina!, TipoActivoMaquinaria.maquina, horometro: m.horometro),
      if (activos.tieneCaracol) estadoDe(activos.serieCaracol!, TipoActivoMaquinaria.caracol),
      if (activos.tieneContador) estadoDe(activos.serieContador!, TipoActivoMaquinaria.contador),
    ];
  }
}
