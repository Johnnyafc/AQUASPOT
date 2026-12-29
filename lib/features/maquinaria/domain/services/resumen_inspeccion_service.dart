// lib/features/maquinaria/domain/services/resumen_inspeccion_service.dart
//
// Conteo de la inspección por estado (buenos, malos, no operativos y sin
// revisar) para las secciones aplicables. Solo cuenta los ítems de esas
// secciones (blueprint 1a, sección 3). Servicio puro Dart.

import 'package:equatable/equatable.dart';

import '../entities/estado_item.dart';
import '../entities/respuesta_item.dart';
import 'checklist_maquinaria_service.dart';

class ResumenInspeccion extends Equatable {
  final int buenos;
  final int malos;
  final int noOperativos;
  final int sinRevisar;

  const ResumenInspeccion({
    required this.buenos,
    required this.malos,
    required this.noOperativos,
    required this.sinRevisar,
  });

  /// malos + noOperativos.
  int get hallazgos => malos + noOperativos;

  @override
  List<Object?> get props => [buenos, malos, noOperativos, sinRevisar];
}

class ResumenInspeccionService {
  static ResumenInspeccion contar(List<SeccionAplicable> s, Map<String, RespuestaItem> r) {
    var buenos = 0;
    var malos = 0;
    var noOperativos = 0;
    var sinRevisar = 0;
    for (final seccion in s) {
      for (final item in seccion.items) {
        final estado = r[item.id]?.estado;
        if (estado == null) {
          sinRevisar++;
        } else if (estado == EstadoItem.buenEstado) {
          buenos++;
        } else if (estado == EstadoItem.malEstadoOperativo) {
          malos++;
        } else {
          noOperativos++;
        }
      }
    }
    return ResumenInspeccion(
      buenos: buenos,
      malos: malos,
      noOperativos: noOperativos,
      sinRevisar: sinRevisar,
    );
  }
}
