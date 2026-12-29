import 'copia_local_service.dart';

class CopiaLocalNavegador implements NavegadorCopia {
  const CopiaLocalNavegador();

  @override
  bool get disponible => false;

  @override
  String? leer(String clave) => null;

  @override
  void escribir(String clave, String valor) {}

  @override
  void quitar(String clave) {}

  @override
  Future<bool> borrarBases() async => false;

  @override
  void recargar() {}

  @override
  void alCambiarEnOtraPestana(String clave, void Function() aviso) {}
}
