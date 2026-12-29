// lib/features/tickets/domain/usecases/cambios_taller_usecase.dart
//
// 🔧 Proceso de Trabajo: cada acción se decide y se guarda sobre el ticket
// ACTUAL, dentro de una transacción, y escribe solo lo suyo. Así una pantalla
// abierta desde antes, o una subida que tarda, no borra lo que Bodega u otra
// persona del taller guardaron mientras tanto.

import 'package:dartz/dartz.dart';

import '../../../../core/enum/proceso_auditoria.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../../../core/errors/failures.dart';
import '../../../fallas/domain/entities/metrica_falla_entity.dart';
import '../entities/cambio_despacho.dart' show CambioDespachoRechazado;
import '../entities/cambio_taller.dart';
import '../entities/evento_auditoria_entity.dart';
import '../entities/evidencia_trabajo_entity.dart';
import '../entities/orden_recepcion_repuestos_entity.dart';
import '../entities/ticket_entity.dart';
import '../repositories/ticket_repository.dart';
import '../services/calculador_tiempos_operativos.dart';
import '../services/cierre_trabajo_service.dart';
import '../services/despacho_paralelo_service.dart';
import '../services/estado_despacho_service.dart';
import '../services/flujo_reportes_automaticos_service.dart';
import '../services/retiro_picking_service.dart';

typedef _Resultado = Future<Either<Failure, TicketEntity>>;

/// Quién hace el cambio.
typedef AutorCambio = ({String nombre, String rol});

class CambiosTallerUseCase {
  final ITicketRepository repository;
  final DateTime Function() _ahora;

  CambiosTallerUseCase(this.repository, {DateTime Function() ahora = DateTime.now}) : _ahora = ahora;

  _Resultado _guardar(String ticketId, CambioTaller Function(TicketEntity actual) aplicar) =>
      repository.actualizarTallerEnTransaccion(
        ticketId: ticketId,
        aplicar: (actual) {
          DespachoParaleloService.exigirNoAnulado(actual);
          return aplicar(actual);
        },
      );

  static EventoAuditoriaEntity _evento(
    String accion,
    AutorCambio autor,
    DateTime ahora, {
    HitoProceso hito = HitoProceso.avance,
    List<ProcesoAuditoria> habilita = const [],
  }) =>
      EventoAuditoriaEntity(
        accion: accion,
        usuarioNombre: autor.nombre,
        usuarioRol: autor.rol,
        timestamp: ahora,
        proceso: ProcesoAuditoria.taller,
        hito: hito,
        habilita: habilita,
      );

  static void _exigirEnTaller(TicketEntity actual) {
    if (!FlujoReportesAutomaticosService.estaEnProcesoDeTrabajo(actual)) {
      throw CambioDespachoRechazado(
          'El ticket ${actual.id} ya no está en Proceso de Trabajo: está en ${actual.estadoActual.nombreLegible}. Actualice la bandeja.');
    }
  }

  // ------------------------------------------------------------- Trabajo
  /// Si otra persona ya lo inició, no cambia nada.
  _Resultado iniciarTrabajo({required String ticketId, required AutorCambio autor}) {
    final ahora = _ahora();
    return _guardar(ticketId, (actual) {
      if (actual.trabajoIniciado) return const CambioTaller();
      _exigirEnTaller(actual);
      return CambioTaller(
        iniciaTrabajo: true,
        tiempos: CalculadorTiemposOperativos.registrarInicioTrabajoTaller(ticket: actual, timestamp: ahora),
        evento: _evento('TALLER: INICIO DE TRABAJO EN CAMPO / TALLER', autor, ahora, hito: HitoProceso.inicio),
      );
    });
  }

