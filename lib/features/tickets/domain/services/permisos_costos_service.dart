import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';

class PermisosCostosService {
  static bool puedeVerCostos(RolUsuario rol) => rol == RolUsuario.admin;
}
