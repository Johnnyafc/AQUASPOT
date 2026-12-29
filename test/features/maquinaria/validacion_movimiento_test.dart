// test/features/maquinaria/validacion_movimiento_test.dart
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/datos_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/respuesta_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/checklist_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/validacion_movimiento_service.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'respuestas_completas_helper.dart';

void main() {
  group('ValidacionMovimientoService', () {
    group('validar', () {
      test('ValidacionMovimientoService.validar: salida completa y válida', () {
        // Arrange
        final d = _valido();
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);
        final puede = ValidacionMovimientoService.puedeGuardar(d, capacidades: caps);

        // Assert
        expect(errores, isEmpty);
        expect(puede, isTrue);
      });

      test('validar: sin activos', () {
        // Arrange
        final d = _valido().copyWith(activos: const ActivosViaje());
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(errores.first, 'Elige al menos un activo: máquina, caracol o contador.');
      });

      test('validar: sin fecha ni camaronera', () {
        // Arrange
        final d = _valido(sinFecha: true).copyWith(camaronera: '  ');
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(errores, contains('La fecha es obligatoria.'));
        expect(errores, contains('La camaronera es obligatoria.'));
      });

      test('validar: sin reporta ni recibe', () {
        // Arrange
        final d = _valido(sinReporta: true, sinRecibe: true);
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(errores, contains('Elige quién reporta.'));
        expect(errores, contains('Elige quién recibe.'));
      });

      test('validar: mismo uid', () {
        // Arrange
        final d = _valido().copyWith(
          reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Ana', rol: 'Supervisor'),
          recibe: const PersonaMovimiento(uid: 'u1', nombre: 'Ana', rol: 'Operador'),
        );
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(errores, contains('Quien reporta y quien recibe deben ser personas distintas.'));
      });

      test('validar: máquina sin horómetro ni foto', () {
        // Arrange
        final d = _valido().copyWith(quitarHorometro: true, quitarFotoHorometro: true);
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(errores, contains('El horómetro es obligatorio.'));
        expect(errores, contains('La foto del horómetro es obligatoria.'));
      });

      test('validar: horómetro menor al último', () {
        // Arrange
        final d = _valido().copyWith(horometro: 2600);
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(
          d,
          capacidades: caps,
          ultimoHorometro: 2618,
        );

        // Assert
        expect(
          errores,
          contains('El horómetro (2600) no puede ser menor al último registrado (2618).'),
        );
      });

      test('validar: faltan obligatorios', () {
        // Arrange
        final d = _valido().copyWith(respuestas: const {});
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(errores, contains('Falta responder: Nivel de aceite (Sistema hidráulico).'));
        expect(errores, contains('Falta responder: Luces (Sistema eléctrico).'));
        expect(errores, contains('Falta responder: Patas mecánicas (Sistema mecánico).'));
        expect(errores, contains('Falta responder: Extensiones hidráulicas (Accesorios).'));
        expect(
          errores,
          hasLength(
            ChecklistMaquinariaService.obligatoriosAplicables(d.activos, caps).length,
          ),
        );
      });

      test('validar: un accesorio sin responder falla y "No lleva" cuenta como respondido', () {
        // Arrange
        final base = _valido();
        final caps = CapacidadesMaquinariaService.combinar(null);
        final sinAccesorio = base.copyWith(
          respuestas: respuestasCompletas(omitir: 'acc_codo_90'),
        );
        final noLleva = base.copyWith(respuestas: {
          ...base.respuestas,
          'acc_codo_90': const RespuestaItem(
            itemId: 'acc_codo_90',
            estado: EstadoItem.buenEstado,
            cantidad: 0,
          ),
        });

        // Act
        final erroresSin = ValidacionMovimientoService.validar(sinAccesorio, capacidades: caps);
        final erroresNoLleva = ValidacionMovimientoService.validar(noLleva, capacidades: caps);

        // Assert
        expect(erroresSin, contains('Falta responder: Codo de 90° (Accesorios).'));
        expect(erroresNoLleva, isEmpty);
      });

      test('validar: AQ8 exige el obligatorio de neumático', () {
        // Arrange
        final d = _valido().copyWith(activos: const ActivosViaje(serieMaquina: 'AQ8'));
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(
          errores,
          contains('Falta responder: Carga del tanque de aire a 110-120 PSI (Sistema neumático).'),
        );
      });

      test('validar: solo contador no pide horómetro', () {
        // Arrange
        final d = _valido().copyWith(
          activos: const ActivosViaje(serieContador: 'Contador AQUASPOT'),
          quitarHorometro: true,
          quitarFotoHorometro: true,
          respuestas: respuestasCompletas(
            activos: const ActivosViaje(serieContador: 'Contador AQUASPOT'),
          ),
        );
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(errores, isEmpty);
      });

      test('validar: caracol de préstamo solo', () {
        // Arrange
        final d = _valido().copyWith(
          activos: const ActivosViaje(serieCaracol: 'CP3'),
          quitarHorometro: true,
          quitarFotoHorometro: true,
          respuestas: respuestasCompletas(activos: const ActivosViaje(serieCaracol: 'CP3')),
        );
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(errores, isEmpty);
      });

      test('validar: video de más de 60 s', () {
        // Arrange
        final d = _valido().copyWith(
          videoFinal: _video(),
          duracionVideoFinal: const Duration(seconds: 61),
        );
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(errores, contains('El video no puede durar más de 60 segundos.'));
      });

      test('validar: video de 60 s exactos', () {
        // Arrange
        final d = _valido().copyWith(
          videoFinal: _video(),
          duracionVideoFinal: const Duration(seconds: 60),
        );
        final caps = CapacidadesMaquinariaService.combinar(null);

        // Act
        final errores = ValidacionMovimientoService.validar(d, capacidades: caps);

        // Assert
        expect(errores, isNot(contains('El video no puede durar más de 60 segundos.')));
      });
    });
  });
}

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

ArchivoAdjunto _video() => ArchivoAdjunto(
      bytes: Uint8List.fromList([1]),
      nombre: 'final.mp4',
      tipoContenido: 'video/mp4',
    );

/// Respuestas válidas para una AQ6: todos los ítems que le aplican (todos son obligatorios).
Map<String, RespuestaItem> _respuestasValidas() => respuestasCompletas();

/// Salida válida de una AQ6. copyWith no pone null en fecha, reporta ni recibe,
/// por eso los flags sinFecha / sinReporta / sinRecibe.
DatosMovimiento _valido({bool sinFecha = false, bool sinReporta = false, bool sinRecibe = false}) =>
    DatosMovimiento(
      tipo: TipoMovimiento.salida,
      fecha: sinFecha ? null : _fecha(),
      activos: const ActivosViaje(serieMaquina: 'AQ6'),
      horometro: 2631,
      fotoHorometro: _foto(),
      camaronera: 'Camaronera Norte',
      reporta: sinReporta ? null : _reporta(),
      recibe: sinRecibe ? null : _recibe(),
      respuestas: _respuestasValidas(),
    );
