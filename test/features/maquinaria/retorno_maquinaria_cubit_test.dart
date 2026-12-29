// test/features/maquinaria/retorno_maquinaria_cubit_test.dart
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/referencia_salida.dart';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/configuracion_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/datos_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_activos_en_camaronera_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_personal_por_rol_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_salidas_referencia_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_ultimo_horometro_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/registrar_movimiento_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

final DateTime _ahora = DateTime(2026, 11, 26, 8, 30);

/// Quien usa la pantalla: operador, así que reporta por defecto en el retorno.
const PersonaMovimiento _usuario =
    PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'operador');

/// Técnico que recibe el activo en el retorno.
const PersonaMovimiento _tecnico =
    PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'tecnico');

const ConfiguracionMaquinaria _config = ConfiguracionMaquinaria(
  maquinas: ['AQ6', 'AQ8'],
  caracoles: ['CP1'],
  contadores: ['CT1'],
  camaroneras: ['Camaronera Norte', 'EXPALSA', 'SONGA'],
  capacidades: CapacidadesMaquinariaService.defecto,
);

ArchivoAdjunto _foto() => ArchivoAdjunto(
      bytes: Uint8List.fromList([1, 2, 3]),
      nombre: 'horometro.jpg',
      tipoContenido: 'image/jpeg',
    );

/// Estado de un activo; por defecto una máquina en camaronera 'Camaronera Norte'.
EstadoActivo _estado(
  String serie, {
  TipoActivoMaquinaria tipo = TipoActivoMaquinaria.maquina,
  UbicacionActivo ubicacion = UbicacionActivo.camaronera,
  String? camaronera = 'Camaronera Norte',
}) =>
    EstadoActivo(
      serie: serie,
      tipo: tipo,
      ubicacion: ubicacion,
      camaronera: camaronera,
    );

/// Salida anterior con las secciones dadas; la camaronera de la salida es EXPALSA.
MovimientoMaquinaria _salida({
  required ActivosViaje activos,
  required List<SeccionInspeccion> secciones,
}) =>
    MovimientoMaquinaria(
      id: 'mov-salida-1',
      codigo: 'SAL-00001',
      tipo: TipoMovimiento.salida,
      fecha: DateTime(2026, 11, 20),
      activos: activos,
      camaronera: 'EXPALSA',
      reporta: _usuario,
      recibe: _tecnico,
      secciones: secciones,
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: DateTime(2026, 11, 20),
    );

/// Salida de una AQ6 con el hidráulico en mal estado (fugas de aceite).
MovimientoMaquinaria _salidaHidraulicoMal() => _salida(
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
      secciones: [
        SeccionInspeccion(
          seccion: SeccionChecklist.hidraulico,
          items: [
            ItemInspeccion(
              itemId: 'hid_fugas_aceite',
              nombre: 'Fugas de aceite',
              estado: EstadoItem.malEstadoOperativo,
            ),
          ],
        ),
      ],
    );

/// Salida de una AQ6 en la que las extensiones salieron en [cantidad].
MovimientoMaquinaria _salidaConAccesorios(int cantidad) => _salida(
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
      secciones: [
        SeccionInspeccion(
          seccion: SeccionChecklist.accesorios,
          items: [
            ItemInspeccion(
              itemId: 'acc_extensiones_hidraulicas',
              nombre: 'Extensiones hidráulicas',
              estado: EstadoItem.buenEstado,
              cantidad: cantidad,
            ),
          ],
        ),
      ],
    );

/// Responde los obligatorios de una AQ6 (las extensiones con cantidad 2).
void _responderObligatoriosAq6(SalidaMaquinariaCubit cubit, {String? omitir}) {
  for (final seccion in cubit.state.secciones) {
    for (final item in seccion.items) {
      if (item.id == omitir) continue;
      cubit.responder(item.id, EstadoItem.buenEstado);
      if (item.conCantidad) cubit.cambiarCantidad(item.id, 2);
    }
  }
}

