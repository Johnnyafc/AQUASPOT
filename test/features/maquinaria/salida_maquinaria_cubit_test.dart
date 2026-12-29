// test/features/maquinaria/salida_maquinaria_cubit_test.dart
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
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_catalogo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_personal_por_rol_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_ultimo_horometro_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/registrar_movimiento_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

final DateTime _ahora = DateTime(2026, 11, 26, 8, 30);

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

/// Nombre del obligatorio de hidráulico, tal como lo arma el catálogo.
final String _nombreNivelAceite = ChecklistMaquinariaCatalogo.items
    .firstWhere((item) => item.id == 'hid_nivel_aceite')
    .nombre;

ArchivoAdjunto _foto() => ArchivoAdjunto(
      bytes: Uint8List.fromList([1, 2, 3]),
      nombre: 'horometro.jpg',
      tipoContenido: 'image/jpeg',
    );

ArchivoAdjunto _evidencia(String nombre) => ArchivoAdjunto(
      bytes: Uint8List.fromList([9]),
      nombre: nombre,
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

/// Carga la pantalla y deja lista la parte logística de una AQ6.
Future<void> _logisticaValida(SalidaMaquinariaCubit cubit) async {
  await cubit.cargar();
  await cubit.elegirMaquina('AQ6');
  cubit.cambiarHorometro(2631);
  cubit.ponerFotoHorometro(_foto());
  cubit.cambiarCamaronera('Camaronera Norte');
  cubit.elegirRecibe('u2');
}

/// Responde los obligatorios de una AQ6 (las extensiones con cantidad 2).
/// [omitir] es el id que se deja sin responder.
void _responderObligatoriosAq6(SalidaMaquinariaCubit cubit, {String? omitir}) {
  for (final seccion in cubit.state.secciones) {
    for (final item in seccion.items) {
      if (item.id == omitir) continue;
      cubit.responder(item.id, EstadoItem.buenEstado);
      if (item.conCantidad) cubit.cambiarCantidad(item.id, 2);
    }
  }
}

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeObtenerConfiguracion extends _F implements ObtenerConfiguracionMaquinariaUseCase {
  Either<Failure, ConfiguracionMaquinaria> resultado = Right(_config);

  @override
  Future<Either<Failure, ConfiguracionMaquinaria>> call() async => resultado;
}

class _FakeObtenerPersonal extends _F implements ObtenerPersonalPorRolUseCase {
  final Map<String, List<PersonaMovimiento>> porRol = {
    'tecnico': [_usuario],
    'operador': [_operador],
  };

  @override
  Future<Either<Failure, List<PersonaMovimiento>>> call(String rol) async =>
      Right(porRol[rol] ?? <PersonaMovimiento>[]);
}

class _FakeObtenerUltimoHorometro extends _F implements ObtenerUltimoHorometroUseCase {
  double? valor;
  final List<String> seriesPedidas = [];

  @override
  Future<Either<Failure, double?>> call(String serie) async {
    seriesPedidas.add(serie);
    return Right(valor);
  }
}

class _FakeRegistrar extends _F implements RegistrarMovimientoUseCase {
  int llamadas = 0;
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
  }) async {
    llamadas++;
    return resultado;
  }
}

/// Juego de fakes de una prueba; nuevoCubit() arma el cubit con ellos.
class _Fakes {
  final _FakeObtenerConfiguracion config = _FakeObtenerConfiguracion();
  final _FakeObtenerPersonal personal = _FakeObtenerPersonal();
  final _FakeObtenerUltimoHorometro horometro = _FakeObtenerUltimoHorometro();
  final _FakeRegistrar registrar = _FakeRegistrar();

  SalidaMaquinariaCubit nuevoCubit() => SalidaMaquinariaCubit(
        obtenerConfiguracion: config,
        obtenerPersonal: personal,
        obtenerUltimoHorometro: horometro,
        registrar: registrar,
        usuario: _usuario,
        ahora: () => _ahora,
      );
}

