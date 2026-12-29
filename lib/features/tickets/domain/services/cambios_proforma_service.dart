// lib/features/tickets/domain/services/cambios_proforma_service.dart
//
// Diferencias de la proforma editable que CambioMaterialEntity.diferencias
// NO cubre (actividades y precios). Servicio puro Dart.

import '../entities/actividad_registrada_entity.dart';
import '../entities/cambio_material_entity.dart';
import '../entities/repuesto_registrado_entity.dart';

class CambiosProformaService {
  static const double _epsilon = 1e-9;

  static String _clave(String codigo) => codigo.trim().toUpperCase();

  static String _claveRepuesto(RepuestoRegistradoEntity r) =>
      r.codigo.trim().isNotEmpty ? r.codigo.trim().toUpperCase() : r.descripcion.trim().toUpperCase();

  static String _dosDecimales(double v) => v.toStringAsFixed(2);

  static List<CambioMaterialEntity> diferenciasExtra({
    required List<ActividadRegistradaEntity> antesActividades,
    required List<ActividadRegistradaEntity> despuesActividades,
    required List<RepuestoRegistradoEntity> tallerAntes,
    required List<RepuestoRegistradoEntity> tallerDespues,
    required String momento,
    required String usuarioNombre,
    required String usuarioRol,
    required DateTime fecha,
  }) {
    CambioMaterialEntity crear({
      required String lista,
      required String accion,
      required String codigo,
      required String descripcion,
      required String unidad,
      double? cantidadAntes,
      double? cantidadDespues,
      String? detalle,
    }) {
      return CambioMaterialEntity(
        fecha: fecha,
        usuarioNombre: usuarioNombre,
        usuarioRol: usuarioRol,
        accion: accion,
        codigo: codigo,
        descripcion: descripcion,
        unidad: unidad,
        cantidadAntes: cantidadAntes,
        cantidadDespues: cantidadDespues,
        lista: lista,
        momento: momento,
        detalle: detalle,
      );
    }

    final cambios = <CambioMaterialEntity>[];

    // --- Actividades (por código, sin mayúsculas ni espacios) ---
    final antesAct = <String, ActividadRegistradaEntity>{};
    for (final a in antesActividades) {
      antesAct.putIfAbsent(_clave(a.codigo), () => a);
    }
    final despuesAct = <String, ActividadRegistradaEntity>{};
    for (final d in despuesActividades) {
      despuesAct.putIfAbsent(_clave(d.codigo), () => d);
    }

    for (final d in despuesAct.values) {
      final previa = antesAct[_clave(d.codigo)];
      if (previa == null) {
        cambios.add(crear(
          lista: CambioMaterialEntity.listaActividad,
          accion: CambioMaterialEntity.agregoActividad,
          codigo: d.codigo,
          descripcion: d.nombre,
          unidad: 'HH',
          cantidadDespues: d.horasHombre,
        ));
      } else if ((previa.horasHombre - d.horasHombre).abs() > _epsilon) {
        cambios.add(crear(
          lista: CambioMaterialEntity.listaActividad,
          accion: CambioMaterialEntity.cambioHoras,
          codigo: d.codigo,
          descripcion: d.nombre,
          unidad: 'HH',
          cantidadAntes: previa.horasHombre,
          cantidadDespues: d.horasHombre,
        ));
      }
    }

    for (final a in antesAct.values) {
      if (!despuesAct.containsKey(_clave(a.codigo))) {
        cambios.add(crear(
          lista: CambioMaterialEntity.listaActividad,
          accion: CambioMaterialEntity.quitoActividad,
          codigo: a.codigo,
          descripcion: a.nombre,
          unidad: 'HH',
          cantidadAntes: a.horasHombre,
        ));
      }
    }

    // --- Precios de líneas del taller (primera aparición por clave) ---
    final antesTaller = <String, RepuestoRegistradoEntity>{};
    for (final r in tallerAntes) {
      antesTaller.putIfAbsent(_claveRepuesto(r), () => r);
    }
    final vistosDespues = <String>{};
    for (final d in tallerDespues) {
      final k = _claveRepuesto(d);
      if (!vistosDespues.add(k)) continue;
      final previa = antesTaller[k];
      if (previa == null) continue; // línea nueva: lo cubre diferencias()

      final costoAntes = previa.costoUnitario ?? 0.0;
      final costoDespues = d.costoUnitario ?? 0.0;
      final pvpAntes = previa.pvpUnitario ?? 0.0;
      final pvpDespues = d.pvpUnitario ?? 0.0;
      final cambioCosto = (costoAntes - costoDespues).abs() > _epsilon;
      final cambioPvp = (pvpAntes - pvpDespues).abs() > _epsilon;
      if (!cambioCosto && !cambioPvp) continue;

      cambios.add(crear(
        lista: CambioMaterialEntity.listaTaller,
        accion: CambioMaterialEntity.cambioPrecio,
        codigo: d.codigo,
        descripcion: d.descripcion,
        unidad: d.unidad,
        cantidadAntes: previa.cantidad,
        cantidadDespues: d.cantidad,
        detalle:
            'Costo ${_dosDecimales(costoAntes)} → ${_dosDecimales(costoDespues)} · PVP ${_dosDecimales(pvpAntes)} → ${_dosDecimales(pvpDespues)}',
      ));
    }

    return cambios;
  }
}
