// lib/features/maquinaria/domain/services/reporte_maquinaria_service.dart
//
// Tablas del reporte de maquinaria (resumen por movimiento y detalle por ítem),
// filtro por rango de fechas y nombre del archivo Excel. Servicio puro, sin
// Flutter ni Firebase.

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tabla_reporte.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';

class ReporteMaquinariaService {
  static const List<String> _encabezadosResumen = [
    'Código',
    'Tipo',
    'Fecha',
    'Máquina',
    'Caracol',
    'Contador',
    'Camaronera',
    'Horómetro',
    'Quién reporta',
    'Quién recibe',
    'Recepción confirmada',
    'Discrepancia',
    'Buen estado',
    'Mal estado',
    'No operativo',
    'Sin revisar',
    'Requerimientos',
  ];

  static const List<String> _encabezadosDetalle = [
    'Código',
    'Fecha',
    'Tipo',
    'Activo',
    'Serie',
    'Sección',
    'Ítem',
    'Estado',
    'Cantidad',
    'Comentario',
    'Evidencias',
  ];

  /// Movimientos cuya fecha (solo el día) está entre [desde] y [hasta], ambos incluidos.
  static List<MovimientoMaquinaria> filtrarPorRango(
    List<MovimientoMaquinaria> movs,
    DateTime desde,
    DateTime hasta,
  ) {
    final inicio = _dia(desde);
    final fin = _dia(hasta);
    return [
      for (final m in movs)
        if (!_dia(m.fecha).isBefore(inicio) && !_dia(m.fecha).isAfter(fin)) m,
    ];
  }

  /// Una fila por movimiento, ordenadas por fecha y luego por creadoEn.
  static TablaReporte resumen(List<MovimientoMaquinaria> movs) {
    final filas = <List<Object?>>[
      for (final m in _ordenados(movs))
        [
          m.codigo,
          m.tipo.etiqueta,
          _fechaTexto(m.fecha),
          _textoActivo(m.activos.serieMaquina),
          _textoActivo(m.activos.serieCaracol),
          _textoActivo(m.activos.serieContador),
          m.camaronera,
          m.horometro,
          m.reporta.nombre,
          m.recibe.nombre,
          m.confirmacion.confirmada ? 'Sí' : 'No',
          _textoDiscrepancia(m),
          m.resumen.buenos,
          m.resumen.malos,
          m.resumen.noOperativos,
          m.resumen.sinRevisar,
          _codigosRequerimientos(m),
        ],
    ];
    return TablaReporte(encabezados: _encabezadosResumen, filas: filas);
  }

  /// Vacío si el movimiento no tuvo discrepancia; si no, su estado y las OT que generó.
  static String _textoDiscrepancia(MovimientoMaquinaria m) {
    final d = m.discrepancia;
    if (d == null) return '';
    if (d.ots.isEmpty) return d.estado.etiqueta;
    final porOt = d.ots.map((o) => '${o.ticketId} ${o.estado.name}').join(', ');
    return '${d.estado.etiqueta} ($porOt)';
  }

  /// Una fila por ítem de cada sección, en el orden movimiento, sección, ítem.
  static TablaReporte detalle(List<MovimientoMaquinaria> movs) {
    final filas = <List<Object?>>[];
    // Si el ítem salió "No lleva" (por serie e ítem): en el retorno, un 0 solo es
    // "No lleva" si así salió; si salió con cantidad, es "vuelven 0".
    final salioNoLleva = <String, bool>{};
    for (final m in _ordenados(movs)) {
      for (final seccion in m.secciones) {
        for (final item in seccion.items) {
          final clave = '${_serieDeOrigen(m, seccion.seccion.origen)}|${item.itemId}';
          if (m.tipo == TipoMovimiento.salida) salioNoLleva[clave] = item.noLleva;
          final noLleva = item.noLleva &&
              (m.tipo == TipoMovimiento.salida || (salioNoLleva[clave] ?? true));
          filas.add([
            m.codigo,
            _fechaTexto(m.fecha),
            m.tipo.etiqueta,
            _nombreActivo(seccion.seccion.origen),
            _serieDeOrigen(m, seccion.seccion.origen),
            seccion.seccion.etiqueta,
            item.nombre,
            noLleva ? 'No lleva' : (item.estado?.etiqueta ?? 'Sin revisar'),
            noLleva ? 'No lleva' : item.cantidad,
            item.comentario,
            item.evidenciasUrls.length,
          ]);
        }
      }
    }
    return TablaReporte(encabezados: _encabezadosDetalle, filas: filas);
  }

  /// Nombre `Reporte_Maquinaria_<yyyy-MM-dd>_al_<yyyy-MM-dd>.xlsx`.
  static String nombreArchivo(DateTime desde, DateTime hasta) =>
      'Reporte_Maquinaria_${_fechaTexto(desde)}_al_${_fechaTexto(hasta)}.xlsx';

  /// Movimientos por fecha y, a igual fecha, por creadoEn (ascendente).
  static List<MovimientoMaquinaria> _ordenados(List<MovimientoMaquinaria> movs) {
    final copia = [...movs];
    copia.sort(_compararCuando);
    return copia;
  }

  static int _compararCuando(MovimientoMaquinaria a, MovimientoMaquinaria b) {
    final porFecha = a.fecha.compareTo(b.fecha);
    return porFecha != 0 ? porFecha : a.creadoEn.compareTo(b.creadoEn);
  }

  /// Solo el día (sin hora).
  static DateTime _dia(DateTime f) => DateTime(f.year, f.month, f.day);

  /// Fecha como yyyy-MM-dd.
  static String _fechaTexto(DateTime f) {
    final anio = f.year.toString().padLeft(4, '0');
    final mes = f.month.toString().padLeft(2, '0');
    final dia = f.day.toString().padLeft(2, '0');
    return '$anio-$mes-$dia';
  }

  /// Serie del activo sin espacios; vacía si el movimiento no lo lleva.
  static String _textoActivo(String? serie) => (serie ?? '').trim();

  /// Códigos de OT únicos del movimiento, unidos por ', '.
  static String _codigosRequerimientos(MovimientoMaquinaria m) {
    final codigos = m.requerimientosGenerados
        .map((r) => r.ticketCodigo.trim())
        .where((codigo) => codigo.isNotEmpty)
        .toSet();
    return codigos.join(', ');
  }

  static String _nombreActivo(OrigenSeccion origen) => switch (origen) {
        OrigenSeccion.maquina => 'Máquina',
        OrigenSeccion.caracol => 'Caracol',
        OrigenSeccion.contador => 'Contador',
        OrigenSeccion.kit => 'Accesorios',
      };

  static String _serieDeOrigen(MovimientoMaquinaria m, OrigenSeccion origen) =>
      switch (origen) {
        OrigenSeccion.maquina => _textoActivo(m.activos.serieMaquina),
        OrigenSeccion.caracol => _textoActivo(m.activos.serieCaracol),
        OrigenSeccion.contador => _textoActivo(m.activos.serieContador),
        OrigenSeccion.kit => '',
      };
}
