// test/features/maquinaria/accesorios_faltantes_test.dart
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/data/models/movimiento_maquinaria_model.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/accesorio_faltante.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/referencia_salida.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/repositories/maquinaria_repository.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/regla_retorno_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/accesorios_faltantes_usecases.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/accesorios_faltantes_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/pages/accesorios_faltantes_page.dart';

const _faltantes = [
  AccesorioFaltante(itemId: 'acc_codo_90', nombre: 'Codo de 90°', salieron: 5, vuelven: 3),
  AccesorioFaltante(itemId: 'acc_abrazadera', nombre: 'Abrazadera', salieron: 2, vuelven: 0),
];

const _logistica = PersonaMovimiento(uid: 'l1', nombre: 'Logística Uno', rol: 'logistica');

MovimientoMaquinaria _retorno({
  String id = 'm1',
  List<AccesorioFaltante> faltantes = _faltantes,
  RevisionAccesorios? revision,
}) =>
    MovimientoMaquinaria(
      id: id,
      codigo: 'MOV-0009',
      tipo: TipoMovimiento.retorno,
      fecha: DateTime(2026, 12, 4, 9, 30),
      activos: const ActivosViaje(serieMaquina: 'AQ4', serieCaracol: 'CAR7'),
      horometro: 1200,
      camaronera: 'VITAPRO',
      reporta: const PersonaMovimiento(uid: 'op1', nombre: 'Operador Uno', rol: 'operador'),
      recibe: const PersonaMovimiento(uid: 't1', nombre: 'Técnico Uno', rol: 'tecnico'),
      secciones: const [],
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: DateTime(2026, 12, 4, 9, 30),
      accesoriosFaltantes: faltantes,
      revisionAccesorios: revision,
    );

class _Repo implements IMaquinariaRepository {
  List<MovimientoMaquinaria> lista = [];
  final marcados = <String>[];
  bool falla = false;

  @override
  Future<Either<Failure, List<MovimientoMaquinaria>>> accesoriosFaltantes() async => Right(lista);

