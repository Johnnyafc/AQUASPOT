import { onDocumentCreated, onDocumentUpdated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";
import * as nodemailer from "nodemailer";
import * as logger from "firebase-functions/logger";
import { onDocumentWritten } from "firebase-functions/v2/firestore"
import { defineSecret } from "firebase-functions/params";
import { atenderCambioTicket, rutaDeFoto, ServiciosActa } from "./acta_recepcion";
import { atenderCambioInforme } from "./informe_evaluacion";

admin.initializeApp();

// ============================================================================
// ⚙️ MOTOR SMTP CORPORATIVO (La clave vive en Secret Manager: SMTP_PASSWORD)
// ============================================================================
const claveSmtp = defineSecret("SMTP_PASSWORD");

// La clave solo se puede leer dentro de la función que la declara en `secrets`.
const crearTransporte = () => nodemailer.createTransport({
  host: 'smtp.zoho.com', // El host para cuentas corporativas de Zoho
  port: 465,
  secure: true, 
  auth: {
    user: "ingenieria2@aquaspot.ec", 
    pass: claveSmtp.value().trim()
  }
});

// ============================================================================
// 📱 MÓDULO 1: ALARMA DE ARRANQUE (NUEVO TICKET -> SUPERVISOR)
// ============================================================================
export const notificarNuevoTicket = onDocumentCreated(
  "tickets/{ticketId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const ticket = snap.data();

    // 2026-11-17: un ticket que solo cambió de código (migración REQ -> VENT)
    // no es un requerimiento nuevo: no se avisa. Los cambios de estado
    // posteriores sí notifican normalmente.
    if (ticket.migradoDesde) return;

    // ⚙️ EXTRACCIÓN Y NORMALIZACIÓN: El "equipo" define el "segmento"
    const segmentoDestino = segmentosDelTicket(ticket);

    await dispararAlarmaFiltroSegmento(
      ["supervisor"], // ⚙️ CALIBRADO A MINÚSCULAS EXACTAS
      segmentoDestino,
      "⚠️ Nuevo Requerimiento Ingresado",
      `Equipo: ${ticket.equipo} - Cliente: ${ticket.clienteId}`
    );
  }
);

