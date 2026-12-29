// lib/features/maquinaria/domain/services/permisos_recepcion_service.dart
//
// Quién ve y quién confirma las recepciones de maquinaria:
// - El designado (quien recibe) ve y confirma las suyas.
// - El admin ve todas y puede confirmar por el designado (queda registrado).
// - El supervisor ve todas pero no confirma.
// Servicio puro Dart; los roles llegan como texto (`rol.name`).

class PermisosRecepcionService {
  static const String _admin = 'admin';
  static const String _supervisor = 'supervisor';

  static String _norm(String rol) => rol.trim().toLowerCase();

  /// Ven todas las recepciones pendientes, no solo las asignadas a ellos.
  static bool veTodas(String rol) => _norm(rol) == _admin || _norm(rol) == _supervisor;

  /// Puede confirmar la recepción: el designado, o el admin por él.
  static bool puedeConfirmar({
    required String rol,
    required String uidUsuario,
    required String recibeUid,
  }) {
    if (_norm(rol) == _admin) return true;
    if (_norm(rol) == _supervisor) return false;
    return uidUsuario.isNotEmpty && uidUsuario == recibeUid;
  }

  /// true si confirma alguien distinto del designado (el admin en su nombre).
  static bool esEnNombreDeOtro({required String uidUsuario, required String recibeUid}) =>
      uidUsuario != recibeUid;
}
