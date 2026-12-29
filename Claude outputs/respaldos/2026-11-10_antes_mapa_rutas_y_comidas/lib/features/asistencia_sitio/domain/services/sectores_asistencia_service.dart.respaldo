// lib/features/asistencia_sitio/domain/services/sectores_asistencia_service.dart
//
// 📏 Reglas puras de "Sectores y viáticos" (sin Flutter ni Firebase; probado
// en test/sectores_asistencia_test.dart):
// - Equipos que usan asistencia en sitio y quién puede administrarlos.
// - Id de un sector nuevo: "{equipo}_{nombre}" sin tildes (cosechadora_sector_a).
// - Validación de sectores, camaroneras y tarifas (nada negativo, nombres
//   obligatorios y sin repetir).
// - Horas de viaje sugeridas de una camaronera = minutos ida y vuelta ÷ 60.

import '../../../../core/enum/rol_usuario.dart';
import '../entities/sector_asistencia_entity.dart';
import '../entities/tarifas_asistencia_entity.dart';

class SectoresAsistenciaService {
  static const equipos = ['Cosechadora', 'Contador'];

  static bool puedeAdministrar(RolUsuario rol) => rol == RolUsuario.admin || rol == RolUsuario.supervisor;

  /// Minúsculas, sin tildes y sin espacios extra.
  static String normalizar(String s) {
    const de = 'áàäâãåéèëêíìïîóòöôõúùüûñçý';
    const a = 'aaaaaaeeeeiiiiooooouuuuncy';
    final b = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      final i = de.indexOf(ch);
      b.write(i >= 0 ? a[i] : ch);
    }
    return b.toString().trim().split(RegExp(r'\s+')).join(' ');
  }

  static String slug(String s) =>
      normalizar(s).replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');

  static String idPara(String equipo, String nombre) => '${slug(equipo)}_${slug(nombre)}';

  /// Texto del usuario → número (acepta coma decimal). Vacío = null;
  /// no numérico = double.nan (lo marca la validación).
  static double? leerNumero(String texto) {
    final t = texto.trim().replaceAll(',', '.');
    if (t.isEmpty) return null;
    return double.tryParse(t) ?? double.nan;
  }

  static double? horasSugeridas(CamaroneraAsistencia c) {
    final m = c.minutosIdaVuelta;
    if (m == null || m.isNaN) return null;
    return (m / 60 * 100).roundToDouble() / 100;
  }

  /// Por orden y luego por nombre.
  static List<SectorAsistencia> ordenar(Iterable<SectorAsistencia> sectores) =>
      [...sectores]..sort((a, b) {
          final o = a.orden.compareTo(b.orden);
          return o != 0 ? o : normalizar(a.nombre).compareTo(normalizar(b.nombre));
        });

  static List<SectorAsistencia> visibles(List<SectorAsistencia> sectores, {required bool incluirInactivos}) =>
      ordenar(incluirInactivos ? sectores : sectores.where((s) => s.activo));

  /// Sector vacío del equipo, al final de la lista.
  static SectorAsistencia nuevo(String equipo, List<SectorAsistencia> existentes) {
    final maxOrden = existentes.fold<int>(0, (m, s) => s.orden > m ? s.orden : m);
    return SectorAsistencia(equipo: equipo, nombre: '', orden: maxOrden + 1);
  }

  static bool _malo(double? v) => v != null && (v.isNaN || v < 0);

  static List<String> validarSector(SectorAsistencia s, List<SectorAsistencia> existentes) {
    final errores = <String>[];
    final nombre = normalizar(s.nombre);
    if (nombre.isEmpty) {
      errores.add('El nombre del sector es obligatorio.');
    } else if (slug(nombre).isEmpty) {
      errores.add('El nombre del sector debe tener letras o números.');
    }
    if (!equipos.contains(s.equipo)) errores.add('Equipo no válido: ${s.equipo}.');
    if (nombre.isNotEmpty) {
      final repetido = existentes.any((o) =>
          o.equipo == s.equipo && o.id != s.id && normalizar(o.nombre) == nombre);
      final idOcupado = s.esNuevo && existentes.any((o) => o.id == idPara(s.equipo, s.nombre));
      if (repetido || idOcupado) errores.add('Ya existe un sector "${s.nombre.trim()}" en ${s.equipo}.');
    }
    if (s.orden < 0) errores.add('El orden no puede ser negativo.');
    if (s.valores.todos.any(_malo)) errores.add('Los valores del sector deben ser números mayores o iguales a 0.');

    final vistos = <String>{};
    for (final c in s.camaroneras) {
      final propios = validarCamaronera(c);
      errores.addAll(propios);
      final n = normalizar(c.nombre);
      if (n.isNotEmpty && !vistos.add(n)) errores.add('La camaronera "${c.nombre.trim()}" está repetida.');
    }
    return errores;
  }

  /// Una camaronera sola (también la usa el diálogo de la pantalla).
  static List<String> validarCamaronera(CamaroneraAsistencia c) {
    if (normalizar(c.nombre).isEmpty) return ['Hay una camaronera sin nombre.'];
    if ([c.kmIdaVuelta, c.minutosIdaVuelta, c.peajes].any(_malo)) {
      return ['Camaronera "${c.nombre.trim()}": km, minutos y peajes deben ser números mayores o iguales a 0.'];
    }
    return const [];
  }

  /// Limpia espacios antes de guardar.
  static SectorAsistencia paraGuardar(SectorAsistencia s) => s.copyWith(
        nombre: s.nombre.trim(),
        descripcion: s.descripcion.trim(),
        notas: [for (final n in s.notas) if (n.trim().isNotEmpty) n.trim()],
        camaroneras: [for (final c in s.camaroneras) c.copyWith(nombre: c.nombre.trim())],
      );

  static List<String> validarTarifas(TarifasAsistencia t) {
    final errores = <String>[];
    if (!equipos.contains(t.equipo)) errores.add('Equipo no válido: ${t.equipo}.');
    for (final e in t.rubros.entries) {
      if (_malo(e.value.costo) || _malo(e.value.pvp)) {
        errores.add('${e.key.etiqueta}: costo y PVP deben ser números mayores o iguales a 0.');
      }
    }
    return errores;
  }
}
