// test/features/tickets/filtro_dashboard_cubit_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/filtro_dashboard_entity.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/filtro_dashboard_cubit.dart';

void main() {
  group('FiltroDashboardCubit', () {
    group('alternar', () {
      test('alternar: alternar', () {
        // Arrange
        final cubit = FiltroDashboardCubit();
        addTearDown(cubit.close);

        // Act
        cubit.alternar(CategoriaFiltroDashboard.equipo, 'Caracol');
        final estado1 = cubit.state;
        cubit.alternar(CategoriaFiltroDashboard.equipo, 'Caracol');
        final estado2 = cubit.state;

        // Assert
        expect(estado1.valores(CategoriaFiltroDashboard.equipo), equals({'Caracol'}));
        expect(estado2.valores(CategoriaFiltroDashboard.equipo), isEmpty);
      });
    });

    group('establecer y limpiarCategoria', () {
      test('establecer y limpiarCategoria: reemplazo', () {
        // Arrange
        final cubit = FiltroDashboardCubit();
        addTearDown(cubit.close);

        // Act
        cubit.establecer(CategoriaFiltroDashboard.sede, {'Durán', 'El Guabo'});
        cubit.limpiarCategoria(CategoriaFiltroDashboard.sede);

        // Assert
        expect(cubit.state.valores(CategoriaFiltroDashboard.sede), isEmpty);
      });
    });

    group('limpiar', () {
      test('limpiar: todo', () {
        // Arrange
        final cubit = FiltroDashboardCubit();
        addTearDown(cubit.close);
        cubit.establecer(CategoriaFiltroDashboard.marca, {'A'});
        cubit.establecer(CategoriaFiltroDashboard.equipo, {'Caracol'});

        // Act
        cubit.limpiar();

        // Assert
        expect(cubit.state, equals(FiltroDashboard.vacio));
      });
    });
  });
}
