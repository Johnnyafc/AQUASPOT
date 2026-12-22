// lib/features/maquinaria/data/repositories/maquinaria_repository_impl.dart
//
// Implementa IMaquinariaRepository sobre el datasource (Firestore y Storage) y
// el catálogo de series de mantenimiento. Convierte las excepciones en Failure.

import 'package:dartz/dartz.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/catalogo_activos_mantenimiento_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/formulario_mantenimiento_service.dart';

import '../../domain/entities/activos_viaje.dart';
import '../../domain/entities/configuracion_maquinaria.dart';
import '../../domain/entities/discrepancia_movimiento.dart';
import '../../domain/entities/estado_activo.dart';
import '../../domain/services/camaroneras_maquinaria_service.dart';
import '../../domain/entities/movimiento_maquinaria.dart';
import '../../domain/entities/persona_movimiento.dart';
import '../../domain/entities/propuesta_requerimiento.dart';
import '../../domain/repositories/maquinaria_repository.dart';
import '../../domain/services/activos_maquinaria_service.dart';
import '../../domain/services/capacidades_maquinaria_service.dart';
import '../datasources/maquinaria_remote_datasource.dart';

class MaquinariaRepositoryImpl implements IMaquinariaRepository {
  final MaquinariaRemoteDataSource dataSource;
  final ICatalogoActivosMantenimientoRepository catalogoActivos;

  MaquinariaRepositoryImpl({required this.dataSource, required this.catalogoActivos});

  @override
  Future<Either<Failure, ConfiguracionMaquinaria>> obtenerConfiguracion() async {
    final catalogo = await catalogoActivos.obtener();
    return catalogo.fold<Future<Either<Failure, ConfiguracionMaquinaria>>>(
      (fallo) async => Left(fallo),
      (leido) => _seguro(() async {
        final series = FormularioMantenimientoService.combinarCatalogo(leido);
        final camaroneras = CamaronerasMaquinariaService.unir(
          await dataSource.camaroneras(),
          await dataSource.camaronerasMaquinaria(),
        );
        final capacidades = await dataSource.leerCapacidades();
        return ConfiguracionMaquinaria(
          maquinas: ActivosMaquinariaService.maquinas(series),
          caracoles: ActivosMaquinariaService.caracoles(series),
          contadores: ActivosMaquinariaService.contadores(series),
          camaroneras: camaroneras,
          capacidades: CapacidadesMaquinariaService.combinar(capacidades),
        );
      }),
    );
  }

  @override
  Future<Either<Failure, List<PersonaMovimiento>>> obtenerPersonalPorRol(String rol) =>
      _seguro(() => dataSource.personalPorRol(rol));

  @override
  Future<Either<Failure, double?>> obtenerUltimoHorometro(String serie) =>
      _seguro(() => dataSource.ultimoHorometro(serie));

  @override
  String nuevoIdMovimiento() => dataSource.nuevoId();

  @override
  Future<Either<Failure, String>> subirArchivo(
    ArchivoAdjunto archivo, {
    required String movimientoId,
    required String carpeta,
  }) =>
      _seguro(() => dataSource.subir(archivo, movimientoId: movimientoId, carpeta: carpeta));

  @override
  Future<Either<Failure, MovimientoMaquinaria>> registrarMovimiento(MovimientoMaquinaria m) =>
      _seguro(() => dataSource.registrar(m));

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> recepcionesPendientes(String uid, {bool todas = false}) =>
      _seguro(() => dataSource.pendientes(uid, todas: todas));

  @override
  Future<Either<Failure, void>> confirmarRecepcion({
    required String movimientoId,
    required PersonaMovimiento por,
    PersonaMovimiento? enNombreDe,
  }) =>
      _seguro(() => dataSource.confirmar(movimientoId: movimientoId, por: por, enNombreDe: enNombreDe));

  @override
  Future<Either<Failure, void>> registrarDiscrepancia(String movimientoId, DiscrepanciaMovimiento d) =>
      _seguro(() => dataSource.reportarDiscrepancia(movimientoId, d));

  @override
  Future<Either<Failure, void>> resolverDiscrepancia({
    required String movimientoId,
    String? ticketId,
    required EstadoDiscrepancia estado,
    required String porNombre,
    required String nota,
  }) =>
      _seguro(() => dataSource.resolverDiscrepancia(
            movimientoId: movimientoId,
            ticketId: ticketId,
            estado: estado,
            porNombre: porNombre,
            nota: nota,
          ));

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> discrepanciasPendientes() =>
      _seguro(() => dataSource.discrepanciasPendientes());

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> accesoriosFaltantes() =>
      _seguro(() => dataSource.accesoriosFaltantes());

  @override
  Future<Either<Failure, void>> marcarAccesoriosRevisados({
    required String movimientoId,
    required PersonaMovimiento por,
  }) =>
      _seguro(() => dataSource.marcarAccesoriosRevisados(movimientoId: movimientoId, por: por));

  @override
  Future<Either<Failure, List<EstadoActivo>>> obtenerActivosEnCamaronera() =>
      _seguro(() => dataSource.activosEnCamaronera());

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> obtenerSalidasReferencia(
    ActivosViaje activos,
  ) {
    return _seguro(() => dataSource.salidasReferencia(activos));
  }

  @override
  Future<Either<Failure, List<EstadoActivo>>> listarEstadosActivos() =>
      _seguro(() => dataSource.estados());

  @override
  Future<Either<Failure, void>> guardarEstadoActivo(EstadoActivo estado) =>
      _seguro(() => dataSource.guardarEstado(estado));

  @override
  Future<Either<Failure, void>> cambiarDisponibilidadActivo({
    required String serie,
    required TipoActivoMaquinaria tipo,
    required bool disponible,
    required String motivo,
    required PersonaMovimiento por,
  }) =>
      _seguro(() => dataSource.cambiarDisponibilidad(
            serie: serie,
            tipo: tipo,
            disponible: disponible,
            motivo: motivo,
            por: por,
          ));

  @override
  Future<Either<Failure, void>> registrarRequerimientoGenerado(
    String movimientoId,
    RequerimientoGenerado r,
  ) =>
      _seguro(() => dataSource.registrarRequerimientoGenerado(movimientoId, r));

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> obtenerMovimientosDeActivo(String serie) =>
      _seguro(() => dataSource.movimientosDeActivo(serie));

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> obtenerMovimientosEntre(
    DateTime desde,
    DateTime hasta,
  ) =>
      _seguro(() => dataSource.movimientosEntre(desde, hasta));

  /// Ejecuta la operación y traduce sus errores: ValidacionMaquinariaException
  /// pasa como ValidationFailure; Firebase y cualquier otro error, como ServerFailure.
  Future<Either<Failure, T>> _seguro<T>(Future<T> Function() operacion) async {
    try {
      return Right(await operacion());
    } on ValidacionMaquinariaException catch (e) {
      return Left(ValidationFailure(e.mensaje));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
