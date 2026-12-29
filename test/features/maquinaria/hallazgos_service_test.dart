// test/features/maquinaria/hallazgos_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/hallazgo_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/hallazgos_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/mantenimiento_interno_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/origen_inspeccion.dart';

void main() {
  group('extraer', () {
    test('extraer: sin hallazgos', () {
      // Arrange
      final m = _mov(
        activos: const ActivosViaje(serieMaquina: 'AQ6'),
        secciones: [
          _seccion(SeccionChecklist.hidraulico, [
            _item('hid_fugas_aceite', 'Fugas de aceite', EstadoItem.buenEstado),
            _item('hid_bomba', 'Bomba hidráulica', EstadoItem.buenEstado),
          ]),
        ],
      );

      // Act
      final resultado = HallazgosService.extraer(m);

      // Assert
      expect(resultado, isEmpty);
    });

    test('extraer: toma mal y no operativo', () {
      // Arrange
      final m = _mov(
        activos: const ActivosViaje(serieMaquina: 'AQ6'),
        secciones: [
          _seccion(SeccionChecklist.hidraulico, [
            _item('hid_fugas_aceite', 'Fugas de aceite', EstadoItem.malEstadoOperativo),
            _item('hid_bomba', 'Bomba hidráulica', EstadoItem.noOperativo),
          ]),
        ],
      );

      // Act
      final resultado = HallazgosService.extraer(m);

      // Assert
      expect(
        resultado.map((h) => h.estado).toList(),
        [EstadoItem.malEstadoOperativo, EstadoItem.noOperativo],
      );
    });

    test('extraer: ignora el kit de accesorios', () {
      // Arrange
      final m = _mov(
        activos: const ActivosViaje(serieMaquina: 'AQ6'),
        secciones: [
          _seccion(SeccionChecklist.accesorios, [
            _item('acc_bomba_repuesto', 'Bomba de repuesto', EstadoItem.malEstadoOperativo),
          ]),
        ],
      );

      // Act
      final resultado = HallazgosService.extraer(m);

      // Assert
      expect(resultado, isEmpty);
    });

    test('extraer: ignora ítems sin revisar', () {
      // Arrange
      final m = _mov(
        activos: const ActivosViaje(serieMaquina: 'AQ6'),
        secciones: [
          _seccion(SeccionChecklist.hidraulico, [
            _item('hid_fugas_aceite', 'Fugas de aceite', null),
          ]),
        ],
      );

      // Act
      final resultado = HallazgosService.extraer(m);

      // Assert
      expect(resultado, isEmpty);
    });

    test('extraer: ignora sección de un activo sin serie', () {
      // Arrange
      final m = _mov(
        activos: const ActivosViaje(serieMaquina: 'AQ6'),
        secciones: [
          _seccion(SeccionChecklist.caracolYChute, [
            _item('car_chute', 'Chute', EstadoItem.malEstadoOperativo),
          ]),
        ],
      );

      // Act
      final resultado = HallazgosService.extraer(m);

      // Assert
      expect(resultado, isEmpty);
    });
  });

  group('agruparPorActivo', () {
    test('agruparPorActivo: máquina y caracol dañados', () {
      // Arrange
      final m = _mov(
        activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'CP1'),
        secciones: [
          _seccion(SeccionChecklist.hidraulico, [
            _item('hid_fugas_aceite', 'Fugas de aceite', EstadoItem.malEstadoOperativo),
          ]),
          _seccion(SeccionChecklist.caracolYChute, [
            _item('car_chute', 'Chute', EstadoItem.noOperativo),
          ]),
        ],
      );

      // Act
      final grupos = HallazgosService.agruparPorActivo(m);

      // Assert
      expect(grupos, hasLength(2));
      expect(grupos[0].activo, TipoActivoMaquinaria.maquina);
      expect(grupos[0].serie, 'AQ6');
      expect(grupos[1].activo, TipoActivoMaquinaria.caracol);
      expect(grupos[1].serie, 'CP1');
    });

    test('agruparPorActivo: activo sin daño no genera grupo', () {
      // Arrange
      final m = _mov(
        activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'CP1'),
        secciones: [
          _seccion(SeccionChecklist.hidraulico, [
            _item('hid_fugas_aceite', 'Fugas de aceite', EstadoItem.buenEstado),
          ]),
          _seccion(SeccionChecklist.caracolYChute, [
            _item('car_chute', 'Chute', EstadoItem.malEstadoOperativo),
          ]),
        ],
      );

      // Act
      final grupos = HallazgosService.agruparPorActivo(m);

      // Assert
      expect(grupos, hasLength(1));
      expect(grupos.single.activo, TipoActivoMaquinaria.caracol);
    });
  });

  group('filtrarNuevos', () {
    test('filtrarNuevos: sin OT existente', () {
      // Arrange
      final g = _grupo([_hallazgo('hid_fugas_aceite'), _hallazgo('hid_mangueras')]);

      // Act
      final resultado = HallazgosService.filtrarNuevos(g, null);

      // Assert
      expect(resultado.nuevos, equals(g.hallazgos));
      expect(resultado.duplicados, isEmpty);
    });

    test('filtrarNuevos: quita los ya reportados', () {
      // Arrange
      final g = _grupo([_hallazgo('hid_fugas_aceite'), _hallazgo('hid_mangueras')]);
      final origen = OrigenInspeccion(
        activoTipo: 'maquina',
        serie: 'AQ6',
        componentes: [_componente('hid_fugas_aceite')],
      );

      // Act
      final resultado = HallazgosService.filtrarNuevos(g, origen);

      // Assert
      expect(resultado.duplicados.map((h) => h.itemId).toList(), ['hid_fugas_aceite']);
      expect(resultado.nuevos.map((h) => h.itemId).toList(), ['hid_mangueras']);
    });

    test('filtrarNuevos: una pieza dada de baja vuelve a reportarse', () {
      // Arrange
      final g = _grupo([_hallazgo('hid_fugas_aceite')]);
      final origen = OrigenInspeccion(
        activoTipo: 'maquina',
        serie: 'AQ6',
        componentes: [
          _componente(
            'hid_fugas_aceite',
            baja: BajaComponente(
              motivo: MotivoBajaComponente.yaReparado,
              nota: 'Cambiado en taller',
              porNombre: 'Admin',
              fecha: DateTime(2026, 1, 1),
            ),
          ),
        ],
      );

      // Act
      final resultado = HallazgosService.filtrarNuevos(g, origen);

      // Assert
      expect(resultado.nuevos.map((h) => h.itemId).toList(), ['hid_fugas_aceite']);
      expect(resultado.duplicados, isEmpty);
    });
  });

  group('detalleDefecto', () {
    test('detalleDefecto: incluye código, camaronera y componentes', () {
      // Arrange
      final m = _mov(
        tipo: TipoMovimiento.salida,
        camaronera: 'EXPALSA',
        activos: const ActivosViaje(serieMaquina: 'AQ6'),
      );
      final g = _grupo([_hallazgo('hid_fugas_aceite', nombre: 'Fugas de aceite')]);

      // Act
      final detalle = HallazgosService.detalleDefecto(m, g);

      // Assert
      expect(detalle, contains('MOV-00012'));
      expect(detalle, contains('EXPALSA'));
      expect(detalle, contains('Fugas de aceite'));
      expect(detalle, contains('Mal estado operativo'));
      expect(detalle.length, greaterThanOrEqualTo(10));
    });
  });

  group('tipoActivoMantenimiento', () {
    test('tipoActivoMantenimiento: máquina en bombas', () {
      // Arrange
      const serie = 'BT1';
      final seriesBomba = {'bt1'};

      // Act
      final resultado = HallazgosService.tipoActivoMantenimiento(
        TipoActivoMaquinaria.maquina,
        serie,
        seriesBomba,
      );

      // Assert
      expect(resultado, TipoActivoMantenimiento.bombaTransferencia);
    });

    test('tipoActivoMantenimiento: máquina otra, caracol y contador', () {
      // Arrange
      const seriesBomba = <String>{};

      // Act
      final maquina = HallazgosService.tipoActivoMantenimiento(
        TipoActivoMaquinaria.maquina,
        'AQ6',
        seriesBomba,
      );
      final caracol = HallazgosService.tipoActivoMantenimiento(
        TipoActivoMaquinaria.caracol,
        'AQ3',
        seriesBomba,
      );
      final contador = HallazgosService.tipoActivoMantenimiento(
        TipoActivoMaquinaria.contador,
        'C1',
        seriesBomba,
      );

      // Assert
      expect(maquina, TipoActivoMantenimiento.cosechadora);
      expect(caracol, TipoActivoMantenimiento.caracol);
      expect(contador, TipoActivoMantenimiento.contador);
    });
  });

  group('esVideo', () {
    test('esVideo: detecta videos por extensión', () {
      // Arrange
      const video =
          'https://firebasestorage.googleapis.com/v0/b/aquaspot/o/maquinaria%2Fm1%2Fvideo%2F1_a.MP4?alt=media';
      const foto =
          'https://firebasestorage.googleapis.com/v0/b/aquaspot/o/maquinaria%2Fm1%2Ffoto%2F1.jpg?alt=media';

      // Act
      final esVideoMp4 = HallazgosService.esVideo(video);
      final esVideoJpg = HallazgosService.esVideo(foto);

      // Assert
      expect(esVideoMp4, isTrue);
      expect(esVideoJpg, isFalse);
    });
  });

  group('clasificarEvidencias', () {
    test('clasificarEvidencias: separa fotos y videos sin repetir', () {
      // Arrange
      final urls = [
        'https://x/o/foto1.jpg?alt=media',
        'https://x/o/foto2.jpg?alt=media',
        'https://x/o/video1.mp4?alt=media',
        'https://x/o/foto1.jpg?alt=media',
        '',
      ];

      // Act
      final resultado = HallazgosService.clasificarEvidencias(urls);

      // Assert
      expect(resultado.fotos, hasLength(2));
      expect(resultado.videos, hasLength(1));
    });
  });

  group('componentesDe', () {
    test('componentesDe: arma los componentes', () {
      // Arrange
      final m = _mov(activos: const ActivosViaje(serieMaquina: 'AQ6'));
      final h = _hallazgo('hid_fugas_aceite', nombre: 'Fugas de aceite');

      // Act
      final resultado = HallazgosService.componentesDe(m, [h]);

      // Assert
      expect(resultado, hasLength(1));
      final c = resultado.single;
      expect(c.movimientoId, 'mov-1');
      expect(c.movimientoCodigo, 'MOV-00012');
      expect(c.seccion, 'Sistema hidráulico');
      expect(c.estado, 'malEstadoOperativo');
      expect(c.baja, isNull);
    });
  });

  group('datosParaOt', () {
    test('datosParaOt: máquina con horómetro y foto', () {
      // Arrange
      final m = _mov(
        activos: const ActivosViaje(serieMaquina: 'AQ6'),
        horometro: 120.5,
        urlFotoHorometro: 'https://x/o/horometro.jpg?alt=media',
      );
      final h = _hallazgo('hid_fugas_aceite');
      final g = _grupo([h]);

      // Act
      final datos = HallazgosService.datosParaOt(
        m,
        g,
        detalle: 'Fuga de aceite en la bomba hidráulica',
        elegidos: [h],
        tipoActivo: TipoActivoMantenimiento.cosechadora,
      );

      // Assert
      expect(datos.tipoMantenimiento, TipoMantenimiento.correctivo);
      expect(datos.serieOPlaca, 'AQ6');
      expect(datos.fechaHora, m.fecha);
      expect(datos.horometro, 120.5);
      expect(datos.tieneFotoLectura, isTrue);
    });

    test('datosParaOt: caracol sin horómetro', () {
      // Arrange
      final m = _mov(
        activos: const ActivosViaje(serieCaracol: 'CP1'),
        horometro: 120.5,
        urlFotoHorometro: 'https://x/o/horometro.jpg?alt=media',
      );
      final h = _hallazgo(
        'car_chute',
        activo: TipoActivoMaquinaria.caracol,
        serie: 'CP1',
        seccion: SeccionChecklist.caracolYChute,
      );
      final g = _grupo([h], activo: TipoActivoMaquinaria.caracol, serie: 'CP1');

      // Act
      final datos = HallazgosService.datosParaOt(
        m,
        g,
        detalle: 'Chute roto en el caracol de préstamo',
        elegidos: [h],
        tipoActivo: TipoActivoMantenimiento.caracol,
      );

      // Assert
      expect(datos.horometro, isNull);
      expect(datos.tieneFotoLectura, isFalse);
    });

    test('datosParaOt: cuenta fotos y videos más los extra', () {
      // Arrange
      final m = _mov(
        activos: const ActivosViaje(serieMaquina: 'AQ6'),
        horometro: 120.5,
        urlFotoHorometro: 'https://x/o/horometro.jpg?alt=media',
      );
      final elegidos = [
        _hallazgo(
          'hid_fugas_aceite',
          evidencias: ['https://x/o/foto1.jpg?alt=media', 'https://x/o/foto2.jpg?alt=media'],
        ),
        _hallazgo('hid_bomba', evidencias: ['https://x/o/video1.mp4?alt=media']),
      ];
      final g = _grupo(elegidos);

      // Act
      final datos = HallazgosService.datosParaOt(
        m,
        g,
        detalle: 'Fuga de aceite y bomba con ruido',
        elegidos: elegidos,
        tipoActivo: TipoActivoMantenimiento.cosechadora,
        fotosExtra: 1,
      );

      // Assert
      expect(datos.cantidadFotos, 3);
      expect(datos.cantidadVideos, 1);
    });
  });
}

