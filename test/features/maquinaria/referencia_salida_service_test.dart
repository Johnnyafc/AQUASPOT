// test/features/maquinaria/referencia_salida_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/discrepancia_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/referencia_salida_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';

void main() {
  group('ReferenciaSalidaService', () {
    group('armar', () {
      test('armar: sin salidas', () {
        // Arrange
        const salidas = <MovimientoMaquinaria>[];
        const activos = ActivosViaje(serieMaquina: 'AQ6');

        // Act
        final referencia = ReferenciaSalidaService.armar(salidas, activos);

        // Assert
        expect(referencia.estaVacia, isTrue);
      });

      test('armar: máquina AQ6: toma sus ítems', () {
        // Arrange
        final salidas = [
          _salida(
            secciones: [
              _seccion(SeccionChecklist.hidraulico, [
                _item(estado: EstadoItem.malEstadoOperativo),
              ]),
            ],
          ),
        ];
        const activos = ActivosViaje(serieMaquina: 'AQ6');

        // Act
        final referencia = ReferenciaSalidaService.armar(salidas, activos);

        // Assert
        expect(referencia.estadoDe('hid_fugas_aceite'), EstadoItem.malEstadoOperativo);
      });

      test('armar: ignora retornos', () {
        // Arrange
        final salidas = [
          _salida(
            tipo: TipoMovimiento.retorno,
            secciones: [
              _seccion(SeccionChecklist.hidraulico, [
                _item(estado: EstadoItem.malEstadoOperativo),
              ]),
            ],
          ),
        ];
        const activos = ActivosViaje(serieMaquina: 'AQ6');

        // Act
        final referencia = ReferenciaSalidaService.armar(salidas, activos);

        // Assert
        expect(referencia.estaVacia, isTrue);
      });

      test('armar: toma la salida más reciente de la serie', () {
        // Arrange
        final salidas = [
          _salida(
            codigo: 'MOV-00001',
            creadoEn: DateTime(2026, 1, 1),
            secciones: [
              _seccion(SeccionChecklist.hidraulico, [
                _item(estado: EstadoItem.buenEstado),
              ]),
            ],
          ),
          _salida(
            codigo: 'MOV-00002',
            creadoEn: DateTime(2026, 1, 5),
            secciones: [
              _seccion(SeccionChecklist.hidraulico, [
                _item(estado: EstadoItem.malEstadoOperativo),
              ]),
            ],
          ),
        ];
        const activos = ActivosViaje(serieMaquina: 'AQ6');

        // Act
        final referencia = ReferenciaSalidaService.armar(salidas, activos);

        // Assert
        expect(referencia.estadoDe('hid_fugas_aceite'), EstadoItem.malEstadoOperativo);
      });

      test('armar: caracol y máquina de salidas distintas', () {
        // Arrange
        final salidas = [
          _salida(
            codigo: 'MOV-00001',
            activos: const ActivosViaje(serieMaquina: 'AQ6'),
            secciones: [
              _seccion(SeccionChecklist.hidraulico, [
                _item(estado: EstadoItem.malEstadoOperativo),
              ]),
            ],
          ),
          _salida(
            codigo: 'MOV-00002',
            activos: const ActivosViaje(serieCaracol: 'AQ3'),
            secciones: [
              _seccion(SeccionChecklist.caracolYChute, [
                _item(
                  itemId: 'car_carcasa',
                  nombre: 'Carcasa',
                  estado: EstadoItem.noOperativo,
                ),
              ]),
            ],
          ),
        ];
        const activos = ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'AQ3');

        // Act
        final referencia = ReferenciaSalidaService.armar(salidas, activos);

        // Assert
        expect(referencia.estadoDe('hid_fugas_aceite'), EstadoItem.malEstadoOperativo);
        expect(referencia.estadoDe('car_carcasa'), EstadoItem.noOperativo);
      });

      test('armar: no mezcla secciones de otro activo', () {
        // Arrange
        final salidas = [
          _salida(
            activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'AQ3'),
            secciones: [
              _seccion(SeccionChecklist.hidraulico, [
                _item(estado: EstadoItem.malEstadoOperativo),
              ]),
              _seccion(SeccionChecklist.caracolYChute, [
                _item(
                  itemId: 'car_carcasa',
                  nombre: 'Carcasa',
                  estado: EstadoItem.noOperativo,
                ),
              ]),
            ],
          ),
        ];
        const activos = ActivosViaje(serieMaquina: 'AQ6');

        // Act
        final referencia = ReferenciaSalidaService.armar(salidas, activos);

        // Assert
        expect(referencia.items.containsKey('car_carcasa'), isFalse);
      });

      test('armar: códigos únicos', () {
        // Arrange
        final salidas = [
          _salida(
            codigo: 'MOV-00001',
            activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'AQ3'),
            secciones: [
              _seccion(SeccionChecklist.hidraulico, [
                _item(estado: EstadoItem.malEstadoOperativo),
              ]),
              _seccion(SeccionChecklist.caracolYChute, [
                _item(
                  itemId: 'car_carcasa',
                  nombre: 'Carcasa',
                  estado: EstadoItem.noOperativo,
                ),
              ]),
            ],
          ),
          _salida(
            codigo: 'MOV-00002',
            activos: const ActivosViaje(serieContador: 'C1'),
            secciones: [
              _seccion(SeccionChecklist.contador, [
                _item(
                  itemId: 'con_prueba_encendido',
                  nombre: 'Prueba de encendido',
                  estado: EstadoItem.buenEstado,
                ),
              ]),
            ],
          ),
        ];
        const activos = ActivosViaje(
          serieMaquina: 'AQ6',
          serieCaracol: 'AQ3',
          serieContador: 'C1',
        );

        // Act
        final referencia = ReferenciaSalidaService.armar(salidas, activos);

        // Assert
        expect(referencia.codigos, ['MOV-00001', 'MOV-00002']);
      });

      test('armar: serie con distinto uso de mayúsculas/espacios', () {
        // Arrange
        final salidas = [
          _salida(
            secciones: [
              _seccion(SeccionChecklist.hidraulico, [
                _item(estado: EstadoItem.malEstadoOperativo),
              ]),
            ],
          ),
        ];
        const activos = ActivosViaje(serieMaquina: ' aq6 ');

        // Act
        final referencia = ReferenciaSalidaService.armar(salidas, activos);

        // Assert
        expect(referencia.estaVacia, isFalse);
        expect(referencia.estadoDe('hid_fugas_aceite'), EstadoItem.malEstadoOperativo);
      });

      test('armar: los accesorios no llevan estado de referencia, solo cantidad', () {
        // Arrange
        final salidas = [
          _salida(
            secciones: [
              _seccion(SeccionChecklist.accesorios, [
                const ItemInspeccion(
                  itemId: 'acc_codo_90',
                  nombre: 'Codo de 90°',
                  estado: EstadoItem.malEstadoOperativo,
                  cantidad: 3,
                ),
              ]),
            ],
          ),
        ];
        const activos = ActivosViaje(serieMaquina: 'AQ6');

        // Act
        final referencia = ReferenciaSalidaService.armar(salidas, activos);

        // Assert
        expect(referencia.estadoDe('acc_codo_90'), isNull);
        expect(referencia.cantidadDe('acc_codo_90'), 3);
      });
    });

    group('discrepancia validada', () {
      DiscrepanciaMovimiento disc(EstadoDiscrepancia estado, {String activo = 'maquina'}) =>
          DiscrepanciaMovimiento(
            observacion: 'x',
            porUid: 'u',
            porNombre: 'Op',
            fecha: DateTime(2026, 1, 2),
            ots: [
              OtDiscrepancia(
                activoTipo: activo,
                serie: 'AQ6',
                ticketId: 'OT-1',
                itemIds: const ['hid_fugas_aceite'],
                estado: estado,
              ),
            ],
          );

      List<MovimientoMaquinaria> salidas(DiscrepanciaMovimiento d, EstadoItem estado) => [
            _salida(
              discrepancia: d,
              secciones: [
                _seccion(SeccionChecklist.hidraulico, [_item(estado: estado)]),
              ],
            ),
          ];
      const activos = ActivosViaje(serieMaquina: 'AQ6');

      test('una OT validada deja la pieza en mal estado para el retorno', () {
        final r = ReferenciaSalidaService.armar(
            salidas(disc(EstadoDiscrepancia.validada), EstadoItem.buenEstado), activos);
        expect(r.estadoDe('hid_fugas_aceite'), EstadoItem.malEstadoOperativo);
      });

      test('si ya estaba peor (no operativo), se respeta', () {
        final r = ReferenciaSalidaService.armar(
            salidas(disc(EstadoDiscrepancia.validada), EstadoItem.noOperativo), activos);
        expect(r.estadoDe('hid_fugas_aceite'), EstadoItem.noOperativo);
      });

      test('una OT rechazada o pendiente no cambia nada', () {
        for (final e in [EstadoDiscrepancia.rechazada, EstadoDiscrepancia.pendiente]) {
          final r = ReferenciaSalidaService.armar(salidas(disc(e), EstadoItem.buenEstado), activos);
          expect(r.estadoDe('hid_fugas_aceite'), EstadoItem.buenEstado);
        }
      });

      test('una OT validada de otro activo no toca los ítems de este', () {
        final r = ReferenciaSalidaService.armar(
            salidas(disc(EstadoDiscrepancia.validada, activo: 'caracol'), EstadoItem.buenEstado),
            activos);
        expect(r.estadoDe('hid_fugas_aceite'), EstadoItem.buenEstado);
      });
    });
  });
}

