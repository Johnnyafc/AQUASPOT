import '../entities/movimiento_maquinaria.dart';

/// En qué datos de un movimiento de máquina busca el buscador.
class BusquedaMovimientosService {
  static const ayuda = 'Buscar por código, serie, camaronera o persona';

  static String texto(MovimientoMaquinaria m) => [
        m.codigo,
        m.activos.serieMaquina,
        m.activos.serieCaracol,
        m.activos.serieContador,
        m.camaronera,
        m.reporta.nombre,
        m.recibe.nombre,
        m.observaciones,
        m.discrepancia?.observacion,
        for (final ot in m.discrepancia?.ots ?? const []) ot.ticketId,
        for (final r in m.requerimientosGenerados) r.ticketCodigo,
        for (final a in m.accesoriosFaltantes) a.nombre,
      ].whereType<String>().join(' ');
}
