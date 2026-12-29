// lib/features/maquinaria/domain/repositories/maquinaria_repository.dart
//
// Contrato de datos de maquinaria: configuración, personal por rol, último
// horómetro, archivos, registro de movimientos y confirmación de recepción.
// Sin Firebase: la implementación vive en data/.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import '../entities/activos_viaje.dart';
import '../entities/configuracion_maquinaria.dart';
import '../entities/discrepancia_movimiento.dart';
import '../entities/estado_activo.dart';
import '../entities/movimiento_maquinaria.dart';
import '../entities/persona_movimiento.dart';
import '../entities/propuesta_requerimiento.dart';

abstract class IMaquinariaRepository {
  /// Series, camaroneras y capacidades para el formulario.
  Future<Either<Failure, ConfiguracionMaquinaria>> obtenerConfiguracion();

  /// Personas con ese rol (para elegir quién reporta y quién recibe).
  Future<Either<Failure, List<PersonaMovimiento>>> obtenerPersonalPorRol(String rol);

  /// Último horómetro registrado de la máquina; null si no tiene.
  Future<Either<Failure, double?>> obtenerUltimoHorometro(String serie);

  /// Id nuevo para un movimiento (se usa antes de subir sus archivos).
  String nuevoIdMovimiento();

  /// Sube un archivo del movimiento y devuelve su URL.
  Future<Either<Failure, String>> subirArchivo(
    ArchivoAdjunto archivo, {
    required String movimientoId,
    required String carpeta,
  });

  /// Guarda el movimiento y devuelve el movimiento con su código.
  Future<Either<Failure, MovimientoMaquinaria>> registrarMovimiento(
    MovimientoMaquinaria m,
  );

  /// Movimientos que esperan la confirmación de recepción de ese usuario.
  /// Con `todas` (admin, supervisor) trae las de cualquier designado.
  Future<Either<Failure, List<MovimientoMaquinaria>>> recepcionesPendientes(String uid, {bool todas = false});

  /// Confirma la recepción de un movimiento.
  /// `enNombreDe`: el designado al que sustituye quien confirma (el admin).
  Future<Either<Failure, void>> confirmarRecepcion({
    required String movimientoId,
    required PersonaMovimiento por,
    PersonaMovimiento? enNombreDe,
  });

  /// Estados de los activos que están en una camaronera (los que pueden regresar).
  Future<Either<Failure, List<EstadoActivo>>> obtenerActivosEnCamaronera();

  /// Última salida de cada activo elegido (la que dejó su estado en camaronera).
  Future<Either<Failure, List<MovimientoMaquinaria>>> obtenerSalidasReferencia(
    ActivosViaje activos,
  );

  /// Estado de todos los activos registrados.
  Future<Either<Failure, List<EstadoActivo>>> listarEstadosActivos();

  /// Guarda el estado de un activo.
  Future<Either<Failure, void>> guardarEstadoActivo(EstadoActivo estado);

  /// Marca el activo como disponible o no (con motivo opcional) y deja el cambio en su historial.
  Future<Either<Failure, void>> cambiarDisponibilidadActivo({
    required String serie,
    required TipoActivoMaquinaria tipo,
    required bool disponible,
    required String motivo,
    required PersonaMovimiento por,
  });

  /// Guarda la discrepancia de la recepción (una por movimiento).
  Future<Either<Failure, void>> registrarDiscrepancia(String movimientoId, DiscrepanciaMovimiento d);

  /// Cierra la OT [ticketId] de la discrepancia como validada o rechazada (sin OT: la completa).
  Future<Either<Failure, void>> resolverDiscrepancia({
    required String movimientoId,
    String? ticketId,
    required EstadoDiscrepancia estado,
    required String porNombre,
    required String nota,
  });

  /// Movimientos con discrepancia pendiente de validar.
  Future<Either<Failure, List<MovimientoMaquinaria>>> discrepanciasPendientes();

  /// Retornos donde volvieron menos accesorios de los que salieron (pendientes y revisados).
  Future<Either<Failure, List<MovimientoMaquinaria>>> accesoriosFaltantes();

  /// Logística da por revisados los accesorios faltantes de un retorno.
  Future<Either<Failure, void>> marcarAccesoriosRevisados({
    required String movimientoId,
    required PersonaMovimiento por,
  });

  /// Guarda en el movimiento el requerimiento (OT) generado desde sus hallazgos.
  Future<Either<Failure, void>> registrarRequerimientoGenerado(
    String movimientoId,
    RequerimientoGenerado r,
  );

  /// Movimientos donde esa serie es la máquina, el caracol o el contador
  /// (máximo 100, más recientes primero).
  Future<Either<Failure, List<MovimientoMaquinaria>>> obtenerMovimientosDeActivo(String serie);

  /// Movimientos con fecha entre desde y hasta, ambos días incluidos
  /// (máximo 2000, por fecha ascendente).
  Future<Either<Failure, List<MovimientoMaquinaria>>> obtenerMovimientosEntre(
    DateTime desde,
    DateTime hasta,
  );
}
