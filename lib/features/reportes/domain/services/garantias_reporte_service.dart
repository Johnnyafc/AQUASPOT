// lib/features/reportes/domain/services/garantias_reporte_service.dart
import '../../../../core/enum/ticket_enums.dart';
import '../../../tickets/domain/entities/ticket_entity.dart';
import '../entities/reporte_semanal_entity.dart';
import 'reporte_semanal_service.dart';

export '../entities/reporte_semanal_entity.dart'
    show TipoGarantiaReporte, DictamenGarantia;

class GarantiasReporteService {
  GarantiasReporteService._();

  static TipoGarantiaReporte? tipoDe(TicketEntity t) {
    if (!t.esReclamoDeGarantia) return null;
    return switch (t.tipoGarantia) {
      'servicio' => TipoGarantiaReporte.servicio,
      'maquinaNueva' => TipoGarantiaReporte.maquinaNueva,
      _ => null,
    };
  }

  static DictamenGarantia dictamenDe(TicketEntity t) {
    // El dictamen lo marcan los eventos de auditoría (el último gana). Un
    // `esGarantia == false` NO prueba un rechazo: el modelo lo lee como false
    // cuando el campo no existe, así que solo `true` se usa como respaldo.
    DictamenGarantia? porEvento;
    for (final e in t.historialEventos) {
      final a = e.accion.toUpperCase();
      if (a.startsWith('GARANTÍA APROBADA') ||
          a.startsWith('GARANTIA APROBADA')) {
        porEvento = DictamenGarantia.aprobada;
      } else if (a.startsWith('GARANTÍA RECHAZADA') ||
          a.startsWith('GARANTIA RECHAZADA')) {
        porEvento = DictamenGarantia.rechazada;
      }
    }
    if (porEvento != null) return porEvento;
    if (t.esGarantia == true) return DictamenGarantia.aprobada;
    return DictamenGarantia.sinDictaminar;
  }

  static bool tieneInformeTecnico(TicketEntity t) {
    final url = t.urlInformeTecnico;
    return url != null && url.trim().isNotEmpty;
  }

  static Map<TipoEquipo, ResumenReporte> resumirPorEquipo(
    List<FilaReporteSemanal> filas,
    TipoGarantiaReporte tipo,
  ) {
    final Map<TipoEquipo, ResumenReporte> resultado = {};
    final filasTipo = filas.where((f) => f.tipoGarantia == tipo).toList();
    if (filasTipo.isEmpty) return resultado;

    final equipos = <TipoEquipo>{};
    for (final f in filasTipo) {
      equipos.add(f.equipo);
    }

    for (final eq in equipos) {
      final filasEquipo = filasTipo.where((f) => f.equipo == eq).toList();
      final base = ReporteSemanalService.calcularResumen(filasEquipo);
      final conReporteTecnico =
          filasEquipo.where((f) => f.tieneInformeTecnico).length;
      final aprobadas =
          filasEquipo.where((f) => f.dictamen == DictamenGarantia.aprobada).length;
      final rechazadas =
          filasEquipo.where((f) => f.dictamen == DictamenGarantia.rechazada).length;
      final sinDictaminar =
          filasEquipo.where((f) => f.dictamen == DictamenGarantia.sinDictaminar).length;

      resultado[eq] = ResumenReporte(
        entraron: base.entraron,
        conProforma: base.conProforma,
        conOv: base.conOv,
        facturados: base.facturados,
        montoOv: base.montoOv,
        montoFacturado: base.montoFacturado,
        porFacturar: base.porFacturar,
        diferencia: base.diferencia,
        conReporteTecnico: conReporteTecnico,
        aprobadas: aprobadas,
        rechazadas: rechazadas,
        sinDictaminar: sinDictaminar,
      );
    }

    return resultado;
  }
}
