// lib/features/tickets/domain/services/informe_tecnico_service.dart
//
// Contenido del informe técnico de una evaluación y de la Orden de trabajo de
// un mantenimiento interno: los mismos textos para el PDF del teléfono, la
// revisión en pantalla y el PDF del servidor. Reglas puras; probado en
// test/features/tickets/informe_servidor_test.dart.

import '../../../../core/enum/ticket_enums.dart';
import '../entities/actividad_mantenimiento.dart';
import '../entities/actividad_registrada_entity.dart';
import '../entities/solicitud_informe_entity.dart';
import '../entities/ticket_entity.dart';
import 'evaluacion_mantenimiento_service.dart';

class InformeTecnicoService {
  static const String notaDaniosOcultos =
      'NOTA: Al desarmar los componentes (motor, carcasa, etc.) podrían aparecer daños ocultos no '
      'detectables en la inspección visual inicial; el cliente acepta esta posibilidad, la cual podría '
      'afectar el alcance y el monto del presupuesto.';

  static String nuevoId([DateTime? ahora]) => '${(ahora ?? DateTime.now()).millisecondsSinceEpoch}';

  /// Informe de una evaluación de reparación o garantía. Cada actividad trae
  /// ya su "Incluye" y las fotos subidas.
  static SolicitudInformeEntity deReparacion(
    TicketEntity ticket,
    List<ActividadRegistradaEntity> actividades, {
    required String nombreTecnico,
    DateTime? ahora,
  }) {
    final momento = ahora ?? DateTime.now();
    final esTipoCosechadora = ticket.equipo.esTipoCosechadora;
    final garantia = textoGarantiaCabecera(ticket);
    return SolicitudInformeEntity(
      id: nuevoId(momento),
      titulo: 'REVISIÓN TÉCNICA #${ticket.id}',
      datos: [
        (etiqueta: 'FECHA:', valor: EvaluacionMantenimientoService.fechaLarga(momento)),
        (etiqueta: 'INGRESO:', valor: ticket.id),
        (etiqueta: 'CLIENTE:', valor: ticket.clienteId.isNotEmpty ? ticket.clienteId : 'NO REGISTRADO'),
        (etiqueta: 'ACTIVIDAD:', valor: textoActividadCabecera(ticket)),
        if (garantia != null) (etiqueta: 'GARANTÍA:', valor: garantia),
        (etiqueta: 'EQUIPO:', valor: ticket.equipo.nombreMayusculas),
        (etiqueta: 'MARCA:', valor: ticket.marca.isNotEmpty ? ticket.marca : 'IOSA'),
        (etiqueta: 'N° SERIE:', valor: ticket.numeroSerie ?? 'S/N'),
        if (esTipoCosechadora) (etiqueta: 'HORÓMETRO:', valor: textoHorometro(ticket.horometro)),
      ],
      hallazgos: [
        for (final a in actividades)
          HallazgoInforme(texto: a.observacion.isNotEmpty ? a.observacion : a.nombre, fotosUrls: a.fotosUrls),
      ],
      tituloActividades: tituloSeccionActividades(ticket),
      actividades: [
        for (final a in actividades) ActividadInforme(nombre: a.nombre.toUpperCase(), incluye: a.incluye ?? ''),
      ],
      // Cosechadora y Bomba de transferencia no llevan la nota.
      nota: esTipoCosechadora ? null : notaDaniosOcultos,
      firma: EvaluacionMantenimientoService.firma(nombreTecnico),
    );
  }

  /// Orden de trabajo de un mantenimiento interno: nunca lleva cliente,
  /// contacto ni proyecto (salen de EvaluacionMantenimientoService.datosInforme).
  static SolicitudInformeEntity deMantenimiento(
    TicketEntity ticket,
    List<ActividadMantenimiento> actividades, {
    required String nombreTecnico,
    DateTime? ahora,
  }) {
    final momento = ahora ?? DateTime.now();
    return SolicitudInformeEntity(
      id: nuevoId(momento),
      titulo: 'ORDEN DE TRABAJO #${ticket.id}',
      datos: [
        for (final (etiqueta, valor) in EvaluacionMantenimientoService.datosInforme(ticket, fecha: momento))
          (etiqueta: etiqueta, valor: valor),
      ],
      tituloActividades: 'ACTIVIDADES A REALIZAR',
      actividades: [
        for (final a in actividades)
          ActividadInforme(
            nombre: a.nombre.toUpperCase(),
            incluye: EvaluacionMantenimientoService.textoIncluye(a),
            observacion: a.observacion.trim(),
            fotosUrls: a.fotosUrls,
          ),
      ],
      firma: EvaluacionMantenimientoService.firma(nombreTecnico),
    );
  }

  /// Horómetro del informe de Cosechadora: "1250 HRS" o "S/R" si no se registró.
  static String textoHorometro(double? horometro) {
    if (horometro == null) return 'S/R';
    final v = horometro % 1 == 0 ? horometro.toInt().toString() : horometro.toString();
    return '$v HRS';
  }

  /// Título de la sección de actividades:
  /// Si la atención fue en campo -> 'ACTIVIDADES REALIZADAS'.
  /// En cualquier otro caso -> 'ACTIVIDADES A REALIZAR'.
  static String tituloSeccionActividades(TicketEntity ticket) =>
      ticket.lugarAtencion == LugarAtencion.campo ? 'ACTIVIDADES REALIZADAS' : 'ACTIVIDADES A REALIZAR';

  /// Texto del campo ACTIVIDAD en la cabecera del informe:
  /// Para Contador, Cosechadora y Bomba de transferencia:
  /// - Si es mantenimiento interno -> 'MANTENIMIENTO'.
  /// - De lo contrario (reparación o reclamo de garantía) -> 'REPARACIÓN'.
  /// Para Caracol u otros equipos -> 'MANTENIMIENTO'.
  static String textoActividadCabecera(TicketEntity ticket) {
    if (ticket.esMantenimientoInterno ||
        ticket.tipoRequerimiento == TipoRequerimiento.mantenimientoInterno) {
      return 'MANTENIMIENTO';
    }
    if (ticket.equipo.esTipoCosechadora || ticket.equipo == TipoEquipo.Contador) {
      return 'REPARACIÓN';
    }
    return 'MANTENIMIENTO';
  }

  /// Texto del campo GARANTÍA en la cabecera:
  /// Aplica a Contador, Cosechadora y Bomba de transferencia cuando es garantía.
  /// Si no es garantía (o es otro equipo) retorna null y no se muestra en el PDF.
  static String? textoGarantiaCabecera(TicketEntity ticket) {
    final aplica = ticket.equipo.esTipoCosechadora || ticket.equipo == TipoEquipo.Contador;
    if (!aplica) return null;

    if (ticket.tipoRequerimiento == TipoRequerimiento.reclamoGarantia ||
        ticket.esGarantia == true) {
      return 'GARANTÍA';
    }
    return null;
  }
}