// ============================================================================
// 📱 MÓDULO 2: ORQUESTADOR CENTRAL DE CAMBIOS DE ESTADO (ENRUTADOR)
// ============================================================================
export const enrutadorNotificacionesPush = onDocumentUpdated(
  "tickets/{ticketId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const ticketAntes = snap.before.data();
    const ticketAhora = snap.after.data();
    const estadoNuevo = ticketAhora.estadoActual;

    // Filtro de ruido: Cortocircuito si el estado físico no cambió
    if (ticketAntes.estadoActual === estadoNuevo) return;

    const ticketId = event.params.ticketId;
    const cliente = ticketAhora.clienteId;
    
    // ⚙️ EXTRACCIÓN Y NORMALIZACIÓN: El "equipo" define el "segmento"
    const equipo = ticketAhora.equipo || "indefinido";
    const segmentoDestino = segmentosDelTicket(ticketAhora);

    // ⚙️ MATRIZ DE CONMUTACIÓN LÓGICA (Routing Avanzado)
    switch (estadoNuevo) {
      
      case "recepcionFisica":
        // 🛒 Venta de Repuesto con asistencia técnica: no hay equipo que
        // recibir, el supervisor evalúa la venta.
        if (ticketAhora.tipoRequerimiento === "ventaRepuesto") {
          await dispararAlarmaFiltroSegmento(
            ["supervisor"],
            segmentoDestino,
            "🔧 Evaluación de Venta de Repuesto",
            `Hay una evaluación de venta de repuesto: Ticket #${ticketId} - ${cliente}.`
          );
          // 🔀 Compras en paralelo: repuestos conocidos sin stock (o fuera del
          // sistema) que Compras puede cotizar mientras se evalúa el resto.
          // Misma regla que RuteoVentaRepuestoService.requiereGestionCompras.
          const lineasVenta = Array.isArray(ticketAhora.lineasRepuestoVenta) ? ticketAhora.lineasRepuestoVenta : [];
          const pendientesCompras = lineasVenta.filter((l: any) =>
            l && !l.porDeterminar && !l.cotizadaPorCompras &&
            (l.existeEnSistema === false || (Number(l.stockDisponibleAlEvaluar) || 0) < (Number(l.cantidad) || 0))
          ).length;
          if (pendientesCompras > 0) {
            await dispararAlarmaFiltroSegmento(
              ["compras"],
              segmentoDestino,
              "🛒 Cotizar Repuesto (en paralelo)",
              `Ticket #${ticketId}: ${pendientesCompras} repuesto(s) sin stock para cotizar mientras se evalúa el resto.`
            );
          }
          break;
        }
        await dispararAlarmaFiltroSegmento(
          ["supervisor"], // ⚙️ CALIBRADO A MINÚSCULAS
          segmentoDestino, 
          "📦 Equipo en Recepción Física", 
          `El equipo ${equipo} de ${cliente} ha ingresado a recepción.`
        );
        break;

      case "cotizandoRepuesto":
        // 🛒 Venta de Repuesto sin stock suficiente: Compras debe cotizar.
        await dispararAlarmaFiltroSegmento(
          ["compras"],
          segmentoDestino,
          "🛒 Cotizar Repuesto",
          `Ticket #${ticketId}: Venta de repuesto sin stock. Adjunte la cotización.`
        );
        break;

      case "revisionGarantia":
        await dispararAlarmaFiltroSegmento(
          ["supervisor"], // ⚙️ CALIBRADO A MINÚSCULAS
          segmentoDestino, 
          "⚠️ Revisión de Garantía Solicitada", 
          `Ticket #${ticketId}: El equipo requiere evaluación de garantía.`
        );
        break;
        
      case "comercial":
        await dispararAlarmaFiltroSegmento(
          ["comercial"], 
          segmentoDestino, 
          "💲 Acción Comercial Requerida", 
          `Ticket #${ticketId} - Se requiere intervención del perfil comercial.`
        );
        break;

      case "cotizado":
        // 🧾 Venta de Repuesto que vuelve de Costos con los códigos creados:
        // Comercial ya puede registrar la OV.
        const codigosCreados = (Array.isArray(ticketAhora.lineasRepuestoVenta) ? ticketAhora.lineasRepuestoVenta : [])
          .some((l: any) => l && l.codigoCreadoPorCostos);
        if (ticketAhora.tipoRequerimiento === "ventaRepuesto" && ticketAntes.estadoActual === "costos" && codigosCreados) {
          await dispararAlarmaFiltroSegmento(
            ["comercial"],
            segmentoDestino,
            "🧾 Códigos de repuesto creados",
            `Ticket #${ticketId} - ${cliente}: Costos creó los códigos. Ya puede registrar la Orden de Venta.`
          );
          break;
        }
        // Estación de tránsito silenciosa (Sin alarma)
        return;

      case "costos":
        // 🧾 Venta de Repuesto: Costos solo crea los códigos de los repuestos
        // que no están en el sistema (aún no hay OV: Compras no interviene).
        // Misma regla que CreacionCodigosVentaService.requiereCreacionCodigos.
        const pendientesCodigo = (Array.isArray(ticketAhora.lineasRepuestoVenta) ? ticketAhora.lineasRepuestoVenta : [])
          .filter((l: any) => l && l.fichaCreacion && !l.codigoCreadoPorCostos).length;
        if (ticketAhora.tipoRequerimiento === "ventaRepuesto" && pendientesCodigo > 0) {
          await dispararAlarmaFiltroSegmento(
            ["costos"],
            segmentoDestino,
            "🧾 Crear códigos de repuesto",
            `Ticket #${ticketId} - ${cliente}: el cliente aceptó la proforma. Cree ${pendientesCodigo} código(s) de repuesto.`
          );
          break;
        }
        // 🛠️ Mantenimiento interno con todos sus repuestos SIN CÓDIGO: solo
        // Costos (crear los códigos); Compras aún no tiene nada.
        if (ticketAhora.tipoRequerimiento === "mantenimientoInterno") {
          const n = pendientesCodigoMantenimiento(ticketAhora);
          if (n > 0) {
            await dispararAlarmaFiltroSegmento(
              ["costos"],
              segmentoDestino,
              "🧾 Crear códigos de repuesto",
              `Ticket #${ticketId} - Mantenimiento interno: cree ${n} código(s) de repuesto (ver la ficha de cada uno).`
            );
          }
          break;
        }
        // 🚀 DISPARO DUAL: Dos actuadores independientes para distintos departamentos
        await dispararAlarmaFiltroSegmento(
          ["costos"], 
          segmentoDestino, 
          "📊 Análisis de Proyecto Requerido", 
          `Ticket #${ticketId}: Es necesario generar el proyecto de costos.`
        );
        await dispararAlarmaFiltroSegmento(
          ["compras"], 
          segmentoDestino, 
          "🛒 Cotización de Requerimiento", 
          `Ticket #${ticketId}: Ya puede cotizar los repuestos requeridos.`
        );
        break;

      case "compras": {
        await dispararAlarmaFiltroSegmento(
          ["compras"], 
          segmentoDestino, 
          "🛍️ Ejecutar Compra", 
          `Ticket #${ticketId}: Realice la compra y suba la Orden de Compra al sistema.`
        );
        // 🛠️ Mantenimiento interno: los repuestos SIN CÓDIGO esperan en
        // Costos en paralelo (solo al llegar desde la evaluación).
        const nSinCodigo = pendientesCodigoMantenimiento(ticketAhora);
        if (ticketAhora.tipoRequerimiento === "mantenimientoInterno" && ticketAntes.estadoActual !== "costos" && nSinCodigo > 0) {
          await dispararAlarmaFiltroSegmento(
            ["costos"],
            segmentoDestino,
            "🧾 Crear códigos de repuesto",
            `Ticket #${ticketId} - Mantenimiento interno: cree ${nSinCodigo} código(s) de repuesto (ver la ficha de cada uno).`
          );
        }
        break;
      }

      case "bodega": {
        // 📦 Requerimientos SIN ítems de despacho (antiguos / validación
        // simple): llegan "de golpe" a Bodega -> un solo aviso.
        // Los que sí tienen ítems ya se avisan por cada llegada parcial
        // (ver notificarRepuestosDisponiblesBodega), así no hay doble aviso.
        const items = Array.isArray(ticketAhora.itemsDespachoBodega) ? ticketAhora.itemsDespachoBodega : [];
        const repuestosTaller = Array.isArray(ticketAhora.evaluacionTecnica?.repuestosTaller)
          ? ticketAhora.evaluacionTecnica.repuestosTaller
          : [];
        if (items.length === 0 && repuestosTaller.length === 0) {
          await dispararAlarmaFiltroSegmento(
            ["bodega"],
            segmentoDestino,
            "📦 Requerimiento en Bodega",
            `Ticket #${ticketId} listo para despacho.`
          );
          return;
        }
        // 🛠️ Mantenimiento interno que pasa DIRECTO de la evaluación a Bodega
        // (todo con stock o "No requiere compras"): nadie lo valida en
        // Compras, así que no hay aviso por llegada parcial.
        if (ticketAhora.tipoRequerimiento === "mantenimientoInterno" && ticketAntes.estadoActual === "recepcionFisica") {
          await dispararAlarmaFiltroSegmento(
            ["bodega"],
            segmentoDestino,
            "📦 Mantenimiento interno listo para picking",
            `Ticket #${ticketId}: todos los repuestos están en bodega. Inicie el picking.`
          );
        }
        return;
      }

      case "procesoTrabajo":
        await dispararAlarmaFiltroSegmento(
          ["supervisor"], // ⚙️ CALIBRADO A MINÚSCULAS
          segmentoDestino, 
          "⚙️ Trabajo Liberado", 
          `Todo listo en bodega. Puede iniciar el trabajo en el ticket #${ticketId}.`
        );
        break;

      case "validacionFacturacion":
        await dispararAlarmaFiltroSegmento(
          ["comercial"], 
          segmentoDestino, 
          "🧾 Revisión de Facturas", 
          `Ticket #${ticketId}: Realice la revisión de facturas impagas del cliente.`
        );
        break;

      case "entrega":
        // 🛒 Venta de Repuesto: Bodega finalizó el picking, los repuestos ya
        // están listos para que el cliente los retire.
        if (ticketAhora.tipoRequerimiento === "ventaRepuesto") {
          await dispararAlarmaFiltroSegmento(
            ["comercial"],
            segmentoDestino,
            "📦 Repuestos listos para retirar en Bodega",
            `Ticket #${ticketId} - ${cliente}: picking finalizado. Los repuestos solicitados están listos para retiro.`
          );
          break;
        }
        return;

      case "finalizado":
      case "anulado":
      default:
        // Estados inactivos / silenciosos
        return; 
    }
  }
);

