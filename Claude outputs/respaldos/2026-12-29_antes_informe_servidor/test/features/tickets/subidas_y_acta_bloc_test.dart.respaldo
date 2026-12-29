// test/features/tickets/subidas_y_acta_bloc_test.dart
//
// Crear y recibir: subidas de 3 en 3, foto que falla, reintento sin duplicar el
// requerimiento y acta generada por la app o pedida al servidor.
import 'dart:typed_data';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/ticket_model.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/ActualizarTicketUseCase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/SubirOrdenVentaUseCase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cerrar_entrega_venta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/confirmar_aceptacion_cliente_venta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/crear_ticket_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/escuchar_tickets_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/finalizar_evaluacion_venta_repuesto_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/generar_acta_pdf_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/guardar_repuestos_venta_comercial_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/notificar_y_generar_acta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_clientes_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_tickets_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/registrar_codigos_creados_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/registrar_cotizacion_compras_venta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/sincronizar_reserva_stock_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/solicitar_acta_servidor_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_acta_pdf_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_check_liberacion_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_documento_comercial_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_documento_evaluacion_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_evidencia_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_orden_compra_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_bloc.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_event.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_state.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

class _ObtenerClientesUseCase extends Fake implements ObtenerClientesUseCase {}
class _NotificarYGenerarActaUseCase extends Fake implements NotificarYGenerarActaUseCase {}
class _SubirDocumentoEvaluacionUseCase extends Fake implements SubirDocumentoEvaluacionUseCase {}
class _SubirDocumentoComercialUseCase extends Fake implements SubirDocumentoComercialUseCase {}
class _SubirOrdenVentaUseCase extends Fake implements SubirOrdenVentaUseCase {}
class _SubirOrdenCompraUseCase extends Fake implements SubirOrdenCompraUseCase {}
class _FinalizarEvaluacionVentaRepuestoUseCase extends Fake implements FinalizarEvaluacionVentaRepuestoUseCase {}
class _RegistrarCotizacionComprasVentaUseCase extends Fake implements RegistrarCotizacionComprasVentaUseCase {}
class _GuardarRepuestosVentaComercialUseCase extends Fake implements GuardarRepuestosVentaComercialUseCase {}
class _ConfirmarAceptacionClienteVentaUseCase extends Fake implements ConfirmarAceptacionClienteVentaUseCase {}
class _RegistrarCodigosCreadosUseCase extends Fake implements RegistrarCodigosCreadosUseCase {}
class _CerrarEntregaVentaUseCase extends Fake implements CerrarEntregaVentaUseCase {}
class _SubirCheckLiberacionUseCase extends Fake implements SubirCheckLiberacionUseCase {}
class _SincronizarReservaStockUseCase extends Fake implements SincronizarReservaStockUseCase {}

/// Firestore y Storage de mentira.
class _Repo extends Fake implements ITicketRepository {
  final Map<String, TicketEntity> base = {};
  final subidas = <String>[];
  final guardados = <TicketEntity>[];
  int actasGeneradas = 0, actasSubidas = 0;
  String? fotoQueFalla;
  bool fallaGuardar = false;
  Map<String, dynamic>? campos;

  @override
  Future<Either<Failure, TicketEntity>> crearTicket(TicketEntity t) async {
    final id = 'REQ-${base.length + 1}';
    return Right(base[id] = t.copyWith(id: id));
  }

  @override
  Future<Either<Failure, TicketEntity>> obtenerTicketPorId(String id) async => Right(base[id]!);

  @override
  Future<Either<Failure, String>> subirEvidencia(XFile f, String ticketId) async {
    await Future<void>.delayed(const Duration(milliseconds: 1));
    if (f.name == fotoQueFalla) return const Left(NetworkFailure('sin red'));
    subidas.add(f.name);
    return Right('https://fotos/$ticketId/${f.name}');
  }

