// lib/features/asistencia_sitio/domain/entities/tarifas_asistencia_entity.dart
//
// 💲 TARIFAS de asistencia en sitio de un equipo (costo y PVP por unidad de
// cada rubro). Se guardan en Firestore `tarifas_asistencia/{equipo}`.

import 'package:equatable/equatable.dart';

enum RubroAsistencia { horaHombre, desayuno, almuerzo, merienda, peaje, vehiculoDia, vehiculoKm }

extension RubroAsistenciaX on RubroAsistencia {
  String get etiqueta => switch (this) {
        RubroAsistencia.horaHombre => 'Mano de obra: tiempo de viaje',
        RubroAsistencia.desayuno => 'Desayuno',
        RubroAsistencia.almuerzo => 'Almuerzo',
        RubroAsistencia.merienda => 'Merienda',
        RubroAsistencia.peaje => 'Peaje',
        RubroAsistencia.vehiculoDia => 'Camioneta por día',
        RubroAsistencia.vehiculoKm => 'Camioneta por km',
      };

  /// Unidad cuando el documento aún no la tiene.
  String get unidadPorDefecto => switch (this) {
        RubroAsistencia.horaHombre => 'HORA/HOMBRE',
        RubroAsistencia.vehiculoDia => 'DIA',
        RubroAsistencia.vehiculoKm => 'KM',
        _ => 'UNIDAD',
      };
}

class TarifaRubro extends Equatable {
  final double? costo;
  final double? pvp;
  final String unidad;
  final String descripcion;

  const TarifaRubro({this.costo, this.pvp, this.unidad = '', this.descripcion = ''});

  @override
  List<Object?> get props => [costo, pvp, unidad, descripcion];
}

class TarifasAsistencia extends Equatable {
  final String equipo;
  final Map<RubroAsistencia, TarifaRubro> rubros;

  /// false si el documento del equipo aún no existe en Firestore.
  final bool existe;

  const TarifasAsistencia({required this.equipo, this.rubros = const {}, this.existe = true});

  const TarifasAsistencia.vacia(this.equipo)
      : rubros = const {},
        existe = false;

  TarifaRubro de(RubroAsistencia r) => rubros[r] ?? TarifaRubro(unidad: r.unidadPorDefecto, descripcion: r.etiqueta);

  @override
  List<Object?> get props => [equipo, rubros, existe];
}
