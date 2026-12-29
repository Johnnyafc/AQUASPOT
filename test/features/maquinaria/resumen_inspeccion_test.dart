// test/features/maquinaria/resumen_inspeccion_test.dart
//
// Fila 49 (la aclaró @arch): sección hidráulica de una AQ6 (8 ítems) con 3 respondidos.
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/capacidad_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_catalogo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';

void main() {
  group('ResumenInspeccionService', () {
    group('contar', () {
      test('contar: cuenta por estado', () {
        // Arrange
        final seccion = _hidraulicoAQ6();
        final respuestas = {
          'hid_nivel_aceite': RespuestaItem(itemId: 'hid_nivel_aceite', estado: EstadoItem.buenEstado),
          'hid_valvula_paso': RespuestaItem(itemId: 'hid_valvula_paso', estado: EstadoItem.malEstadoOperativo),
          'hid_valvula_alivio': RespuestaItem(itemId: 'hid_valvula_alivio', estado: EstadoItem.noOperativo),
        };

        // Act
        final resumen = ResumenInspeccionService.contar([seccion], respuestas);

        // Assert
        expect(resumen.buenos, 1);
        expect(resumen.malos, 1);
        expect(resumen.noOperativos, 1);
        expect(resumen.sinRevisar, 6);
        expect(resumen.hallazgos, 2);
      });

      test('contar: solo cuenta ítems de las secciones', () {
        // Arrange
        final seccion = _electricoAQ6();
        final respuestas = {
          'ele_calibracion': RespuestaItem(
            itemId: 'ele_calibracion',
            estado: EstadoItem.noOperativo,
          ),
        };

        // Act
        final resumen = ResumenInspeccionService.contar([seccion], respuestas);

        // Assert
        expect(resumen.buenos, 0);
        expect(resumen.malos, 0);
        expect(resumen.noOperativos, 0);
        expect(resumen.hallazgos, 0);
      });
    });
  });
}

/// Sección hidráulica de una AQ6: 8 ítems.
SeccionAplicable _hidraulicoAQ6() => SeccionAplicable(
      seccion: SeccionChecklist.hidraulico,
      items: [
        for (final i in ChecklistMaquinariaCatalogo.items)
          if (i.seccion == SeccionChecklist.hidraulico) i,
      ],
    );

/// Sección eléctrica de una AQ6 (sin báscula): ele_calibracion no le aplica.
SeccionAplicable _electricoAQ6() => SeccionAplicable(
      seccion: SeccionChecklist.electrico,
      items: [
        for (final i in ChecklistMaquinariaCatalogo.items)
          if (i.seccion == SeccionChecklist.electrico && i.requiere != CapacidadActivo.bascula) i,
      ],
    );
