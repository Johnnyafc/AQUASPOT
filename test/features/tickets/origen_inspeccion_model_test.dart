// test/features/tickets/origen_inspeccion_model_test.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/mantenimiento_interno_model.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/origen_inspeccion_model.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';

void main() {
  group('OrigenInspeccionModel', () {
    group('toJson / fromJson', () {
      test('toJson / fromJson: ida y vuelta con baja', () {
        // Arrange
        final original = OrigenInspeccion(
          activoTipo: 'caracol',
          serie: 'CP1',
          componentes: [_componente(baja: _baja())],
        );

        // Act
        final resultado = OrigenInspeccionModel.fromJson(OrigenInspeccionModel.toJson(original));

        // Assert
        expect(resultado, equals(original));
      });
    });

    group('fromJson', () {
      test('fromJson: tolera faltantes', () {
        // Arrange
        final json = <String, dynamic>{'serie': 'CP1'};

        // Act
        final resultado = OrigenInspeccionModel.fromJson(json);

        // Assert
        expect(resultado.componentes, isEmpty);
        expect(resultado.movimientoCodigos, isEmpty);
      });

      test('fromJson: motivo desconocido', () {
        // Arrange
        final json = <String, dynamic>{
          'activoTipo': 'maquina',
          'serie': 'AQ2',
          'componentes': [
            {
              'movimientoId': 'mov-1',
              'movimientoCodigo': 'MOV-00012',
              'itemId': 'A',
              'nombre': 'Ítem A',
              'seccion': 'Sistema hidráulico',
              'estado': 'malEstadoOperativo',
              'baja': {
                'motivo': 'xyz',
                'nota': '',
                'porNombre': 'Admin',
                'fecha': Timestamp.fromDate(DateTime(2026, 1, 1)),
              },
            },
          ],
        };

        // Act
        final resultado = OrigenInspeccionModel.fromJson(json);

        // Assert
        expect(resultado.componentes.single.baja?.motivo, MotivoBajaComponente.otro);
      });
    });

    group('MantenimientoInternoModel', () {
      test('MantenimientoInternoModel: sin origen no escribe el campo', () {
        // Arrange
        const entidad = MantenimientoInternoEntity(
          tipoMantenimiento: TipoMantenimiento.correctivo,
          tipoActivo: TipoActivoMantenimiento.caracol,
        );

        // Act
        final json = MantenimientoInternoModel.toJson(entidad);

        // Assert
        expect(json.containsKey('origenInspeccion'), isFalse);
      });

      test('MantenimientoInternoModel: con origen lo escribe y lo lee', () {
        // Arrange
        final entidad = MantenimientoInternoEntity(
          tipoMantenimiento: TipoMantenimiento.correctivo,
          tipoActivo: TipoActivoMantenimiento.caracol,
          origenInspeccion: OrigenInspeccion(
            activoTipo: 'caracol',
            serie: 'CP1',
            componentes: [_componente()],
          ),
        );

        // Act
        final resultado = MantenimientoInternoModel.fromJson(MantenimientoInternoModel.toJson(entidad));

        // Assert
        expect(resultado, equals(entidad));
      });
    });
  });
}

// ------------------------------------------------------------------ Helpers

ComponenteInspeccion _componente({BajaComponente? baja}) => ComponenteInspeccion(
      movimientoId: 'mov-1',
      movimientoCodigo: 'MOV-00012',
      itemId: 'A',
      nombre: 'Ítem A',
      seccion: 'Caracol y chute',
      estado: 'malEstadoOperativo',
      baja: baja,
    );

BajaComponente _baja() => BajaComponente(
      motivo: MotivoBajaComponente.duplicado,
      nota: 'Ya estaba reportado',
      porNombre: 'Admin',
      fecha: DateTime(2026, 1, 1),
    );