  @override
  Future<Either<Failure, Uint8List>> generarActaPdf({
    required TicketEntity ticket,
    required String tipoRequerimiento,
    required String descripcion,
    required List<XFile> evidencias,
  }) async {
    actasGeneradas++;
    return Right(Uint8List.fromList([1, 2, 3]));
  }

  @override
  Future<Either<Failure, String>> subirActaPdfStorage(String ticketId, Uint8List pdfBytes) async {
    actasSubidas++;
    return const Right('https://acta-app');
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarTicket(TicketEntity t) async {
    if (fallaGuardar) return const Left(NetworkFailure('sin red'));
    guardados.add(t);
    return Right(base[t.id] = t);
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarCampos(String ticketId, Map<String, dynamic> c) async {
    campos = c;
    return Right(base[ticketId]!);
  }
}

TicketBloc _bloc(_Repo repo, {bool actaEnServidor = false}) => TicketBloc(
      obtenerClientes: _ObtenerClientesUseCase(),
      crearTicket: CrearTicketUseCase(repo),
      notificarYGenerarActa: _NotificarYGenerarActaUseCase(),
      obtenerTickets: ObtenerTicketsUseCase(repo),
      escucharTickets: EscucharTicketsUseCase(repo),
      actualizarTicket: ActualizarTicketUseCase(repo),
      subirEvidenciaUseCase: SubirEvidenciaUseCase(repo),
      subirActaPdfUseCase: SubirActaPdfUseCase(repo),
      generarActaPdfUseCase: GenerarActaPdfUseCase(repo),
      notificarYGenerarActaUseCase: _NotificarYGenerarActaUseCase(),
      subirDocumentoEvaluacionUseCase: _SubirDocumentoEvaluacionUseCase(),
      subirDocumentoComercialUseCase: _SubirDocumentoComercialUseCase(),
      subirOrdenVentaUseCase: _SubirOrdenVentaUseCase(),
      subirOrdenCompraUseCase: _SubirOrdenCompraUseCase(),
      finalizarEvaluacionVentaRepuesto: _FinalizarEvaluacionVentaRepuestoUseCase(),
      registrarCotizacionComprasVenta: _RegistrarCotizacionComprasVentaUseCase(),
      guardarRepuestosVentaComercial: _GuardarRepuestosVentaComercialUseCase(),
      confirmarAceptacionClienteVenta: _ConfirmarAceptacionClienteVentaUseCase(),
      registrarCodigosCreados: _RegistrarCodigosCreadosUseCase(),
      cerrarEntregaVenta: _CerrarEntregaVentaUseCase(),
      subirCheckLiberacion: _SubirCheckLiberacionUseCase(),
      sincronizarReservaStock: _SincronizarReservaStockUseCase(),
      ticketRepository: repo,
      actaEnServidor: actaEnServidor,
      esperasSubida: const [Duration(milliseconds: 1)],
    );

XFile _foto(String nombre) => XFile.fromData(Uint8List(1), name: nombre, path: nombre);

CrearTicketEvent _crear({bool completo = true, Sede sede = Sede.DURAN, LugarAtencion lugar = LugarAtencion.taller, String falla = 'x'}) =>
    CrearTicketEvent(
      sede: sede,
      clienteId: 'c1',
      campamento: 'x',
      nombreContacto: 'x',
      telefonoContacto: '1',
      emailContacto: 'x@x.com',
      equipo: TipoEquipo.Caracol,
      fallaReportada: falla,
      nombreUsuario: 'Ana',
      rolUsuario: 'maestro',
      evidencias: [for (var i = 1; i <= 5; i++) _foto('f$i.jpg')],
      evidenciasGarantia: [_foto('g1.jpg'), _foto('g2.jpg')],
      tipoRequerimiento: TipoRequerimiento.reparacion,
      lugarAtencion: lugar,
      esRegistroCompleto: completo,
    );

Future<TicketState> _enviar(TicketBloc bloc, TicketEvent evento, {List<String>? mensajes}) async {
  final fin = bloc.stream.firstWhere((s) {
    if (s.status == TicketStatus.loading) mensajes?.add(s.message);
    return s.status == TicketStatus.error || s.status == TicketStatus.operationSuccess;
  });
  bloc.add(evento);
  return fin;
}

String _url(String id, String f) => 'https://fotos/$id/$f';

void main() {
  test('Crear con el interruptor apagado: como siempre, la app genera y sube el acta', () async {
    final repo = _Repo();
    final mensajes = <String>[];
    final s = await _enviar(_bloc(repo), _crear(), mensajes: mensajes);
    expect(s.status, TicketStatus.operationSuccess);
    expect([repo.actasGeneradas, repo.actasSubidas], [1, 1]);
    expect(s.pdfBytes, isNotNull);
    final t = repo.base['REQ-1']!;
    expect(t.pdfActaUrl, 'https://acta-app');
    expect(t.solicitudActa, isNull);
    expect(t.fotosUrls, [for (var i = 1; i <= 5; i++) _url('REQ-1', 'f$i.jpg')]);
    expect(t.urlsEvidenciasGarantia, [_url('REQ-1', 'g1.jpg'), _url('REQ-1', 'g2.jpg')]);
    expect(mensajes, contains('Subiendo evidencias de REQ-1: 3 de 7...'));
  });

  test('Crear con el interruptor encendido: no arma ni sube el PDF, deja el pedido', () async {
    final repo = _Repo();
    final s = await _enviar(_bloc(repo, actaEnServidor: true), _crear());
    expect(s.status, TicketStatus.operationSuccess);
    expect([repo.actasGeneradas, repo.actasSubidas], [0, 0]);
    expect(s.pdfBytes ?? const [], isEmpty);
    final t = repo.base['REQ-1']!;
    expect(t.estadoActual, EstadoTicket.recepcionFisica);
    expect(t.actaEnProceso, isTrue);
    expect(t.solicitudActa!.fotosUrls, t.fotosUrls);
    expect(s.currentTicket, t);
  });

  test('Encendido, en campo o incompleto no se pide acta', () async {
    for (final e in [_crear(lugar: LugarAtencion.campo), _crear(completo: false)]) {
      final repo = _Repo();
      await _enviar(_bloc(repo, actaEnServidor: true), e);
      expect(repo.base['REQ-1']!.solicitudActa, isNull);
    }
  });

  test('Si falla una foto se avisa cuál, no se guarda, y reintentar completa el mismo requerimiento', () async {
    final repo = _Repo()..fotoQueFalla = 'f3.jpg';
    final bloc = _bloc(repo);
    final s = await _enviar(bloc, _crear());
    expect(s.status, TicketStatus.error);
    expect(s.message, allOf(contains('"f3.jpg"'), contains('REQ-1 ya quedó creado')));
    expect(repo.guardados, isEmpty);

    repo.fotoQueFalla = null;
    expect((await _enviar(bloc, _crear())).status, TicketStatus.operationSuccess);
    expect(repo.base.keys, ['REQ-1']);
    expect(repo.base['REQ-1']!.fotosUrls.length, 5);

    // Ya terminado, otro igual sí es un requerimiento nuevo.
    await _enviar(bloc, _crear());
    expect(repo.base.keys, ['REQ-1', 'REQ-2']);
  });

  test('Tras una falla: con otros datos o anulado, se crea uno nuevo; si ya se había guardado, no', () async {
    Future<(_Repo, TicketBloc)> fallido() async {
      final repo = _Repo()..fotoQueFalla = 'f3.jpg';
      final bloc = _bloc(repo);
      await _enviar(bloc, _crear());
      repo.fotoQueFalla = null;
      return (repo, bloc);
    }

    var (repo, bloc) = await fallido();
    await _enviar(bloc, _crear(falla: 'otra'));
    expect(repo.base.length, 2);

    (repo, bloc) = await fallido();
    repo.base['REQ-1'] = repo.base['REQ-1']!.copyWith(estadoActual: EstadoTicket.anulado);
    await _enviar(bloc, _crear());
    expect(repo.base.length, 2);

    (repo, bloc) = await fallido();
    repo.base['REQ-1'] = repo.base['REQ-1']!.copyWith(estadoActual: EstadoTicket.recepcionFisica);
    final s = await _enviar(bloc, _crear());
    expect([s.status, s.currentTicket!.id, repo.base.length], [TicketStatus.operationSuccess, 'REQ-1', 1]);
  });

  test('Incompleto: si no se guardan las evidencias ya no dice que salió bien', () async {
    final repo = _Repo()..fallaGuardar = true;
    final s = await _enviar(_bloc(repo), _crear(completo: false));
    expect(s.status, TicketStatus.error);
    expect(s.message, contains('REQ-1'));
  });

  test('Recibir: apagado genera el acta; encendido la pide solo con las fotos nuevas', () async {
    for (final servidor in [false, true]) {
      final repo = _Repo();
      final bloc = _bloc(repo, actaEnServidor: servidor);
      await _enviar(bloc, _crear(completo: false, sede: Sede.EL_GUABO));
      final s = await _enviar(
        bloc,
        ConfirmarRecepcionEvent(
          ticket: repo.base['REQ-1']!,
          numeroSerie: 'ab1',
          fallaReportada: 'x',
          accesoriosRecibidos: const {},
          nombreUsuario: 'Ana',
          rolUsuario: 'maestro',
          tipoRequerimiento: 'reparacion',
          prioridad: Prioridad.alta,
          evidencias: [_foto('r1.jpg'), _foto('r2.jpg')],
        ),
      );
      expect(s.status, TicketStatus.operationSuccess);
      final t = repo.base['REQ-1']!;
      expect(t.estadoActual, EstadoTicket.enCamino);
      expect(t.fotosUrls.length, 7);
      expect(repo.actasGeneradas, servidor ? 0 : 1);
      expect(t.solicitudActa?.fotosUrls, servidor ? [_url('REQ-1', 'r1.jpg'), _url('REQ-1', 'r2.jpg')] : null);
      expect(t.pdfActaUrl, servidor ? isEmpty : 'https://acta-app');
    }
  });

  test('El pedido viaja a Firestore; la respuesta del servidor se lee pero nunca se escribe', () async {
    final repo = _Repo();
    await _enviar(_bloc(repo, actaEnServidor: true), _crear());
    final json = TicketModel.fromEntity(repo.base['REQ-1']!).toJson();
    final id = (json['solicitudActa'] as Map)['id'];

    var leido = TicketModel.fromJson({...json, 'actaServidor': {'solicitud': id, 'estado': 'error'}});
    expect([leido.estadoActaServidor, leido.actaEnProceso], ['error', true]);
    expect(leido.toJson().containsKey('actaServidor'), isFalse);
    expect(leido.toJson()['solicitudActa'], json['solicitudActa']);

    // La respuesta a un pedido anterior no cuenta para el nuevo.
    leido = TicketModel.fromJson({...json, 'actaServidor': {'solicitud': 'viejo', 'estado': 'error'}});
    expect(leido.estadoActaServidor, isNull);

    // Un ticket sin pedido (app de siempre) no gana campos nuevos.
    await _enviar(_bloc(repo), _crear());
    expect(TicketModel.fromEntity(repo.base['REQ-2']!).toJson().containsKey('solicitudActa'), isFalse);

    // Volver a pedirla escribe solo ese campo, con las mismas fotos.
    await SolicitarActaServidorUseCase(repo)(leido);
    expect(repo.campos!.keys, ['solicitudActa']);
    expect((repo.campos!['solicitudActa'] as Map)['fotosUrls'], leido.solicitudActa!.fotosUrls);
    expect((repo.campos!['solicitudActa'] as Map)['id'], isNot(id));
  });
}
