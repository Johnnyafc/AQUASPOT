// ============================================================================
// 🚜 AVISOS PUSH DE MAQUINARIA
// Cada paso del circuito de maquinaria avisa a quien debe actuar:
//  - Salida registrada            -> al operador que debe recibir.
//  - Retorno registrado           -> al técnico que debe recibir.
//  - Recepción confirmada         -> a quien entregó (reporta).
//  - Discrepancia reportada       -> a los supervisores (y al admin).
//  - Discrepancia validada/rechazada -> a quien la reportó y a quien entregó.
//  - Disponibilidad cambiada      -> a técnicos y operadores.
// La decisión de qué avisar está en funciones puras (avisosDeMovimientoNuevo,
// avisosDeMovimientoActualizado, avisoDeDisponibilidad); el envío usa los
// fcmTokens de `usuarios` igual que el resto de avisos.
// ============================================================================
import { onDocumentCreated, onDocumentUpdated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";

export interface AvisoMaquinaria {
  uids: string[]; // usuarios concretos (id del documento en `usuarios`)
  roles: string[]; // roles completos (el admin siempre se incluye al enviar)
  titulo: string;
  cuerpo: string;
}

const textoActivos = (m: any): string => {
  const a = m?.activos ?? {};
  const partes: string[] = [];
  if (a.serieMaquina) partes.push(`Máquina ${a.serieMaquina}`);
  if (a.serieCaracol) partes.push(`Caracol ${a.serieCaracol}`);
  if (a.serieContador) partes.push(`Contador ${a.serieContador}`);
  return partes.join(", ") || "sin activos";
};

const sinVacios = (xs: any[]): string[] => [...new Set(xs.map((x) => String(x ?? "")).filter((x) => x !== ""))];

/** Movimiento recién creado: avisa a quien debe recibir. */
export function avisosDeMovimientoNuevo(m: any): AvisoMaquinaria[] {
  const recibeUid = m?.recibe?.uid ?? m?.recibeUid;
  if (!recibeUid) return [];
  const esRetorno = m?.tipo === "retorno";
  return [
    {
      uids: sinVacios([recibeUid]),
      roles: [],
      titulo: esRetorno ? "↩️ Retorno por recibir" : "🚜 Recepción pendiente",
      cuerpo: `${m?.codigo ?? "Movimiento"} · ${textoActivos(m)} · ${m?.camaronera ?? ""}. Confirma la recepción en la app.`,
    },
  ];
}

/** Cambios de un movimiento ya creado (confirmación y discrepancia). */
export function avisosDeMovimientoActualizado(antes: any, ahora: any): AvisoMaquinaria[] {
  const avisos: AvisoMaquinaria[] = [];
  const codigo = ahora?.codigo ?? "Movimiento";

  // Recepción confirmada -> a quien entregó.
  if (antes?.confirmacion?.confirmada !== true && ahora?.confirmacion?.confirmada === true) {
    const quien = ahora?.confirmacion?.porNombre ?? "Quien recibe";
    const enNombreDe = ahora?.confirmacion?.enNombreDeNombre;
    avisos.push({
      uids: sinVacios([ahora?.reporta?.uid]),
      roles: [],
      titulo: "✅ Recepción confirmada",
      cuerpo: `${codigo}: ${quien}${enNombreDe ? ` (en nombre de ${enNombreDe})` : ""} confirmó la recepción de ${textoActivos(ahora)}.`,
    });
  }

  // Discrepancia nueva -> a los supervisores (el admin se suma al enviar).
  if (!antes?.discrepancia && ahora?.discrepancia) {
    const d = ahora.discrepancia;
    const ots = otsDe(d);
    const detalle = ots.length
      ? `OT ${ots.map((o) => o.ticketId).join(", ")}: valídalas en la app.`
      : "Solo accesorios (sin OT): revísala en la app.";
    avisos.push({
      uids: [],
      roles: ["supervisor"],
      titulo: "⚠️ Discrepancia en una recepción",
      cuerpo: `${[codigo, ots.map((o) => o.serie).join(", ")].filter((p) => p).join(" · ")}: ${d?.porNombre ?? "Quien recibe"} no está de acuerdo con lo revisado. ${detalle}`,
    });
  }

  // Discrepancia resuelta -> a quien la reportó y a quien entregó.
  const estadoAntes = antes?.discrepancia?.estado;
  const estadoAhora = ahora?.discrepancia?.estado;
  if (estadoAntes === "pendiente" && (estadoAhora === "validada" || estadoAhora === "rechazada")) {
    const d = ahora.discrepancia;
    const validada = estadoAhora === "validada";
    const ots = otsDe(d);
    const codigos = (estado: string) =>
      ots.filter((o) => o.estado === estado).map((o) => o.ticketId).join(", ");
    const siguen = codigos("validada");
    const anuladas = codigos("rechazada");
    const partes = [
      siguen ? `la OT ${siguen} sigue su curso` : "",
      anuladas ? `se anuló la OT ${anuladas}` : "",
    ].filter((p) => p);
    const resultado = partes.length ? ` (${partes.join("; ")})` : "";
    avisos.push({
      uids: sinVacios([d?.porUid, ahora?.reporta?.uid]),
      roles: [],
      titulo: validada ? "✅ Discrepancia validada" : "❌ Discrepancia rechazada",
      cuerpo: validada
        ? `${codigo}: el supervisor decidió la discrepancia${resultado}. Ya se puede confirmar la recepción.`
        : `${codigo}: el supervisor rechazó la discrepancia${resultado}. Ya se puede confirmar la recepción.`,
    });
  }
  return avisos;
}

/** OT de una discrepancia: las del arreglo `ots` o, en las antiguas, la única de la raíz. */
function otsDe(d: any): Array<{ serie: string; ticketId: string; estado: string }> {
  if (Array.isArray(d?.ots)) {
    return d.ots.map((o: any) => ({
      serie: String(o?.serie ?? ""),
      ticketId: String(o?.ticketId ?? ""),
      estado: String(o?.estado ?? ""),
    }));
  }
  if (d?.ticketId) {
    return [{ serie: String(d?.serie ?? ""), ticketId: String(d.ticketId), estado: String(d?.estado ?? "") }];
  }
  return [];
}

/** Cambio de disponibilidad de un activo (undefined cuenta como disponible). */
export function avisoDeDisponibilidad(antes: any, ahora: any): AvisoMaquinaria | null {
  const antesDisponible = antes?.disponible !== false;
  const ahoraDisponible = ahora?.disponible !== false;
  if (antesDisponible === ahoraDisponible) return null;
  const serie = ahora?.serie ?? "";
  const motivo = String(ahora?.disponibilidadMotivo ?? "").trim();
  return {
    uids: [],
    roles: ["tecnico", "operador"],
    titulo: ahoraDisponible ? "🟢 Activo disponible" : "🔴 Activo no disponible",
    cuerpo: `${serie} ahora está ${ahoraDisponible ? "disponible" : "NO disponible"}${motivo ? `: ${motivo}` : ""}.`,
  };
}

/** Junta los tokens de los usuarios y roles indicados (el admin siempre recibe) y envía. */
async function enviarAviso(aviso: AvisoMaquinaria): Promise<void> {
  try {
    const db = admin.firestore();
    const tokens = new Set<string>();
    const sumar = (u: any) => {
      if (u && Array.isArray(u.fcmTokens)) u.fcmTokens.forEach((t: string) => tokens.add(t));
    };

    for (const uid of aviso.uids) {
      const doc = await db.collection("usuarios").doc(uid).get();
      sumar(doc.data());
    }
    if (aviso.roles.length > 0) {
      const roles = [...new Set([...aviso.roles, "admin", "ADMIN"])];
      const snap = await db.collection("usuarios").where("rol", "in", roles).get();
      snap.forEach((doc) => sumar(doc.data()));
    }

    if (tokens.size === 0) {
      logger.warn(`⚠️ Aviso de maquinaria [${aviso.titulo}] sin tokens activos.`);
      return;
    }
    const respuesta = await admin.messaging().sendEachForMulticast({
      notification: { title: aviso.titulo, body: aviso.cuerpo },
      webpush: {
        notification: {
          title: aviso.titulo,
          body: aviso.cuerpo,
          icon: "/icons/Icon-192.png",
          requireInteraction: true,
        },
      },
      android: {
        priority: "high" as const,
        notification: { channelId: "canal_alta_prioridad", sound: "default" },
      },
      tokens: [...tokens],
    });
    logger.info(`✅ Aviso de maquinaria [${aviso.titulo}] a ${tokens.size} terminales. Fallos: ${respuesta.failureCount}`);
  } catch (error) {
    logger.error("💥 Falla al enviar el aviso de maquinaria:", error);
  }
}

export const notificarMovimientoMaquinariaNuevo = onDocumentCreated(
  "movimientos_maquinaria/{movimientoId}",
  async (event) => {
    const m = event.data?.data();
    if (!m) return;
    for (const aviso of avisosDeMovimientoNuevo(m)) await enviarAviso(aviso);
  }
);

export const notificarMovimientoMaquinariaActualizado = onDocumentUpdated(
  "movimientos_maquinaria/{movimientoId}",
  async (event) => {
    const antes = event.data?.before.data();
    const ahora = event.data?.after.data();
    if (!antes || !ahora) return;
    for (const aviso of avisosDeMovimientoActualizado(antes, ahora)) await enviarAviso(aviso);
  }
);

export const notificarDisponibilidadActivo = onDocumentUpdated(
  "estado_maquinaria/{activoId}",
  async (event) => {
    const antes = event.data?.before.data();
    const ahora = event.data?.after.data();
    if (!antes || !ahora) return;
    const aviso = avisoDeDisponibilidad(antes, ahora);
    if (aviso) await enviarAviso(aviso);
  }
);