// ------------------------------------------------------------------ Helpers

/// Movimiento de prueba con valores fijos; cada test cambia solo lo que importa.
MovimientoMaquinaria _mov({
  TipoMovimiento tipo = TipoMovimiento.salida,
  ActivosViaje activos = const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'CP1', serieContador: 'C1'),
  String camaronera = 'EXPALSA',
  double? horometro,
  String? urlFotoHorometro,
  List<SeccionInspeccion> secciones = const [],
}) =>
    MovimientoMaquinaria(
      id: 'mov-1',
      codigo: 'MOV-00012',
      tipo: tipo,
      fecha: DateTime(2026, 1, 1, 8, 30),
      activos: activos,
      horometro: horometro,
      urlFotoHorometro: urlFotoHorometro,
      camaronera: camaronera,
      reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Operador', rol: 'operador'),
      recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Supervisor', rol: 'supervisor'),
      secciones: secciones,
      resumen: const ResumenInspeccion(buenos: 0, malos: 0, noOperativos: 0, sinRevisar: 0),
      creadoEn: DateTime(2026, 1, 1, 8, 30),
    );

ItemInspeccion _item(String itemId, String nombre, EstadoItem? estado, {List<String> evidencias = const []}) =>
    ItemInspeccion(itemId: itemId, nombre: nombre, estado: estado, evidenciasUrls: evidencias);

