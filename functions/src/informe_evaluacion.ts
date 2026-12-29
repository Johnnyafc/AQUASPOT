// functions/src/informe_evaluacion.ts
//
// Informe de evaluación técnica y Orden de trabajo generados en el servidor.
// Solo actúa cuando la app escribe una `solicitudInforme` nueva; las versiones
// que suben su propio PDF no la escriben y quedan igual. Escribe solo
// `informeServidor` y agrega el enlace a `evaluacionTecnica.urlsAdjuntosPdf`,
// donde lo leen todas las pantallas. No envía correos ni avisos.

import { randomUUID } from "crypto";
import { prepararFotoCompleta } from "./acta_pdf";
import { conReintento, esVideo, ServiciosActa } from "./acta_recepcion";
import { BloqueInforme, construirInformePdf, FOTO_INFORME } from "./informe_pdf";

type Datos = Record<string, any>;

export interface ServiciosInforme extends Pick<ServiciosActa, "transaccion" | "descargarFoto" | "avisar"> {
  /** Sube el PDF a la carpeta de la evaluación y devuelve su enlace. */
  subirInforme(ticketId: string, pdf: Buffer, solicitud: string, token: string): Promise<string>;
}

const MAX_FOTOS = 60;
const RESOLUCION = 4; // px por punto (unos 288 ppp)
const CAMPO_URLS = "evaluacionTecnica.urlsAdjuntosPdf";

const lista = (v: unknown): any[] => (Array.isArray(v) ? v : []);
const urlsDe = (t: Datos): string[] => lista(t.evaluacionTecnica?.urlsAdjuntosPdf).map(String);

export async function atenderCambioInforme(
  ticketId: string,
  antes: Datos | undefined,
  despues: Datos | undefined,
  s: ServiciosInforme,
): Promise<void> {
  const solicitud = despues?.solicitudInforme?.id;
  if (!despues || !solicitud) return; // versión de la app que sube su propio PDF
  if (antes?.solicitudInforme?.id !== solicitud) return generar(ticketId, String(solicitud), s);
  if (faltaEnlace(despues)) {
    await s.transaccion(ticketId, (t) => (faltaEnlace(t) ? { [CAMPO_URLS]: [t.informeServidor.url] } : null));
  }
}

/**
 * Una app con una copia vieja del ticket borró el enlace. Si la lista tiene
 * otro PDF, es el de una evaluación nueva de una versión anterior: no se toca.
 */
const faltaEnlace = (t: Datos): boolean =>
  !!t.evaluacionTecnica && urlsDe(t).length === 0 && !!t.informeServidor?.url &&
  t.informeServidor.estado === "listo" && t.informeServidor.solicitud === String(t.solicitudInforme?.id);

async function generar(ticketId: string, solicitud: string, s: ServiciosInforme): Promise<void> {
  const vigente = (t: Datos) => String(t.solicitudInforme?.id) === solicitud;
  const hecha = (t: Datos) => t.informeServidor?.solicitud === solicitud && t.informeServidor?.estado === "listo";

  // El token del enlace se fija antes de subir: si el evento se repite, las dos
  // vueltas dejan el mismo enlace.
  let ticket: Datos = {};
  const inicio = await s.transaccion(ticketId, (t) => {
    ticket = t;
    if (!vigente(t) || hecha(t)) return null;
    return { informeServidor: { ...t.informeServidor, solicitud, estado: "generando", token: t.informeServidor?.token ?? randomUUID() } };
  });
  if (!inicio) return;

  const fallo = async (e: unknown) => {
    s.avisar(`[Ticket ${ticketId}] No se pudo generar el informe técnico`, e);
    await s.transaccion(ticketId, (t) => (vigente(t) && !hecha(t)
      ? { informeServidor: { ...t.informeServidor, solicitud, estado: "error" } } : null));
  };

  let url: string;
  let omitidas = 0;
  try {
    let usadas = 0;
    const conFotos = async (b: Datos, texto: unknown): Promise<BloqueInforme> => {
      const fotos: Buffer[] = [];
      for (const u of lista(b.fotosUrls).map(String)) {
        try {
          if (esVideo(u)) continue;
          if (usadas >= MAX_FOTOS) throw new Error("demasiadas fotos");
          const original = await conReintento(() => s.descargarFoto(ticketId, u));
          fotos.push(prepararFotoCompleta(original, FOTO_INFORME.ancho * RESOLUCION, FOTO_INFORME.alto * RESOLUCION));
          usadas++;
        } catch (e) {
          omitidas++;
          s.avisar(`[Ticket ${ticketId}] Foto omitida del informe`, e);
        }
      }
      return { texto: String(texto ?? ""), incluye: b.incluye, observacion: b.observacion, fotos };
    };
    const p = ticket.solicitudInforme;
    const hallazgos: BloqueInforme[] = [];
    for (const h of lista(p.hallazgos)) hallazgos.push(await conFotos(h, h.texto));
    const actividades: BloqueInforme[] = [];
    for (const a of lista(p.actividades)) actividades.push(await conFotos(a, a.nombre));
    const pdf = await construirInformePdf({
      titulo: p.titulo, datos: lista(p.datos), hallazgos, tituloActividades: p.tituloActividades, actividades,
      nota: p.nota, firma: p.firma, fotosOmitidas: omitidas,
    });
    url = await conReintento(() => s.subirInforme(ticketId, pdf, solicitud, inicio.informeServidor.token));
  } catch (e) {
    return fallo(e);
  }

  await s.transaccion(ticketId, (t) => {
    if (!vigente(t) || hecha(t)) return null;
    const anterior = t.informeServidor?.url;
    return {
      informeServidor: {
        ...t.informeServidor, solicitud, url, estado: "listo", fotosOmitidas: omitidas, generadoEn: new Date().toISOString(),
      },
      // Se agrega a lo que haya; solo reemplaza el informe anterior del servidor.
      ...(t.evaluacionTecnica ? { [CAMPO_URLS]: [...urlsDe(t).filter((u) => u !== anterior && u !== url), url] } : {}),
    };
  });
}
