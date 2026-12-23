// lib/features/tickets/domain/services/proforma_costos_evaluacion_service.dart
//
// 📊 Servicio 100% Puro Dart (sin Flutter UI ni Firebase) para la generación
// de la Proforma de Costos de 10 Columnas y totales financieros para Cosechadora y Contador.

import 'package:equatable/equatable.dart';

import '../../../asistencia_sitio/domain/entities/asistencia_sitio_evaluacion_entity.dart';
import '../../../asistencia_sitio/domain/entities/tarifas_asistencia_entity.dart';
import '../../../asistencia_sitio/domain/services/calculo_asistencia_sitio_service.dart';
import '../../../catalogo/domain/services/costo_repuesto_service.dart';
import '../entities/actividad_evaluacion_seleccionada.dart';
import '../entities/evaluacion_tecnica_entity.dart';
import '../entities/repuesto_registrado_entity.dart';
import 'proforma_editable_service.dart';

enum TipoFilaProforma {
  cabeceraActividad,
  repuestoActividad,
  manoObraActividad,
  rubroAsistenciaSitio,
  subtotalAsistenciaSitio,
}

class FilaProformaCostos extends Equatable {
  final TipoFilaProforma tipo;
  final int? punto;
  final String codigo;
  final String descripcion;
  final String unidad;
  final double? cantidad;
  final double? costoUnitario;
  final double? costoTotal;
  final double? pvpUnitario;
  final double? pvpTotal;
  final String comentario;

  const FilaProformaCostos({
    required this.tipo,
    this.punto,
    this.codigo = '',
    this.descripcion = '',
    this.unidad = '',
    this.cantidad,
    this.costoUnitario,
    this.costoTotal,
    this.pvpUnitario,
    this.pvpTotal,
    this.comentario = '',
  });

  @override
  List<Object?> get props => [
        tipo,
        punto,
        codigo,
        descripcion,
        unidad,
        cantidad,
        costoUnitario,
        costoTotal,
        pvpUnitario,
        pvpTotal,
        comentario,
      ];
}

class ResumenProformaCostos extends Equatable {
  final List<FilaProformaCostos> filas;
  final double totalCosto;
  final double totalPvp;
  final double totalOperativo;
  final double totalRecomendado;
  final double totalGeneral;
  final double utilidad;
  final double porcentajeGanancia;

  const ResumenProformaCostos({
    required this.filas,
    required this.totalCosto,
    required this.totalPvp,
    required this.totalOperativo,
    required this.totalRecomendado,
    required this.totalGeneral,
    required this.utilidad,
    required this.porcentajeGanancia,
  });

  @override
  List<Object?> get props => [
        filas,
        totalCosto,
        totalPvp,
        totalOperativo,
        totalRecomendado,
        totalGeneral,
        utilidad,
        porcentajeGanancia,
      ];
}

class ProformaCostosEvaluacionService {
  static const double costoHoraHombreDefecto = 6.25;
  static const double pvpHoraHombreDefecto = 12.50;

  static double redondear(double v) => (v * 100).roundToDouble() / 100;
  static double redondear4(double v) => (v * 10000).roundToDouble() / 10000;

