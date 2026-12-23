import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_activo.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/referencia_salida.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/camaroneras_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/permisos_disponibilidad_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/permisos_recepcion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/regla_movimiento_activos_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/regla_retorno_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/retorno_activos_service.dart';

EstadoActivo _e(
  String serie,
  TipoActivoMaquinaria tipo,
  UbicacionActivo ubi, {
  bool? disponible,
  bool pendiente = false,
  String? camaronera,
}) =>
    EstadoActivo(
      serie: serie,
      tipo: tipo,
      ubicacion: ubi,
      camaronera: camaronera,
      disponible: disponible,
      recepcionPendiente: pendiente,
    );

void main() {
  group('Salida: qué activos se ofrecen', () {
    final estados = [
      _e('AQ1', TipoActivoMaquinaria.maquina, UbicacionActivo.taller),
      _e('AQ2', TipoActivoMaquinaria.maquina, UbicacionActivo.camaronera, camaronera: 'VITAPRO'),
      _e('AQ3', TipoActivoMaquinaria.maquina, UbicacionActivo.taller, disponible: false),
      _e('AQ1', TipoActivoMaquinaria.caracol, UbicacionActivo.camaronera, camaronera: 'OMARSA'),
    ];

    test('Quita lo que está en camaronera y lo no disponible; lo demás sale', () {
      final o = ReglaMovimientoActivosService.opcionesSalida(
        maquinas: ['AQ1', 'AQ2', 'AQ3', 'AQ4'],
        caracoles: ['AQ1', 'CP1'],
        contadores: ['C1'],
        estados: estados,
      );
      expect(o.maquinas, ['AQ1', 'AQ4']); // AQ4 sin estado conocido se ofrece
      expect(o.caracoles, ['CP1']); // el caracol AQ1 salió; la máquina AQ1 no
      expect(o.contadores, ['C1']);
    });

    test('Sin estados, se ofrece todo el catálogo', () {
      final o = ReglaMovimientoActivosService.opcionesSalida(
        maquinas: ['AQ1'],
        caracoles: const [],
        contadores: const [],
        estados: const [],
      );
      expect(o.maquinas, ['AQ1']);
    });

    test('Disponibilidad sin fijar cuenta como disponible', () {
      expect(_e('X', TipoActivoMaquinaria.maquina, UbicacionActivo.taller).estaDisponible, isTrue);
    });
  });

  group('Candado al guardar', () {
    final estados = [
      _e('AQ2', TipoActivoMaquinaria.maquina, UbicacionActivo.camaronera,
          camaronera: 'VITAPRO', pendiente: true),
      _e('AQ3', TipoActivoMaquinaria.maquina, UbicacionActivo.taller, disponible: false),
      _e('AQ5', TipoActivoMaquinaria.maquina, UbicacionActivo.camaronera, camaronera: 'OMARSA'),
    ];
    ActivosViaje v(String serie) => ActivosViaje(serieMaquina: serie);

    test('Salida de algo que ya está en camaronera: se rechaza', () {
      final msg = ReglaMovimientoActivosService.validar(TipoMovimiento.salida, v('AQ2'), estados);
      expect(msg, contains('ya está en VITAPRO'));
    });

    test('Salida de algo no disponible: se rechaza', () {
      final msg = ReglaMovimientoActivosService.validar(TipoMovimiento.salida, v('AQ3'), estados);
      expect(msg, contains('no está disponible'));
    });

    test('Retorno con la recepción de la salida sin confirmar: se rechaza', () {
      final msg = ReglaMovimientoActivosService.validar(TipoMovimiento.retorno, v('AQ2'), estados);
      expect(msg, contains('Falta que confirmen la recepción'));
    });

    test('Retorno de algo que no está en camaronera: se rechaza', () {
      final msg = ReglaMovimientoActivosService.validar(TipoMovimiento.retorno, v('AQ3'), estados);
      expect(msg, contains('no está en una camaronera'));
    });

    test('Retorno de algo en camaronera ya confirmado: pasa', () {
      expect(
        ReglaMovimientoActivosService.validar(TipoMovimiento.retorno, v('AQ5'), estados),
        isNull,
      );
    });

    test('Activo sin estado registrado: no se bloquea', () {
      expect(
        ReglaMovimientoActivosService.validar(TipoMovimiento.salida, v('NUEVO'), estados),
        isNull,
      );
    });
  });

  group('Retorno habilitado por la confirmación', () {
    final estados = [
      _e('AQ2', TipoActivoMaquinaria.maquina, UbicacionActivo.camaronera, pendiente: true),
      _e('AQ5', TipoActivoMaquinaria.maquina, UbicacionActivo.camaronera),
    ];

    test('Solo se ofrecen los de camaronera con recepción confirmada', () {
      expect(RetornoActivosService.opciones(estados).maquinas, ['AQ5']);
    });

    test('Lista las series que esperan confirmación', () {
      expect(ReglaMovimientoActivosService.pendientesDeConfirmar(estados), ['AQ2']);
    });
  });

  group('Permisos de recepción', () {
    test('Admin y supervisor ven todas; los demás solo las suyas', () {
      expect(PermisosRecepcionService.veTodas('admin'), isTrue);
      expect(PermisosRecepcionService.veTodas('supervisor'), isTrue);
      expect(PermisosRecepcionService.veTodas('operador'), isFalse);
      expect(PermisosRecepcionService.veTodas('tecnico'), isFalse);
    });

    test('Confirma el designado y el admin; el supervisor no', () {
      bool puede(String rol, String uid) =>
          PermisosRecepcionService.puedeConfirmar(rol: rol, uidUsuario: uid, recibeUid: 'OP1');
      expect(puede('operador', 'OP1'), isTrue);
      expect(puede('operador', 'OP2'), isFalse);
      expect(puede('admin', 'ADM'), isTrue);
      expect(puede('supervisor', 'SUP'), isFalse);
      expect(puede('supervisor', 'OP1'), isFalse);
    });

    test('Detecta cuando confirma otra persona por el designado', () {
      expect(PermisosRecepcionService.esEnNombreDeOtro(uidUsuario: 'ADM', recibeUid: 'OP1'), isTrue);
      expect(PermisosRecepcionService.esEnNombreDeOtro(uidUsuario: 'OP1', recibeUid: 'OP1'), isFalse);
    });
  });

  group('Permiso de disponibilidad', () {
    test('Solo supervisor y administrador cambian la disponibilidad', () {
      expect(PermisosDisponibilidadService.puedeCambiar('supervisor'), isTrue);
      expect(PermisosDisponibilidadService.puedeCambiar('admin'), isTrue);
      expect(PermisosDisponibilidadService.puedeCambiar('tecnico'), isFalse);
      expect(PermisosDisponibilidadService.puedeCambiar('operador'), isFalse);
      expect(PermisosDisponibilidadService.puedeCambiar('logistica'), isFalse);
    });
  });

  group('Accesorios "No lleva"', () {
    test('Se guarda como cantidad 0 en buen estado', () {
      final r = ReglaRetornoService.respuestaNoLleva('acc_x');
      expect(r.noLleva, isTrue);
      expect(r.estado, EstadoItem.buenEstado);
      expect(const RespuestaItem(itemId: 'a', cantidad: 3).noLleva, isFalse);
      expect(const RespuestaItem(itemId: 'a').noLleva, isFalse);
    });

    test('En el retorno, lo que salió "No lleva" queda respondido solo', () {
      const ref = ReferenciaSalida(items: {
        'acc_a': ItemInspeccion(itemId: 'acc_a', nombre: 'A', cantidad: 0),
        'acc_b': ItemInspeccion(itemId: 'acc_b', nombre: 'B', cantidad: 2),
      });
      final r = ReglaRetornoService.conNoLlevaDeLaSalida(const {}, ref);
      expect(r['acc_a']?.noLleva, isTrue);
      expect(r.containsKey('acc_b'), isFalse);
    });

    test('El "No lleva" del retorno conserva el estado con que salió (no lo mejora)', () {
      const ref = ReferenciaSalida(items: {
        'car_acople_rapido_adicional': ItemInspeccion(
          itemId: 'car_acople_rapido_adicional',
          nombre: 'Acople',
          estado: EstadoItem.malEstadoOperativo,
          cantidad: 0,
        ),
      });
      final r = ReglaRetornoService.conNoLlevaDeLaSalida(const {}, ref);
      expect(r['car_acople_rapido_adicional']?.estado, EstadoItem.malEstadoOperativo);
      expect(ReglaRetornoService.violaciones(r, ref), isEmpty);
    });

    test('Un accesorio que no llevaba no genera aviso de faltante', () {
      const ref = ReferenciaSalida(items: {
        'acc_a': ItemInspeccion(itemId: 'acc_a', nombre: 'A', cantidad: 0),
      });
      final r = ReglaRetornoService.conNoLlevaDeLaSalida(const {}, ref);
      expect(ReglaRetornoService.accesoriosFaltantes(r, ref), isEmpty);
    });
  });

  group('Camaroneras de Maquinaria', () {
    test('Une sin repetir; la escritura de Sectores gana', () {
      final r = CamaronerasMaquinariaService.unir(
        ['Vitapro', 'Santa Priscila'],
        ['VITAPRO', 'SANTA PRISCILA', 'OMARSA', 'COSTA CAMARÓN'],
      );
      expect(r, ['Costa Camarón'.toUpperCase(), 'OMARSA', 'Santa Priscila', 'Vitapro']);
    });

    test('Ignora tildes, mayúsculas y espacios sobrantes', () {
      final r = CamaronerasMaquinariaService.unir(
        ['Costa Camarón'],
        ['COSTA  CAMARON '],
      );
      expect(r, ['Costa Camarón']);
    });

    test('Unifica Marinasol y Jesús del Gran Poder', () {
      final r = CamaronerasMaquinariaService.unir(
        ['Marinasol'],
        ['MARINASOL S.A.', 'JESUS DE EL GRAN PODER', 'JESUS DEL GRAN PODER'],
      );
      expect(r.where((n) => n.toUpperCase().startsWith('MARINASOL')), ['Marinasol']);
      expect(r.where((n) => n.contains('GRAN PODER')), ['JESUS DE EL GRAN PODER']);
    });
  });
}