  _Resultado registrarEvidencia({
    required String ticketId,
    required EvidenciaTrabajoEntity evidencia,
    required List<String> tecnicos,
    required List<DiagnosticoFallaEntity> fallas,
    required int rondaDiagnostico,
    required AutorCambio autor,
  }) {
    final ahora = _ahora();
    return _guardar(ticketId, (actual) {
      _exigirEnTaller(actual);
      // 📦 PICKING: no se finaliza el trabajo con materiales sin despachar.
      if (!EstadoDespachoService.materialesDespachados(actual)) {
        throw const CambioDespachoRechazado(
            'Bodega aún no despacha todos los materiales (picking sin finalizar). No se puede finalizar el trabajo.');
      }
      final resumen = fallas.isEmpty ? '' : ' FALLAS: [${fallas.map((f) => f.falla).join(', ')}].';
      return CambioTaller(
        evidencia: evidencia,
        tecnicos: tecnicos,
        // Diagnóstico hecho en vivo: queda sellado con la ronda vigente para
        // que no caiga en la bandeja de revisión de fallas.
        diagnostico: (fallas: fallas, ronda: fallas.isEmpty ? null : rondaDiagnostico),
        tiempos: CalculadorTiemposOperativos.registrarFinTrabajoTaller(ticket: actual, timestamp: ahora),
        // Validación de Facturación (mantenimiento interno: Finalizado).
        estadoNuevo: CierreTrabajoService.estadoTrasEvidencia(actual),
        evento: _evento(
          'TALLER: EVIDENCIA REGISTRADA. TÉCNICOS: ${(evidencia.nombreTecnico ?? '').toUpperCase()}.$resumen EQUIPO LISTO.'
          '${CierreTrabajoService.notaAuditoria(actual)}',
          autor,
          ahora,
          hito: HitoProceso.fin,
          habilita: CierreTrabajoService.procesosTrasEvidencia(actual),
        ),
      );
    });
  }

  _Resultado adjuntarInforme({
    required String ticketId,
    required String url,
    required String nombreArchivo,
    required AutorCambio autor,
  }) {
    final ahora = _ahora();
    return _guardar(
      ticketId,
      (_) => CambioTaller(
        urlInformeTecnico: url,
        evento: _evento('Informe técnico adjuntado: $nombreArchivo', autor, ahora),
      ),
    );
  }

  // --------------------------------------------------- Órdenes de retiro
  _Resultado asignarRetiro({
    required String ticketId,
    required String? ordenId,
    required String? pickingId,
    required String tecnicoId,
    required String tecnicoNombre,
    required AutorCambio supervisor,
  }) {
    final ahora = _ahora();
    final id = ordenId ?? 'REC-${ahora.millisecondsSinceEpoch}';
    return _guardar(ticketId, (actual) {
      // 🔒 Taller secuencial: una sola orden activa a la vez (las anteriores
      // retiradas y con consumo validado) y el picking con evidencia de Bodega.
      final bloqueo = RetiroPickingService.motivoBloqueoAsignacion(actual, pickingId: pickingId);
      if (bloqueo != null) throw CambioDespachoRechazado(bloqueo);

      final items = _itemsARecoger(actual, pickingId);
      if (items.isEmpty) {
        throw const CambioDespachoRechazado('No hay repuestos pendientes de recoger en Bodega para este ticket.');
      }
      final picking =
          pickingId == null ? '' : ' DEL PICKING ${RetiroPickingService.codigoCorto(actual, pickingId)}';
      return CambioTaller(
        ordenes: [
          ...actual.ordenesRecepcion,
          OrdenRecepcionRepuestosEntity(
            id: id,
            ticketId: ticketId,
            tecnicoId: tecnicoId,
            tecnicoNombre: tecnicoNombre,
            supervisorAsigna: supervisor.nombre,
            fechaAsignacion: ahora,
            estado: EstadoOrdenRecepcion.pendienteRecoger,
            items: items,
            pickingId: pickingId,
          ),
        ],
        evento: _evento(
          'TALLER: ORDEN $id ASIGNADA A [${tecnicoNombre.toUpperCase()}] PARA RETIRO EN BODEGA$picking (${items.length} ítems)',
          supervisor,
          ahora,
        ),
      );
    });
  }

