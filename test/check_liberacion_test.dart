// test/check_liberacion_test.dart
//
// Check de liberación (Proceso de Trabajo): qué archivos acepta, con qué tipo
// se suben, qué se guarda en el ticket y que se lee / escribe en el modelo.

import 'dart:typed_data';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/data/models/ticket_model.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evento_auditoria_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_check_liberacion_usecase.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json({String? check}) => {
      'id': 'REQ-1',
      'estadoActual': 'procesoTrabajo',
      'sede': 'DURAN',
      'clienteId': 'Cliente',
      'equipo': 'Caracol',
      'fallaReportada': '',
      'historialEventos': [],
      'tipoRequerimiento': 'reparacion',
      'lugarAtencion': 'taller',
      'urlCheckLiberacion': ?check,
    };

class _RepoFalso implements ITicketRepository {
  Either<Failure, String> subida = const Right('https://x/check.pdf');
  ArchivoAdjunto? subido;
  String? carpeta;
  (String, String, EventoAuditoriaEntity)? guardado;

  @override
  Future<Either<Failure, String>> subirArchivoAdjunto(ArchivoAdjunto archivo, String ticketId, String carpeta,
      {bool Function(double avance)? alAvanzar}) async {
    subido = archivo;
    this.carpeta = carpeta;
    return subida;
  }

  @override
  Future<Either<Failure, TicketEntity>> guardarCheckLiberacion(
      String ticketId, String url, EventoAuditoriaEntity evento) async {
    guardado = (ticketId, url, evento);
    return Right(TicketModel.fromJson(_json(check: url)));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<Either<Failure, TicketEntity>> subir(_RepoFalso repo, String nombre, {List<int> bytes = const [1]}) =>
      SubirCheckLiberacionUseCase(repo)(
        ticketId: 'REQ-1',
        archivo: ArchivoAdjunto(bytes: Uint8List.fromList(bytes), nombre: nombre),
        nombreUsuario: 'Ana',
        rolUsuario: 'TECNICO',
      );

  test('un PDF se sube como PDF y queda en el ticket con su evento', () async {
    final repo = _RepoFalso();
    final r = await subir(repo, 'Check Final.PDF');
    expect(repo.subido!.tipoContenido, 'application/pdf');
    expect(repo.carpeta, 'check_liberacion');
    final (id, url, evento) = repo.guardado!;
    expect((id, url), ('REQ-1', 'https://x/check.pdf'));
    expect(evento.accion, contains('Check Final.PDF'));
    expect((evento.usuarioNombre, evento.usuarioRol), ('Ana', 'TECNICO'));
    expect(r.getOrElse(() => throw 'falla').urlCheckLiberacion, 'https://x/check.pdf');
  });

  test('una foto se sube como foto', () async {
    final repo = _RepoFalso();
    await subir(repo, 'check.jpg');
    expect(repo.subido!.tipoContenido, 'image/jpeg');
  });

  test('otro formato o un archivo vacío no se suben', () async {
    for (final (nombre, bytes) in [('check.exe', [1]), ('sinextension', [1]), ('check.pdf', <int>[])]) {
      final repo = _RepoFalso();
      final r = await subir(repo, nombre, bytes: bytes);
      expect(r.fold((f) => f, (_) => null), isA<ValidationFailure>(), reason: nombre);
      expect(repo.subido, isNull, reason: nombre);
    }
  });

  test('si falla la subida no se toca el ticket', () async {
    final repo = _RepoFalso()..subida = const Left(ServerFailure('sin permiso'));
    expect((await subir(repo, 'check.pdf')).isLeft(), isTrue);
    expect(repo.guardado, isNull);
  });

  test('el modelo lo lee y lo escribe; un ticket anterior queda sin check', () {
    expect(TicketModel.fromJson(_json()).urlCheckLiberacion, isNull);
    final m = TicketModel.fromJson(_json(check: 'u'));
    expect(m.toJson()['urlCheckLiberacion'], 'u');
    expect(TicketModel.fromEntity(m).urlCheckLiberacion, 'u');
  });
}
