// test/features/maquinaria/checklist_catalogo_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/capacidad_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_catalogo.dart';

void main() {
  group('ChecklistMaquinariaCatalogo', () {
    group('Catálogo', () {
      test('Catálogo: ítems por sección', () {
        // Arrange
        const secciones = [
          SeccionChecklist.hidraulico,
          SeccionChecklist.electrico,
          SeccionChecklist.motorDiesel,
          SeccionChecklist.mecanico,
          SeccionChecklist.neumatico,
          SeccionChecklist.caracolYChute,
          SeccionChecklist.accesorios,
          SeccionChecklist.contador,
        ];

        // Act
        final conteos = [
          for (final s in secciones) ChecklistMaquinariaCatalogo.items.where((i) => i.seccion == s).length,
        ];

        // Assert
        expect(conteos, [9, 12, 11, 15, 6, 20, 13, 10]);
      });

      test('Catálogo: ids únicos', () {
        // Arrange
        final ids = [for (final i in ChecklistMaquinariaCatalogo.items) i.id];

        // Act
        final unicos = ids.toSet();

        // Assert
        expect(unicos.length, ids.length);
      });

      test('Catálogo: todos son obligatorios y solo accesorios y acople admiten "No lleva"', () {
        // Arrange
        // (usa el catálogo completo)

        // Act
        final noObligatorios = [for (final i in ChecklistMaquinariaCatalogo.items) if (!i.obligatorio) i.id];
        final conNoLleva = [for (final i in ChecklistMaquinariaCatalogo.items) if (i.permiteNoLleva) i];

        // Assert
        expect(noObligatorios, isEmpty);
        expect(conNoLleva, hasLength(14));
        expect(conNoLleva.every((i) => i.conCantidad), isTrue);
        expect(
          conNoLleva.where((i) => i.seccion != SeccionChecklist.accesorios).map((i) => i.id),
          ['car_acople_rapido_adicional'],
        );
      });

      test('Catálogo: ítems de báscula', () {
        // Arrange
        // (usa el catálogo completo)

        // Act
        final deBascula = [
          for (final i in ChecklistMaquinariaCatalogo.items)
            if (i.requiere == CapacidadActivo.bascula) i,
        ];

        // Assert
        expect(deBascula, hasLength(13));
        expect(deBascula.where((i) => i.seccion == SeccionChecklist.electrico), hasLength(6));
        expect(deBascula.where((i) => i.seccion == SeccionChecklist.mecanico), hasLength(7));
      });

      test('Catálogo: accesorios con cantidad, neumático requiere neumático', () {
        // Arrange
        // (usa el catálogo completo)

        // Act
        final accesoriosSinCantidad = [
          for (final i in ChecklistMaquinariaCatalogo.items)
            if (i.seccion == SeccionChecklist.accesorios && !i.conCantidad) i.id,
        ];
        final neumaticosSinRequiere = [
          for (final i in ChecklistMaquinariaCatalogo.items)
            if (i.seccion == SeccionChecklist.neumatico && i.requiere != CapacidadActivo.neumatico) i.id,
        ];

        // Assert
        expect(accesoriosSinCantidad, isEmpty);
        expect(neumaticosSinRequiere, isEmpty);
      });
    });
  });
}
