// test/features/maquinaria/tarjeta_propuesta_requerimiento_widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/hallazgo_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/propuesta_requerimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/tarjeta_propuesta_requerimiento_widget.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/formulario_mantenimiento_service.dart';

void main() {
  group('TarjetaPropuestaRequerimientoWidget', () {
    testWidgets('TarjetaPropuestaRequerimientoWidget: lista componentes y botón', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      var generarLlamadas = 0;
      await tester.pumpWidget(_montar(
        _propuesta(nuevos: [_fugas, _mangueras]),
        onGenerar: () {
          generarLlamadas++;
        },
      ));

      // Act: el botón habilitado llama a onGenerar
      await tester.tap(find.byKey(const Key('generar_AQ2')));
      await tester.pump();

      // Assert
      expect(find.byKey(const Key('comp_hid_fugas_aceite')), findsOneWidget);
      expect(find.byKey(const Key('comp_hid_mangueras')), findsOneWidget);
      expect(find.text('Generar requerimiento'), findsOneWidget);
      expect(generarLlamadas, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaPropuestaRequerimientoWidget: OT existente', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(_montar(_propuesta(nuevos: [_fugas], otExistente: _ot('OT-00005'))));

      // Act (ninguna: solo se dibuja)

      // Assert
      expect(find.textContaining('Ya hay una OT abierta: OT-00005'), findsOneWidget);
      expect(find.text('Agregar a OT-00005'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaPropuestaRequerimientoWidget: solo duplicados', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(_montar(_propuesta(nuevos: const [], duplicados: [_fugas])));

      // Act (ninguna: solo se dibuja)

      // Assert
      expect(find.text('Todos los componentes ya están reportados'), findsOneWidget);
      expect(find.byKey(const Key('generar_AQ2')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaPropuestaRequerimientoWidget: ya generado', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(_montar(
        _propuesta(nuevos: [_fugas, _mangueras]),
        generado: _generado('OT-00007'),
      ));

      // Act (ninguna: solo se dibuja)

      // Assert
      expect(find.text('Generado: OT-00007'), findsOneWidget);
      expect(find.byKey(const Key('generar_AQ2')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaPropuestaRequerimientoWidget: botón deshabilitado sin permiso', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      var generarLlamadas = 0;
      await tester.pumpWidget(_montar(
        _propuesta(nuevos: [_fugas, _mangueras]),
        puedeGenerar: false,
        onGenerar: () {
          generarLlamadas++;
        },
      ));

      // Act
      await tester.tap(find.byKey(const Key('generar_AQ2')));
      await tester.pump();

      // Assert
      expect(generarLlamadas, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TarjetaPropuestaRequerimientoWidget: 360 px sin desbordes', (tester) async {
      // Arrange
      usarTamano(tester, const Size(360, 800));
      await tester.pumpWidget(_montar(_propuesta(nuevos: [_fugas, _mangueras])));

      // Act (ninguna: solo se dibuja)

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}

// ------------------------------------------------------------------ Helpers

/// Tamaño fijo del test (móvil 360x800) y reset al terminar.
void usarTamano(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Monta la tarjeta en MaterialApp > Scaffold > Form > SingleChildScrollView.
Widget _montar(
  PropuestaRequerimiento propuesta, {
  bool puedeGenerar = true,
  RequerimientoGenerado? generado,
  VoidCallback? onGenerar,
}) =>
    MaterialApp(
      home: Scaffold(
        body: Form(
          child: SingleChildScrollView(
            child: TarjetaPropuestaRequerimientoWidget(
              propuesta: propuesta,
              seleccion: const {'hid_fugas_aceite', 'hid_mangueras'},
              detalle: 'Revisar la bomba hidráulica',
              extras: const <ArchivoAdjunto>[],
              generando: false,
              puedeGenerar: puedeGenerar,
              generado: generado,
              onAlternar: (_) {},
              onDetalle: (_) {},
              onAgregarExtra: (_) {},
              onQuitarExtra: (_) {},
              onGenerar: onGenerar ?? () {},
            ),
          ),
        ),
      ),
    );

final _fugas = _hallazgo('hid_fugas_aceite', 'Fugas de aceite');
final _mangueras = _hallazgo('hid_mangueras', 'Mangueras');

HallazgoInspeccion _hallazgo(String itemId, String nombre) => HallazgoInspeccion(
      activo: TipoActivoMaquinaria.maquina,
      serie: 'AQ2',
      seccion: SeccionChecklist.hidraulico,
      itemId: itemId,
      nombre: nombre,
      estado: EstadoItem.malEstadoOperativo,
    );

PropuestaRequerimiento _propuesta({
  required List<HallazgoInspeccion> nuevos,
  List<HallazgoInspeccion> duplicados = const [],
  TicketEntity? otExistente,
}) =>
    PropuestaRequerimiento(
      grupo: GrupoHallazgos(activo: TipoActivoMaquinaria.maquina, serie: 'AQ2', hallazgos: nuevos),
      duplicados: duplicados,
      otExistente: otExistente,
    );

/// OT abierta de la máquina AQ2 con el id dado.
TicketEntity _ot(String id) => FormularioMantenimientoService.construirTicket(
      const DatosMantenimientoInterno(
        tipoActivo: TipoActivoMantenimiento.cosechadora,
        serieOPlaca: 'AQ2',
        horometro: 100,
        tieneFotoLectura: true,
        detalle: 'Falla anterior en el sistema hidráulico',
        cantidadFotos: 1,
      ),
      usuarioNombre: 'Supervisor Caracol',
      rol: RolUsuario.supervisor,
      ahora: DateTime(2026, 1, 1, 8),
    ).copyWith(id: id);

/// Requerimiento ya generado de la serie AQ2 con el código dado.
RequerimientoGenerado _generado(String ticketCodigo) => RequerimientoGenerado(
      ticketId: ticketCodigo,
      ticketCodigo: ticketCodigo,
      activoTipo: 'maquina',
      serie: 'AQ2',
      creada: true,
      itemIds: const ['hid_fugas_aceite', 'hid_mangueras'],
      fecha: DateTime(2026, 1, 2, 9),
    );
