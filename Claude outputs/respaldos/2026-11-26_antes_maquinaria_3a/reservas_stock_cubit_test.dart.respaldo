// test/features/tickets/reservas_stock_cubit_test.dart
import 'dart:async';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/evaluacion_tecnica_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/repuesto_registrado_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/escuchar_reservas_activas_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/reservas_stock_cubit.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepoFalso implements ITicketRepository {
  final controller = StreamController<Either<Failure, List<TicketEntity>>>.broadcast();
  int escuchas = 0;

  @override
  Stream<Either<Failure, List<TicketEntity>>> escucharTicketsActivos() {
    escuchas++;
    return controller.stream;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TicketEntity _caracol(String id, String codigo, double cantidad) => TicketEntity(
      id: id,
      estadoActual: EstadoTicket.compras,
      sede: Sede.DURAN,
      clienteId: 'c1',
      campamento: 'x',
      nombreContacto: 'x',
      emailContacto: 'x@x.com',
      telefonoContacto: '1',
      equipoDetalle: 'x',
      accesoriosRecibidos: const {},
      equipo: TipoEquipo.Caracol,
      fallaReportada: 'x',
      numeroSerie: 'x',
      historialEventos: const [],
      tipoRequerimiento: TipoRequerimiento.reparacion,
      lugarAtencion: LugarAtencion.taller,
      esRegistroCompleto: true,
      evaluacionTecnica: EvaluacionTecnicaEntity(
        urlsAdjuntosPdf: const [],
        repuestosTaller: [RepuestoRegistradoEntity(codigo: codigo, descripcion: 'x', cantidad: cantidad)],
      ),
    );

Future<void> _esperar() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  test('antes de cargar no hay reservas (las pantallas usan el contador)', () {
    final cubit = ReservasStockCubit(escucharReservasActivas: EscucharReservasActivasUseCase(_RepoFalso()));
    expect(cubit.state.delCodigo('PRT000061'), isNull);
    cubit.close();
  });

  test('al llegar los tickets agrupa las reservas por código', () async {
    final repo = _RepoFalso();
    final cubit = ReservasStockCubit(escucharReservasActivas: EscucharReservasActivasUseCase(repo))..iniciar();
    await _esperar();
    repo.controller.add(Right([_caracol('REQ-1', 'prt000061', 1), _caracol('REQ-2', 'PRT000061', 10)]));
    await _esperar();
    final reservas = cubit.state.delCodigo('PRT000061')!;
    expect(reservas.map((r) => r.ticketId), ['REQ-1', 'REQ-2']);
    expect(cubit.state.delCodigo('OTRO'), isEmpty);
    await cubit.close();
  });

  test('iniciar varias veces no vuelve a suscribirse; tras un corte sí', () async {
    final repo = _RepoFalso();
    final cubit = ReservasStockCubit(escucharReservasActivas: EscucharReservasActivasUseCase(repo))
      ..iniciar()
      ..iniciar();
    await _esperar();
    expect(repo.escuchas, 1);
    repo.controller.add(const Left(ServerFailure('sin red')));
    await _esperar();
    cubit.iniciar();
    expect(repo.escuchas, 2);
    await cubit.close();
  });
}