// ============================================================================
// 📦 MÓDULO 2.1: LLEGADAS PARCIALES DE REPUESTOS -> BODEGA
// Cada vez que Compras valida repuestos NUEVOS (aumenta la cantidad de ítems
// con validadoPorCompras = true), avisa a Bodega cuáles llegaron. No depende
// de un cambio de estado (el ticket puede seguir en Compras), por eso es una
// función aparte del enrutador.
// ============================================================================
export const notificarRepuestosDisponiblesBodega = onDocumentUpdated(
  "tickets/{ticketId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const antes = snap.before.data();
    const ahora = snap.after.data();
    if (!antes || !ahora) return;

    // Un picking de Bodega también guarda itemsDespachoBodega (y marca como
    // habilitados los repuestos con stock): no es una validación de Compras.
    const pickingsAntes = Array.isArray(antes.historialDespachos) ? antes.historialDespachos.length : 0;
    const pickingsAhora = Array.isArray(ahora.historialDespachos) ? ahora.historialDespachos.length : 0;
    if (pickingsAhora > pickingsAntes) return;

    const itemsAntes: any[] = Array.isArray(antes.itemsDespachoBodega) ? antes.itemsDespachoBodega : [];
    const itemsAhora: any[] = Array.isArray(ahora.itemsDespachoBodega) ? ahora.itemsDespachoBodega : [];

    // Solo cuenta lo que validó Compras: Compras siempre registra
    // fechaValidadoCompras; Bodega (picking o sincronización de stock) solo
    // marca validadoPorCompras para los repuestos con stock, sin fecha.
    const validadosAntes = new Set(
      itemsAntes
        .filter((i) => i?.validadoPorCompras === true && i?.fechaValidadoCompras)
        .map((i) => String(i.codigo ?? ""))
    );
    const nuevos = itemsAhora.filter(
      (i) =>
        i?.validadoPorCompras === true &&
        !!i?.fechaValidadoCompras &&
        !validadosAntes.has(String(i.codigo ?? ""))
    );
    if (nuevos.length === 0) return; // Guardado sin validaciones nuevas: sin aviso.

    const ticketId = event.params.ticketId;
    const segmentoDestino = segmentosDelTicket(ahora);
    const codigos = nuevos.map((i) => i.codigo).filter((c) => !!c).join(", ");

    await dispararAlarmaFiltroSegmento(
      ["bodega"],
      segmentoDestino,
      "📦 Repuestos disponibles para hacer picking",
      `Ticket #${ticketId}: Compras validó ${nuevos.length} repuesto(s) listos para picking: ${codigos}`
    );
  }
);

