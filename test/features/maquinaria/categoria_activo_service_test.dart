// test/features/maquinaria/categoria_activo_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/categoria_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/categoria_activo_service.dart';

FilaEstadoActivo _fila(String serie, TipoActivoMaquinaria tipo) =>
    FilaEstadoActivo(serie: serie, tipo: tipo);

void main() {
  const caps = CapacidadesMaquinariaService.defecto;

  group('CategoriaActivoService', () {
    group('de', () {
      test('de: la máquina es de alquiler', () {
        // Act
        final categoria =
            CategoriaActivoService.de(_fila('AQ6', TipoActivoMaquinaria.maquina), caps);

        // Assert
        expect(categoria, CategoriaActivo.maquinasAlquiler);
      });

      test('de: caracol CP (con capacidad de préstamo) es de préstamo', () {
        // Act
        final categoria =
            CategoriaActivoService.de(_fila('CP3', TipoActivoMaquinaria.caracol), caps);

        // Assert
        expect(categoria, CategoriaActivo.caracolesPrestamo);
      });

      test('de: caracol AQ (sin préstamo) es de alquiler', () {
        // Act
        final categoria =
            CategoriaActivoService.de(_fila('AQ2', TipoActivoMaquinaria.caracol), caps);

        // Assert
        expect(categoria, CategoriaActivo.caracolesAlquiler);
      });

      test('de: la serie se compara sin distinguir mayúsculas ni espacios', () {
        // Act
        final categoria =
            CategoriaActivoService.de(_fila(' cp1 ', TipoActivoMaquinaria.caracol), caps);

        // Assert
        expect(categoria, CategoriaActivo.caracolesPrestamo);
      });

      test('de: el contador va aparte', () {
        // Act
        final categoria = CategoriaActivoService.de(
          _fila('Contador AQUASPOT', TipoActivoMaquinaria.contador),
          caps,
        );

        // Assert
        expect(categoria, CategoriaActivo.contadores);
      });

      test('de: una máquina AQ con capacidad de préstamo sigue siendo de alquiler', () {
        // Arrange
        final conPrestamo = CapacidadesMaquinariaService.combinar({'AQ6': ['prestamo']});

        // Act
        final categoria =
            CategoriaActivoService.de(_fila('AQ6', TipoActivoMaquinaria.maquina), conPrestamo);

        // Assert
        expect(categoria, CategoriaActivo.maquinasAlquiler);
      });
    });

    group('contar', () {
      test('contar: cantidad por categoría, con 0 en las que no tienen activos', () {
        // Arrange
        final filas = [
          _fila('AQ6', TipoActivoMaquinaria.maquina),
          _fila('AQ8', TipoActivoMaquinaria.maquina),
          _fila('CP1', TipoActivoMaquinaria.caracol),
          _fila('CP2', TipoActivoMaquinaria.caracol),
          _fila('CP3', TipoActivoMaquinaria.caracol),
          _fila('CT1', TipoActivoMaquinaria.contador),
        ];

        // Act
        final conteo = CategoriaActivoService.contar(filas, caps);

        // Assert
        expect(conteo, {
          CategoriaActivo.maquinasAlquiler: 2,
          CategoriaActivo.caracolesAlquiler: 0,
          CategoriaActivo.caracolesPrestamo: 3,
          CategoriaActivo.contadores: 1,
        });
      });

      test('contar: sin filas las cuatro categorías valen 0', () {
        // Act
        final conteo = CategoriaActivoService.contar(const [], caps);

        // Assert
        expect(conteo.values.every((cantidad) => cantidad == 0), isTrue);
        expect(conteo.length, 4);
      });
    });

    group('agrupar', () {
      test('agrupar: en el orden de las categorías y conservando el de las filas', () {
        // Arrange
        final filas = [
          _fila('CT1', TipoActivoMaquinaria.contador),
          _fila('CP1', TipoActivoMaquinaria.caracol),
          _fila('AQ2', TipoActivoMaquinaria.caracol),
          _fila('AQ8', TipoActivoMaquinaria.maquina),
          _fila('AQ6', TipoActivoMaquinaria.maquina),
          _fila('CP2', TipoActivoMaquinaria.caracol),
        ];

        // Act
        final grupos = CategoriaActivoService.agrupar(filas, caps);

        // Assert
        expect(grupos.map((g) => g.categoria).toList(), [
          CategoriaActivo.maquinasAlquiler,
          CategoriaActivo.caracolesAlquiler,
          CategoriaActivo.caracolesPrestamo,
          CategoriaActivo.contadores,
        ]);
        expect(grupos[0].filas.map((f) => f.serie).toList(), ['AQ8', 'AQ6']);
        expect(grupos[2].filas.map((f) => f.serie).toList(), ['CP1', 'CP2']);
      });

      test('agrupar: omite las categorías sin activos', () {
        // Arrange
        final filas = [_fila('AQ6', TipoActivoMaquinaria.maquina)];

        // Act
        final grupos = CategoriaActivoService.agrupar(filas, caps);

        // Assert
        expect(grupos.length, 1);
        expect(grupos.single.categoria, CategoriaActivo.maquinasAlquiler);
      });

      test('agrupar: sin filas no hay grupos', () {
        // Act
        final grupos = CategoriaActivoService.agrupar(const [], caps);

        // Assert
        expect(grupos, isEmpty);
      });
    });
  });
}
