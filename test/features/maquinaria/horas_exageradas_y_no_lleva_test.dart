import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/datos_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_catalogo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/horometro_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';

void main() {
  group('Horas a confirmar (umbral 200 h)', () {
    test('Hasta 200 h no pide confirmar; más de 200 sí', () {
      expect(HorometroMaquinariaService.horasAConfirmar(1200, 1000), isNull);
      expect(HorometroMaquinariaService.horasAConfirmar(1201, 1000), 201);
      expect(HorometroMaquinariaService.horasAConfirmar(10010, 1000), 9010);
    });

    test('Sin horómetro nuevo o sin último registro no se pide nada', () {
      expect(HorometroMaquinariaService.horasAConfirmar(null, 1000), isNull);
      expect(HorometroMaquinariaService.horasAConfirmar(5000, null), isNull);
    });

    test('Un horómetro menor al último no es "exagerado" (eso ya es un error aparte)', () {
      expect(HorometroMaquinariaService.horasAConfirmar(900, 1000), isNull);
    });

    test('El mensaje dice las horas y el umbral', () {
      final t = HorometroMaquinariaService.mensajeConfirmar(9010);
      expect(t, contains('9010'));
      expect(t, contains('200'));
    });

    test('El estado solo pide confirmar si el movimiento lleva máquina', () {
      const conMaquina = SalidaMaquinariaState(
        datos: DatosMovimiento(activos: ActivosViaje(serieMaquina: 'AQ4'), horometro: 10010),
        ultimoHorometro: 1000,
      );
      const soloContador = SalidaMaquinariaState(
        datos: DatosMovimiento(activos: ActivosViaje(serieContador: 'C1'), horometro: 10010),
        ultimoHorometro: 1000,
      );
      expect(conMaquina.horasAConfirmar, 9010);
      expect(soloContador.horasAConfirmar, isNull);
    });
  });

  group('Catálogo: No lleva', () {
    test('El acople rápido adicional y los 13 accesorios admiten "No lleva"', () {
      final ids = [
        for (final i in ChecklistMaquinariaCatalogo.items)
          if (i.permiteNoLleva) i.id,
      ];
      expect(ids, contains('car_acople_rapido_adicional'));
      expect(ids.where((id) => id.startsWith('acc_')), hasLength(13));
    });

    test('Solo esos 14 admiten "No lleva" y todos son obligatorios', () {
      final ids = {
        for (final i in ChecklistMaquinariaCatalogo.items)
          if (i.permiteNoLleva) i.id,
      };
      final esperados = {
        for (final i in ChecklistMaquinariaCatalogo.items)
          if (i.id.startsWith('acc_')) i.id,
        'car_acople_rapido_adicional',
      };
      expect(ids, esperados);
      expect(ChecklistMaquinariaCatalogo.items.every((i) => i.obligatorio), isTrue);
    });
  });
}