  /// Construye el resumen de proforma a partir de la selección en la Evaluación Técnica.
  static ResumenProformaCostos calcularDesdeSeleccion({
    required List<ActividadEvaluacionSeleccionada> actividades,
    AsistenciaSitioEvaluacion? asistenciaSitio,
  }) {
    final filas = <FilaProformaCostos>[];

    final tarifaHH = asistenciaSitio?.tarifasSnapshot[RubroAsistencia.horaHombre];
    final costoHH = (tarifaHH != null && tarifaHH.costo != null && tarifaHH.costo! > 0)
        ? tarifaHH.costo!
        : costoHoraHombreDefecto;
    final pvpHH = (tarifaHH != null && tarifaHH.pvp != null && tarifaHH.pvp! > 0)
        ? tarifaHH.pvp!
        : pvpHoraHombreDefecto;

    int punto = 1;

    for (final actSel in actividades) {
      final actNombre = actSel.actividad.nombre.trim();

      // 1. Cabecera de actividad
      filas.add(
        FilaProformaCostos(
          tipo: TipoFilaProforma.cabeceraActividad,
          punto: punto,
          codigo: actNombre.toUpperCase(),
        ),
      );

      // 2. Repuestos de la actividad (items internos con cantidad > 0)
      for (final it in actSel.itemsInternos) {
        if (it.cantidad <= 0) continue;
        final costoU = it.costoUnitario ?? 0.0;
        final costoTot = redondear(it.cantidad * costoU);

        final pvpU = it.pvpUnitario ??
            CostoRepuestoService.calcularPvp(costoU, it.factorPvp) ??
            redondear(costoU * 2);
        final pvpTot = redondear(it.cantidad * pvpU);

        filas.add(
          FilaProformaCostos(
            tipo: TipoFilaProforma.repuestoActividad,
            codigo: it.codigo,
            descripcion: it.descripcion,
            unidad: it.unidad,
            cantidad: it.cantidad,
            costoUnitario: costoU,
            costoTotal: costoTot,
            pvpUnitario: pvpU,
            pvpTotal: pvpTot,
          ),
        );
      }

      // 3. Mano de obra de la actividad
      // La mano de obra se multiplica por el número de técnicos (1 si no aplica).
      final hh = CalculoAsistenciaSitioService.horasHombreConTecnicos(actSel.horasHombre, asistenciaSitio);
      final costoTotHH = redondear(hh * costoHH);
      final pvpTotHH = redondear(hh * pvpHH);

      filas.add(
        FilaProformaCostos(
          tipo: TipoFilaProforma.manoObraActividad,
          punto: punto,
          descripcion: 'MANO DE OBRA: ${actNombre.toUpperCase()}',
          unidad: 'HORA/HOMBRE',
          cantidad: hh,
          costoUnitario: costoHH,
          costoTotal: costoTotHH,
          pvpUnitario: pvpHH,
          pvpTotal: pvpTotHH,
        ),
      );

      punto++;
    }

    _agregarAsistenciaSitio(
      filas: filas,
      punto: punto,
      asistenciaSitio: asistenciaSitio,
    );

    return _construirResumenFinal(filas);
  }

  /// Tarifas de hora hombre de la evaluación: snapshot de asistencia en sitio si tiene
  /// costo / PVP > 0; si no, los valores por defecto (6.25 / 12.50).
  static ({double costoHH, double pvpHH}) tarifasHoraHombre(EvaluacionTecnicaEntity e) {
    final tarifaHH = e.asistenciaSitio?.tarifasSnapshot[RubroAsistencia.horaHombre];
    final costoHH = (tarifaHH != null && tarifaHH.costo != null && tarifaHH.costo! > 0)
        ? tarifaHH.costo!
        : costoHoraHombreDefecto;
    final pvpHH = (tarifaHH != null && tarifaHH.pvp != null && tarifaHH.pvp! > 0)
        ? tarifaHH.pvp!
        : pvpHoraHombreDefecto;
    return (costoHH: costoHH, pvpHH: pvpHH);
  }

