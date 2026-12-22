// test/features/reportes/filtro_tabla_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/filtro_tabla_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/entities/reporte_semanal_entity.dart';
import 'package:aquaspot_postventa/features/reportes/domain/services/filtro_tabla_service.dart';

void main() {
  group('FiltroTablaService', () {
    final filaCaracol = _fila(
      ticketId: 'T-1',
      equipo: TipoEquipo.Caracol,
      ovSubtotal: 100.0,
      fechaEntrada: DateTime(2026, 11, 2, 15, 30),
      clienteId: 'CLI-1',
    );
    final filaCosechadora = _fila(
      ticketId: 'T-2',
      equipo: TipoEquipo.Cosechadora,
      ovSubtotal: 300.0,
      fechaEntrada: DateTime(2026, 11, 5, 10, 0),
      clienteId: 'CLI-2',
    );
    final filaContador = _fila(
      ticketId: 'T-3',
      equipo: TipoEquipo.Contador,
      ovSubtotal: null,
      fechaEntrada: null,
      clienteId: '',
    );
    final todas = [filaCaracol, filaCosechadora, filaContador];

    group('aplicar', () {
      test('aplicar: categoría', () {
        // Arrange
        const estado = EstadoFiltrosTabla(
          filtros: {
            'equipo': FiltroColumna(valores: {'Caracol'}),
          },
        );

        // Act
        final resultado = FiltroTablaService.aplicar(
          todas,
          [_colEquipo],
          estado,
        );

        // Assert
        expect(resultado, equals([filaCaracol]));
      });

      test('aplicar: categoría vacía = sin filtro', () {
        // Arrange
        const estado = EstadoFiltrosTabla(
          filtros: {
            'equipo': FiltroColumna(valores: {}),
          },
        );

        // Act
        final resultado = FiltroTablaService.aplicar(
          todas,
          [_colEquipo],
          estado,
        );

        // Assert
        expect(resultado, equals(todas));
      });

      test('aplicar: rango numérico', () {
        // Arrange
        const estado = EstadoFiltrosTabla(
          filtros: {
            'ovSubtotal': FiltroColumna(minimo: 100, maximo: 200),
          },
        );

        // Act
        final resultado = FiltroTablaService.aplicar(
          todas,
          [_colOvSubtotal],
          estado,
        );

        // Assert
        expect(resultado, equals([filaCaracol]));
      });

      test('aplicar: rango de fecha por día', () {
        // Arrange
        final estado = EstadoFiltrosTabla(
          filtros: {
            'entrada': FiltroColumna(
              desde: DateTime(2026, 11, 2),
              hasta: DateTime(2026, 11, 2),
            ),
          },
        );

        // Act
        final resultado = FiltroTablaService.aplicar(
          todas,
          [_colEntrada],
          estado,
        );

        // Assert
        expect(resultado, equals([filaCaracol]));
      });

      test('aplicar: AND entre columnas', () {
        // Arrange
        final filaCaracol250 = _fila(
          ticketId: 'T-4',
          equipo: TipoEquipo.Caracol,
          ovSubtotal: 250.0,
        );
        const estado = EstadoFiltrosTabla(
          filtros: {
            'equipo': FiltroColumna(valores: {'Caracol', 'Contador'}),
            'ovSubtotal': FiltroColumna(minimo: 200),
          },
        );

        // Act
        final resultado = FiltroTablaService.aplicar(
          [...todas, filaCaracol250],
          [_colEquipo, _colOvSubtotal],
          estado,
        );

        // Assert
        expect(resultado, equals([filaCaracol250]));
      });

      test('aplicar: orden numérico con nulos', () {
        // Arrange
        const estadoAsc = EstadoFiltrosTabla(
          orden: OrdenColumna('ovSubtotal', SentidoOrden.ascendente),
        );
        const estadoDesc = EstadoFiltrosTabla(
          orden: OrdenColumna('ovSubtotal', SentidoOrden.descendente),
        );

        // Act
        final resultadoAsc = FiltroTablaService.aplicar(
          [filaCosechadora, filaContador, filaCaracol],
          [_colOvSubtotal],
          estadoAsc,
        );
        final resultadoDesc = FiltroTablaService.aplicar(
          [filaCaracol, filaContador, filaCosechadora],
          [_colOvSubtotal],
          estadoDesc,
        );

        // Assert
        expect(resultadoAsc, equals([filaCaracol, filaCosechadora, filaContador]));
        expect(resultadoDesc, equals([filaCosechadora, filaCaracol, filaContador]));
      });

      test('aplicar: orden de texto', () {
        // Arrange
        final fMin = _fila(ticketId: 'T-1', equipo: TipoEquipo.Caracol);
        final fMay = _fila(ticketId: 'T-2', equipo: TipoEquipo.Cosechadora);
        const estado = EstadoFiltrosTabla(
          orden: OrdenColumna('equipo', SentidoOrden.ascendente),
        );

        // Act
        final resultado = FiltroTablaService.aplicar(
          [fMay, fMin],
          [_colEquipo],
          estado,
        );

        // Assert
        expect(resultado, equals([fMin, fMay]));
      });
    });

    group('valoresDisponibles', () {
      test('valoresDisponibles: únicos ordenados', () {
        // Arrange
        final filas = [
          _fila(clienteId: 'Bravo'),
          _fila(clienteId: 'alfa'),
          _fila(clienteId: 'Bravo'),
          _fila(clienteId: ''),
        ];

        // Act
        final resultado = FiltroTablaService.valoresDisponibles(filas, _colCliente);

        // Assert
        expect(resultado, equals(['(Vacías)', 'alfa', 'Bravo']));
      });
    });

    group('describir', () {
      test('describir: texto ASCII', () {
        // Arrange
        const estadoVacio = EstadoFiltrosTabla.vacio;
        const estado = EstadoFiltrosTabla(
          filtros: {
            'equipo': FiltroColumna(valores: {'Caracol', 'Contador'}),
            'ovSubtotal': FiltroColumna(minimo: 100.0, maximo: 200.0),
          },
          orden: OrdenColumna('entrada', SentidoOrden.descendente),
        );

        // Act
        final descVacio = FiltroTablaService.describir(
          [_colEquipo, _colOvSubtotal, _colEntrada],
          estadoVacio,
        );
        final descCompleto = FiltroTablaService.describir(
          [_colEquipo, _colOvSubtotal, _colEntrada],
          estado,
        );

        // Assert
        expect(descVacio, equals(''));
        expect(
          descCompleto,
          equals(
            'Equipo: Caracol, Contador | \$ OV: 100.00 a 200.00 | Orden: Entrada desc',
          ),
        );
      });
    });
  });
}

