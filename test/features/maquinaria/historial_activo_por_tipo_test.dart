// test/features/maquinaria/historial_activo_por_tipo_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/confirmacion_recepcion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/discrepancia_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/propuesta_requerimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/historial_activo_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';

void main() {
  group('HistorialActivoService', () {
    group('filas', () {
      test('filas: máquina AQ2 no trae el movimiento del caracol AQ2', () {
        // Arrange
        final movA = _movA();
        final movB = _movB();

        // Act
        final resultado = HistorialActivoService.filas(
          'AQ2',
          [movA, movB],
          tipo: TipoActivoMaquinaria.maquina,
        );

        // Assert
        expect(resultado, hasLength(1));
        expect(resultado.single.movimientoId, 'ma');
      });

      test('filas: caracol AQ2 no trae el de la máquina AQ2', () {
        // Arrange
        final movA = _movA();
        final movB = _movB();

        // Act
        final resultado = HistorialActivoService.filas(
          'AQ2',
          [movA, movB],
          tipo: TipoActivoMaquinaria.caracol,
        );

        // Assert
        expect(resultado, hasLength(1));
        expect(resultado.single.movimientoId, 'mb');
      });

      test('filas: sin tipo sigue trayendo ambos (compatibilidad)', () {
        // Arrange
        final movA = _movA();
        final movB = _movB();

        // Act
        final resultado = HistorialActivoService.filas('AQ2', [movA, movB]);

        // Assert
        expect(resultado, hasLength(2));
      });

      test('filas: contador solo por serieContador', () {
        // Arrange
        final movContador = _mov(
          id: 'mc',
          activos: const ActivosViaje(serieContador: 'AQ2'),
        );
        final movMaquina = _mov(
          id: 'mm',
          activos: const ActivosViaje(serieMaquina: 'AQ2'),
        );

        // Act
        final resultado = HistorialActivoService.filas(
          'AQ2',
          [movContador, movMaquina],
          tipo: TipoActivoMaquinaria.contador,
        );

        // Assert
        expect(resultado, hasLength(1));
        expect(resultado.single.movimientoId, 'mc');
      });

      test('filas: horómetro solo si el tipo es máquina', () {
        // Arrange
        final movB = _movB(horometro: 2660.4);

        // Act
        final resultado = HistorialActivoService.filas(
          'AQ2',
          [movB],
          tipo: TipoActivoMaquinaria.caracol,
        );

        // Assert
        expect(resultado.single.horometro, isNull);
      });

      test('filas: hallazgos solo del tipo pedido', () {
        // Arrange
        final mov = _mov(
          id: 'mh',
          activos: const ActivosViaje(serieMaquina: 'AQ2', serieCaracol: 'AQ2'),
          secciones: [
            _seccion(SeccionChecklist.hidraulico, [
              _item('hid_bomba', 'Bomba hidráulica', EstadoItem.malEstadoOperativo),
            ]),
            _seccion(SeccionChecklist.caracolYChute, [
              _item('car_chute', 'Chute', EstadoItem.malEstadoOperativo),
            ]),
          ],
        );

        // Act
        final comoMaquina = HistorialActivoService.filas(
          'AQ2',
          [mov],
          tipo: TipoActivoMaquinaria.maquina,
        );
        final comoCaracol = HistorialActivoService.filas(
          'AQ2',
          [mov],
          tipo: TipoActivoMaquinaria.caracol,
        );
        final sinTipo = HistorialActivoService.filas('AQ2', [mov]);

        // Assert
        expect(comoMaquina.single.hallazgos, 1);
        expect(comoCaracol.single.hallazgos, 1);
        expect(sinTipo.single.hallazgos, 2);
      });

      test('filas: requerimientos solo del activoTipo', () {
        // Arrange
        final mov = _mov(
          id: 'mr',
          activos: const ActivosViaje(serieMaquina: 'AQ2', serieCaracol: 'AQ2'),
          requerimientos: [
            _requerimiento('AQ2', 'OT-00001', activoTipo: 'maquina'),
            _requerimiento('AQ2', 'OT-00002', activoTipo: 'caracol'),
          ],
        );

        // Act
        final comoMaquina = HistorialActivoService.filas(
          'AQ2',
          [mov],
          tipo: TipoActivoMaquinaria.maquina,
        );
        final comoCaracol = HistorialActivoService.filas(
          'AQ2',
          [mov],
          tipo: TipoActivoMaquinaria.caracol,
        );

        // Assert
        expect(comoMaquina.single.requerimientos, 1);
        expect(comoCaracol.single.requerimientos, 1);
      });

      test('filas: serie vacía/otro tipo no coincide', () {
        // Arrange
        final movA = _movA();

        // Act
        final resultado = HistorialActivoService.filas(
          'AQ2',
          [movA],
          tipo: TipoActivoMaquinaria.contador,
        );

        // Assert
        expect(resultado, isEmpty);
      });

      test('filas: discrepancia de cada tipo muestra solo el estado de su OT', () {
        // Arrange: AQ2 es máquina y caracol del mismo movimiento; una OT pendiente y otra validada.
        final mov = _mov(
          activos: const ActivosViaje(serieMaquina: 'AQ2', serieCaracol: 'AQ2'),
          discrepancia: DiscrepanciaMovimiento(
            observacion: 'No coincide',
            porUid: 'u3',
            porNombre: 'Pedro Supervisor',
            fecha: DateTime(2026, 1, 1),
            ots: const [
              OtDiscrepancia(
                activoTipo: 'maquina',
                serie: 'AQ2',
                ticketId: 't1',
                estado: EstadoDiscrepancia.pendiente,
              ),
              OtDiscrepancia(
                activoTipo: 'caracol',
                serie: 'AQ2',
                ticketId: 't2',
                estado: EstadoDiscrepancia.validada,
              ),
            ],
          ),
        );

        // Act
        final maquina = HistorialActivoService.filas('AQ2', [mov], tipo: TipoActivoMaquinaria.maquina);
        final caracol = HistorialActivoService.filas('AQ2', [mov], tipo: TipoActivoMaquinaria.caracol);

        // Assert
        expect(maquina.single.discrepancia, EstadoDiscrepancia.pendiente);
        expect(caracol.single.discrepancia, EstadoDiscrepancia.validada);
      });

      test('filas: horas del viaje solo con tipo máquina', () {
        // Arrange: salida y retorno de la máquina AQ2 con horómetro.
        final salida = _mov(
          id: 'sal',
          fecha: DateTime(2026, 1, 1, 8, 0),
          activos: const ActivosViaje(serieMaquina: 'AQ2', serieCaracol: 'AQ2'),
          horometro: 100,
        );
        final retorno = _mov(
          id: 'ret',
          tipo: TipoMovimiento.retorno,
          fecha: DateTime(2026, 1, 2, 8, 0),
          activos: const ActivosViaje(serieMaquina: 'AQ2', serieCaracol: 'AQ2'),
          horometro: 112.5,
        );

        // Act
        final comoMaquina = HistorialActivoService.filas(
          'AQ2',
          [salida, retorno],
          tipo: TipoActivoMaquinaria.maquina,
        );
        final comoCaracol = HistorialActivoService.filas(
          'AQ2',
          [salida, retorno],
          tipo: TipoActivoMaquinaria.caracol,
        );

        // Assert
        expect(comoMaquina.firstWhere((f) => f.movimientoId == 'ret').horasDelViaje, 12.5);
        expect(comoCaracol.firstWhere((f) => f.movimientoId == 'ret').horasDelViaje, isNull);
      });
    });
  });
}

