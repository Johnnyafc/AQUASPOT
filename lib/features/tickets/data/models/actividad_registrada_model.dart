// lib/features/tickets/data/models/actividad_registrada_model.dart
import '../../domain/entities/actividad_registrada_entity.dart';
import 'repuesto_registrado_model.dart';

class ActividadRegistradaModel extends ActividadRegistradaEntity {
  const ActividadRegistradaModel({
    required super.codigo,
    required super.nombre,
    required super.horasHombre,
    required super.observacion,
    super.fotosUrls = const [],
    super.incluye,
    super.repuestos = const [],
  });

  factory ActividadRegistradaModel.fromJson(Map<String, dynamic> json) {
    return ActividadRegistradaModel(
      codigo: json['codigo'] as String? ?? '',
      nombre: json['nombre'] as String? ?? '',
      horasHombre: (json['horasHombre'] as num?)?.toDouble() ?? 0.0,
      observacion: json['observacion'] as String? ?? '',
      fotosUrls: List<String>.from(json['fotosUrls'] ?? []),
      incluye: json['incluye'] as String?,
      repuestos: (json['repuestos'] as List<dynamic>?)
              ?.map((e) => RepuestoRegistradoModel.fromMap(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
    );
  }

  factory ActividadRegistradaModel.fromMap(Map<String, dynamic> map) =>
      ActividadRegistradaModel.fromJson(map);

  factory ActividadRegistradaModel.fromEntity(ActividadRegistradaEntity entity) {
    return ActividadRegistradaModel(
      codigo: entity.codigo,
      nombre: entity.nombre,
      horasHombre: entity.horasHombre,
      observacion: entity.observacion,
      fotosUrls: entity.fotosUrls,
      incluye: entity.incluye,
      repuestos: entity.repuestos,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'codigo': codigo,
      'nombre': nombre,
      'horasHombre': horasHombre,
      'observacion': observacion,
      'fotosUrls': fotosUrls,
      'incluye': incluye,
      'repuestos': repuestos
          .map((r) => RepuestoRegistradoModel.fromEntity(r).toMap())
          .toList(),
    };
  }

  Map<String, dynamic> toMap() => toJson();
}
