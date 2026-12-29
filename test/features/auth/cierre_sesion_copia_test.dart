import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/core/enum/segmento_operativo.dart';
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/auth/domain/entities/usuario_entity.dart';
import 'package:aquaspot_postventa/features/auth/domain/repositories/auth_repository.dart';
import 'package:aquaspot_postventa/features/auth/domain/usecases/cerrar_sesion_usecase.dart';
import 'package:aquaspot_postventa/features/auth/domain/usecases/iniciar_sesion_usecase.dart';
import 'package:aquaspot_postventa/features/auth/domain/usecases/registrar_usuario_usecase.dart';
import 'package:aquaspot_postventa/features/auth/domain/usecases/verificar_sesion_usecase.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_event.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

const _ana = UsuarioEntity(
    uid: 'ana', email: 'a@a', nombre: 'Ana', rol: RolUsuario.comercial, segmento: SegmentoOperativo.ninguno);

class _Repo implements AuthRepository {
  bool pendientes = false;
  int cierres = 0;

  @override
  Future<bool> hayCambiosSinEnviar() async => pendientes;
  @override
  Future<Either<Failure, void>> cerrarSesion() async {
    cierres++;
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _BlocConSesion extends AuthBloc {
  _BlocConSesion(_Repo r)
      : super(
          iniciarSesion: IniciarSesionUseCase(r),
          cerrarSesion: CerrarSesionUseCase(r),
          registrarUsuarioUseCase: RegistrarUsuarioUseCase(r),
          verificarSesionUseCase: VerificarSesionUseCase(r),
        ) {
    // ignore: invalid_use_of_visible_for_testing_member
    emit(const Authenticated(_ana));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('con cambios sin enviar avisa y sigue dentro; al insistir vuelve a avisar', () async {
    final repo = _Repo()..pendientes = true;
    final bloc = _BlocConSesion(repo);
    bloc.add(const CerrarSesionEvent());
    await expectLater(bloc.stream, emits(const CambiosSinEnviar(_ana, 1)));
    bloc.add(const CerrarSesionEvent());
    await expectLater(bloc.stream, emits(const CambiosSinEnviar(_ana, 2)));
    expect(bloc.state, isA<Authenticated>());
    expect(repo.cierres, 0);
  });

  test('sale si no hay cambios pendientes o si acepta perderlos', () async {
    for (final descartar in [false, true]) {
      final repo = _Repo()..pendientes = descartar;
      final bloc = _BlocConSesion(repo);
      bloc.add(CerrarSesionEvent(descartarCambios: descartar));
      await expectLater(bloc.stream, emitsInOrder([isA<AuthLoading>(), isA<Unauthenticated>()]));
      expect(repo.cierres, 1);
    }
  });
}
