// lib/features/maquinaria/domain/services/categoria_activo_service.dart
//
// Reparte los activos en categorías: las máquinas son de alquiler (AQ); un caracol es de
// préstamo (CP) si su serie tiene la capacidad "préstamo" y, si no, de alquiler (AQ); los
// contadores van aparte. Servicio puro Dart: sin Flutter ni Firebase.

import '../entities/categoria_activo.dart';
import '../entities/estado_activo.dart';
import '../entities/fila_estado_activo.dart';
import '../entities/grupo_estado_activos.dart';
import 'capacidades_maquinaria_service.dart';

class CategoriaActivoService {
  /// Categoría de una fila según su tipo y, en los caracoles, si son de préstamo.
  static CategoriaActivo de(FilaEstadoActivo fila, CapacidadesPorSerie capacidades) {
    return switch (fila.tipo) {
      TipoActivoMaquinaria.maquina => CategoriaActivo.maquinasAlquiler,
      TipoActivoMaquinaria.contador => CategoriaActivo.contadores,
      TipoActivoMaquinaria.caracol =>
        CapacidadesMaquinariaService.esPrestamo(capacidades, fila.serie)
            ? CategoriaActivo.caracolesPrestamo
            : CategoriaActivo.caracolesAlquiler,
    };
  }

  /// Cantidad de activos de cada categoría; siempre trae las cuatro (0 si no hay ninguno).
  static Map<CategoriaActivo, int> contar(
    List<FilaEstadoActivo> filas,
    CapacidadesPorSerie capacidades,
  ) {
    final conteo = {for (final categoria in CategoriaActivo.values) categoria: 0};
    for (final fila in filas) {
      final categoria = de(fila, capacidades);
      conteo[categoria] = (conteo[categoria] ?? 0) + 1;
    }
    return conteo;
  }

  /// Grupos con al menos una fila, en el orden de [CategoriaActivo]; dentro de cada grupo se
  /// conserva el orden de las filas recibidas.
  static List<GrupoEstadoActivos> agrupar(
    List<FilaEstadoActivo> filas,
    CapacidadesPorSerie capacidades,
  ) {
    return [
      for (final categoria in CategoriaActivo.values)
        if (filas.any((fila) => de(fila, capacidades) == categoria))
          GrupoEstadoActivos(
            categoria: categoria,
            filas: [
              for (final fila in filas)
                if (de(fila, capacidades) == categoria) fila,
            ],
          ),
    ];
  }
}
