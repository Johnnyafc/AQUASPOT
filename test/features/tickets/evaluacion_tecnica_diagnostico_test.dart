// test/features/tickets/evaluacion_tecnica_diagnostico_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/fallas/domain/entities/metrica_falla_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/diagnostico_evaluacion_service.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/tarjeta_diagnostico_falla_evaluacion.dart';

const _fallaA = DiagnosticoFallaEntity(
  categoria: 'Eléctrico',
  subcategoria: 'Comap',
  falla: 'Falla en tarjeta',
);

const _fallaB = DiagnosticoFallaEntity(
  categoria: 'Mecánico',
  falla: 'Fuga',
);

void main() {
  group('DiagnosticoEvaluacionService', () {
    group('conDiagnostico', () {
      test('conDiagnostico: conserva el resto del ticket', () {
        // Arrange
        final ticket = _ticket(fallaReportada: 'x');

        // Act
        final resultado = DiagnosticoEvaluacionService.conDiagnostico(
          ticket,
          [_fallaA],
        );

        // Assert
        expect(resultado.id, 'REQ-1');
        expect(resultado.clienteId, 'c1');
        expect(resultado.fallaReportada, 'x');
        expect(resultado.diagnosticoFallas, [_fallaA]);
      });

      test('conDiagnostico: lista vacía reemplaza', () {
        // Arrange
        final ticket = _ticket(diagnosticoFallas: const [_fallaA]);

        // Act
        final resultado = DiagnosticoEvaluacionService.conDiagnostico(
          ticket,
          const [],
        );

        // Assert
        expect(resultado.diagnosticoFallas.isEmpty, isTrue);
      });

      test('conDiagnostico: copia defensiva', () {
        // Arrange
        final lista = <DiagnosticoFallaEntity>[_fallaA];
        final ticket = _ticket();

        // Act
        final resultado = DiagnosticoEvaluacionService.conDiagnostico(
          ticket,
          lista,
        );
        lista.add(_fallaB);

        // Assert
        expect(resultado.diagnosticoFallas, [_fallaA]);
        expect(resultado.diagnosticoFallas.length, 1);
      });
    });

    group('etiqueta', () {
      test('etiqueta: tres partes', () {
        // Arrange
        const falla = _fallaA;

        // Act
        final resultado = DiagnosticoEvaluacionService.etiqueta(falla);

        // Assert
        expect(resultado, 'Eléctrico › Comap › Falla en tarjeta');
      });

      test('etiqueta: subcategoría vacía', () {
        // Arrange
        const falla = _fallaB;

        // Act
        final resultado = DiagnosticoEvaluacionService.etiqueta(falla);

        // Assert
        expect(resultado, 'Mecánico › Fuga');
      });
    });

    group('debeReaccionar', () {
      test('debeReaccionar: regla del listener', () {
        // Arrange
        const envioFalso = false;
        const envioVerdadero = true;

        // Act
        final sinEnvio = DiagnosticoEvaluacionService.debeReaccionar(
          envioIniciado: envioFalso,
        );
        final conEnvio = DiagnosticoEvaluacionService.debeReaccionar(
          envioIniciado: envioVerdadero,
        );

        // Assert
        expect(sinEnvio, isFalse);
        expect(conEnvio, isTrue);
      });
    });
  });

  group('TarjetaDiagnosticoFallaEvaluacion', () {
    testWidgets('sin fallas (360x800)', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(montar(fallas: const [], habilitado: true));

      // Act
      await tester.pump();

      // Assert
      expect(find.textContaining('Sin diagnóstico'), findsOneWidget);
      expect(find.text('Asignar diagnóstico'), findsOneWidget);
      expect(find.byType(Chip), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin fallas (1440x900)', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      await tester.pumpWidget(montar(fallas: const [], habilitado: true));

      // Act
      await tester.pump();

      // Assert
      expect(find.textContaining('Sin diagnóstico'), findsOneWidget);
      expect(find.text('Asignar diagnóstico'), findsOneWidget);
      expect(find.byType(Chip), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('con 2 fallas (360x800)', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(
        montar(fallas: const [_fallaA, _fallaB], habilitado: true),
      );

      // Act
      await tester.pump();

      // Assert
      expect(find.byType(Chip), findsNWidgets(2));
      expect(find.text('Eléctrico › Comap › Falla en tarjeta'), findsOneWidget);
      expect(find.text('Mecánico › Fuga'), findsOneWidget);
      expect(find.text('Editar diagnóstico'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('con 2 fallas (1440x900)', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      await tester.pumpWidget(
        montar(fallas: const [_fallaA, _fallaB], habilitado: true),
      );

      // Act
      await tester.pump();

      // Assert
      expect(find.byType(Chip), findsNWidgets(2));
      expect(find.text('Eléctrico › Comap › Falla en tarjeta'), findsOneWidget);
      expect(find.text('Mecánico › Fuga'), findsOneWidget);
      expect(find.text('Editar diagnóstico'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('botón habilitado', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      var contador = 0;
      await tester.pumpWidget(
        montar(
          fallas: const [],
          habilitado: true,
          onAbrir: () {
            contador++;
          },
        ),
      );

      // Act
      await tester.tap(find.byKey(const Key('btn_diagnostico_evaluacion')));
      await tester.pump();

      // Assert
      expect(contador, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('botón deshabilitado', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      var contador = 0;
      await tester.pumpWidget(
        montar(
          fallas: const [],
          habilitado: false,
          onAbrir: () {
            contador++;
          },
        ),
      );

      // Act
      await tester.tap(
        find.byKey(const Key('btn_diagnostico_evaluacion')),
        warnIfMissed: false,
      );
      await tester.pump();

      // Assert
      expect(contador, 0);
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const Key('btn_diagnostico_evaluacion')),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin overflow (360x800)', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(
        montar(fallas: _fallasLargas(), habilitado: true),
      );

      // Act
      await tester.pump();

      // Assert
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin overflow (1440x900)', (tester) async {
      // Arrange
      usarTamano(tester, const Size(1440, 900));
      await tester.pumpWidget(
        montar(fallas: _fallasLargas(), habilitado: true),
      );

      // Act
      await tester.pump();

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}

void usarTamano(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget montar({
  required List<DiagnosticoFallaEntity> fallas,
  required bool habilitado,
  VoidCallback? onAbrir,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Form(
        child: SingleChildScrollView(
          child: TarjetaDiagnosticoFallaEvaluacion(
            fallas: fallas,
            habilitado: habilitado,
            onAbrir: onAbrir ?? () {},
          ),
        ),
      ),
    ),
  );
}

List<DiagnosticoFallaEntity> _fallasLargas() {
  return List.generate(
    4,
    (i) => DiagnosticoFallaEntity(
      categoria: 'Sistema eléctrico de potencia y control',
      subcategoria: 'Tarjeta electrónica principal del variador',
      falla:
          'Falla intermitente en el módulo de comunicación con el controlador ${i + 1}',
    ),
  );
}

TicketEntity _ticket({
  String fallaReportada = 'x',
  List<DiagnosticoFallaEntity> diagnosticoFallas = const [],
}) {
  return TicketEntity(
    id: 'REQ-1',
    estadoActual: EstadoTicket.creado,
    sede: Sede.DURAN,
    clienteId: 'c1',
    campamento: 'x',
    nombreContacto: 'x',
    emailContacto: 'x@x.com',
    telefonoContacto: '1',
    equipoDetalle: 'x',
    accesoriosRecibidos: const {},
    equipo: TipoEquipo.Caracol,
    fallaReportada: fallaReportada,
    numeroSerie: 'x',
    historialEventos: const [],
    tipoRequerimiento: TipoRequerimiento.reparacion,
    lugarAtencion: LugarAtencion.taller,
    esRegistroCompleto: true,
    diagnosticoFallas: diagnosticoFallas,
  );
}