  @override
  Future<Either<Failure, void>> marcarAccesoriosRevisados({
    required String movimientoId,
    required PersonaMovimiento por,
  }) async {
    if (falla) return const Left(ServerFailure('Sin red'));
    marcados.add(movimientoId);
    lista = [
      for (final m in lista)
        m.id == movimientoId
            ? m.copyWith(
                revisionAccesorios: RevisionAccesorios(
                    porUid: por.uid, porNombre: por.nombre, fecha: DateTime(2026, 12, 5)))
            : m,
    ];
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Detalle de accesorios faltantes', () {
    test('detalleFaltantes: cuántos salieron, cuántos entraron y cuántos faltan', () {
      const ref = ReferenciaSalida(items: {
        'acc_codo_90': ItemInspeccion(itemId: 'acc_codo_90', nombre: 'Codo de 90°', cantidad: 5),
        'acc_igual': ItemInspeccion(itemId: 'acc_igual', nombre: 'Igual', cantidad: 2),
      });
      final r = {
        'acc_codo_90':
            const RespuestaItem(itemId: 'acc_codo_90', estado: EstadoItem.buenEstado, cantidad: 3),
        'acc_igual':
            const RespuestaItem(itemId: 'acc_igual', estado: EstadoItem.buenEstado, cantidad: 2),
      };
      final d = ReglaRetornoService.detalleFaltantes(r, ref);
      expect(d, hasLength(1));
      expect(d.first.nombre, 'Codo de 90°');
      expect(d.first.salieron, 5);
      expect(d.first.vuelven, 3);
      expect(d.first.faltan, 2);
    });

    test('El movimiento guarda los faltantes y el indicador para consultarlos', () {
      final doc = MovimientoMaquinariaModel.aFirestore(_retorno());
      expect(doc['tieneAccesoriosFaltantes'], isTrue);
      expect(doc['accesoriosFaltantes'] as List, hasLength(2));
      final sin = MovimientoMaquinariaModel.aFirestore(_retorno(faltantes: const []));
      expect(sin.containsKey('tieneAccesoriosFaltantes'), isFalse);
    });

    test('Se leen de vuelta con la revisión de Logística', () {
      final doc = MovimientoMaquinariaModel.aFirestore(_retorno());
      doc['revisionAccesorios'] = MovimientoMaquinariaModel.revisionAFirestore(
          RevisionAccesorios(porUid: 'l1', porNombre: 'Logística Uno', fecha: DateTime(2026, 12, 5)));
      final m = MovimientoMaquinariaModel.desdeFirestore(doc, 'm1');
      expect(m.accesoriosFaltantes, _faltantes);
      expect(m.revisionAccesorios?.porNombre, 'Logística Uno');
      expect(MovimientoMaquinariaModel.desdeFirestore({'codigo': 'X'}, 'm2').revisionAccesorios,
          isNull);
    });
  });

  group('MarcarAccesoriosRevisadosUseCase', () {
    test('marca un retorno pendiente', () async {
      final repo = _Repo();
      final r = await MarcarAccesoriosRevisadosUseCase(repo)(_retorno(), por: _logistica);
      expect(r.isRight(), isTrue);
      expect(repo.marcados, ['m1']);
    });

    test('no marca uno sin faltantes ni uno ya revisado', () async {
      final repo = _Repo();
      final uc = MarcarAccesoriosRevisadosUseCase(repo);
      expect((await uc(_retorno(faltantes: const []), por: _logistica)).isLeft(), isTrue);
      final revisado = _retorno(
          revision: RevisionAccesorios(porUid: 'x', porNombre: 'Otra', fecha: DateTime(2026, 12, 5)));
      expect((await uc(revisado, por: _logistica)).isLeft(), isTrue);
      expect(repo.marcados, isEmpty);
    });
  });

  group('AccesoriosFaltantesCubit', () {
    AccesoriosFaltantesCubit crear(_Repo repo) => AccesoriosFaltantesCubit(
          listar: ListarAccesoriosFaltantesUseCase(repo),
          marcar: MarcarAccesoriosRevisadosUseCase(repo),
          usuario: _logistica,
        );

    test('separa pendientes y revisados', () async {
      final repo = _Repo()
        ..lista = [
          _retorno(id: 'a'),
          _retorno(
              id: 'b',
              revision:
                  RevisionAccesorios(porUid: 'x', porNombre: 'Otra', fecha: DateTime(2026, 12, 5))),
        ];
      final cubit = crear(repo);
      await cubit.cargar();
      expect(cubit.state.pendientes.map((m) => m.id), ['a']);
      expect(cubit.state.revisados.map((m) => m.id), ['b']);
      await cubit.close();
    });

    test('marcarRevisado pasa el retorno a revisados', () async {
      final repo = _Repo()..lista = [_retorno(id: 'a')];
      final cubit = crear(repo);
      await cubit.cargar();
      final ok = await cubit.marcarRevisado(cubit.state.pendientes.first);
      expect(ok, isTrue);
      expect(cubit.state.pendientes, isEmpty);
      expect(cubit.state.revisados.single.revisionAccesorios?.porNombre, 'Logística Uno');
      await cubit.close();
    });

    test('si falla, avisa y el retorno sigue pendiente', () async {
      final repo = _Repo()
        ..lista = [_retorno(id: 'a')]
        ..falla = true;
      final cubit = crear(repo);
      await cubit.cargar();
      final ok = await cubit.marcarRevisado(cubit.state.pendientes.first);
      expect(ok, isFalse);
      expect(cubit.state.mensaje, 'Sin red');
      expect(cubit.state.pendientes, hasLength(1));
      await cubit.close();
    });
  });

  test('Al marcar falla con "ya lo marcó otra persona", la lista se refresca y avisa una vez', () async {
    final repo = _Repo()
      ..lista = [_retorno(id: 'a')]
      ..falla = true;
    final cubit = AccesoriosFaltantesCubit(
      listar: ListarAccesoriosFaltantesUseCase(repo),
      marcar: MarcarAccesoriosRevisadosUseCase(repo),
      usuario: _logistica,
    );
    final mensajes = <String>[];
    cubit.stream.listen((s) => mensajes.add(s.mensaje));
    await cubit.cargar();
    await cubit.marcarRevisado(cubit.state.pendientes.first);
    await Future<void>.delayed(Duration.zero);
    expect(mensajes.where((m) => m == 'Sin red'), hasLength(1));
    await cubit.close();
  });

  group('Ventana de detalle', () {
    Future<void> abrir(WidgetTester tester, _Repo repo, MovimientoMaquinaria m) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = AccesoriosFaltantesCubit(
        listar: ListarAccesoriosFaltantesUseCase(repo),
        marcar: MarcarAccesoriosRevisadosUseCase(repo),
        usuario: _logistica,
      );
      await cubit.cargar();
      addTearDown(cubit.close);
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => mostrarDetalleAccesorios(context, cubit, m),
              child: const Text('abrir'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    testWidgets('muestra operador, equipo y cuántos salieron y entraron', (tester) async {
      final m = _retorno();
      await abrir(tester, _Repo()..lista = [m], m);
      expect(find.text('Operador Uno'), findsOneWidget);
      expect(find.text('AQ4'), findsOneWidget);
      expect(find.text('CAR7'), findsOneWidget);
      expect(find.text('VITAPRO'), findsOneWidget);
      expect(find.text('Codo de 90°'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.byKey(const Key('marcar_revisado')), findsOneWidget);
    });

    testWidgets('No se cierra tocando fuera de la ventana', (tester) async {
      final m = _retorno();
      await abrir(tester, _Repo()..lista = [m], m);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('marcar_revisado')), findsOneWidget);
    });

    testWidgets('Marcar como revisado cierra la ventana', (tester) async {
      final repo = _Repo();
      final m = _retorno();
      repo.lista = [m];
      await abrir(tester, repo, m);
      await tester.tap(find.byKey(const Key('marcar_revisado')));
      await tester.pumpAndSettle();
      expect(repo.marcados, ['m1']);
      expect(find.byKey(const Key('marcar_revisado')), findsNothing);
    });
  });
}
