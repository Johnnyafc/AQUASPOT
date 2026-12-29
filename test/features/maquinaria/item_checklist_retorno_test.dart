// test/features/maquinaria/item_checklist_retorno_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/definicion_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/item_checklist_widget.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

const DefinicionItem _itemSimple = DefinicionItem(
  id: 'hid_fugas_aceite',
  nombre: 'Fugas de aceite',
  seccion: SeccionChecklist.hidraulico,
);

const DefinicionItem _itemConCantidad = DefinicionItem(
  id: 'acc_extensiones_hidraulicas',
  nombre: 'Extensiones hidráulicas',
  seccion: SeccionChecklist.accesorios,
  obligatorio: true,
  conCantidad: true,
);

void main() {
  Widget montar({
    required DefinicionItem item,
    RespuestaItem? respuesta,
    EstadoItem? estadoSalida,
    int? cantidadSalida,
    ValueChanged<EstadoItem>? onEstado,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Form(
          child: SingleChildScrollView(
            child: ItemChecklistWidget(
              item: item,
              respuesta: respuesta,
              estadoSalida: estadoSalida,
              cantidadSalida: cantidadSalida,
              onEstado: onEstado ?? ((EstadoItem estado) {}),
              onCantidad: (int? cantidad) {},
              onComentario: (String texto) {},
              onEvidencia: (ArchivoAdjunto archivo) {},
              onQuitarEvidencia: (int indice) {},
            ),
          ),
        ),
      ),
    );
  }

  void usarTamano(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('ItemChecklistWidget', () {
    testWidgets('Retorno: 0 de algo que salió con cantidad no es "No lleva"', (tester) async {
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(
        item: _itemConCantidad,
        respuesta: const RespuestaItem(
          itemId: 'acc_extensiones_hidraulicas',
          estado: EstadoItem.buenEstado,
          cantidad: 0,
        ),
        estadoSalida: EstadoItem.buenEstado,
        cantidadSalida: 2,
      ));

      expect(find.text('No lleva'), findsNothing);
    });

    testWidgets('Retorno: lo que salió "No lleva" sigue fijo como "No lleva"', (tester) async {
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(
        item: _itemConCantidad,
        respuesta: const RespuestaItem(
          itemId: 'acc_extensiones_hidraulicas',
          estado: EstadoItem.buenEstado,
          cantidad: 0,
        ),
        estadoSalida: EstadoItem.buenEstado,
        cantidadSalida: 0,
      ));

      expect(find.text('No lleva'), findsOneWidget);
    });

    testWidgets('ItemChecklistWidget: salió mal: buen estado bloqueado', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final recibidos = <EstadoItem>[];
      await tester.pumpWidget(montar(
        item: _itemSimple,
        estadoSalida: EstadoItem.malEstadoOperativo,
        onEstado: recibidos.add,
      ));

      // Act
      await tester.tap(find.byKey(const Key('item_hid_fugas_aceite_buen')));
      await tester.pump();

      // Assert
      expect(recibidos, isEmpty);
      expect(find.byIcon(Icons.lock_outline), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ItemChecklistWidget: salió mal: mal y no operativo activos', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final recibidos = <EstadoItem>[];
      await tester.pumpWidget(montar(
        item: _itemSimple,
        estadoSalida: EstadoItem.malEstadoOperativo,
        onEstado: recibidos.add,
      ));

      // Act
      await tester.tap(find.byKey(const Key('item_hid_fugas_aceite_mal')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('item_hid_fugas_aceite_no')));
      await tester.pump();

      // Assert
      expect(recibidos, [EstadoItem.malEstadoOperativo, EstadoItem.noOperativo]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ItemChecklistWidget: sin estado de salida todo activo', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      final recibidos = <EstadoItem>[];
      await tester.pumpWidget(montar(
        item: _itemSimple,
        estadoSalida: null,
        onEstado: recibidos.add,
      ));

      // Act
      await tester.tap(find.byKey(const Key('item_hid_fugas_aceite_buen')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('item_hid_fugas_aceite_mal')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('item_hid_fugas_aceite_no')));
      await tester.pump();

      // Assert
      expect(recibidos, [
        EstadoItem.buenEstado,
        EstadoItem.malEstadoOperativo,
        EstadoItem.noOperativo,
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ItemChecklistWidget: muestra de cómo salió', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));

      // Act
      await tester.pumpWidget(montar(
        item: _itemSimple,
        estadoSalida: EstadoItem.noOperativo,
      ));

      // Assert
      expect(find.text('Salió: No operativo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ItemChecklistWidget: muestra cantidad de salida', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));

      // Act
      await tester.pumpWidget(montar(
        item: _itemConCantidad,
        respuesta: const RespuestaItem(
          itemId: 'acc_extensiones_hidraulicas',
          estado: EstadoItem.buenEstado,
        ),
        cantidadSalida: 4,
      ));

      // Assert
      expect(find.text('Salieron 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ItemChecklistWidget: 360 px sin desbordes con candados', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));

      // Act
      await tester.pumpWidget(montar(
        item: _itemConCantidad,
        estadoSalida: EstadoItem.malEstadoOperativo,
      ));
      await tester.pump();

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
