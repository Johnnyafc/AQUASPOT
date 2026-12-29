import 'dart:async';

import 'package:aquaspot_postventa/core/network/network_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int consultas;
  late bool falla;
  late bool sinRed;
  late DateTime ahora;

  NetworkInfoImpl crear() => NetworkInfoImpl(
        consultar: () async {
          consultas++;
          if (falla) throw Exception('sin respuesta');
        },
        sinRedDispositivo: () => sinRed,
        ahora: () => ahora,
      );

  setUp(() {
    consultas = 0;
    falla = false;
    sinRed = false;
    ahora = DateTime(2026, 12, 28);
  });

  test('un "sí" se reutiliza mientras está vigente y luego se vuelve a comprobar', () async {
    final red = crear();
    expect(await red.isConnected, isTrue);
    expect(await red.isConnected, isTrue);
    expect(consultas, 1);
    ahora = ahora.add(NetworkInfoImpl.vigencia);
    expect(await red.isConnected, isTrue);
    expect(consultas, 2);
  });

  test('varias operaciones a la vez comparten una sola consulta', () async {
    final red = crear();
    expect(await Future.wait([red.isConnected, red.isConnected, red.isConnected]), everyElement(isTrue));
    expect(consultas, 1);
  });

  test('un "no" no se recuerda', () async {
    final red = crear();
    falla = true;
    expect(await red.isConnected, isFalse);
    falla = false;
    expect(await red.isConnected, isTrue);
  });

  test('si el equipo avisa que no hay red responde al instante, aunque hubiera un "sí" vigente', () async {
    final red = crear();
    await red.isConnected;
    sinRed = true;
    expect(await red.isConnected, isFalse);
    expect(consultas, 1);
    sinRed = false;
    await red.isConnected;
    expect(consultas, 2);
  });

  testWidgets('una consulta que nunca responde termina en "no"', (tester) async {
    final red = NetworkInfoImpl(consultar: () => Completer<void>().future, sinRedDispositivo: () => false);
    bool? respuesta;
    unawaited(red.isConnected.then((r) => respuesta = r));
    await tester.pump(const Duration(seconds: 7));
    expect(respuesta, isFalse);
  });
}
