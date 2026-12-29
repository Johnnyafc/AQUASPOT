// test/features/maquinaria/reporte_maquinaria_service_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/features/maquinaria/domain/entities/activos_viaje.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/confirmacion_recepcion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/discrepancia_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/estado_item.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/item_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/propuesta_requerimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_checklist.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/seccion_inspeccion.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tabla_reporte.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/reporte_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/resumen_inspeccion_service.dart';

void main() {
  group('ReporteMaquinariaService', () {
    group('filtrarPorRango', () {
      test('filtrarPorRango: incluye los extremos', () {
        // Arrange
        final primero = _mov(id: 'm1', codigo: 'MOV-00001', fecha: DateTime(2026, 1, 1, 8, 30));
        final quince = _mov(id: 'm2', codigo: 'MOV-00002', fecha: DateTime(2026, 1, 15, 8, 30));
        final ultimo = _mov(id: 'm3', codigo: 'MOV-00003', fecha: DateTime(2026, 1, 31, 8, 30));

        // Act
        final resultado = ReporteMaquinariaService.filtrarPorRango(
          [primero, quince, ultimo],
          DateTime(2026, 1, 1),
          DateTime(2026, 1, 15),
        );

        // Assert
        expect(resultado, [primero, quince]);
      });
    });

    group('resumen', () {
      test('resumen: encabezados exactos', () {
        // Arrange
        final movs = [_mov()];

        // Act
        final tabla = ReporteMaquinariaService.resumen(movs);

        // Assert
        expect(tabla.encabezados, [
          'Código',
          'Tipo',
          'Fecha',
          'Máquina',
          'Caracol',
          'Contador',
          'Camaronera',
          'Horómetro',
          'Quién reporta',
          'Quién recibe',
          'Recepción confirmada',
          'Discrepancia',
          'Buen estado',
          'Mal estado',
          'No operativo',
          'Sin revisar',
          'Requerimientos',
        ]);
      });

      test('resumen: contenido de una fila', () {
        // Arrange
        final m = _mov(
          codigo: 'MOV-00012',
          tipo: TipoMovimiento.salida,
          fecha: DateTime(2026, 3, 5, 8, 30),
          activos: const ActivosViaje(serieMaquina: 'AQ6'),
          horometro: 120.5,
          camaronera: 'EXPALSA',
          confirmada: true,
          resumen: const ResumenInspeccion(buenos: 5, malos: 1, noOperativos: 1, sinRevisar: 0),
        );

        // Act
        final tabla = ReporteMaquinariaService.resumen([m]);

        // Assert
        expect(tabla.filas.single, [
          'MOV-00012',
          'Salida a camaronera',
          '2026-03-05',
          'AQ6',
          '',
          '',
          'EXPALSA',
          120.5,
          'Ana Reporta',
          'Luis Recibe',
          'Sí',
          '',
          5,
          1,
          1,
          0,
          '',
        ]);
      });

      test('resumen: recepción no confirmada y requerimientos', () {
        // Arrange
        final m = _mov(
          confirmada: false,
          requerimientos: [
            _requerimiento('AQ6', 'OT-00001'),
            _requerimiento('AQ6', 'OT-00001'),
            _requerimiento('AQ6', 'OT-00002'),
          ],
        );

        // Act
        final tabla = ReporteMaquinariaService.resumen([m]);

        // Assert
        expect(_celda(tabla, 'Recepción confirmada'), 'No');
        expect(_celda(tabla, 'Requerimientos'), 'OT-00001, OT-00002');
      });

      test('resumen: ordena por fecha ascendente', () {
        // Arrange
        final a = _mov(id: 'a', codigo: 'MOV-00003', fecha: DateTime(2026, 3, 10, 8, 30));
        final b = _mov(
          id: 'b',
          codigo: 'MOV-00002',
          fecha: DateTime(2026, 3, 5, 8, 30),
          creadoEn: DateTime(2026, 3, 5, 10, 0),
        );
        final c = _mov(
          id: 'c',
          codigo: 'MOV-00001',
          fecha: DateTime(2026, 3, 5, 8, 30),
          creadoEn: DateTime(2026, 3, 5, 7, 45),
        );

        // Act
        final tabla = ReporteMaquinariaService.resumen([a, b, c]);

        // Assert
        expect(
          tabla.filas.map((fila) => fila.first).toList(),
          ['MOV-00001', 'MOV-00002', 'MOV-00003'],
        );
      });
    });

    group('detalle', () {
      test('detalle: una fila por ítem con su activo y serie', () {
        // Arrange
        final m = _mov(
          activos: const ActivosViaje(serieMaquina: 'AQ6', serieCaracol: 'AQ3'),
          secciones: [
            _seccion(SeccionChecklist.hidraulico, [
              _item('hid_fugas_aceite', 'Fugas de aceite', EstadoItem.malEstadoOperativo),
              _item('hid_bomba', 'Bomba hidráulica', EstadoItem.buenEstado),
            ]),
            _seccion(SeccionChecklist.caracolYChute, [
              _item('car_chute', 'Chute', EstadoItem.noOperativo),
            ]),
          ],
        );

        // Act
        final tabla = ReporteMaquinariaService.detalle([m]);

        // Assert
        expect(tabla.filas, hasLength(3));
        expect(_celda(tabla, 'Activo', fila: 0), 'Máquina');
        expect(_celda(tabla, 'Serie', fila: 0), 'AQ6');
        expect(_celda(tabla, 'Activo', fila: 2), 'Caracol');
        expect(_celda(tabla, 'Serie', fila: 2), 'AQ3');
      });

      test('detalle: ítem sin revisar y cantidad', () {
        // Arrange
        final m = _mov(
          secciones: [
            _seccion(SeccionChecklist.hidraulico, [
              _item('hid_mangueras', 'Mangueras', null),
              _item('hid_bomba', 'Bomba hidráulica', EstadoItem.buenEstado, cantidad: 4),
            ]),
          ],
        );

        // Act
        final tabla = ReporteMaquinariaService.detalle([m]);

        // Assert
        expect(_celda(tabla, 'Estado', fila: 0), 'Sin revisar');
        expect(_celda(tabla, 'Cantidad', fila: 1), 4);
      });

      test('detalle: accesorios sin serie', () {
        // Arrange
        final m = _mov(
          secciones: [
            _seccion(SeccionChecklist.accesorios, [
              _item('acc_bomba_repuesto', 'Bomba de repuesto', EstadoItem.buenEstado),
            ]),
          ],
        );

        // Act
        final tabla = ReporteMaquinariaService.detalle([m]);

        // Assert
        expect(_celda(tabla, 'Activo'), 'Accesorios');
        expect(_celda(tabla, 'Serie'), '');
      });
    });

    group('resumen: discrepancia', () {
      test('Sin discrepancia la celda va vacía', () {
        final tabla = ReporteMaquinariaService.resumen([_mov()]);
        expect(_celda(tabla, 'Discrepancia'), '');
      });

      test('Con discrepancia dice su estado y las OT que generó', () {
        final m = _mov(
          discrepancia: DiscrepanciaMovimiento(
            observacion: 'x',
            ots: const [
              OtDiscrepancia(
                activoTipo: 'maquina',
                serie: 'AQ6',
                ticketId: 'OT-00001',
                estado: EstadoDiscrepancia.validada,
              ),
              OtDiscrepancia(
                activoTipo: 'caracol',
                serie: 'AQ2',
                ticketId: 'OT-00002',
                estado: EstadoDiscrepancia.rechazada,
              ),
            ],
            porUid: 'op1',
            porNombre: 'Op',
            fecha: DateTime(2026, 1, 1),
          ),
        );
        final tabla = ReporteMaquinariaService.resumen([m]);
        expect(_celda(tabla, 'Discrepancia'), 'Validada (OT-00001 validada, OT-00002 rechazada)');
      });
    });

    group('detalle: No lleva y retorno', () {
      TablaReporte armar({required int cantidadSalida, required int cantidadRetorno}) {
        final salida = _mov(
          id: 's',
          codigo: 'MOV-00001',
          secciones: [
            _seccion(SeccionChecklist.accesorios, [
              _item('acc_codo_90', 'Codo de 90°', EstadoItem.buenEstado, cantidad: cantidadSalida),
            ]),
          ],
        );
        final retorno = _mov(
          id: 'r',
          codigo: 'MOV-00002',
          tipo: TipoMovimiento.retorno,
          fecha: DateTime(2026, 1, 2, 8, 30),
          secciones: [
            _seccion(SeccionChecklist.accesorios, [
              _item('acc_codo_90', 'Codo de 90°', EstadoItem.buenEstado, cantidad: cantidadRetorno),
            ]),
          ],
        );
        return ReporteMaquinariaService.detalle([salida, retorno]);
      }

      test('Salió con cantidad y vuelve 0: se muestra 0, no "No lleva"', () {
        final tabla = armar(cantidadSalida: 2, cantidadRetorno: 0);
        expect(_celda(tabla, 'Cantidad', fila: 0), 2);
        expect(_celda(tabla, 'Cantidad', fila: 1), 0);
        expect(_celda(tabla, 'Estado', fila: 1), 'Buen estado');
      });

      test('Salió "No lleva" y vuelve igual: sigue siendo "No lleva"', () {
        final tabla = armar(cantidadSalida: 0, cantidadRetorno: 0);
        expect(_celda(tabla, 'Cantidad', fila: 0), 'No lleva');
        expect(_celda(tabla, 'Cantidad', fila: 1), 'No lleva');
      });
    });

    group('nombreArchivo', () {
      test('nombreArchivo: arma el nombre', () {
        // Arrange
        final desde = DateTime(2026, 1, 1);
        final hasta = DateTime(2026, 1, 31);

        // Act
        final nombre = ReporteMaquinariaService.nombreArchivo(desde, hasta);

        // Assert
        expect(nombre, 'Reporte_Maquinaria_2026-01-01_al_2026-01-31.xlsx');
      });
    });
  });
}

