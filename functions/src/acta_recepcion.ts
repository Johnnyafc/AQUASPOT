// functions/src/acta_recepcion.ts
//
// Acta de recepción generada en el servidor. Solo actúa cuando la app escribe
// una `solicitudActa` nueva; las versiones que suben su propia acta no la
// escriben y quedan igual. Escribe solo `pdfActaUrl` y `actaServidor`.
//
// Correo al cliente, una sola vez:
//  - Si el equipo ya estaba recibido cuando el acta quedó lista, el
//    orquestador ya cortó por falta de acta: lo envía esta función.
//  - Si seguía en camino, el orquestador lo envía al recibirlo, como siempre.
// La decisión y la URL se guardan en la misma transacción, así que nunca lo
// envían los dos, aunque el evento se repita.

import { randomUUID } from "crypto";
import { construirActaPdf, prepararFoto } from "./acta_pdf";

type Datos = Record<string, any>;

/** Lo que la función necesita de Firebase y del correo (simulado en pruebas). */
export interface ServiciosActa {
  /** Lee el ticket y guarda los cambios que devuelva `decidir`, todo o nada. */
  transaccion(ticketId: string, decidir: (ticket: Datos) => Datos | null): Promise<Datos | null>;
  descargarFoto(ticketId: string, url: string): Promise<Buffer>;
  /** Sube el PDF a actas_recepcion y devuelve su enlace. */
  subirActa(ticketId: string, pdf: Buffer, token: string): Promise<string>;
  enviarCorreo(ticketId: string, urlPdf: string, ticket: Datos): Promise<void>;
  avisar(mensaje: string, error?: unknown): void;
}

const MAX_FOTOS = 60;
const SIN_RECIBIR = ["creado", "enCamino", "anulado"];

export const esVideo = (url: string) => /\.(mp4|m4v|mov|webm|3gp|avi|mkv)$/i.test(decodeURIComponent(url.split("?")[0]));

/** El cliente recibe acuse de recepción con acta (igual que el orquestador). */
const llevaAcuse = (t: Datos) =>
  !!t.emailContacto && !t.migradoDesde && t.tipoRequerimiento !== "ventaRepuesto" &&
  String(t.lugarAtencion || "taller").toLowerCase() !== "campo";

export async function atenderCambioTicket(
  ticketId: string,
  antes: Datos | undefined,
  despues: Datos | undefined,
  s: ServiciosActa,
): Promise<void> {
  const solicitud = despues?.solicitudActa?.id;
  if (!despues || !solicitud) return; // versión de la app que sube su propia acta
  if (antes?.solicitudActa?.id !== solicitud) return generar(ticketId, String(solicitud), s);
  if (!despues.pdfActaUrl && despues.actaServidor?.url) return reponer(ticketId, antes, despues, s);
}

