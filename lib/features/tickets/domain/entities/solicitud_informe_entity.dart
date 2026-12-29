// lib/features/tickets/domain/entities/solicitud_informe_entity.dart

import 'package:equatable/equatable.dart';

/// Pedido del informe técnico (o de la Orden de trabajo) al servidor: campo
/// `solicitudInforme` del ticket, con los textos ya formateados. La Function
/// genera el PDF una vez por cada [id] nuevo; las versiones de la app que suben
/// su propio PDF no escriben este campo.
class SolicitudInformeEntity extends Equatable {
  final String id;
  final String titulo;
  final List<({String etiqueta, String valor})> datos;
  final List<HallazgoInforme> hallazgos; // vacío en la Orden de trabajo
  final String tituloActividades;
  final List<ActividadInforme> actividades;
  final String? nota;
  final String firma;

  const SolicitudInformeEntity({
    required this.id,
    required this.titulo,
    required this.datos,
    this.hallazgos = const [],
    required this.tituloActividades,
    required this.actividades,
    this.nota,
    required this.firma,
  });

  @override
  List<Object?> get props => [id, titulo, datos, hallazgos, tituloActividades, actividades, nota, firma];
}

class HallazgoInforme extends Equatable {
  final String texto;
  final List<String> fotosUrls;

  const HallazgoInforme({required this.texto, this.fotosUrls = const []});

  @override
  List<Object?> get props => [texto, fotosUrls];
}

class ActividadInforme extends Equatable {
  final String nombre;
  final String incluye;
  final String observacion;
  final List<String> fotosUrls;

  const ActividadInforme({required this.nombre, this.incluye = '', this.observacion = '', this.fotosUrls = const []});

  @override
  List<Object?> get props => [nombre, incluye, observacion, fotosUrls];
}
