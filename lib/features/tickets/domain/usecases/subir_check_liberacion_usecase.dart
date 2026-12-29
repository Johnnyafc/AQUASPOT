// lib/features/tickets/domain/usecases/subir_check_liberacion_usecase.dart
//
// ✅ Check de liberación de la máquina (Proceso de Trabajo): sube el PDF o la
// foto y guarda su enlace en el ticket con su evento de auditoría. Subirlo de
// nuevo reemplaza el enlace; el evento anterior queda en la auditoría.

import 'package:dartz/dartz.dart';
import '../../../../core/enum/proceso_auditoria.dart';
import '../../../../core/errors/failures.dart';
import '../entities/archivo_adjunto.dart';
import '../entities/evento_auditoria_entity.dart';
import '../entities/ticket_entity.dart';
import '../repositories/ticket_repository.dart';

class SubirCheckLiberacionUseCase {
  final ITicketRepository repository;

  SubirCheckLiberacionUseCase(this.repository);

  /// Archivos aceptados y su tipo (Storage no deduce el de los PDF).
  static const _tipos = {
    'pdf': 'application/pdf',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'heic': 'image/heic',
  };

  static List<String> get extensiones => _tipos.keys.toList();

  Future<Either<Failure, TicketEntity>> call({
    required String ticketId,
    required ArchivoAdjunto archivo,
    required String nombreUsuario,
    required String rolUsuario,
    DateTime? ahora,
  }) async {
    final tipo = _tipos[archivo.nombre.split('.').last.toLowerCase()];
    if (tipo == null) {
      return const Left(ValidationFailure('Suba el check de liberación en PDF o foto.'));
    }
    if (archivo.bytes.isEmpty) {
      return const Left(ValidationFailure('El archivo está vacío.'));
    }

    final subida = await repository.subirArchivoAdjunto(
      ArchivoAdjunto(bytes: archivo.bytes, nombre: archivo.nombre, tipoContenido: tipo),
      ticketId,
      'check_liberacion',
    );
    return subida.fold(
      (falla) async => Left(falla),
      (url) => repository.guardarCheckLiberacion(
        ticketId,
        url,
        EventoAuditoriaEntity(
          accion: 'TALLER: CHECK DE LIBERACIÓN ADJUNTADO: ${archivo.nombre}',
          usuarioNombre: nombreUsuario,
          usuarioRol: rolUsuario,
          timestamp: ahora ?? DateTime.now(),
          proceso: ProcesoAuditoria.taller,
          hito: HitoProceso.avance,
        ),
      ),
    );
  }
}