  /// Construye el resumen de proforma a partir de una EvaluacionTecnicaEntity guardada
  /// o de los overrides de Comercial.
  static ResumenProformaCostos calcularDesdeEvaluacion({
    required EvaluacionTecnicaEntity evaluacion,
    List<RepuestoRegistradoEntity>? repuestosTallerOverride,
    double? totalHorasHombreOverride,
  }) {
    final filas = <FilaProformaCostos>[];
    final asis = evaluacion.asistenciaSitio;

    final tarifas = tarifasHoraHombre(evaluacion);
    final costoHH = tarifas.costoHH;
    final pvpHH = tarifas.pvpHH;

    int punto = 1;

    final tieneActividades = evaluacion.actividades.isNotEmpty;
    final repuestosGlobales = repuestosTallerOverride ?? evaluacion.repuestosTaller;

    if (tieneActividades) {
      final todasActSinRepuestos =
          evaluacion.actividades.every((a) => a.repuestos.isEmpty);

      for (int i = 0; i < evaluacion.actividades.length; i++) {
        final act = evaluacion.actividades[i];
        final actNombre = act.nombre.trim();

        filas.add(
          FilaProformaCostos(
            tipo: TipoFilaProforma.cabeceraActividad,
            punto: punto,
            codigo: actNombre.toUpperCase(),
          ),
        );

        final repuestosAct = (todasActSinRepuestos && i == 0)
            ? repuestosGlobales.where((r) => r.cantidad > 0).toList()
            : act.repuestos.where((r) => r.cantidad > 0).toList();

        for (final r in repuestosAct) {
          final costoU = r.costoUnitario ?? 0.0;
          final costoTot = redondear(r.cantidad * costoU);

          final pvpU = r.pvpUnitario ??
              CostoRepuestoService.calcularPvp(costoU, r.factorPvp) ??
              redondear(costoU * 2);
          final pvpTot = redondear(r.cantidad * pvpU);

          filas.add(
            FilaProformaCostos(
              tipo: TipoFilaProforma.repuestoActividad,
              codigo: r.codigo,
              descripcion: r.descripcion,
              unidad: r.unidad,
              cantidad: r.cantidad,
              costoUnitario: costoU,
              costoTotal: costoTot,
              pvpUnitario: pvpU,
              pvpTotal: pvpTot,
            ),
          );
        }

        final hh = (i == 0 && totalHorasHombreOverride != null)
            ? totalHorasHombreOverride
            : act.horasHombre;
        final costoTotHH = redondear(hh * costoHH);
        final pvpTotHH = redondear(hh * pvpHH);

        filas.add(
          FilaProformaCostos(
            tipo: TipoFilaProforma.manoObraActividad,
            punto: punto,
            descripcion: 'MANO DE OBRA: ${actNombre.toUpperCase()}',
            unidad: 'HORA/HOMBRE',
            cantidad: hh,
            costoUnitario: costoHH,
            costoTotal: costoTotHH,
            pvpUnitario: pvpHH,
            pvpTotal: pvpTotHH,
          ),
        );

        punto++;
      }

      // Repuestos de Comercial que no están en ninguna actividad (solo si hay repuestos repartidos)
      if (!todasActSinRepuestos) {
        final extra = ProformaEditableService.adicionalesDe(evaluacion.actividades, repuestosGlobales);
        if (extra.isNotEmpty) {
          filas.add(
            FilaProformaCostos(
              tipo: TipoFilaProforma.cabeceraActividad,
              punto: punto,
              codigo: 'REPUESTOS ADICIONALES (COMERCIAL)',
            ),
          );
          for (final r in extra) {
            if (r.cantidad <= 0) continue;
            final costoU = r.costoUnitario ?? 0.0;
            final costoTot = redondear(r.cantidad * costoU);

            final pvpU = r.pvpUnitario ??
                CostoRepuestoService.calcularPvp(costoU, r.factorPvp) ??
                redondear(costoU * 2);
            final pvpTot = redondear(r.cantidad * pvpU);

            filas.add(
              FilaProformaCostos(
                tipo: TipoFilaProforma.repuestoActividad,
                codigo: r.codigo,
                descripcion: r.descripcion,
                unidad: r.unidad,
                cantidad: r.cantidad,
                costoUnitario: costoU,
                costoTotal: costoTot,
                pvpUnitario: pvpU,
                pvpTotal: pvpTot,
              ),
            );
          }
          punto++;
        }
      }
    } else {
      // Sin actividades registradas: registrar bloque único de repuestos y mano de obra
      filas.add(
        FilaProformaCostos(
          tipo: TipoFilaProforma.cabeceraActividad,
          punto: punto,
          codigo: 'REPUESTOS Y MATERIALES',
        ),
      );

      for (final r in repuestosGlobales) {
        if (r.cantidad <= 0) continue;
        final costoU = r.costoUnitario ?? 0.0;
        final costoTot = redondear(r.cantidad * costoU);

        final pvpU = r.pvpUnitario ??
            CostoRepuestoService.calcularPvp(costoU, r.factorPvp) ??
            redondear(costoU * 2);
        final pvpTot = redondear(r.cantidad * pvpU);

        filas.add(
          FilaProformaCostos(
            tipo: TipoFilaProforma.repuestoActividad,
            codigo: r.codigo,
            descripcion: r.descripcion,
            unidad: r.unidad,
            cantidad: r.cantidad,
            costoUnitario: costoU,
            costoTotal: costoTot,
            pvpUnitario: pvpU,
            pvpTotal: pvpTot,
          ),
        );
      }

      final hh = totalHorasHombreOverride ?? evaluacion.totalHorasHombre ?? 0.0;
      if (hh > 0) {
        final costoTotHH = redondear(hh * costoHH);
        final pvpTotHH = redondear(hh * pvpHH);

        filas.add(
          FilaProformaCostos(
            tipo: TipoFilaProforma.manoObraActividad,
            punto: punto,
            descripcion: 'MANO DE OBRA GENERAL',
            unidad: 'HORA/HOMBRE',
            cantidad: hh,
            costoUnitario: costoHH,
            costoTotal: costoTotHH,
            pvpUnitario: pvpHH,
            pvpTotal: pvpTotHH,
          ),
        );
      }

      punto++;
    }

    _agregarAsistenciaSitio(
      filas: filas,
      punto: punto,
      asistenciaSitio: asis,
    );

    return _construirResumenFinal(filas);
  }