// ============================================================================
// 📦 MÓDULO 2.2: PICKING PARCIAL LISTO -> PROCESO DE TRABAJO
// Cada vez que Bodega confirma un picking (se agrega un registro nuevo a
// historialDespachos), avisa al supervisor del equipo que ya puede enviar a
// un técnico a retirar esos repuestos.
// ============================================================================
export const notificarPickingListoParaRetiro = onDocumentUpdated(
  "tickets/{ticketId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const antes = snap.before.data();
    const ahora = snap.after.data();
    if (!antes || !ahora) return;

    const despachosAntes: any[] = Array.isArray(antes.historialDespachos) ? antes.historialDespachos : [];
    const despachosAhora: any[] = Array.isArray(ahora.historialDespachos) ? ahora.historialDespachos : [];

    const idsAntes = new Set(despachosAntes.map((d) => String(d?.id ?? "")));
    const nuevos = despachosAhora.filter((d) => !idsAntes.has(String(d?.id ?? "")));
    if (nuevos.length === 0) return; // Sin pickings nuevos: sin aviso.

    const ticketId = event.params.ticketId;
    const segmentoDestino = segmentosDelTicket(ahora);

    for (const picking of nuevos) {
      const items: any[] = Array.isArray(picking?.items) ? picking.items : [];
      const codigo = String(picking?.id ?? "").replace(`${ticketId}-`, "");
      await dispararAlarmaFiltroSegmento(
        ["supervisor"],
        segmentoDestino,
        "🛠️ Repuestos listos para retiro",
        `Ticket #${ticketId} · ${codigo}: ${items.length} repuesto(s) listos en Bodega. Puede enviar a un técnico a retirarlos.`
      );
    }
  }
);

// ============================================================================
// ⚙️ SUBRUTINA DE EJECUCIÓN (FILTRO LÓGICO Y BOMBA MULTICAST)
// ============================================================================
/**
 * Repuestos SIN CÓDIGO de un mantenimiento interno que esperan que Costos
 * cree su código (misma regla que CreacionCodigosMantenimientoService.indicesPendientes).
 */
function pendientesCodigoMantenimiento(ticket: any): number {
  const lista = Array.isArray(ticket?.mantenimientoInterno?.repuestosPorCodificar)
    ? ticket.mantenimientoInterno.repuestosPorCodificar
    : [];
  return lista.filter((r: any) => r && !(typeof r.codigoCreado === "string" && r.codigoCreado.trim() !== "")).length;
}

// ============================================================================
// 👥 SEGMENTOS QUE RECIBEN EL AVISO DE UN TICKET
// Misma regla que lib/features/tickets/domain/services/
// visibilidad_segmento_service.dart (si cambia allá, cambia aquí):
// - Requerimientos: el segmento de su equipo.
// - OT (mantenimiento interno): contador → contador; cosechadora →
//   cosechadora y caracol; el resto (caracol, bomba de transferencia,
//   vehículo, aire acondicionado, herramientas) → caracol.
// ============================================================================
function segmentosDelTicket(ticket: any): string[] {
  const equipo = String(ticket?.equipo || "indefinido").toLowerCase().trim();
  if (ticket?.tipoRequerimiento !== "mantenimientoInterno") {
    if (
      equipo === "bombatransferencia" ||
      equipo === "bomba de transferencia" ||
      equipo === "bomba_transferencia"
    ) {
      return ["cosechadora"];
    }
    return [equipo];
  }
  const tipo = ticket?.mantenimientoInterno?.tipoActivo;
  if (tipo === "contador") return ["contador"];
  if (tipo === "cosechadora") return ["cosechadora", "caracol"];
  return ["caracol"];
}

