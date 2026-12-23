// lib/features/maquinaria/domain/entities/opciones_retorno.dart
//
// Series que están en camaronera y pueden regresar, por tipo de activo
// (máquina, caracol o contador), ordenadas alfabéticamente sin distinguir
// mayúsculas. Dominio puro.

import 'package:equatable/equatable.dart';

class OpcionesRetorno extends Equatable {
  final List<String> maquinas;
  final List<String> caracoles;
  final List<String> contadores;

  const OpcionesRetorno({
    this.maquinas = const [],
    this.caracoles = const [],
    this.contadores = const [],
  });

  @override
  List<Object?> get props => [maquinas, caracoles, contadores];
}
