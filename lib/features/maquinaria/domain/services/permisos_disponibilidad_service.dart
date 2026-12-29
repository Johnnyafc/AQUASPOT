// lib/features/maquinaria/domain/services/permisos_disponibilidad_service.dart
//
// Quién puede marcar un activo como "Disponible" o "No disponible": el supervisor
// y el administrador. Servicio puro Dart; el rol llega como texto (`rol.name`).

class PermisosDisponibilidadService {
  static bool puedeCambiar(String rol) {
    final r = rol.trim().toLowerCase();
    return r == 'admin' || r == 'supervisor';
  }
}
