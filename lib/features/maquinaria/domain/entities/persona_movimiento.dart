// lib/features/maquinaria/domain/entities/persona_movimiento.dart
//
// Persona que reporta o que recibe un movimiento (quien entrega o quien
// recibe el activo). Dominio puro.

import 'package:equatable/equatable.dart';

class PersonaMovimiento extends Equatable {
  final String uid;
  final String nombre;
  final String rol;

  const PersonaMovimiento({required this.uid, required this.nombre, required this.rol});

  PersonaMovimiento copyWith({String? uid, String? nombre, String? rol}) => PersonaMovimiento(
        uid: uid ?? this.uid,
        nombre: nombre ?? this.nombre,
        rol: rol ?? this.rol,
      );

  @override
  List<Object?> get props => [uid, nombre, rol];
}