void main() {
  group('SalidaMaquinariaCubit', () {
    test('cargar: carga bien', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.carga, Carga.lista);
      expect(cubit.state.tecnicos, [_usuario]);
      expect(cubit.state.operadores, [_operador]);
      expect(cubit.state.config, _config);
      expect(cubit.state.datos.fecha, _ahora);
      expect(cubit.state.datos.reporta, _usuario);
    });

    test('cargar: falla la configuración', () async {
      // Arrange
      final f = _Fakes();
      f.config.resultado = Left(ServerFailure('No se pudo leer la configuración'));
      final cubit = f.nuevoCubit();

      // Act
      await cubit.cargar();

      // Assert
      expect(cubit.state.carga, Carga.error);
      expect(cubit.state.mensajeError, 'No se pudo leer la configuración');
    });

    test('elegirMaquina: busca el último horómetro', () async {
      // Arrange
      final f = _Fakes();
      f.horometro.valor = 2618;
      final cubit = f.nuevoCubit();

      // Act
      await cubit.elegirMaquina('AQ6');

      // Assert
      expect(cubit.state.ultimoHorometro, 2618);
      expect(f.horometro.seriesPedidas, ['AQ6']);
    });

    test('elegirMaquina: al quitarla limpia horómetro y foto', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.elegirMaquina('AQ6');
      cubit.cambiarHorometro(2631);
      cubit.ponerFotoHorometro(_foto());

      // Act
      await cubit.elegirMaquina(null);

      // Assert
      expect(cubit.state.datos.horometro, isNull);
      expect(cubit.state.datos.fotoHorometro, isNull);
    });

    test('secciones: máquina AQ6 sin caracol', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();

      // Act
      await cubit.elegirMaquina('AQ6');

      // Assert
      expect(cubit.state.secciones.map((s) => s.seccion).toList(), [
        SeccionChecklist.hidraulico,
        SeccionChecklist.electrico,
        SeccionChecklist.motorDiesel,
        SeccionChecklist.mecanico,
        SeccionChecklist.accesorios,
      ]);
    });

    test('secciones: AQ8 con caracol y contador', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();

      // Act
      await cubit.elegirMaquina('AQ8');
      cubit.elegirCaracol('CP1');
      cubit.elegirContador('CT1');

      // Assert
      expect(
        cubit.state.secciones.map((s) => s.seccion).toList(),
        containsAll([
          SeccionChecklist.neumatico,
          SeccionChecklist.caracolYChute,
          SeccionChecklist.contador,
        ]),
      );
    });

    test('continuarATarjetas: datos incompletos', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();

      // Act
      cubit.continuarATarjetas();

      // Assert
      expect(cubit.state.vista, Vista.datos);
      expect(cubit.state.erroresDatos, isNotEmpty);
    });

    test('continuarATarjetas: datos logísticos válidos', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await _logisticaValida(cubit);

      // Act
      cubit.continuarATarjetas();

      // Assert
      expect(cubit.state.vista, Vista.tarjetas);
    });

    test('responder: marca el estado', () {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();

      // Act
      cubit.responder('hid_nivel_aceite', EstadoItem.malEstadoOperativo);

      // Assert
      expect(
        cubit.state.datos.respuestas['hid_nivel_aceite']?.estado,
        EstadoItem.malEstadoOperativo,
      );
    });

    test('responder: tocar el mismo estado lo deja sin responder', () {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      cubit.responder('hid_nivel_aceite', EstadoItem.buenEstado);

      // Act
      cubit.responder('hid_nivel_aceite', EstadoItem.buenEstado);

      // Assert
      expect(cubit.state.datos.respuestas['hid_nivel_aceite']?.estado, isNull);
    });

    test('cambiarCantidad y comentario: se guardan', () {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();

      // Act
      cubit.cambiarCantidad('acc_extensiones_hidraulicas', 2);
      cubit.cambiarComentario('acc_extensiones_hidraulicas', 'Faltan dos piezas');

      // Assert
      final respuesta = cubit.state.datos.respuestas['acc_extensiones_hidraulicas'];
      expect(respuesta?.cantidad, 2);
      expect(respuesta?.comentario, 'Faltan dos piezas');
    });

    test('agregarEvidencia y quitarEvidencia: suman y quitan por índice', () {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      final primera = _evidencia('fuga-1.jpg');
      final segunda = _evidencia('fuga-2.jpg');

      // Act
      cubit.agregarEvidencia('hid_fugas_aceite', primera);
      cubit.agregarEvidencia('hid_fugas_aceite', segunda);

      // Assert
      expect(
        cubit.state.datos.respuestas['hid_fugas_aceite']?.evidencias,
        [primera, segunda],
      );

      // Act
      cubit.quitarEvidencia('hid_fugas_aceite', 0);

      // Assert
      expect(cubit.state.datos.respuestas['hid_fugas_aceite']?.evidencias, [segunda]);
    });

    test('puedeGuardar: falta un obligatorio', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await _logisticaValida(cubit);
      _responderObligatoriosAq6(cubit, omitir: 'hid_nivel_aceite');

      // Assert
      expect(cubit.state.puedeGuardar, isFalse);
      expect(
        cubit.state.faltantes.any((mensaje) => mensaje.contains(_nombreNivelAceite)),
        isTrue,
      );
    });

    test('puedeGuardar: todos los obligatorios', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await _logisticaValida(cubit);
      _responderObligatoriosAq6(cubit);

      // Assert
      expect(cubit.state.puedeGuardar, isTrue);
    });

    test('guardar: no hace nada si no puede guardar', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await cubit.cargar();

      // Act
      await cubit.guardar();

      // Assert
      expect(f.registrar.llamadas, 0);
    });

    test('guardar: éxito', () async {
      // Arrange
      final f = _Fakes();
      final cubit = f.nuevoCubit();
      await _logisticaValida(cubit);
      _responderObligatoriosAq6(cubit);

      // Act
      await cubit.guardar();

      // Assert
      expect(cubit.state.envio, Envio.exito);
      expect(cubit.state.registrado?.codigo, 'SAL-00001');
    });

    test('guardar: falla', () async {
      // Arrange
      final f = _Fakes();
      f.registrar.resultado = Left(ServerFailure('No se pudo registrar la salida'));
      final cubit = f.nuevoCubit();
      await _logisticaValida(cubit);
      _responderObligatoriosAq6(cubit);

      // Act
      await cubit.guardar();

      // Assert
      expect(cubit.state.envio, Envio.error);
      expect(cubit.state.mensajeEnvio, 'No se pudo registrar la salida');
    });
  });
}
