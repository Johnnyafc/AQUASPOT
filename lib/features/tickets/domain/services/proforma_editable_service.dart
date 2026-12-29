// lib/features/tickets/domain/services/proforma_editable_service.dart
//
// Proforma editable de Comercial (cosechadora, contador, bomba con flujo).
// Servicio puro Dart: sin Flutter ni Firebase.

import 'package:equatable/equatable.dart';

import '../../../catalogo/domain/entities/actividad_catalogo_entity.dart';
import '../../../catalogo/domain/services/costo_repuesto_service.dart';
import '../../../inventario/domain/entities/item_inventario_entity.dart';
import '../entities/actividad_registrada_entity.dart';
import '../entities/repuesto_registrado_entity.dart';

class ProformaEditable extends Equatable {
  final List<ActividadRegistradaEntity> actividades;
  final List<RepuestoRegistradoEntity> adicionales;

  const ProformaEditable({required this.actividades, required this.adicionales});

  @override
  List<Object?> get props => [actividades, adicionales];
}

class ProformaEditableService {
  /// Destino de un repuesto = índice de actividad, o este valor para los adicionales.
  static const int destinoAdicionales = -1;

  static const double _epsilon = 1e-9;

  static String _clave(RepuestoRegistradoEntity r) =>
      r.codigo.trim().isNotEmpty ? r.codigo.trim().toUpperCase() : r.descripcion.trim().toUpperCase();

  static String _claveActividad(String codigo) => codigo.trim().toUpperCase();

  static ProformaEditable normalizar({
    required List<ActividadRegistradaEntity> actividades,
    required List<RepuestoRegistradoEntity> repuestosTaller,
  }) {
    final todasSinRepuestos = actividades.isNotEmpty && actividades.every((a) => a.repuestos.isEmpty);
    if (todasSinRepuestos && repuestosTaller.isNotEmpty) {
      final primera = actividades.first.copyWith(repuestos: List.of(repuestosTaller));
      return ProformaEditable(
        actividades: [primera, ...actividades.skip(1)],
        adicionales: const [],
      );
    }
    // Las líneas de Compras que no están en ninguna actividad se suman a la
    // primera (no hay sección aparte). Sin actividades quedan como adicionales.
    final extra = adicionalesDe(actividades, repuestosTaller);
    if (actividades.isEmpty) {
      return ProformaEditable(actividades: const [], adicionales: extra);
    }
    var modelo = ProformaEditable(actividades: List.of(actividades), adicionales: const []);
    for (final r in extra) {
      modelo = agregarRepuesto(modelo, 0, r);
    }
    return modelo;
  }

  static List<RepuestoRegistradoEntity> adicionalesDe(
    List<ActividadRegistradaEntity> actividades,
    List<RepuestoRegistradoEntity> repuestosTaller,
  ) {
    final enActividades = <String, double>{};
    for (final a in actividades) {
      for (final r in a.repuestos) {
        final k = _clave(r);
        enActividades[k] = (enActividades[k] ?? 0) + r.cantidad;
      }
    }
    final totalTaller = <String, double>{};
    for (final r in repuestosTaller) {
      final k = _clave(r);
      totalTaller[k] = (totalTaller[k] ?? 0) + r.cantidad;
    }

    final vistos = <String>{};
    final resultado = <RepuestoRegistradoEntity>[];
    for (final r in repuestosTaller) {
      final k = _clave(r);
      if (!vistos.add(k)) continue;
      final diferencia = totalTaller[k]! - (enActividades[k] ?? 0);
      if (diferencia > _epsilon) {
        resultado.add(r.copyWith(cantidad: diferencia));
      }
    }
    return resultado;
  }

  /// Repuesto de la proforma a partir de un ítem del inventario de Bodega: código,
  /// descripción y unidad (en mayúsculas) vienen del inventario; el costo es el del
  /// inventario (null si no tiene) y el PVP se calcula con el factor por defecto.
  static RepuestoRegistradoEntity repuestoDesdeInventario(ItemInventarioEntity item, {double cantidad = 1}) {
    final unidad = item.unidad.trim();
    const factor = CostoRepuestoService.factorPvpDefecto;
    final costo = item.costoUnitario;
    return RepuestoRegistradoEntity(
      codigo: item.codigo.trim(),
      descripcion: item.descripcion.trim(),
      unidad: unidad.isEmpty ? 'UNIDAD' : unidad.toUpperCase(),
      cantidad: cantidad,
      costoUnitario: costo,
      factorPvp: factor,
      pvpUnitario: CostoRepuestoService.calcularPvp(costo, factor),
    );
  }

  static List<RepuestoRegistradoEntity> repuestosTaller(ProformaEditable m) {
    final lineas = <RepuestoRegistradoEntity>[];
    for (final a in m.actividades) {
      lineas.addAll(a.repuestos.where((r) => r.cantidad > 0));
    }
    lineas.addAll(m.adicionales.where((r) => r.cantidad > 0));
    return lineas;
  }

