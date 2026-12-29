// lib/features/tickets/domain/entities/actividad_mantenimiento.dart
//
// 🛠️ Actividad de la EVALUACIÓN TÉCNICA de un mantenimiento interno, tal
// como se va armando en pantalla: viene del Plan Maestro, del Plan
// preventivo o es una actividad NUEVA (código NUEVA-01…, solo en este
// ticket) y es modificable: horas hombre, observación, fotos y UNA sola
// lista de repuestos (no hay propuesta comercial).

import 'package:equatable/equatable.dart';
import 'archivo_adjunto.dart';
import 'repuesto_registrado_entity.dart';

class ActividadMantenimiento extends Equatable {
  final String codigo;
  final String nombre;
  final double horasHombre;
  final String observacion;
  final List<RepuestoRegistradoEntity> repuestos;
  final List<ArchivoAdjunto> fotos; // todas (los bytes van al informe)
  /// URL de cada foto, en la misma posición que [fotos]. Vacía o ausente = aún
  /// no se sube (se suben varias a la vez: pueden quedar huecos si una falla).
  final List<String> fotosUrls;

  const ActividadMantenimiento({
    required this.codigo,
    required this.nombre,
    this.horasHombre = 0,
    this.observacion = '',
    this.repuestos = const [],
    this.fotos = const [],
    this.fotosUrls = const [],
  });

  bool fotoSubida(int j) => j < fotosUrls.length && fotosUrls[j].isNotEmpty;

  ActividadMantenimiento conFotoSubida(int j, String url) => copyWith(
        fotosUrls: [...fotosUrls, for (var n = fotosUrls.length; n <= j; n++) '']..[j] = url,
      );

  ActividadMantenimiento copyWith({
    String? nombre,
    double? horasHombre,
    String? observacion,
    List<RepuestoRegistradoEntity>? repuestos,
    List<ArchivoAdjunto>? fotos,
    List<String>? fotosUrls,
  }) {
    return ActividadMantenimiento(
      codigo: codigo,
      nombre: nombre ?? this.nombre,
      horasHombre: horasHombre ?? this.horasHombre,
      observacion: observacion ?? this.observacion,
      repuestos: repuestos ?? this.repuestos,
      fotos: fotos ?? this.fotos,
      fotosUrls: fotosUrls ?? this.fotosUrls,
    );
  }

  @override
  List<Object?> get props => [codigo, nombre, horasHombre, observacion, repuestos, fotos, fotosUrls];
}
