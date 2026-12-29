import 'dart:async';

import 'package:aquaspot_postventa/core/services/copia_local_service.dart';
import 'package:aquaspot_postventa/core/services/lectura_servidor.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un navegador: varias pestañas comparten `guardado` y la base.
class _Navegador implements NavegadorCopia {
  _Navegador([Map<String, String>? guardado]) : guardado = guardado ?? {};

  final Map<String, String> guardado;
  bool disponibleAqui = true;
  bool dejaBorrar = true;
  int borrados = 0;
  int recargas = 0;

  @override
  bool get disponible => disponibleAqui;
  @override
  String? leer(String clave) => guardado[clave];
  @override
  void escribir(String clave, String valor) => guardado[clave] = valor;
  @override
  void quitar(String clave) => guardado.remove(clave);
  @override
  Future<bool> borrarBases() async {
    if (dejaBorrar) borrados++;
    return dejaBorrar;
  }

  @override
  void recargar() => recargas++;
  @override
  void alCambiarEnOtraPestana(String clave, void Function() aviso) {}
}

_Navegador _con(String dueno) => _Navegador({'aquaspot.copia.dueno': dueno});

Future<void> _nada() async {}

void main() {
  test('sin soporte del navegador trabaja sin copia y salir solo cierra la sesión', () async {
    final n = _Navegador()..disponibleAqui = false;
    final s = CopiaLocalService(n);
    expect(await s.preparar(uidActual: 'ana'), isFalse);
    expect(s.tomar('ana'), isTrue);
    var salio = 0;
    await s.cerrar(salir: () async => salio++, soltar: _nada);
    expect((salio, n.borrados, n.recargas), (1, 0, 0));
    expect(s.requerimientosCompletos, isNull);
  });

  test('la misma persona conserva su copia al volver a abrir', () async {
    final n = _Navegador();
    final s = CopiaLocalService(n);
    expect(await s.preparar(uidActual: null), isTrue);
    expect(s.tomar('ana'), isTrue);
    s.guardarRequerimientosCompletos(209);

    final otraVez = CopiaLocalService(n);
    expect(await otraVez.preparar(uidActual: 'ana'), isTrue);
    expect(n.borrados, 0);
    expect(otraVez.requerimientosCompletos, 209);
  });

  test('al salir: cierra la sesión, suelta Firestore, borra y recarga, en ese orden', () async {
    final n = _con('ana');
    final s = CopiaLocalService(n);
    await s.preparar(uidActual: 'ana');
    s.guardarRequerimientosCompletos(5);
    final pasos = <String>[];
    await s.cerrar(salir: () async => pasos.add('salir'), soltar: () async => pasos.add('soltar'));
    expect(pasos, ['salir', 'soltar']);
    expect((n.borrados, n.recargas), (1, 1));
    expect(n.guardado.keys, isNot(contains('aquaspot.copia.dueno')));
    expect(n.guardado.keys, isNot(contains('aquaspot.copia.requerimientos')));
    expect(n.guardado.keys, isNot(contains('aquaspot.copia.por_borrar')));
  });

  test('si no se pudo cerrar la sesión no se borra nada', () async {
    final n = _con('ana');
    final s = CopiaLocalService(n);
    await s.preparar(uidActual: 'ana');
    await expectLater(s.cerrar(salir: () => Future.error('sin red'), soltar: _nada), throwsA('sin red'));
    expect((n.borrados, n.recargas), (0, 0));
  });

  test('si no se pudo borrar al salir, se borra al arrancar; y si tampoco, no se usa', () async {
    final n = _con('ana');
    final s = CopiaLocalService(n);
    await s.preparar(uidActual: 'ana');
    s.guardarRequerimientosCompletos(5);
    n.dejaBorrar = false;
    await s.cerrar(salir: _nada, soltar: _nada);
    expect(n.recargas, 1);

    final bloqueado = CopiaLocalService(n);
    expect(await bloqueado.preparar(uidActual: null), isFalse);
    expect(bloqueado.requerimientosCompletos, isNull);
    // Aunque entre la misma persona, sigue pendiente de borrar.
    expect(await CopiaLocalService(n).preparar(uidActual: 'ana'), isFalse);

    n.dejaBorrar = true;
    expect(await CopiaLocalService(n).preparar(uidActual: null), isTrue);
    expect(n.borrados, 1);
  });

  test('al arrancar con otra persona, o sin sesión, borra la copia que quedó', () async {
    for (final uid in ['luis', null]) {
      final n = _Navegador({'aquaspot.copia.dueno': 'ana', 'aquaspot.copia.requerimientos': '9'});
      final s = CopiaLocalService(n);
      expect(await s.preparar(uidActual: uid), isTrue);
      expect(n.borrados, 1);
      expect(s.requerimientosCompletos, isNull);
      expect(n.guardado['aquaspot.copia.dueno'], uid);
    }
  });

  test('entrar con otra persona sin haber salido recarga antes de leer', () async {
    final n = _Navegador();
    final s = CopiaLocalService(n);
    await s.preparar(uidActual: null);
    expect(s.tomar('ana'), isTrue);
    expect(s.tomar('luis'), isFalse);
    expect(n.recargas, 1);
    expect(await CopiaLocalService(n).preparar(uidActual: 'luis'), isTrue);
    expect(n.borrados, 1);
  });

  test('si la sesión termina en otra pestaña o por la cuenta, recarga de una vez', () async {
    final n = _con('ana');
    final s = CopiaLocalService(n);
    await s.preparar(uidActual: 'ana');
    final uids = StreamController<String?>();
    s.vigilar('ana', uids.stream);
    uids.add('ana');
    await pumpEventQueue();
    expect(n.recargas, 0);
    uids.add(null);
    await pumpEventQueue();
    expect(n.recargas, 1);
    expect(n.guardado['aquaspot.copia.por_borrar'], '1');
  });

  test('el alta de un operario no recarga esta pestaña, pero la copia se borra al reabrir', () async {
    final n = _con('admin');
    final s = CopiaLocalService(n, esperaCambioUsuario: Duration.zero);
    await s.preparar(uidActual: 'admin');
    final uids = StreamController<String?>();
    s.vigilar('admin', uids.stream);
    await s.duranteAlta(() async {
      uids.add('nuevo');
      await pumpEventQueue();
    }, () => 'nuevo');
    uids.add('nuevo');
    await pumpEventQueue();
    expect(n.recargas, 0);
    await CopiaLocalService(n).preparar(uidActual: 'nuevo');
    expect(n.borrados, 1);
  });

  group('trasServidor', () {
    // (valor, viene de la copia)
    Stream<(int, bool)> armar(StreamController<(int, bool)> c, Duration espera) =>
        trasServidor(c.stream, esDeCopia: (d) => d.$2, espera: espera);

    test('no entrega lo guardado si el servidor responde', () async {
      final c = StreamController<(int, bool)>();
      final vistos = <int>[];
      armar(c, const Duration(seconds: 5)).listen((d) => vistos.add(d.$1));
      c
        ..add((1, true))
        ..add((2, false))
        ..add((3, true));
      await pumpEventQueue();
      expect(vistos, [2, 3]);
    });

    test('sin servidor entrega lo guardado al agotar la espera', () async {
      final c = StreamController<(int, bool)>();
      final vistos = <int>[];
      armar(c, const Duration(milliseconds: 20)).listen((d) => vistos.add(d.$1));
      c.add((1, true));
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(vistos, [1]);
    });
  });
}