async function generar(ticketId: string, solicitud: string, s: ServiciosActa): Promise<void> {
  const vigente = (t: Datos) => String(t.solicitudActa?.id) === solicitud;
  const hecha = (t: Datos) => t.actaServidor?.solicitud === solicitud && t.actaServidor?.estado === "listo";

  // El token del enlace se fija antes de subir: si el evento se repite, las dos
  // vueltas dejan el mismo enlace.
  let ticket: Datos = {};
  const inicio = await s.transaccion(ticketId, (t) => {
    ticket = t;
    if (!vigente(t) || hecha(t)) return null;
    return { actaServidor: { ...t.actaServidor, solicitud, estado: "generando", token: t.actaServidor?.token ?? randomUUID() } };
  });
  if (!inicio) return;

  let url: string;
  let omitidas = 0;
  try {
    const fotos: Buffer[] = [];
    const urls: string[] = (Array.isArray(ticket.solicitudActa.fotosUrls) ? ticket.solicitudActa.fotosUrls : []).map(String);
    for (const u of urls) {
      try {
        if (esVideo(u)) continue;
        if (fotos.length >= MAX_FOTOS) throw new Error("demasiadas fotos");
        fotos.push(prepararFoto(await conReintento(() => s.descargarFoto(ticketId, u))));
      } catch (e) {
        omitidas++;
        s.avisar(`[Ticket ${ticketId}] Foto omitida del acta`, e);
      }
    }
    const pdf = await construirActaPdf({
      ticketId, ticket, fotos, fotosOmitidas: omitidas,
      fecha: ticket.solicitudActa.fecha || new Date().toLocaleDateString("en-CA", { timeZone: "America/Guayaquil" }),
    });
    url = await conReintento(() => s.subirActa(ticketId, pdf, inicio.actaServidor.token));
  } catch (e) {
    s.avisar(`[Ticket ${ticketId}] No se pudo generar el acta`, e);
    await s.transaccion(ticketId, (t) => (vigente(t) && !hecha(t)
      ? { actaServidor: { ...t.actaServidor, solicitud, estado: "error" } } : null));
    return;
  }

  let enviar: Datos | null = null;
  await s.transaccion(ticketId, (t) => {
    enviar = null; // la transacción puede repetirse
    if (!vigente(t) || hecha(t)) return null;
    const toca = !t.pdfActaUrl && !t.actaServidor?.correo && llevaAcuse(t) && !SIN_RECIBIR.includes(t.estadoActual);
    if (toca) enviar = t;
    return {
      pdfActaUrl: url,
      actaServidor: {
        ...t.actaServidor, solicitud, url, estado: "listo", fotosOmitidas: omitidas,
        generadaEn: new Date().toISOString(), ...(toca ? { correo: "enviando" } : {}),
      },
    };
  });
  if (enviar) await acuse(ticketId, url, enviar, s);
}

/** Una app con una copia vieja del ticket borró el enlace: se vuelve a poner. */
async function reponer(ticketId: string, antes: Datos | undefined, despues: Datos, s: ServiciosActa): Promise<void> {
  // Si ese mismo guardado marcó la recepción, el orquestador no envió el acuse.
  const recibido = despues.estadoActual === "recepcionFisica" && antes?.estadoActual !== "recepcionFisica";
  let enviar: Datos | null = null;
  let url = "";
  await s.transaccion(ticketId, (t) => {
    enviar = null;
    url = t.actaServidor?.url ?? "";
    if (t.pdfActaUrl || !url) return null;
    const toca = recibido && !t.actaServidor.correo && llevaAcuse(t);
    if (toca) enviar = t;
    return { pdfActaUrl: url, ...(toca ? { actaServidor: { ...t.actaServidor, correo: "enviando" } } : {}) };
  });
  if (enviar) await acuse(ticketId, url, enviar, s);
}

/** Un solo intento: ante la duda no se repite un correo al cliente. */
async function acuse(ticketId: string, url: string, ticket: Datos, s: ServiciosActa): Promise<void> {
  let correo = "enviado";
  try {
    await s.enviarCorreo(ticketId, url, ticket);
  } catch (e) {
    correo = "error";
    s.avisar(`[Ticket ${ticketId}] Acta lista, pero no se pudo enviar el correo`, e);
  }
  await s.transaccion(ticketId, (t) => ({ actaServidor: { ...t.actaServidor, correo } }));
}

export async function conReintento<T>(accion: () => Promise<T>): Promise<T> {
  try {
    return await accion();
  } catch {
    await new Promise((r) => setTimeout(r, 500));
    return accion();
  }
}

/** Ruta en Storage de un enlace de descarga; solo archivos de ese ticket. */
export function rutaDeFoto(url: string, bucket: string, ticketId: string): string {
  const m = /\/v0\/b\/([^/]+)\/o\/([^?]+)/.exec(url);
  const ruta = m ? decodeURIComponent(m[2]) : "";
  if (!m || decodeURIComponent(m[1]) !== bucket || !ruta.startsWith(`tickets/${ticketId}/`)) {
    throw new Error("la foto no es de este ticket");
  }
  return ruta;
}
