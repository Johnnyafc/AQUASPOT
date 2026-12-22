// lib/features/asistencia_sitio/domain/services/calculo_asistencia_sitio_service.dart
//
// 📐 Reglas y cálculos puros de Asistencia en Sitio (100% puro Dart, sin Flutter ni Firebase).
// Provee:
// - Verificación de aplicabilidad para tickets (Cosechadora / Contador en campo y no mantenimiento interno).
// - Proposición inicial a partir de Sector, Camaronera y Tarifas.
// - Cálculo del desglose detallado línea por línea de costos y PVP.
// - Recálculo manteniendo snapshots o actualizando tarifas.
// - Validación exhaustiva de contratos.

import '../../../../core/enum/ticket_enums.dart';
import '../../../tickets/domain/entities/ticket_entity.dart';
import '../entities/asistencia_sitio_evaluacion_entity.dart';
import '../entities/sector_asistencia_entity.dart';
import '../entities/tarifas_asistencia_entity.dart';
import 'sectores_asistencia_service.dart';

class CalculoAsistenciaSitioService {
  /// Redondeo estándar a 2 decimales para importes monetarios y horas.
  static double _redondear(double valor) => (valor * 100).roundToDouble() / 100;

  /// Condición de aplicabilidad:
  /// Aplica si el equipo es Cosechadora, Bomba de transferencia o Contador,
  /// el lugar de atención es campo, y no corresponde a mantenimiento interno.
  static bool aplicaParaTicket(TicketEntity ticket) {
    final esEquipoAplicable =
        ticket.equipo.esTipoCosechadora || ticket.equipo == TipoEquipo.Contador;
    final esEnCampo = ticket.lugarAtencion == LugarAtencion.campo;
    final esMantenimientoInterno = ticket.esMantenimientoInterno;

    return esEquipoAplicable && esEnCampo && !esMantenimientoInterno;
  }

  /// Por cuánto se multiplica la mano de obra (horas hombre) de las actividades de
  /// la Evaluación Técnica: el número de técnicos de la asistencia en sitio.
  /// Sin asistencia en sitio (equipos o lugares donde no aplica) es 1, y con 0
  /// técnicos (0 = sin viáticos) también es 1, para que la mano de obra no se anule.
  static double factorManoObra(AsistenciaSitioEvaluacion? asistencia) {
    if (asistencia == null || asistencia.numeroTecnicos < 1) return 1.0;
    return asistencia.numeroTecnicos.toDouble();
  }

  /// Horas hombre de una actividad ya multiplicadas por el número de técnicos.
  /// Es el único lugar donde se aplica la regla: la proforma, el Excel, la
  /// revisión y lo que se guarda en la evaluación usan este método.
  static double horasHombreConTecnicos(double horasHombre, AsistenciaSitioEvaluacion? asistencia) =>
      horasHombre * factorManoObra(asistencia);

  /// Retorna el nombre del equipo para el catálogo de asistencia en sitio en Firestore
  /// ('Cosechadora' para Cosechadora y Bomba de transferencia, 'Contador' para Contador).
  static String equipoCatalogoAsistencia(TipoEquipo equipo) {
    if (equipo.esTipoCosechadora) return 'Cosechadora';
    if (equipo == TipoEquipo.Contador) return 'Contador';
    return equipo.name;
  }

  /// Construye la propuesta de asistencia en sitio inicial a partir del sector,
  /// camaronera y tarifas vigentes.
  static AsistenciaSitioEvaluacion proponerDesdeSeleccion({
    required SectorAsistencia sector,
    required CamaroneraAsistencia camaronera,
    required TarifasAsistencia tarifas,
    int numeroTecnicos = 1,
    double numeroDias = 1,
  }) {
    final horasViaje = SectoresAsistenciaService.horasSugeridas(camaronera) ??
        sector.valores.horasViaje ??
        0.0;
    final km = camaronera.kmIdaVuelta ?? sector.valores.km ?? 0.0;
    final peajes = camaronera.peajes ?? sector.valores.peajes ?? 0.0;

    final tarifasCopia = Map<RubroAsistencia, TarifaRubro>.from(tarifas.rubros);

    final borrador = AsistenciaSitioEvaluacion(
      equipo: sector.equipo,
      sectorId: sector.id,
      sectorNombre: sector.nombre,
      camaroneraNombre: camaronera.nombre,
      numeroTecnicos: numeroTecnicos,
      numeroDias: numeroDias,
      horasViaje: horasViaje,
      km: km,
      peajes: peajes,
      incluyeDesayuno: sector.comidas.desayuno,
      incluyeAlmuerzo: sector.comidas.almuerzo,
      incluyeMerienda: sector.comidas.merienda,
      tarifasSnapshot: tarifasCopia,
      camaroneraSnapshot: camaronera,
      comidasPorDefectoSnapshot: sector.comidas,
    );

    final desglose = calcularDesglose(borrador);

    return borrador.copyWith(
      totalCosto: desglose.totalCosto,
      totalPvp: desglose.totalPvp,
    );
  }

