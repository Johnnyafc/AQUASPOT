// lib/features/reportes/domain/entities/filtro_tabla_entity.dart
import 'package:equatable/equatable.dart';

enum TablaReporte { detalle, pendientes }

enum TipoColumna { categoria, fecha, numero }

enum SentidoOrden { ascendente, descendente }

class ColumnaTabla<T> {
  final String id;
  final String titulo;
  final TipoColumna tipo;
  final String Function(T) texto;
  final DateTime? Function(T)? fecha;
  final double? Function(T)? numero;

  const ColumnaTabla({
    required this.id,
    required this.titulo,
    required this.tipo,
    required this.texto,
    this.fecha,
    this.numero,
  });
}

class FiltroColumna extends Equatable {
  final Set<String> valores;
  final DateTime? desde;
  final DateTime? hasta;
  final double? minimo;
  final double? maximo;

  const FiltroColumna({
    this.valores = const {},
    this.desde,
    this.hasta,
    this.minimo,
    this.maximo,
  });

  bool get activo =>
      valores.isNotEmpty ||
      desde != null ||
      hasta != null ||
      minimo != null ||
      maximo != null;

  @override
  List<Object?> get props => [valores, desde, hasta, minimo, maximo];
}

class OrdenColumna extends Equatable {
  final String columnaId;
  final SentidoOrden sentido;

  const OrdenColumna(this.columnaId, this.sentido);

  @override
  List<Object?> get props => [columnaId, sentido];
}

class EstadoFiltrosTabla extends Equatable {
  final Map<String, FiltroColumna> filtros;
  final OrdenColumna? orden;

  const EstadoFiltrosTabla({this.filtros = const {}, this.orden});

  static const vacio = EstadoFiltrosTabla();

  bool get hayFiltros => filtros.values.any((f) => f.activo);

  bool get hayAlgo => hayFiltros || orden != null;

  EstadoFiltrosTabla conFiltro(String columnaId, FiltroColumna? f) {
    final nuevos = Map<String, FiltroColumna>.from(filtros);
    if (f == null || !f.activo) {
      nuevos.remove(columnaId);
    } else {
      nuevos[columnaId] = f;
    }
    return EstadoFiltrosTabla(filtros: nuevos, orden: orden);
  }

  EstadoFiltrosTabla conOrden(OrdenColumna? o) {
    return EstadoFiltrosTabla(filtros: filtros, orden: o);
  }

  @override
  List<Object?> get props => [filtros, orden];
}
