// test/features/maquinaria/item_checklist_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/definicion_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/item_checklist_widget.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/selector_archivo_widget.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

const DefinicionItem _itemSimple = DefinicionItem(
  id: 'hid_fugas_aceite',
  nombre: 'Fugas de aceite',
  seccion: SeccionChecklist.hidraulico,
);

const DefinicionItem _itemConCantidad = DefinicionItem(
  id: 'acc_extensiones_hidraulicas',
  nombre: 'Extensiones hidráulicas de la pluma principal y de la pluma auxiliar',
  seccion: SeccionChecklist.accesorios,
  obligatorio: true,
  conCantidad: true,
);

void main() {
  Widget montar({
    required DefinicionItem item,
    RespuestaItem? respuesta,
    ValueChanged<EstadoItem>? onEstado,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Form(
          child: SingleChildScrollView(
            child: ItemChecklistWidget(
              item: item,
              respuesta: respuesta,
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
    testWidgets('ItemChecklistWidget: tocar un estado llama al callback', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      EstadoItem? recibido;
      await tester.pumpWidget(montar(
        item: _itemSimple,
        onEstado: (EstadoItem estado) => recibido = estado,
      ));

      // Act
      await tester.tap(find.byKey(const Key('item_hid_fugas_aceite_mal')));
      await tester.pump();

      // Assert
      expect(recibido, EstadoItem.malEstadoOperativo);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ItemChecklistWidget: hallazgo muestra comentario y evidencias', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(
        item: _itemSimple,
        respuesta: const RespuestaItem(
          itemId: 'hid_fugas_aceite',
          estado: EstadoItem.malEstadoOperativo,
        ),
      ));

      // Assert
      expect(find.byKey(const Key('item_hid_fugas_aceite_comentario')), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is SelectorArchivoWidget && !w.esVideo),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) => w is SelectorArchivoWidget && w.esVideo),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('ItemChecklistWidget: buen estado no muestra comentario', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(
        item: _itemSimple,
        respuesta: const RespuestaItem(
          itemId: 'hid_fugas_aceite',
          estado: EstadoItem.buenEstado,
        ),
      ));

      // Assert
      expect(find.byKey(const Key('item_hid_fugas_aceite_comentario')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ItemChecklistWidget: 360 px sin desbordes', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(
        item: _itemConCantidad,
        respuesta: const RespuestaItem(
          itemId: 'acc_extensiones_hidraulicas',
          estado: EstadoItem.malEstadoOperativo,
          cantidad: 2,
          comentario: 'Faltan dos piezas del kit',
        ),
      ));
      await tester.pump();

      // Assert
      expect(tester.takeException(), isNull);
    });

    testWidgets('ItemChecklistWidget: con cantidad', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(
        item: _itemConCantidad,
        respuesta: const RespuestaItem(
          itemId: 'acc_extensiones_hidraulicas',
          estado: EstadoItem.buenEstado,
        ),
      ));

      // Assert
      expect(find.byKey(const Key('item_acc_extensiones_hidraulicas_cantidad')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
