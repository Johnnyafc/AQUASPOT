// test/sectores_asistencia_test.dart
//
// Sectores y viáticos: reglas (id, validación, horas sugeridas, orden, comidas),
// modelos Firestore (solo campos editables, se leen los cargados desde el
// Excel, coordenadas de camaroneras), use cases (permisos) y el Cubit en TIEMPO REAL (la lista cambia
// sola cuando el repositorio emite, cambio de equipo y cierre).

import 'dart:async';

import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/data/models/asistencia_sitio_models.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/sector_asistencia_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/tarifas_asistencia_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/repositories/sectores_asistencia_repository.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/services/sectores_asistencia_service.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/usecases/sectores_asistencia_usecases.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/presentation/bloc/sectores_asistencia_cubit.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

typedef S = SectoresAsistenciaService;

const _a = SectorAsistencia(id: 'cosechadora_sector_a', equipo: 'Cosechadora', nombre: 'SECTOR A', orden: 1);
const _b = SectorAsistencia(id: 'cosechadora_sector_b', equipo: 'Cosechadora', nombre: 'SECTOR B', orden: 2, activo: false);

class _RepoFalso implements SectoresAsistenciaRepository {
  final sectores = <String, StreamController<Either<Failure, List<SectorAsistencia>>>>{};
  final tarifas = <String, StreamController<Either<Failure, TarifasAsistencia>>>{};
  final guardados = <SectorAsistencia>[];
  final activos = <String, bool>{};
  TarifasAsistencia? tarifasGuardadas;

  StreamController<T> _nuevo<T>() => StreamController<T>.broadcast();

  @override
  Stream<Either<Failure, List<SectorAsistencia>>> escucharSectores(String equipo) =>
      (sectores[equipo] ??= _nuevo()).stream;

  @override
  Stream<Either<Failure, TarifasAsistencia>> escucharTarifas(String equipo) => (tarifas[equipo] ??= _nuevo()).stream;

  @override
  Future<Either<Failure, SectorAsistencia>> guardarSector(SectorAsistencia s, {required String usuarioNombre}) async {
    guardados.add(s);
    return Right(s.esNuevo ? s.copyWith(id: S.idPara(s.equipo, s.nombre)) : s);
  }

