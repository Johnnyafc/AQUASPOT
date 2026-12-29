// test/features/maquinaria/salida_maquinaria_cubit_borrador_test.dart
//
// Borrador de la salida y del retorno: se guarda lo llenado, se recupera al volver a abrir la
// pantalla, se descarta a pedido y se borra al registrar.
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/referencia_salida.dart';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/configuracion_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/datos_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/borrador_movimiento_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_personal_por_rol_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_ultimo_horometro_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/registrar_movimiento_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/borrador_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/borrador_usecases.dart';

final DateTime _ahora = DateTime(2026, 12, 1, 8, 30);

const PersonaMovimiento _usuario =
    PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'tecnico');
const PersonaMovimiento _operador =
    PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'operador');

const ConfiguracionMaquinaria _config = ConfiguracionMaquinaria(
  maquinas: ['AQ6', 'AQ8'],
  caracoles: ['CP1'],
  contadores: ['CT1'],
  camaroneras: ['Camaronera Norte'],
  capacidades: CapacidadesMaquinariaService.defecto,
);

ArchivoAdjunto _foto() => ArchivoAdjunto(
      bytes: Uint8List.fromList([1, 2, 3]),
      nombre: 'horometro.jpg',
      tipoContenido: 'image/jpeg',
    );

MovimientoMaquinaria _movimientoRegistrado() => MovimientoMaquinaria(
      id: 'mov-1',
      codigo: 'SAL-00001',
      tipo: TipoMovimiento.salida,
      fecha: _ahora,
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
      horometro: 2631,
      camaronera: 'Camaronera Norte',
      reporta: _usuario,
      recibe: _operador,
      secciones: const [],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: _ahora,
    );

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Config extends _F implements ObtenerConfiguracionMaquinariaUseCase {
  ConfiguracionMaquinaria valor = _config;

  @override
  Future<Either<Failure, ConfiguracionMaquinaria>> call() async => Right(valor);
}

class _Personal extends _F implements ObtenerPersonalPorRolUseCase {
  @override
  Future<Either<Failure, List<PersonaMovimiento>>> call(String rol) async =>
      Right(rol == 'operador' ? [_operador] : [_usuario]);
}

class _Horometro extends _F implements ObtenerUltimoHorometroUseCase {
  final List<String> pedidas = [];

  @override
  Future<Either<Failure, double?>> call(String serie) async {
    pedidas.add(serie);
    return const Right(2500);
  }
}

class _Registrar extends _F implements RegistrarMovimientoUseCase {
  Either<Failure, MovimientoMaquinaria> resultado = Right(_movimientoRegistrado());

  @override
  Future<Either<Failure, MovimientoMaquinaria>> call(
    DatosMovimiento datos, {
    required CapacidadesPorSerie capacidades,
    double? ultimoHorometro,
    required PersonaMovimiento usuario,
    ReferenciaSalida referencia = ReferenciaSalida.vacia,
    DateTime? ahora,
    void Function(int subidos, int total)? alAvanzar,
  }) async =>
      resultado;
}

/// Borradores en memoria (hace de IBorradorRepository).
class _Borradores implements IBorradorRepository {
  final Map<String, BorradorLocal> guardados = {};
  final List<String> eliminados = [];

  @override
  Future<void> guardar(String clave, BorradorLocal borrador) async => guardados[clave] = borrador;

  @override
  Future<BorradorLocal?> obtener(String clave) async => guardados[clave];

  @override
  Future<void> eliminar(String clave) async {
    eliminados.add(clave);
    guardados.remove(clave);
  }
}

/// Juego de fakes; nuevoCubit() arma un cubit nuevo sobre los MISMOS borradores (como volver a
/// abrir la pantalla).
class _Fakes {
  final _Config config = _Config();
  final _Horometro horometro = _Horometro();
  final _Registrar registrar = _Registrar();
  final _Borradores borradores = _Borradores();

