// test/core/subida_multiple_service_test.dart
import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/core/services/subida_multiple_service.dart';
import 'package:aquaspot_postventa/core/utils/marca_unica.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

const _rapido = [Duration(milliseconds: 1), Duration(milliseconds: 1)];

void main() {
  Future<Either<FallaSubida, List<String>>> subir(
    List<String> archivos,
    Future<Either<Failure, String>> Function(String) f, {
    void Function(int, int)? avisar,
  }) =>
      SubidaMultipleService.subir(archivos, nombre: (a) => a, subir: f, avisar: avisar, esperas: _rapido);

  test('Máximo 3 a la vez, conserva el orden y avisa el avance', () async {
    var activas = 0, maximo = 0;
    final avance = <String>[];
    final archivos = [for (var i = 0; i < 8; i++) 'f$i.jpg'];
    final r = await subir(archivos, (a) async {
      activas++;
      if (activas > maximo) maximo = activas;
      // Las primeras tardan más: terminan en otro orden.
      await Future<void>.delayed(Duration(milliseconds: 20 - 2 * int.parse(a[1])));
      activas--;
      return Right('url-$a');
    }, avisar: (n, t) => avance.add('$n de $t'));
    expect(maximo, 3);
    expect(r.getOrElse(() => []), [for (final a in archivos) 'url-$a']);
    expect(avance, [for (var i = 0; i <= 8; i++) '$i de 8']);
  });

  test('Los videos van de uno en uno, después de las fotos, y en su lugar', () async {
    final activas = <String>{};
    final orden = <String>[];
    final r = await subir(['v1.mp4', 'a.jpg', 'v2.MOV', 'b.jpg'], (a) async {
      activas.add(a);
      orden.add(a);
      if (a.startsWith('v')) expect(activas, {a});
      await Future<void>.delayed(const Duration(milliseconds: 5));
      activas.remove(a);
      return Right(a);
    });
    expect(orden, ['a.jpg', 'b.jpg', 'v1.mp4', 'v2.MOV']);
    expect(r.getOrElse(() => []), ['v1.mp4', 'a.jpg', 'v2.MOV', 'b.jpg']);
    expect(SubidaMultipleService.esVideo('sin_extension', 'video/mp4'), isTrue);
  });

  test('Reintenta solo el que falla', () async {
    final veces = <String, int>{};
    final r = await subir(['a', 'b', 'c'], (a) async {
      veces[a] = (veces[a] ?? 0) + 1;
      if (a == 'b' && veces[a]! < 3) throw Exception('corte'); // también si revienta
      return Right(a);
    });
    expect(r.isRight(), isTrue);
    expect(veces, {'a': 1, 'b': 3, 'c': 1});
  });

  test('Falla definitiva: dice cuál, no empieza las demás y no devuelve lista incompleta', () async {
    final pedidos = <String>{};
    final avance = <int>[];
    final r = await subir([for (var i = 0; i < 10; i++) 'f$i'], (a) async {
      pedidos.add(a);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      return a == 'f1' ? const Left(NetworkFailure('sin red')) : Right(a);
    }, avisar: (n, _) => avance.add(n));
    final falla = r.fold((f) => f, (_) => null)!;
    expect(falla.nombre, 'f1');
    expect(falla.causa, isA<NetworkFailure>());
    expect(pedidos.length, lessThan(10));
    final alTerminar = avance.length;
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(avance.length, alTerminar); // nada sigue corriendo
  });

  test('Sin archivos no avisa nada', () async {
    final r = await subir([], (a) async => Right(a), avisar: (_, _) => fail('no debe avisar'));
    expect(r.getOrElse(() => ['x']), isEmpty);
  });

  test('Dos archivos en el mismo instante nunca comparten nombre', () {
    final marcas = [for (var i = 0; i < 1000; i++) MarcaUnica.siguiente()];
    expect(marcas.toSet().length, 1000);
  });
}
