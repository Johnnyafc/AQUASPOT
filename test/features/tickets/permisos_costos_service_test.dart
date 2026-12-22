// test/features/tickets/permisos_costos_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/features/tickets/domain/constant/tarifa_mano_obra.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/permisos_costos_service.dart';

void main() {
  group('PermisosCostosService', () {
    group('puedeVerCostos', () {
      test('puedeVerCostos: solo admin', () {
        // Arrange & Act & Assert
        for (final rol in RolUsuario.values) {
          final puede = PermisosCostosService.puedeVerCostos(rol);
          if (rol == RolUsuario.admin) {
            expect(puede, isTrue);
          } else {
            expect(puede, isFalse);
          }
        }
        expect(TarifaManoObra.precioHoraCotizado, closeTo(25.0, 0.0001));
      });
    });
  });
}