  @override
  Future<Either<Failure, void>> cambiarActivo(String id, bool activo, {required String usuarioNombre}) async {
    activos[id] = activo;
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> guardarTarifas(TarifasAsistencia t, {required String usuarioNombre}) async {
    tarifasGuardadas = t;
    return const Right(null);
  }
}

SectoresAsistenciaCubit _cubit(_RepoFalso r) => SectoresAsistenciaCubit(
      escucharSectores: EscucharSectoresAsistenciaUseCase(r),
      escucharTarifas: EscucharTarifasAsistenciaUseCase(r),
      guardarSectorUseCase: GuardarSectorAsistenciaUseCase(r),
      cambiarActivoUseCase: CambiarActivoSectorAsistenciaUseCase(r),
      guardarTarifasUseCase: GuardarTarifasAsistenciaUseCase(r),
    );

Future<void> _pausa() => Future<void>.delayed(Duration.zero);

void main() {
  group('Reglas', () {
    test('id del sector igual al de la carga desde Colab', () {
      expect(S.idPara('Cosechadora', 'SECTOR A '), 'cosechadora_sector_a');
      expect(S.idPara('Cosechadora', 'GRUPO BURGOS'), 'cosechadora_grupo_burgos');
      expect(S.idPara('Contador', 'Señor Peñón'), 'contador_senor_penon');
      expect(S.idPara('Contador', 'Camarão Açaí'), 'contador_camarao_acai');
    });

    test('solo supervisor y admin administran', () {
      expect(S.puedeAdministrar(RolUsuario.supervisor), isTrue);
      expect(S.puedeAdministrar(RolUsuario.admin), isTrue);
      expect(S.puedeAdministrar(RolUsuario.tecnico), isFalse);
      expect(S.puedeAdministrar(RolUsuario.comercial), isFalse);
    });

    test('números: coma decimal, vacío = null, texto = inválido', () {
      expect(S.leerNumero('2,5'), 2.5);
      expect(S.leerNumero(' '), isNull);
      expect(S.leerNumero('abc')!.isNaN, isTrue);
    });

    test('horas sugeridas = minutos ÷ 60', () {
      expect(S.horasSugeridas(const CamaroneraAsistencia(nombre: 'X', minutosIdaVuelta: 86)), 1.43);
      expect(S.horasSugeridas(const CamaroneraAsistencia(nombre: 'X')), isNull);
    });

    test('nuevo sector va al final; visibles ordena y oculta inactivos', () {
      expect(S.nuevo('Cosechadora', [_a, _b]).orden, 3);
      expect(S.visibles([_b, _a], incluirInactivos: false), [_a]);
      expect(S.visibles([_b, _a], incluirInactivos: true), [_a, _b]);
    });

    test('validación de sector', () {
      expect(S.validarSector(const SectorAsistencia(equipo: 'Cosechadora', nombre: ' '), [_a]),
          contains('El nombre del sector es obligatorio.'));
      expect(S.validarSector(const SectorAsistencia(equipo: 'Cosechadora', nombre: 'sector a'), [_a]).join(),
          contains('Ya existe'));
      // El mismo sector editado no choca consigo mismo.
      expect(S.validarSector(_a.copyWith(descripcion: 'Taura'), [_a]), isEmpty);
      // El mismo nombre en otro equipo sí se permite.
      expect(S.validarSector(const SectorAsistencia(equipo: 'Contador', nombre: 'SECTOR A'), [_a]), isEmpty);
      expect(S.validarSector(_a.copyWith(valores: const ValoresSector(km: -1)), [_a]), isNotEmpty);
      expect(
          S.validarSector(
              _a.copyWith(camaroneras: const [
                CamaroneraAsistencia(nombre: 'LUKMAR', kmIdaVuelta: 60),
                CamaroneraAsistencia(nombre: 'lukmar'),
              ]),
              [_a]).join(),
          contains('repetida'));
      expect(S.validarSector(_a.copyWith(camaroneras: const [CamaroneraAsistencia(nombre: 'X', peajes: double.nan)]), [_a]),
          isNotEmpty);
      expect(S.validarCamaronera(const CamaroneraAsistencia(nombre: ' ')), isNotEmpty);
      expect(S.validarCamaronera(const CamaroneraAsistencia(nombre: 'X', kmIdaVuelta: -2)), isNotEmpty);
      expect(S.validarCamaronera(const CamaroneraAsistencia(nombre: 'X', kmIdaVuelta: 2)), isEmpty);
      expect(S.validarSector(const SectorAsistencia(equipo: 'Caracol', nombre: 'S'), const []).join(),
          contains('Equipo no válido'));
    });

    test('validación de tarifas', () {
      expect(
          S.validarTarifas(const TarifasAsistencia(
              equipo: 'Contador', rubros: {RubroAsistencia.peaje: TarifaRubro(costo: 1, pvp: 2)})),
          isEmpty);
      expect(
          S.validarTarifas(const TarifasAsistencia(
              equipo: 'Contador', rubros: {RubroAsistencia.peaje: TarifaRubro(costo: -1, pvp: 2)})),
          isNotEmpty);
    });

    test('alCambiarCheckComida sincroniza booleanos y cantidades por defecto', () {
      const inicial = ComidasPorDefecto(desayuno: false, almuerzo: true, merienda: false);

      // Al marcar en true: si era 0 o null pasa a 1.0
      final r1 = S.alCambiarCheckComida(
        comidasActuales: inicial,
        tipo: 'desayuno',
        marcado: true,
        cantidadActual: null,
      );
      expect(r1.comidas.desayuno, isTrue);
      expect(r1.cantidad, 1.0);

      final r2 = S.alCambiarCheckComida(
        comidasActuales: inicial,
        tipo: 'desayuno',
        marcado: true,
        cantidadActual: 0.0,
      );
      expect(r2.comidas.desayuno, isTrue);
      expect(r2.cantidad, 1.0);

      // Al marcar en true: si ya era 2.0 conserva 2.0
      final r3 = S.alCambiarCheckComida(
        comidasActuales: inicial,
        tipo: 'almuerzo',
        marcado: true,
        cantidadActual: 2.0,
      );
      expect(r3.comidas.almuerzo, isTrue);
      expect(r3.cantidad, 2.0);

      // Al desmarcar en false: pasa a 0.0 y booleano false
      final r4 = S.alCambiarCheckComida(
        comidasActuales: inicial,
        tipo: 'almuerzo',
        marcado: false,
        cantidadActual: 2.0,
      );
      expect(r4.comidas.almuerzo, isFalse);
      expect(r4.cantidad, 0.0);
    });

    test('alCambiarCantidadComida activa o desactiva booleano según valor ingresado', () {
      const inicial = ComidasPorDefecto(desayuno: false, almuerzo: true, merienda: false);

      // Al escribir > 0 marca en true
      final c1 = S.alCambiarCantidadComida(
        comidasActuales: inicial,
        tipo: 'desayunos',
        nuevaCantidad: 1.5,
      );
      expect(c1.desayuno, isTrue);

      // Al escribir 0 o null desmarca en false
      final c2 = S.alCambiarCantidadComida(
        comidasActuales: inicial,
        tipo: 'almuerzo',
        nuevaCantidad: 0.0,
      );
      expect(c2.almuerzo, isFalse);

      final c3 = S.alCambiarCantidadComida(
        comidasActuales: inicial,
        tipo: 'almuerzo',
        nuevaCantidad: null,
      );
      expect(c3.almuerzo, isFalse);
    });
  });

  group('Modelos Firestore', () {
    test('lee un sector cargado desde el Excel', () {
      final s = SectorAsistenciaModel.fromJson({
        'equipo': 'Cosechadora',
        'nombre': 'SECTOR C',
        'descripcion': 'CAMARONERAS DE CHONGON Y TPI',
        'orden': 3,
        'activo': true,
        'camaroneras': [
          {'nombre': 'MALSA CHONGON', 'kmIdaVuelta': 86, 'minutosIdaVuelta': 140.0, 'peajes': null, 'activa': true},
        ],
        'valoresSector': {'horasViaje': 2, 'km': 85.0, 'peajes': null},
        'comidasPorDefecto': {'almuerzo': true, 'merienda': true},
        'notas': ['TPI 1 DIA?'],
        'rubrosExcel': {'horaHombre': {'cantidad': 2}},
      }, 'cosechadora_sector_c');
      expect(s.id, 'cosechadora_sector_c');
      expect(s.camaroneras.single.kmIdaVuelta, 86.0);
      expect(s.camaroneras.single.peajes, isNull);
      expect(s.valores.horasViaje, 2.0);
      expect(s.comidas, const ComidasPorDefecto(almuerzo: true, merienda: true));
      expect(s.notas, ['TPI 1 DIA?']);
    });

    test('toJson solo escribe campos editables (conserva lo del Excel y "activo")', () {
      final j = SectorAsistenciaModel.toJson(_a);
      expect(j.containsKey('rubrosExcel'), isFalse);
      expect(j.containsKey('totalExcel'), isFalse);
      expect(j.containsKey('activo'), isFalse);
      expect(j.keys, containsAll(['nombre', 'camaroneras', 'valoresSector', 'comidasPorDefecto', 'notas']));
    });

    test('tarifas: ida y vuelta, y rubro faltante con unidad por defecto', () {
      final t = TarifasAsistenciaModel.fromJson({
        'equipo': 'Cosechadora',
        'horaHombre': {'costo': 6.25, 'pvp': 12.5, 'unidad': 'HORA/HOMBRE', 'descripcion': 'MANO DE OBRA'},
      }, 'Cosechadora');
      expect(t.de(RubroAsistencia.horaHombre).pvp, 12.5);
      expect(t.de(RubroAsistencia.vehiculoKm).unidad, 'KM');
      final j = TarifasAsistenciaModel.toJson(t);
      expect((j['horaHombre'] as Map)['costo'], 6.25);
      expect(j.keys, containsAll(RubroAsistencia.values.map((r) => r.name)));
    });

    test('serialización round-trip de latitud y longitud en CamaroneraAsistencia', () {
      const camaronera = CamaroneraAsistencia(
        nombre: 'SAN PEDRO',
        kmIdaVuelta: 120.0,
        minutosIdaVuelta: 90.0,
        peajes: 4.0,
        latitud: -2.2339,
        longitud: -80.0881,
        activa: true,
      );
      expect(camaronera.tieneCoordenadas, isTrue);

      const sector = SectorAsistencia(
        id: 'cosechadora_sector_test',
        equipo: 'Cosechadora',
        nombre: 'SECTOR TEST',
        camaroneras: [camaronera],
      );

      final jsonSector = SectorAsistenciaModel.toJson(sector);
      final restaurado = SectorAsistenciaModel.fromJson(jsonSector, sector.id);

      expect(restaurado.camaroneras.single.latitud, -2.2339);
      expect(restaurado.camaroneras.single.longitud, -80.0881);
      expect(restaurado.camaroneras.single.tieneCoordenadas, isTrue);
    });
  });

  group('Use cases', () {
    test('un técnico no puede guardar ni desactivar', () async {
      final r = _RepoFalso();
      final g = await GuardarSectorAsistenciaUseCase(r)(_a, existentes: const [], usuarioNombre: 'T', rol: RolUsuario.tecnico);
      final d = await CambiarActivoSectorAsistenciaUseCase(r)(_a, false, usuarioNombre: 'T', rol: RolUsuario.tecnico);
      final t = await GuardarTarifasAsistenciaUseCase(r)(const TarifasAsistencia(equipo: 'Contador'),
          usuarioNombre: 'T', rol: RolUsuario.tecnico);
      expect([g.isLeft(), d.isLeft(), t.isLeft()], [true, true, true]);
      expect(r.guardados, isEmpty);
    });

    test('guardar limpia espacios y no guarda si es inválido', () async {
      final r = _RepoFalso();
      final ok = await GuardarSectorAsistenciaUseCase(r)(
          const SectorAsistencia(equipo: 'Contador', nombre: '  SECTOR 1 ', notas: ['  ', ' nota ']),
          existentes: const [],
          usuarioNombre: 'S',
          rol: RolUsuario.supervisor);
      expect(ok.isRight(), isTrue);
      expect(r.guardados.single.nombre, 'SECTOR 1');
      expect(r.guardados.single.notas, ['nota']);
      final malo = await GuardarSectorAsistenciaUseCase(r)(
          const SectorAsistencia(equipo: 'Contador', nombre: ''),
          existentes: const [],
          usuarioNombre: 'S',
          rol: RolUsuario.supervisor);
      expect(malo.isLeft(), isTrue);
      expect(r.guardados.length, 1);
    });
  });

  group('Cubit en tiempo real', () {
    test('la lista se actualiza sola cada vez que llega un cambio', () async {
      final r = _RepoFalso();
      final c = _cubit(r)..iniciar();
      await _pausa();
      expect(c.state.carga, CargaSectores.cargando);

      r.sectores['Cosechadora']!.add(const Right([_a]));
      await _pausa();
      expect(c.state.carga, CargaSectores.lista);
      expect(c.state.visibles, [_a]);

      // Otro usuario agrega un sector: llega sin recargar.
      const nuevo = SectorAsistencia(id: 'cosechadora_sector_h', equipo: 'Cosechadora', nombre: 'SECTOR H', orden: 9);
      r.sectores['Cosechadora']!.add(const Right([_a, nuevo]));
      await _pausa();
      expect(c.state.visibles, [_a, nuevo]);

      r.tarifas['Cosechadora']!.add(const Right(TarifasAsistencia(
          equipo: 'Cosechadora', rubros: {RubroAsistencia.peaje: TarifaRubro(costo: 1, pvp: 2)})));
      await _pausa();
      expect(c.state.tarifasCargadas, isTrue);
      expect(c.state.tarifas.de(RubroAsistencia.peaje).pvp, 2);
      await c.close();
    });

    test('al cambiar de equipo deja de escuchar el anterior; al cerrar cancela todo', () async {
      final r = _RepoFalso();
      final c = _cubit(r)..iniciar();
      await _pausa();
      await c.elegirEquipo('Contador');
      await _pausa();
      expect(c.state.equipo, 'Contador');
      expect(r.sectores['Cosechadora']!.hasListener, isFalse);
      expect(r.sectores['Contador']!.hasListener, isTrue);

      r.sectores['Contador']!.add(const Right([]));
      await _pausa();
      expect(c.state.carga, CargaSectores.lista);
      expect(c.state.sectores, isEmpty);

      await c.close();
      expect(r.sectores['Contador']!.hasListener, isFalse);
      expect(r.tarifas['Contador']!.hasListener, isFalse);
    });

    test('dos toques seguidos al mismo equipo dejan una sola suscripción', () async {
      final r = _RepoFalso();
      final c = _cubit(r)..iniciar();
      await _pausa();
      final uno = c.elegirEquipo('Contador');
      final dos = c.elegirEquipo('Contador');
      await Future.wait([uno, dos]);
      await _pausa();
      var emisiones = 0;
      final sub = c.stream.listen((_) => emisiones++);
      r.sectores['Contador']!.add(const Right([]));
      await _pausa();
      expect(emisiones, 1);
      await c.close();
      await sub.cancel();
      expect(r.sectores['Contador']!.hasListener, isFalse);
    });

    test('error del stream se muestra sin cerrar la pantalla', () async {
      final r = _RepoFalso();
      final c = _cubit(r)..iniciar();
      await _pausa();
      r.sectores['Cosechadora']!.add(const Left(ServerFailure('sin permiso')));
      await _pausa();
      expect(c.state.carga, CargaSectores.error);
      expect(c.state.errorCarga, 'sin permiso');
      await c.close();
    });

    test('guardar y desactivar pasan por los use cases', () async {
      final r = _RepoFalso();
      final c = _cubit(r)..iniciar();
      await _pausa();
      r.sectores['Cosechadora']!.add(const Right([_a]));
      await _pausa();
      expect(await c.guardarSector(c.nuevo().copyWith(nombre: 'SECTOR H'), usuarioNombre: 'S', rol: RolUsuario.supervisor),
          isTrue);
      expect(r.guardados.single.orden, 2);
      expect(await c.cambiarActivo(_a, false, usuarioNombre: 'S', rol: RolUsuario.supervisor), isTrue);
      expect(r.activos, {'cosechadora_sector_a': false});
      // Nombre repetido: no se guarda y avisa.
      final avisoAntes = c.state.aviso;
      expect(await c.guardarSector(c.nuevo().copyWith(nombre: 'Sector A'), usuarioNombre: 'S', rol: RolUsuario.supervisor),
          isFalse);
      expect(c.state.mensajeEsError, isTrue);
      expect(c.state.aviso, avisoAntes + 1);
      await c.close();
    });
  });
}
