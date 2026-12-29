// lib/features/reportes/presentation/bloc/reporte_semanal_cubit.dart
import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/enum/marca_equipo.dart';
import '../../../../core/enum/segmento_operativo.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../../../core/errors/failures.dart';
import '../../../tickets/domain/entities/cliente_entity.dart';
import '../../../tickets/domain/entities/ticket_entity.dart';
import '../../../tickets/domain/usecases/obtener_clientes_usecase.dart';
import '../../../tickets/domain/usecases/obtener_tickets_usecase.dart';
import '../../domain/entities/facturacion_ticket_entity.dart';
import '../../domain/entities/filtro_tabla_entity.dart';
import '../../domain/entities/reporte_semanal_entity.dart';
import '../../domain/services/columnas_reporte_service.dart';
import '../../domain/services/filtro_tabla_service.dart';
import '../../domain/services/reporte_semanal_service.dart';
import '../../domain/usecases/obtener_facturacion_usecase.dart';
import 'reporte_semanal_state.dart';

class ReporteSemanalCubit extends Cubit<ReporteSemanalState> {
  final ObtenerTicketsUseCase obtenerTickets;
  final ObtenerClientesUseCase obtenerClientes;
  final ObtenerFacturacionUseCase obtenerFacturacion;

  List<TicketEntity> _tickets = [];
  Map<String, String> _clientes = {};
  Map<String, FacturacionTicketEntity> _facturacion = {};
  late FiltroReporte _filtro;
  late DateTime _hoy;
  EstadoFiltrosTabla _filtrosDetalle = EstadoFiltrosTabla.vacio;
  EstadoFiltrosTabla _filtrosPendientes = EstadoFiltrosTabla.vacio;

  ReporteSemanalCubit({
    required this.obtenerTickets,
    required this.obtenerClientes,
    required this.obtenerFacturacion,
  }) : super(const ReporteSemanalCargando());

  // [ticketsPrecargados]: si la pantalla que abre este reporte ya tiene los
  // tickets en memoria (p. ej. el TicketBloc, ya usado por el Dashboard y el
  // historial), se reutilizan y se evita una segunda lectura completa de la
  // colección 'tickets' en Firestore, que es la más pesada de las dos que
  // hace esta pantalla. Si no se pasa nada, o viene vacía, se lee igual.
  Future<void> iniciar(DateTime hoy, {List<TicketEntity>? ticketsPrecargados}) async {
    _hoy = hoy;
    if (!isClosed) {
      emit(const ReporteSemanalCargando());
    }

    final usarCache = ticketsPrecargados != null && ticketsPrecargados.isNotEmpty;

    final results = await Future.wait([
      if (!usarCache) obtenerTickets(SegmentoOperativo.ninguno),
      obtenerClientes(),
      obtenerFacturacion(),
    ]);

    if (isClosed) return;

    Either<Failure, List<TicketEntity>> ticketsRes = Right(ticketsPrecargados ?? const []);
    final Either<Failure, List<ClienteEntity>> clientesRes;
    final Either<Failure, List<FacturacionTicketEntity>> facturacionRes;
    if (usarCache) {
      clientesRes = results[0] as Either<Failure, List<ClienteEntity>>;
      facturacionRes = results[1] as Either<Failure, List<FacturacionTicketEntity>>;
    } else {
      ticketsRes = results[0] as Either<Failure, List<TicketEntity>>;
      clientesRes = results[1] as Either<Failure, List<ClienteEntity>>;
      facturacionRes = results[2] as Either<Failure, List<FacturacionTicketEntity>>;
    }

    Failure? falla;
    ticketsRes.fold((f) => falla ??= f, (t) => _tickets = t);
    clientesRes.fold(
      (f) => falla ??= f,
      (c) => _clientes = {
        for (final item in c)
          item.id: item.direccion.isNotEmpty
              ? item.direccion
              : (item.camaronera.isNotEmpty ? item.camaronera : item.nombreContacto),
      },
    );
    facturacionRes.fold(
      (f) => falla ??= f,
      (fac) => _facturacion = {for (final f in fac) f.ticketId: f},
    );

    if (falla != null) {
      if (!isClosed) {
        emit(ReporteSemanalError('No se pudo cargar el reporte: ${falla!.message}'));
      }
      return;
    }

    final (desde, hasta) = ReporteSemanalService.semanaAnterior(hoy);
    _filtro = FiltroReporte(desde: desde, hasta: hasta);
    _recalcular();
  }

