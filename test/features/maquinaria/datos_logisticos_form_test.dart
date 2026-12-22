// test/features/maquinaria/datos_logisticos_form_test.dart
//
// Formulario de datos de la salida y del retorno: las etiquetas de los campos no se
// encimen con el valor (fallo visto con los selectores vacíos) y no haya desbordes a
// 360 px (teléfono) ni a 1200 px (escritorio).
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/configuracion_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tipo_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/capacidades_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_personal_por_rol_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/obtener_ultimo_horometro_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/registrar_movimiento_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/datos_logisticos_form.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';

const PersonaMovimiento _usuario =
    PersonaMovimiento(uid: 'u1', nombre: 'Ana Reporta', rol: 'tecnico');
const PersonaMovimiento _operador =
    PersonaMovimiento(uid: 'u2', nombre: 'Luis Recibe con un nombre bastante largo', rol: 'operador');

const ConfiguracionMaquinaria _config = ConfiguracionMaquinaria(
  maquinas: ['AQ6', 'AQ8'],
  caracoles: ['CP1'],
  contadores: ['CT1'],
  camaroneras: ['Camaronera Norte'],
  capacidades: CapacidadesMaquinariaService.defecto,
);

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeConfiguracion extends _F implements ObtenerConfiguracionMaquinariaUseCase {
  @override
  Future<Either<Failure, ConfiguracionMaquinaria>> call() async => const Right(_config);
}

class _FakePersonal extends _F implements ObtenerPersonalPorRolUseCase {
  @override
  Future<Either<Failure, List<PersonaMovimiento>>> call(String rol) async =>
      Right(rol == 'operador' ? [_operador] : [_usuario]);
}

class _FakeHorometro extends _F implements ObtenerUltimoHorometroUseCase {
  @override
  Future<Either<Failure, double?>> call(String serie) async => const Right(2600);
}

class _FakeRegistrar extends _F implements RegistrarMovimientoUseCase {}

SalidaMaquinariaCubit _cubit() => SalidaMaquinariaCubit(
      obtenerConfiguracion: _FakeConfiguracion(),
      obtenerPersonal: _FakePersonal(),
      obtenerUltimoHorometro: _FakeHorometro(),
      registrar: _FakeRegistrar(),
      usuario: _usuario,
      ahora: () => DateTime(2026, 12, 1, 8, 30),
      tipo: TipoMovimiento.salida,
    );

Future<void> _montar(WidgetTester tester, SalidaMaquinariaCubit cubit, Size tamano) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: TemaMaquinaria(
        child: Scaffold(body: DatosLogisticosForm(cubit.state, cubit)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('DatosLogisticosForm', () {
    for (final tamano in const [Size(360, 800), Size(1200, 900)]) {
      testWidgets('${tamano.width.toInt()} px: sin desbordes y con todos los campos', (
        tester,
      ) async {
        // Arrange
        final cubit = _cubit();
        await cubit.cargar();

        // Act
        await _montar(tester, cubit, tamano);

        // Assert
        for (final etiqueta in [
          'Máquina',
          'Caracol',
          'Contador',
          'Fecha',
          'Camaronera',
          'Quién reporta',
          'Quién recibe',
        ]) {
          expect(find.text(etiqueta), findsOneWidget, reason: etiqueta);
        }
        expect(tester.takeException(), isNull);
        await cubit.close();
      });
    }

    testWidgets('con los selectores vacíos, la etiqueta queda arriba del valor', (tester) async {
      // Arrange
      final cubit = _cubit();
      await cubit.cargar();
      await _montar(tester, cubit, const Size(360, 800));

      // Act
      final casos = {'Máquina': 'Ninguno', 'Caracol': 'Ninguno', 'Contador': 'Ninguno'};

      // Assert
      for (final entrada in casos.entries) {
        final campo = find
            .ancestor(of: find.text(entrada.key), matching: find.byType(InputDecorator))
            .first;
        final valor = find.descendant(of: campo, matching: find.text(entrada.value));
        final rotulo = tester.getRect(find.text(entrada.key));
        final texto = tester.getRect(valor.first);
        expect(
          rotulo.bottom <= texto.top + 1,
          isTrue,
          reason: '${entrada.key}: la etiqueta ($rotulo) se encima con el valor ($texto)',
        );
      }
      await cubit.close();
    });
  });
}
