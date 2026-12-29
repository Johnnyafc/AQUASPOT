// lib/features/reportes/data/repositories/facturacion_repository_impl.dart
import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/facturacion_ticket_entity.dart';
import '../../domain/repositories/facturacion_repository.dart';
import '../datasources/facturacion_remote_datasource.dart';

class FacturacionRepositoryImpl implements FacturacionRepository {
  final FacturacionRemoteDataSource remoteDataSource;

  FacturacionRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<FacturacionTicketEntity>>> obtenerTodos() async {
    try {
      final resultado = await remoteDataSource.obtenerTodos();
      return Right(resultado);
    } catch (e) {
      return Left(ServerFailure('No se pudo obtener la facturación: ${e.toString().replaceFirst('Exception: ', '')}'));
    }
  }
}
