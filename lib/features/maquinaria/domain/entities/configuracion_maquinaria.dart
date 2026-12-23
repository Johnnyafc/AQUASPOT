// lib/features/maquinaria/domain/entities/configuracion_maquinaria.dart
//
// Listas que alimentan el formulario de maquinaria: series de máquinas,
// caracoles y contadores, camaroneras y capacidades por serie. Dominio puro.

import 'package:equatable/equatable.dart';

import '../services/capacidades_maquinaria_service.dart';

class ConfiguracionMaquinaria extends Equatable {
  final List<String> maquinas;
  final List<String> caracoles;
  final List<String> contadores;
  final List<String> camaroneras;
  final CapacidadesPorSerie capacidades;

  const ConfiguracionMaquinaria({
    required this.maquinas,
    required this.caracoles,
    required this.contadores,
    required this.camaroneras,
    required this.capacidades,
  });

  ConfiguracionMaquinaria copyWith({
    List<String>? maquinas,
    List<String>? caracoles,
    List<String>? contadores,
    List<String>? camaroneras,
    CapacidadesPorSerie? capacidades,
  }) =>
      ConfiguracionMaquinaria(
        maquinas: maquinas ?? this.maquinas,
        caracoles: caracoles ?? this.caracoles,
        contadores: contadores ?? this.contadores,
        camaroneras: camaroneras ?? this.camaroneras,
        capacidades: capacidades ?? this.capacidades,
      );

  @override
  List<Object?> get props => [maquinas, caracoles, contadores, camaroneras, capacidades];
}
