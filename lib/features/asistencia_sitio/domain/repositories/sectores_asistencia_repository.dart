// lib/features/asistencia_sitio/domain/repositories/sectores_asistencia_repository.dart

import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/sector_asistencia_entity.dart';
import '../entities/tarifas_asistencia_entity.dart';

abstract class SectoresAsistenciaRepository {
  /// Sectores del equipo (activos e inactivos), en tiempo real.
  Stream<Either<Failure, List<SectorAsistencia>>> escucharSectores(String equipo);

  /// Tarifas del equipo en tiempo real (vacías si aún no existen).
  Stream<Either<Failure, TarifasAsistencia>> escucharTarifas(String equipo);

  /// Crea (id vacío) o actualiza solo los campos editables; los datos
  /// copiados del Excel no se tocan. Devuelve el sector con su id.
  Future<Either<Failure, SectorAsistencia>> guardarSector(SectorAsistencia sector, {required String usuarioNombre});

  /// Activa o desactiva el sector (no se borra).
  Future<Either<Failure, void>> cambiarActivo(String id, bool activo, {required String usuarioNombre});

  Future<Either<Failure, void>> guardarTarifas(TarifasAsistencia tarifas, {required String usuarioNombre});
}
