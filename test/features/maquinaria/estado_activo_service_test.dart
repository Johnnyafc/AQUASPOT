// test/features/maquinaria/estado_activo_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/estado_activo_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';

void main() {
  group('EstadoActivoService', () {
    group('idDoc', () {
      test("idDoc: 'Contador AQUASPOT' y 'a/b'", () {
        // Arrange
        const serieContador = 'Contador AQUASPOT';
        const serieConBarra = 'a/b';

        // Act
        final idContador = EstadoActivoService.idDoc(serieContador, TipoActivoMaquinaria.contador);
        final idConBarra = EstadoActivoService.idDoc(serieConBarra, TipoActivoMaquinaria.maquina);

        // Assert
        expect(idContador, 'CONTADOR AQUASPOT__contador');
        expect(idConBarra, 'A-B');
      });

      test('idDoc: máquina y caracol con la misma serie no comparten documento', () {
        // Act
        final idMaquina = EstadoActivoService.idDoc('AQ8', TipoActivoMaquinaria.maquina);
        final idCaracol = EstadoActivoService.idDoc('aq8', TipoActivoMaquinaria.caracol);

        // Assert
        expect(idMaquina, 'AQ8');
        expect(idCaracol, 'AQ8__caracol');
        expect(idMaquina == idCaracol, isFalse);
      });
    });

    group('tras', () {
      test('tras: salida de máquina AQ6 + caracol CP3', () {
        // Arrange
        final m = _movimiento(
          activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'CP3'),
        );

        // Act
        final estados = EstadoActivoService.tras(m);

        // Assert
        expect(estados.length, 2);
        expect(estados.map((e) => e.tipo).toList(), [
          TipoActivoMaquinaria.maquina,
          TipoActivoMaquinaria.caracol,
        ]);
        expect(estados.map((e) => e.serie).toList(), ['AQ6', 'CP3']);
        expect(estados.map((e) => e.ubicacion).toList(), [
          UbicacionActivo.camaronera,
          UbicacionActivo.camaronera,
        ]);
        expect(estados.map((e) => e.camaronera).toList(), ['Camanglar', 'Camanglar']);
      });

      test('tras: horómetro solo en la máquina', () {
        // Arrange
        final m = _movimiento(
          activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'CP3'),
          horometro: 2631,
        );

        // Act
        final estados = EstadoActivoService.tras(m);
        final maquina = estados.firstWhere((e) => e.tipo == TipoActivoMaquinaria.maquina);
        final caracol = estados.firstWhere((e) => e.tipo == TipoActivoMaquinaria.caracol);

        // Assert
        expect(maquina.ultimoHorometro, closeTo(2631, 0.0001));
        expect(caracol.ultimoHorometro, isNull);
      });

      test('tras: retorno', () {
        // Arrange
        final m = _movimiento(tipo: TipoMovimiento.retorno);

        // Act
        final estados = EstadoActivoService.tras(m);

        // Assert
        expect(estados.map((e) => e.ubicacion).toList(), [UbicacionActivo.taller]);
        expect(estados.map((e) => e.camaronera).toList(), [null]);
      });

      test('tras: solo contador', () {
        // Arrange
        final m = _movimiento(
          activos: const ActivosViaje(serieContador: 'Contador AQUASPOT'),
          horometro: null,
        );

        // Act
        final estados = EstadoActivoService.tras(m);

        // Assert
        expect(estados.length, 1);
        expect(estados.first.tipo, TipoActivoMaquinaria.contador);
        expect(estados.first.ultimoHorometro, isNull);
      });

      test('tras: último movimiento', () {
        // Arrange
        final m = _movimiento(id: 'mov-1', codigo: 'MOV-00001');

        // Act
        final estados = EstadoActivoService.tras(m);

        // Assert
        expect(estados.map((e) => e.ultimoMovimientoId).toList(), ['mov-1']);
        expect(estados.map((e) => e.ultimoMovimientoCodigo).toList(), ['MOV-00001']);
        expect(estados.map((e) => e.actualizadoEn).toList(), [DateTime(2026, 1, 1)]);
      });
    });
  });
}

MovimientoMaquinaria _movimiento({
  String id = 'mov-1',
  String codigo = 'MOV-00001',
  TipoMovimiento tipo = TipoMovimiento.salida,
  ActivosViaje activos = const ActivosViaje(serieMaquina: 'AQ6'),
  double? horometro = 2631,
  String camaronera = 'Camanglar',
}) =>
    MovimientoMaquinaria(
      id: id,
      codigo: codigo,
      tipo: tipo,
      fecha: DateTime(2026, 1, 1),
      activos: activos,
      horometro: horometro,
      camaronera: camaronera,
      reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor'),
      recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador'),
      secciones: const [],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: DateTime(2026, 1, 1),
    );
