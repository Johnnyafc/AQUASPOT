// test/features/auth/rol_operador_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/enum/segmento_operativo.dart';
import 'package:aquaspot_postventa/features/auth/data/models/usuario_model.dart';

void main() {
  group('UsuarioModel.fromJson: rol operador', () {
    test('fromJson: reconoce el rol operador', () {
      // Arrange
      final json = {'nombre': 'Paul Baque', 'rol': 'operador', 'segmento': 'general'};

      // Act
      final u = UsuarioModel.fromJson(json, 'uid1', 'paul@aquaspot.ec');

      // Assert
      expect(u.rol, RolUsuario.operador);
      expect(u.segmento, SegmentoOperativo.general);
    });

    test('fromJson: ignora mayúsculas y espacios en operador', () {
      // Arrange
      final json = {'nombre': 'Paul Baque', 'rol': ' OPERADOR ', 'segmento': 'general'};

      // Act
      final u = UsuarioModel.fromJson(json, 'uid1', 'paul@aquaspot.ec');

      // Assert
      expect(u.rol, RolUsuario.operador);
    });

    test('fromJson: un rol desconocido sigue siendo desconocido', () {
      // Arrange
      final json = {'nombre': 'X', 'rol': 'inventado', 'segmento': 'general'};

      // Act
      final u = UsuarioModel.fromJson(json, 'uid1', 'x@aquaspot.ec');

      // Assert
      expect(u.rol, RolUsuario.desconocido);
    });
  });
}