// ------------------------------------------------------------------ Helpers

/// Movimiento de prueba con valores fijos; cada test cambia solo lo que importa.
MovimientoMaquinaria _mov({
  String id = 'mov-1',
  String codigo = 'MOV-00001',
  TipoMovimiento tipo = TipoMovimiento.salida,
  DateTime? fecha,
  DateTime? creadoEn,
  ActivosViaje activos = const ActivosViaje(serieMaquina: 'AQ6'),
  double? horometro,
  String camaronera = 'EXPALSA',
  bool confirmada = false,
  List<RequerimientoGenerado> requerimientos = const [],
  List<SeccionInspeccion> secciones = const [],
  DiscrepanciaMovimiento? discrepancia,
  ResumenInspeccion resumen = const ResumenInspeccion(
    buenos: 0,
    malos: 0,
    noOperativos: 0,
    sinRevisar: 0,
  ),
}) {
  final cuando = fecha ?? DateTime(2026, 1, 1, 8, 30);
  return MovimientoMaquinaria(
    id: id,
    codigo: codigo,
    tipo: tipo,
    fecha: cuando,
    activos: activos,
    horometro: horometro,
    camaronera: camaronera,
    reporta: const PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'Supervisor'),
    recibe: const PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe', rol: 'Operador'),
    secciones: secciones,
    resumen: resumen,
    confirmacion: ConfirmacionRecepcion(confirmada: confirmada),
    creadoEn: creadoEn ?? cuando,
    requerimientosGenerados: requerimientos,
    discrepancia: discrepancia,
  );
}

ItemInspeccion _item(String itemId, String nombre, EstadoItem? estado, {int? cantidad}) =>
    ItemInspeccion(itemId: itemId, nombre: nombre, estado: estado, cantidad: cantidad);

SeccionInspeccion _seccion(SeccionChecklist seccion, List<ItemInspeccion> items) =>
    SeccionInspeccion(seccion: seccion, items: items);

RequerimientoGenerado _requerimiento(String serie, String codigo) => RequerimientoGenerado(
      ticketId: 'ticket-$codigo',
      ticketCodigo: codigo,
      activoTipo: 'maquina',
      serie: serie,
      creada: true,
      itemIds: const ['hid_fugas_aceite'],
      fecha: DateTime(2026, 1, 1),
    );

/// Celda de la fila [fila] en la columna con el encabezado [encabezado].
Object? _celda(TablaReporte tabla, String encabezado, {int fila = 0}) =>
    tabla.filas[fila][tabla.encabezados.indexOf(encabezado)];