  SalidaMaquinariaCubit nuevoCubit({TipoMovimiento tipo = TipoMovimiento.salida}) =>
      SalidaMaquinariaCubit(
        obtenerConfiguracion: config,
        obtenerPersonal: _Personal(),
        obtenerUltimoHorometro: horometro,
        registrar: registrar,
        usuario: _usuario,
        ahora: () => _ahora,
        tipo: tipo,
        guardarBorrador: GuardarBorradorUseCase(borradores),
        obtenerBorrador: ObtenerBorradorUseCase(borradores),
        eliminarBorrador: EliminarBorradorUseCase(borradores),
      );

  String get clave => BorradorMovimientoService.clave(TipoMovimiento.salida, 'u1');
}

/// Llena un poco el formulario de salida y guarda el borrador al instante.
Future<void> _llenarYGuardar(SalidaMaquinariaCubit cubit) async {
  await cubit.cargar();
  await cubit.elegirMaquina('AQ6');
  cubit.cambiarHorometro(2631);
  cubit.ponerFotoHorometro(_foto());
  cubit.cambiarCamaronera('Camaronera Norte');
  cubit.elegirRecibe('u2');
  cubit.cambiarObservaciones('Todo conforme');
  cubit.continuarATarjetas();
  // Un ítem no obligatorio: así el registro posterior no lo vuelve a tocar.
  cubit.responder('mot_estado_aceite_motor', EstadoItem.malEstadoOperativo);
  await cubit.guardarBorradorAhora();
}