// ------------------------------------------------------------------ Helpers

/// MOV_A: la serie AQ2 es la máquina; el caracol es CP4.
MovimientoMaquinaria _movA() => _mov(
      id: 'ma',
      activos: const ActivosViaje(serieMaquina: 'AQ2', serieCaracol: 'CP4'),
    );

/// MOV_B: la serie AQ2 es el caracol; la máquina es AQ6.
MovimientoMaquinaria _movB({double? horometro}) => _mov(
      id: 'mb',
      activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'AQ2'),
      horometro: horometro,
    );

/// Movimiento de prueba con valores fijos; cada test cambia solo lo que importa.
MovimientoMaquinaria _mov({
  String id = 'mov-1',
  String codigo = 'MOV-00001',
  TipoMovimiento tipo = TipoMovimiento.salida,
  DateTime? fecha,
  DateTime? creadoEn,
  ActivosViaje activos = const ActivosViaje(serieMaquina: 'AQ6'),
  double? horometro,
  String camaronera = 'EXPALSA',
  bool confirmada = false,
  List<RequerimientoGenerado> requerimientos = const [],
  List<SeccionInspeccion> secciones = const [],
  DiscrepanciaMovimiento? discrepancia,
}) {
  final cuando = fecha ?? DateTime(2026, 1, 1, 8, 30);
  return MovimientoMaquinaria(
    id: id,
    codigo: codigo,
    tipo: tipo,
    fecha: cuando,
    activos: activos,
    horometro: horometro,
    camaronera: camaronera,
    reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor'),
    recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador'),
    secciones: secciones,
    resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
    confirmacion: ConfirmacionRecepcion(confirmada: confirmada),
    creadoEn: creadoEn ?? cuando,
    requerimientosGenerados: requerimientos,
    discrepancia: discrepancia,
  );
}

ItemInspeccion _item(String itemId, String nombre, EstadoItem? estado) =>
    ItemInspeccion(itemId: itemId, nombre: nombre, estado: estado);

SeccionInspeccion _seccion(SeccionChecklist seccion, List<ItemInspeccion> items) =>
    SeccionInspeccion(seccion: seccion, items: items);

RequerimientoGenerado _requerimiento(
  String serie,
  String codigo, {
  String activoTipo = 'maquina',
}) =>
    RequerimientoGenerado(
      ticketId: 'ticket-$codigo',
      ticketCodigo: codigo,
      activoTipo: activoTipo,
      serie: serie,
      creada: true,
      itemIds: const ['hid_fugas_aceite'],
      fecha: DateTime(2026, 1, 1),
    );
