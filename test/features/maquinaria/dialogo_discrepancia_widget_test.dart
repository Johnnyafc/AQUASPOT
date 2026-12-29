import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/confirmacion_recepcion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/discrepancia_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/discrepancia_recepcion_widgets.dart';

MovimientoMaquinaria _mov() => MovimientoMaquinaria(
      id: 'm1',
      codigo: 'MOV-0001',
      tipo: TipoMovimiento.salida,
      fecha: DateTime(2026, 12, 3),
      activos: const ActivosViaje(serieMaquina: 'AQ2'),
      horometro: 1000,
      camaronera: 'VITAPRO',
      reporta: const PersonaMovimiento(uid: 't1', nombre: 'Técnico', rol: 'tecnico'),
      recibe: const PersonaMovimiento(uid: 'op1', nombre: 'Operador', rol: 'operador'),
      secciones: const [
        SeccionInspeccion(seccion: SeccionChecklist.hidraulico, items: [
          ItemInspeccion(
              itemId: 'hid_nivel_aceite', nombre: 'Nivel de aceite', estado: EstadoItem.buenEstado),
          ItemInspeccion(
              itemId: 'hid_estado_aceite',
              nombre: 'Estado del aceite',
              estado: EstadoItem.malEstadoOperativo),
        ]),
      ],
      resumen: const ResumenInspeccion(buenos: 1, malos: 1, noOperativos: 0, sinRevisar: 0),
      confirmacion: const ConfirmacionRecepcion(confirmada: false),
      creadoEn: DateTime(2026, 12, 3),
    );

void main() {
  testWidgets('El diálogo muestra lo revisado y arma el mensaje con lo que se marca', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => mostrarDialogoDiscrepancia(context, _mov()),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    // Al inicio no hay nada elegido y los ítems están ocultos.
    expect(find.text('Ningún ítem elegido'), findsOneWidget);
    expect(find.byKey(const Key('discrepancia_item_hid_estado_aceite')), findsNothing);

    // "Ver todo lo revisado" muestra los ítems.
    await tester.tap(find.byKey(const Key('discrepancia_ver_todo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('discrepancia_item_hid_nivel_aceite')), findsOneWidget);

    // Al marcar uno, el mensaje se arma solo.
    await tester.tap(find.byKey(const Key('discrepancia_item_hid_estado_aceite')));
    await tester.pumpAndSettle();
    expect(find.text('1 ítem(s) elegido(s)'), findsOneWidget);
    final campo = tester.widget<TextField>(find.byKey(const Key('discrepancia_observacion')));
    expect(campo.controller!.text, contains('Máquina AQ2'));
    expect(campo.controller!.text, contains('Estado del aceite'));

    // Sin fotos no se envía: aparece el error y el diálogo sigue abierto.
    await tester.tap(find.byKey(const Key('discrepancia_enviar')));
    await tester.pumpAndSettle();
    expect(find.text('Agrega al menos una foto.'), findsOneWidget);
  });

  testWidgets('AvisoDiscrepancia muestra cada OT con su estado', (tester) async {
    final d = DiscrepanciaMovimiento(
      observacion: 'x',
      ots: const [
        OtDiscrepancia(
            activoTipo: 'maquina',
            serie: 'AQ2',
            ticketId: 'OT-00001',
            estado: EstadoDiscrepancia.validada),
        OtDiscrepancia(
            activoTipo: 'caracol',
            serie: 'AQ2',
            ticketId: 'OT-00002',
            estado: EstadoDiscrepancia.rechazada,
            nota: 'No aplica'),
      ],
      porUid: 'op1',
      porNombre: 'Operador',
      fecha: DateTime(2026, 12, 3),
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: AvisoDiscrepancia(d))));
    expect(find.textContaining('OT OT-00001: Validada'), findsOneWidget);
    expect(find.textContaining('OT OT-00002: Rechazada (OT anulada) — No aplica'), findsOneWidget);
  });
}
