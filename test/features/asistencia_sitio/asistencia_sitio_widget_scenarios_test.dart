// test/features/asistencia_sitio/asistencia_sitio_widget_scenarios_test.dart

import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/core/mapa_rutas/data/services/osrm_ruta_service.dart';
import 'package:aquaspot_postventa/core/mapa_rutas/domain/entities/ruta_calculada_entity.dart';
import 'package:aquaspot_postventa/core/mapa_rutas/domain/services/calculador_peajes_ruta_service.dart';
import 'package:aquaspot_postventa/core/mapa_rutas/presentation/widgets/selector_ubicacion_ruta_dialog.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/asistencia_sitio_evaluacion_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/sector_asistencia_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/entities/tarifas_asistencia_entity.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/repositories/sectores_asistencia_repository.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/domain/usecases/sectores_asistencia_usecases.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/presentation/cubit/asistencia_sitio_evaluacion_cubit.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/presentation/widgets/dialogos_alta_sector_camaronera.dart';
import 'package:aquaspot_postventa/features/asistencia_sitio/presentation/widgets/seccion_asistencia_sitio_evaluacion.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/ticket_entity.dart';
import 'package:aquaspot_postventa/injection_container.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeOsrmRutaService implements OsrmRutaService {
  @override
  Future<List<CoordenadaGeo>> buscarLugaresEcuador(String consulta) async {
    if (consulta.toLowerCase().contains('naranjal')) {
      return const [
        CoordenadaGeo(
          latitud: -2.6738,
          longitud: -79.6178,
          etiqueta: 'Naranjal, Guayas, Ecuador',
        ),
      ];
    }
    return const [];
  }

  @override
  Future<RutaCalculadaEntity> calcularRuta({
    CoordenadaGeo origen = CoordenadaGeo.tallerAquaspotDuran,
    required CoordenadaGeo destino,
  }) async {
    return CalculadorPeajesRutaService.construirRutaCalculada(
      origen: origen,
      destino: destino,
      metrosIda: 60000.0,
      segundosIda: 3600.0,
      polilinea: [origen, destino],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
  Future<Either<Failure, SectorAsistencia>> guardarSector(
    SectorAsistencia sector, {
    required String usuarioNombre,
  }) async {
    final guardado = sector.id.isEmpty
        ? sector.copyWith(id: 'cosechadora_${sector.nombre.toLowerCase()}')
        : sector;
    return Right(guardado);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeSectoresRepository fakeRepo;
  late EscucharSectoresAsistenciaUseCase escucharSectores;
  late EscucharTarifasAsistenciaUseCase escucharTarifas;

  final sectorPrueba = SectorAsistencia(
    id: 'cosechadora_sector_a',
    equipo: 'Cosechadora',
    nombre: 'Sector A',
    activo: true,
    valores: const ValoresSector(horasViaje: 2.0, km: 100.0, peajes: 4.0),
    comidas: const ComidasPorDefecto(desayuno: true, almuerzo: true, merienda: false),
    camaroneras: const [
      CamaroneraAsistencia(
        nombre: 'Camaronera Norte',
        kmIdaVuelta: 110.0,
        minutosIdaVuelta: 120.0,
        peajes: 5.0,
        activa: true,
      ),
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

  final ticketPrueba = const TicketEntity(
    id: 'T-PRUEBA-01',
    estadoActual: EstadoTicket.creado,
    sede: Sede.DURAN,
    clienteId: 'CLI-001',
    campamento: 'Campamento Central',
    nombreContacto: 'Ing. Juan',
    emailContacto: 'juan@camaronera.ec',
    telefonoContacto: '0999999999',
    equipoDetalle: 'Detalle',
    accesoriosRecibidos: {},
    equipo: TipoEquipo.Cosechadora,
    fallaReportada: 'Mantenimiento Preventivo',
    numeroSerie: 'SN-12345',
    historialEventos: [],
    tipoRequerimiento: TipoRequerimiento.reparacion,
    lugarAtencion: LugarAtencion.campo,
    esRegistroCompleto: true,
  );

  setUp(() {
    fakeRepo = _FakeSectoresRepository();
    escucharSectores = EscucharSectoresAsistenciaUseCase(fakeRepo);
    escucharTarifas = EscucharTarifasAsistenciaUseCase(fakeRepo);

    if (sl.isRegistered<AsistenciaSitioEvaluacionCubit>()) {
      sl.unregister<AsistenciaSitioEvaluacionCubit>();
    }
    sl.registerFactoryParam<AsistenciaSitioEvaluacionCubit, String, void>(
      (equipo, _) => AsistenciaSitioEvaluacionCubit(
        escucharSectores: escucharSectores,
        escucharTarifas: escucharTarifas,
        equipo: equipo,
        guardarSector: GuardarSectorAsistenciaUseCase(fakeRepo),
      ),
    );
  });

  group('Escenario 1: SelectorUbicacionRutaDialog (Buscador, ListTile, Zoom y Selección)', () {
    testWidgets('Búsqueda con debounce, zoom in/out, alternancia de capas y retorno de ruta', (tester) async {
      final fakeOsrm = _FakeOsrmRutaService();
      RutaCalculadaEntity? rutaResultado;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () async {
                    rutaResultado = await SelectorUbicacionRutaDialog.mostrar(
                      context,
                      osrmService: fakeOsrm,
                    );
                  },
                  child: const Text('Abrir Selector'),
                ),
              ),
            ),
          ),
        ),
      );

      // 1. Abrir diálogo
      await tester.tap(find.text('Abrir Selector'));
      await tester.pumpAndSettle();

      // 2. Escribir 'Naranjal' en el buscador
      final buscador = find.byType(TextField).first;
      await tester.enterText(buscador, 'Naranjal');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      // 3. Verificar que aparece el ListTile de sugerencia sin lanzar excepciones
      final sugerencia = find.widgetWithText(ListTile, 'Naranjal, Guayas, Ecuador');
      expect(sugerencia, findsOneWidget);
      expect(tester.takeException(), isNull);

      // 4. Tap en la sugerencia
      await tester.tap(sugerencia);
      await tester.pumpAndSettle();

      // 5. Pulsar repetidamente botones de zoom (+ 15 veces hasta 20.0 y - 15 veces hasta 6.0)
      final btnZoomIn = find.byKey(const Key('btn_mapa_zoom_in'));
      final btnZoomOut = find.byKey(const Key('btn_mapa_zoom_out'));
      expect(btnZoomIn, findsOneWidget);
      expect(btnZoomOut, findsOneWidget);

      for (int i = 0; i < 15; i++) {
        await tester.tap(btnZoomIn);
        await tester.pump(const Duration(milliseconds: 30));
      }
      for (int i = 0; i < 15; i++) {
        await tester.tap(btnZoomOut);
        await tester.pump(const Duration(milliseconds: 30));
      }

      // 5b. Simular ráfaga rápida de rueda de mouse (30 eventos en 50ms) y verificar throttle sin cuelgues
      final centerMapa = tester.getCenter(find.byType(Dialog));
      for (int i = 0; i < 30; i++) {
        tester.binding.handlePointerEvent(
          PointerScrollEvent(
            position: centerMapa,
            scrollDelta: const Offset(0, -120),
          ),
        );
      }
      await tester.pump(const Duration(milliseconds: 150));
      for (int i = 0; i < 30; i++) {
        tester.binding.handlePointerEvent(
          PointerScrollEvent(
            position: centerMapa,
            scrollDelta: const Offset(0, 120),
          ),
        );
      }
      await tester.pumpAndSettle();

      // 6. Alternar entre 'Calles' y 'Satélite'
      await tester.tap(find.text('Calles'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Satélite'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      // 7. Confirmar con 'Usar estos valores'
      final btnUsar = find.text('Usar estos valores');
      expect(btnUsar, findsOneWidget);
      await tester.tap(btnUsar);
      await tester.pumpAndSettle();

      // 8. Verificar ruta retornada
      expect(rutaResultado, isNotNull);
      expect(rutaResultado!.kmIdaVuelta, 120.0);
      expect(rutaResultado!.minutosIdaVuelta, 120.0);
      expect(rutaResultado!.totalPeajesIdaVuelta, 0);
    });

    testWidgets(
      'Stress & Event Storm: Tormenta de zoom rápido (6 <-> 20), presupuesto de frame y cierre abrupto sin fugas',
      (tester) async {
        final fakeOsrm = _FakeOsrmRutaService();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () {
                      SelectorUbicacionRutaDialog.mostrar(
                        context,
                        osrmService: fakeOsrm,
                      );
                    },
                    child: const Text('Abrir Mapa Stress'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Mapa Stress'));
        await tester.pumpAndSettle();

        final centerMapa = tester.getCenter(find.byType(Dialog));
        final btnZoomIn = find.byKey(const Key('btn_mapa_zoom_in'));
        final btnZoomOut = find.byKey(const Key('btn_mapa_zoom_out'));

        // Medir con Stopwatch una tormenta combinada de zoom-in hasta 20 y zoom-out brusco hasta 6
        final stopwatch = Stopwatch()..start();

        // 1) Subir a zoom máximo (20) con taps rápidos sin pumpAndSettle intermedio
        for (int i = 0; i < 12; i++) {
          await tester.tap(btnZoomIn);
          await tester.pump(const Duration(milliseconds: 5));
        }

        // 2) Ráfaga de 40 eventos de rueda de mouse hacia atrás y adelante intercalados cada 4ms
        for (int i = 0; i < 40; i++) {
          tester.binding.handlePointerEvent(
            PointerScrollEvent(
              position: centerMapa,
              scrollDelta: Offset(0, i < 20 ? 240.0 : -240.0),
            ),
          );
          await tester.pump(const Duration(milliseconds: 4));
        }

        // 3) Bajar de golpe de zoom 20 a zoom 6 con botones sin esperar descarga de tiles
        for (int i = 0; i < 15; i++) {
          await tester.tap(btnZoomOut);
          await tester.pump(const Duration(milliseconds: 5));
        }

        stopwatch.stop();
        // Ningún bucle O(N^2) de módulo de tiles debe bloquear el hilo UI
        expect(stopwatch.elapsedMilliseconds, lessThan(1500));
        expect(tester.takeException(), isNull);

        // 4) Ráfaga de escritura en el buscador + cierre abrupto antes de que venza el debounce (400ms)
        final buscador = find.byType(TextField).first;
        await tester.enterText(buscador, 'Na');
        await tester.pump(const Duration(milliseconds: 20));
        await tester.enterText(buscador, 'Nara');
        await tester.pump(const Duration(milliseconds: 20));
        await tester.enterText(buscador, 'Naranjal');
        await tester.pump(const Duration(milliseconds: 50));

        // Cerrar el diálogo inmediatamente mientras el Timer de debounce sigue activo
        await tester.tap(find.byTooltip('Cerrar'));
        await tester.pumpAndSettle();

        // Avanzar el reloj 1 segundo para confirmar que el Timer fue cancelado en dispose()
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Escenario 2: SeccionAsistenciaSitioEvaluacion en Móvil y Escritorio', () {
    testWidgets('Responsividad sin overflow en resolución Móvil (360x800)', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SeccionAsistenciaSitioEvaluacion(
                ticket: ticketPrueba,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );

      // Emitir datos de sectores y tarifas
      fakeRepo.sectoresController.add(Right([sectorPrueba]));
      fakeRepo.tarifasController.add(Right(tarifasPrueba));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Asistencia en Sitio y Viáticos'), findsOneWidget);
    });

    testWidgets('Responsividad sin overflow en resolución Escritorio (1440x900)', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SeccionAsistenciaSitioEvaluacion(
                ticket: ticketPrueba,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );

      // Emitir datos de sectores y tarifas
      fakeRepo.sectoresController.add(Right([sectorPrueba]));
      fakeRepo.tarifasController.add(Right(tarifasPrueba));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Asistencia en Sitio y Viáticos'), findsOneWidget);
    });

    testWidgets('Deshabilitación inicial, selección de sector con propuesta automática, recálculos y 7 rubros', (tester) async {
      AsistenciaSitioEvaluacion? seleccionRecibida;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SeccionAsistenciaSitioEvaluacion(
                ticket: ticketPrueba,
                onChanged: (val) => seleccionRecibida = val,
              ),
            ),
          ),
        ),
      );

      // Emitir datos de sectores y tarifas
      fakeRepo.sectoresController.add(Right([sectorPrueba]));
      fakeRepo.tarifasController.add(Right(tarifasPrueba));
      await tester.pumpAndSettle();

      // 1. Antes de elegir sector: campos deshabilitados
      final textFormFields = tester.widgetList<TextFormField>(find.byType(TextFormField));
      // Los campos de técnicos, días, horas, km, peajes tienen enabled: false
      for (final field in textFormFields) {
        expect(field.enabled, isFalse);
      }

      // 2. Seleccionar un sector activo
      final dropdownSector = find.widgetWithText(DropdownButtonFormField<String>, 'Sector');
      expect(dropdownSector, findsOneWidget);
      await tester.tap(dropdownSector);
      await tester.pumpAndSettle();

      // Tap en 'Sector A'
      await tester.tap(find.text('Sector A').last);
      await tester.pumpAndSettle();

      // Verifica que se habilitaron los campos y se propuso la primera camaronera
      expect(seleccionRecibida, isNotNull);
      expect(seleccionRecibida!.sectorNombre, 'Sector A');
      expect(seleccionRecibida!.camaroneraNombre, 'Camaronera Norte');
      expect(seleccionRecibida!.km, 110.0);
      expect(seleccionRecibida!.horasViaje, 2.0);
      expect(seleccionRecibida!.peajes, 5.0);

      // Los campos ahora están habilitados
      final textFormFieldsActivos = tester.widgetList<TextFormField>(find.byType(TextFormField));
      for (final field in textFormFieldsActivos) {
        expect(field.enabled, isTrue);
      }

      // 3. Modificar FilterChips de comidas y verificar recálculo
      final pvpInicial = seleccionRecibida!.totalPvp;
      final costoInicial = seleccionRecibida!.totalCosto;

      // Pulsar chip de Merienda (estaba en false por defecto)
      final chipMerienda = find.widgetWithText(FilterChip, 'Merienda');
      expect(chipMerienda, findsOneWidget);
      await tester.tap(chipMerienda);
      await tester.pumpAndSettle();

      expect(seleccionRecibida!.incluyeMerienda, isTrue);
      expect(seleccionRecibida!.totalPvp, greaterThan(pvpInicial));
      expect(seleccionRecibida!.totalCosto, greaterThan(costoInicial));

      // 4. Abrir ExpansionTile y verificar los 7 rubros
      final expansionTile = find.text('Ver desglose detallado (7 rubros)');
      expect(expansionTile, findsOneWidget);
      await tester.ensureVisible(expansionTile);
      await tester.pumpAndSettle();
      await tester.tap(expansionTile);
      await tester.pumpAndSettle();

      // Verificar que se listan los rubros en el DataTable
      expect(find.text('Mano de obra: tiempo de viaje'), findsOneWidget);
      expect(find.text('Desayuno'), findsWidgets);
      expect(find.text('Almuerzo'), findsWidgets);
      expect(find.text('Merienda'), findsWidgets);
      expect(find.text('Peaje'), findsWidgets);
      expect(find.text('Camioneta por día'), findsOneWidget);
      expect(find.text('Camioneta por km'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Muestra botones de alta rápida y al crear un sector con NuevoSectorAsistenciaDialog se agrega y selecciona', (tester) async {
      AsistenciaSitioEvaluacion? seleccionRecibida;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SeccionAsistenciaSitioEvaluacion(
                ticket: ticketPrueba,
                esEditable: true,
                onChanged: (val) => seleccionRecibida = val,
              ),
            ),
          ),
        ),
      );

      // Emitir datos iniciales
      fakeRepo.sectoresController.add(Right([sectorPrueba]));
      fakeRepo.tarifasController.add(Right(tarifasPrueba));
      await tester.pumpAndSettle();

      // 1. Verificar que aparecen los botones de alta rápida
      final btnNuevoSector = find.byKey(const Key('btn_nuevo_sector_evaluacion'));
      final btnNuevaCamaronera = find.byKey(const Key('btn_nueva_camaronera_evaluacion'));
      expect(btnNuevoSector, findsOneWidget);
      expect(btnNuevaCamaronera, findsOneWidget);

      // 2. Abrir diálogo de nuevo sector
      await tester.tap(btnNuevoSector);
      await tester.pumpAndSettle();

      expect(find.byType(NuevoSectorAsistenciaDialog), findsOneWidget);

      // 3. Escribir nombre del nuevo sector
      final campoNombre = find.byKey(const Key('campo_nombre_nuevo_sector'));
      expect(campoNombre, findsOneWidget);
      await tester.enterText(campoNombre, 'CHURUTE');
      await tester.pumpAndSettle();

      // 4. Confirmar creación del sector
      final btnConfirmar = find.byKey(const Key('btn_confirmar_crear_sector'));
      expect(btnConfirmar, findsOneWidget);
      await tester.tap(btnConfirmar);
      await tester.pumpAndSettle();

      // 5. Verificar que el diálogo se cerró
      expect(find.byType(NuevoSectorAsistenciaDialog), findsNothing);

      // 6. Verificar que el sector se agregó y quedó seleccionado
      expect(seleccionRecibida, isNotNull);
      expect(seleccionRecibida!.sectorNombre, 'CHURUTE');
      expect(tester.takeException(), isNull);
    });
  });
}
