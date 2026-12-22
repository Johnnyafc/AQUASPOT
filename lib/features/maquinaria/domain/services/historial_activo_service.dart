// lib/features/maquinaria/domain/services/historial_activo_service.dart
//
// Historial de un activo (máquina, caracol o contador) a partir de los
// movimientos donde aparece su serie: horómetro, hallazgos, confirmación,
// requerimientos y horas del viaje. Servicio puro, sin Flutter ni Firebase.

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/discrepancia_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_historial_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/hallazgos_service.dart';

class HistorialActivoService {
  /// Filas del historial de [serie], de la más reciente a la más antigua.
  static List<FilaHistorialActivo> filas(
    String serie,
    List<MovimientoMaquinaria> movimientos, {
    TipoActivoMaquinaria? tipo,
  }) {
    final buscada = _clave(serie);
    final delActivo = [
      for (final m in movimientos)
        if (_esActivo(m, buscada, tipo)) m,
    ]..sort((a, b) => _compararCuando(b, a));
    return [
      for (final m in delActivo)
        FilaHistorialActivo(
          movimientoId: m.id,
          codigo: m.codigo,
          tipo: m.tipo,
          fecha: m.fecha,
          camaronera: m.camaronera,
          horometro: _horometroDelActivo(m, buscada, tipo),
          hallazgos: _hallazgosDelActivo(m, buscada, tipo),
          confirmada: m.confirmacion.confirmada,
          requerimientos: _requerimientosDelActivo(m, buscada, tipo),
          horasDelViaje: _horasDelViaje(m, buscada, movimientos, tipo),
          discrepancia: _discrepanciaDelActivo(m, buscada, tipo),
        ),
    ];
  }

  /// Estado de la discrepancia si toca a ese activo (alguna OT suya o, sin OT, la general).
  /// Con [tipo], solo cuenta la OT de ese tipo; sin OT, la decisión general (el movimiento ya es del activo).
  static EstadoDiscrepancia? _discrepanciaDelActivo(
    MovimientoMaquinaria m,
    String buscada,
    TipoActivoMaquinaria? tipo,
  ) {
    final d = m.discrepancia;
    if (d == null) return null;
    if (d.ots.isEmpty) return d.estado;
    final suyas = [
      for (final o in d.ots)
        if (_coincide(o.serie, buscada) && (tipo == null || o.activoTipo == tipo.name)) o,
    ];
    if (suyas.isEmpty) return null;
    if (suyas.any((o) => o.estaPendiente)) return EstadoDiscrepancia.pendiente;
    return suyas.any((o) => o.estado == EstadoDiscrepancia.validada)
        ? EstadoDiscrepancia.validada
        : EstadoDiscrepancia.rechazada;
  }

  /// Con [tipo], la serie debe ser la de ese rol; sin tipo, la máquina, el caracol o el contador.
  static bool _esActivo(MovimientoMaquinaria m, String buscada, TipoActivoMaquinaria? tipo) =>
      tipo != null
          ? _coincide(_serieDelRol(m, tipo), buscada)
          : _coincide(m.activos.serieMaquina, buscada) ||
              _coincide(m.activos.serieCaracol, buscada) ||
              _coincide(m.activos.serieContador, buscada);

  /// Serie que el movimiento registra para ese rol (máquina, caracol o contador).
  static String? _serieDelRol(MovimientoMaquinaria m, TipoActivoMaquinaria tipo) =>
      switch (tipo) {
        TipoActivoMaquinaria.maquina => m.activos.serieMaquina,
        TipoActivoMaquinaria.caracol => m.activos.serieCaracol,
        TipoActivoMaquinaria.contador => m.activos.serieContador,
      };

  /// Horómetro solo si la serie es la máquina y, con [tipo], el tipo pedido es máquina.
  static double? _horometroDelActivo(
    MovimientoMaquinaria m,
    String buscada,
    TipoActivoMaquinaria? tipo,
  ) =>
      _coincide(m.activos.serieMaquina, buscada) &&
              (tipo == null || tipo == TipoActivoMaquinaria.maquina)
          ? m.horometro
          : null;

  /// Hallazgos de esa serie en el movimiento (sin accesorios); con [tipo], solo los de ese activo. 0 si no hay.
  static int _hallazgosDelActivo(
    MovimientoMaquinaria m,
    String buscada,
    TipoActivoMaquinaria? tipo,
  ) =>
      HallazgosService.agruparPorActivo(m)
          .where((grupo) =>
              (tipo == null || grupo.activo == tipo) && _coincide(grupo.serie, buscada))
          .fold(0, (total, grupo) => total + grupo.hallazgos.length);

  /// Requerimientos de esa serie; con [tipo], solo los del tipo de activo pedido.
  static int _requerimientosDelActivo(
    MovimientoMaquinaria m,
    String buscada,
    TipoActivoMaquinaria? tipo,
  ) =>
      m.requerimientosGenerados
          .where((r) => (tipo == null || r.activoTipo == tipo.name) && _coincide(r.serie, buscada))
          .length;

  /// Horas del viaje: solo en un retorno de la máquina con horómetro. Resta el
  /// horómetro de la salida de esa máquina más reciente anterior al retorno.
  static double? _horasDelViaje(
    MovimientoMaquinaria retorno,
    String buscada,
    List<MovimientoMaquinaria> movimientos,
    TipoActivoMaquinaria? tipo,
  ) {
    final horometroRetorno = retorno.horometro;
    if (tipo != null && tipo != TipoActivoMaquinaria.maquina) return null;
    if (retorno.tipo != TipoMovimiento.retorno ||
        horometroRetorno == null ||
        !_coincide(retorno.activos.serieMaquina, buscada)) {
      return null;
    }
    MovimientoMaquinaria? salida;
    for (final candidata in movimientos) {
      if (candidata.tipo != TipoMovimiento.salida || candidata.horometro == null) continue;
      if (!_coincide(candidata.activos.serieMaquina, buscada)) continue;
      if (_compararCuando(candidata, retorno) >= 0) continue;
      if (salida == null || _compararCuando(candidata, salida) > 0) salida = candidata;
    }
    final horometroSalida = salida?.horometro;
    if (horometroSalida == null) return null;
    final horas = horometroRetorno - horometroSalida;
    return horas < 0 ? null : horas;
  }

  /// Orden cronológico: primero por fecha y, a igual fecha, por creadoEn.
  static int _compararCuando(MovimientoMaquinaria a, MovimientoMaquinaria b) {
    final porFecha = a.fecha.compareTo(b.fecha);
    return porFecha != 0 ? porFecha : a.creadoEn.compareTo(b.creadoEn);
  }

  /// Serie sin espacios y en minúsculas, para comparar sin distinguir mayúsculas.
  static String _clave(String serie) => serie.trim().toLowerCase();

  /// Compara una serie del movimiento con la buscada; una serie vacía nunca coincide.
  static bool _coincide(String? serie, String buscada) {
    final clave = _clave(serie ?? '');
    return clave.isNotEmpty && clave == buscada;
  }
}