// Helpers: columnas y filas de prueba
final _colEquipo = ColumnaTabla<FilaReporteSemanal>(
  id: 'equipo',
  titulo: 'Equipo',
  tipo: TipoColumna.categoria,
  texto: (f) => f.equipo.nombreLegible,
);

final _colEntrada = ColumnaTabla<FilaReporteSemanal>(
  id: 'entrada',
  titulo: 'Entrada',
  tipo: TipoColumna.fecha,
  texto: (f) => f.fechaEntrada != null
      ? '${f.fechaEntrada!.day.toString().padLeft(2, '0')}/${f.fechaEntrada!.month.toString().padLeft(2, '0')}/${f.fechaEntrada!.year}'
      : '-',
  fecha: (f) => f.fechaEntrada,
);

final _colOvSubtotal = ColumnaTabla<FilaReporteSemanal>(
  id: 'ovSubtotal',
  titulo: r'$ OV',
  tipo: TipoColumna.numero,
  texto: (f) => f.ovSubtotal != null ? '\$${f.ovSubtotal!.toStringAsFixed(2)}' : '-',
  numero: (f) => f.ovSubtotal,
);

final _colCliente = ColumnaTabla<FilaReporteSemanal>(
  id: 'cliente',
  titulo: 'Cliente',
  tipo: TipoColumna.categoria,
  texto: (f) => f.clienteId,
);

FilaReporteSemanal _fila({
  String ticketId = 'T-001',
  DateTime? fechaEntrada,
  TipoEquipo equipo = TipoEquipo.Caracol,
  String clienteId = 'CLI-001',
  EstadoTicket estadoActual = EstadoTicket.creado,
  EstadoFacturacion estado = EstadoFacturacion.sinProforma,
  double? ovSubtotal,
}) =>
    FilaReporteSemanal(
      ticketId: ticketId,
      fechaEntrada: fechaEntrada,
      equipo: equipo,
      clienteId: clienteId,
      estadoActual: estadoActual,
      estado: estado,
      ovSubtotal: ovSubtotal,
    );