async function dispararAlarmaFiltroSegmento(
  rolesDestino: string[], 
  segmentosTicket: string[], 
  titulo: string, 
  cuerpo: string
) {
  try {
    // 🔌 BYPASS MAESTRO: Forzamos la inclusión del rol administrador en todas las consultas.
    // Usamos Set para evitar duplicados en la matriz por si acaso.
    // OJO: Asumo que su rol se guarda como "admin" (minúsculas) o "ADMIN".
    const rolesConAdmin = [...new Set([...rolesDestino, "admin", "ADMIN"])];

    // 1. Recolección primaria: Traemos los roles requeridos + Administradores
    const querySnapshot = await admin.firestore()
      .collection("usuarios")
      .where("rol", "in", rolesConAdmin)
      .get();

    let tokensDestino: string[] = [];

    // 2. Filtro Secundario en RAM (Compuerta OR Exclusiva)
    querySnapshot.forEach((doc) => {
      const usuario = doc.data();
      const segmentoUsuario = usuario.segmento || "ninguno";
      
      // Normalizamos el rol para blindar el circuito contra errores de tipeo
      const rolUsuario = (usuario.rol || "indefinido").toLowerCase();

      // 🧠 Lógica de enclavamiento actualizada: 
      // ¿Es administrador (llave maestra global) O su segmento coincide?
      const tieneAccesoAlSegmento = (
        rolUsuario === "admin" || 
        segmentoUsuario === "general" || 
        segmentoUsuario === "ninguno" || 
        segmentosTicket.includes(segmentoUsuario)
      );

      if (tieneAccesoAlSegmento && usuario.fcmTokens && Array.isArray(usuario.fcmTokens)) {
        tokensDestino = tokensDestino.concat(usuario.fcmTokens);
      }
    });

    // 3. Disparo del cañón FCM con soporte híbrido (Móvil + WebPush)
    if (tokensDestino.length > 0) {
      const payload = {
        notification: {
          title: titulo,
          body: cuerpo,
        },
        webpush: {
          notification: {
            title: titulo,
            body: cuerpo,
            icon: '/icons/Icon-192.png',
            requireInteraction: true,
          },
        },
        android: {
          priority: 'high' as const,
          notification: {
            channelId: 'canal_alta_prioridad',
            sound: 'default',
          },
        },
        tokens: tokensDestino, 
      };

      const response = await admin.messaging().sendEachForMulticast(payload);
      logger.info(`✅ Alerta [${titulo}] enviada a ${tokensDestino.length} terminales. Fallos: ${response.failureCount}`);
      
      if (response.failureCount > 0) {
        response.responses.forEach((resp, idx) => {
          if (!resp.success) {
            logger.error(`❌ Token inválido en índice ${idx}:`, resp.error);
          }
        });
      }
    } else {
      logger.warn(`⚠️ No se encontraron tokens activos para Rol: ${rolesConAdmin} | Seg: ${segmentosTicket.join(", ")}`);
    }
  } catch (error) {
    logger.error("💥 Falla crítica en la subrutina Multicast FCM:", error);
  }
}

// ============================================================================
// ✉️ MÓDULO 3: ACTA DE RECEPCIÓN AL CLIENTE (EMAIL SMTP)
// ============================================================================
export const orquestadorNotificacionesTicket = onDocumentWritten(
  { document: "tickets/{ticketId}", secrets: [claveSmtp] },
  async (event) => {
    const snap = event.data;
    
    // 1. HARD INTERLOCK: Cortamos circuito si no hay datos o es un Delete
    if (!snap || !snap.after.exists) return;

    const docAfter = snap.after.data() as any;
    const docBefore = snap.before.exists ? snap.before.data() as any : null;

    // 2026-11-17: la CREACIÓN de un ticket que solo cambió de código
    // (migración REQ -> VENT) no es un cambio de estado: no se notifica.
    // Desde su siguiente cambio de estado (el documento ya existe) todo
    // notifica normalmente.
    if (!docBefore && docAfter.migradoDesde) return;

    const estadoNuevo = docAfter.estadoActual;
    const estadoAnterior = docBefore ? docBefore.estadoActual : null;
    
    // ⚠️ FILTRO DE RUIDO: Si el estado físico no cambió, abortamos.
    if (estadoNuevo === estadoAnterior) return;

    const emailCliente = docAfter.emailContacto;
    const nombreContacto = docAfter.nombreContacto || "Cliente";
    const ticketId = event.params.ticketId;

    if (!emailCliente) {
      logger.warn(`[Ticket ${ticketId}] Operación abortada: El equipo no tiene correo asociado.`);
      return;
    }

    // ⚙️ SENSOR DE UBICACIÓN GLOBAL
    // Lo sacamos al bus principal para que toda la máquina de estados sepa dónde estamos
    const lugarAtencion = (docAfter.lugarAtencion || "taller").toLowerCase();

    // =========================================================
    // 🔀 MÁQUINA DE ESTADOS (Enrutador Principal)
    // =========================================================

    try {
      const transporter = crearTransporte();

      // 🟢 ESTADO A: INGRESO / RECEPCIÓN
      if (estadoNuevo === "recepcionFisica") {
        // 🛒 Venta de Repuesto: no se envía acuse de recepción al cliente.
        if (docAfter.tipoRequerimiento === "ventaRepuesto") {
          logger.info(`[Ticket ${ticketId}] Venta de repuesto en evaluación: sin correo de recepción.`);
          return;
        }
        
        // Rama 1: Operación en Campo
        if (lugarAtencion === "campo") {
          logger.info(`Despachando telemetría de RECEPCIÓN EN CAMPO para ticket ${ticketId}`);
          await transporter.sendMail({
            from: '"Soporte Técnico" <ingenieria2@aquaspot.ec>',
            to: emailCliente,
            subject: `📅 Requerimiento de Visita en Campo - Ticket #${ticketId}`,
            html: _generarPlantillaRecepcionCampo(nombreContacto, ticketId, docAfter)
          });
          return;
        } 
                
        // Rama 2: Operación en Taller
        const urlPdf = docAfter.pdfActaUrl;
        if (!urlPdf) {
          logger.warn(`[Ticket ${ticketId}] Sin PDF de acta. Cortando transmisión para recepción en taller.`);
          return;
        }

        logger.info(`Despachando telemetría de RECEPCIÓN EN TALLER para ticket ${ticketId}`);
        await transporter.sendMail({
          from: '"Soporte Técnico" <ingenieria2@aquaspot.ec>',
          to: emailCliente,
          subject: `Acuse de Recepción Técnica - Ticket #${ticketId}`,
          html: _generarPlantillaRecepcion(nombreContacto, urlPdf, docAfter) 
        });
        return;
      }

      // 🛒 VENTA DE REPUESTO FINALIZADA (guía y factura subidas): el cliente
      // ya retiró sus repuestos → correo de agradecimiento (no el de "equipo listo").
      if (docAfter.tipoRequerimiento === "ventaRepuesto") {
        if (estadoNuevo === "finalizado" && estadoAnterior !== "finalizado") {
          logger.info(`Despachando agradecimiento por RETIRO DE REPUESTOS para ticket ${ticketId}`);
          await transporter.sendMail({
            from: '"Soporte Técnico" <ingenieria2@aquaspot.ec>',
            to: emailCliente,
            subject: `✅ Gracias por su compra - Repuestos retirados - Ticket #${ticketId}`,
            html: _generarPlantillaVentaRetirada(nombreContacto, ticketId, docAfter)
          });
        }
        return;
      }

      // 🔵 ESTADO B: FINALIZACIÓN DEL TRABAJO TÉCNICO (Compuertas Lógicas)
      
      // Condición 1 (CAMPO): Dispara al pasar de Trabajo a Facturación
      const esFinDeCampo = lugarAtencion === "campo" && 
                           estadoAnterior === "procesoTrabajo" && 
                           estadoNuevo === "validacionFacturacion";

      // Condición 2 (TALLER): Dispara al llegar al estado Finalizado
      const esFinDeTaller = lugarAtencion !== "campo" && 
                            estadoNuevo === "finalizado" && 
                            estadoAnterior !== "finalizado";

      // ⚡ DISPARADOR UNIFICADO
      if (esFinDeCampo || esFinDeTaller) {
        logger.info(`Despachando telemetría de FINALIZACIÓN para ticket ${ticketId} (Modo: ${lugarAtencion})`);
        
        // Ajuste dinámico del asunto del correo según el entorno
        const asuntoCorreo = lugarAtencion === "campo" 
            ? `✅ Trabajo Técnico Concluido - Ticket #${ticketId}` 
            : `✅ Equipo Listo para Retiro / Despacho - Ticket #${ticketId}`;

        await transporter.sendMail({
          from: '"Soporte Técnico" <ingenieria2@aquaspot.ec>',
          to: emailCliente,
          subject: asuntoCorreo,
          html: _generarPlantillaFinalizado(nombreContacto, ticketId, docAfter)
        });
        return;
      }

    } catch (error) {
      logger.error(`💥 Falla crítica en el actuador SMTP para el ticket ${ticketId}:`, error);
    }
  }
);