PersonaMovimiento _reporta() =>
    const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor');

PersonaMovimiento _recibe() =>
    const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador');

/// Salida de una AQ6 por defecto; cada test pasa solo lo que cambia.
MovimientoMaquinaria _salida({
  String codigo = 'MOV-00001',
  TipoMovimiento tipo = TipoMovimiento.salida,
  ActivosViaje activos = const ActivosViaje(serieMaquina: 'AQ6'),
  List<SeccionInspeccion> secciones = const [],
  DateTime? creadoEn,
  DiscrepanciaMovimiento? discrepancia,
}) =>
    MovimientoMaquinaria(
      id: 'id-$codigo',
      codigo: codigo,
      tipo: tipo,
      fecha: DateTime(2026, 1, 1),
      activos: activos,
      camaronera: 'Camaronera Norte',
      reporta: _reporta(),
      recibe: _recibe(),
      secciones: secciones,
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: creadoEn ?? DateTime(2026, 1, 1),
      discrepancia: discrepancia,
    );

SeccionInspeccion _seccion(SeccionChecklist seccion, List<ItemInspeccion> items) =>
    SeccionInspeccion(seccion: seccion, items: items);

ItemInspeccion _item({
  String itemId = 'hid_fugas_aceite',
  String nombre = 'Fugas de aceite',
  EstadoItem? estado,
}) =>
    ItemInspeccion(itemId: itemId, nombre: nombre, estado: estado);
