// lib/features/asistencia_sitio/domain/usecases/sectores_asistencia_usecases.dart

import 'package:dartz/dartz.dart';
import '../../../../core/enum/rol_usuario.dart';
import '../../../../core/errors/failures.dart';
import '../entities/sector_asistencia_entity.dart';
import '../entities/tarifas_asistencia_entity.dart';
import '../repositories/sectores_asistencia_repository.dart';
import '../services/sectores_asistencia_service.dart';

typedef _S = SectoresAsistenciaService;

const _sinPermiso = ValidationFailure('Solo un supervisor o administrador puede modificar Sectores y viáticos.');

class EscucharSectoresAsistenciaUseCase {
  final SectoresAsistenciaRepository repository;
  EscucharSectoresAsistenciaUseCase(this.repository);

  Stream<Either<Failure, List<SectorAsistencia>>> call(String equipo) => repository.escucharSectores(equipo);
}

class EscucharTarifasAsistenciaUseCase {
  final SectoresAsistenciaRepository repository;
  EscucharTarifasAsistenciaUseCase(this.repository);

  Stream<Either<Failure, TarifasAsistencia>> call(String equipo) => repository.escucharTarifas(equipo);
}

/// Valida (SectoresAsistenciaService) y guarda; solo supervisor y admin.
class GuardarSectorAsistenciaUseCase {
  final SectoresAsistenciaRepository repository;
  GuardarSectorAsistenciaUseCase(this.repository);

  Future<Either<Failure, SectorAsistencia>> call(
    SectorAsistencia sector, {
    required List<SectorAsistencia> existentes,
    required String usuarioNombre,
    required RolUsuario rol,
  }) async {
    if (!_S.puedeAdministrar(rol)) return const Left(_sinPermiso);
    final limpio = _S.paraGuardar(sector);
    final errores = _S.validarSector(limpio, existentes);
    if (errores.isNotEmpty) return Left(ValidationFailure(errores.join('\n')));
    return repository.guardarSector(limpio, usuarioNombre: usuarioNombre);
  }
}

class CambiarActivoSectorAsistenciaUseCase {
  final SectoresAsistenciaRepository repository;
  CambiarActivoSectorAsistenciaUseCase(this.repository);

  Future<Either<Failure, void>> call(
    SectorAsistencia sector,
    bool activo, {
    required String usuarioNombre,
    required RolUsuario rol,
  }) async {
    if (!_S.puedeAdministrar(rol)) return const Left(_sinPermiso);
    if (sector.esNuevo) return const Left(ValidationFailure('El sector aún no está guardado.'));
    return repository.cambiarActivo(sector.id, activo, usuarioNombre: usuarioNombre);
  }
}

class GuardarTarifasAsistenciaUseCase {
  final SectoresAsistenciaRepository repository;
  GuardarTarifasAsistenciaUseCase(this.repository);

  Future<Either<Failure, void>> call(
    TarifasAsistencia tarifas, {
    required String usuarioNombre,
    required RolUsuario rol,
  }) async {
    if (!_S.puedeAdministrar(rol)) return const Left(_sinPermiso);
    final errores = _S.validarTarifas(tarifas);
    if (errores.isNotEmpty) return Left(ValidationFailure(errores.join('\n')));
    return repository.guardarTarifas(tarifas, usuarioNombre: usuarioNombre);
  }
}