function _generarPlantillaRecepcionCampo(nombre: string, ticketId: string, datos: any): string {
  const equipo = datos.equipo || "No especificado";
  const problema = datos.fallaReportada || "Inspección general";
  const sede = datos.sede || "Ubicación pendiente";

  return `
    <div style="font-family: Arial, sans-serif; color: #333; max-width: 600px; margin: auto; border: 1px solid #ddd; border-radius: 8px;">
        <div style="background-color: #E67E22; padding: 20px; text-align: center;">
            <h2 style="color: white; margin: 0;">🚜 Requerimiento de Visita Técnica</h2>
        </div>
        <div style="padding: 30px;">
            <p>Estimado/a <strong>${nombre}</strong>,</p>
            <p>Hemos recibido correctamente su solicitud de asistencia técnica en campo. Se ha generado el ticket de servicio <strong>#${ticketId}</strong>.</p>
            
            <div style="background-color: #f9f9f9; padding: 15px; border-left: 4px solid #E67E22; margin: 20px 0;">
                <p style="margin: 5px 0;"><strong>Sede / Ubicación:</strong> ${sede}</p>
                <p style="margin: 5px 0;"><strong>Equipo:</strong> ${equipo}</p>
                <p style="margin: 5px 0;"><strong>Motivo de Visita:</strong> ${problema}</p>
            </div>

            <p>Nuestro equipo de ingeniería se pondrá en contacto a la brevedad para coordinar la fecha y hora exacta de la movilización de nuestros técnicos a sus instalaciones.</p>
            
            <hr style="border: none; border-top: 1px solid #eee; margin: 30px 0;">
            <p style="font-size: 12px; color: #777; text-align: center;">Atentamente,<br>Departamento de Operaciones en Campo</p>
        </div>
    </div>
  `;
}


