// test/features/maquinaria/historial_activo_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/confirmacion_recepcion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/discrepancia_movimiento.dart';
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
      test('filas: incluye la serie en cualquier rol', () {
        // Arrange
        final comoMaquina = _mov(id: 'm1', activos: const ActivosViaje(serieMaquina: 'AQ6'));
        final comoCaracol = _mov(id: 'm2', activos: const ActivosViaje(serieCaracol: 'AQ3'));

        // Act
        final resultado = HistorialActivoService.filas('AQ3', [comoMaquina, comoCaracol]);

        // Assert
        expect(resultado, hasLength(1));
        expect(resultado.single.movimientoId, 'm2');
      });

      test('filas: ordena de más reciente a más antiguo', () {
        // Arrange
        final antiguo = _mov(id: 'antiguo', fecha: DateTime(2026, 1, 1, 8, 30));
        final reciente = _mov(id: 'reciente', fecha: DateTime(2026, 1, 3, 8, 30));
        final medio = _mov(id: 'medio', fecha: DateTime(2026, 1, 2, 8, 30));

        // Act
        final resultado = HistorialActivoService.filas('AQ6', [antiguo, reciente, medio]);

        // Assert
        expect(resultado.map((f) => f.movimientoId).toList(), ['reciente', 'medio', 'antiguo']);
      });

      test('filas: hallazgos solo del activo y sin accesorios', () {
        // Arrange
        final m = _mov(
          activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'CP1'),
          secciones: [
            _seccion(SeccionChecklist.hidraulico, [
              _item('hid_fugas_aceite', 'Fugas de aceite', EstadoItem.malEstadoOperativo),
              _item('hid_bomba', 'Bomba hidráulica', EstadoItem.noOperativo),
            ]),
            _seccion(SeccionChecklist.caracolYChute, [
              _item('car_chute', 'Chute', EstadoItem.malEstadoOperativo),
            ]),
            _seccion(SeccionChecklist.accesorios, [
              _item('acc_bomba_repuesto', 'Bomba de repuesto', EstadoItem.malEstadoOperativo),
            ]),
          ],
        );

        // Act
        final maquina = HistorialActivoService.filas('AQ6', [m]);
        final caracol = HistorialActivoService.filas('CP1', [m]);

        // Assert
        expect(maquina.single.hallazgos, 2);
        expect(caracol.single.hallazgos, 1);
      });

      test('filas: horómetro solo si es la máquina', () {
        // Arrange
        final m = _mov(
          activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'CP1'),
          horometro: 120.0,
        );

        // Act
        final caracol = HistorialActivoService.filas('CP1', [m]);
        final maquina = HistorialActivoService.filas('AQ6', [m]);

        // Assert
        expect(caracol.single.horometro, isNull);
        expect(maquina.single.horometro, closeTo(120.0, 0.0001));
      });

      test('filas: requerimientos y confirmada por serie', () {
        // Arrange
        final m = _mov(
          confirmada: true,
          requerimientos: [
            _requerimiento('AQ6', 'OT-00001'),
            _requerimiento('CP1', 'OT-00002'),
          ],
        );

        // Act
        final resultado = HistorialActivoService.filas('AQ6', [m]);

        // Assert
        expect(resultado.single.requerimientos, 1);
        expect(resultado.single.confirmada, isTrue);
      });

      test('filas: marca la discrepancia solo en el activo al que le tocó una OT', () {
        // Arrange
        final m = _mov(
          activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'AQ2'),
          discrepancia: DiscrepanciaMovimiento(
            observacion: 'x',
            ots: const [
              OtDiscrepancia(activoTipo: 'maquina', serie: 'AQ6', ticketId: 'OT-1'),
            ],
            porUid: 'op1',
            porNombre: 'Op',
            fecha: DateTime(2026, 1, 1),
          ),
        );

        // Act
        final maquina = HistorialActivoService.filas('AQ6', [m]).single;
        final caracol = HistorialActivoService.filas('AQ2', [m]).single;

        // Assert
        expect(maquina.discrepancia, EstadoDiscrepancia.pendiente);
        expect(caracol.discrepancia, isNull);
      });

      test('filas: sin discrepancia no hay marca', () {
        expect(HistorialActivoService.filas('AQ6', [_mov()]).single.discrepancia, isNull);
      });

      test('filas: horasDelViaje en un retorno', () {
        // Arrange
        final salida = _mov(
          id: 'salida',
          tipo: TipoMovimiento.salida,
          fecha: DateTime(2026, 1, 1, 8, 30),
          horometro: 100.0,
        );
        final retorno = _mov(
          id: 'retorno',
          tipo: TipoMovimiento.retorno,
          fecha: DateTime(2026, 1, 2, 17, 0),
          horometro: 112.5,
        );

        // Act
        final resultado = HistorialActivoService.filas('AQ6', [salida, retorno]);

        // Assert
        final fila = resultado.singleWhere((f) => f.movimientoId == 'retorno');
        expect(fila.horasDelViaje, closeTo(12.5, 0.0001));
      });

      test('filas: horasDelViaje usa la salida anterior más reciente', () {
        // Arrange
        final salidaVieja = _mov(
          id: 'salida-vieja',
          tipo: TipoMovimiento.salida,
          fecha: DateTime(2026, 1, 1, 8, 30),
          horometro: 90.0,
        );
        final salidaReciente = _mov(
          id: 'salida-reciente',
          tipo: TipoMovimiento.salida,
          fecha: DateTime(2026, 1, 5, 8, 30),
          horometro: 100.0,
        );
        final retorno = _mov(
          id: 'retorno',
          tipo: TipoMovimiento.retorno,
          fecha: DateTime(2026, 1, 10, 17, 0),
          horometro: 110.0,
        );

        // Act
        final resultado = HistorialActivoService.filas(
          'AQ6',
          [salidaVieja, salidaReciente, retorno],
        );

        // Assert
        final fila = resultado.singleWhere((f) => f.movimientoId == 'retorno');
        expect(fila.horasDelViaje, closeTo(10.0, 0.0001));
      });

      test('filas: horasDelViaje nulo sin salida previa o negativo', () {
        // Arrange
        final retornoSinSalida = _mov(
          id: 'retorno-sin-salida',
          tipo: TipoMovimiento.retorno,
          fecha: DateTime(2026, 1, 2, 17, 0),
          horometro: 110.0,
        );
        final salida = _mov(
          id: 'salida',
          tipo: TipoMovimiento.salida,
          fecha: DateTime(2026, 1, 1, 8, 30),
          horometro: 100.0,
        );
        final retornoMenor = _mov(
          id: 'retorno-menor',
          tipo: TipoMovimiento.retorno,
          fecha: DateTime(2026, 1, 2, 17, 0),
          horometro: 95.0,
        );

        // Act
        final sinSalida = HistorialActivoService.filas('AQ6', [retornoSinSalida]);
        final negativo = HistorialActivoService.filas('AQ6', [salida, retornoMenor]);

        // Assert
        expect(sinSalida.single.horasDelViaje, isNull);
        final filaNegativa = negativo.singleWhere((f) => f.movimientoId == 'retorno-menor');
        expect(filaNegativa.horasDelViaje, isNull);
      });
    });
  });
}

// ------------------------------------------------------------------ Helpers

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

RequerimientoGenerado _requerimiento(String serie, String codigo) => RequerimientoGenerado(
      ticketId: 'ticket-$codigo',
      ticketCodigo: codigo,
      activoTipo: 'maquina',
      serie: serie,
      creada: true,
      itemIds: const ['hid_fugas_aceite'],
      fecha: DateTime(2026, 1, 1),
    );
