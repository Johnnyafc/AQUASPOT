import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/data/models/movimiento_maquinaria_model.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/confirmacion_recepcion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/discrepancia_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/repositories/maquinaria_repository.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/discrepancia_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/anular_ot_discrepancia_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_discrepancias_pendientes_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/reportar_discrepancia_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/resolver_discrepancia_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/catalogo_activos_mantenimiento_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/adjuntar_evidencias_mantenimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/crear_mantenimiento_interno_usecase.dart';

OtDiscrepancia _ot(String ticket, String serie, {EstadoDiscrepancia estado = EstadoDiscrepancia.pendiente}) =>
    OtDiscrepancia(
      activoTipo: 'maquina',
      serie: serie,
      ticketId: ticket,
      itemIds: const ['hid_nivel_aceite'],
      estado: estado,
    );

DiscrepanciaMovimiento _disc({
  List<OtDiscrepancia>? ots,
  EstadoDiscrepancia estadoSinOt = EstadoDiscrepancia.pendiente,
}) =>
    DiscrepanciaMovimiento(
      observacion: 'Falta una tapa',
      fotosUrls: const ['https://x/1.jpg'],
      ots: ots ?? [_ot('OT-00001', 'AQ1')],
      porUid: 'op1',
      porNombre: 'Operador Uno',
      fecha: DateTime(2026, 12, 3, 10),
      estadoSinOt: estadoSinOt,
    );

SeccionInspeccion _sec(SeccionChecklist s, List<ItemInspeccion> items) =>
    SeccionInspeccion(seccion: s, items: items);

MovimientoMaquinaria _mov({
  bool confirmada = false,
  DiscrepanciaMovimiento? disc,
  ActivosViaje activos = const ActivosViaje(serieMaquina: 'AQ2', serieCaracol: 'AQ2'),
  List<SeccionInspeccion>? secciones,
}) =>
    MovimientoMaquinaria(
      id: 'm1',
      codigo: 'MOV-0001',
      tipo: TipoMovimiento.salida,
      fecha: DateTime(2026, 12, 3),
      activos: activos,
      horometro: 1000,
      urlFotoHorometro: 'https://x/horometro.jpg',
      camaronera: 'VITAPRO',
      reporta: const PersonaMovimiento(uid: 't1', nombre: 'Técnico', rol: 'tecnico'),
      recibe: const PersonaMovimiento(uid: 'op1', nombre: 'Operador Uno', rol: 'operador'),
      secciones: secciones ??
          [
            _sec(SeccionChecklist.hidraulico, const [
              ItemInspeccion(
                  itemId: 'hid_nivel_aceite', nombre: 'Nivel de aceite', estado: EstadoItem.buenEstado),
              ItemInspeccion(
                  itemId: 'hid_estado_aceite',
                  nombre: 'Estado del aceite',
                  estado: EstadoItem.malEstadoOperativo),
            ]),
            _sec(SeccionChecklist.caracolYChute, const [
              ItemInspeccion(
                  itemId: 'car_carcasa', nombre: 'Carcasa', estado: EstadoItem.buenEstado),
            ]),
            _sec(SeccionChecklist.accesorios, const [
              ItemInspeccion(
                  itemId: 'acc_codo_90',
                  nombre: 'Codo de 90°',
                  estado: EstadoItem.buenEstado,
                  cantidad: 2),
            ]),
          ],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      confirmacion: ConfirmacionRecepcion(confirmada: confirmada),
      creadoEn: DateTime(2026, 12, 3),
      discrepancia: disc,
    );

class _RepoMaquinaria implements IMaquinariaRepository {
  final List<({String? ticketId, EstadoDiscrepancia estado, String nota})> resueltas = [];
  DiscrepanciaMovimiento? registrada;
  int subidas = 0;
  bool falla = false;
  final Set<String> yaDecididas = {};