  /// 📦 Cada retiro = un picking: SOLO los repuestos de ese picking que aún no
  /// se retiraron ni están en otra orden pendiente. Tickets antiguos sin
  /// pickings: el saldo despachado que nadie tiene asignado.
  static List<ItemRecepcionRepuestoEntity> _itemsARecoger(TicketEntity actual, String? pickingId) {
    ItemRecepcionRepuestoEntity item(String codigo, String descripcion, String unidad, double cantidad) =>
        ItemRecepcionRepuestoEntity(
          codigo: codigo,
          descripcion: descripcion,
          unidad: unidad,
          cantidadDespachadaBodega: cantidad,
          cantidadRecibidaTecnico: 0,
        );
    if (pickingId == null) {
      return [
        for (final i in actual.itemsDespachoBodega)
          if (actual.cantidadDisponibleParaAsignarRetiro(i.codigo) case final cantidad when cantidad > 0)
            item(i.codigo, i.descripcion, i.unidad, cantidad),
      ];
    }
    if (RetiroPickingService.estado(actual, pickingId) != RetiroPickingService.listo) {
      throw CambioDespachoRechazado(
          'El picking ${RetiroPickingService.codigoCorto(actual, pickingId)} ya tiene una orden de retiro pendiente o ya fue retirado.');
    }
    return [
      for (final i in RetiroPickingService.items(actual, pickingId))
        if (i.disponible > 0) item(i.codigo, i.descripcion, i.unidad, i.disponible),
    ];
  }

  _Resultado anularRetiro({
    required String ticketId,
    required String ordenId,
    required String motivo,
    required AutorCambio autor,
  }) {
    final ahora = _ahora();
    return _guardar(ticketId, (actual) {
      final orden = _orden(actual, ordenId);
      if (orden == null || orden.estado != EstadoOrdenRecepcion.pendienteRecoger) {
        throw const CambioDespachoRechazado('Solo se pueden anular órdenes pendientes de retiro.');
      }
      final picking = orden.pickingId == null
          ? ''
          : ' (picking ${RetiroPickingService.codigoCorto(actual, orden.pickingId!)})';
      return CambioTaller(
        ordenes: _reemplazar(
          actual,
          orden.copyWith(
            estado: EstadoOrdenRecepcion.anulada,
            motivoAnulacion: motivo,
            anuladaPor: autor.nombre,
            fechaAnulacion: ahora,
          ),
        ),
        evento: _evento('TALLER: ORDEN DE RETIRO $ordenId$picking ANULADA -- Motivo: $motivo', autor, ahora),
      );
    });
  }

  /// [visto] es el ticket de la pantalla: si otra persona ya confirmó o anuló
  /// la orden mientras tanto, se rechaza.
  _Resultado confirmarRetiro({
    required TicketEntity visto,
    required String ordenId,
    required List<ItemRecepcionRepuestoEntity> items,
    required String? observacion,
    required List<String> urlsHojaFirmada,
    required List<String> urlsMateriales,
    required AutorCambio tecnico,
  }) {
    final ahora = _ahora();
    return _guardar(visto.id, (actual) {
      final orden = _orden(actual, ordenId);
      if (orden == null) {
        throw CambioDespachoRechazado('La orden de retiro $ordenId ya no existe. Actualice la bandeja.');
      }
      if (orden.estaAnulada) {
        throw CambioDespachoRechazado('La orden de retiro $ordenId fue anulada${_por(orden.anuladaPor)}.');
      }
      if (orden.estado == EstadoOrdenRecepcion.recibidoTotal || orden.estado != _orden(visto, ordenId)?.estado) {
        throw CambioDespachoRechazado('La orden de retiro $ordenId ya fue confirmada por otra persona.');
      }
      final conformes = items.where((i) => i.esConforme).length;
      return CambioTaller(
        ordenes: _reemplazar(
          actual,
          orden.copyWith(
            items: items,
            fechaRecepcion: ahora,
            estado: conformes == items.length
                ? EstadoOrdenRecepcion.recibidoTotal
                : EstadoOrdenRecepcion.recibidoParcial,
            observacion: observacion,
            urlsHojaFirmada: [...orden.urlsHojaFirmada, ...urlsHojaFirmada],
            urlsFotosMateriales: [...orden.urlsFotosMateriales, ...urlsMateriales],
          ),
        ),
        evento: _evento(
          'TALLER: REPUESTOS RECIBIDOS EN BODEGA POR [${tecnico.nombre.toUpperCase()}] ($conformes/${items.length} conformes). '
          'Trasladados a taller. Evidencia de retiro: ${urlsHojaFirmada.length} foto(s) de hoja firmada y ${urlsMateriales.length} de materiales.',
          tecnico,
          ahora,
        ),
      );
    });
  }