  /// Calcula el desglose línea por línea para cada rubro:
  /// - horaHombre: horasViaje * numeroTecnicos
  /// - comidas: si marcada, numeroTecnicos * numeroDias; si desmarcada, 0
  /// - peajes: cantidad peajes (1 sola vez)
  /// - vehiculoDia: numeroDias
  /// - vehiculoKm: km (1 sola vez)
  static DesgloseAsistenciaSitio calcularDesglose(AsistenciaSitioEvaluacion datos) {
    final lineas = <LineaCalculoAsistencia>[];

    for (final rubro in RubroAsistencia.values) {
      final tarifa = datos.tarifasSnapshot[rubro] ?? const TarifaRubro();
      final unidad = tarifa.unidad.isNotEmpty ? tarifa.unidad : rubro.unidadPorDefecto;
      final costoUnitario = tarifa.costo ?? 0.0;
      final pvpUnitario = tarifa.pvp ?? 0.0;

      double cantidad = 0.0;

      switch (rubro) {
        case RubroAsistencia.horaHombre:
          cantidad = datos.horasViaje * datos.numeroTecnicos;
          break;
        case RubroAsistencia.desayuno:
          cantidad = datos.incluyeDesayuno ? (datos.numeroTecnicos * datos.numeroDias).toDouble() : 0.0;
          break;
        case RubroAsistencia.almuerzo:
          cantidad = datos.incluyeAlmuerzo ? (datos.numeroTecnicos * datos.numeroDias).toDouble() : 0.0;
          break;
        case RubroAsistencia.merienda:
          cantidad = datos.incluyeMerienda ? (datos.numeroTecnicos * datos.numeroDias).toDouble() : 0.0;
          break;
        case RubroAsistencia.peaje:
          cantidad = datos.peajes;
          break;
        case RubroAsistencia.vehiculoDia:
          cantidad = datos.numeroDias.toDouble();
          break;
        case RubroAsistencia.vehiculoKm:
          cantidad = datos.km;
          break;
      }

      cantidad = _redondear(cantidad);
      final costoTotal = _redondear(cantidad * costoUnitario);
      final pvpTotal = _redondear(cantidad * pvpUnitario);

      lineas.add(
        LineaCalculoAsistencia(
          rubro: rubro,
          unidad: unidad,
          cantidad: cantidad,
          costoUnitario: costoUnitario,
          costoTotal: costoTotal,
          pvpUnitario: pvpUnitario,
          pvpTotal: pvpTotal,
        ),
      );
    }

    final totalCosto = _redondear(lineas.fold<double>(0.0, (acc, l) => acc + l.costoTotal));
    final totalPvp = _redondear(lineas.fold<double>(0.0, (acc, l) => acc + l.pvpTotal));

    return DesgloseAsistenciaSitio(
      lineas: lineas,
      totalCosto: totalCosto,
      totalPvp: totalPvp,
    );
  }

  /// Recalcula los totales y el desglose. Si se proporcionan [nuevasTarifas],
  /// actualiza el snapshot; de lo contrario preserva el snapshot existente.
  static AsistenciaSitioEvaluacion recalcular(
    AsistenciaSitioEvaluacion actual, {
    Map<RubroAsistencia, TarifaRubro>? nuevasTarifas,
  }) {
    final base = nuevasTarifas != null
        ? actual.copyWith(
            tarifasSnapshot: Map<RubroAsistencia, TarifaRubro>.from(nuevasTarifas),
          )
        : actual;

    final desglose = calcularDesglose(base);

    return base.copyWith(
      totalCosto: desglose.totalCosto,
      totalPvp: desglose.totalPvp,
    );
  }

  /// Valida que la configuración de asistencia sea completa y coherente:
  /// - No nula
  /// - Sector y camaronera no vacíos
  /// - numeroTecnicos >= 0 (0 permitido: no se cobran viáticos)
  /// - numeroDias >= 0 (0 permitido; admite decimales: 0.5 = medio día)
  /// - Valores numéricos no negativos ni NaN (0 permitido en horas, km y peajes)
  /// Retorna un mensaje descriptivo si es inválida, o null si es válida.
  static String? validar(AsistenciaSitioEvaluacion? datos) {
    if (datos == null) {
      return 'No se han seleccionado datos de asistencia en sitio.';
    }
    if (datos.sectorId.trim().isEmpty || datos.sectorNombre.trim().isEmpty) {
      return 'El sector es obligatorio.';
    }
    if (datos.camaroneraNombre.trim().isEmpty) {
      return 'La camaronera es obligatoria.';
    }
    if (datos.numeroTecnicos < 0) {
      return 'El número de técnicos no puede ser negativo.';
    }
    if (datos.numeroDias < 0 || !datos.numeroDias.isFinite) {
      return 'El número de días no puede ser negativo.';
    }
    if (datos.horasViaje < 0 || datos.horasViaje.isNaN) {
      return 'Las horas de viaje no pueden ser negativas.';
    }
    if (datos.km < 0 || datos.km.isNaN) {
      return 'Los kilómetros no pueden ser negativos.';
    }
    if (datos.peajes < 0 || datos.peajes.isNaN) {
      return 'Los peajes no pueden ser negativos.';
    }
    if (datos.totalCosto < 0 || datos.totalCosto.isNaN || datos.totalPvp < 0 || datos.totalPvp.isNaN) {
      return 'Los totales no pueden ser negativos.';
    }
    return null;
  }

  /// Retorna true si los datos pasan la validación sin errores.
  static bool esValida(AsistenciaSitioEvaluacion? datos) => validar(datos) == null;
}
