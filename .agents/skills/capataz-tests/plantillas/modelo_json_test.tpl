// ============================================================================
// PLANTILLA: test de modelo fromJson / toJson (capa data)
// REGLAS (cumplirlas siempre; este bloque NO se copia al test):
//  1. Ruta: test/features/<feature>/<modelo>_test.dart; primera línea = comentario con la ruta.
//  2. Imports: flutter_test + package:aquaspot_postventa/... (el modelo y su entidad). Sin Firebase real:
//     si el modelo usa Timestamp, construirlo con Timestamp.fromDate(DateTime(2026, 1, 1)).
//  3. Un test por fila de la tabla. Siempre que la tabla lo pida, cubrir los 3 tipos de caso:
//     a) JSON completo → todos los campos leídos.
//     b) TICKET ANTIGUO: JSON SIN el campo nuevo (clave ausente) → no lanza y usa el valor por defecto.
//     c) toJson: qué claves SE escriben y cuáles NO (expect(json.containsKey('x'), isFalse)).
//  4. Tipos: num de Firestore puede llegar como int → probar 5 (int) además de 5.0 cuando sea double.
//  5. Fecha fija DateTime(2026, 1, 1). Decimales con closeTo(v, 0.0001).
//  6. Esperados LITERALES de la tabla. No inventar casos.
// ============================================================================

// test/features/{{feature}}/{{archivo_test}}.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/{{feature}}/data/models/{{archivo_modelo}}.dart';

void main() {
  group('{{Modelo}}', () {
    // a) JSON completo
    test('fromJson: {{caso_completo}}', () {
      // Arrange
      final json = <String, dynamic>{
        {{json_completo}}
      };

      // Act
      final modelo = {{Modelo}}.{{constructor_json}}(json);

      // Assert
      {{expect_completo}}
    });

    // b) Ticket antiguo (campo ausente)
    test('fromJson: {{caso_antiguo}}', () {
      // Arrange
      final json = <String, dynamic>{
        {{json_sin_campo}}
      };

      // Act
      final modelo = {{Modelo}}.{{constructor_json}}(json);

      // Assert
      {{expect_por_defecto}}
    });

    // c) toJson: claves que se escriben / no se escriben
    test('toJson: {{caso_to_json}}', () {
      // Arrange
      final modelo = {{instancia_modelo}};

      // Act
      final json = modelo.{{metodo_to_json}}();

      // Assert
      {{expect_claves}} // p. ej. expect(json.containsKey('costoUnitario'), isFalse);
    });
  });
}
