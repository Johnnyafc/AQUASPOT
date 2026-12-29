// lib/features/maquinaria/domain/entities/categoria_activo.dart
//
// Categoría con la que se agrupan los activos en la pantalla de estado: las máquinas de
// alquiler (AQ), los caracoles de alquiler (AQ), los caracoles de préstamo (CP) y los
// contadores. Dominio puro.

enum CategoriaActivo {
  maquinasAlquiler,
  caracolesAlquiler,
  caracolesPrestamo,
  contadores;

  /// Título de la sección.
  String get etiqueta => switch (this) {
        CategoriaActivo.maquinasAlquiler => 'Máquinas de alquiler (AQ)',
        CategoriaActivo.caracolesAlquiler => 'Caracoles de alquiler (AQ)',
        CategoriaActivo.caracolesPrestamo => 'Caracoles de préstamo (CP)',
        CategoriaActivo.contadores => 'Contadores',
      };
}
