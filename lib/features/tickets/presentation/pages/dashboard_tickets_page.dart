// lib/features/tickets/presentation/pages/dashboard_tickets_page.dart
//
// 📊 DASHBOARD DE TICKETS
//
// ⚙️ ARQUITECTURA (separación con BLoC, para que la interfaz no se cargue):
// Esta página es "tonta" a propósito: NO conoce TicketEntity ni sabe cómo
// se calculan horas, buckets de estado o departamentos. Todo ese trabajo
// pesado vive en `DashboardBloc`, que lo ejecuta dentro de `compute()`
// (un isolate separado del hilo de la interfaz — ver dashboard_bloc.dart).
// Esta pantalla solo:
//   1) crea el Bloc y le pide procesar los tickets recibidos,
//   2) escucha su estado (cargando / listo / error) con BlocBuilder,
//   3) filtra y ordena en memoria los DTOs ya calculados (operación
//      barata, O(n) sobre datos ya planos — no vuelve a tocar
//      historialEventos ni TicketEntity).
//
// ⚙️ SOBRE EL COSTO EN FIRESTORE: no hay ninguna lectura nueva aquí. Los
// `tickets` recibidos son los que Historial ya descargó una sola vez.
//
// ⚙️ RENDIMIENTO DE LA TABLA DE DETALLE: en vez de `DataTable` (que
// construye TODAS las filas de una sola vez, sin importar cuántas haya),
// la tabla usa `ListView.builder` con `itemExtent` fijo — solo construye
// las filas visibles en pantalla, así que sigue siendo fluida aunque la
// colección de tickets crezca a miles de registros.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:printing/printing.dart';
import '../../domain/entities/ticket_entity.dart';
import '../../domain/services/analisis_tiempos_dashboard_service.dart';
import '../../domain/services/indicadores_postventa_service.dart';
import '../../domain/services/fallas_por_parte_service.dart';
import '../../domain/services/tendencia_creacion_service.dart';
import '../../domain/services/documentos_ticket_service.dart';
import '../services/generador_excel_indicadores_postventa.dart';
import '../bloc/dashboard_bloc.dart';
import '../bloc/dashboard_event.dart';
import '../bloc/dashboard_state.dart';
import '../bloc/filtro_dashboard_cubit.dart';
import '../widgets/dias_por_etapa_widget.dart';
import '../widgets/filtro_multiseleccion_widget.dart';
import '../widgets/filtros_flotantes_widget.dart';
import '../../domain/entities/filtro_dashboard_entity.dart';
import '../../domain/services/filtro_dashboard_service.dart';
import '../../domain/services/tiempos_por_proceso_service.dart';
import '../../../../core/utils/constants.dart' show razonesProblemaEstandar;
import '../../../../core/enum/rol_usuario.dart';
import '../../../../core/enum/segmento_operativo.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/horas_hombre_dashboard_entity.dart';
import '../../domain/services/horas_hombre_dashboard_service.dart';
import '../../domain/services/permisos_costos_service.dart';
import '../widgets/linea_mensual_widget.dart';
import '../widgets/seccion_mano_de_obra_widget.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

// ---------------------------------------------------------------------------
// 🎨 PALETA
// ---------------------------------------------------------------------------
const Color _navy = Color(0xFF0D2438);
const Color _teal = Color(0xFF0F6E6B);
const Color _tealLight = Color(0xFF17968F);
const Color _aqua = Color(0xFF4FC3BF);
const Color _sand = Color(0xFFE8A94B);
const Color _coral = Color(0xFFD9634F);
const Color _good = Color(0xFF2F8F6B);
const Color _warn = Color(0xFFD9A441);
const Color _bad = Color(0xFFC85C46);
const Color _slate = Color(0xFF2B5B86);

// Razones escritas a mano en el pastel (distintos de los del catálogo).
const List<Color> _coloresRazonesLibres = [
  Color(0xFF6A8EAE), Color(0xFFD08C60), Color(0xFF9C6644), Color(0xFF5E9C76),
  Color(0xFFB56576), Color(0xFF7D6BA0), Color(0xFF4F9DA6), Color(0xFFC9A227),
];

const List<Color> _seriesColors = [
  _teal, _aqua, _sand, _coral, _slate,
  Color(0xFF8BD3A0), Color(0xFFA9789A), Color(0xFFC4A35A),
];

// Mismo orden que EstadoTicket.values / _estadoLabelsBloc en el Bloc — se
// usa solo para mostrar la pestaña "Estado actual" en orden de flujo, no
// por magnitud. Si el flujo de estados cambia en ticket_enums.dart, esta
// lista (y la del Bloc) hay que actualizarlas juntas.
const List<String> _ordenEstadosPipeline = [
  'Creado', 'En camino', 'Evaluación Técnica', 'Revisión Garantía',
  'En cotización', 'Proforma enviada', 'Costos', 'Compras', 'Bodega', 'Proceso de Trabajo',
  'Revisión de pagos', 'Entrega', 'Finalizado', 'Anulado',
];

// 🆕 Orden fijo (según el flujo real del proceso) para las categorías del
// gráfico "Tiempo promedio por proceso" (_procesoDeAccion). A diferencia
// de _ordenEstadosPipeline, aquí NO se fuerza a mostrar todas — solo se
// ordenan las que sí tienen datos (ver _seccionDepartamentos). 'Otro' va
// al final porque no es una etapa real del flujo, es el residual de lo
// que no matchea ninguna palabra clave.
const List<String> _ordenProcesosDash = [
  'Recepción', 'Evaluación Técnica', 'Revisión Garantía', 'En cotización',
  'Proforma enviada', 'Costos', 'Compras', 'Validación Bodega', 'Despacho',
  'Proceso de Trabajo', 'Revisión de pagos', 'Entrega', 'Otro', 'Sin clasificar',
];

Color _colorPorNombreEstado(String nombre) {
  if (nombre == 'Finalizado') return _good;
  if (nombre == 'Anulado') return _bad;
  if (nombre == 'Revisión de pagos') return _warn;
  return _slate;
}

String _dosDigitos(int n) => n.toString().padLeft(2, '0');
String _fmtFecha(DateTime? d) => d == null ? '' : '${d.year}-${_dosDigitos(d.month)}-${_dosDigitos(d.day)}';
String _fmtFechaHora(DateTime? d) => d == null ? '' : '${_fmtFecha(d)} ${_dosDigitos(d.hour)}:${_dosDigitos(d.minute)}';
// 🆕 Igual que _fmtFecha pero agrupado por mes (sin el día) — usado para
// que "Tickets creados por fecha" muestre volumen mensual en vez de un
// pico por cada día individual.
String _fmtMes(DateTime? d) => d == null ? '' : '${d.year}-${_dosDigitos(d.month)}';
// 🕒 Convierte horas decimales (ej. 51.3) a "días horas minutos" (ej.
// "2d 3h 18m"), igual al formato que ya usan las tarjetas de ticket en
// historial_tickets_page.dart, para que el dashboard hable "el mismo
// idioma" en toda la app.
String _fmtDuracionHoras(double horas) {
  final totalMinutos = (horas * 60).round();
  final dias = totalMinutos ~/ 1440;
  final horasResto = (totalMinutos % 1440) ~/ 60;
  final minutosResto = totalMinutos % 60;
  if (dias > 0) return '${dias}d ${horasResto}h ${minutosResto}m';
  if (horasResto > 0) return '${horasResto}h ${minutosResto}m';
  return '${minutosResto}m';
}

// ---------------------------------------------------------------------------
// 🖥️ PÁGINA (crea el Bloc, le pide procesar los tickets recibidos)
// ---------------------------------------------------------------------------
class DashboardTicketsPage extends StatelessWidget {
  final List<TicketEntity> tickets;

  /// Selector de dashboards, debajo del título (ver DashboardsPage).
  final PreferredSizeWidget? selector;

  const DashboardTicketsPage({super.key, required this.tickets, this.selector});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => DashboardBloc()..add(CargarDashboardEvent(tickets)),
        ),
        BlocProvider(
          create: (_) => FiltroDashboardCubit(),
        ),
      ],
      child: _DashboardView(tickets: tickets, selector: selector),
    );
  }
}

class _DashboardView extends StatefulWidget {
  // Tickets sin procesar: solo los usa el botón "Indicadores de Postventa".
  final List<TicketEntity> tickets;
  final PreferredSizeWidget? selector;

  const _DashboardView({required this.tickets, this.selector});

  @override
  State<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<_DashboardView> {
  // 🆕 Controlador dedicado para el scroll horizontal de la tabla de
  // detalle (_tablaDetalle) — permite mostrarle al usuario una barra de
  // scroll visible y arrastrable con el mouse (antes solo se podía
  // desplazar con gestos táctiles/trackpad, sin ninguna señal visual de
  // que había más columnas a la derecha).
  final ScrollController _tablaScrollController = ScrollController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _claveFiltros = GlobalKey();

  DateTime? _fechaDesde;
  DateTime? _fechaHasta;
  // Última modificación del ticket (su último evento) y "solo los que ya pasaron por Proceso de Trabajo".
  DateTime? _modDesde;
  DateTime? _modHasta;
  bool _soloPosteriores = false;
  // 🔍 Categoría de falla seleccionada con clic en "Fallas por categoría".
  String? _categoriaSel;
  // 🧩 Parte seleccionada con clic en "Fallas por parte" (clave categoría|parte).
  String? _parteSel;
  // 📅 Desglose de "Tickets creados por mes": mes y semana elegidos con clic
  // (null = se ven los meses / las semanas del mes).
  DateTime? _mesTendencia;
  DateTime? _semanaTendencia;
  // ⏱️ Procesos desplegados en "Tiempo promedio por proceso" (ver sus partes).
  final Set<String> _procesosExpandidos = {};
  // 🔴 Punto elegido en "Días por etapa": filtra el resto del dashboard.
  String? _ticketSel;
  String? _etapaSel;
  final GlobalKey _claveDiasEtapa = GlobalKey();

  FiltroDashboard get _filtro => context.read<FiltroDashboardCubit>().state;

  String _sortKey = 'fecha_creacion';
  bool _sortAsc = false;

  @override
  void dispose() {
    _scrollController.dispose();
    _tablaScrollController.dispose();
    super.dispose();
  }

  void _limpiarFiltros() {
    context.read<FiltroDashboardCubit>().limpiar();
    setState(() {
      _fechaDesde = null;
      _fechaHasta = null;
      _modDesde = null;
      _modHasta = null;
      _soloPosteriores = false;
      _categoriaSel = null;
      _parteSel = null;
      _mesTendencia = null;
      _semanaTendencia = null;
      _ticketSel = null;
      _etapaSel = null;
    });
  }

  ValoresFiltroDashboard _valores(ResumenTicketDash r) {
    return ValoresFiltroDashboard(
      marca: r.marca,
      equipo: r.equipo,
      requerimiento: r.tipoRequerimientoEtiqueta,
      sede: r.sede,
      garantia: r.tipoGarantia ?? '',
      estado: r.estadoNombre,
      fecha: r.fechaCreacion,
      fechaModificacion: r.fechaActualizacion,
      estadoCodigo: r.estadoCodigo,
    );
  }

  FilaHorasHombre? _filaHH(ResumenTicketDash r) {
    try {
      final estado = EstadoTicket.values.byName(r.estadoCodigo);
      return FilaHorasHombre(
        id: r.id,
        equipo: r.equipo,
        estado: estado,
        enProcesoTrabajo: r.enProcesoTrabajo,
        esMantenimientoInterno: r.esMantenimientoInterno,
        esVenta: r.esVentaRepuesto,
        evaluado: r.evaluado,
        horasHombre: r.horasHombre,
        fechaEvaluacion: r.fechaEvaluacion,
        actividades: r.actividadesHH
            .map((a) => ActividadHoras(a.nombre, a.horas))
            .toList(),
      );
    } catch (_) {
      return null;
    }
  }

  List<ResumenTicketDash> _filtrar(List<ResumenTicketDash> resumen, FiltroDashboard filtro) {
    return FiltroDashboardService.aplicar(
      resumen,
      filtro,
      _valores,
      desde: _fechaDesde,
      hasta: _fechaHasta,
      modificadoDesde: _modDesde,
      modificadoHasta: _modHasta,
      soloPosterioresATrabajo: _soloPosteriores,
    );
  }

  List<SegmentoTiempoDash> _segmentosDe(
    List<ResumenTicketDash> filtrados,
    List<SegmentoTiempoDash> todos,
    FiltroDashboard filtro,
  ) {
    if (filtro.sinFiltros && !_hayFiltroDeFechas) {
      return todos;
    }
    return FiltroDashboardService.filtrarPorIds(
      todos,
      filtrados.map((r) => r.id).toSet(),
      (s) => s.ticketId,
    );
  }

  int _comparar(ResumenTicketDash a, ResumenTicketDash b, String key) {
    dynamic va;
    dynamic vb;
    switch (key) {
      case 'id': va = a.id; vb = b.id; break;
      case 'clienteId': va = a.clienteId; vb = b.clienteId; break;
      case 'equipo': va = a.equipo; vb = b.equipo; break;
      case 'marca': va = a.marca; vb = b.marca; break;
      case 'fallaReportada': va = a.fallaReportada; vb = b.fallaReportada; break;
      case 'lugarAtencion': va = a.lugarAtencion; vb = b.lugarAtencion; break;
      case 'sede': va = a.sede; vb = b.sede; break;
      case 'fecha_creacion': va = a.fechaCreacion; vb = b.fechaCreacion; break;
      case 'fecha_actualizacion': va = a.fechaActualizacion; vb = b.fechaActualizacion; break;
      case 'dias_totales': va = a.diasTotales; vb = b.diasTotales; break;
      case 'num_pasos': va = a.numPasos; vb = b.numPasos; break;
      case 'estado_bucket': va = a.estadoNombre; vb = b.estadoNombre; break;
      default: va = ''; vb = '';
    }
    if (va == null && vb == null) return 0;
    if (va == null) return -1;
    if (vb == null) return 1;
    if (va is String) return va.toLowerCase().compareTo((vb as String).toLowerCase());
    if (va is DateTime) return va.compareTo(vb as DateTime);
    if (va is num) return va.compareTo(vb as num);
    return 0;
  }

  List<ResumenTicketDash> _ordenar(List<ResumenTicketDash> data) {
    final copia = [...data];
    copia.sort((a, b) => _comparar(a, b, _sortKey) * (_sortAsc ? 1 : -1));
    return copia;
  }

  // =========================================================================
  // 🧱 PIEZAS DE UI REUTILIZABLES
  // =========================================================================

  Widget _seccionTitulo(String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 22),
      child: Row(
        children: [
          Container(width: 5, height: 16, decoration: BoxDecoration(color: _sand, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Text(texto, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _navy)),
        ],
      ),
    );
  }