/// Cubit de retorno con una AQ6 en camaronera EXPALSA y su salida (hidráulico en mal estado).
Future<SalidaMaquinariaCubit> _cubitConReferenciaMal(_Fakes f) async {
  f.listar.resultado = Right([_estado('AQ6', camaronera: 'EXPALSA')]);
  f.referencia.resultado = Right([_salidaHidraulicoMal()]);
  final cubit = f.nuevoCubit();
  await cubit.cargar();
  await cubit.elegirMaquina('AQ6');
  return cubit;
}

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeObtenerConfiguracion extends _F implements ObtenerConfiguracionMaquinariaUseCase {
  @override
  Future<Either<Failure, ConfiguracionMaquinaria>> call() async => Right(_config);
}

class _FakeObtenerPersonal extends _F implements ObtenerPersonalPorRolUseCase {
  Map<String, List<PersonaMovimiento>> porRol = {
    'tecnico': [_tecnico],
    'operador': [_usuario],
  };

  @override
  Future<Either<Failure, List<PersonaMovimiento>>> call(String rol) async =>
      Right(porRol[rol] ?? <PersonaMovimiento>[]);
}

class _FakeObtenerUltimoHorometro extends _F implements ObtenerUltimoHorometroUseCase {
  @override
  Future<Either<Failure, double?>> call(String serie) async => const Right(null);
}

class _FakeRegistrar extends _F implements RegistrarMovimientoUseCase {
  DatosMovimiento? ultimosDatos;
  ReferenciaSalida? ultimaReferencia;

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
    ultimosDatos = datos;
    ultimaReferencia = referencia;
    return Right(_salida(activos: const ActivosViaje(serieMaquina: 'AQ6'), secciones: const []));
  }
}

class _FakeListarEnCamaronera extends _F implements ListarActivosEnCamaroneraUseCase {
  Either<Failure, List<EstadoActivo>> resultado = Right(<EstadoActivo>[]);
  int llamadas = 0;

  @override
  Future<Either<Failure, List<EstadoActivo>>> call() async {
    llamadas++;
    return resultado;
  }
}

