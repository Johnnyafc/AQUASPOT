// ============================================================================
// PLANTILLA: test de servicio de dominio (Aquaspot Postventa)
// REGLAS (cumplirlas siempre; este bloque de comentarios NO se copia al test):
//  1. Ruta: test/features/<feature>/<servicio>_test.dart; primera línea = comentario con la ruta.
//  2. Imports: SOLO flutter_test + package:aquaspot_postventa/... de DOMINIO.
//     Prohibido: data/, presentation/, Firebase, material.dart, imports relativos.
//  3. Un group por servicio, un group por método, UN test POR FILA de la tabla.
//     Nombre del test: '<método>: <caso>' (el caso tal cual está en la tabla).
//  4. Cada test con comentarios // Arrange  // Act  // Assert.
//  5. Datos fijos: prohibido DateTime.now(), Random, red. Fecha: DateTime(2026, 1, 1).
//  6. double → expect(x, closeTo(v, 0.0001)). Conteos, textos, bool → igualdad exacta.
//  7. El esperado se escribe LITERAL desde la tabla. Prohibido calcularlo con el mismo
//     servicio o copiando su fórmula.
//  8. Entidades repetidas → helper privado al final (_item({...})) con valores por defecto fijos;
//     cada test pasa solo lo que cambia.
//  9. Si el servicio no existe: créalo con las firmas del blueprint y `throw UnimplementedError();`.
// 10. No inventar casos. Fila ambigua → DETENERSE y reportar.
// ============================================================================

// test/features/{{feature}}/{{archivo_test}}.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/{{feature}}/domain/services/{{archivo_servicio}}.dart';
{{imports_entidades_dominio}}

void main() {
  group('{{Servicio}}', () {
    group('{{metodo}}', () {
      // ↓ Repetir este test una vez por fila de la tabla del blueprint.
      test('{{metodo}}: {{caso}}', () {
        // Arrange
        {{entrada}}

        // Act
        final resultado = {{Servicio}}.{{metodo}}({{argumentos}});

        // Assert
        {{expect}}
      });
    });
  });
}

// Helpers: valores por defecto fijos. Ejemplo:
// ItemInventarioEntity _item({String codigo = 'X1', double? costo}) => ItemInventarioEntity(
//       codigo: codigo,
//       descripcion: 'D',
//       stockDisponible: 1,
//       fechaActualizacion: DateTime(2026, 1, 1),
//       costoUnitario: costo,
//     );
{{helpers}}