  Widget _card({String? titulo, String? nota, required Widget child}) {
    // 🚀 RepaintBoundary: aísla el repintado de cada tarjeta (gráfico o
    // tabla) para que un cambio en una no obligue a repintar sus vecinas.
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (titulo != null && titulo.isNotEmpty)
              Text(titulo, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _navy)),
            if (nota != null)
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 10),
                child: Text(nota, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
              )
            else if (titulo != null && titulo.isNotEmpty)
              const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }

  Widget _grid(List<Widget> tarjetas, {int columnasAncho = 2}) {
    return LayoutBuilder(builder: (context, constraints) {
      final ancho = constraints.maxWidth;
      final columnas = ancho < 700 ? 1 : columnasAncho;
      if (columnas <= 1) {
        return Column(
          children: [for (final t in tarjetas) Padding(padding: const EdgeInsets.only(bottom: 16), child: t)],
        );
      }
      final espacio = 16.0 * (columnas - 1);
      final anchoTarjeta = (ancho - espacio) / columnas;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: tarjetas.map((t) => SizedBox(width: anchoTarjeta, child: t)).toList(),
      );
    });
  }

  // `icono` y `descripcion` son opcionales: la descripción aparece al pasar
  // el mouse sobre la tarjeta (explica qué cuenta el indicador).
  Widget _kpiCard(String valor, String etiqueta, Color color, {IconData? icono, String? descripcion}) {
    final tarjeta = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border(top: BorderSide(color: color, width: 3)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(valor, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _navy)),
              if (icono != null) ...[
                const Spacer(),
                Icon(icono, size: 20, color: color),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Flexible(child: Text(etiqueta, style: TextStyle(fontSize: 12, color: Colors.grey.shade600))),
              if (descripcion != null) ...[
                const SizedBox(width: 4),
                Icon(Icons.info_outline, size: 13, color: Colors.grey.shade500),
              ],
            ],
          ),
        ],
      ),
    );
    if (descripcion == null) return tarjeta;
    return Tooltip(
      message: descripcion,
      waitDuration: const Duration(milliseconds: 250),
      preferBelow: true,
      child: tarjeta,
    );
  }

  Widget _kpiRow(List<Widget> kpis) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: kpis.map((k) => SizedBox(width: 160, child: k)).toList(),
    );
  }

  /// true si hay alguna fecha elegida o la casilla de "posteriores a Proceso de Trabajo".
  bool get _hayFiltroDeFechas =>
      _fechaDesde != null ||
      _fechaHasta != null ||
      _modDesde != null ||
      _modHasta != null ||
      _soloPosteriores;

  /// Frase que dice, en palabras, qué fechas y qué etapa se están filtrando.
  String? _resumenFechas() {
    String rango(String que, DateTime? d, DateTime? h) {
      if (d == null && h == null) return '';
      if (d != null && h != null) return '$que entre el ${_fmtFecha(d)} y el ${_fmtFecha(h)}';
      return d != null ? '$que desde el ${_fmtFecha(d)}' : '$que hasta el ${_fmtFecha(h!)}';
    }

    final partes = [
      if (_soloPosteriores) 'que ya pasaron por Proceso de Trabajo',
      rango('creados', _fechaDesde, _fechaHasta),
      rango('modificados por última vez', _modDesde, _modHasta),
    ].where((p) => p.isNotEmpty).toList();
    return partes.isEmpty ? null : 'Tickets ${partes.join(', ')}.';
  }

  Widget _campoFecha(String etiqueta, DateTime? valor, ValueChanged<DateTime?> onChanged, {bool destacado = false}) {
    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: TextStyle(fontSize: 11, color: destacado ? _teal : Colors.grey.shade600, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () async {
              final ahora = DateTime.now();
              final seleccion = await showDatePicker(
                context: context,
                initialDate: valor ?? ahora,
                firstDate: DateTime(2020),
                lastDate: DateTime(ahora.year + 1),
              );
              if (seleccion != null) {
                onChanged(DateTime(seleccion.year, seleccion.month, seleccion.day));
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(8)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(valor == null ? '—' : _fmtFecha(valor), style: const TextStyle(fontSize: 13)),
                  Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade500),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltros(DashboardDatos datos, int totalFiltrado, FiltroDashboard filtro) {
    final cubit = context.read<FiltroDashboardCubit>();
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          FiltroMultiseleccionWidget(
            etiqueta: 'Marca',
            opciones: FiltroDashboardService.opcionesDisponibles(
              datos.resumen,
              filtro,
              CategoriaFiltroDashboard.marca,
              _valores,
              desde: _fechaDesde,
              hasta: _fechaHasta,
              modificadoDesde: _modDesde,
              modificadoHasta: _modHasta,
              soloPosterioresATrabajo: _soloPosteriores,
            ),
            seleccionados: filtro.valores(CategoriaFiltroDashboard.marca),
            onCambio: (s) => cubit.establecer(CategoriaFiltroDashboard.marca, s),
          ),
          FiltroMultiseleccionWidget(
            etiqueta: 'Equipo',
            opciones: FiltroDashboardService.opcionesDisponibles(
              datos.resumen,
              filtro,
              CategoriaFiltroDashboard.equipo,
              _valores,
              desde: _fechaDesde,
              hasta: _fechaHasta,
              modificadoDesde: _modDesde,
              modificadoHasta: _modHasta,
              soloPosterioresATrabajo: _soloPosteriores,
            ),
            seleccionados: filtro.valores(CategoriaFiltroDashboard.equipo),
            onCambio: (s) => cubit.establecer(CategoriaFiltroDashboard.equipo, s),
          ),
          FiltroMultiseleccionWidget(
            etiqueta: 'Sede',
            opciones: FiltroDashboardService.opcionesDisponibles(
              datos.resumen,
              filtro,
              CategoriaFiltroDashboard.sede,
              _valores,
              desde: _fechaDesde,
              hasta: _fechaHasta,
              modificadoDesde: _modDesde,
              modificadoHasta: _modHasta,
              soloPosterioresATrabajo: _soloPosteriores,
            ),
            seleccionados: filtro.valores(CategoriaFiltroDashboard.sede),
            onCambio: (s) => cubit.establecer(CategoriaFiltroDashboard.sede, s),
          ),
          FiltroMultiseleccionWidget(
            etiqueta: 'Estado',
            opciones: FiltroDashboardService.opcionesDisponibles(
              datos.resumen,
              filtro,
              CategoriaFiltroDashboard.estado,
              _valores,
              desde: _fechaDesde,
              hasta: _fechaHasta,
              modificadoDesde: _modDesde,
              modificadoHasta: _modHasta,
              soloPosterioresATrabajo: _soloPosteriores,
              catalogoFijo: datos.estados,
            ),
            seleccionados: filtro.valores(CategoriaFiltroDashboard.estado),
            onCambio: (s) => cubit.establecer(CategoriaFiltroDashboard.estado, s),
          ),
          _campoFecha('Creado desde', _fechaDesde, (d) => setState(() => _fechaDesde = d)),
          _campoFecha('Creado hasta', _fechaHasta, (d) => setState(() => _fechaHasta = d)),
          // Al elegir una fecha de última modificación se marca sola la casilla de "posteriores a
          // Proceso de Trabajo" (se puede desmarcar).
          _campoFecha('Modificado desde', _modDesde, (d) => setState(() {
                _modDesde = d;
                if (d != null) _soloPosteriores = true;
              }), destacado: true),
          _campoFecha('Modificado hasta', _modHasta, (d) => setState(() {
                _modHasta = d;
                if (d != null) _soloPosteriores = true;
              }), destacado: true),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _soloPosteriores = !_soloPosteriores),
            child: Container(
              padding: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                border: Border.all(color: _soloPosteriores ? _teal : Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: _soloPosteriores,
                    activeColor: _teal,
                    onChanged: (v) => setState(() => _soloPosteriores = v ?? false),
                  ),
                  const Text('Solo posteriores a Proceso de Trabajo', style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ),
          ElevatedButton(
            onPressed: _limpiarFiltros,
            style: ElevatedButton.styleFrom(backgroundColor: _teal, foregroundColor: Colors.white),
            child: const Text('Limpiar filtros'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                [
                  '$totalFiltrado de ${datos.resumen.length} tickets',
                  if (_resumenFechas() != null) _resumenFechas()!,
                ].join(' · '),
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Gráfico de barras verticales (fl_chart) ---
  Widget _barChartFl({
    required List<String> labels,
    required List<double> values,
    required Color color,
    double height = 220,
    bool mostrarDecimales = false,
    // Si se pasa, formatea el valor del tooltip con esta función (ej. para
    // mostrar "2d 3h 15m" en vez de "51.3"). Si no se pasa, usa el formato
    // decimal/entero de siempre.
    String Function(double)? formateadorTooltip,
    // 🆕 Etiquetas del eje X sin truncar, en hasta 2 líneas y sin rotación
    // — para catálogos de nombres más largos (ej. "Evaluación Técnica")
    // donde cortar a 9 caracteres los vuelve ilegibles.
    bool etiquetasDosLineas = false,
    // 🆕 Muestra el valor de cada barra siempre visible arriba de ella (no
    // solo al tocar/pasar el mouse) — útil cuando hay mucha diferencia de
    // tamaño entre barras y el detalle exacto de las chicas es difícil de
    // leer solo con la altura.
    bool mostrarValoresEnBarras = false,
    // 🆕 Muestra solo 1 de cada N etiquetas del eje X (ej. tickets por día
    // en un rango largo) para que no se encimen. 1 = todas.
    int pasoEtiquetas = 1,
    // 🆕 Color de cada barra (misma posición que `labels`); si no se pasa,
    // todas usan `color`.
    List<Color>? colores,
    // 🆕 Clic en una barra (índice de la barra).
    ValueChanged<int>? onTapBarra,
  }) {
    if (labels.isEmpty) {
      return SizedBox(height: height, child: Center(child: Text('Sin datos', style: TextStyle(color: Colors.grey.shade500))));
    }
    final maxValor = values.isEmpty ? 1.0 : values.reduce((a, b) => a > b ? a : b);
    final maxY = maxValor <= 0 ? 1.0 : maxValor * 1.25;
    // 🔧 Mismo paso para la grilla de fondo y las etiquetas del eje
    // izquierdo — antes cada uno calculaba su propio intervalo por
    // separado, y fl_chart generaba una marca automática extra cerca del
    // máximo que se encimaba con la última etiqueta manual (ej. "126"
    // superpuesto con "100").
    // Sin decimales (conteos), el paso es entero y de al menos 1: con
    // máximos chicos (ej. 2 tickets en un día) cuartos de 0.6 se veían como
    // "0, 0, 1, 1" en el eje.
    final cuarto = maxY / 4 <= 0 ? 1.0 : maxY / 4;
    final intervaloEje = mostrarDecimales ? cuarto : cuarto.ceilToDouble();

    return LayoutBuilder(builder: (context, constraints) {
    // Ancho disponible por barra: las etiquetas y los valores se ajustan a
    // él para no encimarse con las barras vecinas.
    final anchoBarra = labels.isEmpty ? 100.0 : (constraints.maxWidth - 32) / labels.length;
    final compacto = anchoBarra < 95;
    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: intervaloEje),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: intervaloEje,
                // El tope del eje (máximo × 1.25) no cae en un paso: sin
                // ocultarlo se repetía el número de la marca anterior.
                getTitlesWidget: (v, meta) => v == meta.max && v % intervaloEje != 0
                    ? const SizedBox.shrink()
                    : Text(v.toInt().toString(), style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: etiquetasDosLineas ? 54 : 46,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= labels.length) return const SizedBox.shrink();
                  if (pasoEtiquetas > 1 && i % pasoEtiquetas != 0) return const SizedBox.shrink();
                  if (etiquetasDosLineas) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: SizedBox(
                        width: anchoBarra - 4 < 36 ? 36 : anchoBarra - 4,
                        child: Text(
                          labels[i],
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: compacto ? 9 : 10, color: Colors.black87, height: 1.15),
                        ),
                      ),
                    );
                  }
                  final texto = labels[i].length > 10 ? '${labels[i].substring(0, 9)}…' : labels[i];
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Transform.rotate(
                      angle: (labels.length / pasoEtiquetas) > 6 ? -0.7 : 0,
                      child: Text(texto, style: const TextStyle(fontSize: 10, color: Colors.black87)),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchCallback: onTapBarra == null
                ? null
                : (event, respuesta) {
                    final spot = respuesta?.spot;
                    if (event is FlTapUpEvent && spot != null) onTapBarra(spot.touchedBarGroupIndex);
                  },
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                String valorTexto = formateadorTooltip != null
                    ? formateadorTooltip(rod.toY)
                    : (mostrarDecimales ? rod.toY.toStringAsFixed(1) : rod.toY.toInt().toString());
                // Barras angostas: el valor visible se parte en dos líneas
                // (ej. "1d 21h" + salto + "23m") para no taparse con el vecino.
                if (compacto && mostrarValoresEnBarras && valorTexto.contains(' ')) {
                  final corte = valorTexto.lastIndexOf(' ');
                  valorTexto = '${valorTexto.substring(0, corte)}\n${valorTexto.substring(corte + 1)}';
                }
                return BarTooltipItem(
                  mostrarValoresEnBarras ? valorTexto : '${labels[group.x]}\n$valorTexto',
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: compacto ? 9.5 : 11),
                );
              },
            ),
          ),
          barGroups: List.generate(labels.length, (i) {
            return BarChartGroupData(
              x: i,
              showingTooltipIndicators: mostrarValoresEnBarras ? [0] : [],
              barRods: [
                BarChartRodData(
                  toY: values[i],
                  color: (colores != null && i < colores.length) ? colores[i] : color,
                  width: labels.length > 40 ? 5 : (labels.length > 10 ? 10 : 22),
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            );
          }),
        ),
      ),
    );
    });
  }

  // --- Ranking horizontal (barras de progreso) para conteos con etiquetas largas ---
  Widget _rankingBars({
    required Map<String, int> counts,
    Color color = _tealLight,
    Map<String, Color>? coloresPorEtiqueta,
    int? topN,
    double maxLabelWidth = 140,
    List<String>? ordenFijo,
    // 🆕 Cuando se usa `ordenFijo` (catálogo fijo de etapas), por defecto
    // se ocultan las etapas en 0 (comportamiento de siempre). Pasar
    // `false` mantiene TODAS las etapas del catálogo visibles aunque no
    // tengan tickets ahora mismo — útil para "Estado actual de los
    // tickets", donde se quiere ver el pipeline completo.
    bool ocultarCeros = true,
  }) {
    List<MapEntry<String, int>> entries;
    if (ordenFijo != null) {
      entries = ordenFijo
          .where((k) => ocultarCeros ? (counts[k] ?? 0) > 0 : true)
          .map((k) => MapEntry(k, counts[k] ?? 0))
          .toList();
    } else {
      entries = counts.entries.where((e) => e.value > 0).toList()..sort((a, b) => b.value.compareTo(a.value));
      // 🚀 Tope de seguridad: aunque no se pida topN explícito, nunca se
      // pintan más de 20 filas (evita listas gigantes si crecen mucho los
      // datos, ej. cientos de clientes o fallas distintas).
      entries = entries.take(topN ?? 20).toList();
    }

    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text('Sin datos', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
      );
    }

    final maxVal = entries.map((e) => e.value).reduce((a, b) => a > b ? a : b);

    return Column(
      children: entries.map((e) {
        final frac = maxVal > 0 ? e.value / maxVal : 0.0;
        final colorFila = coloresPorEtiqueta?[e.key] ?? color;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(
                width: maxLabelWidth,
                child: Text(e.key, style: const TextStyle(fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LayoutBuilder(builder: (context, constraints) {
                  return Stack(
                    children: [
                      Container(
                        height: 14,
                        decoration: BoxDecoration(color: colorFila.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
                      ),
                      Container(
                        height: 14,
                        width: constraints.maxWidth * frac,
                        decoration: BoxDecoration(color: colorFila, borderRadius: BorderRadius.circular(6)),
                      ),
                    ],
                  );
                }),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 34,
                child: Text('${e.value}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), textAlign: TextAlign.right),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _pillEstado(String estado) {
    Color bg;
    Color fg;
    switch (estado) {
      case 'Finalizado': bg = const Color(0xFFE2F3EA); fg = _good; break;
      case 'Anulado': bg = const Color(0xFFFBE6E2); fg = _bad; break;
      case 'Revisión de pagos': bg = const Color(0xFFFDF2DF); fg = _warn; break;
      default: bg = const Color(0xFFE5EEF7); fg = _slate;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(estado, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  // =========================================================================
  // 📊 KPIs
  // =========================================================================
  List<Widget> _construirKpis(
    List<ResumenTicketDash> data, {
    ResumenHorasHombre? resumenHH,
    bool verCostos = false,
  }) {
    final total = data.length;
    var cerrados = 0;
    var anulados = 0;
    var sumaDias = 0.0;
    for (final r in data) {
      if (r.estadoBucket == 'Finalizado') cerrados++;
      if (r.estadoBucket == 'Anulado') anulados++;
      if (r.estadoBucket == 'Finalizado') sumaDias += r.diasTotales;
    }
    final enProceso = total - cerrados - anulados;
    final avgDias = cerrados > 0 ? sumaDias / cerrados : 0.0;

    return [
      _kpiCard(total.toString(), 'Tickets (filtrados)', _tealLight),
      _kpiCard(cerrados.toString(), 'Finalizados', _good),
      _kpiCard(enProceso.toString(), 'En proceso', _warn),
      _kpiCard(anulados.toString(), 'Anulados', _bad),
      _kpiCard(avgDias.toStringAsFixed(1), 'Días promedio (ciclo)', _sand,
          descripcion: 'Promedio de días desde la creación hasta la finalización. Solo tickets finalizados.'),
      if (resumenHH != null) ...[
        _kpiCard(
          '${resumenHH.totalHoras.toStringAsFixed(1)} h',
          'Horas-hombre',
          _tealLight,
          descripcion:
              '${HorasHombreDashboardService.textoHorasTotales(resumenHH)}${resumenHH.textoAvisos != null ? '\n${resumenHH.textoAvisos}' : ''}',
        ),
        if (verCostos)
          _kpiCard(
            '\$${resumenHH.valorTotal.toStringAsFixed(0)}',
            'Valor mano de obra',
            _tealLight,
            descripcion: HorasHombreDashboardService.textoValor(resumenHH),
          ),
      ],
    ];
  }

  // =========================================================================
  // 📈 SECCIONES
  // =========================================================================
  Widget _seccionTendencia(List<ResumenTicketDash> data) {
    final conteoEstado = <String, int>{};
    for (final r in data) {
      conteoEstado[r.estadoNombre] = (conteoEstado[r.estadoNombre] ?? 0) + 1;
    }
    final coloresEstado = {for (final n in _ordenEstadosPipeline) n: _colorPorNombreEstado(n)};

    // 📅 Con filtro de fechas: tickets por DÍA dentro del rango (incluye los
    // días sin tickets). Si falta un extremo, se toma del primer/último
    // ticket. Rangos de más de 92 días siguen mostrándose por mes.
    Widget graficoCreados;
    String tituloCreados = 'Tickets creados por mes';
    String notaCreados = 'Mes de creación del requerimiento (primer registro del ticket)';
    final fechas = data.where((r) => r.fechaCreacion != null).map((r) {
      final f = r.fechaCreacion!;
      return DateTime(f.year, f.month, f.day);
    }).toList()
      ..sort();
    final hayFiltroFechas = _fechaDesde != null || _fechaHasta != null;
    final desde = _fechaDesde ?? (fechas.isEmpty ? null : fechas.first);
    final hasta = _fechaHasta ?? (fechas.isEmpty ? null : fechas.last);
    final dias = (desde != null && hasta != null) ? hasta.difference(desde).inDays + 1 : 0;

    String dosDigitos(int v) => v.toString().padLeft(2, '0');
    String fmtDia(DateTime d) => '${dosDigitos(d.day)}/${dosDigitos(d.month)}';
    String fmtFecha(DateTime d) => '${dosDigitos(d.day)}/${dosDigitos(d.month)}/${d.year}';

    if (hayFiltroFechas && dias > 0 && dias <= 92) {
      final conteoDia = <DateTime, int>{};
      for (final f in fechas) {
        conteoDia[f] = (conteoDia[f] ?? 0) + 1;
      }
      final listaDias = [for (var i = 0; i < dias; i++) DateTime(desde!.year, desde.month, desde.day + i)];
      tituloCreados = 'Tickets creados por día';
      notaCreados = 'Del ${fmtFecha(desde!)} al ${fmtFecha(hasta!)} (según el filtro de fechas) · ${fechas.length} ticket(s)';
      graficoCreados = _barChartFl(
        labels: listaDias.map(fmtDia).toList(),
        values: listaDias.map((d) => (conteoDia[d] ?? 0).toDouble()).toList(),
        color: _tealLight,
        pasoEtiquetas: dias <= 14 ? 1 : (dias / 12).ceil(),
      );
    } else {
      // Por mes; tocar una barra baja a las semanas de ese mes (lunes a
      // domingo) y tocar una semana, a sus días. Si con los filtros el mes
      // o la semana elegidos ya no existen, se vuelve a los meses.
      const nombresMes = [
        'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
        'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
      ];
      const diasCortos = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
      String fmtSemana(BarraTendencia b) =>
          '${dosDigitos(b.inicio.day)}–${dosDigitos(b.fin.day)}/${dosDigitos(b.fin.month)}';

      final porMes = TendenciaCreacionService.porMes(fechas);
      final mesSel = porMes.where((b) => b.inicio == _mesTendencia).firstOrNull;
      final semanas =
          mesSel == null ? const <BarraTendencia>[] : TendenciaCreacionService.semanasDelMes(fechas, mesSel.inicio);
      final semanaSel = semanas.where((b) => b.inicio == _semanaTendencia).firstOrNull;

      final List<BarraTendencia> barras;
      final List<String> etiquetas;
      ValueChanged<int>? alTocar;
      if (mesSel != null && semanaSel != null) {
        barras = TendenciaCreacionService.dias(fechas, semanaSel.inicio, semanaSel.fin);
        etiquetas = [for (final b in barras) '${diasCortos[b.inicio.weekday - 1]} ${dosDigitos(b.inicio.day)}'];
        tituloCreados = 'Tickets creados por día — Semana ${fmtSemana(semanaSel)}/${semanaSel.fin.year}';
        notaCreados = '${semanaSel.tickets} ticket(s) en la semana';
      } else if (mesSel != null) {
        barras = semanas;
        etiquetas = semanas.map(fmtSemana).toList();
        alTocar = (i) => setState(() => _semanaTendencia = semanas[i].inicio);
        tituloCreados = 'Tickets creados por semana — ${nombresMes[mesSel.inicio.month - 1]} ${mesSel.inicio.year}';
        notaCreados = 'Semanas de lunes a domingo · ${mesSel.tickets} ticket(s) en el mes · Toca una barra para ver por día';
      } else {
        barras = porMes;
        etiquetas = [for (final b in porMes) _fmtMes(b.inicio)];
        alTocar = (i) => setState(() {
              _mesTendencia = porMes[i].inicio;
              _semanaTendencia = null;
            });
        if (hayFiltroFechas && dias > 92) {
          notaCreados = 'Rango mayor a 3 meses: se agrupa por mes de creación';
        }
        notaCreados = '$notaCreados · Toca una barra para ver por semana';
      }

      final grafico = _barChartFl(
        labels: etiquetas,
        values: [for (final b in barras) b.tickets.toDouble()],
        color: _tealLight,
        onTapBarra: alTocar,
      );

      // Ruta para volver: "Todos los meses › Octubre 2026 › Semana 12–18/10".
      Widget tramo(String texto, VoidCallback? alPulsar) => alPulsar == null
          ? Text(texto, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _navy))
          : InkWell(
              onTap: alPulsar,
              child: Text(texto,
                  style: const TextStyle(fontSize: 12, color: _teal, decoration: TextDecoration.underline)),
            );
      final separador = Text('  ›  ', style: TextStyle(fontSize: 12, color: Colors.grey.shade500));
      graficoCreados = mesSel == null
          ? grafico
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Volver',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.arrow_back, size: 18, color: _navy),
                      onPressed: () => setState(() {
                        if (semanaSel != null) {
                          _semanaTendencia = null;
                        } else {
                          _mesTendencia = null;
                        }
                      }),
                    ),
                    tramo(
                        'Todos los meses',
                        () => setState(() {
                              _mesTendencia = null;
                              _semanaTendencia = null;
                            })),
                    separador,
                    tramo('${nombresMes[mesSel.inicio.month - 1]} ${mesSel.inicio.year}',
                        semanaSel == null ? null : () => setState(() => _semanaTendencia = null)),
                    if (semanaSel != null) ...[separador, tramo('Semana ${fmtSemana(semanaSel)}', null)],
                  ],
                ),
                const SizedBox(height: 8),
                grafico,
              ],
            );
    }

    return _grid([
      _card(
        titulo: tituloCreados,
        nota: '$notaCreados · Incluye anulados',
        child: graficoCreados,
      ),
      _card(
        titulo: 'Estado actual de los tickets',
        nota: 'Etapa donde está cada ticket ahora mismo — en orden del flujo del proceso',
        child: _rankingBars(counts: conteoEstado, ordenFijo: _ordenEstadosPipeline, coloresPorEtiqueta: coloresEstado, maxLabelWidth: 150, ocultarCeros: false),
      ),
    ]);
  }

  // =========================================================================
  // 📈 DÍAS POR ETAPA Y LÍNEAS POR MES
  // =========================================================================

  /// Elige (o quita, con null) el ticket del gráfico "Días por etapa". Lo que
  /// está encima cambia de alto al filtrar: se corrige el scroll para que el
  /// gráfico no se mueva de donde se tocó.
  void _elegirTicket(String? ticketId, String? etapa) {
    double? posicion() {
      final caja = _claveDiasEtapa.currentContext?.findRenderObject();
      return caja is RenderBox && caja.hasSize ? caja.localToGlobal(Offset.zero).dy : null;
    }

    final antes = posicion();
    setState(() {
      _ticketSel = ticketId;
      _etapaSel = etapa;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final despues = posicion();
      if (!mounted || antes == null || despues == null || !_scrollController.hasClients) return;
      final p = _scrollController.position;
      _scrollController.jumpTo((p.pixels + despues - antes).clamp(p.minScrollExtent, p.maxScrollExtent));
    });
  }

  Widget _avisoTicketElegido(String ticketId) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InputChip(
        avatar: const Icon(Icons.filter_alt_outlined, size: 16, color: _navy),
        label: Text.rich(TextSpan(children: [
          const TextSpan(text: 'Mostrando solo el ticket '),
          TextSpan(text: ticketId, style: const TextStyle(fontWeight: FontWeight.w600)),
        ])),
        deleteButtonTooltipMessage: 'Quitar filtro',
        onDeleted: () => _elegirTicket(null, null),
        onPressed: () => _elegirTicket(null, null),
      ),
    );
  }

  // `base` = tickets de los filtros de arriba, sin el del punto elegido: así
  // el gráfico conserva los demás puntos para comparar.
  Widget _seccionDiasPorEtapa(DashboardDatos datos, List<ResumenTicketDash> base, String? ticketSel) {
    final clientes = {for (final r in base) r.id: r.clienteId};
    return KeyedSubtree(
      key: _claveDiasEtapa,
      child: _card(
        titulo: 'Días por etapa, ticket por ticket',
        nota: 'Cada punto es un ticket: mientras más arriba, más días pasó (o lleva) en esa etapa. Toca un punto para ver su recorrido y filtrar el dashboard por ese ticket. '
            'La escala de días se comprime hacia arriba para que quepan los casos extremos. No incluye anulados.',
        child: DiasPorEtapaWidget(
          etapas: AnalisisTiemposDashboardService.analizar(
              datos.puntosEtapa.where((p) => clientes.containsKey(p.ticketId))),
          clientes: clientes,
          ticketSel: ticketSel,
          etapaSel: _etapaSel,
          alTocar: (p) => ticketSel == p.ticketId && _etapaSel == p.etapa
              ? _elegirTicket(null, null)
              : _elegirTicket(p.ticketId, p.etapa),
          alQuitar: () => _elegirTicket(null, null),
        ),
      ),
    );
  }

  Widget _seccionLineasPorMes(List<ResumenTicketDash> data, DateTime ahora) {
    final ciclos = [
      for (final r in data)
        if (r.fechaAprobacionOV case final aprobacion?)
          CicloTicket(
            aprobacion: aprobacion,
            fin: r.fechaFin,
            entregado: r.fechaFin != null && r.estadoCodigo != EstadoTicket.anulado.name,
          ),
    ];
    final sinAprobacion = data
        .where((r) =>
            r.fechaAprobacionOV == null &&
            AnalisisTiemposDashboardService.estadosTrasAprobacion.any((e) => e.name == r.estadoCodigo))
        .length;
    final notaSinAprobacion = sinAprobacion == 0
        ? ''
        : ' No cuenta $sinAprobacion ${sinAprobacion == 1 ? 'ticket que avanzó' : 'tickets que avanzaron'} sin ese registro.';
    return _grid([
      _card(
        titulo: 'Días desde la orden de venta hasta la entrega, por mes',
        nota: 'Mediana de días desde que el cliente aprobó la orden de venta hasta que se le entregó el equipo, según el mes de entrega. Si la línea baja, se entrega más rápido. Un mes sin entregas queda en blanco.$notaSinAprobacion',
        child: LineaMensualWidget(
          meses: AnalisisTiemposDashboardService.diasParaEntregar(ciclos),
          color: _teal,
          detalle: (m) =>
              'Mediana: ${_fmtDuracionHoras(m.valor! * 24)}\n${m.tickets} ${m.tickets == 1 ? 'equipo entregado' : 'equipos entregados'}',
        ),
      ),
      _card(
        titulo: 'Aprobados por entregar al cierre de cada mes',
        nota: 'Con la orden de venta aprobada por el cliente y aún sin entregar al fin de ese mes. Si la línea sube, se está acumulando trabajo.$notaSinAprobacion',
        child: LineaMensualWidget(
          meses: AnalisisTiemposDashboardService.porEntregarAlCierre(ciclos, ahora),
          color: _coral,
          ultimoHastaHoy: true,
          detalle: (m) => '${m.tickets} por entregar',
        ),
      ),
    ]);
  }

  Widget _seccionEquipo(List<ResumenTicketDash> data) {
    // 🔒 El conteo "# de tickets por equipo" sí cuenta todos los tickets
    // (en curso, finalizados, anulados) — es un volumen, no un tiempo.
    final conteoEquipo = <String, int>{};
    for (final r in data) {
      conteoEquipo[r.equipo] = (conteoEquipo[r.equipo] ?? 0) + 1;
    }
    final labelsEquipo = conteoEquipo.keys.toList()..sort();
    final valoresEquipo = labelsEquipo.map((l) => conteoEquipo[l]!.toDouble()).toList();

    // ⏱️ El promedio de horas, en cambio, solo debe salir de tickets
    // FINALIZADOS: uno en curso todavía no tiene su tiempo total real (el
    // reloj sigue corriendo), y uno anulado se cortó a mitad de camino y
    // no representa cómo se comporta el proceso normalmente. Mezclarlos
    // distorsiona el promedio.
    final finalizados = data.where((r) => r.estadoBucket == 'Finalizado');
    final sumaHoras = <String, double>{};
    final conteoHorasEquipo = <String, int>{};
    for (final r in finalizados) {
      sumaHoras[r.equipo] = (sumaHoras[r.equipo] ?? 0) + r.horasTotales;
      conteoHorasEquipo[r.equipo] = (conteoHorasEquipo[r.equipo] ?? 0) + 1;
    }
    final valoresHoras = labelsEquipo.map((l) {
      final conteo = conteoHorasEquipo[l];
      if (conteo == null || conteo == 0) return 0.0;
      return sumaHoras[l]! / conteo;
    }).toList();

    return _grid([
      _card(
        titulo: '# de tickets por equipo',
        nota: 'Caracol, cosechadora, contador · Incluye anulados',
        child: _barChartFl(labels: labelsEquipo, values: valoresEquipo, color: _aqua),
      ),
      _card(
        titulo: 'Tiempo de atención promedio por equipo',
        nota: 'Tiempo transcurrido desde creación hasta el último registro, en días:horas:minutos (promedio por ticket, solo tickets finalizados)',
        child: _barChartFl(labels: labelsEquipo, values: valoresHoras, color: _sand, formateadorTooltip: _fmtDuracionHoras),
      ),
    ]);
  }

  // 🆕 Tiempo que se demoró cada PROCESO (etapa del flujo: Comercial,
  // Costos, Compras, Bodega, Proceso de Trabajo, etc.) en completar su
  // parte: el segmento entre dos pasos consecutivos del historial se
  // clasifica según a qué proceso pertenece la acción del paso de
  // llegada (ver _procesoDeAccion). Antes se agrupaba por el ROL de quien
  // hizo el paso (usuarioRol) — eso mezclaba, por ejemplo, todo lo que
  // hacía un SUPERVISOR sin importar en qué etapa del flujo estaba
  // actuando. Agrupar por proceso responde la pregunta de negocio real:
  // "¿en qué etapa del flujo se estanca más un ticket?".
  // 🔒 Solo se consideran segmentos de tickets FINALIZADOS (ver filtro en
  // el llamador): un ticket en curso todavía no tiene un tiempo cerrado
  // para ese paso, y uno anulado no representa el comportamiento normal
  // del proceso.
  // 🔧 Desglose por USUARIO dentro de cada proceso, para ver qué persona
  // está tomando más tiempo en promedio dentro de esa etapa.
  Widget _seccionDepartamentos(List<SegmentoTiempoDash> segmentos, int totalTickets) {
    // Cada segmento es el total de un (ticket, proceso, parte, persona): los
    // promedios se dividen entre TICKETS distintos del proceso.
    final sumaPorProceso = <String, double>{};
    final ticketsPorProceso = <String, Set<String>>{};
    // proceso -> parte -> suma de horas / tickets que tuvieron esa parte
    final sumaPorParte = <String, Map<String, double>>{};
    final ticketsPorParte = <String, Map<String, Set<String>>>{};
    // proceso -> usuario -> [suma de horas] y tickets distintos atendidos
    final horasPorUsuario = <String, Map<String, double>>{};
    final ticketsPorUsuario = <String, Map<String, Set<String>>>{};

    for (final s in segmentos) {
      final proceso = s.proceso;
      sumaPorProceso[proceso] = (sumaPorProceso[proceso] ?? 0) + s.horas;
      ticketsPorProceso.putIfAbsent(proceso, () => <String>{}).add(s.ticketId);

      final parte = s.subproceso;
      if (parte != null) {
        final p = sumaPorParte.putIfAbsent(proceso, () => {});
        p[parte] = (p[parte] ?? 0) + s.horas;
        ticketsPorParte.putIfAbsent(proceso, () => {}).putIfAbsent(parte, () => <String>{}).add(s.ticketId);
      }

      final usuario = s.usuarioNombre.trim().isEmpty ? 'Sin asignar' : s.usuarioNombre;
      final hu = horasPorUsuario.putIfAbsent(proceso, () => {});
      hu[usuario] = (hu[usuario] ?? 0) + s.horas;
      ticketsPorUsuario.putIfAbsent(proceso, () => {}).putIfAbsent(usuario, () => <String>{}).add(s.ticketId);
    }

    int tickets(String proceso) => ticketsPorProceso[proceso]!.length;
    double promedio(String proceso) => sumaPorProceso[proceso]! / tickets(proceso);
    bool desplegable(String proceso) => (sumaPorParte[proceso]?.isNotEmpty ?? false);
    // Partes en el orden definido por el servicio; las que no tuvieron
    // tiempo no se muestran.
    List<String> partes(String proceso) => (TiemposPorProcesoService.subprocesos[proceso] ?? const <String>[])
        .where((p) => (sumaPorParte[proceso]?[p] ?? 0) > 0)
        .toList();

    // Orden por flujo (no alfabético), según _ordenProcesosDash.
    final procesos = sumaPorProceso.keys.toList()
      ..sort((a, b) {
        final ia = _ordenProcesosDash.indexOf(a);
        final ib = _ordenProcesosDash.indexOf(b);
        final ra = ia == -1 ? _ordenProcesosDash.length : ia;
        final rb = ib == -1 ? _ordenProcesosDash.length : ib;
        return ra.compareTo(rb);
      });

    // Barras: los procesos desplegados muestran sus partes justo a la
    // derecha, en un tono más claro. Cada parte muestra su tiempo REAL:
    // promedio solo entre los tickets que pasaron por ella (por eso las
    // partes no tienen por qué sumar el total del proceso).
    final etiquetas = <String>[];
    final valores = <double>[];
    final colores = <Color>[];
    final procesoDeBarra = <String?>[]; // proceso a desplegar al hacer clic (null en las partes)
    for (final proceso in procesos) {
      final abierto = _procesosExpandidos.contains(proceso);
      final nombreBarra = desplegable(proceso) ? '$proceso ${abierto ? '▾' : '▸'}' : proceso;
      etiquetas.add('$nombreBarra\n${tickets(proceso)} de $totalTickets');
      valores.add(promedio(proceso));
      colores.add(_slate);
      procesoDeBarra.add(desplegable(proceso) ? proceso : null);
      if (abierto) {
        for (final parte in partes(proceso)) {
          final conParte = ticketsPorParte[proceso]![parte]!.length;
          etiquetas.add('↳ $parte\n$conParte ${conParte == 1 ? 'ticket' : 'tickets'}');
          valores.add(sumaPorParte[proceso]![parte]! / conParte);
          colores.add(_slate.withValues(alpha: 0.45));
          procesoDeBarra.add(proceso);
        }
      }
    }

    void alternar(String proceso) => setState(() {
          if (!_procesosExpandidos.remove(proceso)) _procesosExpandidos.add(proceso);
        });

    final ordenProcesos = [...procesos]..sort((a, b) => promedio(b).compareTo(promedio(a)));

    return _card(
      titulo: 'Tiempo promedio por proceso',
      nota: 'Tiempo promedio por ticket que cada etapa del flujo dedicó desde que recibió el trabajo hasta completarlo (las etapas en paralelo se miden por separado), desglosado por la persona que lo atendió (solo tickets finalizados). Cada barra indica "n de N": los tickets que pasaron por esa etapa de los N finalizados. Despacho existe desde el 07/10: los tickets anteriores no pasan por él. Clic en las barras con ▸ para ver sus partes: cada parte muestra su tiempo promedio entre los tickets que pasaron por ella.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _barChartFl(
            labels: etiquetas,
            values: valores,
            color: _slate,
            colores: colores,
            height: 260,
            mostrarDecimales: true,
            formateadorTooltip: _fmtDuracionHoras,
            etiquetasDosLineas: true,
            mostrarValoresEnBarras: true,
            onTapBarra: (i) {
              final proceso = procesoDeBarra[i];
              if (proceso != null) alternar(proceso);
            },
          ),
          if (ordenProcesos.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            ...ordenProcesos.map((proceso) {
              final hu = horasPorUsuario[proceso] ?? const <String, double>{};
              final tu = ticketsPorUsuario[proceso] ?? const <String, Set<String>>{};
              double promedioUsuario(String u) => (tu[u]?.isEmpty ?? true) ? 0 : hu[u]! / tu[u]!.length;
              final usuariosOrdenados = hu.keys.toList()..sort((a, b) => promedioUsuario(b).compareTo(promedioUsuario(a)));
              final abierto = _procesosExpandidos.contains(proceso);

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: desplegable(proceso) ? () => alternar(proceso) : null,
                      child: Row(
                        children: [
                          if (desplegable(proceso))
                            Icon(abierto ? Icons.expand_more : Icons.chevron_right, size: 16, color: _slate),
                          Expanded(
                            child: Text(
                              '$proceso (${tickets(proceso)} de $totalTickets tickets)',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            _fmtDuracionHoras(promedio(proceso)),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _slate),
                          ),
                        ],
                      ),
                    ),
                    // Partes del proceso (solo si está desplegado): tiempo
                    // promedio entre los tickets que pasaron por esa parte.
                    if (abierto)
                      ...partes(proceso).map((parte) {
                        final suma = sumaPorParte[proceso]![parte]!;
                        final conParte = ticketsPorParte[proceso]![parte]!.length;
                        return Padding(
                          padding: const EdgeInsets.only(left: 18, top: 3),
                          child: Row(
                            children: [
                              Text('↳ ', style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
                              Expanded(
                                child: Text(
                                  '$parte ($conParte ${conParte == 1 ? 'ticket' : 'tickets'})',
                                  style: const TextStyle(fontSize: 11.5, color: _navy),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(_fmtDuracionHoras(suma / conParte),
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: _slate)),
                            ],
                          ),
                        );
                      }),
                    // Desglose por persona (siempre visible).
                    ...usuariosOrdenados.map((usuario) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 14, top: 2),
                        child: Row(
                          children: [
                            Icon(Icons.person_outline, size: 12, color: Colors.grey.shade500),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(usuario, style: TextStyle(fontSize: 11, color: Colors.grey.shade700), maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                            Text(_fmtDuracionHoras(promedioUsuario(usuario)), style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  // (La clasificación de cada acción por proceso vive ahora en
  // TiemposPorProcesoService, que también mide el paralelismo.)

  // 🍩 Dona interactiva de TICKETS agrupados por un campo (marca, tipo de
  // requerimiento, lugar de atención, equipo...). Al pasar el mouse muestra:
  // cantidad y %, estado de esos tickets, desglose por equipo (si el filtro
  // Equipo está en "Todos" y no se agrupa por equipo) y clientes principales.
  // Más de 8 grupos: el resto se junta en "Otros".
  Widget _donaTickets(
    List<ResumenTicketDash> data,
    String Function(ResumenTicketDash r) agrupar, {
    List<Color>? colores,
    Map<String, Color>? colorPorGrupo,
    bool agrupaPorEquipo = false,
  }) {
    return _DonaInteractiva(
      textoTotal: 'tickets',
      porciones: _porcionesTickets(
        data,
        agrupar,
        colores: colores,
        colorPorGrupo: colorPorGrupo,
        agrupaPorEquipo: agrupaPorEquipo,
      ),
    );
  }

  // Porciones de _donaTickets. `agrupaPorEquipo` también oculta la línea
  // "Por equipo" en el pastel de un solo equipo (ahí sobra).
  List<_PorcionDona> _porcionesTickets(
    List<ResumenTicketDash> data,
    String Function(ResumenTicketDash r) agrupar, {
    List<Color>? colores,
    Map<String, Color>? colorPorGrupo,
    bool agrupaPorEquipo = false,
  }) {
    final grupos = <String, List<ResumenTicketDash>>{};
    for (final r in data) {
      final k = agrupar(r).trim().isEmpty ? 'Sin especificar' : agrupar(r).trim();
      grupos.putIfAbsent(k, () => []).add(r);
    }
    var claves = grupos.keys.toList()..sort((a, b) => grupos[b]!.length.compareTo(grupos[a]!.length));
    if (claves.length > 8) {
      final resto = claves.skip(7).expand((k) => grupos[k]!).toList();
      claves = [...claves.take(7), 'Otros'];
      grupos['Otros'] = resto;
    }
    final total = data.length;
    final paleta = colores ?? _seriesColors;
    final equiposSel = _filtro.valores(CategoriaFiltroDashboard.equipo);
    String pct(int v) => total == 0 ? '0' : (v / total * 100).toStringAsFixed(0);
    String top(Map<String, int> m, int n) =>
        (m.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(n).map((e) => '${e.key} ${e.value}').join(' · ');

    return [
        for (var i = 0; i < claves.length; i++)
          (() {
            final lista = grupos[claves[i]]!;
            final estados = <String, int>{};
            final equipos = <String, int>{};
            final clientes = <String, int>{};
            for (final r in lista) {
              final estado = r.estadoBucket == 'Finalizado' ? 'Finalizados' : (r.estadoBucket == 'Anulado' ? 'Anulados' : 'En proceso');
              estados[estado] = (estados[estado] ?? 0) + 1;
              equipos[r.equipo] = (equipos[r.equipo] ?? 0) + 1;
              if (r.clienteId.trim().isNotEmpty) clientes[r.clienteId.trim()] = (clientes[r.clienteId.trim()] ?? 0) + 1;
            }
            return _PorcionDona(
              clave: claves[i],
              etiqueta: claves[i],
              valor: lista.length,
              color: colorPorGrupo?[claves[i]] ?? paleta[i % paleta.length],
              detalle: [
                '${lista.length} ticket(s) · ${pct(lista.length)}% del total',
                'Estado: ${top(estados, 3)}',
                if (equiposSel.length != 1 && !agrupaPorEquipo) 'Por equipo: ${top(equipos, 4)}',
                if (clientes.isNotEmpty) 'Clientes principales: ${top(clientes, 3)}',
              ],
            );
          })(),
      ];
  }

  Widget _seccionDimensiones(List<ResumenTicketDash> data) {
    return _grid([
      _card(titulo: 'Tickets por marca', nota: 'Incluye anulados', child: _donaTickets(data, (r) => r.marca)),
      _card(
        titulo: 'Lugar de atención',
        nota: 'Incluye anulados',
        child: _donaTickets(data, (r) => r.lugarAtencion, colores: const [_teal, _coral, _slate, _sand]),
      ),
    ], columnasAncho: 3);
  }

  Widget _seccionClientesFallas(List<ResumenTicketDash> data) {
    final conteoCliente = <String, int>{};
    for (final r in data) {
      conteoCliente[r.clienteId] = (conteoCliente[r.clienteId] ?? 0) + 1;
    }
    // (Se quitó "Fallas reportadas más frecuentes": era texto libre del
    // cliente; el diagnóstico técnico está en "Diagnóstico de fallas".)
    return _grid([
      _card(titulo: 'Top clientes por # de tickets', nota: 'Incluye anulados', child: _rankingBars(counts: conteoCliente, color: _teal, topN: 10, maxLabelWidth: 150)),
    ]);
  }

  // 🔍 Diagnóstico técnico registrado en Proceso de Trabajo
  // (categoría → subcategoría → falla → razones). Se vincula con los filtros
  // globales (Equipo, fechas, etc.). Clic en una categoría la selecciona y
  // limita "Razones" y "Fallas más frecuentes" a esa categoría. Cuenta FALLAS
  // diagnosticadas (no tickets) y cada razón marcada suma 1. Sin anulados.
  // Fallas diagnosticadas de los tickets (sin anulados: no llegan a
  // Proceso de Trabajo), listas para el servicio de dominio.
  List<FallaParaParte> _fallasDiagnosticadas(List<ResumenTicketDash> data) => [
        for (final r in data)
          if (r.estadoBucket != 'Anulado')
            for (final d in r.diagnosticos)
              FallaParaParte(
                categoria: d.categoria,
                parte: d.subcategoria,
                falla: d.falla,
                razones: d.razones,
                ticketId: r.id,
                equipo: r.equipo,
              ),
      ];

  // Aviso en las secciones que siguen la categoría / parte elegidas en
  // "Diagnóstico de fallas" (Garantías y Detalle); la ✕ quita esa elección.
  Widget _avisoFiltroFalla(String etiqueta) {
    void quitar() => setState(() {
          _categoriaSel = null;
          _parteSel = null;
        });
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InputChip(
        avatar: const Icon(Icons.filter_alt_outlined, size: 16, color: _navy),
        label: Text.rich(TextSpan(children: [
          const TextSpan(text: 'Filtrado por falla: '),
          TextSpan(text: etiqueta, style: const TextStyle(fontWeight: FontWeight.w600)),
        ])),
        onDeleted: quitar,
        onPressed: quitar,
      ),
    );
  }

  Widget _seccionDiagnosticoFallas(List<ResumenTicketDash> data) {
    String clave(String t) => t.trim().toLowerCase();
    String pct(num parte, num total) => total == 0 ? '0' : (parte / total * 100).toStringAsFixed(0);
    String comunes(List<MapEntry<String, int>> top) => top.map((e) => '${e.key} (${e.value})').join(', ');

    final validos = data.where((r) => r.estadoBucket != 'Anulado').toList();
    final conDiagnostico = validos.where((r) => r.diagnosticos.isNotEmpty).toList();
    final fallas = _fallasDiagnosticadas(data);

    // Un pastel General (null) y uno por equipo en cada tarjeta. Con el
    // filtro "Equipo" de arriba, solo los equipos marcados (sin el General).
    final equiposSel = _filtro.valores(CategoriaFiltroDashboard.equipo);
    final equipos = FallasPorParteService.equiposDe(fallas);
    final List<String?> pasteles = equiposSel.isNotEmpty ? (equiposSel.toList()..sort()) : [null, ...equipos];

    // En el pastel General el detalle desglosa los tickets afectados por
    // equipo, ej. "5 (Cosechadora 3 · Caracol 2)"; en el de un equipo, solo el total.
    String ticketsAfectados(Map<String, Set<String>> porEquipo, String? equipo) {
      final total = porEquipo.values.expand((s) => s).toSet().length;
      if (equipo != null || equiposSel.length == 1) return '$total';
      final partes = porEquipo.entries.toList()..sort((a, b) => b.value.length.compareTo(a.value.length));
      return '$total (${partes.map((e) => '${e.key} ${e.value.length}').join(' · ')})';
    }

    // ---------------------------------------------------------------- Categorías
    // Nombres y colores salen del total general: cada categoría tiene el
    // mismo color en todos los pasteles.
    final categorias = FallasPorParteService.agruparCategorias(fallas);
    final etiquetaCat = {for (final c in categorias) c.clave: c.etiqueta};
    final colorCat = {
      for (var i = 0; i < categorias.length; i++) categorias[i].clave: _seriesColors[i % _seriesColors.length],
    };
    final totalFallas = categorias.fold<int>(0, (s, c) => s + c.valor);

    // La categoría elegida se ignora si ya no existe con los filtros actuales.
    final catSel = (_categoriaSel != null && etiquetaCat.containsKey(_categoriaSel)) ? _categoriaSel : null;

    List<_PorcionDona> porcionesCategoria(String? equipo) {
      final cats = FallasPorParteService.agruparCategorias(FallasPorParteService.filtrar(fallas, equipo: equipo));
      final total = cats.fold<int>(0, (s, c) => s + c.valor);
      return [
        for (final c in cats)
          _PorcionDona(
            clave: c.clave,
            etiqueta: c.etiqueta,
            valor: c.valor,
            color: colorCat[c.clave] ?? _slate,
            detalle: [
              '${c.valor} falla(s) · ${pct(c.valor, total)}% del total',
              'Tickets afectados: ${ticketsAfectados(c.ticketsPorEquipo, equipo)}',
              'Más comunes: ${comunes(c.masComunes())}',
            ],
          ),
      ];
    }

    // ---------------------------------------------------------------- Partes
    // Sin categoría elegida: todas las partes con el color de su categoría.
    // Con categoría: solo sus partes, cada una con su color (el mismo en
    // todos los pasteles, según el orden del total general).
    final partesGeneral = FallasPorParteService.agrupar(fallas, claveCategoria: catSel);
    final colorParte = {
      for (var i = 0; i < partesGeneral.length; i++)
        partesGeneral[i].clave: partesGeneral[i].esSinParte
            ? Colors.blueGrey.shade300
            : (catSel == null
                ? (colorCat[partesGeneral[i].claveCategoria] ?? _slate)
                : _seriesColors[i % _seriesColors.length]),
    };
    // La parte elegida se ignora si ya no existe con los filtros actuales.
    final parteSel = partesGeneral.where((p) => p.clave == _parteSel).firstOrNull;

    List<_PorcionDona> porcionesParte(String? equipo) {
      final partes = FallasPorParteService.agrupar(
        FallasPorParteService.filtrar(fallas, equipo: equipo),
        claveCategoria: catSel,
      );
      final total = partes.fold<int>(0, (s, p) => s + p.fallas);
      return [
        for (final p in partes)
          _PorcionDona(
            clave: p.clave,
            etiqueta: catSel == null ? '${p.parte} · ${p.categoria}' : p.parte,
            valor: p.fallas,
            color: colorParte[p.clave] ?? _slate,
            detalle: [
              '${p.fallas} falla(s) · ${pct(p.fallas, total)}% ${catSel == null ? 'del total' : 'de ${etiquetaCat[catSel]}'}',
              'Tickets afectados: ${ticketsAfectados(p.ticketsPorEquipo, equipo)}',
              'Más comunes: ${comunes(p.masComunes())}',
            ],
          ),
      ];
    }

    // ---------------------------------------------------------------- Razones
    // Color fijo por razón (mismo orden del catálogo) para que no cambie al
    // filtrar; las escritas a mano, uno fijo según su nombre; "Otras", gris.
    Color colorRazon(String et) {
      final i = razonesProblemaEstandar.indexOf(et);
      if (i >= 0) return _seriesColors[i % _seriesColors.length];
      if (et == FallasPorParteService.otrasRazones) return Colors.blueGrey.shade300;
      final h = et.codeUnits.fold<int>(0, (a, c) => (a * 31 + c) & 0x7fffffff);
      return _coloresRazonesLibres[h % _coloresRazonesLibres.length];
    }

    List<_PorcionDona> porcionesRazon(String? equipo) {
      final alcance = FallasPorParteService.filtrar(
        fallas,
        equipo: equipo,
        claveCategoria: catSel,
        claveParte: parteSel?.clave,
      ).where((f) => clave(f.categoria).isNotEmpty).toList();
      final razones = FallasPorParteService.agruparRazones(alcance);
      final totalMarcas = razones.fold<int>(0, (s, r) => s + r.valor);
      return [
        for (final r in razones)
          _PorcionDona(
            clave: r.clave,
            etiqueta: r.etiqueta,
            valor: r.valor,
            color: colorRazon(r.clave),
            detalle: [
              '${r.valor} marca(s) · ${pct(r.valor, totalMarcas)}% de las marcas',
              'Presente en ${r.fallas} de ${alcance.length} falla(s) (${pct(r.fallas, alcance.length)}%)',
              'Tickets afectados: ${ticketsAfectados(r.ticketsPorEquipo, equipo)}',
              if (catSel == null) 'Predomina en: ${comunes(r.masComunes())}',
            ],
          ),
      ];
    }

    final String? tituloAlcance =
        parteSel != null ? '${parteSel.categoria} › ${parteSel.parte}' : (catSel != null ? etiquetaCat[catSel] : null);

    // ---------------------------------------------------------------- Fallas más frecuentes
    // Un panel por equipo (General primero), como los pasteles; todas las
    // fallas de la categoría / parte elegidas, con 10 a la vista.
    final fallasAlcance = FallasPorParteService.filtrar(fallas, claveCategoria: catSel, claveParte: parteSel?.clave);
    final Widget listaFallas = LayoutBuilder(builder: (context, c) {
      final porFila = c.maxWidth >= 1100 ? 4 : (c.maxWidth >= 560 ? 2 : 1);
      final columnas = pasteles.length < porFila ? pasteles.length : porFila;
      final ancho = (c.maxWidth - 16.0 * (columnas - 1)) / columnas;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final equipo in pasteles)
            SizedBox(
              width: ancho,
              child: _PanelFallasFrecuentes(
                key: ValueKey('frecuentes|${equipo ?? 'general'}'),
                equipo: equipo ?? 'General',
                filas: FallasPorParteService.agruparFallas(FallasPorParteService.filtrar(fallasAlcance, equipo: equipo)),
                colorCategoria: (cat) => colorCat[clave(cat)] ?? _slate,
              ),
            ),
        ],
      );
    });

    final notaCategorias =
        '$totalFallas falla(s) en ${conDiagnostico.length} ticket(s) — ${conDiagnostico.length} de ${validos.length} tickets tienen diagnóstico. No incluye anulados (no llegan a Proceso de Trabajo). Un pastel por equipo. Clic en una categoría para filtrar.';

    void elegirCategoria(String k) => setState(() {
          _categoriaSel = _categoriaSel == k ? null : k;
          _parteSel = null;
        });
    void elegirParte(String k) => setState(() {
          if (_parteSel == k) {
            _parteSel = null;
            return;
          }
          _parteSel = k;
          // Elegir una parte también deja elegida su categoría.
          _categoriaSel = partesGeneral.firstWhere((p) => p.clave == k).claveCategoria;
        });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (catSel != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                InputChip(
                  avatar: CircleAvatar(backgroundColor: colorCat[catSel], radius: 6),
                  label: Text('Categoría: ${etiquetaCat[catSel]}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  onDeleted: () => setState(() {
                    _categoriaSel = null;
                    _parteSel = null;
                  }),
                  onPressed: () => setState(() {
                    _categoriaSel = null;
                    _parteSel = null;
                  }),
                ),
                if (parteSel != null)
                  InputChip(
                    avatar: Icon(Icons.account_tree_outlined, size: 16, color: colorCat[catSel]),
                    label: Text('Parte: ${parteSel.parte}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    onDeleted: () => setState(() => _parteSel = null),
                    onPressed: () => setState(() => _parteSel = null),
                  ),
              ],
            ),
          ),
        _card(
          titulo: 'Fallas por categoría',
          nota: notaCategorias,
          child: _pastelesPorEquipo(
            id: 'categoria',
            equipos: pasteles,
            porciones: porcionesCategoria,
            textoTotal: 'fallas',
            seleccionada: catSel,
            onSeleccionar: elegirCategoria,
          ),
        ),
        const SizedBox(height: 16),
        _card(
          titulo: catSel == null ? 'Fallas por parte' : 'Fallas por parte — ${etiquetaCat[catSel]}',
          nota: 'Parte del equipo donde ocurrió la falla (Categoría › Parte › Falla). "Sin parte": fallas guardadas antes sin parte. Clic en una parte para filtrar.',
          child: _pastelesPorEquipo(
            id: 'parte',
            equipos: pasteles,
            porciones: porcionesParte,
            textoTotal: 'fallas',
            textoFiltro: 'esa parte',
            seleccionada: parteSel?.clave,
            onSeleccionar: elegirParte,
          ),
        ),
        const SizedBox(height: 16),
        _card(
          titulo: tituloAlcance == null ? 'Razones de falla (causa raíz)' : 'Razones de falla — $tituloAlcance',
          nota: 'Porcentaje de veces que se marcó cada causa raíz (una falla puede tener varias)',
          child: _pastelesPorEquipo(
            id: 'razon',
            equipos: pasteles,
            porciones: porcionesRazon,
            textoTotal: 'marcas',
          ),
        ),
        const SizedBox(height: 16),
        _card(
          titulo: tituloAlcance == null ? 'Fallas más frecuentes' : 'Fallas más frecuentes — $tituloAlcance',
          nota: 'Todas las fallas por equipo, con la categoría › parte de la que deriva cada una (10 a la vista; '
              '"Ver más" para el resto) · % sobre las fallas del equipo',
          child: listaFallas,
        ),
      ],
    );
  }

  // Contenido de una tarjeta de "Diagnóstico de fallas": un pastel por
  // equipo (null = General), lado a lado (hasta 4 por fila). Cada pastel
  // funciona como los demás del dashboard; el clic filtra todos a la vez.
  Widget _pastelesPorEquipo({
    required String id,
    required List<String?> equipos,
    required List<_PorcionDona> Function(String? equipo) porciones,
    required String textoTotal,
    String textoFiltro = 'esa categoría',
    String? seleccionada,
    ValueChanged<String>? onSeleccionar,
  }) {
    return LayoutBuilder(builder: (context, c) {
      final porFila = c.maxWidth >= 1100 ? 4 : (c.maxWidth >= 560 ? 2 : 1);
      final columnas = equipos.length < porFila ? equipos.length : porFila;
      final ancho = (c.maxWidth - 16.0 * (columnas - 1)) / columnas;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final equipo in equipos)
            Builder(builder: (context) {
              final ps = porciones(equipo);
              final total = ps.fold<int>(0, (s, p) => s + p.valor);
              return SizedBox(
                width: ancho,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAF7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text((equipo ?? 'General').toUpperCase(),
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.bold, color: _navy, letterSpacing: 0.4)),
                          ),
                          Text('$total $textoTotal', style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
                        ],
                      ),
                      const Divider(height: 16),
                      _DonaInteractiva(
                        key: ValueKey('$id|${equipo ?? 'general'}'),
                        porciones: ps,
                        textoTotal: textoTotal,
                        textoFiltro: textoFiltro,
                        seleccionada: seleccionada,
                        onSeleccionar: onSeleccionar,
                        maxVisibles: 6,
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      );
    });
  }

  // `etiquetaFalla`: categoría / parte elegidas en "Diagnóstico de fallas"
  // (data ya viene filtrada a los tickets con esa falla).
  // ignore: unused_element -- se reutilizará en el dashboard de garantías.
  Widget _seccionGarantias(List<ResumenTicketDash> data, {String? etiquetaFalla}) {
    final garantias = data.where((r) => r.esReclamoGarantia).toList(growable: false);
    // Un pastel General (null) y uno por equipo, como en Diagnóstico de
    // fallas. Con el filtro "Equipo" de arriba, solo el de ese equipo.
    final otrosEquipos = garantias
        .map((r) => r.equipo)
        .where((e) => e.isNotEmpty && !FallasPorParteService.equiposBase.contains(e))
        .toSet()
        .toList()
      ..sort();
    final equiposGarantia = [...FallasPorParteService.equiposBase, ...otrosEquipos];
    final equiposSel = _filtro.valores(CategoriaFiltroDashboard.equipo);
    final List<String?> pasteles = equiposSel.isNotEmpty ? (equiposSel.toList()..sort()) : [null, ...equiposGarantia];
    int deEquipo(String e) => garantias.where((r) => r.equipo == e).length;

    var nota = etiquetaFalla == null
        ? '${garantias.length} de ${data.length} tickets (con los filtros actuales) son reclamos de garantía'
        : '${garantias.length} de ${data.length} tickets con falla en $etiquetaFalla son reclamos de garantía';
    nota += equiposSel.length != 1 && garantias.isNotEmpty
        ? ' (${equiposGarantia.map((e) => '$e ${deEquipo(e)}').join(' · ')}).'
        : '.';
    if (garantias.isNotEmpty && garantias.length < 5) {
      nota += ' Muestra pequeña — interpretar las proporciones con cautela.';
    }

    nota += ' Incluye anulados. Para ver clientes, equipos o marcas de las garantías, use el filtro Requerimiento = Reclamo de garantía.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Text(nota, style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
        ),
        _card(
          titulo: 'Dictamen de garantía',
          nota: 'Reclamos de garantía: «Aprobada» = garantía aprobada por ingeniería · «Rechazada» = auditoría «GARANTÍA RECHAZADA - PASA A FACTURACIÓN CLIENTE» · «Sin dictamen» = aún en revisión. Un pastel por equipo.',
          child: _pastelesPorEquipo(
            id: 'garantia',
            equipos: pasteles,
            textoTotal: 'tickets',
            porciones: (equipo) => _porcionesTickets(
              equipo == null ? garantias : garantias.where((r) => r.equipo == equipo).toList(),
              (r) => r.dictamenGarantia ?? 'Sin dictamen',
              colorPorGrupo: const {'Aprobada': _good, 'Rechazada': _bad, 'Sin dictamen': Color(0xFF9AA5B1)},
              agrupaPorEquipo: equipo != null,
            ),
          ),
        ),
      ],
    );
  }


  // =========================================================================
  // 📋 TABLA DE DETALLE — virtualizada con ListView.builder (no DataTable),
  // para que siga siendo fluida aunque haya miles de tickets: solo se
  // construyen las filas visibles en pantalla, no todas de una vez.
  // =========================================================================
  static const List<_ColumnaTabla> _columnasBase = [
    _ColumnaTabla('Ticket', 110, 'id'),
    _ColumnaTabla('Cliente', 130, 'clienteId'),
    _ColumnaTabla('Equipo', 100, 'equipo'),
    _ColumnaTabla('Marca', 100, 'marca'),
    _ColumnaTabla('Falla reportada', 220, 'fallaReportada'),
    _ColumnaTabla('Lugar', 90, 'lugarAtencion'),
    _ColumnaTabla('Sede', 90, 'sede'),
    _ColumnaTabla('Creación', 130, 'fecha_creacion'),
    _ColumnaTabla('Últ. actualización', 150, 'fecha_actualizacion'),
    _ColumnaTabla('Días', 70, 'dias_totales'),
    _ColumnaTabla('Pasos', 70, 'num_pasos'),
    _ColumnaTabla('Estado', 150, 'estado_bucket'),
  ];

  // 🆕 Columnas de documentos, una por ColumnaDocumentos y en su orden (qué
  // variable va en cada una lo decide DocumentosTicketService). Si hay datos
  // o no se decide en `_columnasPara` según los tickets filtrados en pantalla.
  static final List<_ColumnaTabla> _columnasDocDefinidas = [
    for (final c in ColumnaDocumentos.values)
      _ColumnaTabla(
        c.titulo,
        // Ancho según el largo del título (los links ocupan poco).
        (c.titulo.length * 7.5 + 40).clamp(90, 150).toDouble(),
        'doc_${c.name}',
        documentos: (r) => r.documentos[c] ?? const [],
      ),
  ];

  // ⚙️ "No pongas columnas por gusto, solo si tienen lo pones sino no": una
  // columna de documentos solo aparece si AL MENOS un ticket, dentro del
  // conjunto ya filtrado que se está mostrando, tiene algo ahí.
  List<_ColumnaTabla> _columnasPara(List<ResumenTicketDash> data) {
    final columnasDoc = _columnasDocDefinidas.where(
      (col) => data.any((r) => col.documentos!(r).isNotEmpty),
    );
    return [..._columnasBase, ...columnasDoc];
  }

  double _anchoTotal(List<_ColumnaTabla> columnas) => columnas.fold(0.0, (s, c) => s + c.ancho);

  Widget _headerCelda(_ColumnaTabla col) {
    final activo = _sortKey == col.clave;
    // 🆕 Las columnas de documentos no son ordenables (no tiene sentido
    // ordenar por lista de links), así que no reaccionan al tap.
    final ordenable = col.documentos == null;
    return InkWell(
      onTap: !ordenable
          ? null
          : () => setState(() {
                if (_sortKey == col.clave) {
                  _sortAsc = !_sortAsc;
                } else {
                  _sortKey = col.clave;
                  _sortAsc = true;
                }
              }),
      child: Container(
        width: col.ancho,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                col.etiqueta,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (activo) Icon(_sortAsc ? Icons.arrow_upward : Icons.arrow_downward, size: 13, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _celda(double ancho, {String texto = '', Widget? child}) {
    return SizedBox(
      width: ancho,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: child ?? Text(texto, style: const TextStyle(fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }

  // 🆕 Abre un link de documento. Si hay más de uno en el grupo, primero
  // deja elegir cuál (hoja inferior con nombres condensados); si hay uno
  // solo, lo abre directo con el navegador/app del sistema.
  Future<void> _abrirDocumento(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final abierto = await canLaunchUrl(uri) ? await launchUrl(uri, mode: LaunchMode.externalApplication) : false;
    if (!abierto && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el documento.'), backgroundColor: _bad),
      );
    }
  }

  void _elegirYAbrirDocumento(BuildContext context, String ticketId, List<String> urls) {
    if (urls.length == 1) {
      _abrirDocumento(context, urls.first);
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (contextHoja) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text('Documentos — $ticketId', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            for (var i = 0; i < urls.length; i++)
              ListTile(
                leading: const Icon(Icons.insert_drive_file_outlined, color: _teal),
                title: Text('Documento ${i + 1}', style: const TextStyle(fontSize: 13.5)),
                onTap: () {
                  Navigator.pop(contextHoja);
                  _abrirDocumento(context, urls[i]);
                },
              ),
          ],
        ),
      ),
    );
  }

  // 🆕 Celda-link condensada: "Ver (n)" cuando hay n documentos, o vacío si
  // no hay ninguno (la columna entera solo existe si algún ticket sí tiene
  // datos, pero fila por fila puede variar).
  Widget _celdaDocumentos(double ancho, String ticketId, List<String> urls) {
    if (urls.isEmpty) return _celda(ancho);
    final etiqueta = urls.length == 1 ? 'Ver' : 'Ver (${urls.length})';
    return _celda(
      ancho,
      child: InkWell(
        onTap: () => _elegirYAbrirDocumento(context, ticketId, urls),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.link, size: 13, color: _teal),
            const SizedBox(width: 3),
            Text(etiqueta, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _teal, decoration: TextDecoration.underline)),
          ],
        ),
      ),
    );
  }

  Widget _filaTabla(List<_ColumnaTabla> columnas, ResumenTicketDash r, int index) {
    // 🔧 key estable: así Flutter reconoce esta fila como "la misma" entre
    // reconstrucciones (nuevo snapshot de Firestore, cambio de filtros)
    // en vez de destruirla y recrearla — reduce el riesgo del crash de
    // selección de texto (ver nota en _tablaDetalle).
    return Container(
      key: ValueKey(r.id),
      color: index.isEven ? Colors.white : const Color(0xFFF7FAFA),
      child: Row(
        children: [
          _celda(columnas[0].ancho, child: Text(r.id, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5), overflow: TextOverflow.ellipsis)),
          _celda(columnas[1].ancho, texto: r.clienteId),
          _celda(columnas[2].ancho, texto: r.equipo),
          _celda(columnas[3].ancho, texto: r.marca),
          _celda(columnas[4].ancho, texto: r.fallaReportada),
          _celda(columnas[5].ancho, texto: r.lugarAtencion),
          _celda(columnas[6].ancho, texto: r.sede),
          _celda(columnas[7].ancho, texto: _fmtFechaHora(r.fechaCreacion)),
          _celda(columnas[8].ancho, texto: _fmtFechaHora(r.fechaActualizacion)),
          _celda(columnas[9].ancho, texto: r.diasTotales.toString()),
          _celda(columnas[10].ancho, texto: r.numPasos.toString()),
          _celda(columnas[11].ancho, child: _pillEstado(r.estadoNombre)),
          // 🆕 Columnas de documentos (solo las que se agregaron para este
          // conjunto de datos — ver _columnasPara).
          for (final col in columnas.skip(_columnasBase.length))
            _celdaDocumentos(col.ancho, r.id, col.documentos!(r)),
        ],
      ),
    );
  }

  Widget _tablaDetalle(List<ResumenTicketDash> data) {
    if (data.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('No hay tickets que coincidan con los filtros.', style: TextStyle(color: Colors.grey.shade500))),
      );
    }

    // 🆕 Columnas de documentos calculadas para ESTE conjunto de datos (con
    // los filtros actuales aplicados) — así una columna solo aparece si
    // hay algo que mostrar en ella.
    final columnas = _columnasPara(data);

    // 🔧 Selección de texto habilitada también aquí: cada fila lleva su
    // propia `key: ValueKey(r.id)` (ver _filaTabla) para que Flutter la
    // reutilice entre reconstrucciones (snapshot nuevo de Firestore,
    // cambio de filtros) en vez de destruirla y recrearla — eso reduce
    // mucho el riesgo del crash "RenderBox was not laid out" que puede
    // disparar el SelectionArea global (main.dart) cuando esta tabla, la
    // más pesada de la app, se reconstruye entera de golpe. No es una
    // garantía al 100% (es un bug del motor de Flutter Web), pero ataca
    // la causa real: widgets destruidos a mitad del escaneo de selección.
    // 🆕 Scrollbar SIEMPRE visible y arrastrable con el mouse (no solo con
    // gestos táctiles/trackpad): sin esto no había ninguna señal de que la
    // tabla tenía más columnas hacia la derecha en un escritorio normal.
    return Scrollbar(
      controller: _tablaScrollController,
      thumbVisibility: true,
      trackVisibility: true,
      child: SingleChildScrollView(
        controller: _tablaScrollController,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: _anchoTotal(columnas),
          child: Column(
            children: [
              Container(
                color: _navy,
                child: Row(children: columnas.map(_headerCelda).toList()),
              ),
              SizedBox(
                height: 480,
                // 🚀 itemExtent fijo: Flutter no necesita medir cada fila para
                // saber su tamaño/posición, lo que hace el scroll de listas
                // grandes notablemente más liviano.
                child: ListView.builder(
                  itemCount: data.length,
                  itemExtent: 46,
                  itemBuilder: (context, index) => _filaTabla(columnas, data[index], index),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // 📊 INDICADORES DE POSTVENTA (Excel, un reporte por equipo). No usa los
  // filtros del dashboard: calcula sobre todos los tickets cargados, en el
  // rango de días elegido. Admin y supervisor General / sin equipo ven los 3
  // botones; el supervisor de un equipo, solo el suyo; otros roles, ninguno.
  // =========================================================================
  static const List<String> _equiposIndicadores = ['Caracol', 'Contador', 'Cosechadora'];

  List<String> _equiposIndicadoresPermitidos() {
    final auth = context.read<AuthBloc>().state;
    if (auth is! Authenticated) return const [];
    final u = auth.usuario;
    if (u.rol == RolUsuario.admin) return _equiposIndicadores;
    if (u.rol != RolUsuario.supervisor) return const [];
    final propio = switch (u.segmento) {
      SegmentoOperativo.caracol => 'Caracol',
      SegmentoOperativo.contador => 'Contador',
      SegmentoOperativo.cosechadora => 'Cosechadora',
      _ => null,
    };
    return propio == null ? _equiposIndicadores : [propio];
  }

  Future<void> _generarIndicadores(String equipo) async {
    String dia(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    String clave(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final fechas = widget.tickets.map((t) => t.fechaCreacionTicket).whereType<DateTime>();
    final primeraFecha = fechas.isEmpty ? DateTime(ahora.year) : fechas.reduce((a, b) => a.isBefore(b) ? a : b);
    final minimo = DateTime(primeraFecha.year, primeraFecha.month, primeraFecha.day);
    var desde = DateTime(ahora.year, 1, 1);
    if (desde.isBefore(minimo)) desde = minimo;
    var hasta = hoy;

    final rango = await showDialog<(DateTime, DateTime)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final valido = !desde.isAfter(hasta);
          Widget selector(String etiqueta, DateTime valor, ValueChanged<DateTime> alCambiar) => Row(
                children: [
                  SizedBox(width: 60, child: Text(etiqueta)),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(dia(valor)),
                    onPressed: () async {
                      final elegido = await showDatePicker(
                        context: ctx,
                        initialDate: valor,
                        firstDate: minimo.isBefore(DateTime(2020)) ? minimo : DateTime(2020),
                        lastDate: hoy,
                      );
                      if (elegido != null) setDialog(() => alCambiar(elegido));
                    },
                  ),
                ],
              );
          return AlertDialog(
            title: Text('Indicadores de Postventa — $equipo'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Elija el rango de fechas (ambos días incluidos). Se genera un Excel con los 3 indicadores, '
                    'el desglose de fallas en pasteles y el detalle de tickets.'),
                const SizedBox(height: 16),
                selector('Desde:', desde, (v) => desde = v),
                const SizedBox(height: 8),
                selector('Hasta:', hasta, (v) => hasta = v),
                if (!valido)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('"Desde" no puede ser posterior a "Hasta".', style: TextStyle(color: _bad, fontSize: 12)),
                  ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ElevatedButton.icon(
                icon: const Icon(Icons.download),
                label: const Text('Generar Excel'),
                onPressed: valido ? () => Navigator.pop(ctx, (desde, hasta)) : null,
              ),
            ],
          );
        },
      ),
    );
    if (rango == null || !mounted) return;

    try {
      final datos = IndicadoresPostventaService.calcular(
        tickets: widget.tickets,
        desde: rango.$1,
        hasta: rango.$2,
        equipo: equipo,
      );
      final bytes = GeneradorExcelIndicadoresPostventa.generar(datos);
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'Indicadores_${equipo}_${clave(rango.$1)}_a_${clave(rango.$2)}.xlsx',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo generar el Excel de indicadores: $e'), backgroundColor: _bad),
      );
    }
  }

  // =========================================================================
  // 🚀 BUILD
  // =========================================================================
  @override
  Widget build(BuildContext context) {
    final filtro = context.watch<FiltroDashboardCubit>().state;
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F6),
      appBar: AppBar(
        title: const Text('Dashboard de Reparaciones Regulares', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        bottom: widget.selector,
        actions: [
          for (final equipo in _equiposIndicadoresPermitidos())
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                icon: const Icon(Icons.assessment_outlined),
                label: Text('Indicadores $equipo'),
                onPressed: () => _generarIndicadores(equipo),
              ),
            ),
        ],
      ),
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          if (state.status == DashboardStatus.error) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.warning_amber_rounded, size: 48, color: _bad),
                    const SizedBox(height: 12),
                    Text(state.mensaje, textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }

          final datos = state.datos;
          if (state.status != DashboardStatus.listo || datos == null) {
            return const Center(child: CircularProgressIndicator(color: _navy));
          }

          final base = _filtrar(datos.resumen, filtro);
          // Punto elegido en "Días por etapa" (si aún pasa los filtros).
          final ticketSel = base.any((r) => r.id == _ticketSel) ? _ticketSel : null;
          final filtrados = ticketSel == null ? base : base.where((r) => r.id == ticketSel).toList();
          final ordenados = _ordenar(filtrados);
          final segmentosFiltrados = ticketSel == null
              ? _segmentosDe(base, datos.segmentos, filtro)
              : datos.segmentos.where((s) => s.ticketId == ticketSel).toList();

          final auth = context.read<AuthBloc>().state;
          final verCostos = auth is Authenticated
              ? PermisosCostosService.puedeVerCostos(auth.usuario.rol)
              : false;

          final filasFiltradas =
              filtrados.map(_filaHH).whereType<FilaHorasHombre>().toList();
          final filasTodas =
              datos.resumen.map(_filaHH).whereType<FilaHorasHombre>().toList();
          final resumenHH = HorasHombreDashboardService.calcular(
            filtradas: filasFiltradas,
            todas: filasTodas,
          );

          // 🔒 "Tiempo promedio por proceso" solo debe salir de tickets
          // FINALIZADOS (ver nota en _seccionEquipo): un ticket en curso
          // no tiene un tiempo cerrado todavía, y uno anulado no
          // representa el comportamiento normal del proceso.
          final finalizadosDelFlujo = filtrados.where((r) => r.estadoBucket == 'Finalizado').toList();
          final idsFinalizados = finalizadosDelFlujo.map((r) => r.id).toSet();
          final segmentosFinalizados = segmentosFiltrados.where((s) => idsFinalizados.contains(s.ticketId)).toList();

          // 🧩 Categoría / parte elegidas en "Diagnóstico de fallas": también
          // filtran lo que está debajo (Garantías y Detalle de tickets) a los
          // tickets con al menos una falla de esa categoría / parte.
          final fallasFiltradas = _fallasDiagnosticadas(filtrados);
          final seleccionFalla = FallasPorParteService.seleccionVigente(
            fallasFiltradas,
            claveCategoria: _categoriaSel,
            claveParte: _parteSel,
          );
          final etiquetaFalla = seleccionFalla.etiqueta;
          final idsConFalla = seleccionFalla.claveCategoria == null
              ? null
              : FallasPorParteService.ticketsCon(
                  fallasFiltradas,
                  claveCategoria: seleccionFalla.claveCategoria!,
                  claveParte: seleccionFalla.claveParte,
                );
          final debajo = idsConFalla == null ? filtrados : filtrados.where((r) => idsConFalla.contains(r.id)).toList();
          final ordenadosDebajo =
              idsConFalla == null ? ordenados : ordenados.where((r) => idsConFalla.contains(r.id)).toList();

          return FiltrosFlotantesWidget(
            controller: _scrollController,
            claveOriginal: _claveFiltros,
            filtros: _buildFiltros(datos, filtrados.length, filtro),
            filtrosActivos: filtro.categoriasActivas +
                (_fechaDesde != null ? 1 : 0) +
                (_fechaHasta != null ? 1 : 0) +
                (_modDesde != null ? 1 : 0) +
                (_modHasta != null ? 1 : 0) +
                (_soloPosteriores ? 1 : 0) +
                (ticketSel != null ? 1 : 0),
            onLimpiar: _limpiarFiltros,
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _kpiRow(_construirKpis(filtrados, resumenHH: resumenHH, verCostos: verCostos)),
                  KeyedSubtree(
                    key: _claveFiltros,
                    child: _buildFiltros(datos, filtrados.length, filtro),
                  ),
                  if (ticketSel != null) _avisoTicketElegido(ticketSel),
                  _seccionTitulo('Volumen y tendencia'),
                  _seccionTendencia(filtrados),
                  const SizedBox(height: 16),
                  _seccionLineasPorMes(filtrados, datos.calculadoEn ?? DateTime.now()),
                  _seccionTitulo('Por equipo'),
                  _seccionEquipo(filtrados),
                  _seccionTitulo('Mano de obra'),
                  _card(
                    child: SeccionManoDeObraWidget(
                      resumen: resumenHH,
                      verCostos: verCostos,
                    ),
                  ),
                  _seccionTitulo('Tiempo por proceso'),
                  _seccionDiasPorEtapa(datos, base, ticketSel),
                  const SizedBox(height: 16),
                  _seccionDepartamentos(segmentosFinalizados, finalizadosDelFlujo.length),
                  _seccionTitulo('Otras dimensiones'),
                  _seccionDimensiones(filtrados),
                  _seccionTitulo('Clientes'),
                  _seccionClientesFallas(filtrados),
                  _seccionTitulo('Diagnóstico de fallas'),
                  _seccionDiagnosticoFallas(filtrados),
                  _seccionTitulo('Detalle de tickets'),
                  if (etiquetaFalla != null) _avisoFiltroFalla(etiquetaFalla),
                  _card(
                    nota: etiquetaFalla == null
                        ? 'Toca un encabezado para ordenar. Los filtros de arriba también aplican a esta tabla.'
                        : 'Toca un encabezado para ordenar. Los filtros de arriba y la falla elegida en Diagnóstico de fallas también aplican a esta tabla.',
                    child: _tablaDetalle(ordenadosDebajo),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      "Panel generado con los datos ya cargados de la colección 'tickets' · ${datos.resumen.length} tickets",
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 11.5),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ColumnaTabla {
  final String etiqueta;
  final double ancho;
  final String clave;
  // 🆕 Si no es null, esta es una columna de "documentos": en vez de leer
  // un campo plano, extrae la lista de URLs de la fila con este getter y
  // la tabla la pinta como link condensado en lugar de texto.
  final List<String> Function(ResumenTicketDash r)? documentos;
  const _ColumnaTabla(this.etiqueta, this.ancho, this.clave, {this.documentos});
}

// 🍩 Porción de un gráfico de dona interactivo: etiqueta, valor, color y
// las líneas de detalle que se muestran al pasar el mouse.
// Panel de "Fallas más frecuentes" de UN equipo (o General): ranking
// numerado, cada falla con su categoría › parte (de dónde deriva) y su
// barra debajo. Muestra 10; "Ver más" despliega el resto en el mismo panel.
class _PanelFallasFrecuentes extends StatefulWidget {
  final String equipo;
  final List<ResumenFalla> filas;
  final Color Function(String categoria) colorCategoria;

  const _PanelFallasFrecuentes({
    super.key,
    required this.equipo,
    required this.filas,
    required this.colorCategoria,
  });

  @override
  State<_PanelFallasFrecuentes> createState() => _PanelFallasFrecuentesState();
}

class _PanelFallasFrecuentesState extends State<_PanelFallasFrecuentes> {
  static const int _visibles = 10;
  bool _expandido = false;

  @override
  Widget build(BuildContext context) {
    final filas = widget.filas;
    final total = filas.fold<int>(0, (s, f) => s + f.veces);
    final maxN = filas.isEmpty ? 0 : filas.first.veces;
    final mostradas = _expandido ? filas : filas.take(_visibles).toList();
    final restantes = filas.length - _visibles;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAF7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.equipo.toUpperCase(),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _navy, letterSpacing: 0.4)),
              ),
              Text('$total falla(s)', style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
            ],
          ),
          const Divider(height: 16),
          if (filas.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(child: Text('Sin datos', style: TextStyle(color: Colors.grey.shade500, fontSize: 12))),
            ),
          for (var i = 0; i < mostradas.length; i++) _fila(i + 1, mostradas[i], total, maxN),
          if (restantes > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => _expandido = !_expandido),
                icon: Icon(_expandido ? Icons.expand_less : Icons.expand_more, size: 18),
                label: Text(_expandido ? 'Ver menos' : 'Ver más ($restantes)', style: const TextStyle(fontSize: 12)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _fila(int posicion, ResumenFalla f, int totalEquipo, int maxN) {
    final porcentaje = totalEquipo == 0 ? 0 : f.veces / totalEquipo * 100;
    final color = widget.colorCategoria(f.categoria);
    return Tooltip(
      message: '${f.categoria} › ${f.parte} › ${f.falla}\n'
          '${f.veces} falla(s) · ${porcentaje.toStringAsFixed(0)}% de las fallas de ${widget.equipo.toUpperCase()}',
      waitDuration: const Duration(milliseconds: 300),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              child: Text('$posicion', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade500)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(f.falla,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.black87)),
                      ),
                      const SizedBox(width: 8),
                      Text('${f.veces}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _navy)),
                      SizedBox(
                        width: 40,
                        child: Text('${porcentaje.toStringAsFixed(0)}%',
                            textAlign: TextAlign.right, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  // De dónde deriva: "● Categoría › Parte" (parte en negrita).
                  Row(
                    children: [
                      Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text.rich(
                          TextSpan(
                            style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
                            children: [
                              TextSpan(text: '${f.categoria} › '),
                              TextSpan(
                                text: f.parte,
                                style: f.esSinParte
                                    ? const TextStyle(fontStyle: FontStyle.italic)
                                    : const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: maxN == 0 ? 0 : f.veces / maxN,
                      minHeight: 6,
                      color: color,
                      backgroundColor: color.withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PorcionDona {
  final String clave;
  final String etiqueta;
  final int valor;
  final Color color;
  final List<String> detalle;
  const _PorcionDona({
    required this.clave,
    required this.etiqueta,
    required this.valor,
    required this.color,
    required this.detalle,
  });
}

// 🍩 Dona con leyenda en lista: al pasar el mouse (por la dona o la leyenda)
// la porción se resalta y se muestra su detalle; si hay `onSeleccionar`,
// el clic selecciona la porción. El estado del mouse vive aquí (no en la
// página) para no recalcular todo el dashboard en cada movimiento.
class _DonaInteractiva extends StatefulWidget {
  final List<_PorcionDona> porciones;
  final String textoTotal;
  final String? seleccionada;
  final ValueChanged<String>? onSeleccionar;
  // Qué filtra el clic, para el texto de ayuda ("Clic para filtrar por …").
  final String textoFiltro;
  // Si hay más porciones que esto, la leyenda muestra las primeras y agrupa
  // el resto en "Otras (n)", que al pulsarla se expande (null = todas).
  final int? maxVisibles;

  const _DonaInteractiva({
    super.key,
    required this.porciones,
    required this.textoTotal,
    this.seleccionada,
    this.onSeleccionar,
    this.textoFiltro = 'esa categoría',
    this.maxVisibles,
  });

  @override
  State<_DonaInteractiva> createState() => _DonaInteractivaState();
}

class _DonaInteractivaState extends State<_DonaInteractiva> {
  static const String _claveOtras = '__otras__';
  int? _hover;
  bool _expandido = false;

  // Clic en una porción: "Otras" expande la leyenda; el resto filtra.
  void _tocar(String clave) {
    if (clave == _claveOtras) {
      setState(() => _expandido = true);
    } else {
      widget.onSeleccionar?.call(clave);
    }
  }

  void _setHover(int? i) {
    if (_hover != i) setState(() => _hover = i);
  }

  @override
  Widget build(BuildContext context) {
    final todas = widget.porciones;
    if (todas.isEmpty) {
      return SizedBox(height: 160, child: Center(child: Text('Sin datos', style: TextStyle(color: Colors.grey.shade500))));
    }
    // "Otras" solo si agrupa al menos 2 (no tiene sentido "Otras (1)").
    final maxVis = widget.maxVisibles;
    final puedeContraer = maxVis != null && todas.length > maxVis + 1;
    final ocultas = puedeContraer && !_expandido ? todas.sublist(maxVis) : const <_PorcionDona>[];
    final ps = ocultas.isEmpty
        ? todas
        : [
            ...todas.take(maxVis!),
            _PorcionDona(
              clave: _claveOtras,
              etiqueta: 'Otras (${ocultas.length})',
              valor: ocultas.fold<int>(0, (s, p) => s + p.valor),
              color: Colors.grey.shade400,
              detalle: [
                for (final o in ocultas.take(8)) '${o.etiqueta}: ${o.valor}',
                if (ocultas.length > 8) '… y ${ocultas.length - 8} más',
                'Clic para ver todas',
              ],
            ),
          ];
    final total = ps.fold<int>(0, (s, p) => s + p.valor);
    final maxValor = ps.map((p) => p.valor).reduce((a, b) => a > b ? a : b);
    var selIdx = widget.seleccionada == null ? -1 : ps.indexWhere((p) => p.clave == widget.seleccionada);
    // Elegida pero escondida dentro de "Otras": se resalta "Otras".
    if (selIdx < 0 && ocultas.any((p) => p.clave == widget.seleccionada)) selIdx = ps.length - 1;
    final hover = (_hover != null && _hover! < ps.length) ? _hover : null;
    final foco = hover ?? (selIdx >= 0 ? selIdx : null);
    String pct(int v) => total == 0 ? '0' : (v / total * 100).toStringAsFixed(0);

    final dona = SizedBox(
      width: 210,
      height: 210,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 58,
              pieTouchData: PieTouchData(
                touchCallback: (event, respuesta) {
                  final idx = respuesta?.touchedSection?.touchedSectionIndex;
                  final valido = idx != null && idx >= 0 && idx < ps.length;
                  if (event is FlTapUpEvent && valido) _tocar(ps[idx].clave);
                  if (!event.isInterestedForInteractions || !valido) {
                    _setHover(null);
                    return;
                  }
                  _setHover(idx);
                },
              ),
              sections: [
                for (var i = 0; i < ps.length; i++)
                  PieChartSectionData(
                    value: ps[i].valor.toDouble(),
                    color: (selIdx >= 0 && selIdx != i) ? ps[i].color.withValues(alpha: 0.30) : ps[i].color,
                    radius: i == foco ? 44 : 36,
                    title: total > 0 && ps[i].valor / total >= 0.07 ? '${pct(ps[i].valor)}%' : '',
                    titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
              ],
            ),
          ),
          IgnorePointer(
            child: SizedBox(
              width: 104,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: foco == null
                    ? [
                        Text('$total', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _navy)),
                        Text(widget.textoTotal, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                      ]
                    : [
                        Text('${pct(ps[foco].valor)}%',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: ps[foco].color)),
                        Text(ps[foco].etiqueta,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: _navy)),
                        Text('${ps[foco].valor} ${widget.textoTotal}', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                      ],
              ),
            ),
          ),
        ],
      ),
    );

    final leyenda = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < ps.length; i++)
          MouseRegion(
            onEnter: (_) => _setHover(i),
            onExit: (_) => _setHover(null),
            cursor: (widget.onSeleccionar != null || ps[i].clave == _claveOtras)
                ? SystemMouseCursors.click
                : MouseCursor.defer,
            child: GestureDetector(
              onTap: (widget.onSeleccionar == null && ps[i].clave != _claveOtras) ? null : () => _tocar(ps[i].clave),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: i == foco ? ps[i].color.withValues(alpha: 0.10) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: selIdx == i ? ps[i].color : Colors.transparent),
                ),
                child: Row(
                  children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: ps[i].color, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ps[i].etiqueta,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87)),
                          const SizedBox(height: 3),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: maxValor == 0 ? 0 : ps[i].valor / maxValor,
                              minHeight: 5,
                              color: ps[i].color,
                              backgroundColor: ps[i].color.withValues(alpha: 0.12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (ps[i].clave == _claveOtras) Icon(Icons.expand_more, size: 18, color: Colors.grey.shade600),
                    const SizedBox(width: 10),
                    Text('${ps[i].valor}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _navy)),
                    SizedBox(
                      width: 40,
                      child: Text('${pct(ps[i].valor)}%',
                          textAlign: TextAlign.right, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (puedeContraer && _expandido)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _expandido = false),
              icon: const Icon(Icons.expand_less, size: 18),
              label: const Text('Ver menos', style: TextStyle(fontSize: 12)),
            ),
          ),
      ],
    );

    final panelDetalle = Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: foco == null ? Colors.grey.shade50 : ps[foco].color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: foco == null ? Colors.grey.shade200 : ps[foco].color.withValues(alpha: 0.35)),
      ),
      child: foco == null
          ? Text(
              widget.onSeleccionar != null
                  ? 'Pase el mouse por el gráfico o la lista para ver el detalle. Clic para filtrar por ${widget.textoFiltro}.'
                  : 'Pase el mouse por el gráfico o la lista para ver el detalle.',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ps[foco].etiqueta, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: ps[foco].color)),
                const SizedBox(height: 4),
                for (final linea in ps[foco].detalle)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(linea, style: const TextStyle(fontSize: 11.5, color: Colors.black87)),
                  ),
              ],
            ),
    );

    return LayoutBuilder(builder: (context, c) {
      final derecha = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [leyenda, panelDetalle]);
      if (c.maxWidth >= 600) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [dona, const SizedBox(width: 16), Expanded(child: derecha)],
        );
      }
      return Column(children: [Center(child: dona), const SizedBox(height: 12), derecha]);
    });
  }
}
