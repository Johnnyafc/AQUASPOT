// tool/qa/qa.dart
// ignore_for_file: avoid_print
// Script de QA de Aquaspot Postventa (lo usan @capataz, @obrero y @audit).
// Salidas cortas (≈10 líneas) para ahorrar tokens. Solo LEE el proyecto, salvo:
//   - `respaldo crear` (escribe en Claude outputs/respaldos/)
//   - `base` / `--actualizar-base` (escribe .ai/linea_base.json)
// Nunca ejecuta git que escriba, dart format ni despliegues.
//
// Uso (desde la raíz del proyecto):
//   dart run tool/qa/qa.dart analizar
//   dart run tool/qa/qa.dart tests --afectados | --todos | --archivos <a.dart> [b.dart ...]
//   dart run tool/qa/qa.dart respaldo crear --tema <tema> [--nuevos <x.dart> ...] -- <archivo> [...]
//   dart run tool/qa/qa.dart respaldo verificar <carpeta>
//   dart run tool/qa/qa.dart alcance [--head <hash>]
//   dart run tool/qa/qa.dart rapido   [--head <hash>]   (analizar + tests afectados + alcance)
//   dart run tool/qa/qa.dart completo [--head <hash>] [--actualizar-base]
//   dart run tool/qa/qa.dart base      (guarda la línea base actual de avisos y tests)
//   dart run tool/qa/qa.dart diff                        (RESUMEN: +/- líneas por archivo, sin contenido)
//   dart run tool/qa/qa.dart diff --archivos <texto> [..] (diff/contenido solo de rutas que contengan el texto)
//   dart run tool/qa/qa.dart diff --completo             (todo el diff + archivos nuevos enteros; salida larga)
//
// "Afectados" = archivos de lib/ y test/ modificados DESPUÉS de .ai/blueprint.md, más los tests que
// importan esos archivos de lib/.

import 'dart:convert';
import 'dart:io';

const _rutaBase = '.ai/linea_base.json';
const _rutaBlueprint = '.ai/blueprint.md';
const _carpetaRespaldos = 'Claude outputs/respaldos';

Future<void> main(List<String> args) async {
  print(''); // separa de "Running build hooks..."
  if (args.isEmpty) return _uso();
  final cmd = args.first;
  final resto = args.sublist(1);
  var ok = true;
  switch (cmd) {
    case 'analizar':
      ok = (await _analizar()).ok;
    case 'tests':
      ok = await _testsDesdeArgs(resto);
    case 'respaldo':
      ok = await _respaldo(resto);
    case 'alcance':
      ok = await _alcance(_valor(resto, '--head'));
    case 'rapido':
      final a = await _analizar();
      final t = await _tests(_testsAfectados());
      final c = await _alcance(_valor(resto, '--head'));
      ok = a.ok && t.ok && c;
      print('RESULTADO rapido: ${ok ? 'LIMPIO' : 'CON PROBLEMAS'}');
    case 'completo':
      final a = await _analizar();
      final t = await _tests(null);
      final c = await _alcance(_valor(resto, '--head'));
      ok = a.ok && t.ok && c;
      if (ok && resto.contains('--actualizar-base')) await _guardarBase(a.porClave, t.total);
      print('RESULTADO completo: ${ok ? 'LIMPIO' : 'CON PROBLEMAS'}');
    case 'diff':
      ok = await _diff(resto);
    case 'base':
      final a = await _analizar(silencioso: true);
      final t = await _tests(null, silencioso: true);
      await _guardarBase(a.porClave, t.total);
    default:
      _uso();
      ok = false;
  }
  exit(ok ? 0 : 1);
}

void _uso() => print('Uso: dart run tool/qa/qa.dart '
    '<analizar|tests|respaldo|alcance|rapido|completo|base> ... (ver cabecera del script)');

String? _valor(List<String> args, String flag) {
  final i = args.indexOf(flag);
  return (i >= 0 && i + 1 < args.length) ? args[i + 1] : null;
}

String _norm(String p) => p.replaceAll('\\', '/');

Future<ProcessResult> _correr(String exe, List<String> args) =>
    Process.run(exe, args, runInShell: true, stdoutEncoding: utf8, stderrEncoding: utf8);

// ─────────────────────────────── ANALIZAR ───────────────────────────────

class _Analisis {
  final bool ok;
  final Map<String, int> porClave; // "archivo|codigo" -> cantidad
  _Analisis(this.ok, this.porClave);
}

