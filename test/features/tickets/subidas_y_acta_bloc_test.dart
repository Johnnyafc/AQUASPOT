// test/features/tickets/subidas_y_acta_bloc_test.dart
//
// Crear y recibir: subidas de 3 en 3, foto que falla, reintento sin duplicar el
// requerimiento y acta generada por la app o pedida al servidor.
import 'dart:typed_data';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/catalogo/domain/entities/actividad_catalogo_entity.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/ticket_model.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/actividad_evaluacion_seleccionada.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/informe_tecnico_service.dart';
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
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cambios_despacho_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cambios_taller_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/solicitar_acta_servidor_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/solicitar_informe_servidor_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_acta_pdf_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_check_liberacion_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_documento_comercial_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_documento_evaluacion_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_evidencia_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_orden_compra_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_bloc.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_event.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_state.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/services/generador_pdf_evaluacion.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/vista_previa_informe_widget.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

class _ObtenerClientesUseCase extends Fake implements ObtenerClientesUseCase {}
class _NotificarYGenerarActaUseCase extends Fake implements NotificarYGenerarActaUseCase {}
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
  Future<Either<Failure, String>> subirArchivoDocumental(PlatformFile f, String ticketId, String sub) =>
      _documento(f, sub);

  @override
  Future<Either<Failure, String>> subirDocumentoComercial(String ticketId, PlatformFile f, String tipo) =>
      _documento(f, tipo);

  int _aLaVez = 0, maximoALaVez = 0;

  /// Los primeros tardan más: terminan en otro orden.
  Future<Either<Failure, String>> _documento(PlatformFile f, String carpeta) async {
    if (++_aLaVez > maximoALaVez) maximoALaVez = _aLaVez;
    await Future<void>.delayed(Duration(milliseconds: 12 - f.size));
    _aLaVez--;
    return f.name == fotoQueFalla ? const Left(NetworkFailure('sin red')) : Right('https://$carpeta/${f.name}');
  }

  @override
  Future<Either<Failure, void>> guardarEvaluacionTecnicaConReservaStock({
    required TicketEntity ticket,
    required List<Map<String, dynamic>> itemsAReservar,
  }) async {
    base[ticket.id] = ticket;
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> actualizarCamposConGuardaEstado({
    required String ticketId,
    required Map<String, dynamic> campos,
    required List<String> estadosPermitidos,
  }) async {
    this.campos = campos;
    return const Right(null);
  }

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
      subirDocumentoEvaluacionUseCase: SubirDocumentoEvaluacionUseCase(repo),
      subirDocumentoComercialUseCase: SubirDocumentoComercialUseCase(repo),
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
      cambiosDespacho: CambiosDespachoUseCase(repo),
      cambiosTaller: CambiosTallerUseCase(repo),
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

  group('Archivos juntos', () {
    PlatformFile archivo(String nombre, int n) => PlatformFile(name: nombre, size: n, bytes: Uint8List(1));

    ProcesarEvaluacionDocumentalEvent evaluacion(TicketEntity t) => ProcesarEvaluacionDocumentalEvent(
          ticket: t,
          proformaExcel: archivo('p.xlsx', 1),
          documentosPdf: [archivo('d1.pdf', 2), archivo('d2.pdf', 3)],
          documentosPdfGarantia: [archivo('ov.pdf', 4)],
          documentoRevisionAntigua: archivo('antigua.pdf', 5),
          observacion: 'x',
          nombreUsuario: 'Ana',
          rolUsuario: 'TECNICO',
          numeroOVGarantia: null,
          actividadesSeleccionadas: [
            for (final (codigo, fotos) in [('a', 2), ('b', 0), ('c', 1)])
              ActividadEvaluacionSeleccionada(
                actividad: ActividadCatalogoEntity(id: codigo, codigo: codigo, nombre: codigo, equipo: 'x', esVariable: false),
                horasHombre: 1,
                observacion: 'o',
                fotos: [for (var i = 1; i <= fotos; i++) _foto('$codigo$i.jpg')],
              ),
          ],
        );

    test('Evaluación: suben a la vez y cada URL queda en su campo y carpeta', () async {
      final repo = _Repo();
      final bloc = _bloc(repo);
      await _enviar(bloc, _crear());
      final mensajes = <String>[];
      final s = await _enviar(bloc, evaluacion(repo.base['REQ-1']!), mensajes: mensajes);
      expect(s.status, TicketStatus.operationSuccess);
      final e = repo.base['REQ-1']!.evaluacionTecnica!;
      expect(e.urlProformaExcel, 'https://evaluaciones/proformas/p.xlsx');
      expect(e.urlsAdjuntosPdf, ['https://evaluaciones/generales/d1.pdf', 'https://evaluaciones/generales/d2.pdf']);
      expect(e.urlsAdjuntosPdfGarantia, ['https://evaluaciones/garantias/ov.pdf']);
      expect(e.urlPdfRevisionTecnicaAntigua, 'https://evaluaciones/revision_antigua/antigua.pdf');
      expect(e.actividades.map((a) => a.fotosUrls), [[_url('REQ-1', 'a1.jpg'), _url('REQ-1', 'a2.jpg')], isEmpty, [_url('REQ-1', 'c1.jpg')]]);
      expect(repo.maximoALaVez, 3);
      expect(mensajes, contains('Subiendo archivos: 3 de 8...'));
    });

    test('Evaluación: si uno falla no se guarda nada y dice cuál', () async {
      for (final falla in ['p.xlsx', 'antigua.pdf', 'c1.jpg']) {
        final repo = _Repo();
        final bloc = _bloc(repo);
        await _enviar(bloc, _crear());
        repo.fotoQueFalla = falla;
        final s = await _enviar(bloc, evaluacion(repo.base['REQ-1']!));
        expect(s.status, TicketStatus.error);
        expect(s.message, allOf(contains('"$falla"'), contains('No se guardó nada')));
        expect(repo.base['REQ-1']!.evaluacionTecnica, isNull);
      }
    });

    test('Cotización: PDF y Excel juntos, cada uno en su lista; si uno falla no se guarda', () async {
      final repo = _Repo();
      final bloc = _bloc(repo);
      await _enviar(bloc, _crear());
      final cotizar = ProcesarCotizacionEvent(
        ticket: repo.base['REQ-1']!,
        archivosPdf: [archivo('1.pdf', 1), archivo('2.pdf', 2)],
        archivosExcel: [archivo('1.xlsx', 3)],
        observacion: '',
        nombreUsuario: 'Ana',
        rolUsuario: 'COMERCIAL',
      );
      repo.fotoQueFalla = '1.xlsx';
      final mal = await _enviar(bloc, cotizar);
      expect([mal.status, mal.message.contains('"1.xlsx"')], [TicketStatus.error, true]);
      expect(repo.campos, isNull);
      repo.fotoQueFalla = null;
      expect((await _enviar(bloc, cotizar)).status, TicketStatus.operationSuccess);
      final p = repo.campos!['proforma'] as Map;
      expect(p['pdfUrls'], ['https://proforma_pdf/1.pdf', 'https://proforma_pdf/2.pdf']);
      expect(p['excelUrls'], ['https://proforma_excel/1.xlsx']);
    });
  });

  group('Informe de Evaluación Técnica', () {
    ActividadEvaluacionSeleccionada act(String codigo, int fotos, {String obs = ''}) => ActividadEvaluacionSeleccionada(
          actividad: ActividadCatalogoEntity(
              id: codigo, codigo: codigo, nombre: 'Cambio de $codigo', equipo: 'Caracol', esVariable: false, incluye: 'Incluye: 1 EJE.'),
          horasHombre: 2,
          observacion: obs,
          fotos: [for (var i = 1; i <= fotos; i++) _foto('$codigo$i.jpg')],
        );

    Future<(_Repo, TicketEntity, List<String>)> evaluar({required bool servidor}) async {
      final repo = _Repo();
      final bloc = _bloc(repo);
      await _enviar(bloc, _crear());
      final mensajes = <String>[];
      final s = await _enviar(
          bloc,
          ProcesarEvaluacionDocumentalEvent(
            ticket: repo.base['REQ-1']!,
            proformaExcel: PlatformFile(name: 's.xlsx', size: 1, bytes: Uint8List(1)),
            documentosPdf: [if (!servidor) PlatformFile(name: 'informe.pdf', size: 1, bytes: Uint8List(1))],
            observacion: 'x',
            nombreUsuario: 'Ana',
            rolUsuario: 'TECNICO',
            documentosPdfGarantia: null,
            numeroOVGarantia: null,
            actividadesSeleccionadas: [act('a', 4, obs: 'Eje roto'), act('b', 1)],
            pedirInformeAlServidor: servidor,
          ),
          mensajes: mensajes);
      expect(s.status, TicketStatus.operationSuccess);
      return (repo, repo.base['REQ-1']!, mensajes);
    }

    test('Apagado: el PDF del teléfono, como siempre', () async {
      final (_, t, _) = await evaluar(servidor: false);
      expect(t.evaluacionTecnica!.urlsAdjuntosPdf, ['https://evaluaciones/generales/informe.pdf']);
      expect([t.solicitudInforme, t.informeEnProceso], [null, false]);
      expect(TicketModel.fromEntity(t).toJson().containsKey('solicitudInforme'), isFalse);
    });

    test('Encendido: sin PDF, deja el pedido con las fotos en orden; ida y vuelta; volver a pedirlo', () async {
      final (repo, t, mensajes) = await evaluar(servidor: true);
      expect(mensajes, contains('Subiendo archivos: 3 de 6...'));
      expect(t.evaluacionTecnica!.urlsAdjuntosPdf, isEmpty);
      expect(t.informeEnProceso, isTrue);
      final s = t.solicitudInforme!;
      expect([for (final h in s.hallazgos) (h.texto, h.fotosUrls.length)], [('Eje roto', 4), ('Cambio de b', 1)]);
      expect(s.hallazgos.first.fotosUrls, [for (var i = 1; i <= 4; i++) _url('REQ-1', 'a$i.jpg')]);
      expect(s.actividades.map((a) => (a.nombre, a.incluye)), [('CAMBIO DE A', 'Incluye: 1 EJE.'), ('CAMBIO DE B', 'Incluye: 1 EJE.')]);
      expect([s.firma, s.nota], ['Ing. Ana', InformeTecnicoService.notaDaniosOcultos]);

      final json = TicketModel.fromEntity(t).toJson()..['informeServidor'] = {'solicitud': s.id, 'estado': 'error'};
      final leido = TicketModel.fromJson(json);
      expect(leido.solicitudInforme, s);
      expect([leido.estadoInformeServidor, leido.informeEnProceso], ['error', true]);
      expect(leido.toJson().containsKey('informeServidor'), isFalse, reason: 'es solo del servidor');
      json['informeServidor'] = {'solicitud': 'otra', 'estado': 'listo'};
      expect(TicketModel.fromJson(json).estadoInformeServidor, isNull);

      await SolicitarInformeServidorUseCase(repo)(leido, ahora: DateTime(2027));
      expect(repo.campos, {'solicitudInforme.id': '${DateTime(2027).millisecondsSinceEpoch}'});
    });

    testWidgets('La revisión muestra los datos y solo arma el PDF si tocan "Ver informe"', (tester) async {
      var armados = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: VistaPreviaInformeWidget(
            informe: GeneradorPdfEvaluacion.informe(
              ticket: TicketModel.fromJson(const {'id': 'REQ-9', 'clienteId': 'Camaronera Sol', 'equipo': 'Caracol'}),
              actividadesSeleccionadas: [act('a', 2, obs: 'Eje roto')],
              nombreTecnico: 'Ana',
            ),
            generarPdf: () async {
              armados++;
              throw 'prueba';
            },
            nombreArchivo: 'x.pdf',
          ),
        ),
      ));
      expect(find.text('Camaronera Sol'), findsOneWidget);
      expect(find.text('1. Eje roto'), findsOneWidget);
      expect(find.text('2 fotos'), findsOneWidget);
      expect(armados, 0);
      await tester.tap(find.text('Ver informe'));
      await tester.pumpAndSettle();
      expect(armados, 1);
      expect(find.textContaining('No se pudo armar'), findsOneWidget);
    });
  });
}
