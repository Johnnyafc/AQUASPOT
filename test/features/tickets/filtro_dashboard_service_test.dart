// test/features/tickets/filtro_dashboard_service_test.dart
import 'package:equatable/equatable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/filtro_dashboard_entity.dart';
import 'package:aquaspot_postventa/features/tickets/domain/services/filtro_dashboard_service.dart';

void main() {
  group('FiltroDashboardService', () {
    group('fecha de modificación y posteriores a Proceso de Trabajo', () {
      final ticketEntrega = _fila(
        id: 'entrega',
        estadoCodigo: 'entrega',
        fecha: DateTime(2026, 10, 10),
        fechaModificacion: DateTime(2026, 11, 20, 15, 30),
      );
      final ticketFinalizado = _fila(
        id: 'fin',
        estadoCodigo: 'finalizado',
        fecha: DateTime(2026, 11, 5),
        fechaModificacion: DateTime(2026, 12, 1, 23, 59),
      );
      final ticketAntiguo = _fila(
        id: 'antiguo',
        estadoCodigo: 'finalizado',
        fecha: DateTime(2026, 9, 1),
        fechaModificacion: DateTime(2026, 10, 1),
      );
      final ticketEnBodega = _fila(
        id: 'bodega',
        estadoCodigo: 'bodega',
        fecha: DateTime(2026, 10, 20),
        fechaModificacion: DateTime(2026, 11, 25),
      );
      final ticketAnulado = _fila(
        id: 'anulado',
        estadoCodigo: 'anulado',
        fecha: DateTime(2026, 10, 20),
        fechaModificacion: DateTime(2026, 11, 25),
      );
      final ticketSinFechas = _fila(id: 'sinfechas', estadoCodigo: 'entrega');
      final todas = [ticketEntrega, ticketFinalizado, ticketAntiguo, ticketEnBodega, ticketAnulado, ticketSinFechas];

      test('aplicar: la modificación se compara por día y con los dos extremos incluidos', () {
        // Act
        final resultado = FiltroDashboardService.aplicar(
          todas,
          FiltroDashboard.vacio,
          (f) => f.valores,
          modificadoDesde: DateTime(2026, 11, 2),
          modificadoHasta: DateTime(2026, 12, 1),
        );

        // Assert: el de las 23:59 del último día entra; el antiguo y el sin fecha, no.
        expect(resultado.map((f) => f.id), ['entrega', 'fin', 'bodega', 'anulado']);
      });

      test('aplicar: un solo extremo de modificación también limita', () {
        // Act
        final desde = FiltroDashboardService.aplicar(
          todas,
          FiltroDashboard.vacio,
          (f) => f.valores,
          modificadoDesde: DateTime(2026, 11, 22),
        );
        final hasta = FiltroDashboardService.aplicar(
          todas,
          FiltroDashboard.vacio,
          (f) => f.valores,
          modificadoHasta: DateTime(2026, 10, 15),
        );

        // Assert
        expect(desde.map((f) => f.id), ['fin', 'bodega', 'anulado']);
        expect(hasta.map((f) => f.id), ['antiguo']);
      });

      test('aplicar: solo posteriores deja Revisión de pagos, Entrega y Finalizado', () {
        // Act
        final resultado = FiltroDashboardService.aplicar(
          todas,
          FiltroDashboard.vacio,
          (f) => f.valores,
          soloPosterioresATrabajo: true,
        );

        // Assert: sin bodega ni anulado.
        expect(resultado.map((f) => f.id), ['entrega', 'fin', 'antiguo', 'sinfechas']);
      });

      test('aplicar: modificación y posteriores a Trabajo juntas', () {
        // Act
        final resultado = FiltroDashboardService.aplicar(
          todas,
          FiltroDashboard.vacio,
          (f) => f.valores,
          modificadoDesde: DateTime(2026, 11, 2),
          modificadoHasta: DateTime(2026, 12, 1),
          soloPosterioresATrabajo: true,
        );

        // Assert
        expect(resultado.map((f) => f.id), ['entrega', 'fin']);
      });

      test('aplicar: creación y modificación se cumplen a la vez', () {
        // Act: creados en octubre y modificados desde el 2 de noviembre.
        final resultado = FiltroDashboardService.aplicar(
          todas,
          FiltroDashboard.vacio,
          (f) => f.valores,
          desde: DateTime(2026, 10, 1),
          hasta: DateTime(2026, 10, 31),
          modificadoDesde: DateTime(2026, 11, 2),
          modificadoHasta: DateTime(2026, 12, 1),
          soloPosterioresATrabajo: true,
        );

        // Assert: el finalizado se creó en noviembre, así que queda fuera.
        expect(resultado.map((f) => f.id), ['entrega']);
      });

      test('aplicar: los demás filtros siguen funcionando junto con las fechas nuevas', () {
        // Arrange
        final caracol = _fila(
          id: 'caracol',
          equipo: 'Caracol',
          estadoCodigo: 'entrega',
          fechaModificacion: DateTime(2026, 11, 10),
        );
        final contador = _fila(
          id: 'contador',
          equipo: 'Contador',
          estadoCodigo: 'entrega',
          fechaModificacion: DateTime(2026, 11, 10),
        );
        final filtro = const FiltroDashboard().conValores(CategoriaFiltroDashboard.equipo, {'Caracol'});

        // Act
        final resultado = FiltroDashboardService.aplicar(
          [caracol, contador],
          filtro,
          (f) => f.valores,
          modificadoDesde: DateTime(2026, 11, 1),
          soloPosterioresATrabajo: true,
        );

        // Assert
        expect(resultado.map((f) => f.id), ['caracol']);
      });

      test('aplicar: sin ningún filtro nuevo todo queda como antes', () {
        // Act
        final resultado = FiltroDashboardService.aplicar(todas, FiltroDashboard.vacio, (f) => f.valores);

        // Assert
        expect(resultado.length, todas.length);
      });

      test('opcionesDisponibles: con posteriores a Trabajo el Estado ofrece solo esos estados', () {
        // Arrange
        final filas = [
          _fila(id: '1', estado: 'Entrega', estadoCodigo: 'entrega'),
          _fila(id: '2', estado: 'Bodega', estadoCodigo: 'bodega'),
          _fila(id: '3', estado: 'Finalizado', estadoCodigo: 'finalizado'),
          _fila(id: '4', estado: 'Anulado', estadoCodigo: 'anulado'),
        ];

        // Act
        final opciones = FiltroDashboardService.opcionesDisponibles(
          filas,
          FiltroDashboard.vacio,
          CategoriaFiltroDashboard.estado,
          (f) => f.valores,
          soloPosterioresATrabajo: true,
        );

        // Assert
        expect(opciones.toSet(), {'Entrega', 'Finalizado'});
      });

      test('estadosPosterioresATrabajo: son los tres que siguen a Proceso de Trabajo', () {
        // Assert
        expect(
          FiltroDashboardService.estadosPosterioresATrabajo,
          {'validacionFacturacion', 'entrega', 'finalizado'},
        );
      });
    });

    group('aplicar', () {
      test('aplicar: OR dentro de una categoría', () {
        // Arrange
        final fila1 = _fila(id: '1', equipo: 'Caracol');
        final fila2 = _fila(id: '2', equipo: 'Cosechadora');
        final fila3 = _fila(id: '3', equipo: 'Contador');
        final filas = [fila1, fila2, fila3];
        final filtro = const FiltroDashboard().conValores(
          CategoriaFiltroDashboard.equipo,
          {'Caracol', 'Contador'},
        );

        // Act
        final resultado = FiltroDashboardService.aplicar(
          filas,
          filtro,
          (f) => f.valores,
        );

        // Assert
        expect(resultado, equals([fila1, fila3]));
      });

      test('aplicar: AND entre categorías', () {
        // Arrange
        final fila1 = _fila(id: '1', equipo: 'Caracol', sede: 'Durán');
        final fila2 = _fila(id: '2', equipo: 'Caracol', sede: 'El Guabo');
        final fila3 = _fila(id: '3', equipo: 'Contador', sede: 'Durán');
        final fila4 = _fila(id: '4', equipo: 'Cosechadora', sede: 'Durán');
        final filas = [fila1, fila2, fila3, fila4];
        final filtro = const FiltroDashboard()
            .conValores(CategoriaFiltroDashboard.equipo, {'Caracol', 'Contador'})
            .conValores(CategoriaFiltroDashboard.sede, {'Durán'});

        // Act
        final resultado = FiltroDashboardService.aplicar(
          filas,
          filtro,
          (f) => f.valores,
        );

        // Assert
        expect(resultado, equals([fila1, fila3]));
      });

      test('aplicar: vacío = todas', () {
        // Arrange
        final fila1 = _fila(id: '1', equipo: 'Caracol');
        final fila2 = _fila(id: '2', equipo: 'Cosechadora');
        final filas = [fila1, fila2];
        const filtro = FiltroDashboard.vacio;

        // Act
        final resultado = FiltroDashboardService.aplicar(
          filas,
          filtro,
          (f) => f.valores,
        );

        // Assert
        expect(resultado, equals(filas));
      });

      test('aplicar: garantía vacía como valor', () {
        // Arrange
        final fila1 = _fila(id: '1', garantia: '');
        final fila2 = _fila(id: '2', garantia: 'Servicio');
        final fila3 = _fila(id: '3', garantia: 'Máquina nueva');
        final filas = [fila1, fila2, fila3];
        final filtro = const FiltroDashboard().conValores(
          CategoriaFiltroDashboard.garantia,
          {''},
        );

        // Act
        final resultado = FiltroDashboardService.aplicar(
          filas,
          filtro,
          (f) => f.valores,
        );

        // Assert
        expect(resultado, equals([fila1]));
      });

      test('aplicar: fechas por día', () {
        // Arrange
        final fila1 = _fila(id: '1', fecha: DateTime(2026, 11, 2, 15, 30));
        final fila2 = _fila(id: '2', fecha: DateTime(2026, 11, 5, 10, 0));
        final fila3 = _fila(id: '3', fecha: null);
        final filas = [fila1, fila2, fila3];
        const filtro = FiltroDashboard.vacio;
        final desde = DateTime(2026, 11, 2);
        final hasta = DateTime(2026, 11, 2);

        // Act
        final resultado = FiltroDashboardService.aplicar(
          filas,
          filtro,
          (f) => f.valores,
          desde: desde,
          hasta: hasta,
        );

        // Assert
        expect(resultado, equals([fila1]));
      });
    });

    group('opcionesDisponibles', () {
      test('opcionesDisponibles: facetado', () {
        // Arrange
        final fila1 = _fila(id: '1', marca: 'A', equipo: 'Caracol');
        final fila2 = _fila(id: '2', marca: 'A', equipo: 'Cosechadora');
        final fila3 = _fila(id: '3', marca: 'B', equipo: 'Contador');
        final filas = [fila1, fila2, fila3];
        final filtro = const FiltroDashboard().conValores(
          CategoriaFiltroDashboard.marca,
          {'A'},
        );

        // Act
        final resultado = FiltroDashboardService.opcionesDisponibles(
          filas,
          filtro,
          CategoriaFiltroDashboard.equipo,
          (f) => f.valores,
        );

        // Assert
        expect(resultado, equals(['Caracol', 'Cosechadora']));
      });

      test('opcionesDisponibles: conserva seleccionados', () {
        // Arrange
        final fila1 = _fila(id: '1', marca: 'A', equipo: 'Caracol');
        final fila2 = _fila(id: '2', marca: 'A', equipo: 'Cosechadora');
        final fila3 = _fila(id: '3', marca: 'B', equipo: 'Contador');
        final filas = [fila1, fila2, fila3];
        final filtro = const FiltroDashboard()
            .conValores(CategoriaFiltroDashboard.marca, {'A'})
            .conValores(CategoriaFiltroDashboard.equipo, {'Contador'});

        // Act
        final resultado = FiltroDashboardService.opcionesDisponibles(
          filas,
          filtro,
          CategoriaFiltroDashboard.equipo,
          (f) => f.valores,
        );

        // Assert
        expect(resultado.contains('Contador'), isTrue);
        expect(resultado, equals(['Caracol', 'Contador', 'Cosechadora']));
      });

      test('opcionesDisponibles: catálogo fijo', () {
        // Arrange
        final fila1 = _fila(id: '1', estado: 'Finalizado');
        final fila2 = _fila(id: '2', estado: 'Pendiente');
        final filas = [fila1, fila2];
        const filtro = FiltroDashboard.vacio;
        const catalogo = ['Pendiente', 'Finalizado', 'Anulado'];

        // Act
        final resultado = FiltroDashboardService.opcionesDisponibles(
          filas,
          filtro,
          CategoriaFiltroDashboard.estado,
          (f) => f.valores,
          catalogoFijo: catalogo,
        );

        // Assert
        expect(resultado, equals(['Pendiente', 'Finalizado']));
      });
    });

    group('filtrarPorIds', () {
      test('filtrarPorIds: por id', () {
        // Arrange
        final filaA = _fila(id: 'a');
        final filaB = _fila(id: 'b');
        final filaC = _fila(id: 'c');
        final todos = [filaA, filaB, filaC];
        final ids = {'a', 'c'};

        // Act
        final resultado = FiltroDashboardService.filtrarPorIds(
          todos,
          ids,
          (f) => f.id,
        );

        // Assert
        expect(resultado, equals([filaA, filaC]));
      });
    });

    group('FiltroDashboard', () {
      test('FiltroDashboard: alternar y sinFiltros', () {
        // Arrange
        const filtroInicial = FiltroDashboard.vacio;

        // Act
        final f1 = filtroInicial.alternar(CategoriaFiltroDashboard.equipo, 'Caracol');
        final f2 = f1.alternar(CategoriaFiltroDashboard.equipo, 'Caracol');

        // Assert
        expect(f1.valores(CategoriaFiltroDashboard.equipo), equals({'Caracol'}));
        expect(f1.sinFiltros, isFalse);
        expect(f2.valores(CategoriaFiltroDashboard.equipo), isEmpty);
        expect(f2.sinFiltros, isTrue);
      });
    });

    group('categoriasActivas', () {
      test('categoriasActivas: cuenta categorías', () {
        // Arrange
        final filtro = const FiltroDashboard(seleccion: {
          CategoriaFiltroDashboard.marca: <String>{'A'},
          CategoriaFiltroDashboard.equipo: <String>{'X', 'Y'},
          CategoriaFiltroDashboard.sede: <String>{},
        });

        // Act
        final resultado = filtro.categoriasActivas;
        final resultadoVacio = FiltroDashboard.vacio.categoriasActivas;

        // Assert
        expect(resultado, equals(2));
        expect(resultadoVacio, equals(0));
      });
    });
  });
}

class _FilaPrueba extends Equatable {
  final String id;
  final ValoresFiltroDashboard valores;

  const _FilaPrueba(this.id, this.valores);

  @override
  List<Object?> get props => [id, valores];
}

_FilaPrueba _fila({
  String id = '1',
  String marca = 'A',
  String equipo = 'Caracol',
  String requerimiento = 'Mantenimiento',
  String sede = 'Durán',
  String garantia = '',
  String estado = 'Pendiente',
  DateTime? fecha,
  DateTime? fechaModificacion,
  String estadoCodigo = '',
}) {
  return _FilaPrueba(
    id,
    ValoresFiltroDashboard(
      marca: marca,
      equipo: equipo,
      requerimiento: requerimiento,
      sede: sede,
      garantia: garantia,
      estado: estado,
      fecha: fecha,
      fechaModificacion: fechaModificacion,
      estadoCodigo: estadoCodigo,
    ),
  );
}
