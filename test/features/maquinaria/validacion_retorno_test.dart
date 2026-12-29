// test/features/maquinaria/validacion_retorno_test.dart
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/datos_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/referencia_salida.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/validacion_movimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'respuestas_completas_helper.dart';

void main() {
  group('ValidacionMovimientoService', () {
    group('validar', () {
      test('validar: retorno con mejora', () {
        // Arrange
        final ref = _referenciaFugas();
        final d = _valido(
          tipo: TipoMovimiento.retorno,
          respuestas: {
            ..._respuestasValidas(),
            'hid_fugas_aceite': _resp('hid_fugas_aceite', EstadoItem.buenEstado),
          },
        );
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(
          d,
          capacidades: caps,
          referencia: ref,
        );

        // Assert
        expect(
          errores,
          contains('No se puede mejorar "Fugas de aceite": salió en Mal estado operativo.'),
        );
      });

      test('validar: sin referencia no valida mejoras', () {
        // Arrange
        final d = _valido(
          tipo: TipoMovimiento.retorno,
          respuestas: {
            ..._respuestasValidas(),
            'hid_fugas_aceite': _resp('hid_fugas_aceite', EstadoItem.buenEstado),
          },
        );
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(
          d,
          capacidades: caps,
          referencia: null,
        );

        // Assert
        expect(errores, isEmpty);
      });

      test('validar: una salida ignora la referencia', () {
        // Arrange
        final ref = _referenciaFugas();
        final d = _valido(
          tipo: TipoMovimiento.salida,
          respuestas: {
            ..._respuestasValidas(),
            'hid_fugas_aceite': _resp('hid_fugas_aceite', EstadoItem.buenEstado),
          },
        );
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(
          d,
          capacidades: caps,
          referencia: ref,
        );

        // Assert
        expect(errores.where((e) => e.startsWith('No se puede mejorar')), isEmpty);
      });
    });

    group('puedeGuardar', () {
      test('puedeGuardar: retorno válido', () {
        // Arrange
        final ref = _referenciaFugas();
        final d = _valido(
          tipo: TipoMovimiento.retorno,
          respuestas: {
            ..._respuestasValidas(),
            'hid_fugas_aceite': _resp('hid_fugas_aceite', EstadoItem.malEstadoOperativo),
          },
        );
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final puede = ValidacionMovimientoService.puedeGuardar(
          d,
          capacidades: caps,
          referencia: ref,
        );

        // Assert
        expect(puede, isTrue);
      });
    });
  });
}

/// Lo que salió: el ítem de fugas de aceite estaba en mal estado operativo.
ReferenciaSalida _referenciaFugas() => const ReferenciaSalida(items: {
      'hid_fugas_aceite': ItemInspeccion(
        itemId: 'hid_fugas_aceite',
        nombre: 'Fugas de aceite',
        estado: EstadoItem.malEstadoOperativo,
      ),
    });

DateTime _fecha() => DateTime(2026, 1, 1);

PersonaMovimiento _reporta() =>
    const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor');

PersonaMovimiento _recibe() =>
    const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador');

ArchivoAdjunto _foto() => ArchivoAdjunto(
      bytes: Uint8List.fromList([1]),
      nombre: 'horometro.jpg',
      tipoContenido: 'image/jpeg',
    );

RespuestaItem _resp(String id, EstadoItem estado, {int? cantidad}) =>
    RespuestaItem(itemId: id, estado: estado, cantidad: cantidad);

/// Respuestas válidas para una AQ6: todos los ítems que le aplican (todos son obligatorios).
Map<String, RespuestaItem> _respuestasValidas() => respuestasCompletas();

/// Movimiento válido de una AQ6 (salida por defecto); cada test pasa solo lo que cambia.
DatosMovimiento _valido({
  TipoMovimiento tipo = TipoMovimiento.salida,
  Map<String, RespuestaItem>? respuestas,
}) =>
    DatosMovimiento(
      tipo: tipo,
      fecha: _fecha(),
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
      horometro: 2631,
      fotoHorometro: _foto(),
      camaronera: 'Camaronera Norte',
      reporta: _reporta(),
      recibe: _recibe(),
      respuestas: respuestas ?? _respuestasValidas(),
    );