SeccionInspeccion _seccion(SeccionChecklist seccion, List<ItemInspeccion> items) =>
    SeccionInspeccion(seccion: seccion, items: items);

HallazgoInspeccion _hallazgo(
  String itemId, {
  String? nombre,
  TipoActivoMaquinaria activo = TipoActivoMaquinaria.maquina,
  String serie = 'AQ6',
  SeccionChecklist seccion = SeccionChecklist.hidraulico,
  EstadoItem estado = EstadoItem.malEstadoOperativo,
  List<String> evidencias = const [],
}) =>
    HallazgoInspeccion(
      activo: activo,
      serie: serie,
      seccion: seccion,
      itemId: itemId,
      nombre: nombre ?? 'Ítem $itemId',
      estado: estado,
      evidenciasUrls: evidencias,
    );

GrupoHallazgos _grupo(
  List<HallazgoInspeccion> hallazgos, {
  TipoActivoMaquinaria activo = TipoActivoMaquinaria.maquina,
  String serie = 'AQ6',
}) =>
    GrupoHallazgos(activo: activo, serie: serie, hallazgos: hallazgos);

ComponenteInspeccion _componente(String itemId, {BajaComponente? baja}) => ComponenteInspeccion(
      movimientoId: 'mov-0',
      movimientoCodigo: 'MOV-00011',
      itemId: itemId,
      nombre: 'Ítem $itemId',
      seccion: 'Sistema hidráulico',
      estado: 'malEstadoOperativo',
      baja: baja,
    );
