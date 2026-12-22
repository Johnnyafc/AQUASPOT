// test/features/maquinaria/constructor_movimiento_test.dart
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/datos_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/constructor_movimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

void main() {
  group('ConstructorMovimientoService', () {
    group('armar', () {
      test('armar: datos válidos AQ6', () {
        // Arrange
        final datos = _datos();

        // Act
        final m = _armar(datos: datos);

        // Assert
        expect(m.codigo, '');
        expect(m.confirmacion.confirmada, isFalse);
        expect(m.creadoEn, DateTime(2026, 3, 5, 10, 30));
        expect(m.camaronera, 'Camanglar');
      });

      test('armar: snapshot de secciones', () {
        // Arrange
        final datos = _datos();

        // Act
        final m = _armar(datos: datos);

        // Assert
        expect(m.secciones.map((s) => s.seccion).toList(), [
          SeccionChecklist.hidraulico,
          SeccionChecklist.electrico,
          SeccionChecklist.motorDiesel,
          SeccionChecklist.mecanico,
          SeccionChecklist.accesorios,
        ]);
        expect(_nombres(m, 0), [
          'Nivel de aceite',
          'Estado del aceite',
          'Válvula de paso hidráulica',
          'Válvula de alivio',
          'Manómetro',
          'Mando hidráulico',
          'Estado de acoples rápidos',
          'Mangueras hidráulicas de la máquina',
          'Fugas de aceite',
        ]);
        expect(_nombres(m, 1), [
          'Encendido de COMAP',
          'Luces',
          'Sensor de temperatura',
          'Sensor de presión',
          'Limpieza de tablero principal',
          'Revisión visual de cableado',
        ]);
        expect(_nombres(m, 2), [
          'Nivel de combustible',
          'Nivel de aceite de motor',
          'Estado de aceite de motor',
          'Nivel de refrigerante',
          'Estado de refrigerante',
          'Tensión/estado de banda de motor',
          'Purga de filtro separador de agua',
          'Limpieza de panal de radiador',
          'Bornes de batería',
          'Válvula de paso de combustible',
          'Chicote',
        ]);
        expect(_nombres(m, 3), [
          'Eje motriz',
          'Llantas',
          'Fisuras en chasis',
          'Fisuras en tolva',
          'Parrilla de tolva',
          'Camisa de jalón',
          'Jalón',
          'Patas mecánicas',
        ]);
        expect(_nombres(m, 4), [
          'Extensiones hidráulicas',
          'Abrazadera de enganche de 10"',
          'Abrazadera de enganche de 8"',
          'Ligas de empaque',
          'Codo de 90°',
          'Codo de 65°',
          'Mangueras anilladas hembra/macho',
          'Manguera anillada de desagüe',
          'Manguera flexible de desagüe',
          'Manguera de descarga de camarón',
          "Manguera de 6' - 5 m",
          "Manguera de 8' - 5 m",
          "Tubo de PVC de 8' - 5 m",
        ]);
      });

      test('armar: ítem sin responder', () {
        // Arrange
        final datos = _datos();

        // Act
        final m = _armar(datos: datos);
        final item = _itemDe(m, 'hid_nivel_aceite');

        // Assert
        expect(item.estado, isNull);
        expect(item.cantidad, isNull);
        expect(item.comentario, '');
      });

      test('armar: evidencias por ítem', () {
        // Arrange
        final datos = _datos();
        final urlsEvidencias = {
          'hid_fugas_aceite': ['https://test/fuga-1.jpg', 'https://test/fuga-2.jpg'],
        };

        // Act
        final m = _armar(datos: datos, urlsEvidencias: urlsEvidencias);

        // Assert
        expect(
          _itemDe(m, 'hid_fugas_aceite').evidenciasUrls,
          ['https://test/fuga-1.jpg', 'https://test/fuga-2.jpg'],
        );
        expect(_itemDe(m, 'hid_nivel_aceite').evidenciasUrls, isEmpty);
      });

      test('armar: resumen', () {
        // Arrange
        final datos = _datos(respuestas: _respuestasResumen());

        // Act
        final m = _armar(datos: datos);

        // Assert
        expect(m.resumen.buenos, 3);
        expect(m.resumen.malos, 1);
        expect(m.resumen.noOperativos, 1);
        expect(m.resumen.sinRevisar, 42);
      });

      test('armar: urls de foto y video', () {
        // Arrange
        final datos = _datos();

        // Act
        final m = _armar(
          datos: datos,
          urlFotoHorometro: 'https://test/horometro.jpg',
          urlVideoFinal: 'https://test/video.mp4',
        );

        // Assert
        expect(m.urlFotoHorometro, 'https://test/horometro.jpg');
        expect(m.urlVideoFinal, 'https://test/video.mp4');
      });
    });
  });
}

PersonaMovimiento _reporta() =>
    const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor');

PersonaMovimiento _recibe() =>
    const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador');

ArchivoAdjunto _foto() => ArchivoAdjunto(
      bytes: Uint8List.fromList([1]),
      nombre: 'horometro.jpg',
      tipoContenido: 'image/jpeg',
    );

/// Datos válidos de una AQ6. La camaronera trae espacios a propósito (se recorta).
DatosMovimiento _datos({
  Map<String, RespuestaItem> respuestas = const {},
}) =>
    DatosMovimiento(
      tipo: TipoMovimiento.salida,
      fecha: DateTime(2026, 1, 1),
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
      horometro: 2631,
      fotoHorometro: _foto(),
      camaronera: '  Camanglar  ',
      reporta: _reporta(),
      recibe: _recibe(),
      respuestas: respuestas,
    );

MovimientoMaquinaria _armar({
  DatosMovimiento? datos,
  Map<String, List<String>> urlsEvidencias = const {},
  String? urlFotoHorometro,
  String? urlVideoFinal,
}) =>
    ConstructorMovimientoService.armar(
      id: 'mov-1',
      datos: datos ?? _datos(),
      capacidades: CapacidadesMaquinariaService.combinar(null),
      usuario: _reporta(),
      urlFotoHorometro: urlFotoHorometro,
      urlsEvidencias: urlsEvidencias,
      urlVideoFinal: urlVideoFinal,
      ahora: DateTime(2026, 3, 5, 10, 30),
    );

ItemInspeccion _itemDe(MovimientoMaquinaria m, String itemId) =>
    m.secciones.expand((s) => s.items).firstWhere((i) => i.itemId == itemId);

List<String> _nombres(MovimientoMaquinaria m, int indiceSeccion) =>
    m.secciones[indiceSeccion].items.map((i) => i.nombre).toList();

RespuestaItem _resp(String id, EstadoItem estado, {int? cantidad}) =>
    RespuestaItem(itemId: id, estado: estado, cantidad: cantidad);

/// Respuestas para el resumen: 3 buenos, 1 malo, 1 no operativo y 42 sin revisar
/// (48 ítems aplicables a AQ6). El ítem de báscula no aplica y no debe contar.
Map<String, RespuestaItem> _respuestasResumen() => {
      'hid_nivel_aceite': _resp('hid_nivel_aceite', EstadoItem.buenEstado),
      'ele_luces': _resp('ele_luces', EstadoItem.malEstadoOperativo),
      'mot_nivel_combustible': _resp('mot_nivel_combustible', EstadoItem.noOperativo),
      'mec_patas': _resp('mec_patas', EstadoItem.buenEstado),
      'acc_extensiones_hidraulicas':
          _resp('acc_extensiones_hidraulicas', EstadoItem.buenEstado, cantidad: 2),
      'ele_calibracion': _resp('ele_calibracion', EstadoItem.buenEstado),
    };