final _reAviso = RegExp(r'^\s*(info|warning|error) - (.*) - (.+?):(\d+):(\d+) - (\S+)\s*$');

Future<_Analisis> _analizar({bool silencioso = false}) async {
  final r = await _correr('flutter', ['analyze', '--no-pub']);
  final lineas = '${r.stdout}\n${r.stderr}'.split('\n');
  final avisos = <({String sev, String msg, String file, String linea, String code})>[];
  for (final l in lineas) {
    final m = _reAviso.firstMatch(l);
    if (m == null) continue;
    final file = _norm(m.group(3)!);
    if (file.startsWith('Claude outputs/') || file.contains('/build/')) continue;
    avisos.add((sev: m.group(1)!, msg: m.group(2)!, file: file, linea: m.group(4)!, code: m.group(6)!));
  }
  final errores = avisos.where((a) => a.sev == 'error').toList();
  final porClave = <String, int>{};
  for (final a in avisos) {
    porClave.update('${a.file}|${a.code}', (v) => v + 1, ifAbsent: () => 1);
  }
  if (silencioso) return _Analisis(errores.isEmpty, porClave);

  final base = _leerBase();
  final baseClaves = (base?['avisos_por_clave'] as Map?)?.cast<String, dynamic>() ?? {};
  final totalBase = base?['avisos'] as int?;
  final nuevos = <String>[];
  if (base != null) {
    for (final e in porClave.entries) {
      final antes = (baseClaves[e.key] as num?)?.toInt() ?? 0;
      if (e.value > antes) {
        final partes = e.key.split('|');
        for (final a in avisos.where((a) => a.file == partes[0] && a.code == partes[1])) {
          nuevos.add('  ${a.sev} ${a.file}:${a.linea} ${a.code} — ${a.msg}');
        }
      }
    }
  }
  print('ANALYZE: ${errores.length} errores · ${avisos.length} avisos'
      '${totalBase != null ? ' (base $totalBase)' : ' (sin línea base: ejecuta `qa.dart base`)'}');
  for (final e in errores.take(10)) {
    print('  ERROR ${e.file}:${e.linea} ${e.code} — ${e.msg}');
  }
  if (nuevos.isNotEmpty) {
    print('  Avisos en claves nuevas o que subieron (${nuevos.length}):');
    nuevos.take(10).forEach(print);
  }
  return _Analisis(errores.isEmpty && nuevos.isEmpty, porClave);
}

// ─────────────────────────────── TESTS ───────────────────────────────

class _Tests {
  final bool ok;
  final int total;
  _Tests(this.ok, this.total);
}

Future<bool> _testsDesdeArgs(List<String> args) async {
  if (args.contains('--todos')) return (await _tests(null)).ok;
  if (args.contains('--afectados')) return (await _tests(_testsAfectados())).ok;
  final i = args.indexOf('--archivos');
  if (i >= 0) return (await _tests(args.sublist(i + 1))).ok;
  _uso();
  return false;
}

/// null = suite completa. Lista vacía = no hay tests afectados.
Future<_Tests> _tests(List<String>? archivos, {bool silencioso = false}) async {
  if (archivos != null && archivos.isEmpty) {
    print('TESTS: ningún test afectado (nada modificado después del blueprint).');
    return _Tests(true, 0);
  }
  final r = await _correr('flutter', ['test', '--reporter', 'json', ...?archivos]);
  final nombres = <int, String>{};
  final errores = <int, String>{};
  var pasaron = 0;
  final fallos = <String>[];
  for (final l in (r.stdout as String).split('\n')) {
    if (!l.startsWith('{')) continue;
    final Map<String, dynamic> ev;
    try {
      ev = jsonDecode(l) as Map<String, dynamic>;
    } catch (_) {
      continue;
    }
    switch (ev['type']) {
      case 'testStart':
        final t = ev['test'] as Map<String, dynamic>;
        nombres[t['id'] as int] = t['name'] as String;
      case 'error':
        errores.putIfAbsent(ev['testID'] as int, () => (ev['error'] as String).split('\n').first);
      case 'testDone':
        if (ev['hidden'] == true) {
          final id = ev['testID'] as int;
          if (ev['result'] != 'success') fallos.add('(carga) ${errores[id] ?? 'error de compilación'}');
          continue;
        }
        final id = ev['testID'] as int;
        if (ev['result'] == 'success') {
          pasaron++;
        } else {
          fallos.add('${nombres[id]} — ${errores[id] ?? ev['result']}');
        }
    }
  }
  final total = pasaron + fallos.length;
  if (!silencioso) {
    final base = (_leerBase()?['tests'] as num?)?.toInt();
    final ambito = archivos == null ? 'suite completa' : '${archivos.length} archivo(s)';
    print('TESTS ($ambito): $pasaron pasaron · ${fallos.length} fallaron'
        '${archivos == null && base != null ? ' (base $base)' : ''}');
    for (final f in fallos.take(10)) {
      print('  FALLA $f');
    }
    if (archivos == null && base != null && total < base) {
      print('  ⚠ Hay menos tests que en la base ($total < $base).');
    }
  }
  final ok = fallos.isEmpty && (r.exitCode == 0 || total > 0);
  return _Tests(ok && fallos.isEmpty, total);
}