  static void _agregarAsistenciaSitio({
    required List<FilaProformaCostos> filas,
    required int punto,
    required AsistenciaSitioEvaluacion? asistenciaSitio,
  }) {
    if (asistenciaSitio == null) return;

    final desglose = CalculoAsistenciaSitioService.calcularDesglose(asistenciaSitio);

    // Mapeo ordenado de los 7 rubros con sus etiquetas institucionales del Excel
    final rubrosConfig = [
      (
        rubro: RubroAsistencia.horaHombre,
        desc: 'MANO DE OBRA: TIEMPO DE VIAJE IDA Y VUELTA',
        unidad: 'HORA/HOMBRE',
      ),
      (
        rubro: RubroAsistencia.desayuno,
        desc: 'VIATICOS: DESAYUNO',
        unidad: 'UNIDAD',
      ),
      (
        rubro: RubroAsistencia.almuerzo,
        desc: 'VIATICOS: ALMUERZO',
        unidad: 'UNIDAD',
      ),
      (
        rubro: RubroAsistencia.merienda,
        desc: 'VIATICOS: MERIENDA',
        unidad: 'UNIDAD',
      ),
      (
        rubro: RubroAsistencia.peaje,
        desc: 'VIATICOS: PEAJES',
        unidad: 'UNIDAD',
      ),
      (
        rubro: RubroAsistencia.vehiculoDia,
        desc: 'COSTO DEL VEHÍCULO POR DIA: CAMIONETA',
        unidad: 'DIA',
      ),
      (
        rubro: RubroAsistencia.vehiculoKm,
        desc: 'COSTO DEL VEHÍCULO POR KM: CAMIONETA',
        unidad: 'KM',
      ),
    ];

    for (final cfg in rubrosConfig) {
      final linea = desglose.lineas.where((l) => l.rubro == cfg.rubro).firstOrNull;

      filas.add(
        FilaProformaCostos(
          tipo: TipoFilaProforma.rubroAsistenciaSitio,
          punto: punto,
          codigo: 'ASISTENCIA EN SITIO',
          descripcion: cfg.desc,
          unidad: linea?.unidad.isNotEmpty == true ? linea!.unidad : cfg.unidad,
          cantidad: linea?.cantidad ?? 0.0,
          costoUnitario: linea?.costoUnitario ?? 0.0,
          costoTotal: linea?.costoTotal ?? 0.0,
          pvpUnitario: linea?.pvpUnitario ?? 0.0,
          pvpTotal: linea?.pvpTotal ?? 0.0,
        ),
      );
    }

    // Fila subtotal de asistencia en sitio
    filas.add(
      FilaProformaCostos(
        tipo: TipoFilaProforma.subtotalAsistenciaSitio,
        punto: punto,
        codigo: 'TOTAL DE ASISTENCIA EN SITIO',
        descripcion:
            'ASISTENCIA EN SITIO: ${asistenciaSitio.camaroneraNombre.trim().toUpperCase()}',
        unidad: 'UNIDAD',
        cantidad: 1.0,
        costoUnitario: desglose.totalCosto,
        costoTotal: desglose.totalCosto,
        pvpUnitario: desglose.totalPvp,
        pvpTotal: desglose.totalPvp,
      ),
    );
  }

