// test/features/maquinaria/movimiento_requerimientos_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/maquinaria/data/models/movimiento_maquinaria_model.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/propuesta_requerimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';

void main() {
  group('MovimientoMaquinariaModel', () {
    test('MovimientoMaquinariaModel: requerimientosGenerados ida y vuelta', () {
      // Arrange
      final original = _mov(requerimientos: [
        RequerimientoGenerado(
          ticketId: 'OT-00001',
          ticketCodigo: 'OT-00001',
          activoTipo: 'maquina',
          serie: 'AQ2',
          creada: true,
          itemIds: const ['hid_fugas_aceite'],
          fecha: DateTime(2026, 1, 1, 9),
        ),
      ]);

      // Act
      final doc = MovimientoMaquinariaModel.aFirestore(original);
      final resultado = MovimientoMaquinariaModel.desdeFirestore(doc, original.id);

      // Assert
      expect(resultado.requerimientosGenerados, equals(original.requerimientosGenerados));
    });

    test('MovimientoMaquinariaModel: vacío por defecto', () {
      // Arrange
      final movimiento = _mov();

      // Act
      final doc = MovimientoMaquinariaModel.aFirestore(movimiento);

      // Assert
      expect(movimiento.requerimientosGenerados, isEmpty);
      expect(doc['requerimientosGenerados'], isEmpty);
    });
  });
}

// ------------------------------------------------------------------ Helpers

/// Movimiento de prueba con valores fijos; el requerimiento es el único dato variable.
MovimientoMaquinaria _mov({List<RequerimientoGenerado> requerimientos = const []}) => MovimientoMaquinaria(
      id: 'mov-1',
      codigo: 'MOV-00012',
      tipo: TipoMovimiento.salida,
      fecha: DateTime(2026, 1, 1, 8, 30),
      activos: const ActivosViaje(serieMaquina: 'AQ2'),
      camaronera: 'EXPALSA',
      reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Operador', rol: 'operador'),
      recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Supervisor', rol: 'supervisor'),
      secciones: const [],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: DateTime(2026, 1, 1, 8, 30),
      requerimientosGenerados: requerimientos,
    );
