// lib/features/asistencia_sitio/domain/entities/sector_asistencia_entity.dart
//
// 📍 SECTOR de asistencia en sitio (Cosechadora, Contador…): sus camaroneras
// con distancia, tiempo y peajes, y los valores por defecto con los que se
// calcula el viático. Se guarda en Firestore `sectores_asistencia`.

import 'package:equatable/equatable.dart';

class CamaroneraAsistencia extends Equatable {
  final String nombre;
  final double? kmIdaVuelta;
  final double? minutosIdaVuelta;
  final double? peajes;
  final bool activa;

  const CamaroneraAsistencia({
    required this.nombre,
    this.kmIdaVuelta,
    this.minutosIdaVuelta,
    this.peajes,
    this.activa = true,
  });

  CamaroneraAsistencia copyWith({
    String? nombre,
    double? Function()? kmIdaVuelta,
    double? Function()? minutosIdaVuelta,
    double? Function()? peajes,
    bool? activa,
  }) {
    return CamaroneraAsistencia(
      nombre: nombre ?? this.nombre,
      kmIdaVuelta: kmIdaVuelta != null ? kmIdaVuelta() : this.kmIdaVuelta,
      minutosIdaVuelta: minutosIdaVuelta != null ? minutosIdaVuelta() : this.minutosIdaVuelta,
      peajes: peajes != null ? peajes() : this.peajes,
      activa: activa ?? this.activa,
    );
  }

  @override
  List<Object?> get props => [nombre, kmIdaVuelta, minutosIdaVuelta, peajes, activa];
}

/// Cantidades por defecto del sector (las del Excel o las que ponga el
/// supervisor). null = sin valor.
class ValoresSector extends Equatable {
  final double? horasViaje;
  final double? desayunos;
  final double? almuerzos;
  final double? meriendas;
  final double? peajes;
  final double? diasVehiculo;
  final double? km;

  const ValoresSector({
    this.horasViaje,
    this.desayunos,
    this.almuerzos,
    this.meriendas,
    this.peajes,
    this.diasVehiculo,
    this.km,
  });

  List<double?> get todos => [horasViaje, desayunos, almuerzos, meriendas, peajes, diasVehiculo, km];

  @override
  List<Object?> get props => todos;
}

class ComidasPorDefecto extends Equatable {
  final bool desayuno;
  final bool almuerzo;
  final bool merienda;

  const ComidasPorDefecto({this.desayuno = false, this.almuerzo = false, this.merienda = false});

  @override
  List<Object?> get props => [desayuno, almuerzo, merienda];
}

class SectorAsistencia extends Equatable {
  /// Id del documento (vacío = aún no guardado).
  final String id;
  final String equipo;
  final String nombre;
  final String descripcion;
  final int orden;
  final bool activo;
  final List<CamaroneraAsistencia> camaroneras;
  final ValoresSector valores;
  final ComidasPorDefecto comidas;
  final List<String> notas;

  const SectorAsistencia({
    this.id = '',
    required this.equipo,
    required this.nombre,
    this.descripcion = '',
    this.orden = 0,
    this.activo = true,
    this.camaroneras = const [],
    this.valores = const ValoresSector(),
    this.comidas = const ComidasPorDefecto(),
    this.notas = const [],
  });

  bool get esNuevo => id.isEmpty;

  List<CamaroneraAsistencia> get camaronerasActivas => [for (final c in camaroneras) if (c.activa) c];

  SectorAsistencia copyWith({
    String? id,
    String? equipo,
    String? nombre,
    String? descripcion,
    int? orden,
    bool? activo,
    List<CamaroneraAsistencia>? camaroneras,
    ValoresSector? valores,
    ComidasPorDefecto? comidas,
    List<String>? notas,
  }) {
    return SectorAsistencia(
      id: id ?? this.id,
      equipo: equipo ?? this.equipo,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      orden: orden ?? this.orden,
      activo: activo ?? this.activo,
      camaroneras: camaroneras ?? this.camaroneras,
      valores: valores ?? this.valores,
      comidas: comidas ?? this.comidas,
      notas: notas ?? this.notas,
    );
  }

  @override
  List<Object?> get props => [id, equipo, nombre, descripcion, orden, activo, camaroneras, valores, comidas, notas];
}
