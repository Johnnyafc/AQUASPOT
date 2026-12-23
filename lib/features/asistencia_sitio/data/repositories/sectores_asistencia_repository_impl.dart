// lib/features/asistencia_sitio/data/repositories/sectores_asistencia_repository_impl.dart

import 'dart:async';
import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/sector_asistencia_entity.dart';
import '../../domain/entities/tarifas_asistencia_entity.dart';
import '../../domain/repositories/sectores_asistencia_repository.dart';
import '../datasources/sectores_asistencia_remote_datasource.dart';

class SectoresAsistenciaRepositoryImpl implements SectoresAsistenciaRepository {
  final SectoresAsistenciaRemoteDataSource remoteDataSource;

  SectoresAsistenciaRepositoryImpl({required this.remoteDataSource});

  /// Cada dato → Right; un error del stream → Left (sin cortar el stream).
  Stream<Either<Failure, T>> _envolver<T>(Stream<T> s, String que) => s.transform(
        StreamTransformer<T, Either<Failure, T>>.fromHandlers(
          handleData: (d, sink) => sink.add(Right(d)),
          handleError: (e, _, sink) => sink.add(Left(ServerFailure('No se pudo cargar $que: $e'))),
        ),
      );

  static String _limpio(Object e) => e.toString().replaceFirst('Exception: ', '');

  @override
  Stream<Either<Failure, List<SectorAsistencia>>> escucharSectores(String equipo) =>
      _envolver(remoteDataSource.escucharSectores(equipo), 'los sectores');

  @override
  Stream<Either<Failure, TarifasAsistencia>> escucharTarifas(String equipo) =>
      _envolver(remoteDataSource.escucharTarifas(equipo), 'las tarifas');

  @override
  Future<Either<Failure, SectorAsistencia>> guardarSector(SectorAsistencia sector, {required String usuarioNombre}) async {
    try {
      return Right(await remoteDataSource.guardarSector(sector, usuarioNombre: usuarioNombre));
    } catch (e) {
      return Left(ServerFailure('No se pudo guardar el sector: ${_limpio(e)}'));
    }
  }

  @override
  Future<Either<Failure, void>> cambiarActivo(String id, bool activo, {required String usuarioNombre}) async {
    try {
      await remoteDataSource.cambiarActivo(id, activo, usuarioNombre: usuarioNombre);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure('No se pudo ${activo ? 'activar' : 'desactivar'} el sector: ${_limpio(e)}'));
    }
  }

  @override
  Future<Either<Failure, void>> guardarTarifas(TarifasAsistencia tarifas, {required String usuarioNombre}) async {
    try {
      await remoteDataSource.guardarTarifas(tarifas, usuarioNombre: usuarioNombre);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure('No se pudieron guardar las tarifas: ${_limpio(e)}'));
    }
  }
}