class _FakeObtenerSalidasReferencia extends _F implements ObtenerSalidasReferenciaUseCase {
  Either<Failure, List<MovimientoMaquinaria>> resultado = Right(<MovimientoMaquinaria>[]);
  int llamadas = 0;

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> call(ActivosViaje activos) async {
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
  final _FakeListarEnCamaronera listar = _FakeListarEnCamaronera();
  final _FakeObtenerSalidasReferencia referencia = _FakeObtenerSalidasReferencia();

  SalidaMaquinariaCubit nuevoCubit({TipoMovimiento tipo = TipoMovimiento.retorno}) =>
      SalidaMaquinariaCubit(
        obtenerConfiguracion: config,
        obtenerPersonal: personal,
        obtenerUltimoHorometro: horometro,
        registrar: registrar,
        usuario: _usuario,
        ahora: () => _ahora,
        tipo: tipo,
        listarEnCamaronera: listar,
        obtenerSalidasReferencia: referencia,
      );
}

void main() {
  group('SalidaMaquinariaCubit retorno', () {
    group('cargar', () {
      test('cargar: retorno lista estados y tipo', () async {
        // Arrange
        final f = _Fakes();
        f.listar.resultado = Right([
          _estado('AQ6', camaronera: 'Camaronera Norte'),
          _estado('CP1', tipo: TipoActivoMaquinaria.caracol, camaronera: 'Camaronera Norte'),
        ]);
        final cubit = f.nuevoCubit();

        // Act
        await cubit.cargar();

        // Assert
        expect(cubit.state.carga, Carga.lista);
        expect(cubit.state.datos.tipo, TipoMovimiento.retorno);
        expect(cubit.state.estados, hasLength(2));
      });

      test('cargar: reporta = usuario si es operador', () async {
        // Arrange
        final f = _Fakes();
        final cubit = f.nuevoCubit();

        // Act
        await cubit.cargar();

        // Assert
        expect(cubit.state.datos.reporta?.uid, _usuario.uid);
      });

      test('cargar: usuario técnico no queda de reporta', () async {
        // Arrange
        final f = _Fakes();
        f.personal.porRol = {
          'tecnico': [_usuario],
          'operador': [_tecnico],
        };
        final cubit = f.nuevoCubit();

        // Act
        await cubit.cargar();

        // Assert
        expect(cubit.state.datos.reporta, isNull);
      });

      test('cargar: falla al listar activos', () async {
        // Arrange
        final f = _Fakes();
        f.listar.resultado =
            Left(ServerFailure('No se pudieron leer los activos en camaronera'));
        final cubit = f.nuevoCubit();

        // Act
        await cubit.cargar();

        // Assert
        expect(cubit.state.carga, Carga.error);
        expect(cubit.state.mensajeError, 'No se pudieron leer los activos en camaronera');
      });

      test('cargar: la salida no llama a los casos de retorno', () async {
        // Arrange
        final f = _Fakes();
        final cubit = f.nuevoCubit(tipo: TipoMovimiento.salida);

        // Act
        await cubit.cargar();

        // Assert
        expect(f.listar.llamadas, 0);
        expect(f.referencia.llamadas, 0);
      });
    });

    group('candidatos', () {
      test('candidatos: retorno: reporta = operadores, recibe = técnicos', () async {
        // Arrange
        final f = _Fakes();
        final cubit = f.nuevoCubit();
        await cubit.cargar();

        // Act
        final reporta = cubit.state.candidatosReporta;
        final recibe = cubit.state.candidatosRecibe;

        // Assert
        expect(reporta, cubit.state.operadores);
        expect(recibe, cubit.state.tecnicos);
      });

      test('candidatos: salida: al revés', () async {
        // Arrange
        final f = _Fakes();
        final cubit = f.nuevoCubit(tipo: TipoMovimiento.salida);
        await cubit.cargar();

        // Act
        final reporta = cubit.state.candidatosReporta;

        // Assert
        expect(reporta, cubit.state.tecnicos);
      });
    });

    group('opcionesRetorno', () {
      test('opcionesRetorno: solo activos en camaronera', () async {
        // Arrange
        final f = _Fakes();
        f.listar.resultado = Right([
          _estado('AQ6', camaronera: 'Camaronera Norte'),
          _estado('AQ8', ubicacion: UbicacionActivo.taller, camaronera: null),
        ]);
        final cubit = f.nuevoCubit();
        await cubit.cargar();

        // Act
        final opciones = cubit.state.opcionesRetorno;

        // Assert
        expect(opciones.maquinas, ['AQ6']);
      });
    });

    group('elegirMaquina', () {
      test('elegirMaquina: carga la referencia y la camaronera', () async {
        // Arrange
        final f = _Fakes();
        f.listar.resultado = Right([_estado('AQ6', camaronera: 'EXPALSA')]);
        f.referencia.resultado = Right([_salidaHidraulicoMal()]);
        final cubit = f.nuevoCubit();
        await cubit.cargar();

        // Act
        await cubit.elegirMaquina('AQ6');

        // Assert
        expect(
          cubit.state.referencia.estadoDe('hid_fugas_aceite'),
          EstadoItem.malEstadoOperativo,
        );
        expect(cubit.state.datos.camaronera, 'EXPALSA');
      });

      test('elegirMaquina: quitarla limpia la referencia', () async {
        // Arrange
        final f = _Fakes();
        final cubit = await _cubitConReferenciaMal(f);
        expect(cubit.state.referencia.estaVacia, isFalse); // precondición: hay referencia

        // Act
        await cubit.elegirMaquina(null);

        // Assert
        expect(cubit.state.referencia.estaVacia, isTrue);
      });
    });

    group('responder', () {
      test('responder: no deja mejorar', () async {
        // Arrange
        final f = _Fakes();
        final cubit = await _cubitConReferenciaMal(f);
        expect(
          cubit.state.referencia.estadoDe('hid_fugas_aceite'),
          EstadoItem.malEstadoOperativo,
        ); // precondición: salió en mal estado

        // Act
        cubit.responder('hid_fugas_aceite', EstadoItem.buenEstado);

        // Assert
        expect(cubit.state.datos.respuestas['hid_fugas_aceite']?.estado, isNull);
      });

      test('responder: deja empeorar', () async {
        // Arrange
        final f = _Fakes();
        final cubit = await _cubitConReferenciaMal(f);
        expect(
          cubit.state.referencia.estadoDe('hid_fugas_aceite'),
          EstadoItem.malEstadoOperativo,
        ); // precondición: salió en mal estado

        // Act
        cubit.responder('hid_fugas_aceite', EstadoItem.noOperativo);

        // Assert
        expect(
          cubit.state.datos.respuestas['hid_fugas_aceite']?.estado,
          EstadoItem.noOperativo,
        );
      });
    });

    group('cambiarCamaronera', () {
      test('cambiarCamaronera: se ignora en retorno', () async {
        // Arrange
        final f = _Fakes();
        final cubit = await _cubitConReferenciaMal(f);

        // Act
        cubit.cambiarCamaronera('OTRA');

        // Assert
        expect(cubit.state.datos.camaronera, 'EXPALSA');
      });
    });

    group('continuarATarjetas', () {
      test('continuarATarjetas: camaroneras distintas', () async {
        // Arrange
        final f = _Fakes();
        f.listar.resultado = Right([
          _estado('AQ6', camaronera: 'EXPALSA'),
          _estado('CP1', tipo: TipoActivoMaquinaria.caracol, camaronera: 'SONGA'),
        ]);
        final cubit = f.nuevoCubit();
        await cubit.cargar();
        await cubit.elegirMaquina('AQ6');
        cubit.elegirCaracol('CP1');

        // Act
        cubit.continuarATarjetas();

        // Assert
        expect(cubit.state.vista, Vista.datos);
        expect(
          cubit.state.erroresDatos,
          contains('Los activos elegidos están en camaroneras distintas.'),
        );
      });
    });

    group('avisosAccesorios', () {
      test('avisosAccesorios: salieron 4 y vuelven 3', () async {
        // Arrange
        final f = _Fakes();
        f.listar.resultado = Right([_estado('AQ6', camaronera: 'EXPALSA')]);
        f.referencia.resultado = Right([_salidaConAccesorios(4)]);
        final cubit = f.nuevoCubit();
        await cubit.cargar();
        await cubit.elegirMaquina('AQ6');
        cubit.cambiarCantidad('acc_extensiones_hidraulicas', 3);

        // Act
        final avisos = cubit.state.avisosAccesorios;

        // Assert
        expect(avisos, ['Extensiones hidráulicas: salieron 4 y vuelven 3.']);
      });
    });

    group('guardar', () {
      test('guardar: registra con tipo retorno', () async {
        // Arrange
        final f = _Fakes();
        f.listar.resultado = Right([_estado('AQ6', camaronera: 'Camaronera Norte')]);
        final cubit = f.nuevoCubit();
        await cubit.cargar();
        await cubit.elegirMaquina('AQ6');
        cubit.cambiarHorometro(2631);
        cubit.ponerFotoHorometro(_foto());
        cubit.elegirRecibe(_tecnico.uid);
        _responderObligatoriosAq6(cubit);

        // Act
        await cubit.guardar();

        // Assert
        expect(f.registrar.ultimosDatos?.tipo, TipoMovimiento.retorno);
      });

      test('guardar: pasa la referencia de la salida para anotar los accesorios faltantes', () async {
        // Arrange
        final f = _Fakes();
        f.listar.resultado = Right([_estado('AQ6', camaronera: 'Camaronera Norte')]);
        f.referencia.resultado = Right([_salidaConAccesorios(4)]);
        final cubit = f.nuevoCubit();
        await cubit.cargar();
        await cubit.elegirMaquina('AQ6');
        cubit.cambiarHorometro(2631);
        cubit.ponerFotoHorometro(_foto());
        cubit.elegirRecibe(_tecnico.uid);
        _responderObligatoriosAq6(cubit);
        cubit.cambiarCantidad('acc_extensiones_hidraulicas', 3);

        // Act
        await cubit.guardar();

        // Assert
        expect(f.registrar.ultimaReferencia?.cantidadDe('acc_extensiones_hidraulicas'), 4);
      });
    });
  });
}
