// test/features/maquinaria/resumen_tarjeta_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/capacidad_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_catalogo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_tarjeta_service.dart';

void main() {
  group('ResumenTarjetaService', () {
    group('calcular', () {
      test('ResumenTarjetaService.calcular: sin respuestas', () {
        // Arrange
        final seccion = _seccionDeCatalogo(SeccionChecklist.hidraulico);

        // Act
        final r = ResumenTarjetaService.calcular(seccion, const {});

        // Assert
        expect(r.total, 9);
        expect(r.respondidos, 0);
        expect(r.hallazgos, 0);
        expect(r.obligatoriosFaltantes, hasLength(9));
        expect(r.obligatoriosFaltantes.first, 'Nivel de aceite');
        expect(r.estado, EstadoTarjeta.pendiente);
      });

      test('calcular: obligatorio respondido', () {
        // Arrange
        final seccion = _seccionDeCatalogo(SeccionChecklist.hidraulico);
        final respuestas = {
          for (final i in seccion.items)
            i.id: RespuestaItem(itemId: i.id, estado: EstadoItem.buenEstado),
        };

        // Act
        final r = ResumenTarjetaService.calcular(seccion, respuestas);

        // Assert
        expect(r.respondidos, 9);
        expect(r.obligatoriosFaltantes, isEmpty);
        expect(r.estado, EstadoTarjeta.completa);
      });

      test('calcular: cuenta hallazgos', () {
        // Arrange
        final seccion = _seccionDeCatalogo(SeccionChecklist.hidraulico);
        final respuestas = {
          'hid_nivel_aceite': RespuestaItem(
            itemId: 'hid_nivel_aceite',
            estado: EstadoItem.buenEstado,
          ),
          'hid_valvula_paso': RespuestaItem(
            itemId: 'hid_valvula_paso',
            estado: EstadoItem.malEstadoOperativo,
          ),
          'hid_valvula_alivio': RespuestaItem(
            itemId: 'hid_valvula_alivio',
            estado: EstadoItem.noOperativo,
          ),
        };

        // Act
        final r = ResumenTarjetaService.calcular(seccion, respuestas);

        // Assert
        expect(r.respondidos, 3);
        expect(r.hallazgos, 2);
      });

      test('calcular: accesorio sin cantidad sigue faltando', () {
        // Arrange
        final seccion = _seccionDeCatalogo(SeccionChecklist.accesorios);
        final respuestas = {
          'acc_extensiones_hidraulicas': RespuestaItem(
            itemId: 'acc_extensiones_hidraulicas',
            estado: EstadoItem.buenEstado,
            cantidad: null,
          ),
        };

        // Act
        final r = ResumenTarjetaService.calcular(seccion, respuestas);

        // Assert
        expect(r.obligatoriosFaltantes, contains('Extensiones hidráulicas'));
        expect(r.estado, EstadoTarjeta.pendiente);
      });

      test('calcular: todos los accesorios con cantidad o "No lleva" completan la tarjeta', () {
        // Arrange
        final seccion = _seccionDeCatalogo(SeccionChecklist.accesorios);
        final respuestas = {
          for (final i in seccion.items)
            i.id: RespuestaItem(
              itemId: i.id,
              estado: EstadoItem.buenEstado,
              cantidad: i.id == 'acc_codo_90' ? 0 : 2,
            ),
        };

        // Act
        final r = ResumenTarjetaService.calcular(seccion, respuestas);

        // Assert
        expect(r.obligatoriosFaltantes, isEmpty);
        expect(r.estado, EstadoTarjeta.completa);
      });

      test('calcular: ignora respuestas de ítems que no aplican', () {
        // Arrange
        final seccion = _seccionDeCatalogo(SeccionChecklist.electrico, sinBascula: true);
        final respuestas = {
          'ele_calibracion': RespuestaItem(
            itemId: 'ele_calibracion',
            estado: EstadoItem.buenEstado,
          ),
        };

        // Act
        final r = ResumenTarjetaService.calcular(seccion, respuestas);

        // Assert
        expect(r.respondidos, 0);
      });
    });
  });
}

/// Sección con los ítems del catálogo. Con sinBascula quita los de báscula,
/// como en la sección eléctrica de una máquina sin báscula (AQ6).
SeccionAplicable _seccionDeCatalogo(SeccionChecklist s, {bool sinBascula = false}) =>
    SeccionAplicable(
      seccion: s,
      items: [
        for (final i in ChecklistMaquinariaCatalogo.items)
          if (i.seccion == s && !(sinBascula && i.requiere == CapacidadActivo.bascula)) i,
      ],
    );