function _generarPlantillaRecepcion(nombre: string, urlPdf: string, datos: any): string {
  // ⚙️ Extracción segura de telemetría
  const equipo = datos.equipo || "No especificado";
  const serie = datos.numeroSerie || "N/A";
  const marca = datos.marca || "N/a"
  const motivo = datos.fallaReportada || "Inspección general";

  return `
    <div style="font-family: Arial, sans-serif; color: #333; max-width: 600px; margin: auto; border: 1px solid #ddd; border-radius: 8px;">
        <div style="background-color: #005A9C; padding: 20px; text-align: center;">
            <h2 style="color: white; margin: 0;">Confirmación de Ingreso</h2>
        </div>
        <div style="padding: 30px;">
            <p>Estimado/a <strong>${nombre}</strong>,</p>
            <p>Le notificamos de manera oficial que su equipo ha sido ingresado a nuestro taller para su inspección técnica.</p>
            
            <div style="background-color: #f9f9f9; padding: 15px; border-left: 4px solid #005A9C; margin: 20px 0;">
                <p style="margin: 5px 0;"><strong>Equipo:</strong> ${equipo}</p>
                <p style="margin: 5px 0;"><strong>Número de Serie:</strong> ${serie}</p>
                <p style="margin: 5px 0;"><strong>Marca:</strong> ${marca}</p>
                <p style="margin: 5px 0;"><strong>Motivo de Ingreso:</strong> ${motivo}</p>
            </div>

            <div style="text-align: center; margin: 40px 0;">
                <a href="${urlPdf}" style="background-color: #005A9C; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-weight: bold;">
                    📄 Descargar Acta PDF
                </a>
            </div>
            
            <hr style="border: none; border-top: 1px solid #eee; margin: 30px 0;">
            <p style="font-size: 12px; color: #777; text-align: center;">Atentamente,<br>Departamento de Soporte Técnico</p>
        </div>
    </div>
  `;
}

function _generarPlantillaVentaRetirada(nombre: string, ticketId: string, datos: any): string {
  const lineas: any[] = Array.isArray(datos.lineasRepuestoVenta) ? datos.lineasRepuestoVenta : [];
  const filas = lineas.map((l: any) => `
                <tr>
                    <td style="padding: 8px; border-bottom: 1px solid #eee;">${l.codigo || "-"}</td>
                    <td style="padding: 8px; border-bottom: 1px solid #eee;">${l.descripcion || l.descripcionCliente || "-"}</td>
                    <td style="padding: 8px; border-bottom: 1px solid #eee; text-align: right;">${l.cantidad ?? ""} ${l.unidad || ""}</td>
                </tr>`).join("");

  return `
    <div style="font-family: Arial, sans-serif; color: #333; max-width: 600px; margin: auto; border: 1px solid #ddd; border-radius: 8px;">
        <div style="background-color: #28a745; padding: 20px; text-align: center;">
            <h2 style="color: white; margin: 0;">✅ ¡Gracias por su compra!</h2>
        </div>
        <div style="padding: 30px;">
            <p>Estimado/a <strong>${nombre}</strong>,</p>
            <p>Le confirmamos que los repuestos de su requerimiento <strong>#${ticketId}</strong> fueron retirados y su pedido ha sido completado.</p>
            ${filas ? `
            <h3 style="border-bottom: 2px solid #28a745; padding-bottom: 5px; margin-top: 30px;">Repuestos entregados</h3>
            <table style="width: 100%; border-collapse: collapse; margin-bottom: 20px;">
                <tr>
                    <th style="padding: 8px; text-align: left; border-bottom: 2px solid #ddd;">Código</th>
                    <th style="padding: 8px; text-align: left; border-bottom: 2px solid #ddd;">Descripción</th>
                    <th style="padding: 8px; text-align: right; border-bottom: 2px solid #ddd;">Cantidad</th>
                </tr>${filas}
            </table>` : ""}
            <p style="font-size: 15px; text-align: center; margin-top: 30px;">
                Agradecemos su confianza en <strong>Aquaspot</strong>. Quedamos a su disposición para cualquier requerimiento adicional.
            </p>
            <hr style="border: none; border-top: 1px solid #eee; margin: 30px 0;">
            <p style="font-size: 12px; color: #777; text-align: center;">Atentamente,<br>Departamento de Postventa</p>
        </div>
    </div>
  `;
}

function _generarPlantillaFinalizado(nombre: string, ticketId: string, datos: any): string {
  // Extracción segura para evitar "undefined" en la vista del cliente
  const equipo = datos.equipo || "No especificado";
  const marca = datos.marca || "No especificada";
  const serie = datos.numeroSerie || "N/A";
  const falla = datos.fallaReportada || "N/A";
  const lugar = datos.lugarAtencion?.toUpperCase() || "TALLER";

  return `
    <div style="font-family: Arial, sans-serif; color: #333; max-width: 600px; margin: auto; border: 1px solid #ddd; border-radius: 8px;">
        <div style="background-color: #28a745; padding: 20px; text-align: center;">
            <h2 style="color: white; margin: 0;">🛠️ Su equipo está listo</h2>
        </div>
        <div style="padding: 30px;">
            <p>Estimado/a <strong>${nombre}</strong>,</p>
            <p>Nos complace informarle que los trabajos de mantenimiento para el ticket <strong>#${ticketId}</strong> han concluido exitosamente.</p>
            
            <h3 style="border-bottom: 2px solid #28a745; padding-bottom: 5px; margin-top: 30px;">Resumen Técnico</h3>
            <table style="width: 100%; border-collapse: collapse; margin-bottom: 20px;">
                <tr>
                    <td style="padding: 10px; border-bottom: 1px solid #eee; width: 35%;"><strong>Equipo:</strong></td>
                    <td style="padding: 10px; border-bottom: 1px solid #eee;">${equipo}</td>
                </tr>
                <tr>
                    <td style="padding: 10px; border-bottom: 1px solid #eee;"><strong>Marca:</strong></td>
                    <td style="padding: 10px; border-bottom: 1px solid #eee;">${marca}</td>
                </tr>
                <tr>
                    <td style="padding: 10px; border-bottom: 1px solid #eee;"><strong>Número de Serie:</strong></td>
                    <td style="padding: 10px; border-bottom: 1px solid #eee;">${serie}</td>
                </tr>
                <tr>
                    <td style="padding: 10px; border-bottom: 1px solid #eee;"><strong>Falla Reportada:</strong></td>
                    <td style="padding: 10px; border-bottom: 1px solid #eee;">${falla}</td>
                </tr>
            </table>

            <p style="font-size: 15px; text-align: center; margin-top: 30px;">
                Su equipo se encuentra en <strong>${lugar}</strong> y está listo para ser despachado o retirado.
            </p>
            
            <hr style="border: none; border-top: 1px solid #eee; margin: 30px 0;">
            <p style="font-size: 12px; color: #777; text-align: center;">Atentamente,<br>Departamento de Ingeniería</p>
        </div>
    </div>
  `;
}

