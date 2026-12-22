// lib/features/maquinaria/data/datasources/maquinaria_remote_datasource.dart
//
// Contrato de acceso remoto de maquinaria (Firestore y Storage). Lo implementa
// MaquinariaRemoteDataSourceImpl; el repositorio no conoce Firebase.

import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

import '../../domain/entities/activos_viaje.dart';
import '../../domain/entities/discrepancia_movimiento.dart';
import '../../domain/entities/estado_activo.dart';
import '../../domain/entities/movimiento_maquinaria.dart';
import '../../domain/entities/persona_movimiento.dart';
import '../../domain/entities/propuesta_requerimiento.dart';

/// El registro se rechazó por una regla de negocio (p. ej. horómetro menor al
/// último registrado). El repositorio lo convierte en ValidationFailure.
class ValidacionMaquinariaException implements Exception {
  final String mensaje;

  const ValidacionMaquinariaException(this.mensaje);
}

abstract class MaquinariaRemoteDataSource {
  /// Documento catalogos/capacidades_maquinaria; null si no existe.
  Future<Map<String, dynamic>?> leerCapacidades();

  /// Usuarios con ese rol, ordenados por nombre.
  Future<List<PersonaMovimiento>> personalPorRol(String rol);

  /// Nombres de camaroneras de sectores_asistencia, sin repetidos y ordenados.
  Future<List<String>> camaroneras();

  /// Catálogo propio de camaroneras de Maquinaria (catalogos/camaroneras_maquinaria, campo
  /// `nombres`); vacío si el documento aún no existe.
  Future<List<String>> camaronerasMaquinaria();

  /// Último horómetro de la máquina (estado_maquinaria); null si no tiene.
  Future<double?> ultimoHorometro(String serie);

  /// Id nuevo para un movimiento.
  String nuevoId();

  /// Sube un archivo a `maquinaria/<movimientoId>/<carpeta>/` y devuelve su URL.
  Future<String> subir(
    ArchivoAdjunto archivo, {
    required String movimientoId,
    required String carpeta,
  });

  /// Transacción: valida el horómetro, asigna el código MOV-, guarda el
  /// movimiento y el estado de cada activo. Devuelve el movimiento con su código.
  Future<MovimientoMaquinaria> registrar(MovimientoMaquinaria m);

  /// Movimientos pendientes de confirmar por ese usuario (máximo 50).
  /// Con `todas` trae las de cualquier designado (admin, supervisor).
  Future<List<MovimientoMaquinaria>> pendientes(String uid, {bool todas = false});

  /// Confirma la recepción: solo toca confirmacion y actualizadoEn.
  Future<void> confirmar({
    required String movimientoId,
    required PersonaMovimiento por,
    PersonaMovimiento? enNombreDe,
  });

  /// Guarda la discrepancia del movimiento (solo si no hay una y no está confirmado).
  Future<void> reportarDiscrepancia(String movimientoId, DiscrepanciaMovimiento d);

  /// Cierra la OT [ticketId] de la discrepancia (sin OT: la completa): validada o rechazada,
  /// con quién y cuándo. El estado general se recalcula con las OT.
  Future<void> resolverDiscrepancia({
    required String movimientoId,
    String? ticketId,
    required EstadoDiscrepancia estado,
    required String porNombre,
    required String nota,
  });

  /// Movimientos con discrepancia pendiente de validar (máximo 50).
  Future<List<MovimientoMaquinaria>> discrepanciasPendientes();

  /// Retornos con accesorios faltantes: todos los pendientes y los 50 revisados más recientes.
  Future<List<MovimientoMaquinaria>> accesoriosFaltantes();

  /// Marca la revisión de Logística; falla si ya estaba revisada.
  Future<void> marcarAccesoriosRevisados({
    required String movimientoId,
    required PersonaMovimiento por,
  });

  /// Estados de los activos que están en una camaronera (ubicacion == camaronera).
  Future<List<EstadoActivo>> activosEnCamaronera();

  /// Última salida de cada serie: estado -> ultimoMovimientoId -> movimiento. Se omiten las
  /// series sin estado, sin id o cuyo movimiento no sea de salida; sin repetidos por id.
  Future<List<MovimientoMaquinaria>> salidasReferencia(ActivosViaje activos);

  /// Estado de todos los activos, ordenados por serie.
  Future<List<EstadoActivo>> estados();

  /// Guarda el estado de un activo sin pisar lo que no trae; la camaronera se borra si es
  /// null y actualizadoEn lo pone el servidor.
  Future<void> guardarEstado(EstadoActivo e);

  /// Fija disponible / motivo / quién / cuándo en el estado del activo (sin tocar su
  /// ubicación ni actualizadoEn) y agrega el cambio a `disponibilidadHistorial`.
  Future<void> cambiarDisponibilidad({
    required String serie,
    required TipoActivoMaquinaria tipo,
    required bool disponible,
    required String motivo,
    required PersonaMovimiento por,
  });

  /// Guarda en el movimiento el requerimiento generado: solo toca
  /// requerimientosGenerados y actualizadoEn.
  Future<void> registrarRequerimientoGenerado(String movimientoId, RequerimientoGenerado r);

  /// Movimientos donde esa serie es la máquina, el caracol o el contador: tres
  /// consultas de igualdad, sin repetidos por id, por creadoEn descendente (máximo 100).
  Future<List<MovimientoMaquinaria>> movimientosDeActivo(String serie);

  /// Movimientos con fecha entre desde y hasta (días incluidos): una consulta por
  /// rango de fecha, ordenada por fecha ascendente en memoria (máximo 2000).
  Future<List<MovimientoMaquinaria>> movimientosEntre(DateTime desde, DateTime hasta);
}
