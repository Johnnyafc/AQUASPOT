// lib/features/tickets/domain/entities/origen_inspeccion.dart
//
// Origen de una OT de mantenimiento interno que nace de una inspección de
// maquinaria: el activo (maquina, caracol o contador), su serie y los
// componentes reportados. Cada componente puede llevar una baja (con motivo,
// nota y quién lo dio de baja). Dominio puro: sin Flutter ni Firebase.

import 'package:equatable/equatable.dart';

/// Motivo por el que se da de baja un componente reportado.
enum MotivoBajaComponente {
  falsaAlarma,
  duplicado,
  errorRegistro,
  yaReparado,
  otro;

  /// Texto con el que se guarda en Firestore.
  String get clave => name;

  String get etiqueta => switch (this) {
        MotivoBajaComponente.falsaAlarma => 'Falsa alarma',
        MotivoBajaComponente.duplicado => 'Duplicado',
        MotivoBajaComponente.errorRegistro => 'Error de registro',
        MotivoBajaComponente.yaReparado => 'Ya reparado',
        MotivoBajaComponente.otro => 'Otro',
      };

  /// Lee la clave guardada (el name). Otro valor devuelve null.
  static MotivoBajaComponente? desdeTexto(Object? t) {
    if (t is! String) return null;
    for (final m in MotivoBajaComponente.values) {
      if (m.name == t) return m;
    }
    return null;
  }
}

/// Quién dio de baja un componente, cuándo y por qué.
class BajaComponente extends Equatable {
  final MotivoBajaComponente motivo;
  final String nota;
  final String porNombre;
  final DateTime fecha;

  const BajaComponente({
    required this.motivo,
    required this.nota,
    required this.porNombre,
    required this.fecha,
  });

  BajaComponente copyWith({
    MotivoBajaComponente? motivo,
    String? nota,
    String? porNombre,
    DateTime? fecha,
  }) =>
      BajaComponente(
        motivo: motivo ?? this.motivo,
        nota: nota ?? this.nota,
        porNombre: porNombre ?? this.porNombre,
        fecha: fecha ?? this.fecha,
      );

  @override
  List<Object?> get props => [motivo, nota, porNombre, fecha];
}

/// Un hallazgo de la inspección que quedó reportado en la OT.
class ComponenteInspeccion extends Equatable {
  final String movimientoId;
  final String movimientoCodigo;
  final String itemId;
  final String nombre;

  /// Etiqueta de la sección del checklist (ej. "Sistema hidráulico").
  final String seccion;

  /// Clave de EstadoItem (ej. "malEstadoOperativo").
  final String estado;
  final String comentario;

  /// null = vigente (sigue reportado en la OT).
  final BajaComponente? baja;

  const ComponenteInspeccion({
    required this.movimientoId,
    required this.movimientoCodigo,
    required this.itemId,
    required this.nombre,
    required this.seccion,
    required this.estado,
    this.comentario = '',
    this.baja,
  });

  bool get estaVigente => baja == null;

  ComponenteInspeccion copyWith({
    String? movimientoId,
    String? movimientoCodigo,
    String? itemId,
    String? nombre,
    String? seccion,
    String? estado,
    String? comentario,
    BajaComponente? baja,
    bool quitarBaja = false,
  }) =>
      ComponenteInspeccion(
        movimientoId: movimientoId ?? this.movimientoId,
        movimientoCodigo: movimientoCodigo ?? this.movimientoCodigo,
        itemId: itemId ?? this.itemId,
        nombre: nombre ?? this.nombre,
        seccion: seccion ?? this.seccion,
        estado: estado ?? this.estado,
        comentario: comentario ?? this.comentario,
        baja: quitarBaja ? null : (baja ?? this.baja),
      );

  @override
  List<Object?> get props =>
      [movimientoId, movimientoCodigo, itemId, nombre, seccion, estado, comentario, baja];
}

/// Origen de la OT: activo (maquina | caracol | contador), serie y componentes.
class OrigenInspeccion extends Equatable {
  final String activoTipo;
  final String serie;
  final List<ComponenteInspeccion> componentes;

  const OrigenInspeccion({
    required this.activoTipo,
    required this.serie,
    this.componentes = const [],
  });

  /// Códigos de los movimientos que aportaron componentes (únicos, en orden de aparición).
  List<String> get movimientoCodigos {
    final vistos = <String>{};
    return [
      for (final c in componentes)
        if (vistos.add(c.movimientoCodigo)) c.movimientoCodigo,
    ];
  }

  OrigenInspeccion copyWith({
    String? activoTipo,
    String? serie,
    List<ComponenteInspeccion>? componentes,
  }) =>
      OrigenInspeccion(
        activoTipo: activoTipo ?? this.activoTipo,
        serie: serie ?? this.serie,
        componentes: componentes ?? this.componentes,
      );

  @override
  List<Object?> get props => [activoTipo, serie, componentes];
}
