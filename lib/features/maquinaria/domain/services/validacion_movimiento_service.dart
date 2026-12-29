// lib/features/maquinaria/domain/services/validacion_movimiento_service.dart
//
// Reglas para poder guardar un movimiento (salida o retorno): activos, fecha,
// camaronera, quién reporta y recibe, horómetro y foto, obligatorios del
// checklist y duración del video. Devuelve los mensajes en el orden en que se
// muestran (blueprint 1a, sección 3). Servicio puro Dart.

import '../entities/datos_movimiento.dart';
import '../entities/referencia_salida.dart';
import '../entities/seccion_checklist.dart';
import '../entities/tipo_movimiento.dart';
import 'capacidades_maquinaria_service.dart';
import 'checklist_maquinaria_service.dart';
import 'horometro_maquinaria_service.dart';
import 'regla_retorno_service.dart';

class ValidacionMovimientoService {
  static const Duration _duracionMaximaVideo = Duration(seconds: 60);

  /// Mensajes de error; lista vacía = el movimiento se puede guardar.
  /// `referencia` (lo que salió de la camaronera) aplica solo a retornos.
  static List<String> validar(
    DatosMovimiento d, {
    required CapacidadesPorSerie capacidades,
    double? ultimoHorometro,
    ReferenciaSalida? referencia,
  }) {
    final errores = <String>[];

    // 1) Al menos un activo.
    if (!d.activos.haySeleccion) {
      errores.add('Elige al menos un activo: máquina, caracol o contador.');
    }
    // 2) Fecha. 3) Camaronera.
    if (d.fecha == null) errores.add('La fecha es obligatoria.');
    if (d.camaronera.trim().isEmpty) errores.add('La camaronera es obligatoria.');
    // 4) y 5) Quién reporta y quién recibe. 6) Deben ser personas distintas.
    if (d.reporta == null) errores.add('Elige quién reporta.');
    if (d.recibe == null) errores.add('Elige quién recibe.');
    final reporta = d.reporta;
    final recibe = d.recibe;
    if (reporta != null && recibe != null && reporta.uid == recibe.uid) {
      errores.add('Quien reporta y quien recibe deben ser personas distintas.');
    }
    // 7) Horómetro y foto: solo si el movimiento lleva máquina.
    if (d.activos.tieneMaquina) {
      final horometro = d.horometro;
      if (horometro == null) {
        errores.add('El horómetro es obligatorio.');
      } else {
        final error = HorometroMaquinariaService.validar(horometro, ultimoHorometro);
        if (error != null) errores.add(error);
      }
      if (d.fotoHorometro == null) errores.add('La foto del horómetro es obligatoria.');
    }
    // 8) Obligatorios del checklist que aplican y faltan, en orden del catálogo.
    for (final item in ChecklistMaquinariaService.obligatoriosAplicables(d.activos, capacidades)) {
      final respuesta = d.respuestas[item.id];
      final rotulo = '${item.nombre} (${item.seccion.etiqueta})';
      if (respuesta == null || respuesta.estado == null) {
        errores.add('Falta responder: $rotulo.');
      } else if (item.conCantidad && respuesta.cantidad == null) {
        errores.add('Falta la cantidad de: $rotulo.');
      }
    }
    // 8b) Retorno con referencia: ningún ítem puede quedar mejor de como salió.
    if (d.tipo == TipoMovimiento.retorno && referencia != null) {
      errores.addAll(ReglaRetornoService.violaciones(d.respuestas, referencia));
    }
    // 9) Duración del video final.
    final duracion = d.duracionVideoFinal;
    if (d.videoFinal != null && duracion != null && duracion > _duracionMaximaVideo) {
      errores.add('El video no puede durar más de ${_duracionMaximaVideo.inSeconds} segundos.');
    }
    return errores;
  }

  /// Igual que validar(...).isEmpty.
  static bool puedeGuardar(
    DatosMovimiento d, {
    required CapacidadesPorSerie capacidades,
    double? ultimoHorometro,
    ReferenciaSalida? referencia,
  }) {
    return validar(
      d,
      capacidades: capacidades,
      ultimoHorometro: ultimoHorometro,
      referencia: referencia,
    ).isEmpty;
  }
}
