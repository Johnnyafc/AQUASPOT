// lib/features/asistencia_sitio/data/models/asistencia_sitio_evaluacion_model.dart
//
// Conversión Map/Firestore ⇄ AsistenciaSitioEvaluacion.
// Serializa y restaura de forma íntegra todos los datos operativos y los snapshots
// inmutables de tarifas, camaronera y comidas por defecto.

import '../../domain/entities/asistencia_sitio_evaluacion_entity.dart';
import '../../domain/entities/sector_asistencia_entity.dart';
import '../../domain/entities/tarifas_asistencia_entity.dart';

double? _n(dynamic v) => v is num ? v.toDouble() : null;

class AsistenciaSitioEvaluacionModel {
  static Map<String, dynamic> toMap(AsistenciaSitioEvaluacion entity) => {
        'equipo': entity.equipo,
        'sectorId': entity.sectorId,
        'sectorNombre': entity.sectorNombre,
        'camaroneraNombre': entity.camaroneraNombre,
        'numeroTecnicos': entity.numeroTecnicos,
        'numeroDias': entity.numeroDias,
        'horasViaje': entity.horasViaje,
        'km': entity.km,
        'peajes': entity.peajes,
        'incluyeDesayuno': entity.incluyeDesayuno,
        'incluyeAlmuerzo': entity.incluyeAlmuerzo,
        'incluyeMerienda': entity.incluyeMerienda,
        'tarifasSnapshot': {
          for (final entry in entity.tarifasSnapshot.entries)
            entry.key.name: {
              'costo': entry.value.costo,
              'pvp': entry.value.pvp,
              'unidad': entry.value.unidad,
              'descripcion': entry.value.descripcion,
            },
        },
        'camaroneraSnapshot': entity.camaroneraSnapshot == null
            ? null
            : {
                'nombre': entity.camaroneraSnapshot!.nombre,
                'kmIdaVuelta': entity.camaroneraSnapshot!.kmIdaVuelta,
                'minutosIdaVuelta': entity.camaroneraSnapshot!.minutosIdaVuelta,
                'peajes': entity.camaroneraSnapshot!.peajes,
                'latitud': entity.camaroneraSnapshot!.latitud,
                'longitud': entity.camaroneraSnapshot!.longitud,
                'activa': entity.camaroneraSnapshot!.activa,
              },
        'comidasPorDefectoSnapshot': {
          'desayuno': entity.comidasPorDefectoSnapshot.desayuno,
          'almuerzo': entity.comidasPorDefectoSnapshot.almuerzo,
          'merienda': entity.comidasPorDefectoSnapshot.merienda,
        },
        'totalCosto': entity.totalCosto,
        'totalPvp': entity.totalPvp,
      };

  static AsistenciaSitioEvaluacion? fromMap(dynamic raw) {
    if (raw is! Map) return null;
    final m = Map<String, dynamic>.from(raw);

    final tarifasRaw = m['tarifasSnapshot'];
    final tarifas = <RubroAsistencia, TarifaRubro>{};
    if (tarifasRaw is Map) {
      for (final r in RubroAsistencia.values) {
        final tr = tarifasRaw[r.name];
        if (tr is Map) {
          tarifas[r] = TarifaRubro(
            costo: _n(tr['costo']),
            pvp: _n(tr['pvp']),
            unidad: tr['unidad'] as String? ?? r.unidadPorDefecto,
            descripcion: tr['descripcion'] as String? ?? r.etiqueta,
          );
        }
      }
    }

    CamaroneraAsistencia? cam;
    final camRaw = m['camaroneraSnapshot'];
    if (camRaw is Map) {
      cam = CamaroneraAsistencia(
        nombre: camRaw['nombre'] as String? ?? '',
        kmIdaVuelta: _n(camRaw['kmIdaVuelta']),
        minutosIdaVuelta: _n(camRaw['minutosIdaVuelta']),
        peajes: _n(camRaw['peajes']),
        latitud: _n(camRaw['latitud']),
        longitud: _n(camRaw['longitud']),
        activa: camRaw['activa'] as bool? ?? true,
      );
    }

    ComidasPorDefecto com = const ComidasPorDefecto();
    final comRaw = m['comidasPorDefectoSnapshot'];
    if (comRaw is Map) {
      com = ComidasPorDefecto(
        desayuno: comRaw['desayuno'] as bool? ?? false,
        almuerzo: comRaw['almuerzo'] as bool? ?? false,
        merienda: comRaw['merienda'] as bool? ?? false,
      );
    }

    return AsistenciaSitioEvaluacion(
      equipo: m['equipo'] as String? ?? '',
      sectorId: m['sectorId'] as String? ?? '',
      sectorNombre: m['sectorNombre'] as String? ?? '',
      camaroneraNombre: m['camaroneraNombre'] as String? ?? '',
      numeroTecnicos: (m['numeroTecnicos'] as num?)?.toInt() ?? 1,
      numeroDias: (m['numeroDias'] as num?)?.toDouble() ?? 1.0,
      horasViaje: _n(m['horasViaje']) ?? 0.0,
      km: _n(m['km']) ?? 0.0,
      peajes: _n(m['peajes']) ?? 0.0,
      incluyeDesayuno: m['incluyeDesayuno'] as bool? ?? false,
      incluyeAlmuerzo: m['incluyeAlmuerzo'] as bool? ?? false,
      incluyeMerienda: m['incluyeMerienda'] as bool? ?? false,
      tarifasSnapshot: tarifas,
      camaroneraSnapshot: cam,
      comidasPorDefectoSnapshot: com,
      totalCosto: _n(m['totalCosto']) ?? 0.0,
      totalPvp: _n(m['totalPvp']) ?? 0.0,
    );
  }

  static Map<String, dynamic> toJson(AsistenciaSitioEvaluacion entity) => toMap(entity);
  static AsistenciaSitioEvaluacion? fromJson(dynamic raw) => fromMap(raw);
}