// Avisos push del circuito de maquinaria (ver maquinaria_avisos.ts).
export {
  notificarMovimientoMaquinariaNuevo,
  notificarMovimientoMaquinariaActualizado,
  notificarDisponibilidadActivo,
} from "./maquinaria_avisos";

// ============================================================================
// 📄 Acta de recepción en el servidor (ver acta_recepcion.ts). Solo actúa si
// la app pidió el acta (`solicitudActa`); si no, termina sin hacer nada.
// ============================================================================
const PESO_MAXIMO_FOTO = 30 * 1024 * 1024;

/** Lo que comparten el acta y el informe técnico. */
const serviciosTicket: Pick<ServiciosActa, "transaccion" | "descargarFoto" | "avisar"> = {
  transaccion: (ticketId, decidir) => admin.firestore().runTransaction(async (tx) => {
    const refTicket = admin.firestore().collection("tickets").doc(ticketId);
    const actual = (await tx.get(refTicket)).data();
    const cambios = actual ? decidir(actual) : null;
    if (cambios) tx.update(refTicket, cambios);
    return cambios;
  }),
  descargarFoto: async (ticketId, url) => {
    const bucket = admin.storage().bucket();
    const archivo = bucket.file(rutaDeFoto(url, bucket.name, ticketId));
    const [datos] = await archivo.getMetadata();
    if (Number(datos.size) > PESO_MAXIMO_FOTO) throw new Error("foto demasiado pesada");
    return (await archivo.download())[0];
  },
  avisar: (mensaje, error) => logger.warn(mensaje, error),
};

/** Guarda el PDF en Storage y devuelve su enlace de descarga. */
async function subirPdf(ruta: string, pdf: Buffer, token: string): Promise<string> {
  const bucket = admin.storage().bucket();
  await bucket.file(ruta).save(pdf, {
    resumable: false,
    metadata: { contentType: "application/pdf", metadata: { firebaseStorageDownloadTokens: token } },
  });
  const emulador = process.env.FIREBASE_STORAGE_EMULATOR_HOST;
  const base = emulador ? `http://${emulador}` : "https://firebasestorage.googleapis.com";
  return `${base}/v0/b/${bucket.name}/o/${encodeURIComponent(ruta)}?alt=media&token=${token}`;
}

export const generarActaRecepcion = onDocumentWritten(
  {
    document: "tickets/{ticketId}",
    secrets: [claveSmtp],
    memory: "1GiB",
    timeoutSeconds: 180,
    concurrency: 5,
  },
  async (event) => {
    await atenderCambioTicket(event.params.ticketId, event.data?.before.data(), event.data?.after.data(), {
      ...serviciosTicket,
      subirActa: (ticketId, pdf, token) => subirPdf(`actas_recepcion/acta_${ticketId}.pdf`, pdf, token),
      enviarCorreo: async (ticketId, urlPdf, ticket) => {
        await crearTransporte().sendMail({
          from: '"Soporte Técnico" <ingenieria2@aquaspot.ec>',
          to: ticket.emailContacto,
          subject: `Acuse de Recepción Técnica - Ticket #${ticketId}`,
          html: _generarPlantillaRecepcion(ticket.nombreContacto || "Cliente", urlPdf, ticket),
        });
      },
    });
  }
);

// ============================================================================
// 📄 Informe técnico y Orden de trabajo en el servidor (informe_evaluacion.ts).
// Solo actúa si la app lo pidió (`solicitudInforme`). No envía nada.
// ============================================================================
export const generarInformeEvaluacion = onDocumentWritten(
  { document: "tickets/{ticketId}", memory: "1GiB", timeoutSeconds: 180, concurrency: 5 },
  async (event) => {
    await atenderCambioInforme(event.params.ticketId, event.data?.before.data(), event.data?.after.data(), {
      ...serviciosTicket,
      subirInforme: (ticketId, pdf, solicitud, token) => subirPdf(
        `tickets/${ticketId}/evaluaciones/generales/Informe_Tecnico_${ticketId}_${solicitud}.pdf`, pdf, token),
    });
  }
);
