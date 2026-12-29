import 'package:aquaspot_postventa/features/tickets/domain/entities/filtro_dashboard_entity.dart';

class FiltroDashboardService {
  const FiltroDashboardService._();

  /// Estados que ya pasaron por Proceso de Trabajo (Revisión de pagos, Entrega y Finalizado).
  /// Los anulados no cuentan: se pueden anular en cualquier etapa.
  static const Set<String> estadosPosterioresATrabajo = {
    'validacionFacturacion',
    'entrega',
    'finalizado',
  };

  static DateTime? _dia(DateTime? f) => f == null ? null : DateTime(f.year, f.month, f.day);

  /// true si el día de [fecha] cae dentro del rango (extremos incluidos); un extremo null no
  /// limita. Sin fecha, queda fuera en cuanto hay algún extremo.
  static bool _enRango(DateTime? fecha, DateTime? desdeDia, DateTime? hastaDia) {
    if (desdeDia == null && hastaDia == null) return true;
    final dia = _dia(fecha);
    if (dia == null) return false;
    if (desdeDia != null && dia.isBefore(desdeDia)) return false;
    if (hastaDia != null && dia.isAfter(hastaDia)) return false;
    return true;
  }

  /// [desde]/[hasta] filtran por fecha de creación; [modificadoDesde]/[modificadoHasta], por la de
  /// última modificación; [soloPosterioresATrabajo] deja solo los tickets que ya pasaron por
  /// Proceso de Trabajo. Todo se cumple a la vez.
  static List<T> aplicar<T>(
    List<T> filas,
    FiltroDashboard f,
    ValoresFiltroDashboard Function(T) extraer, {
    DateTime? desde,
    DateTime? hasta,
    DateTime? modificadoDesde,
    DateTime? modificadoHasta,
    bool soloPosterioresATrabajo = false,
  }) {
    if (f.sinFiltros &&
        desde == null &&
        hasta == null &&
        modificadoDesde == null &&
        modificadoHasta == null &&
        !soloPosterioresATrabajo) {
      return List<T>.from(filas);
    }

    final desdeDia = _dia(desde);
    final hastaDia = _dia(hasta);
    final modDesdeDia = _dia(modificadoDesde);
    final modHastaDia = _dia(modificadoHasta);

    final activas = <CategoriaFiltroDashboard, Set<String>>{};
    for (final cat in CategoriaFiltroDashboard.values) {
      final s = f.valores(cat);
      if (s.isNotEmpty) {
        activas[cat] = s;
      }
    }

    return filas.where((fila) {
      final v = extraer(fila);

      for (final entry in activas.entries) {
        final val = v.de(entry.key);
        if (!entry.value.contains(val)) {
          return false;
        }
      }

      if (!_enRango(v.fecha, desdeDia, hastaDia)) return false;
      if (!_enRango(v.fechaModificacion, modDesdeDia, modHastaDia)) return false;
      if (soloPosterioresATrabajo && !estadosPosterioresATrabajo.contains(v.estadoCodigo)) return false;

      return true;
    }).toList(growable: false);
  }

  static List<String> opcionesDisponibles<T>(
    List<T> filas,
    FiltroDashboard f,
    CategoriaFiltroDashboard cat,
    ValoresFiltroDashboard Function(T) extraer, {
    DateTime? desde,
    DateTime? hasta,
    DateTime? modificadoDesde,
    DateTime? modificadoHasta,
    bool soloPosterioresATrabajo = false,
    List<String>? catalogoFijo,
  }) {
    final fSinCat = f.conValores(cat, const {});
    final filasFiltradas = aplicar(
      filas,
      fSinCat,
      extraer,
      desde: desde,
      hasta: hasta,
      modificadoDesde: modificadoDesde,
      modificadoHasta: modificadoHasta,
      soloPosterioresATrabajo: soloPosterioresATrabajo,
    );

    final valoresPresentes = <String>{};
    for (final fila in filasFiltradas) {
      final val = extraer(fila).de(cat);
      if (cat == CategoriaFiltroDashboard.garantia && val.isEmpty) {
        continue;
      }
      if (val.isNotEmpty) {
        valoresPresentes.add(val);
      }
    }

    final seleccionados = f.valores(cat);
    final todosLosValores = Set<String>.from(valoresPresentes);
    for (final s in seleccionados) {
      if (cat == CategoriaFiltroDashboard.garantia && s.isEmpty) {
        continue;
      }
      if (s.isNotEmpty) {
        todosLosValores.add(s);
      }
    }

    if (catalogoFijo != null) {
      return catalogoFijo.where((opcion) => todosLosValores.contains(opcion)).toList();
    }

    final lista = todosLosValores.toList();
    lista.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return lista;
  }

  static List<T> filtrarPorIds<T>(
    List<T> todos,
    Set<String> ids,
    String Function(T) idDe,
  ) {
    return todos.where((item) => ids.contains(idDe(item))).toList(growable: false);
  }
}
