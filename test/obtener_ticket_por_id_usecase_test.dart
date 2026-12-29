// test/obtener_ticket_por_id_usecase_test.dart
//
// Leer un ticket del servidor: el caso de uso solo delega en el repositorio y devuelve lo
// que este responda (el ticket o el fallo).
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/ticket_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_ticket_por_id_usecase.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

TicketEntity _ticket(String id) => TicketEntity(
      id: id,
      estadoActual: EstadoTicket.comercial,
      sede: Sede.NINGUNO,
      clienteId: 'Cliente',
      campamento: '',
      nombreContacto: 'Contacto',
      telefonoContacto: '',
      emailContacto: '',
      equipo: TipoEquipo.Contador,
      equipoDetalle: null,
      accesoriosRecibidos: null,
      numeroSerie: null,
      fallaReportada: '',
      historialEventos: const [],
      tipoRequerimiento: TipoRequerimiento.reparacion,
      lugarAtencion: LugarAtencion.noAplica,
      esRegistroCompleto: true,
    );

class _FakeRepositorio implements ITicketRepository {
  Either<Failure, TicketEntity> respuesta = Right(_ticket('REQ-1'));
  final List<String> pedidos = [];

  @override
  Future<Either<Failure, TicketEntity>> obtenerTicketPorId(String ticketId) async {
    pedidos.add(ticketId);
    return respuesta;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('ObtenerTicketPorIdUseCase', () {
    test('devuelve el ticket que lee el repositorio y pide el id indicado', () async {
      // Arrange
      final repo = _FakeRepositorio()..respuesta = Right(_ticket('REQ-7'));

      // Act
      final resultado = await ObtenerTicketPorIdUseCase(repo)('REQ-7');

      // Assert
      expect(repo.pedidos, ['REQ-7']);
      expect(resultado.getOrElse(() => _ticket('x')).id, 'REQ-7');
    });

    test('devuelve el fallo si no se pudo leer', () async {
      // Arrange
      final repo = _FakeRepositorio()..respuesta = const Left(NetworkFailure('Sin red'));

      // Act
      final resultado = await ObtenerTicketPorIdUseCase(repo)('REQ-1');

      // Assert
      expect(resultado.isLeft(), isTrue);
    });
  });
}
