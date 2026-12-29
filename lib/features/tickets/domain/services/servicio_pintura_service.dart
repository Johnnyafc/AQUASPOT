import '../constant/tarifa_mano_obra.dart';

/// Servicio de pintura de Caracol (MO025): mano de obra fija, sin horas hombre.
class ServicioPinturaService {
  static const String codigoActividad = 'MO025';
  static const double manoObraFija = 250.0;

  /// Texto que reemplaza a "N HH" en pantallas y copias de la actividad de pintura.
  static const String textoValorFijo = 'Valor fijo \$250 (sin HH)';

  /// true solo si equipo es Caracol (minúsculas, sin espacios) y codigo == MO025 (trim, mayúsculas).
  static bool esServicioPintura({required String equipo, required String codigo}) {
    return equipo.trim().toLowerCase() == 'caracol' &&
        codigo.trim().toUpperCase() == codigoActividad;
  }

  /// Horas válidas: pintura siempre; el resto exige horasHombre > 0 (regla de hoy).
  static bool horasValidas({
    required String equipo,
    required String codigo,
    required double horasHombre,
  }) {
    if (esServicioPintura(equipo: equipo, codigo: codigo)) return true;
    return horasHombre > 0;
  }

  /// manoObraFija × cantidad de códigos que sean pintura de Caracol.
  static double manoObraFijaTotal({
    required String equipo,
    required Iterable<String> codigos,
  }) {
    var cantidad = 0;
    for (final codigo in codigos) {
      if (esServicioPintura(equipo: equipo, codigo: codigo)) cantidad++;
    }
    return manoObraFija * cantidad;
  }

  /// Costo M.O. de Comercial: totalHorasHombre × TarifaManoObra.precioHoraCotizado + manoObraFijaTotal.
  static double costoManoObra({
    required String equipo,
    required double totalHorasHombre,
    required Iterable<String> codigos,
  }) {
    return totalHorasHombre * TarifaManoObra.precioHoraCotizado +
        manoObraFijaTotal(equipo: equipo, codigos: codigos);
  }
}