DateTime? _fechaBlueprint() {
  final f = File(_rutaBlueprint);
  return f.existsSync() ? f.lastModifiedSync() : null;
}

List<File> _modificadosDespuesDelBlueprint() {
  final desde = _fechaBlueprint();
  if (desde == null) return [];
  final res = <File>[];
  for (final dir in ['lib', 'test']) {
    final d = Directory(dir);
    if (!d.existsSync()) continue;
    for (final e in d.listSync(recursive: true)) {
      if (e is File && e.path.endsWith('.dart') && e.lastModifiedSync().isAfter(desde)) res.add(e);
    }
  }
  return res;
}

List<String> _testsAfectados() {
  final mod = _modificadosDespuesDelBlueprint();
  final tests = <String>{};
  final libsPkg = <String>[];
  for (final f in mod) {
    final p = _norm(f.path);
    if (p.startsWith('test/') && p.endsWith('_test.dart')) tests.add(p);
    if (p.startsWith('lib/')) libsPkg.add('package:aquaspot_postventa/${p.substring(4)}');
  }
  if (libsPkg.isNotEmpty) {
    for (final e in Directory('test').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('_test.dart')) continue;
      final src = e.readAsStringSync();
      if (libsPkg.any(src.contains)) tests.add(_norm(e.path));
    }
  }
  return tests.toList()..sort();
}

// ─────────────────────────────── RESPALDO ───────────────────────────────

