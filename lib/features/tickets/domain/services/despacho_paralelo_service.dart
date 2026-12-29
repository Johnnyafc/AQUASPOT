// lib/features/tickets/domain/services/despacho_paralelo_service.dart
//
// 📦 Compras y Bodega trabajan a la vez sobre la misma lista de repuestos.
// Cada una es dueña de lo suyo:
//   - Compras: el check de validación (y sus fechas).
//   - Bodega: lo despachado.
//   - El stock mostrado lo refresca cualquiera de las dos.
// Aquí se combina lo que trae una pantalla con el ticket ACTUAL.

import '../../../../core/enum/ticket_enums.dart';
import '../entities/cambio_despacho.dart';
import '../entities/item_despacho_bodega_entity.dart';
import '../entities/registro_despacho_entity.dart';
import '../entities/ticket_entity.dart';

class DespachoParaleloService {
  DespachoParaleloService._();

  static const List<EstadoTicket> _orden = [
    EstadoTicket.costos,
    EstadoTicket.compras,
    EstadoTicket.bodega,
    EstadoTicket.procesoTrabajo,
    EstadoTicket.validacionFacturacion,
    EstadoTicket.entrega,
    EstadoTicket.finalizado,
  ];

  static String _clave(ItemDespachoBodegaEntity i) => i.codigo.trim().isNotEmpty
      ? i.codigo.trim().toUpperCase()
      : '|${i.descripcion.trim().toUpperCase()}';

  /// Pareja de cada repuesto de [lista] en [otra]: por código y, si el código
  /// se repite, por orden de aparición. null si no está.
  static List<ItemDespachoBodegaEntity?> _parejas(
      List<ItemDespachoBodegaEntity> lista, List<ItemDespachoBodegaEntity> otra) {
    final libres = <String, List<ItemDespachoBodegaEntity>>{};
    for (final i in otra) {
      libres.putIfAbsent(_clave(i), () => []).add(i);
    }
    return [
      for (final i in lista)
        if (libres[_clave(i)] case final l? when l.isNotEmpty) l.removeAt(0) else null,
    ];
  }

  /// Lista de Compras ([propios]) sobre la actual. [vistos] es la lista con la
  /// que se abrió la pantalla: un check que Compras no tocó no deshace el que
  /// se puso mientras tanto. Lo despachado siempre queda como está ahora.
  static List<ItemDespachoBodegaEntity> unirCompras({
    required List<ItemDespachoBodegaEntity> actuales,
    required List<ItemDespachoBodegaEntity> vistos,
    required List<ItemDespachoBodegaEntity> propios,
  }) {
    if (actuales.isEmpty) return propios;
    final mios = _parejas(actuales, propios);
    final antes = _parejas(actuales, vistos);
    return [
      for (final (n, actual) in actuales.indexed)
        if (mios[n] case final mio?)
          mio.validadoPorCompras == (antes[n]?.validadoPorCompras ?? false) &&
                  mio.validadoPorCompras != actual.validadoPorCompras
              ? actual.copyWith(stockDisponibleAlEvaluar: mio.stockDisponibleAlEvaluar)
              : _conCheckDeCompras(actual, mio)
        else
          actual,
    ];
  }

  // Con el constructor y no copyWith: quitar el check deja sus fechas en null.
  static ItemDespachoBodegaEntity _conCheckDeCompras(ItemDespachoBodegaEntity actual, ItemDespachoBodegaEntity mio) =>
      ItemDespachoBodegaEntity(
        codigo: actual.codigo,
        descripcion: actual.descripcion,
        unidad: actual.unidad,
        cantidadSolicitada: actual.cantidadSolicitada,
        cantidadDespachada: actual.cantidadDespachada,
        fechaUltimoDespacho: actual.fechaUltimoDespacho,
        despachadoPor: actual.despachadoPor,
        stockDisponibleAlEvaluar: mio.stockDisponibleAlEvaluar,
        validadoPorCompras: mio.validadoPorCompras,
        fechaSolicitud: mio.fechaSolicitud ?? actual.fechaSolicitud,
        fechaValidadoCompras: mio.fechaValidadoCompras,
        tiempoAbastecimientoHoras: mio.tiempoAbastecimientoHoras,
      );

  /// Stock recalculado por la pantalla de Bodega sobre la lista actual. Puede
  /// poner un check (ya hay stock), nunca quitarlo.
  static List<ItemDespachoBodegaEntity> unirStock({
    required List<ItemDespachoBodegaEntity> actuales,
    required List<ItemDespachoBodegaEntity> propios,
  }) {
    if (actuales.isEmpty) return propios;
    final mios = _parejas(actuales, propios);
    return [
      for (final (n, actual) in actuales.indexed)
        if (mios[n] case final mio?)
          actual.copyWith(
            stockDisponibleAlEvaluar: mio.stockDisponibleAlEvaluar,
            validadoPorCompras: actual.validadoPorCompras || mio.validadoPorCompras,
          )
        else
          actual,
    ];
  }

  /// Suma lo despachado en [registro] a lo que ya había. Si un código se
  /// repite, llena primero lo que falta del primero.
  static List<ItemDespachoBodegaEntity> sumarDespacho(
      List<ItemDespachoBodegaEntity> actuales, RegistroDespachoEntity registro) {
    final porEntregar = <String, double>{};
    for (final d in registro.items) {
      final c = d.codigo.trim().toUpperCase();
      porEntregar[c] = (porEntregar[c] ?? 0) + d.cantidad;
    }
    return [
      for (final i in actuales)
        if (_tomar(porEntregar, i) case final cantidad when cantidad > 0)
          i.copyWith(
            cantidadDespachada: i.cantidadDespachada + cantidad,
            fechaUltimoDespacho: registro.fecha,
            despachadoPor: registro.usuarioNombre,
          )
        else
          i,
    ];
  }

  static double _tomar(Map<String, double> porEntregar, ItemDespachoBodegaEntity i) {
    final c = i.codigo.trim().toUpperCase();
    final queda = porEntregar[c] ?? 0;
    final cantidad = queda < i.cantidadFaltante ? queda : i.cantidadFaltante;
    porEntregar[c] = queda - cantidad;
    return cantidad;
  }

  /// copyWith: un modelo y una entidad con los mismos datos cuentan como iguales.
  static bool iguales(List<ItemDespachoBodegaEntity> a, List<ItemDespachoBodegaEntity> b) =>
      a.length == b.length &&
      a.indexed.every((e) => e.$2.copyWith() == b[e.$1].copyWith());

  static void exigirNoAnulado(TicketEntity actual) {
    if (actual.estadoActual == EstadoTicket.anulado) {
      throw CambioDespachoRechazado('El ticket ${actual.id} fue anulado. Actualice la bandeja.');
    }
  }

  /// Estado a guardar al pasar a [destino]: el ticket nunca retrocede. null si
  /// ya está ahí o más adelante. Rechaza si otra persona lo devolvió a una
  /// etapa anterior (p. ej. a Comercial) con la pantalla abierta.
  static EstadoTicket? avanzarA(EstadoTicket destino, {required TicketEntity actual, required EstadoTicket visto}) {
    exigirNoAnulado(actual);
    final ahora = _orden.indexOf(actual.estadoActual);
    if (ahora >= 0) return ahora < _orden.indexOf(destino) ? destino : null;
    if (actual.estadoActual == visto) return destino;
    throw CambioDespachoRechazado(
        'El ticket ${actual.id} cambió a ${actual.estadoActual.nombreLegible} mientras lo tenía abierto. Actualice la bandeja.');
  }
}
