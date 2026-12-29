// lib/features/asistencia_sitio/domain/entities/asistencia_sitio_evaluacion_entity.dart
//
// 📍 Entidad de Asistencia en Sitio asociada a una Evaluación Técnica.
// Guarda las variables operativas (técnicos, días, horas de viaje, km, peajes, comidas)
// junto con snapshots inmutables de las tarifas y la camaronera seleccionada para
// garantizar inmutabilidad histórica en costos y precios de venta (PVP).

import 'package:equatable/equatable.dart';

import 'sector_asistencia_entity.dart';
import 'tarifas_asistencia_entity.dart';

class LineaCalculoAsistencia extends Equatable {
  final RubroAsistencia rubro;
  final String unidad;
  final double cantidad;
  final double costoUnitario;
  final double costoTotal;
  final double pvpUnitario;
  final double pvpTotal;

  const LineaCalculoAsistencia({
    required this.rubro,
    required this.unidad,
    required this.cantidad,
    required this.costoUnitario,
    required this.costoTotal,
    required this.pvpUnitario,
    required this.pvpTotal,
  });

  @override
  List<Object?> get props => [
        rubro,
        unidad,
        cantidad,
        costoUnitario,
        costoTotal,
        pvpUnitario,
        pvpTotal,
      ];
}

class DesgloseAsistenciaSitio extends Equatable {
  final List<LineaCalculoAsistencia> lineas;
  final double totalCosto;
  final double totalPvp;

  const DesgloseAsistenciaSitio({
    required this.lineas,
    required this.totalCosto,
    required this.totalPvp,
  });

  @override
  List<Object?> get props => [lineas, totalCosto, totalPvp];
}

class AsistenciaSitioEvaluacion extends Equatable {
  final String equipo; // 'Cosechadora' | 'Contador'
  final String sectorId;
  final String sectorNombre;
  final String camaroneraNombre;
  final int numeroTecnicos;
  final double numeroDias; // admite decimales: 0.5 = medio día
  final double horasViaje;
  final double km;
  final double peajes;
  final bool incluyeDesayuno;
  final bool incluyeAlmuerzo;
  final bool incluyeMerienda;

  // Snapshots inmutables para preservar costos históricos
  final Map<RubroAsistencia, TarifaRubro> tarifasSnapshot;
  final CamaroneraAsistencia? camaroneraSnapshot;
  final ComidasPorDefecto comidasPorDefectoSnapshot;
  final double totalCosto;
  final double totalPvp;

  const AsistenciaSitioEvaluacion({
    required this.equipo,
    required this.sectorId,
    required this.sectorNombre,
    required this.camaroneraNombre,
    this.numeroTecnicos = 1,
    this.numeroDias = 1.0,
    this.horasViaje = 0.0,
    this.km = 0.0,
    this.peajes = 0.0,
    this.incluyeDesayuno = false,
    this.incluyeAlmuerzo = false,
    this.incluyeMerienda = false,
    this.tarifasSnapshot = const {},
    this.camaroneraSnapshot,
    this.comidasPorDefectoSnapshot = const ComidasPorDefecto(),
    this.totalCosto = 0.0,
    this.totalPvp = 0.0,
  });

  AsistenciaSitioEvaluacion copyWith({
    String? equipo,
    String? sectorId,
    String? sectorNombre,
    String? camaroneraNombre,
    int? numeroTecnicos,
    double? numeroDias,
    double? horasViaje,
    double? km,
    double? peajes,
    bool? incluyeDesayuno,
    bool? incluyeAlmuerzo,
    bool? incluyeMerienda,
    Map<RubroAsistencia, TarifaRubro>? tarifasSnapshot,
    CamaroneraAsistencia? camaroneraSnapshot,
    ComidasPorDefecto? comidasPorDefectoSnapshot,
    double? totalCosto,
    double? totalPvp,
  }) {
    return AsistenciaSitioEvaluacion(
      equipo: equipo ?? this.equipo,
      sectorId: sectorId ?? this.sectorId,
      sectorNombre: sectorNombre ?? this.sectorNombre,
      camaroneraNombre: camaroneraNombre ?? this.camaroneraNombre,
      numeroTecnicos: numeroTecnicos ?? this.numeroTecnicos,
      numeroDias: numeroDias ?? this.numeroDias,
      horasViaje: horasViaje ?? this.horasViaje,
      km: km ?? this.km,
      peajes: peajes ?? this.peajes,
      incluyeDesayuno: incluyeDesayuno ?? this.incluyeDesayuno,
      incluyeAlmuerzo: incluyeAlmuerzo ?? this.incluyeAlmuerzo,
      incluyeMerienda: incluyeMerienda ?? this.incluyeMerienda,
      tarifasSnapshot: tarifasSnapshot ?? this.tarifasSnapshot,
      camaroneraSnapshot: camaroneraSnapshot ?? this.camaroneraSnapshot,
      comidasPorDefectoSnapshot: comidasPorDefectoSnapshot ?? this.comidasPorDefectoSnapshot,
      totalCosto: totalCosto ?? this.totalCosto,
      totalPvp: totalPvp ?? this.totalPvp,
    );
  }

  @override
  List<Object?> get props => [
        equipo,
        sectorId,
        sectorNombre,
        camaroneraNombre,
        numeroTecnicos,
        numeroDias,
        horasViaje,
        km,
        peajes,
        incluyeDesayuno,
        incluyeAlmuerzo,
        incluyeMerienda,
        tarifasSnapshot,
        camaroneraSnapshot,
        comidasPorDefectoSnapshot,
        totalCosto,
        totalPvp,
      ];
}
