import 'dart:async';
import 'dart:js_interop';

import 'package:firebase_core/firebase_core.dart';
import 'package:web/web.dart' as web;

import 'copia_local_service.dart';

class CopiaLocalNavegador implements NavegadorCopia {
  const CopiaLocalNavegador();

  static const String _prefijo = 'firestore/';

  @override
  bool get disponible {
    try {
      const prueba = 'aquaspot.copia.prueba';
      escribir(prueba, '1');
      final ok = leer(prueba) == '1';
      quitar(prueba);
      web.window.indexedDB;
      return ok;
    } catch (_) {
      return false;
    }
  }

  @override
  String? leer(String clave) => web.window.localStorage.getItem(clave);

  @override
  void escribir(String clave, String valor) => web.window.localStorage.setItem(clave, valor);

  @override
  void quitar(String clave) => web.window.localStorage.removeItem(clave);

  @override
  Future<bool> borrarBases() async {
    try {
      final nombres = await _basesFirestore();
      final resultados = await Future.wait(nombres.map(_borrarBase));
      return resultados.every((ok) => ok);
    } catch (_) {
      return false;
    }
  }

  Future<Set<String>> _basesFirestore() async {
    try {
      final bases = (await web.window.indexedDB.databases().toDart).toDart;
      return {
        for (final b in bases)
          if (b.name.startsWith(_prefijo)) b.name,
      };
    } catch (_) {
      // Navegador que no sabe listar sus bases: se borra por el nombre que usa
      // Firestore.
      final app = Firebase.app();
      return {'$_prefijo[DEFAULT]/${app.options.projectId}/main'};
    }
  }

  /// Si otra pestaña la tiene abierta, Firestore la suelta al recibir el aviso;
  /// el tiempo límite lo pone quien llama.
  Future<bool> _borrarBase(String nombre) {
    final fin = Completer<bool>();
    final pedido = web.window.indexedDB.deleteDatabase(nombre);
    pedido.onsuccess = ((web.Event _) {
      if (!fin.isCompleted) fin.complete(true);
    }).toJS;
    pedido.onerror = ((web.Event _) {
      if (!fin.isCompleted) fin.complete(false);
    }).toJS;
    return fin.future;
  }

  @override
  void recargar() => web.window.location.reload();

  @override
  void alCambiarEnOtraPestana(String clave, void Function() aviso) {
    web.window.addEventListener(
      'storage',
      ((web.StorageEvent e) {
        if (e.key == clave && e.newValue != null) aviso();
      }).toJS,
    );
  }
}
