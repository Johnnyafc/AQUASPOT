// test/borrador_trabajo_service_test.dart
//
// Borrador de Proceso de Trabajo: lo llenado y los archivos (fotos, videos, informe) ida y
// vuelta, sin perder videos grandes ni mezclar archivos con el mismo nombre.
import 'dart:typed_data';

import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/borrador_repository.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/borrador_trabajo_service.dart';
import 'package:flutter_test/flutter_test.dart';

ArchivoAdjunto _archivo(String nombre, List<int> bytes, {String? tipo}) =>
    ArchivoAdjunto(bytes: Uint8List.fromList(bytes), nombre: nombre, tipoContenido: tipo);

BorradorLocal _completo({List<ArchivoAdjunto>? fotos, List<ArchivoAdjunto>? videos}) =>
    BorradorTrabajoService.aBorrador(
      nombreTecnico: 'Ana, Luis',
      notas: 'Se cambió la bomba',
      tecnicos: const ['Ana', 'Luis'],
      diagnosticoFallas: const [
        {'codigo': 'F1', 'detalle': 'Fuga'},
      ],
      fotos: fotos ?? [_archivo('f1.jpg', [1, 2, 3], tipo: 'image/jpeg')],
      videos: videos ?? [_archivo('v1.mp4', [9, 9, 9, 9], tipo: 'video/mp4')],
      informe: _archivo('informe.pdf', [7, 7]),
    );

void main() {
  group('BorradorTrabajoService', () {
    test('clave: una por ticket y distinta de la del formato antiguo', () {
      // Act & Assert
      expect(BorradorTrabajoService.clave('REQ-1'), 'draft_trabajo_web_REQ-1');
      expect(BorradorTrabajoService.clave('REQ-1'), isNot('draft_trabajo_REQ-1'));
      expect(BorradorTrabajoService.clave('REQ-1'), isNot(BorradorTrabajoService.clave('REQ-2')));
    });

    test('ida y vuelta: conserva textos, técnicos, diagnóstico y archivos con su contenido', () {
      // Arrange
      final borrador = _completo();

      // Act
      final recuperado = BorradorTrabajoService.desdeBorrador(borrador);

      // Assert
      expect(recuperado, isNotNull);
      expect(recuperado!.nombreTecnico, 'Ana, Luis');
      expect(recuperado.notas, 'Se cambió la bomba');
      expect(recuperado.tecnicos, ['Ana', 'Luis']);
      expect(recuperado.diagnosticoFallas, [
        {'codigo': 'F1', 'detalle': 'Fuga'},
      ]);
      expect(recuperado.fotos.single.bytes, [1, 2, 3]);
      expect(recuperado.fotos.single.nombre, 'f1.jpg');
      expect(recuperado.videos.single.bytes, [9, 9, 9, 9]);
      expect(recuperado.informe!.bytes, [7, 7]);
    });

    test('recuerda qué archivos ya se habían subido', () {
      final subida = _archivo('f1.jpg', [1]), pendiente = _archivo('f2.jpg', [2, 2]);
      // La misma foto elegida dos veces.
      final repetida = _archivo('f1.jpg', [1]);
      final b = BorradorTrabajoService.desdeBorrador(BorradorTrabajoService.aBorrador(
        nombreTecnico: '',
        notas: '',
        tecnicos: const [],
        diagnosticoFallas: const [],
        fotos: [subida, pendiente, repetida],
        videos: const [],
        urlDe: (a) => identical(a, subida)
            ? 'https://f/1'
            : identical(a, repetida)
                ? 'https://f/3'
                : null,
      ))!;
      expect([for (final f in b.fotos) b.urls[f]], ['https://f/1', null, 'https://f/3']);
      // Borrador guardado antes de este cambio: sin enlaces.
      final viejo = _completo();
      expect(BorradorTrabajoService.desdeBorrador(BorradorLocal(datos: {...viejo.datos}..remove('urls'), archivos: viejo.archivos))!.urls, isEmpty);
    });

    test('aBorrador: los archivos van aparte, no dentro de los datos', () {
      // Act
      final borrador = _completo();

      // Assert
      expect(borrador.archivos.length, 3);
      expect(borrador.datos.toString().contains('9, 9, 9, 9'), isFalse);
    });

    test('aBorrador: dos archivos con el mismo nombre y tamaño no se pisan', () {
      // Arrange
      final borrador = _completo(
        videos: [_archivo('video.mp4', [1, 1]), _archivo('video.mp4', [1, 1])],
      );

      // Act
      final recuperado = BorradorTrabajoService.desdeBorrador(borrador)!;

      // Assert
      expect(recuperado.videos.length, 2);
    });

    test('aBorrador: sin informe ni archivos se guarda vacío y se recupera igual', () {
      // Arrange
      final borrador = BorradorTrabajoService.aBorrador(
        nombreTecnico: '',
        notas: '',
        tecnicos: const [],
        diagnosticoFallas: const [],
        fotos: const [],
        videos: const [],
      );

      // Act
      final recuperado = BorradorTrabajoService.desdeBorrador(borrador)!;

      // Assert
      expect(recuperado.fotos, isEmpty);
      expect(recuperado.videos, isEmpty);
      expect(recuperado.informe, isNull);
    });

    test('desdeBorrador: un archivo que ya no está se omite y lo demás se conserva', () {
      // Arrange: mismo borrador pero sin archivos (como si IndexedDB se hubiera limpiado).
      final completo = _completo();
      final sinArchivos = BorradorLocal(datos: completo.datos);

      // Act
      final recuperado = BorradorTrabajoService.desdeBorrador(sinArchivos)!;

      // Assert
      expect(recuperado.fotos, isEmpty);
      expect(recuperado.videos, isEmpty);
      expect(recuperado.informe, isNull);
      expect(recuperado.notas, 'Se cambió la bomba');
      expect(recuperado.tecnicos, ['Ana', 'Luis']);
    });

    test('desdeBorrador: un borrador dañado devuelve null', () {
      // Arrange
      const roto = BorradorLocal(datos: {'diagnosticoFallas': 'no es una lista'});

      // Act & Assert
      expect(BorradorTrabajoService.desdeBorrador(roto), isNull);
    });
  });
}