  static double totalHoras(List<ActividadRegistradaEntity> a) {
    return a.fold(0.0, (suma, act) => suma + act.horasHombre);
  }

  static ProformaEditable agregarActividad(ProformaEditable m, ActividadRegistradaEntity a) {
    final k = _claveActividad(a.codigo);
    if (m.actividades.any((x) => _claveActividad(x.codigo) == k)) return m;
    return ProformaEditable(actividades: [...m.actividades, a], adicionales: m.adicionales);
  }

  static ProformaEditable quitarActividad(ProformaEditable m, int i) {
    if (i < 0 || i >= m.actividades.length) return m;
    final lista = List.of(m.actividades)..removeAt(i);
    return ProformaEditable(actividades: lista, adicionales: m.adicionales);
  }

  static ProformaEditable cambiarHoras(ProformaEditable m, int i, double horas) {
    if (horas < 0 || i < 0 || i >= m.actividades.length) return m;
    final lista = List.of(m.actividades);
    lista[i] = lista[i].copyWith(horasHombre: horas);
    return ProformaEditable(actividades: lista, adicionales: m.adicionales);
  }

  /// Lista de repuestos de un destino (índice de actividad, o [destinoAdicionales]). null si no existe.
  static List<RepuestoRegistradoEntity>? _listaDe(ProformaEditable m, int destino) {
    if (destino == destinoAdicionales) return m.adicionales;
    if (destino < 0 || destino >= m.actividades.length) return null;
    return m.actividades[destino].repuestos;
  }

  static ProformaEditable _conLista(ProformaEditable m, int destino, List<RepuestoRegistradoEntity> nueva) {
    if (destino == destinoAdicionales) {
      return ProformaEditable(actividades: m.actividades, adicionales: nueva);
    }
    final actividades = List.of(m.actividades);
    actividades[destino] = actividades[destino].copyWith(repuestos: nueva);
    return ProformaEditable(actividades: actividades, adicionales: m.adicionales);
  }

  static ProformaEditable agregarRepuesto(ProformaEditable m, int destino, RepuestoRegistradoEntity r) {
    if (r.cantidad <= 0) return m;
    final lista = _listaDe(m, destino);
    if (lista == null) return m;
    final k = _clave(r);
    final nueva = List.of(lista);
    final idx = nueva.indexWhere((x) => _clave(x) == k);
    if (idx >= 0) {
      nueva[idx] = nueva[idx].copyWith(cantidad: nueva[idx].cantidad + r.cantidad);
    } else {
      nueva.add(r);
    }
    return _conLista(m, destino, nueva);
  }

  static ProformaEditable modificarRepuesto(
    ProformaEditable m,
    int destino,
    int linea,
    RepuestoRegistradoEntity r,
  ) {
    final lista = _listaDe(m, destino);
    if (lista == null || linea < 0 || linea >= lista.length) return m;
    final nueva = List.of(lista)..[linea] = r;
    return _conLista(m, destino, nueva);
  }

  static ProformaEditable quitarRepuesto(ProformaEditable m, int destino, int linea) {
    final lista = _listaDe(m, destino);
    if (lista == null || linea < 0 || linea >= lista.length) return m;
    final nueva = List.of(lista)..removeAt(linea);
    return _conLista(m, destino, nueva);
  }

  static RepuestoRegistradoEntity conPrecio(
    RepuestoRegistradoEntity r, {
    double? costo,
    double? factor,
    double? pvp,
  }) {
    final costoFinal = costo ?? r.costoUnitario;
    if (pvp != null) {
      final factorFinal = CostoRepuestoService.calcularFactor(costoFinal, pvp) ?? r.factorPvp;
      return r.copyWith(costoUnitario: costoFinal, factorPvp: factorFinal, pvpUnitario: pvp);
    }
    final factorFinal = factor ?? r.factorPvp;
    final pvpFinal = CostoRepuestoService.calcularPvp(costoFinal, factorFinal) ?? r.pvpUnitario;
    return r.copyWith(costoUnitario: costoFinal, factorPvp: factorFinal, pvpUnitario: pvpFinal);
  }

  static ActividadRegistradaEntity actividadDesdeCatalogo(ActividadCatalogoEntity c, {double? horas}) {
    final repuestos = [
      for (final i in c.itemsInternos)
        RepuestoRegistradoEntity(
          codigo: i.codigo,
          descripcion: i.descripcion,
          unidad: i.unidad,
          cantidad: i.cantidad,
          costoUnitario: i.costoUnitario,
          factorPvp: i.factorPvp,
          pvpUnitario: i.pvpUnitario,
        ),
    ];
    String cantidad(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();
    final incluye = c.itemsInternos.isEmpty
        ? null
        : 'Incluye: ${c.itemsInternos.map((i) => '${cantidad(i.cantidad)} ${i.descripcion}').join(', ')}.';
    return ActividadRegistradaEntity(
      codigo: c.codigo,
      nombre: c.nombre,
      horasHombre: horas ?? c.horasHombre ?? 0,
      observacion: '',
      incluye: incluye,
      repuestos: repuestos,
    );
  }
}
