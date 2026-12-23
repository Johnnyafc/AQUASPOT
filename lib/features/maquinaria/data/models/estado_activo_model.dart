// lib/features/maquinaria/data/models/estado_activo_model.dart
//
// Conversión entre EstadoActivo y su documento de Firestore (estado_maquinaria).
// Es la única capa que conoce las claves del documento.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/estado_activo.dart';

class EstadoActivoModel {
  /// Documento de Firestore del estado. Omite los campos nulos: se guarda con
  /// merge y así no pisa el horómetro anterior.
  static Map<String, dynamic> aFirestore(EstadoActivo e) {
    final actualizado = e.actualizadoEn;
    return {
      'serie': e.serie,
      'tipo': e.tipo.name,
      'ubicacion': e.ubicacion.name,
      if (e.camaronera != null) 'camaronera': e.camaronera,
      if (e.ultimoHorometro != null) 'ultimoHorometro': e.ultimoHorometro,
      if (e.ultimoMovimientoId != null) 'ultimoMovimientoId': e.ultimoMovimientoId,
      if (e.ultimoMovimientoCodigo != null) 'ultimoMovimientoCodigo': e.ultimoMovimientoCodigo,
      if (actualizado != null) 'actualizadoEn': Timestamp.fromDate(actualizado),
      // Solo se escriben si existen: así un movimiento (merge) no pisa lo que fijó el supervisor.
      if (e.disponible != null) 'disponible': e.disponible,
      if (e.disponibilidadMotivo != null) 'disponibilidadMotivo': e.disponibilidadMotivo,
      if (e.disponibilidadPor != null) 'disponibilidadPor': e.disponibilidadPor,
      if (e.disponibilidadEn != null) 'disponibilidadEn': Timestamp.fromDate(e.disponibilidadEn!),
    };
  }

  /// Estado a partir del documento. Tolerante a campos faltantes: una serie
  /// faltante queda vacía; un tipo o una ubicación desconocidos toman el valor
  /// por defecto (máquina y taller).
  static EstadoActivo desdeFirestore(Map<String, dynamic> d) {
    return EstadoActivo(
      serie: _texto(d['serie']),
      tipo: _tipo(d['tipo']),
      ubicacion: _ubicacion(d['ubicacion']),
      camaronera: _textoOpcional(d['camaronera']),
      ultimoHorometro: _numero(d['ultimoHorometro']),
      ultimoMovimientoId: _textoOpcional(d['ultimoMovimientoId']),
      ultimoMovimientoCodigo: _textoOpcional(d['ultimoMovimientoCodigo']),
      actualizadoEn: _fecha(d['actualizadoEn']),
      disponible: d['disponible'] is bool ? d['disponible'] as bool : null,
      disponibilidadMotivo: _textoOpcional(d['disponibilidadMotivo']),
      disponibilidadPor: _textoOpcional(d['disponibilidadPor']),
      disponibilidadEn: _fecha(d['disponibilidadEn']),
      recepcionPendiente: d['recepcionPendiente'] == true,
    );
  }

  static TipoActivoMaquinaria _tipo(Object? valor) {
    for (final t in TipoActivoMaquinaria.values) {
      if (t.name == valor) return t;
    }
    return TipoActivoMaquinaria.maquina;
  }

  static UbicacionActivo _ubicacion(Object? valor) {
    for (final u in UbicacionActivo.values) {
      if (u.name == valor) return u;
    }
    return UbicacionActivo.taller;
  }

  static String _texto(Object? valor) => valor is String ? valor : '';

  static String? _textoOpcional(Object? valor) => valor is String ? valor : null;

  static double? _numero(Object? valor) => valor is num ? valor.toDouble() : null;

  static DateTime? _fecha(Object? valor) {
    if (valor is Timestamp) return valor.toDate();
    if (valor is DateTime) return valor;
    if (valor is String) return DateTime.tryParse(valor);
    return null;
  }
}
