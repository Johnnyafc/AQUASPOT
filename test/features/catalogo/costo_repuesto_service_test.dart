// test/features/catalogo/costo_repuesto_service_test.dart

import 'package:aquaspot_postventa/features/catalogo/domain/services/costo_repuesto_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CostoRepuestoService - Reglas de cálculo y negocio', () {
    test('factorPvpDefecto es exactamente 0.5', () {
      expect(CostoRepuestoService.factorPvpDefecto, 0.5);
    });

    test('calcularPvp calcula correctamente con factor 0.5 y redondea a 2 decimales', () {
      expect(CostoRepuestoService.calcularPvp(7.49, 0.5), 14.98);
      expect(CostoRepuestoService.calcularPvp(1680.0, 0.5), 3360.0);
      expect(CostoRepuestoService.calcularPvp(null, 0.5), isNull);
      expect(CostoRepuestoService.calcularPvp(10.0, 0.0), isNull);
      expect(CostoRepuestoService.calcularPvp(10.0, -0.5), isNull);
    });

    test('calcularFactor despeja correctamente el factor inverso', () {
      expect(CostoRepuestoService.calcularFactor(7.49, 14.98), 0.5);
      expect(CostoRepuestoService.calcularFactor(null, 14.98), isNull);
      expect(CostoRepuestoService.calcularFactor(7.49, null), isNull);
      expect(CostoRepuestoService.calcularFactor(0.0, 10.0), isNull);
      expect(CostoRepuestoService.calcularFactor(10.0, 0.0), isNull);
    });

    test('totalLinea calcula cantidad x valorUnitario', () {
      expect(CostoRepuestoService.totalLinea(10.0, 3.0), 30.0);
      expect(CostoRepuestoService.totalLinea(7.49, 2.0), 14.98);
      expect(CostoRepuestoService.totalLinea(null, 3.0), isNull);
      expect(CostoRepuestoService.totalLinea(10.0, -1.0), isNull);
    });

    test('aplicaParaEquipo retorna true para cosechadora y contador, false para caracol', () {
      expect(CostoRepuestoService.aplicaParaEquipo('cosechadora'), isTrue);
      expect(CostoRepuestoService.aplicaParaEquipo('Cosechadora'), isTrue);
      expect(CostoRepuestoService.aplicaParaEquipo('contador'), isTrue);
      expect(CostoRepuestoService.aplicaParaEquipo('Contador'), isTrue);
      expect(CostoRepuestoService.aplicaParaEquipo('caracol'), isFalse);
      expect(CostoRepuestoService.aplicaParaEquipo('Caracol'), isFalse);
      expect(CostoRepuestoService.aplicaParaEquipo('otros'), isFalse);
    });

    test('validar detecta factores invalidos (<= 0 o > 1) y costos negativos', () {
      // Factor <= 0
      final errFactorCero = CostoRepuestoService.validar(
        cantidad: 1.0,
        costoUnitario: 10.0,
        pvpUnitario: 20.0,
        factor: 0.0,
      );
      expect(errFactorCero, isNotEmpty);
      expect(errFactorCero.any((e) => e.contains('factor')), isTrue);

      // Factor > 1
      final errFactorMayor = CostoRepuestoService.validar(
        cantidad: 1.0,
        costoUnitario: 10.0,
        pvpUnitario: 20.0,
        factor: 1.5,
      );
      expect(errFactorMayor, isNotEmpty);
      expect(errFactorMayor.any((e) => e.contains('factor')), isTrue);

      // Costo negativo
      final errCostoNegativo = CostoRepuestoService.validar(
        cantidad: 1.0,
        costoUnitario: -5.0,
        pvpUnitario: 20.0,
        factor: 0.5,
      );
      expect(errCostoNegativo, isNotEmpty);
      expect(errCostoNegativo.any((e) => e.contains('costo')), isTrue);

      // PVP negativo
      final errPvpNegativo = CostoRepuestoService.validar(
        cantidad: 1.0,
        costoUnitario: 5.0,
        pvpUnitario: -20.0,
        factor: 0.5,
      );
      expect(errPvpNegativo, isNotEmpty);
      expect(errPvpNegativo.any((e) => e.contains('PVP')), isTrue);

      // Cantidad negativa
      final errCantidadNegativa = CostoRepuestoService.validar(
        cantidad: -1.0,
        costoUnitario: 5.0,
        pvpUnitario: 10.0,
        factor: 0.5,
      );
      expect(errCantidadNegativa, isNotEmpty);

      // Todo válido
      final ok = CostoRepuestoService.validar(
        cantidad: 2.0,
        costoUnitario: 10.0,
        pvpUnitario: 20.0,
        factor: 0.5,
      );
      expect(ok, isEmpty);
    });
  });
}
