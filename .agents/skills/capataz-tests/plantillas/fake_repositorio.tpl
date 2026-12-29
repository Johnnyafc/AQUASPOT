// ============================================================================
// PLANTILLA: fake de repositorio / datasource para tests de Bloc, Cubit o UseCase
// REGLAS (cumplirlas siempre; este bloque NO se copia):
//  1. Va DENTRO del archivo de test que lo usa (al final), no en lib/. Clases privadas (_Fake...).
//  2. Patrón del proyecto: clase base _F con noSuchMethod + `implements <Interfaz>`.
//     Solo se sobreescriben los métodos que el test usa; el resto cae en noSuchMethod.
//  3. NUNCA Firebase real, NUNCA FakeFirebaseFirestore salvo que el blueprint lo pida.
//  4. Respuestas fijas tomadas de la tabla (Right(...) / Left(ServerFailure('...'))).
//  5. Contadores / listas para verificar llamadas (p. ej. llamadas, ultimoArgumento).
//     Reiniciarlos en setUp() si son static.
// ============================================================================

class _F {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Fake{{Interfaz}} extends _F implements {{Interfaz}} {
  int llamadas = 0;
  {{TipoArgumento}}? ultimoArgumento;

  // ↓ Repetir por cada método que el test necesita.
  @override
  {{TipoRetorno}} {{metodo}}({{parametros}}) async {
    llamadas++;
    ultimoArgumento = {{argumento}};
    return {{respuesta_fija}}; // p. ej. Right(ticket.copyWith(id: 'OT-00001'))
  }
}