Future<bool> _respaldo(List<String> args) async {
  if (args.isEmpty) return false;
  if (args.first == 'verificar') {
    return args.length > 1 && _verificarRespaldo(args[1]);
  }
  if (args.first != 'crear') return false;
  final tema = _valor(args, '--tema');
  final sep = args.indexOf('--');
  if (tema == null || sep < 0 || sep == args.length - 1) {
    print('Uso: respaldo crear --tema <tema> [--nuevos <x.dart> ...] -- <archivo> [...]');
    return false;
  }
  final archivos = args.sublist(sep + 1).map(_norm).toList();
  final iNuevos = args.indexOf('--nuevos');
  final nuevos = iNuevos >= 0
      ? args.sublist(iNuevos + 1, sep).where((a) => !a.startsWith('--')).map(_norm).toList()
      : <String>[];
  final hoy = DateTime.now();
  final fecha = '${hoy.year}-${hoy.month.toString().padLeft(2, '0')}-${hoy.day.toString().padLeft(2, '0')}';
  final carpeta = Directory('$_carpetaRespaldos/${fecha}_antes_$tema');
  carpeta.createSync(recursive: true);

  final nombres = <String, String>{}; // archivo -> nombre de respaldo
  for (final a in archivos) {
    final f = File(a);
    if (!f.existsSync()) {
      print('  ✗ No existe: $a (si es nuevo, va en --nuevos)');
      return false;
    }
    var nombre = '${a.split('/').last}.respaldo';
    if (nombres.containsValue(nombre)) nombre = '${a.replaceAll('/', '__')}.respaldo';
    nombres[a] = nombre;
    f.copySync('${carpeta.path}/$nombre');
  }
  final ps = StringBuffer()
    ..writeln("\$ErrorActionPreference = 'Stop'")
    ..writeln('# Restaura el estado previo a: $tema')
    ..writeln(r'$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..\..")');
  for (final e in nombres.entries) {
    final destino = e.key.replaceAll('/', r'\');
    ps.writeln('Copy-Item (Join-Path \$PSScriptRoot "${e.value}") (Join-Path \$raiz "$destino") -Force');
  }
  for (final n in nuevos) {
    final p = n.replaceAll('/', r'\');
    ps.writeln('\$n = Join-Path \$raiz "$p"; if (Test-Path \$n) { Remove-Item \$n -Force }');
  }
  ps.writeln('Write-Host "Restauración completa: $tema" -ForegroundColor Green');
  File('${carpeta.path}/RESTAURAR.ps1').writeAsStringSync(ps.toString());
  // mapa.json: lo usa `qa.dart diff` (y el preauditor) para comparar cada archivo con su respaldo.
  File('${carpeta.path}/mapa.json').writeAsStringSync(const JsonEncoder.withIndent('  ')
      .convert({'tema': tema, 'archivos': nombres, 'nuevos': nuevos}));
  print('RESPALDO: ${nombres.length} archivo(s) + RESTAURAR.ps1 en ${_norm(carpeta.path)}'
      '${nuevos.isNotEmpty ? ' · borra ${nuevos.length} nuevo(s) al restaurar' : ''}');
  return _verificarRespaldo(carpeta.path);
}

bool _verificarRespaldo(String ruta) {
  final d = Directory(ruta);
  final problemas = <String>[];
  if (!d.existsSync()) {
    print('RESPALDO ✗ no existe la carpeta $ruta');
    return false;
  }
  final archivos = d.listSync().whereType<File>().map((f) => _norm(f.path).split('/').last).toList();
  final malos = archivos.where((n) => n.endsWith('.dart')).toList();
  if (malos.isNotEmpty) problemas.add('respaldos con extensión .dart (los compila analyze): ${malos.join(', ')}');
  if (!archivos.any((n) => n.endsWith('.respaldo'))) problemas.add('no hay archivos .respaldo');
  final ps = File('$ruta/RESTAURAR.ps1');
  if (!ps.existsSync()) {
    problemas.add('falta RESTAURAR.ps1');
  } else {
    final t = ps.readAsStringSync();
    if (!t.contains(r'$ErrorActionPreference')) problemas.add(r'RESTAURAR.ps1 sin $ErrorActionPreference');
    if (!t.contains(r'$PSScriptRoot')) problemas.add(r'RESTAURAR.ps1 sin $PSScriptRoot (depende del directorio actual)');
    if (RegExp(r'^\s*Continue\s*=', multiLine: true).hasMatch(t)) problemas.add('RESTAURAR.ps1 con línea rota "Continue ="');
    for (final n in archivos.where((n) => n.endsWith('.respaldo'))) {
      if (!t.contains(n)) problemas.add('RESTAURAR.ps1 no restaura $n');
    }
  }
  print(problemas.isEmpty ? 'RESPALDO OK: ${_norm(ruta)}' : 'RESPALDO ✗ ${_norm(ruta)}');
  for (final p in problemas) {
    print('  - $p');
  }
  return problemas.isEmpty;
}

// ─────────────────────────────── ALCANCE ───────────────────────────────

Future<bool> _alcance(String? head) async {
  var ok = true;
  if (head != null) {
    final r = await _correr('git', ['log', '-1', '--format=%h']);
    final actual = (r.stdout as String).trim();
    if (!actual.startsWith(head) && !head.startsWith(actual)) {
      print('ALCANCE ✗ HAY COMMIT NUEVO: HEAD $head -> $actual');
      ok = false;
    }
  }
  final bp = File(_rutaBlueprint);
  if (!bp.existsSync()) {
    print('ALCANCE: sin .ai/blueprint.md');
    return ok;
  }
  final permitidos = RegExp(r'((?:lib|test)/[\w/\.-]+\.dart)')
      .allMatches(bp.readAsStringSync())
      .map((m) => m.group(1)!)
      .toSet();
  final mod = _modificadosDespuesDelBlueprint().map((f) => _norm(f.path)).toList();
  final fuera = mod.where((p) => !permitidos.contains(p)).toList();
  print('ALCANCE: ${mod.length} archivo(s) tocados después del blueprint'
      '${fuera.isEmpty ? ' · todos dentro del blueprint' : ' · ${fuera.length} FUERA del blueprint'}'
      '${head != null && ok ? ' · sin commits nuevos' : ''}');
  for (final f in fuera.take(10)) {
    print('  FUERA $f');
  }
  return ok && fuera.isEmpty;
}

// ─────────────────────────────── DIFF ───────────────────────────────
// Diff de cada archivo del respaldo más reciente (con mapa.json) contra su versión actual, más el
// contenido completo de los archivos nuevos. Por defecto solo RESUMEN (ahorra tokens); el contenido se pide
// con `--archivos <texto>` (solo esas rutas) o `--completo`.

Future<bool> _diff(List<String> args) async {
  final completo = args.contains('--completo');
  final iFiltro = args.indexOf('--archivos');
  final filtros = iFiltro >= 0 ? args.sublist(iFiltro + 1) : <String>[];
  final resumen = !completo && filtros.isEmpty;
  bool pedido(String ruta) => completo || filtros.any(ruta.contains);
  final raiz = Directory(_carpetaRespaldos);
  if (!raiz.existsSync()) {
    print('DIFF: no existe $_carpetaRespaldos');
    return false;
  }
  final carpetas = raiz
      .listSync()
      .whereType<Directory>()
      .where((d) => File('${d.path}/mapa.json').existsSync())
      .toList()
    ..sort((a, b) => File('${b.path}/mapa.json')
        .lastModifiedSync()
        .compareTo(File('${a.path}/mapa.json').lastModifiedSync()));
  if (carpetas.isEmpty) {
    print('DIFF: ningún respaldo con mapa.json (créalo con `qa.dart respaldo crear`).');
    return false;
  }
  final carpeta = carpetas.first;
  final mapa = jsonDecode(File('${carpeta.path}/mapa.json').readAsStringSync()) as Map<String, dynamic>;
  final archivos = (mapa['archivos'] as Map).cast<String, String>();
  final nuevos = (mapa['nuevos'] as List).cast<String>();
  print('DIFF del tema "${mapa['tema']}" (${_norm(carpeta.path)})');
  for (final e in archivos.entries) {
    if (!resumen && !pedido(e.key)) continue;
    final r = await _correr('git', [
      'diff', '--no-index', '--no-color', '--ignore-cr-at-eol', '-U3',
      '${carpeta.path}/${e.value}', e.key,
    ]);
    final salida = (r.stdout as String).trim();
    if (resumen) {
      final lineas = salida.split('\n');
      final mas = lineas.where((l) => l.startsWith('+') && !l.startsWith('+++')).length;
      final menos = lineas.where((l) => l.startsWith('-') && !l.startsWith('---')).length;
      print(salida.isEmpty ? '  = ${e.key} (SIN CAMBIOS)' : '  M ${e.key}  +$mas -$menos');
      continue;
    }
    print('\n===== ${e.key} ${salida.isEmpty ? '(SIN CAMBIOS)' : ''}');
    if (salida.isNotEmpty) print(salida);
  }
  for (final n in nuevos) {
    if (!resumen && !pedido(n)) continue;
    final f = File(n);
    if (resumen) {
      print(f.existsSync()
          ? '  N $n  (${f.readAsLinesSync().length} líneas)'
          : '  N $n  (NO EXISTE)');
      continue;
    }
    print('\n===== NUEVO $n ${f.existsSync() ? '' : '(NO EXISTE)'}');
    if (f.existsSync()) print(f.readAsStringSync());
  }
  if (resumen) {
    print('\n(Resumen. Contenido: `qa.dart diff --archivos <texto>`; todo: `--completo`.)');
  }
  final cubiertos = {...archivos.keys, ...nuevos};
  final sinRespaldo = _modificadosDespuesDelBlueprint()
      .map((f) => _norm(f.path))
      .where((p) => !cubiertos.contains(p))
      .toList();
  if (sinRespaldo.isNotEmpty) {
    print('\n===== TOCADOS DESPUÉS DEL BLUEPRINT SIN RESPALDO NI DECLARADOS NUEVOS:');
    sinRespaldo.forEach(print);
  }
  return true;
}

// ─────────────────────────────── BASE ───────────────────────────────

Map<String, dynamic>? _leerBase() {
  final f = File(_rutaBase);
  if (!f.existsSync()) return null;
  try {
    return jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}

Future<void> _guardarBase(Map<String, int> porClave, int tests) async {
  final total = porClave.values.fold<int>(0, (a, b) => a + b);
  final hoy = DateTime.now().toIso8601String().substring(0, 10);
  File(_rutaBase).writeAsStringSync(const JsonEncoder.withIndent('  ').convert({
    'fecha': hoy,
    'avisos': total,
    'tests': tests,
    'avisos_por_clave': porClave,
  }));
  print('BASE actualizada: $total avisos · $tests tests ($hoy)');
}
