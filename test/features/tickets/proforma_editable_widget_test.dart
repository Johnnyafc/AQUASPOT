// test/features/tickets/proforma_editable_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/tickets/domain/entities/actividad_registrada_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/repuesto_registrado_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/proforma_costos_evaluacion_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/proforma_editable_service.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/proforma_editable_widget.dart';

void main() {
  group('ProformaEditableWidget', () {
    testWidgets('editable muestra y dispara botones', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      var agregoActividad = false;
      int? destinoQuitado;
      int? lineaQuitada;
      await tester.pumpWidget(
        _montar(
          modelo: ProformaEditable(
            actividades: [
              _act('CSC1', repuestos: [_rep('ELC1', 2)]),
            ],
            adicionales: const [],
          ),
          onAgregarActividad: () => agregoActividad = true,
          onQuitarRepuesto: (destino, linea) {
            destinoQuitado = destino;
            lineaQuitada = linea;
          },
        ),
      );

      // Act
      await tester.tap(find.byKey(const Key('proforma_agregar_actividad')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('proforma_quitar_repuesto_0_0')));
      await tester.pump();

      // Assert
      expect(agregoActividad, isTrue);
      expect(destinoQuitado, 0);
      expect(lineaQuitada, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('no editable oculta botones', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(
        _montar(
          modelo: ProformaEditable(
            actividades: [
              _act('CSC1', repuestos: [_rep('ELC1', 2)]),
            ],
            adicionales: const [],
          ),
          editable: false,
          avisoBloqueo: 'Bloqueado',
        ),
      );

      // Act
      await tester.pump();

      // Assert
      expect(find.byKey(const Key('proforma_agregar_actividad')), findsNothing);
      expect(find.text('Bloqueado'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('360 px sin overflow', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(
        _montar(
          modelo: ProformaEditable(
            actividades: [
              _act('CSC1', repuestos: [_rep('ELC1', 2)]),
              _act('CSC2', horas: 4),
            ],
            adicionales: const [],
          ),
          resumen: _resumenConAsistencia(),
        ),
      );

      // Act
      await tester.pump();

      // Assert
      expect(tester.takeException(), isNull);
    });

    testWidgets('muestra el bloque de asistencia en sitio con su subtotal', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(
        _montar(
          modelo: ProformaEditable(actividades: [_act('CSC1')], adicionales: const []),
          resumen: _resumenConAsistencia(),
        ),
      );

      // Act
      await tester.pump();

      // Assert
      expect(find.byKey(const Key('proforma_bloque_asistencia')), findsOneWidget);
      expect(find.text('VIATICOS: ALMUERZO'), findsOneWidget);
      expect(find.text('ASISTENCIA EN SITIO: ACUISHRIMP'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin asistencia en sitio no hay bloque', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(
        _montar(modelo: ProformaEditable(actividades: [_act('CSC1')], adicionales: const [])),
      );

      // Act
      await tester.pump();

      // Assert
      expect(find.byKey(const Key('proforma_bloque_asistencia')), findsNothing);
    });

    testWidgets('no muestra el texto Incluye ni la sección de adicionales', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(
        _montar(
          modelo: ProformaEditable(
            actividades: [
              ActividadRegistradaEntity(
                codigo: 'CSC1',
                nombre: 'Actividad CSC1',
                horasHombre: 4,
                observacion: '',
                incluye: 'Incluye: 2 TERMINAL AZUL.',
                repuestos: [_rep('ELC1', 2)],
              ),
            ],
            adicionales: const [],
          ),
        ),
      );

      // Act
      await tester.pump();

      // Assert
      expect(find.text('Incluye: 2 TERMINAL AZUL.'), findsNothing);
      expect(find.text('Repuestos adicionales (Comercial)'), findsNothing);
    });
  });
}

// ---------------------------------------------------------------------------
// Helpers (valores fijos)
// ---------------------------------------------------------------------------

void usarTamano(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _montar({
  required ProformaEditable modelo,
  ResumenProformaCostos? resumen,
  bool editable = true,
  String? avisoBloqueo,
  VoidCallback? onAgregarActividad,
  void Function(int destino, int linea)? onQuitarRepuesto,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: ProformaEditableWidget(
          modelo: modelo,
          resumen: resumen ?? _resumenVacio(),
          costoHH: 6.25,
          pvpHH: 12.5,
          editable: editable,
          avisoBloqueo: avisoBloqueo,
          onAgregarActividad: onAgregarActividad ?? () {},
          onQuitarActividad: (_) {},
          onEditarHoras: (_) {},
          onAgregarRepuesto: (_) {},
          onEditarRepuesto: (_, _) {},
          onQuitarRepuesto: onQuitarRepuesto ?? (_, _) {},
        ),
      ),
    ),
  );
}

ResumenProformaCostos _resumenVacio() {
  return const ResumenProformaCostos(
    filas: [],
    totalCosto: 0,
    totalPvp: 0,
    totalOperativo: 0,
    totalRecomendado: 0,
    totalGeneral: 0,
    utilidad: 0,
    porcentajeGanancia: 0,
  );
}

ResumenProformaCostos _resumenConAsistencia() {
  return const ResumenProformaCostos(
    filas: [
      FilaProformaCostos(
        tipo: TipoFilaProforma.rubroAsistenciaSitio,
        punto: 1,
        codigo: 'ASISTENCIA EN SITIO',
        descripcion: 'VIATICOS: ALMUERZO',
        unidad: 'UNIDAD',
        cantidad: 1,
        costoUnitario: 3.5,
        costoTotal: 3.5,
        pvpUnitario: 7,
        pvpTotal: 7,
      ),
      FilaProformaCostos(
        tipo: TipoFilaProforma.subtotalAsistenciaSitio,
        punto: 1,
        codigo: 'TOTAL DE ASISTENCIA EN SITIO',
        descripcion: 'ASISTENCIA EN SITIO: ACUISHRIMP',
        unidad: 'UNIDAD',
        cantidad: 1,
        costoUnitario: 3.5,
        costoTotal: 3.5,
        pvpUnitario: 7,
        pvpTotal: 7,
      ),
    ],
    totalCosto: 3.5,
    totalPvp: 7,
    totalOperativo: 7,
    totalRecomendado: 0,
    totalGeneral: 7,
    utilidad: 3.5,
    porcentajeGanancia: 50,
  );
}

ActividadRegistradaEntity _act(
  String codigo, {
  double horas = 0,
  List<RepuestoRegistradoEntity> repuestos = const [],
}) {
  return ActividadRegistradaEntity(
    codigo: codigo,
    nombre: 'Actividad $codigo',
    horasHombre: horas,
    observacion: '',
    repuestos: repuestos,
  );
}

RepuestoRegistradoEntity _rep(String codigo, double cantidad) {
  return RepuestoRegistradoEntity(
    codigo: codigo,
    descripcion: 'Repuesto $codigo',
    cantidad: cantidad,
    costoUnitario: 1,
    pvpUnitario: 2,
  );
}
