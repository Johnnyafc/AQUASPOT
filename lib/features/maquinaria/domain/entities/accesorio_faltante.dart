// lib/features/maquinaria/domain/entities/accesorio_faltante.dart
//
// Accesorio que volvió con menos piezas de las que salieron (se anota en el retorno) y la
// revisión de Logística que lo da por visto. Dominio puro.

import 'package:equatable/equatable.dart';

class AccesorioFaltante extends Equatable {
  final String itemId;
  final String nombre;
  final int salieron;
  final int vuelven;

  const AccesorioFaltante({
    required this.itemId,
    required this.nombre,
    required this.salieron,
    required this.vuelven,
  });

  /// Piezas que no regresaron.
  int get faltan => salieron - vuelven;

  @override
  List<Object?> get props => [itemId, nombre, salieron, vuelven];
}

/// Quién de Logística marcó los accesorios faltantes de un retorno como revisados.
class RevisionAccesorios extends Equatable {
  final String porUid;
  final String porNombre;
  final DateTime fecha;

  const RevisionAccesorios({required this.porUid, required this.porNombre, required this.fecha});

  @override
  List<Object?> get props => [porUid, porNombre, fecha];
}
