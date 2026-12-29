// test/features/asistencia_sitio/presentation/cubit/asistencia_sitio_evaluacion_cubit_test.dart

import 'dart:async';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/asistencia_sitio_evaluacion_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/sector_asistencia_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/tarifas_asistencia_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/repositories/sectores_asistencia_repository.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/usecases/sectores_asistencia_usecases.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/presentation/cubit/asistencia_sitio_evaluacion_cubit.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSectoresRepository implements SectoresAsistenciaRepository {
  final StreamController<Either<Failure, List<SectorAsistencia>>> sectoresController =
      StreamController<Either<Failure, List<SectorAsistencia>>>.broadcast();
  final StreamController<Either<Failure, TarifasAsistencia>> tarifasController =
      StreamController<Either<Failure, TarifasAsistencia>>.broadcast();

  @override
  Stream<Either<Failure, List<SectorAsistencia>>> escucharSectores(String equipo) =>
      sectoresController.stream;

  @override
  Stream<Either<Failure, TarifasAsistencia>> escucharTarifas(String equipo) =>
      tarifasController.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeSectoresRepository repo;
  late EscucharSectoresAsistenciaUseCase escucharSectores;
  late EscucharTarifasAsistenciaUseCase escucharTarifas;
  late AsistenciaSitioEvaluacionCubit cubit;

  final sectorPrueba = SectorAsistencia(
    id: 'cosechadora_sector_a',
    equipo: 'Cosechadora',
    nombre: 'Sector A',
    activo: true,
    valores: const ValoresSector(horasViaje: 2.0, km: 100.0, peajes: 4.0),
    comidas: const ComidasPorDefecto(desayuno: true, almuerzo: true, merienda: false),
    camaroneras: const [
      CamaroneraAsistencia(nombre: 'Camaronera 1', kmIdaVuelta: 110.0, minutosIdaVuelta: 120.0, peajes: 5.0, activa: true),
      CamaroneraAsistencia(nombre: 'Camaronera Inactiva', kmIdaVuelta: 90.0, minutosIdaVuelta: 90.0, peajes: 3.0, activa: false),
    ],
  );

  final tarifasPrueba = TarifasAsistencia(
    equipo: 'Cosechadora',
    rubros: const {
      RubroAsistencia.horaHombre: TarifaRubro(costo: 10.0, pvp: 20.0, unidad: 'HORA/HOMBRE'),
      RubroAsistencia.desayuno: TarifaRubro(costo: 3.0, pvp: 5.0, unidad: 'UNIDAD'),
      RubroAsistencia.almuerzo: TarifaRubro(costo: 4.0, pvp: 6.0, unidad: 'UNIDAD'),
      RubroAsistencia.merienda: TarifaRubro(costo: 3.0, pvp: 5.0, unidad: 'UNIDAD'),
      RubroAsistencia.peaje: TarifaRubro(costo: 1.0, pvp: 1.0, unidad: 'UNIDAD'),
      RubroAsistencia.vehiculoDia: TarifaRubro(costo: 30.0, pvp: 45.0, unidad: 'DIA'),
      RubroAsistencia.vehiculoKm: TarifaRubro(costo: 0.20, pvp: 0.35, unidad: 'KM'),
    },
  );

  setUp(() {
    repo = _FakeSectoresRepository();
    escucharSectores = EscucharSectoresAsistenciaUseCase(repo);
    escucharTarifas = EscucharTarifasAsistenciaUseCase(repo);
    cubit = AsistenciaSitioEvaluacionCubit(
      escucharSectores: escucharSectores,
      escucharTarifas: escucharTarifas,
      equipo: 'Cosechadora',
    );
  });

  tearDown(() async {
    await cubit.close();
    await repo.sectoresController.close();
    await repo.tarifasController.close();
  });

  test('estado inicial es cargando sin seleccion', () {
    expect(cubit.state.cargando, isTrue);
    expect(cubit.state.seleccion, isNull);
    expect(cubit.state.sectoresActivos, isEmpty);
  });

  test('iniciar con borradorInicial coloca la seleccion y calcula el desglose', () {
    final borrador = AsistenciaSitioEvaluacion(
      equipo: 'Cosechadora',
      sectorId: 'cosechadora_sector_a',
      sectorNombre: 'Sector A',
      camaroneraNombre: 'Camaronera 1',
      numeroTecnicos: 2,
      numeroDias: 1,
      horasViaje: 2.0,
      km: 110.0,
      peajes: 5.0,
      incluyeDesayuno: true,
      incluyeAlmuerzo: true,
      incluyeMerienda: false,
      tarifasSnapshot: tarifasPrueba.rubros,
    );

    cubit.iniciar(borradorInicial: borrador);

    expect(cubit.state.seleccion, equals(borrador));
    expect(cubit.state.desglose, isNotNull);
  });

  test('iniciar recibe sectores y tarifas y actualiza el estado', () async {
    cubit.iniciar();

    repo.sectoresController.add(Right([sectorPrueba]));
    repo.tarifasController.add(Right(tarifasPrueba));
    await pumpEventQueue();

    expect(cubit.state.cargando, isFalse);
    expect(cubit.state.sectoresActivos.length, 1);
    expect(cubit.state.tarifas, equals(tarifasPrueba));
  });

  test('seleccionarSector propone primera camaronera activa con valores calculados', () async {
    cubit.iniciar();
    repo.sectoresController.add(Right([sectorPrueba]));
    repo.tarifasController.add(Right(tarifasPrueba));
    await pumpEventQueue();

    cubit.seleccionarSector('cosechadora_sector_a');

    expect(cubit.state.seleccion, isNotNull);
    final sel = cubit.state.seleccion!;
    expect(sel.sectorId, 'cosechadora_sector_a');
    expect(sel.camaroneraNombre, 'Camaronera 1');
    expect(sel.horasViaje, 2.0); // 120 min / 60
    expect(sel.km, 110.0);
    expect(sel.peajes, 5.0);
    expect(sel.incluyeDesayuno, isTrue);
    expect(sel.incluyeAlmuerzo, isTrue);
    expect(sel.incluyeMerienda, isFalse);
    expect(cubit.state.desglose, isNotNull);
    expect(sel.totalCosto, greaterThan(0));
    expect(sel.totalPvp, greaterThan(sel.totalCosto));
  });

  test('actualizarCampos recalcula costos y PVP dinámicamente', () async {
    cubit.iniciar();
    repo.sectoresController.add(Right([sectorPrueba]));
    repo.tarifasController.add(Right(tarifasPrueba));
    await pumpEventQueue();

    cubit.seleccionarSector('cosechadora_sector_a');
    final pvpInicial = cubit.state.seleccion!.totalPvp;

    cubit.actualizarCampos(numeroTecnicos: 3);

    expect(cubit.state.seleccion!.numeroTecnicos, 3);
    expect(cubit.state.seleccion!.totalPvp, greaterThan(pvpInicial));
  });

  test('restaurarBorrador coloca la seleccion y recalcula desglose tras inicio asincrono', () async {
    cubit.iniciar();
    repo.sectoresController.add(Right([sectorPrueba]));
    repo.tarifasController.add(Right(tarifasPrueba));
    await pumpEventQueue();

    expect(cubit.state.seleccion, isNull);

    final borrador = AsistenciaSitioEvaluacion(
      equipo: 'Cosechadora',
      sectorId: 'cosechadora_sector_a',
      sectorNombre: 'Sector A',
      camaroneraNombre: 'Camaronera 1',
      numeroTecnicos: 2,
      numeroDias: 2,
      horasViaje: 2.0,
      km: 110.0,
      peajes: 5.0,
      incluyeDesayuno: true,
      incluyeAlmuerzo: true,
      incluyeMerienda: true,
      tarifasSnapshot: tarifasPrueba.rubros,
    );

    cubit.restaurarBorrador(borrador);

    expect(cubit.state.seleccion, isNotNull);
    expect(cubit.state.seleccion!.numeroDias, 2);
    expect(cubit.state.desglose, isNotNull);
    expect(cubit.state.seleccion!.totalCosto, greaterThan(0));
  });

  test('restaurarBorrador sin snapshot de tarifas recalcula con las tarifas vigentes del cubit', () async {
    cubit.iniciar();
    repo.sectoresController.add(Right([sectorPrueba]));
    repo.tarifasController.add(Right(tarifasPrueba));
    await pumpEventQueue();

    final borradorSinSnapshot = const AsistenciaSitioEvaluacion(
      equipo: 'Cosechadora',
      sectorId: 'cosechadora_sector_a',
      sectorNombre: 'Sector A',
      camaroneraNombre: 'Camaronera 1',
      numeroTecnicos: 1,
      numeroDias: 1,
      horasViaje: 1.0,
      km: 50.0,
      peajes: 2.0,
      tarifasSnapshot: {},
    );

    cubit.restaurarBorrador(borradorSinSnapshot);

    expect(cubit.state.seleccion, isNotNull);
    expect(cubit.state.seleccion!.tarifasSnapshot, isNotEmpty);
    expect(cubit.state.seleccion!.totalCosto, greaterThan(0));
    expect(cubit.state.desglose, isNotNull);
  });
}
