import 'package:equatable/equatable.dart';

enum CategoriaFiltroDashboard {
  marca,
  equipo,
  requerimiento,
  sede,
  garantia,
  estado,
}

class ValoresFiltroDashboard extends Equatable {
  final String marca;
  final String equipo;
  final String requerimiento;
  final String sede;
  final String garantia;
  final String estado;

  /// Fecha de creación del ticket.
  final DateTime? fecha;

  /// Fecha de la última modificación (último evento del historial).
  final DateTime? fechaModificacion;

  /// Código interno del estado (p. ej. `entrega`): sirve para saber si el ticket ya pasó por
  /// Proceso de Trabajo sin depender de la etiqueta que se muestra.
  final String estadoCodigo;

  const ValoresFiltroDashboard({
    required this.marca,
    required this.equipo,
    required this.requerimiento,
    required this.sede,
    this.garantia = '',
    required this.estado,
    this.fecha,
    this.fechaModificacion,
    this.estadoCodigo = '',
  });

  String de(CategoriaFiltroDashboard c) {
    switch (c) {
      case CategoriaFiltroDashboard.marca:
        return marca;
      case CategoriaFiltroDashboard.equipo:
        return equipo;
      case CategoriaFiltroDashboard.requerimiento:
        return requerimiento;
      case CategoriaFiltroDashboard.sede:
        return sede;
      case CategoriaFiltroDashboard.garantia:
        return garantia;
      case CategoriaFiltroDashboard.estado:
        return estado;
    }
  }

  @override
  List<Object?> get props => [
        marca,
        equipo,
        requerimiento,
        sede,
        garantia,
        estado,
        fecha,
        fechaModificacion,
        estadoCodigo,
      ];
}

class FiltroDashboard extends Equatable {
  final Map<CategoriaFiltroDashboard, Set<String>> seleccion;

  const FiltroDashboard({this.seleccion = const {}});

  static const vacio = FiltroDashboard();

  Set<String> valores(CategoriaFiltroDashboard c) => seleccion[c] ?? const {};

  bool get sinFiltros => seleccion.values.every((s) => s.isEmpty);

  int get categoriasActivas =>
      seleccion.values.where((s) => s.isNotEmpty).length;

  FiltroDashboard conValores(CategoriaFiltroDashboard c, Set<String> v) {
    final nueva = Map<CategoriaFiltroDashboard, Set<String>>.from(seleccion);
    if (v.isEmpty) {
      nueva.remove(c);
    } else {
      nueva[c] = Set<String>.unmodifiable(v);
    }
    return FiltroDashboard(seleccion: Map.unmodifiable(nueva));
  }

  FiltroDashboard alternar(CategoriaFiltroDashboard c, String valor) {
    final actual = valores(c);
    final nueva = Set<String>.from(actual);
    if (nueva.contains(valor)) {
      nueva.remove(valor);
    } else {
      nueva.add(valor);
    }
    return conValores(c, nueva);
  }

  @override
  List<Object?> get props => [seleccion];
}