  @override
  Future<Either<Failure, void>> resolverDiscrepancia({
    required String movimientoId,
    String? ticketId,
    required EstadoDiscrepancia estado,
    required String porNombre,
    required String nota,
  }) async {
    if (yaDecididas.contains(ticketId)) return const Left(ValidationFailure('Esa OT ya fue decidida.'));
    resueltas.add((ticketId: ticketId, estado: estado, nota: nota));
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> registrarDiscrepancia(String movimientoId, DiscrepanciaMovimiento d) async {
    if (falla) return const Left(ValidationFailure('Ya tiene una discrepancia.'));
    registrada = d;
    return const Right(null);
  }

  @override
  Future<Either<Failure, String>> subirArchivo(
    ArchivoAdjunto archivo, {
    required String movimientoId,
    required String carpeta,
  }) async {
    subidas++;
    return Right('https://x/f$subidas.jpg');
  }

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> discrepanciasPendientes() async =>
      Right([_mov(disc: _disc())]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AnularFake implements AnularOtDiscrepanciaUseCase {
  final List<String> anuladas = [];
  final Set<String> fallan = {};
  int intentos = 0;

  @override
  Future<Either<Failure, void>> call(
    String ticketId, {
    required String motivo,
    required String usuarioNombre,
    required String rol,
    DateTime? ahora,
  }) async {
    intentos++;
    if (fallan.contains(ticketId)) return const Left(ServerFailure('Sin red'));
    anuladas.add(ticketId);
    return const Right(null);
  }

  @override
  ITicketRepository get tickets => throw UnimplementedError();
}

/// Repositorio de tickets mínimo: crea con código OT-0000n y actualiza sin más.
class _RepoTickets implements ITicketRepository {
  int creados = 0;
  int? fallaEnLaCreacionNumero;

  @override
  Future<Either<Failure, TicketEntity>> crearTicket(TicketEntity ticket) async {
    creados++;
    if (fallaEnLaCreacionNumero == creados) return const Left(ServerFailure('Sin red'));
    return Right(ticket.copyWith(id: 'OT-0000$creados'));
  }

  @override
  Future<Either<Failure, TicketEntity>> actualizarTicket(TicketEntity ticket) async => Right(ticket);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Catalogo implements ICatalogoActivosMantenimientoRepository {
  @override
  Future<Either<Failure, Map<String, List<String>>>> obtener() async =>
      const Right(<String, List<String>>{});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ArchivoAdjunto _foto() => ArchivoAdjunto(
      bytes: Uint8List.fromList([1]),
      nombre: 'f.jpg',
      tipoContenido: 'image/jpeg',
    );

void main() {
  group('Entidad: estado de la discrepancia', () {
    test('Pendiente mientras quede una OT sin decidir', () {
      final d = _disc(ots: [
        _ot('OT-1', 'AQ4', estado: EstadoDiscrepancia.validada),
        _ot('OT-2', 'AQ4'),
      ]);
      expect(d.estado, EstadoDiscrepancia.pendiente);
      expect(d.otsPendientes.map((o) => o.ticketId), ['OT-2']);
    });

    test('Validada si alguna OT se validó; rechazada solo si todas se rechazaron', () {
      expect(
        _disc(ots: [
          _ot('OT-1', 'AQ4', estado: EstadoDiscrepancia.validada),
          _ot('OT-2', 'AQ4', estado: EstadoDiscrepancia.rechazada),
        ]).estado,
        EstadoDiscrepancia.validada,
      );
      expect(
        _disc(ots: [
          _ot('OT-1', 'AQ4', estado: EstadoDiscrepancia.rechazada),
          _ot('OT-2', 'AQ4', estado: EstadoDiscrepancia.rechazada),
        ]).estado,
        EstadoDiscrepancia.rechazada,
      );
    });

    test('Sin OT (solo accesorios) manda la decisión general', () {
      expect(_disc(ots: const []).estado, EstadoDiscrepancia.pendiente);
      expect(_disc(ots: const [], estadoSinOt: EstadoDiscrepancia.validada).estado,
          EstadoDiscrepancia.validada);
    });
  });

  group('DiscrepanciaService', () {
    test('Se reporta una sola vez y solo sin confirmar', () {
      expect(DiscrepanciaService.puedeReportar(_mov()), isTrue);
      expect(DiscrepanciaService.puedeReportar(_mov(confirmada: true)), isFalse);
      expect(DiscrepanciaService.puedeReportar(_mov(disc: _disc())), isFalse);
    });

    test('Pendiente bloquea la confirmación; resuelta ya no', () {
      expect(DiscrepanciaService.bloqueaConfirmacion(_mov(disc: _disc())), isTrue);
      expect(
        DiscrepanciaService.bloqueaConfirmacion(
            _mov(disc: _disc(ots: [_ot('OT-1', 'AQ1', estado: EstadoDiscrepancia.validada)]))),
        isFalse,
      );
      expect(DiscrepanciaService.bloqueaConfirmacion(_mov()), isFalse);
    });

    test('Solo supervisor y admin resuelven', () {
      expect(DiscrepanciaService.puedeResolver('supervisor'), isTrue);
      expect(DiscrepanciaService.puedeResolver('admin'), isTrue);
      expect(DiscrepanciaService.puedeResolver('operador'), isFalse);
      expect(DiscrepanciaService.puedeResolver('tecnico'), isFalse);
    });

    test('El reporte exige ítems, observación y al menos una foto', () {
      expect(
        DiscrepanciaService.validarReporte(observacion: ' ', cantidadFotos: 0, cantidadItems: 0),
        hasLength(3),
      );
      expect(
        DiscrepanciaService.validarReporte(observacion: 'ok', cantidadFotos: 1, cantidadItems: 1),
        isEmpty,
      );
    });

    test('Lista todo lo revisado, con su activo; los accesorios no son de un activo', () {
      final todo = DiscrepanciaService.itemsRevisados(_mov());
      expect(todo.map((r) => r.item.itemId),
          ['hid_nivel_aceite', 'hid_estado_aceite', 'car_carcasa', 'acc_codo_90']);
      expect(todo.last.activo, isNull);
    });

    test('Agrupa lo elegido por activo (máquina y caracol) y deja aparte los accesorios', () {
      final elegidos = {'hid_estado_aceite', 'car_carcasa', 'acc_codo_90'};
      final grupos = DiscrepanciaService.grupos(_mov(), elegidos);
      expect(grupos, hasLength(2));
      expect(grupos.first.items.map((r) => r.item.itemId), ['hid_estado_aceite']);
      expect(grupos.last.items.map((r) => r.item.itemId), ['car_carcasa']);
      expect(DiscrepanciaService.accesoriosElegidos(_mov(), elegidos), hasLength(1));
    });

    test('El mensaje se arma solo con lo elegido, una línea por activo y una de accesorios', () {
      final texto = DiscrepanciaService.mensaje(_mov(), {'hid_estado_aceite', 'acc_codo_90'});
      final lineas = texto.split('\n');
      expect(lineas, hasLength(2));
      expect(lineas.first, contains('Máquina AQ2'));
      expect(lineas.first, contains('Estado del aceite'));
      expect(lineas.first, contains('Mal estado'));
      expect(lineas.last, startsWith('Accesorios:'));
      expect(lineas.last, contains('cantidad 2'));
      expect(DiscrepanciaService.mensaje(_mov(), {}), isEmpty);
    });

    test('Cada OT lleva solo lo de su activo: no las líneas de los otros equipos', () {
      final elegidos = {'hid_estado_aceite', 'car_carcasa'};
      final auto = DiscrepanciaService.mensaje(_mov(), elegidos);
      final propia = DiscrepanciaService.observacionPropia(_mov(), elegidos, auto);
      expect(propia, isEmpty);
      final maquina = DiscrepanciaService.grupos(_mov(), elegidos).first;
      final t = DiscrepanciaService.detalleOt(
        codigoMovimiento: 'MOV-0001',
        observacion: propia,
        porNombre: 'Op',
        grupo: maquina,
      );
      expect(t, contains('Estado del aceite'));
      expect(t, isNot(contains('Carcasa')));
      expect(t, isNot(contains('Caracol')));
    });

    test('Lo que la persona escribe de más sí pasa a las OT', () {
      final elegidos = {'hid_estado_aceite'};
      final texto = '${DiscrepanciaService.mensaje(_mov(), elegidos)}\nSe nota golpeado.';
      expect(DiscrepanciaService.observacionPropia(_mov(), elegidos, texto), 'Se nota golpeado.');
    });

    test('El detalle de la OT lleva el movimiento, quién reporta, lo elegido y la observación', () {
      final grupo = DiscrepanciaService.grupos(_mov(), {'hid_estado_aceite'}).single;
      final t = DiscrepanciaService.detalleOt(
        codigoMovimiento: 'MOV-0001',
        observacion: ' Falta una tapa ',
        porNombre: 'Operador Uno',
        grupo: grupo,
      );
      expect(t, contains('MOV-0001'));
      expect(t, contains('Operador Uno'));
      expect(t, contains('Estado del aceite'));
      expect(t, contains('Falta una tapa'));
    });
  });

  group('Modelo de la discrepancia', () {
    test('Ida y vuelta a Firestore conserva OT, accesorios y estado general', () {
      final d = DiscrepanciaMovimiento(
        observacion: 'x',
        accesorios: const ['Codo de 90°'],
        ots: [_ot('OT-1', 'AQ4'), _ot('OT-2', 'AQ4', estado: EstadoDiscrepancia.rechazada)],
        porUid: 'op1',
        porNombre: 'Op',
        fecha: DateTime(2026, 12, 3),
      );
      final mapa = MovimientoMaquinariaModel.discrepanciaAFirestore(d);
      expect(mapa['estado'], 'pendiente');
      expect(mapa['accesorios'], ['Codo de 90°']);
      expect((mapa['ots'] as List), hasLength(2));
      expect(((mapa['ots'] as List).last as Map)['estado'], 'rechazada');
    });

    test('Una discrepancia antigua (una OT en la raíz) se lee como una OT', () {
      final m = MovimientoMaquinariaModel.desdeFirestore({
        'codigo': 'MOV-0001',
        'discrepancia': {
          'observacion': 'antigua',
          'serie': 'AQ1',
          'ticketId': 'OT-00009',
          'activoTipo': 'maquina',
          'estado': 'pendiente',
          'porUid': 'op1',
          'porNombre': 'Op',
        },
      }, 'm1');
      final d = m.discrepancia!;
      expect(d.ots.single.ticketId, 'OT-00009');
      expect(d.ots.single.serie, 'AQ1');
      expect(d.estaPendiente, isTrue);
    });

    test('Una discrepancia antigua sin OT se lee como discrepancia sin OT, no como nula', () {
      final m = MovimientoMaquinariaModel.desdeFirestore({
        'codigo': 'MOV-0001',
        'discrepancia': {'observacion': 'rara', 'estado': 'pendiente', 'porUid': 'op1'},
      }, 'm1');
      expect(m.discrepancia, isNotNull);
      expect(m.discrepancia!.ots, isEmpty);
      expect(m.discrepancia!.estaPendiente, isTrue);
    });

    test('Un estado desconocido se lee como pendiente', () {
      expect(EstadoDiscrepancia.desdeTexto('raro'), EstadoDiscrepancia.pendiente);
      expect(EstadoDiscrepancia.desdeTexto('rechazada'), EstadoDiscrepancia.rechazada);
    });
  });

  group('ResolverDiscrepanciaUseCase', () {
    ResolverDiscrepanciaUseCase caso(_RepoMaquinaria repo, _AnularFake anular) =>
        ResolverDiscrepanciaUseCase(maquinaria: repo, anularOt: anular);

    final dosOt = _disc(ots: [_ot('OT-1', 'AQ4'), _ot('OT-2', 'AQ4')]);

    test('Un operador no puede resolver', () async {
      final repo = _RepoMaquinaria();
      final r = await caso(repo, _AnularFake())(
        _mov(disc: dosOt),
        validar: true,
        usuarioNombre: 'Op',
        rol: 'operador',
      );
      expect(r.isLeft(), isTrue);
      expect(repo.resueltas, isEmpty);
    });

    test('Sin discrepancia pendiente no hace nada', () async {
      final repo = _RepoMaquinaria();
      final r = await caso(repo, _AnularFake())(
        _mov(disc: _disc(ots: [_ot('OT-1', 'AQ1', estado: EstadoDiscrepancia.validada)])),
        validar: true,
        usuarioNombre: 'Sup',
        rol: 'supervisor',
      );
      expect(r.isLeft(), isTrue);
      expect(repo.resueltas, isEmpty);
    });

    test('Validar una sola OT toca solo esa y no anula nada', () async {
      final repo = _RepoMaquinaria();
      final anular = _AnularFake();
      final r = await caso(repo, anular)(
        _mov(disc: dosOt),
        validar: true,
        ticketId: 'OT-2',
        nota: '  ok  ',
        usuarioNombre: 'Sup',
        rol: 'supervisor',
      );
      expect(r.isRight(), isTrue);
      expect(repo.resueltas.map((x) => x.ticketId), ['OT-2']);
      expect(repo.resueltas.single.estado, EstadoDiscrepancia.validada);
      expect(repo.resueltas.single.nota, 'ok');
      expect(anular.anuladas, isEmpty);
    });

    test('Rechazar una sola OT anula solo esa', () async {
      final repo = _RepoMaquinaria();
      final anular = _AnularFake();
      await caso(repo, anular)(
        _mov(disc: dosOt),
        validar: false,
        ticketId: 'OT-1',
        usuarioNombre: 'Sup',
        rol: 'supervisor',
      );
      expect(repo.resueltas.single.ticketId, 'OT-1');
      expect(anular.anuladas, ['OT-1']);
    });

    test('Sin indicar OT decide todas las pendientes (y salta las ya decididas)', () async {
      final repo = _RepoMaquinaria();
      final anular = _AnularFake();
      final mixta = _disc(ots: [
        _ot('OT-1', 'AQ4', estado: EstadoDiscrepancia.validada),
        _ot('OT-2', 'AQ4'),
        _ot('OT-3', 'AQ4'),
      ]);
      await caso(repo, anular)(
        _mov(disc: mixta),
        validar: false,
        usuarioNombre: 'Sup',
        rol: 'admin',
      );
      expect(repo.resueltas.map((x) => x.ticketId), ['OT-2', 'OT-3']);
      expect(anular.anuladas, ['OT-2', 'OT-3']);
    });

    test('Si otro supervisor ya decidió una OT, "todas" sigue con las demás', () async {
      final repo = _RepoMaquinaria()..yaDecididas.add('OT-1');
      final r = await caso(repo, _AnularFake())(
        _mov(disc: dosOt),
        validar: true,
        usuarioNombre: 'Sup',
        rol: 'supervisor',
      );
      expect(r.isRight(), isTrue);
      expect(repo.resueltas.map((x) => x.ticketId), ['OT-2']);
    });

    test('Si no se puede anular una OT rechazada, se reintenta y se avisa cuál anular a mano', () async {
      final repo = _RepoMaquinaria();
      final anular = _AnularFake()..fallan.add('OT-1');
      final r = await caso(repo, anular)(
        _mov(disc: dosOt),
        validar: false,
        usuarioNombre: 'Sup',
        rol: 'supervisor',
      );
      expect(r.isLeft(), isTrue);
      expect(r.fold((f) => f.message, (_) => ''), contains('OT-1'));
      expect(anular.anuladas, ['OT-2']);
      expect(anular.intentos, 3);
    });

    test('Una OT ya decidida no se vuelve a decidir', () async {
      final repo = _RepoMaquinaria();
      final r = await caso(repo, _AnularFake())(
        _mov(disc: _disc(ots: [
          _ot('OT-1', 'AQ4', estado: EstadoDiscrepancia.validada),
          _ot('OT-2', 'AQ4'),
        ])),
        validar: true,
        ticketId: 'OT-1',
        usuarioNombre: 'Sup',
        rol: 'supervisor',
      );
      expect(r.isLeft(), isTrue);
      expect(repo.resueltas, isEmpty);
    });

    test('Sin OT (solo accesorios) se decide la discrepancia completa', () async {
      final repo = _RepoMaquinaria();
      final anular = _AnularFake();
      await caso(repo, anular)(
        _mov(disc: _disc(ots: const [])),
        validar: true,
        usuarioNombre: 'Sup',
        rol: 'supervisor',
      );
      expect(repo.resueltas.single.ticketId, isNull);
      expect(anular.anuladas, isEmpty);
    });

    test('Listar devuelve las pendientes del repositorio', () async {
      final r = await ListarDiscrepanciasPendientesUseCase(_RepoMaquinaria())();
      expect(r.getOrElse(() => const []), hasLength(1));
    });
  });

  group('ReportarDiscrepanciaUseCase', () {
    ({ReportarDiscrepanciaUseCase caso, _RepoMaquinaria repo, _RepoTickets tickets, _AnularFake anular})
        armar() {
      final repo = _RepoMaquinaria();
      final tickets = _RepoTickets();
      final anular = _AnularFake();
      return (
        caso: ReportarDiscrepanciaUseCase(
          maquinaria: repo,
          crear: CrearMantenimientoInternoUseCase(tickets),
          adjuntar: AdjuntarEvidenciasMantenimientoUseCase(tickets),
          catalogo: _Catalogo(),
          anularOt: anular,
        ),
        repo: repo,
        tickets: tickets,
        anular: anular,
      );
    }

    const usuario = PersonaMovimiento(uid: 'op1', nombre: 'Operador Uno', rol: 'operador');

    Future<Either<Failure, DiscrepanciaMovimiento>> reportar(
      ({ReportarDiscrepanciaUseCase caso, _RepoMaquinaria repo, _RepoTickets tickets, _AnularFake anular}) a,
      Set<String> items, {
      List<ArchivoAdjunto>? fotos,
    }) =>
        a.caso(
          _mov(),
          itemIds: items,
          observacion: 'No coincide con lo que recibí',
          fotos: fotos ?? [_foto()],
          usuario: usuario,
          rol: RolUsuario.operador,
          ahora: DateTime(2026, 12, 4, 9),
        );

    test('Crea una OT por activo con ítems elegidos y las deja pendientes', () async {
      final a = armar();
      final r = await reportar(a, {'hid_estado_aceite', 'car_carcasa'});
      expect(r.isRight(), isTrue, reason: r.fold((f) => f.message, (_) => ''));
      expect(a.tickets.creados, 2);
      final d = a.repo.registrada!;
      expect(d.ots.map((o) => o.ticketId), ['OT-00001', 'OT-00002']);
      expect(d.ots.map((o) => o.activoTipo), ['maquina', 'caracol']);
      expect(d.ots.first.itemIds, ['hid_estado_aceite']);
      expect(d.estaPendiente, isTrue);
      expect(a.anular.anuladas, isEmpty);
    });

    test('Los accesorios no generan OT: solo quedan anotados', () async {
      final a = armar();
      final r = await reportar(a, {'hid_estado_aceite', 'acc_codo_90'});
      expect(r.isRight(), isTrue);
      expect(a.tickets.creados, 1);
      expect(a.repo.registrada!.accesorios, ['Codo de 90°']);
    });

    test('Solo accesorios: sin OT, queda pendiente de decidir', () async {
      final a = armar();
      final r = await reportar(a, {'acc_codo_90'});
      expect(r.isRight(), isTrue);
      expect(a.tickets.creados, 0);
      expect(a.repo.registrada!.ots, isEmpty);
      expect(a.repo.registrada!.estaPendiente, isTrue);
    });

    test('Sin ítems elegidos o sin fotos no crea nada', () async {
      final a = armar();
      expect((await reportar(a, {})).isLeft(), isTrue);
      expect((await reportar(a, {'hid_estado_aceite'}, fotos: [])).isLeft(), isTrue);
      expect(a.tickets.creados, 0);
    });

    test('Si falla la segunda OT, la primera se anula y no se guarda nada', () async {
      final a = armar();
      a.tickets.fallaEnLaCreacionNumero = 2;
      final r = await reportar(a, {'hid_estado_aceite', 'car_carcasa'});
      expect(r.isLeft(), isTrue);
      expect(a.anular.anuladas, ['OT-00001']);
      expect(a.repo.registrada, isNull);
    });

    test('Si una OT huérfana no se puede anular, el error dice cuál anular a mano', () async {
      final a = armar();
      a.repo.falla = true;
      a.anular.fallan.add('OT-00002');
      final r = await reportar(a, {'hid_estado_aceite', 'car_carcasa'});
      expect(r.fold((f) => f.message, (_) => ''), contains('OT-00002'));
    });

    test('Si el movimiento no acepta el reporte, todas las OT creadas se anulan', () async {
      final a = armar();
      a.repo.falla = true;
      final r = await reportar(a, {'hid_estado_aceite', 'car_carcasa'});
      expect(r.isLeft(), isTrue);
      expect(a.anular.anuladas, ['OT-00001', 'OT-00002']);
    });
  });
}
