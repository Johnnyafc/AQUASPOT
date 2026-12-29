// lib/features/tickets/data/models/origen_inspeccion_model.dart
//
// Conversión Firestore ↔ OrigenInspeccion (mapa "origenInspeccion" dentro de
// "mantenimientoInterno" del ticket). Tolerante: campos faltantes → vacíos; baja
// con motivo desconocido → otro; fechas Timestamp, DateTime o texto ISO.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/origen_inspeccion.dart';

class OrigenInspeccionModel {
  /// Mapa para Firestore. Las fechas de las bajas van como Timestamp.
  static Map<String, dynamic> toJson(OrigenInspeccion o) => {
        'activoTipo': o.activoTipo,
        'serie': o.serie,
        'componentes': [for (final c in o.componentes) _componenteAJson(c)],
      };

  /// Origen a partir del mapa guardado. No lanza: lo que falta queda vacío.
  static OrigenInspeccion fromJson(Map<String, dynamic> json) => OrigenInspeccion(
        activoTipo: _texto(json['activoTipo']),
        serie: _texto(json['serie']),
        componentes: [
          for (final bruto in _lista(json['componentes']))
            if (bruto is Map) _componenteDesdeJson(bruto),
        ],
      );

  static Map<String, dynamic> _componenteAJson(ComponenteInspeccion c) => {
        'movimientoId': c.movimientoId,
        'movimientoCodigo': c.movimientoCodigo,
        'itemId': c.itemId,
        'nombre': c.nombre,
        'seccion': c.seccion,
        'estado': c.estado,
        'comentario': c.comentario,
        if (c.baja != null) 'baja': _bajaAJson(c.baja!),
      };

  static Map<String, dynamic> _bajaAJson(BajaComponente b) => {
        'motivo': b.motivo.clave,
        'nota': b.nota,
        'porNombre': b.porNombre,
        'fecha': Timestamp.fromDate(b.fecha),
      };

  static ComponenteInspeccion _componenteDesdeJson(Map<dynamic, dynamic> json) =>
      ComponenteInspeccion(
        movimientoId: _texto(json['movimientoId']),
        movimientoCodigo: _texto(json['movimientoCodigo']),
        itemId: _texto(json['itemId']),
        nombre: _texto(json['nombre']),
        seccion: _texto(json['seccion']),
        estado: _texto(json['estado']),
        comentario: _texto(json['comentario']),
        baja: _bajaDesdeJson(json['baja']),
      );

  static BajaComponente? _bajaDesdeJson(Object? valor) {
    if (valor is! Map) return null;
    return BajaComponente(
      motivo: MotivoBajaComponente.desdeTexto(valor['motivo']) ?? MotivoBajaComponente.otro,
      nota: _texto(valor['nota']),
      porNombre: _texto(valor['porNombre']),
      fecha: _fecha(valor['fecha']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  static List<dynamic> _lista(Object? valor) => valor is List ? valor : const [];

  static String _texto(Object? valor) => valor is String ? valor : '';

  static DateTime? _fecha(Object? valor) {
    if (valor is Timestamp) return valor.toDate();
    if (valor is DateTime) return valor;
    if (valor is String) return DateTime.tryParse(valor);
    return null;
  }
}