  /// Consumo general: certifica también cada lote ya retirado que aún no tenga
  /// su certificación (los pendientes de recoger no se tocan).
  _Resultado validarMateriales({required String ticketId, required AutorCambio supervisor}) {
    final ahora = _ahora();
    return _guardar(ticketId, (actual) {
      if (!actual.puedeSupervisorValidarMateriales) {
        throw const CambioDespachoRechazado(
            'Hay repuestos en bodega aún. No puede validar hasta que el 100% de los repuestos requeridos hayan sido recibidos en el taller.');
      }
      bool porCertificar(OrdenRecepcionRepuestosEntity o) => o.estaCompletada && !o.validadoSupervisor;
      final lotes = [for (final o in actual.ordenesRecepcion) if (porCertificar(o)) o.id];
      return CambioTaller(
        ordenes: [
          for (final o in actual.ordenesRecepcion) porCertificar(o) ? _certificada(o, supervisor, ahora) : o,
        ],
        materialesValidados: (supervisor: supervisor.nombre, fecha: ahora),
        evento: _evento(
          'TALLER: CONFORMIDAD DE MATERIALES EN TALLER POR SUPERVISOR [${supervisor.nombre.toUpperCase()}]. 100% de repuestos recibidos.'
          '${lotes.isEmpty ? '' : ' Consumo general certificado. Lotes: ${lotes.join(', ')}.'}',
          supervisor,
          ahora,
        ),
      );
    });
  }

  _Resultado validarConsumoLote({
    required String ticketId,
    required String ordenId,
    required AutorCambio supervisor,
  }) {
    final ahora = _ahora();
    return _guardar(ticketId, (actual) {
      final orden = _orden(actual, ordenId);
      if (orden == null || !orden.estaCompletada) {
        throw CambioDespachoRechazado(
            'El lote $ordenId ya no está retirado${_por(orden?.anuladaPor)}. Actualice la pantalla.');
      }
      return CambioTaller(
        ordenes: _reemplazar(actual, _certificada(orden, supervisor, ahora)),
        materialesValidados: (supervisor: supervisor.nombre, fecha: ahora),
        evento: _evento(
          'TALLER: CONSUMO DE REPUESTOS CERTIFICADO POR SUPERVISOR [${supervisor.nombre.toUpperCase()}]. Lote $ordenId validado como instalado en máquina.',
          supervisor,
          ahora,
        ),
      );
    });
  }

  static String _por(String? nombre) => nombre == null || nombre.isEmpty ? '' : ' por $nombre';

  static OrdenRecepcionRepuestosEntity? _orden(TicketEntity t, String id) =>
      t.ordenesRecepcion.where((o) => o.id == id).firstOrNull;

  static List<OrdenRecepcionRepuestosEntity> _reemplazar(TicketEntity t, OrdenRecepcionRepuestosEntity nueva) =>
      [for (final o in t.ordenesRecepcion) o.id == nueva.id ? nueva : o];

  static OrdenRecepcionRepuestosEntity _certificada(
          OrdenRecepcionRepuestosEntity o, AutorCambio supervisor, DateTime ahora) =>
      o.copyWith(validadoSupervisor: true, fechaValidadoSupervisor: ahora, supervisorValida: supervisor.nombre);
}
