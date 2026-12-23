// lib/features/maquinaria/domain/services/regla_movimiento_activos_service.dart
//
// Reglas de qué activos pueden salir y cuáles pueden regresar, según su estado:
// - Salida: no pueden salir los que ya están en una camaronera ni los marcados
//   "No disponible" por el supervisor.
// - Retorno: solo regresan los que están en una camaronera y cuya salida ya fue
//   confirmada por quien recibió.
// Servicio puro Dart (lo usan el formulario y el candado al guardar).

import '../entities/activos_viaje.dart';
import '../entities/estado_activo.dart';
import '../entities/opciones_retorno.dart';
import '../entities/tipo_movimiento.dart';
import 'capacidades_maquinaria_service.dart';

class ReglaMovimientoActivosService {
  /// Series que se ofrecen en la Salida: las del catálogo menos las que están
  /// en camaronera o no disponibles. Sin estado conocido, el activo se ofrece.
  static OpcionesRetorno opcionesSalida({
    required List<String> maquinas,
    required List<String> caracoles,
    required List<String> contadores,
    required List<EstadoActivo> estados,
  }) {
    return OpcionesRetorno(
      maquinas: _disponibles(maquinas, TipoActivoMaquinaria.maquina, estados),
      caracoles: _disponibles(caracoles, TipoActivoMaquinaria.caracol, estados),
      contadores: _disponibles(contadores, TipoActivoMaquinaria.contador, estados),
    );
  }

  /// Motivo por el que el activo no puede salir; null si puede.
  static String? motivoNoSale(EstadoActivo? estado) {
    if (estado == null) return null;
    if (estado.ubicacion == UbicacionActivo.camaronera) {
      final lugar = (estado.camaronera ?? '').trim();
      return lugar.isEmpty ? 'ya está en una camaronera' : 'ya está en $lugar';
    }
    if (!estado.estaDisponible) return 'no está disponible';
    return null;
  }

  /// Mensaje de error si el movimiento no puede registrarse; null si puede.
  static String? validar(
    TipoMovimiento tipo,
    ActivosViaje activos,
    List<EstadoActivo> estados,
  ) {
    for (final a in _elegidos(activos)) {
      final estado = _estadoDe(a.serie, a.tipo, estados);
      if (estado == null) continue;
      if (tipo == TipoMovimiento.salida) {
        final motivo = motivoNoSale(estado);
        if (motivo != null) return '"${a.serie}" $motivo: no puede salir.';
      } else {
        if (estado.ubicacion != UbicacionActivo.camaronera) {
          return '"${a.serie}" no está en una camaronera: no puede regresar.';
        }
        if (estado.recepcionPendiente) {
          return 'Falta que confirmen la recepción de la salida de "${a.serie}".';
        }
      }
    }
    return null;
  }

  /// Series en camaronera cuya salida aún no se confirma (para avisar en el retorno).
  static List<String> pendientesDeConfirmar(List<EstadoActivo> estados) {
    final series = <String>[
      for (final e in estados)
        if (e.ubicacion == UbicacionActivo.camaronera &&
            e.recepcionPendiente &&
            e.serie.trim().isNotEmpty)
          e.serie.trim(),
    ];
    series.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return series;
  }

  static List<String> _disponibles(
    List<String> series,
    TipoActivoMaquinaria tipo,
    List<EstadoActivo> estados,
  ) {
    return [
      for (final serie in series)
        if (motivoNoSale(_estadoDe(serie, tipo, estados)) == null) serie,
    ];
  }

  static List<({String serie, TipoActivoMaquinaria tipo})> _elegidos(ActivosViaje activos) => [
        if (activos.tieneMaquina) (serie: activos.serieMaquina!, tipo: TipoActivoMaquinaria.maquina),
        if (activos.tieneCaracol) (serie: activos.serieCaracol!, tipo: TipoActivoMaquinaria.caracol),
        if (activos.tieneContador) (serie: activos.serieContador!, tipo: TipoActivoMaquinaria.contador),
      ];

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
}
