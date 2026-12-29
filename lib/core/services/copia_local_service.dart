// lib/core/services/copia_local_service.dart
//
// 💾 COPIA LOCAL de los datos de Firestore en el navegador: las listas abren
// con lo ya descargado y solo se baja lo que cambió.
//
// La copia es de UN usuario. Se borra al cerrar sesión, y al arrancar si quedó
// de otra persona, de una sesión que terminó sola o de un borrado a medias. Si
// no se puede borrar, esa vez la app trabaja sin copia (como antes de existir).
// Borrarla deja inservible la conexión de esta página, por eso siempre recarga.

import 'dart:async';

abstract class NavegadorCopia {
  bool get disponible;
  String? leer(String clave);
  void escribir(String clave, String valor);
  void quitar(String clave);

  /// true si ya no queda ninguna copia de Firestore en este navegador.
  Future<bool> borrarBases();
  void recargar();
  void alCambiarEnOtraPestana(String clave, void Function() aviso);
}

class CopiaLocalService {
  static const String _dueno = 'aquaspot.copia.dueno';
  static const String _porBorrar = 'aquaspot.copia.por_borrar';
  static const String _lista = 'aquaspot.copia.requerimientos';
  static const String _borrada = 'aquaspot.copia.borrada';

  static const Duration _limiteBorrado = Duration(seconds: 4);

  final NavegadorCopia _navegador;
  final Duration _esperaCambioUsuario;

  CopiaLocalService(this._navegador, {Duration esperaCambioUsuario = const Duration(seconds: 5)})
      : _esperaCambioUsuario = esperaCambioUsuario;

  bool _activa = false;
  bool _terminando = false;
  bool _registrando = false;
  String? _uid;
  StreamSubscription<String?>? _vigilancia;

  bool get activa => _activa;

  /// Al arrancar, antes de la primera lectura. Devuelve si Firestore puede
  /// guardar copia.
  Future<bool> preparar({required String? uidActual}) async {
    if (!_navegador.disponible) return _activa = false;
    final dueno = _navegador.leer(_dueno);
    if (_navegador.leer(_porBorrar) != null || dueno != uidActual) {
      if (!await _borrar(avisar: dueno != null)) return _activa = false;
    }
    if (uidActual != null) _navegador.escribir(_dueno, uidActual);
    _navegador.alCambiarEnOtraPestana(_borrada, _reiniciar);
    return _activa = true;
  }

  /// Al identificarse, antes de leer datos. false: la copia es de otra persona
  /// y la página se está recargando para borrarla.
  bool tomar(String uid) {
    if (!_activa) return true;
    final dueno = _navegador.leer(_dueno);
    if (dueno != null && dueno != uid) {
      _reiniciar(borrando: true);
      return false;
    }
    _navegador.escribir(_dueno, uid);
    return true;
  }

  /// Desde que la sesión está abierta: si termina o cambia sin pasar por
  /// [cerrar] (otra pestaña, cuenta desactivada), se quita todo de la pantalla.
  void vigilar(String uid, Stream<String?> uids) {
    if (!_activa) return;
    _uid = uid;
    _vigilancia?.cancel();
    _vigilancia = uids.listen((actual) {
      if (_terminando || _registrando || actual == _uid) return;
      if (actual == null) {
        _reiniciar(borrando: true);
      } else {
        // Dar de alta a un operario cambia la cuenta en todas las pestañas: se
        // deja terminar ese guardado antes de recargar.
        Timer(_esperaCambioUsuario, _reiniciar);
      }
    });
  }

  /// El alta de un operario deja la sesión en la cuenta nueva sin que nadie
  /// salga: esta pestaña sigue; la copia se borra en la próxima apertura.
  Future<T> duranteAlta<T>(Future<T> Function() alta, String? Function() uidActual) async {
    _registrando = true;
    try {
      return await alta();
    } finally {
      _uid = uidActual() ?? _uid;
      _registrando = false;
    }
  }

  /// Cierra la sesión y borra la copia. [salir] cierra la sesión (si falla no se
  /// borra nada); [soltar] corta la conexión con Firestore.
  Future<void> cerrar({required Future<void> Function() salir, required Future<void> Function() soltar}) async {
    if (!_activa) return salir();
    _terminando = true;
    try {
      await salir();
    } catch (_) {
      _terminando = false;
      rethrow;
    }
    _navegador.escribir(_porBorrar, '1');
    try {
      await soltar().timeout(_limiteBorrado);
    } catch (_) {}
    await _borrar(avisar: true);
    _navegador.recargar();
  }

  /// Cuántos requerimientos tenía la última lista completa que confirmó el
  /// servidor; null si no hay copia utilizable.
  int? get requerimientosCompletos => _activa ? int.tryParse(_navegador.leer(_lista) ?? '') : null;

  void guardarRequerimientosCompletos(int cantidad) {
    if (!_activa || _terminando) return;
    _navegador.escribir(_lista, '$cantidad');
  }

  void _reiniciar({bool borrando = false}) {
    if (_terminando) return;
    _terminando = true;
    if (borrando) _navegador.escribir(_porBorrar, '1');
    _navegador.recargar();
  }

  Future<bool> _borrar({required bool avisar}) async {
    _navegador.escribir(_porBorrar, '1');
    _navegador.quitar(_lista);
    final ok = await _navegador.borrarBases().timeout(_limiteBorrado, onTimeout: () => false);
    if (!ok) return false;
    _navegador.quitar(_dueno);
    _navegador.quitar(_porBorrar);
    if (avisar) _navegador.escribir(_borrada, '${DateTime.now().millisecondsSinceEpoch}');
    return true;
  }
}
