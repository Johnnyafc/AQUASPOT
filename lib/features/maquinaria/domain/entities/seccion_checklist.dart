// lib/features/maquinaria/domain/entities/seccion_checklist.dart
//
// Secciones del checklist de maquinaria y de qué activo sale cada una: la
// máquina, el caracol, el contador o el kit de accesorios. Dominio puro.

/// De qué activo sale una sección del checklist.
enum OrigenSeccion { maquina, caracol, contador, kit }

enum SeccionChecklist {
  hidraulico,
  electrico,
  motorDiesel,
  mecanico,
  neumatico,
  caracolYChute,
  accesorios,
  contador,
}

extension SeccionChecklistX on SeccionChecklist {
  String get etiqueta => switch (this) {
        SeccionChecklist.hidraulico => 'Sistema hidráulico',
        SeccionChecklist.electrico => 'Sistema eléctrico',
        SeccionChecklist.motorDiesel => 'Motor diésel',
        SeccionChecklist.mecanico => 'Sistema mecánico',
        SeccionChecklist.neumatico => 'Sistema neumático',
        SeccionChecklist.caracolYChute => 'Caracol y chute',
        SeccionChecklist.accesorios => 'Accesorios',
        SeccionChecklist.contador => 'Contador de camarón',
      };

  /// Texto con el que se guarda en Firestore.
  String get clave => name;

  OrigenSeccion get origen => switch (this) {
        SeccionChecklist.hidraulico ||
        SeccionChecklist.electrico ||
        SeccionChecklist.motorDiesel ||
        SeccionChecklist.mecanico ||
        SeccionChecklist.neumatico =>
          OrigenSeccion.maquina,
        SeccionChecklist.caracolYChute => OrigenSeccion.caracol,
        SeccionChecklist.contador => OrigenSeccion.contador,
        SeccionChecklist.accesorios => OrigenSeccion.kit,
      };
}
