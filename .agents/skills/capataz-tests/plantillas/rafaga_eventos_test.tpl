// ============================================================================
// PLANTILLA: ráfaga de eventos (Event Storm) — SOLO si el blueprint lo pide
// (mapas FlutterMap, zoom/pan, listas largas, buscadores con debounce).
// REGLAS (cumplirlas siempre; este bloque NO se copia al test):
//  1. Se agrega como testWidgets dentro del archivo de test del widget (usa su helper montar()).
//  2. Tamaño fijo Size(800, 600) con addTearDown de reset.
//  3. >= 30 eventos seguidos SIN pumpAndSettle entre ellos (PointerScrollEvent, enterText, etc.).
//  4. Medir con Stopwatch; límite tomado de la tabla (por defecto 3000 ms).
//  5. Variante "cierre abrupto": tras la ráfaga, quitar el widget (pumpWidget(SizedBox())) y
//     tester.pump(const Duration(seconds: 1)) para detectar Timers/Futures con setState tras dispose.
//  6. Siempre: expect(tester.takeException(), isNull).
// ============================================================================

    testWidgets('{{caso}}: ráfaga de {{n_eventos}} eventos', (tester) async {
      // Arrange
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(montar({{valores_del_caso}}, null));
      await tester.pumpAndSettle();

      // Act
      final sw = Stopwatch()..start();
      for (var i = 0; i < {{n_eventos}}; i++) {
        {{evento}} // p. ej. await tester.sendEventToBinding(PointerScrollEvent(position: const Offset(400, 300), scrollDelta: Offset(0, i.isEven ? 120 : -120)));
      }
      await tester.pump();
      sw.stop();

      // Cierre abrupto (si la tabla lo pide)
      {{cierre_abrupto}} // await tester.pumpWidget(const SizedBox()); await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(tester.takeException(), isNull);
      expect(sw.elapsedMilliseconds, lessThan({{limite_ms}}));
    });
