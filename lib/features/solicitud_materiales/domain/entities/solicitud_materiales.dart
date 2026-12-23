// lib/features/solicitud_materiales/domain/entities/solicitud_materiales.dart
//
// Solicitud de materiales armada a mano (sin ticket): el encabezado del
// formato oficial, las líneas de repuestos y la fecha del momento. Dart puro:
// sin Flutter ni Firebase.

import 'package:equatable/equatable.dart';

/// Datos del encabezado del formato oficial. Todos se llenan a mano y
/// ninguno es obligatorio (la fecha no está aquí: la pone el sistema).
class EncabezadoSolicitud extends Equatable {
  final String revisionTecnica;
  final String centroCosto;
  final String equipo;
  final String proyecto;
  final String cargo;
  final String serie;
  final String consumoTransferencia;

  const EncabezadoSolicitud({
    this.revisionTecnica = '',
    this.centroCosto = '',
    this.equipo = '',
    this.proyecto = '',
    this.cargo = '',
    this.serie = '',
    this.consumoTransferencia = '',
  });

  EncabezadoSolicitud copyWith({
    String? revisionTecnica,
    String? centroCosto,
    String? equipo,
    String? proyecto,
    String? cargo,
    String? serie,
    String? consumoTransferencia,
  }) {
    return EncabezadoSolicitud(
      revisionTecnica: revisionTecnica ?? this.revisionTecnica,
      centroCosto: centroCosto ?? this.centroCosto,
      equipo: equipo ?? this.equipo,
      proyecto: proyecto ?? this.proyecto,
      cargo: cargo ?? this.cargo,
      serie: serie ?? this.serie,
      consumoTransferencia: consumoTransferencia ?? this.consumoTransferencia,
    );
  }

  @override
  List<Object?> get props => [revisionTecnica, centroCosto, equipo, proyecto, cargo, serie, consumoTransferencia];
}

/// Un repuesto pedido. Si [codigo] está vacío es un repuesto "SIN CÓDIGO"
/// (no existe en el inventario).
class LineaSolicitud extends Equatable {
  final String codigo;
  final String descripcion;
  final String unidad;
  final double cantidad;

  /// Stock neto disponible al agregarla (físico menos reservado). Null en los
  /// repuestos sin código.
  final double? stockDisponible;

  const LineaSolicitud({
    required this.codigo,
    required this.descripcion,
    this.unidad = 'UNIDAD',
    this.cantidad = 1,
    this.stockDisponible,
  });

  bool get esSinCodigo => codigo.trim().isEmpty;

  LineaSolicitud copyWith({double? cantidad, double? stockDisponible}) {
    return LineaSolicitud(
      codigo: codigo,
      descripcion: descripcion,
      unidad: unidad,
      cantidad: cantidad ?? this.cantidad,
      stockDisponible: stockDisponible ?? this.stockDisponible,
    );
  }

  @override
  List<Object?> get props => [codigo, descripcion, unidad, cantidad, stockDisponible];
}

/// La solicitud completa lista para el Excel.
class SolicitudMateriales extends Equatable {
  final EncabezadoSolicitud encabezado;
  final DateTime fecha;
  final List<LineaSolicitud> lineas;

  const SolicitudMateriales({
    required this.encabezado,
    required this.fecha,
    required this.lineas,
  });

  @override
  List<Object?> get props => [encabezado, fecha, lineas];
}