  static ResumenProformaCostos _construirResumenFinal(List<FilaProformaCostos> filas) {
    double sumaCosto = 0.0;
    double sumaPvp = 0.0;

    for (final f in filas) {
      // IMPORTANTE: Sumar solo repuestos, mano de obra y los 7 rubros individuales.
      // NUNCA sumar subtotalAsistenciaSitio ni cabeceraActividad para no duplicar.
      if (f.tipo == TipoFilaProforma.repuestoActividad ||
          f.tipo == TipoFilaProforma.manoObraActividad ||
          f.tipo == TipoFilaProforma.rubroAsistenciaSitio) {
        sumaCosto += f.costoTotal ?? 0.0;
        sumaPvp += f.pvpTotal ?? 0.0;
      }
    }

    final totalCosto = redondear(sumaCosto);
    final totalPvp = redondear(sumaPvp);
    final totalOperativo = totalPvp;
    const totalRecomendado = 0.0;
    final totalGeneral = redondear(totalOperativo + totalRecomendado);
    final utilidad = redondear(totalGeneral - totalCosto);
    final porcentajeGanancia =
        totalGeneral > 0 ? redondear4(utilidad / totalGeneral) : 0.0;

    return ResumenProformaCostos(
      filas: List.unmodifiable(filas),
      totalCosto: totalCosto,
      totalPvp: totalPvp,
      totalOperativo: totalOperativo,
      totalRecomendado: totalRecomendado,
      totalGeneral: totalGeneral,
      utilidad: utilidad,
      porcentajeGanancia: porcentajeGanancia,
    );
  }

  /// Genera la representación TSV (Tab-Separated Values) de las 10 columnas y el bloque final,
  /// lista para pegarse con 1 clic en Excel.
  static String generarTsv(ResumenProformaCostos resumen) {
    final buffer = StringBuffer();

    // 1. Encabezado institucional de 10 columnas
    buffer.writeln([
      'PUNTO',
      'CODIGO',
      'DESCRIPCION',
      'UNIDAD',
      'CANTIDAD',
      'COSTO U',
      'COSTO TOTAL',
      'PVP U',
      'PVP TOTAL',
      'COMENTARIO',
    ].join('\t'));

    String fmtNum(double? d) =>
        d == null ? '' : (d % 1 == 0 ? d.toInt().toString() : d.toStringAsFixed(2));

    // 2. Filas de datos
    for (final f in resumen.filas) {
      final puntoStr = f.punto != null ? f.punto.toString() : '';
      final cantStr = f.cantidad != null ? fmtNum(f.cantidad) : '';
      final cUStr = f.costoUnitario != null ? fmtNum(f.costoUnitario) : '';
      final cTotStr = f.costoTotal != null ? fmtNum(f.costoTotal) : '';
      final pUStr = f.pvpUnitario != null ? fmtNum(f.pvpUnitario) : '';
      final pTotStr = f.pvpTotal != null ? fmtNum(f.pvpTotal) : '';

      buffer.writeln([
        puntoStr,
        f.codigo,
        f.descripcion,
        f.unidad,
        cantStr,
        cUStr,
        cTotStr,
        pUStr,
        pTotStr,
        f.comentario,
      ].join('\t'));
    }

    // 3. Bloque de resumen financiero al pie (exacto al formato Excel)
    buffer.writeln([
      'Total :',
      '',
      '',
      '',
      '',
      '',
      fmtNum(resumen.totalCosto),
      '',
      fmtNum(resumen.totalPvp),
      '',
    ].join('\t'));

    buffer.writeln([
      '',
      '',
      '',
      '',
      '',
      '',
      'Total Operativo',
      '',
      fmtNum(resumen.totalOperativo),
      '',
    ].join('\t'));

    buffer.writeln([
      '',
      '',
      '',
      '',
      '',
      '',
      'Total Recomendado',
      '',
      fmtNum(resumen.totalRecomendado),
      '',
    ].join('\t'));

    buffer.writeln([
      '',
      '',
      '',
      '',
      '',
      '',
      'Total General',
      '',
      fmtNum(resumen.totalGeneral),
      '',
    ].join('\t'));

    buffer.writeln([
      '',
      '',
      '',
      '',
      '',
      '',
      '',
      'COSTO TOTAL',
      fmtNum(resumen.totalCosto),
      '',
    ].join('\t'));

    buffer.writeln([
      '',
      '',
      '',
      '',
      '',
      '',
      '',
      'UTILIDAD',
      fmtNum(resumen.utilidad),
      '',
    ].join('\t'));

    final pctStr = '${(resumen.porcentajeGanancia * 100).toStringAsFixed(1)}%';
    buffer.writeln([
      '',
      '',
      '',
      '',
      '',
      '',
      '',
      '% GANANCIA',
      pctStr,
      '',
    ].join('\t'));

    return buffer.toString();
  }
}
