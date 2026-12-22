// lib/features/maquinaria/domain/services/capacidades_maquinaria_service.dart
//
// Capacidades por serie de activo. Valores por defecto (hoy): solo la AQ8
// tiene báscula y neumático, y los caracoles CP1 a CP7 son de préstamo. El
// admin puede cambiarlos con el documento catalogos/capacidades_maquinaria
// ({ "AQ8": ["bascula", "neumatico"], "CP1": ["prestamo"], ... }): lo que está
// en el documento manda sobre los valores por defecto.
// Servicio puro Dart: sin Flutter ni Firebase.

import '../entities/capacidad_activo.dart';

typedef CapacidadesPorSerie = Map<String, Set<CapacidadActivo>>;

class CapacidadesMaquinariaService {
  static const CapacidadesPorSerie defecto = {
    'AQ8': {CapacidadActivo.bascula, CapacidadActivo.neumatico},
    'CP1': {CapacidadActivo.prestamo},
    'CP2': {CapacidadActivo.prestamo},
    'CP3': {CapacidadActivo.prestamo},
    'CP4': {CapacidadActivo.prestamo},
    'CP5': {CapacidadActivo.prestamo},
    'CP6': {CapacidadActivo.prestamo},
    'CP7': {CapacidadActivo.prestamo},
  };

  /// Serie normalizada (sin espacios y en mayúsculas).
  static String clave(String serie) => serie.trim().toUpperCase();

  /// Combina el documento leído de Firestore con los valores por defecto.
  /// Una serie presente en el documento reemplaza la de por defecto (lista
  /// vacía = sin capacidades). Entradas mal formadas se ignoran.
  static CapacidadesPorSerie combinar(Map<String, dynamic>? leido) {
    final resultado = <String, Set<CapacidadActivo>>{
      for (final e in defecto.entries) e.key: Set.of(e.value),
    };
    if (leido == null) return resultado;
    for (final e in leido.entries) {
      final valor = e.value;
      if (valor is! List) continue;
      final serie = clave(e.key);
      if (serie.isEmpty) continue;
      resultado[serie] = {
        for (final t in valor) ?CapacidadActivoX.desdeTexto(t),
      };
    }
    return resultado;
  }

  static bool tiene(CapacidadesPorSerie capacidades, String serie, CapacidadActivo capacidad) =>
      capacidades[clave(serie)]?.contains(capacidad) ?? false;

  static bool esPrestamo(CapacidadesPorSerie capacidades, String serie) =>
      tiene(capacidades, serie, CapacidadActivo.prestamo);
}