  void cambiarFechas(DateTime desde, DateTime hasta) {
    if (desde.isAfter(hasta)) return;
    _filtro = _filtro.copyWith(desde: desde, hasta: hasta);
    _recalcular();
  }

  void cambiarEquipos(Set<TipoEquipo> equipos) {
    _filtro = _filtro.copyWith(equipos: equipos);
    _recalcular();
  }

  void cambiarTipos(Set<TipoRequerimiento> tipos) {
    _filtro = _filtro.copyWith(tiposRequerimiento: tipos);
    _recalcular();
  }

  void cambiarSedes(Set<Sede> sedes) {
    _filtro = _filtro.copyWith(sedes: sedes);
    _recalcular();
  }

  void cambiarMarcas(Set<MarcaEquipo> marcas) {
    _filtro = _filtro.copyWith(marcas: marcas);
    _recalcular();
  }

  void tocarPastel(TipoEquipo? equipo, EstadoFacturacion estado) {
    if (_filtro.filtroPastel != null &&
        _filtro.filtroPastel!.$1 == equipo &&
        _filtro.filtroPastel!.$2 == estado) {
      _filtro = _filtro.copyWith(filtroPastel: () => null);
    } else {
      _filtro = _filtro.copyWith(filtroPastel: () => (equipo, estado));
    }
    _recalcular();
  }

  void quitarFiltroPastel() {
    _filtro = _filtro.copyWith(filtroPastel: () => null);
    _recalcular();
  }

  String nombreCliente(String id) => _clientes[id] ?? id;

  List<ColumnaTabla<FilaReporteSemanal>> get columnasDetalle =>
      ColumnasReporteService.detalle(nombreCliente);

  List<ColumnaTabla<PendienteFacturar>> get columnasPendientes =>
      ColumnasReporteService.pendientes(nombreCliente);

  void filtrarColumna(TablaReporte t, String columnaId, FiltroColumna? f) {
    if (t == TablaReporte.detalle) {
      _filtrosDetalle = _filtrosDetalle.conFiltro(columnaId, f);
    } else {
      _filtrosPendientes = _filtrosPendientes.conFiltro(columnaId, f);
    }
    _recalcular();
  }

  void ordenarColumna(TablaReporte t, String columnaId, SentidoOrden? s) {
    final orden = s != null ? OrdenColumna(columnaId, s) : null;
    if (t == TablaReporte.detalle) {
      _filtrosDetalle = _filtrosDetalle.conOrden(orden);
    } else {
      _filtrosPendientes = _filtrosPendientes.conOrden(orden);
    }
    _recalcular();
  }

  void quitarFiltrosTabla(TablaReporte t) {
    if (t == TablaReporte.detalle) {
      _filtrosDetalle = EstadoFiltrosTabla.vacio;
    } else {
      _filtrosPendientes = EstadoFiltrosTabla.vacio;
    }
    _recalcular();
  }

  void _recalcular() {
    if (isClosed) return;
    final resultado = ReporteSemanalService.calcular(
      tickets: _tickets,
      facturacion: _facturacion,
      filtro: _filtro,
      hoy: _hoy,
    );
    final detalleVisible = FiltroTablaService.aplicar(
      resultado.detalle,
      columnasDetalle,
      _filtrosDetalle,
    );
    final pendientesVisibles = FiltroTablaService.aplicar(
      resultado.pendientes,
      columnasPendientes,
      _filtrosPendientes,
    );
    final totalPendientesVisible = pendientesVisibles.fold<double>(
      0.0,
      (suma, p) => suma + (p.ovSubtotal ?? 0.0),
    );
    emit(ReporteSemanalListo(
      resultado: resultado,
      filtro: _filtro,
      filtrosDetalle: _filtrosDetalle,
      filtrosPendientes: _filtrosPendientes,
      detalleVisible: detalleVisible,
      pendientesVisibles: pendientesVisibles,
      totalPendientesVisible: totalPendientesVisible,
    ));
  }
}
