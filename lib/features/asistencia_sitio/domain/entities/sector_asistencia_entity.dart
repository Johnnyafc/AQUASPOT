// lib/features/asistencia_sitio/domain/entities/sector_asistencia_entity.dart
//
// 📍 SECTOR de asistencia en sitio (Cosechadora, Contador…): sus camaroneras
// con distancia, tiempo y peajes, y los valores por defecto con los que se
// calcula el viático. Se guarda en Firestore `sectores_asistencia`.

import 'package:equatable/equatable.dart';

class CamaroneraAsistencia extends Equatable {
  final String? id;
  final String nombre;
  final double? kmIdaVuelta;
  final double? minutosIdaVuelta;
  final double? peajes;
  final double? latitud;
  final double? longitud;
  final bool activa;
  final double? kmIda;
  final double? peajesIda;
  final double? horasConduccionIda;
  final double? hotelPorPersona;
  final String? direccionReferencia;
  final double? desayunos;
  final double? almuerzos;
  final double? meriendas;

  const CamaroneraAsistencia({
    this.id,
    required this.nombre,
    this.kmIdaVuelta,
    this.minutosIdaVuelta,
    this.peajes,
    this.latitud,
    this.longitud,
    this.activa = true,
    this.kmIda,
    this.peajesIda,
    this.horasConduccionIda,
    this.hotelPorPersona,
    this.direccionReferencia,
    this.desayunos,
    this.almuerzos,
    this.meriendas,
  });

  bool get tieneCoordenadas => latitud != null && longitud != null;

  double? get kmIdaEfectivo => kmIda ?? (kmIdaVuelta != null ? kmIdaVuelta! / 2 : null);
  double? get peajesIdaEfectivo => peajesIda ?? (peajes != null ? peajes! / 2 : null);
  double? get horasConduccionIdaEfectivo =>
      horasConduccionIda ?? (minutosIdaVuelta != null ? minutosIdaVuelta! / 60 / 2 : null);

  CamaroneraAsistencia copyWith({
    String? id,
    String? nombre,
    double? Function()? kmIdaVuelta,
    double? Function()? minutosIdaVuelta,
    double? Function()? peajes,
    double? Function()? latitud,
    double? Function()? longitud,
    bool? activa,
    double? Function()? kmIda,
    double? Function()? peajesIda,
    double? Function()? horasConduccionIda,
    double? Function()? hotelPorPersona,
    String? Function()? direccionReferencia,
    double? Function()? desayunos,
    double? Function()? almuerzos,
    double? Function()? meriendas,
  }) {
    return CamaroneraAsistencia(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      kmIdaVuelta: kmIdaVuelta != null ? kmIdaVuelta() : this.kmIdaVuelta,
      minutosIdaVuelta: minutosIdaVuelta != null ? minutosIdaVuelta() : this.minutosIdaVuelta,
      peajes: peajes != null ? peajes() : this.peajes,
      latitud: latitud != null ? latitud() : this.latitud,
      longitud: longitud != null ? longitud() : this.longitud,
      activa: activa ?? this.activa,
      kmIda: kmIda != null ? kmIda() : this.kmIda,
      peajesIda: peajesIda != null ? peajesIda() : this.peajesIda,
      horasConduccionIda: horasConduccionIda != null ? horasConduccionIda() : this.horasConduccionIda,
      hotelPorPersona: hotelPorPersona != null ? hotelPorPersona() : this.hotelPorPersona,
      direccionReferencia: direccionReferencia != null ? direccionReferencia() : this.direccionReferencia,
      desayunos: desayunos != null ? desayunos() : this.desayunos,
      almuerzos: almuerzos != null ? almuerzos() : this.almuerzos,
      meriendas: meriendas != null ? meriendas() : this.meriendas,
    );
  }

  @override
  List<Object?> get props => [
        id,
        nombre,
        kmIdaVuelta,
        minutosIdaVuelta,
        peajes,
        activa,
        latitud,
        longitud,
        kmIda,
        peajesIda,
        horasConduccionIda,
        hotelPorPersona,
        direccionReferencia,
        desayunos,
        almuerzos,
        meriendas,
      ];
}

typedef CamaroneraAsistenciaEntity = CamaroneraAsistencia;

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
