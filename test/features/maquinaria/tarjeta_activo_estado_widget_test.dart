// test/features/maquinaria/tarjeta_activo_estado_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/fila_estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/tarjeta_activo_estado_widget.dart';

Widget _montar(FilaEstadoActivo fila, int? dias, VoidCallback onTap) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TarjetaActivoEstadoWidget(fila, dias, onTap),
        ),
      ),
    );

void _usarTamano(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('TarjetaActivoEstadoWidget', () {
    testWidgets('TarjetaActivoEstadoWidget: en taller', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));
      const fila = FilaEstadoActivo(
        serie: 'AQ6',
        tipo: TipoActivoMaquinaria.maquina,
        estado: EstadoActivo(
          serie: 'AQ6',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.taller,
        ),
      );

      // Act
      await tester.pumpWidget(_montar(fila, null, () {}));

      // Assert
      expect(find.text('AQ6'), findsOneWidget);
      expect(find.text('En bodega'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaActivoEstadoWidget: en camaronera con días y horómetro', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));
      const fila = FilaEstadoActivo(
        serie: 'AQ8',
        tipo: TipoActivoMaquinaria.maquina,
        estado: EstadoActivo(
          serie: 'AQ8',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.camaronera,
          camaronera: 'EXPALSA',
          ultimoHorometro: 120.5,
          ultimoMovimientoCodigo: 'MOV-00003',
        ),
      );

      // Act
      await tester.pumpWidget(_montar(fila, 4, () {}));

      // Assert
      expect(find.text('En EXPALSA'), findsOneWidget);
      expect(find.textContaining('Desde hace 4 día'), findsOneWidget);
      expect(find.text('Horómetro: 120.5'), findsOneWidget);
      expect(find.text('Último movimiento: MOV-00003'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaActivoEstadoWidget: sin registrar', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));
      const fila = FilaEstadoActivo(serie: 'AQ3', tipo: TipoActivoMaquinaria.caracol);

      // Act
      await tester.pumpWidget(_montar(fila, null, () {}));

      // Assert
      expect(find.text('Sin registrar'), findsOneWidget);
      expect(find.textContaining('Horómetro'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaActivoEstadoWidget: tocar llama al callback', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));
      var toques = 0;
      const fila = FilaEstadoActivo(serie: 'AQ6', tipo: TipoActivoMaquinaria.maquina);
      await tester.pumpWidget(_montar(fila, null, () {
        toques++;
      }));

      // Act
      await tester.tap(find.byType(TarjetaActivoEstadoWidget));
      await tester.pump();

      // Assert
      expect(toques, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaActivoEstadoWidget: 360 px sin desbordes', (tester) async {
      // Arrange
      _usarTamano(tester, const Size(360, 800));
      const fila = FilaEstadoActivo(
        serie: 'AQ8',
        tipo: TipoActivoMaquinaria.maquina,
        estado: EstadoActivo(
          serie: 'AQ8',
          tipo: TipoActivoMaquinaria.maquina,
          ubicacion: UbicacionActivo.camaronera,
          camaronera: 'Camaronera Santa Rosa de Lima Sector Norte Operativo',
        ),
      );

      // Act
      await tester.pumpWidget(_montar(fila, 4, () {}));

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