void main() {
  group('SalidaMaquinariaCubit · borrador', () {
    test('guardarBorradorAhora: deja lo llenado en el borrador de ese usuario y tipo', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();

      // Act
      await _llenarYGuardar(cubit);

      // Assert
      expect(f.borradores.guardados.keys, [f.clave]);
      expect(f.borradores.guardados[f.clave]!.datos['serieMaquina'], 'AQ6');
      await cubit.close();
    });

    test('guardarBorradorAhora: un formulario vacío no deja borrador', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();

      // Act
      await cubit.guardarBorradorAhora();

      // Assert
      expect(f.borradores.guardados, isEmpty);
      await cubit.close();
    });

    test('cargar: recupera el borrador al volver a abrir la pantalla', () async {
      // Arrange
      final f = _Fakes();
      final primero = f.nuevoCubit();
      await _llenarYGuardar(primero);
      final esperado = primero.state.datos;
      await primero.close();
      final segundo = f.nuevoCubit();

      // Act
      await segundo.cargar();

      // Assert
      expect(segundo.state.datos, esperado);
      expect(segundo.state.vista, Vista.tarjetas);
      expect(segundo.state.borradorRecuperado, isTrue);
      expect(segundo.state.versionFormulario, 1);
      expect(f.horometro.pedidas.last, 'AQ6');
      expect(segundo.state.ultimoHorometro, 2500);
      await segundo.close();
    });

    test('cargar: sin borrador no hay aviso ni cambio de versión', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.borradorRecuperado, isFalse);
      expect(cubit.state.versionFormulario, 0);
      await cubit.close();
    });

    test('cargar: recuerda la sección abierta', () async {
      // Arrange
      final f = _Fakes();
      final primero = f.nuevoCubit();
      await _llenarYGuardar(primero);
      primero.abrirSeccion(SeccionChecklist.hidraulico);
      await primero.guardarBorradorAhora();
      await primero.close();
      final segundo = f.nuevoCubit();

      // Act
      await segundo.cargar();

      // Assert
      expect(segundo.state.vista, Vista.seccion);
      expect(segundo.state.seccionAbierta, SeccionChecklist.hidraulico);
      await segundo.close();
    });

    test('cargar: quita del borrador el activo que ya no está disponible', () async {
      // Arrange
      final f = _Fakes();
      final primero = f.nuevoCubit();
      await _llenarYGuardar(primero);
      await primero.close();
      f.config.valor = const ConfiguracionMaquinaria(
        maquinas: ['AQ8'],
        caracoles: ['CP1'],
        contadores: ['CT1'],
        camaroneras: [],
        capacidades: CapacidadesMaquinariaService.defecto,
      );
      final segundo = f.nuevoCubit();

      // Act
      await segundo.cargar();

      // Assert
      expect(segundo.state.datos.activos.haySeleccion, isFalse);
      expect(segundo.state.datos.horometro, isNull);
      expect(segundo.state.datos.fotoHorometro, isNull);
      expect(segundo.state.vista, Vista.datos);
      expect(segundo.state.datos.observaciones, 'Todo conforme');
      await segundo.close();
    });

    test('cargar: el borrador de la salida no se mezcla con el del retorno', () async {
      // Arrange
      final f = _Fakes();
      final salida = f.nuevoCubit();
      await _llenarYGuardar(salida);
      await salida.close();
      final retorno = f.nuevoCubit(tipo: TipoMovimiento.retorno);

      // Act
      await retorno.cargar();

      // Assert
      expect(retorno.state.borradorRecuperado, isFalse);
      expect(retorno.state.datos.activos.haySeleccion, isFalse);
      await retorno.close();
    });

    test('descartarBorrador: lo borra y deja el formulario como recién abierto', () async {
      // Arrange
      final f = _Fakes();
      final primero = f.nuevoCubit();
      await _llenarYGuardar(primero);
      await primero.close();
      final cubit = f.nuevoCubit();
      await cubit.cargar();

      // Act
      await cubit.descartarBorrador();

      // Assert
      expect(f.borradores.guardados, isEmpty);
      expect(cubit.state.datos.activos.haySeleccion, isFalse);
      expect(cubit.state.datos.observaciones, isEmpty);
      expect(cubit.state.datos.fecha, _ahora);
      expect(cubit.state.datos.reporta, _usuario);
      expect(cubit.state.vista, Vista.datos);
      expect(cubit.state.borradorRecuperado, isFalse);
      expect(cubit.state.versionFormulario, 2);
      await cubit.close();
    });

    test('guardar: al registrar con éxito el borrador se borra y no vuelve', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await _llenarYGuardar(cubit);
      // El borrador existe, pero faltan datos para guardar: se fuerza el éxito del registro.
      expect(f.borradores.guardados, isNotEmpty);

      // Act
      await _completarYGuardar(cubit);
      await cubit.guardarBorradorAhora();

      // Assert
      expect(cubit.state.envio, Envio.exito);
      expect(f.borradores.guardados, isEmpty);
      await cubit.close();
    });

    test('guardar: si el registro falla el borrador se conserva', () async {
      // Arrange
      final f = _Fakes();
      f.registrar.resultado = Left(ServerFailure('Sin conexión'));
      final cubit = f.nuevoCubit();
      await _llenarYGuardar(cubit);

      // Act
      await _completarYGuardar(cubit);

      // Assert
      expect(cubit.state.envio, Envio.error);
      expect(f.borradores.guardados, isNotEmpty);
      await cubit.close();
    });

    test('sin casos de uso de borrador la pantalla funciona igual', () async {
      // Arrange
      final f = _Fakes();
      final cubit = SalidaMaquinariaCubit(
        obtenerConfiguracion: f.config,
        obtenerPersonal: _Personal(),
        obtenerUltimoHorometro: f.horometro,
        registrar: f.registrar,
        usuario: _usuario,
        ahora: () => _ahora,
      );

      // Act
      await cubit.cargar();
      await cubit.elegirMaquina('AQ6');
      await cubit.guardarBorradorAhora();

      // Assert
      expect(cubit.state.carga, Carga.lista);
      expect(f.borradores.guardados, isEmpty);
      await cubit.close();
    });
  });
}

/// Responde todo lo obligatorio de una AQ6 y registra.
Future<void> _completarYGuardar(SalidaMaquinariaCubit cubit) async {
  for (final seccion in cubit.state.secciones) {
    for (final item in seccion.items) {
      cubit.responder(item.id, EstadoItem.buenEstado);
      if (item.conCantidad) cubit.cambiarCantidad(item.id, 2);
    }
  }
  await cubit.guardar();
}
