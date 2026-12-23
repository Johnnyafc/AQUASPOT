// lib/features/asistencia_sitio/data/models/asistencia_sitio_models.dart
//
// Conversión Firestore ⇄ entidades de "Sectores y viáticos".
// toJson escribe SOLO los campos editables: lo que se copió del Excel
// (rubrosExcel, totalExcel, promedioCamaronerasExcel, origen…) se conserva
// porque se guarda con merge.

import '../../domain/entities/sector_asistencia_entity.dart';
import '../../domain/entities/tarifas_asistencia_entity.dart';

double? _n(dynamic v) => v is num ? v.toDouble() : null;

Map<String, dynamic> _mapa(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : const {};

class SectorAsistenciaModel {
  static SectorAsistencia fromJson(Map<String, dynamic> j, String id) {
    final v = _mapa(j['valoresSector']);
    final c = _mapa(j['comidasPorDefecto']);
    return SectorAsistencia(
      id: id,
      equipo: j['equipo'] as String? ?? '',
      nombre: j['nombre'] as String? ?? id,
      descripcion: j['descripcion'] as String? ?? '',
      orden: (j['orden'] as num?)?.toInt() ?? 0,
      activo: j['activo'] as bool? ?? true,
      camaroneras: [
        for (final x in (j['camaroneras'] as List? ?? const []))
          if (x is Map)
            CamaroneraAsistencia(
              nombre: x['nombre'] as String? ?? '',
              kmIdaVuelta: _n(x['kmIdaVuelta']),
              minutosIdaVuelta: _n(x['minutosIdaVuelta']),
              peajes: _n(x['peajes']),
              latitud: _n(x['latitud']),
              longitud: _n(x['longitud']),
              activa: x['activa'] as bool? ?? true,
            ),
      ],
      valores: ValoresSector(
        horasViaje: _n(v['horasViaje']),
        desayunos: _n(v['desayunos']),
        almuerzos: _n(v['almuerzos']),
        meriendas: _n(v['meriendas']),
        peajes: _n(v['peajes']),
        diasVehiculo: _n(v['diasVehiculo']),
        km: _n(v['km']),
      ),
      comidas: ComidasPorDefecto(
        desayuno: c['desayuno'] as bool? ?? false,
        almuerzo: c['almuerzo'] as bool? ?? false,
        merienda: c['merienda'] as bool? ?? false,
      ),
      notas: [for (final n in (j['notas'] as List? ?? const [])) if (n is String) n],
    );
  }

  /// Campos editables (sin "activo", que se cambia aparte).
  static Map<String, dynamic> toJson(SectorAsistencia s) => {
        'equipo': s.equipo,
        'nombre': s.nombre,
        'descripcion': s.descripcion,
        'orden': s.orden,
        'camaroneras': [
          for (final c in s.camaroneras)
            {
              'nombre': c.nombre,
              'kmIdaVuelta': c.kmIdaVuelta,
              'minutosIdaVuelta': c.minutosIdaVuelta,
              'peajes': c.peajes,
              'latitud': c.latitud,
              'longitud': c.longitud,
              'activa': c.activa,
            },
        ],
        'valoresSector': {
          'horasViaje': s.valores.horasViaje,
          'desayunos': s.valores.desayunos,
          'almuerzos': s.valores.almuerzos,
          'meriendas': s.valores.meriendas,
          'peajes': s.valores.peajes,
          'diasVehiculo': s.valores.diasVehiculo,
          'km': s.valores.km,
        },
        'comidasPorDefecto': {
          'desayuno': s.comidas.desayuno,
          'almuerzo': s.comidas.almuerzo,
          'merienda': s.comidas.merienda,
        },
        'notas': s.notas,
      };
}

class TarifasAsistenciaModel {
  static TarifasAsistencia fromJson(Map<String, dynamic> j, String equipo) {
    final rubros = <RubroAsistencia, TarifaRubro>{};
    for (final r in RubroAsistencia.values) {
      final m = j[r.name];
      if (m is! Map) continue;
      rubros[r] = TarifaRubro(
        costo: _n(m['costo']),
        pvp: _n(m['pvp']),
        unidad: m['unidad'] as String? ?? r.unidadPorDefecto,
        descripcion: m['descripcion'] as String? ?? r.etiqueta,
      );
    }
    return TarifasAsistencia(equipo: j['equipo'] as String? ?? equipo, rubros: rubros);
  }

  static Map<String, dynamic> toJson(TarifasAsistencia t) => {
        'equipo': t.equipo,
        for (final r in RubroAsistencia.values)
          r.name: {
            'costo': t.de(r).costo,
            'pvp': t.de(r).pvp,
            'unidad': t.de(r).unidad,
            'descripcion': t.de(r).descripcion,
          },
      };
}
