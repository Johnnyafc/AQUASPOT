// test/features/maquinaria/movimiento_model_test.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/data/models/movimiento_maquinaria_model.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/confirmacion_recepcion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';

void main() {
  group('MovimientoMaquinariaModel', () {
    group('desdeFirestore', () {
      test('desdeFirestore: ida y vuelta', () {
        // Arrange
        final m = _movimientoCompleto().copyWith(
          confirmacion: ConfirmacionRecepcion(
            confirmada: true,
            porUid: 'u2',
            porNombre: 'Luis Recibe',
            fecha: DateTime(2026, 1, 1),
          ),
        );

        // Act
        final resultado = MovimientoMaquinariaModel.desdeFirestore(
          MovimientoMaquinariaModel.aFirestore(m),
          m.id,
        );

        // Assert
        expect(resultado, m);
      });

      test('desdeFirestore: opcionales nulos', () {
        // Arrange
        final m = _movimientoCompleto().copyWith(
          activos: const ActivosViaje(serieMaquina: 'AQ6'),
          quitarHorometro: true,
          quitarFotoHorometro: true,
          quitarVideoFinal: true,
        );

        // Act
        final resultado = MovimientoMaquinariaModel.desdeFirestore(
          MovimientoMaquinariaModel.aFirestore(m),
          m.id,
        );

        // Assert
        expect(resultado.horometro, isNull);
        expect(resultado.urlFotoHorometro, isNull);
        expect(resultado.urlVideoFinal, isNull);
        expect(resultado.activos, const ActivosViaje(serieMaquina: 'AQ6'));
        expect(resultado.activos.serieCaracol, isNull);
      });

      test('desdeFirestore: fechas', () {
        // Arrange
        final base = MovimientoMaquinariaModel.aFirestore(_movimientoCompleto());
        final conTimestamp = Map<String, dynamic>.from(base)
          ..['fecha'] = Timestamp.fromDate(DateTime(2026, 1, 1))
          ..['creadoEn'] = Timestamp.fromDate(DateTime(2026, 1, 1));
        final conDateTime = Map<String, dynamic>.from(base)
          ..['fecha'] = DateTime(2026, 1, 1)
          ..['creadoEn'] = DateTime(2026, 1, 1);
        final conTextoIso = Map<String, dynamic>.from(base)
          ..['fecha'] = '2026-01-01T00:00:00.000'
          ..['creadoEn'] = '2026-01-01T00:00:00.000';

        // Act
        final desdeTimestamp = MovimientoMaquinariaModel.desdeFirestore(conTimestamp, 'mov-1');
        final desdeDateTime = MovimientoMaquinariaModel.desdeFirestore(conDateTime, 'mov-1');
        final desdeIso = MovimientoMaquinariaModel.desdeFirestore(conTextoIso, 'mov-1');

        // Assert
        expect(desdeTimestamp.fecha, DateTime(2026, 1, 1));
        expect(desdeTimestamp.creadoEn, DateTime(2026, 1, 1));
        expect(desdeDateTime.fecha, DateTime(2026, 1, 1));
        expect(desdeDateTime.creadoEn, DateTime(2026, 1, 1));
        expect(desdeIso.fecha, DateTime(2026, 1, 1));
        expect(desdeIso.creadoEn, DateTime(2026, 1, 1));
      });

      test('desdeFirestore: estado desconocido', () {
        // Arrange
        final json = <String, dynamic>{
          ...MovimientoMaquinariaModel.aFirestore(_movimientoCompleto()),
          'secciones': [
            {
              'seccion': 'hidraulico',
              'items': [
                {
                  'itemId': 'hid_nivel_aceite',
                  'nombre': 'Nivel y estado del aceite hidráulico',
                  'estado': 'xx',
                  'cantidad': null,
                  'comentario': '',
                  'evidenciasUrls': <String>[],
                },
              ],
            },
          ],
        };

        // Act
        final resultado = MovimientoMaquinariaModel.desdeFirestore(json, 'mov-1');

        // Assert
        expect(resultado.secciones.first.items.first.estado, isNull);
      });
    });

    group('aFirestore', () {
      test('aFirestore: campos de consulta', () {
        // Arrange
        final m = _movimientoCompleto();

        // Act
        final json = MovimientoMaquinariaModel.aFirestore(m);

        // Assert
        expect(json['recibeUid'], 'u2');
        final confirmacion = json['confirmacion'] as Map<String, dynamic>;
        expect(confirmacion['confirmada'], isFalse);
      });
    });
  });
}

MovimientoMaquinaria _movimientoCompleto() => MovimientoMaquinaria(
      id: 'mov-1',
      codigo: 'MOV-00001',
      tipo: TipoMovimiento.salida,
      fecha: DateTime(2026, 1, 1),
      activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'CP3'),
      horometro: 2631,
      urlFotoHorometro: 'https://test/horometro.jpg',
      camaronera: 'Camanglar',
      reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor'),
      recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador'),
      observaciones: 'Sin novedades',
      urlVideoFinal: 'https://test/video.mp4',
      secciones: const [
        SeccionInspeccion(
          seccion: SeccionChecklist.hidraulico,
          items: [
            ItemInspeccion(
              itemId: 'hid_nivel_aceite',
              nombre: 'Nivel y estado del aceite hidráulico',
              estado: EstadoItem.buenEstado,
              comentario: 'Sin novedad',
            ),
            ItemInspeccion(
              itemId: 'hid_fugas_aceite',
              nombre: 'Fugas de aceite',
              estado: EstadoItem.malEstadoOperativo,
              evidenciasUrls: ['https://test/fuga.jpg'],
            ),
          ],
        ),
        SeccionInspeccion(
          seccion: SeccionChecklist.accesorios,
          items: [
            ItemInspeccion(
              itemId: 'acc_extensiones_hidraulicas',
              nombre: 'Extensiones hidráulicas',
              estado: EstadoItem.buenEstado,
              cantidad: 2,
            ),
            ItemInspeccion(itemId: 'acc_codo_90', nombre: 'Codo de 90°'),
          ],
        ),
      ],
      resumen: const ResumenInspeccion(buenos: 2, malos: 1, noOperativos: 0, sinRevisar: 1),
      creadoEn: DateTime(2026, 1, 1),
    );
