// functions/src/acta_pdf.ts
//
// Acta de recepción en PDF, equivalente a la que arma la app en
// lib/core/services/pdf_service.dart. Si cambia una, cambiar la otra.
// Todo es JavaScript o WebAssembly: sin dependencias nativas.

import * as fs from "fs";
import * as path from "path";
import * as jpeg from "jpeg-js";
import { PNG } from "pngjs";
import PDFDocument = require("pdfkit");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const webp: { decode(b: Buffer): Pixeles } = require("@cwasm/webp");

interface Pixeles {
  width: number;
  height: number;
  data: Uint8Array | Uint8ClampedArray;
}

const LADO_FOTO = 600; // px del recuadro de 150 pt (unos 288 ppp)
const MEGAPIXELES_MAX = 50;

// ---------------------------------------------------------------- Fotos

/** Orientación EXIF de un JPG (1 = derecha). */
function orientacionJpg(b: Buffer): number {
  let i = 2;
  while (i + 4 < b.length && b[i] === 0xff && b[i + 1] !== 0xda) {
    const largo = b.readUInt16BE(i + 2);
    if (b[i + 1] === 0xe1 && b.toString("latin1", i + 4, i + 8) === "Exif") {
      const t = i + 10; // inicio del bloque TIFF
      const le = b.toString("latin1", t, t + 2) === "II";
      const u16 = (p: number) => (le ? b.readUInt16LE(p) : b.readUInt16BE(p));
      const ifd = t + (le ? b.readUInt32LE(t + 4) : b.readUInt32BE(t + 4));
      for (let n = 0, total = u16(ifd); n < total; n++) {
        const campo = ifd + 2 + n * 12;
        if (u16(campo) === 0x0112) return u16(campo + 8);
      }
      return 1;
    }
    i += 2 + largo;
  }
  return 1;
}

function decodificar(b: Buffer): { px: Pixeles; orientacion: number } {
  const limite = (ancho: number, alto: number) => {
    if (ancho * alto > MEGAPIXELES_MAX * 1e6) throw new Error("foto demasiado grande");
  };
  if (b[0] === 0xff && b[1] === 0xd8) {
    const px = jpeg.decode(b, { useTArray: true, maxResolutionInMP: MEGAPIXELES_MAX, maxMemoryUsageInMB: 400 });
    let orientacion = 1;
    try {
      orientacion = orientacionJpg(b);
    } catch { /* EXIF dañado: la foto se usa tal cual */ }
    return { px, orientacion };
  }
  if (b.length > 24 && b.readUInt32BE(0) === 0x89504e47) {
    limite(b.readUInt32BE(16), b.readUInt32BE(20));
    return { px: PNG.sync.read(b), orientacion: 1 };
  }
  if (b.toString("latin1", 0, 4) === "RIFF" && b.toString("latin1", 8, 12) === "WEBP") {
    return { px: webp.decode(b), orientacion: 1 };
  }
  throw new Error("formato de foto no soportado");
}

/** Recorta el cuadrado central, lo reduce y lo deja en JPG sobre fondo blanco. */
export function prepararFoto(original: Buffer): Buffer {
  const { px, orientacion } = decodificar(original);
  const lado = Math.min(px.width, px.height);
  const n = Math.min(LADO_FOTO, lado);
  return reducir(px, orientacion, [Math.floor((px.width - lado) / 2), Math.floor((px.height - lado) / 2), lado, lado], n, n);
}

/** La foto completa, sin recortar, reducida para que entre en `ancho` x `alto` px. */
export function prepararFotoCompleta(original: Buffer, ancho: number, alto: number): Buffer {
  const { px, orientacion } = decodificar(original);
  const { width: w, height: h } = px;
  const girada = orientacion >= 5;
  const escala = Math.min(1, ancho / (girada ? h : w), alto / (girada ? w : h));
  return reducir(px, orientacion, [0, 0, w, h], Math.max(1, Math.round(w * escala)), Math.max(1, Math.round(h * escala)));
}

/** Lleva la región [x, y, ancho, alto] a `nx` x `ny` px, ya girada como la cámara dice. */
function reducir(px: Pixeles, orientacion: number, [x0, y0, rw, rh]: number[], nx: number, ny: number): Buffer {
  const { width: w, data } = px;
  if (!rw || !rh) throw new Error("foto vacía");
  const anchoSalida = orientacion >= 5 ? ny : nx;
  const salida = Buffer.alloc(nx * ny * 4, 255);
  for (let y = 0; y < ny; y++) {
    for (let x = 0; x < nx; x++) {
      // Promedio de los píxeles que caen en cada punto (sin dientes de sierra).
      const xa = x0 + Math.floor((x * rw) / nx);
      const xb = Math.max(xa + 1, x0 + Math.floor(((x + 1) * rw) / nx));
      const ya = y0 + Math.floor((y * rh) / ny);
      const yb = Math.max(ya + 1, y0 + Math.floor(((y + 1) * rh) / ny));
      let r = 0, g = 0, a = 0, cuenta = 0;
      for (let yy = ya; yy < yb; yy++) {
        for (let xx = xa; xx < xb; xx++) {
          const p = (yy * w + xx) * 4;
          const op = data[p + 3] / 255;
          r += data[p] * op + 255 * (1 - op);
          g += data[p + 1] * op + 255 * (1 - op);
          a += data[p + 2] * op + 255 * (1 - op);
          cuenta++;
        }
      }
      const u = nx - 1, v = ny - 1;
      const [dx, dy] = ({
        2: [u - x, y], 3: [u - x, v - y], 4: [x, v - y], 5: [y, x],
        6: [v - y, x], 7: [v - y, u - x], 8: [y, u - x],
      } as Record<number, number[]>)[orientacion] ?? [x, y];
      const q = (dy * anchoSalida + dx) * 4;
      salida[q] = r / cuenta;
      salida[q + 1] = g / cuenta;
      salida[q + 2] = a / cuenta;
    }
  }
  return jpeg.encode({ data: salida, width: anchoSalida, height: (nx * ny) / anchoSalida }, 80).data;
}

// ---------------------------------------------------------------- PDF

export interface DatosActa {
  ticketId: string;
  fecha: string;
  ticket: Record<string, any>;
  /** Fotos ya preparadas con prepararFoto. */
  fotos: Buffer[];
  /** Fotos que no se pudieron incluir. */
  fotosOmitidas?: number;
}

const GRIS = { linea: "#616161", borde: "#BDBDBD", cabecera: "#E0E0E0", clave: "#F5F5F5", foto: "#9E9E9E", pie: "#9E9E9E", nota: "#616161" };
const EXTRAS_WINANSI = "€‚ƒ„…†‡ˆ‰Š‹ŒŽ‘’“”•–—˜™š›œžŸ";

/** Deja solo lo que las fuentes estándar del PDF pueden dibujar. */
export function limpiar(valor: unknown): string {
  return Array.from(String(valor ?? "").normalize("NFC").replace(/\r\n?/g, "\n").replace(/\t/g, " "))
    .map((c) => (c === "\n" || (c >= " " && c <= "~") || (c >= "\u00a0" && c <= "\u00ff") || EXTRAS_WINANSI.includes(c)
      ? c
      : c === "\ufe0f" || c === "\u200d" ? "" : "?"))
    .join("");
}

/**
 * Parte el texto en renglones; una palabra más larga que el ancho también se
 * corta. `sangria` es el espacio ya ocupado al inicio del primer renglón.
 */
export function partirRenglones(s: string, ancho: number, medir: (linea: string) => number, sangria = 0): string[] {
  const salida: string[] = [];
  const cabe = (l: string) => medir(l) <= ancho - (salida.length ? 0 : sangria);
  for (const parrafo of s.split("\n")) {
    let linea = "";
    for (let palabra of parrafo.split(" ")) {
      const junto = linea ? `${linea} ${palabra}` : palabra;
      if (cabe(junto)) {
        linea = junto;
        continue;
      }
      if (linea) salida.push(linea);
      while (!cabe(palabra)) {
        let n = palabra.length - 1;
        while (n > 1 && !cabe(palabra.slice(0, n))) n--;
        salida.push(palabra.slice(0, n));
        palabra = palabra.slice(n);
      }
      linea = palabra;
    }
    salida.push(linea);
  }
  return salida;
}

export function construirActaPdf(datos: DatosActa): Promise<Buffer> {
  const M = 32;
  const doc = new PDFDocument({ size: "A4", margin: 0, bufferPages: true, autoFirstPage: false });
  const partes: Buffer[] = [];
  const listo = new Promise<Buffer>((ok, mal) => {
    doc.on("data", (d: Buffer) => partes.push(d));
    doc.on("end", () => ok(Buffer.concat(partes)));
    doc.on("error", mal);
  });

  const { ticket: t } = datos;
  const ANCHO = 595.28 - M * 2;
  const FONDO = 841.89 - M - 22; // deja sitio al pie de página
  let y = 0;

  let logo: any = null;
  try {
    logo = (doc as any).openImage(fs.readFileSync(path.join(__dirname, "..", "assets", "logo.png")));
  } catch { /* sin logo: se escribe el texto, como en la app */ }

  const texto = (s: string, x: number, yy: number, tam: number, opciones: { negrita?: boolean; color?: string; ancho?: number; alinear?: "center" | "right" } = {}) => {
    doc.font(opciones.negrita ? "Helvetica-Bold" : "Helvetica").fontSize(tam).fillColor(opciones.color ?? "black")
      .text(s, x, yy, { width: opciones.ancho, align: opciones.alinear, lineBreak: opciones.ancho !== undefined });
  };

  const nuevaPagina = () => {
    doc.addPage();
    const [a, b] = [ANCHO * (1 / 4.7), ANCHO * (2.5 / 4.7)];
    const c = ANCHO - a - b;
    doc.lineWidth(1).strokeColor(GRIS.linea);
    doc.rect(M, M, a, 60).stroke().rect(M + a, M, b, 60).stroke().rect(M + a + b, M, c, 60).stroke();
    if (logo) doc.image(logo, M + 8, M + 8, { fit: [a - 16, 44], align: "center", valign: "center" });
    else texto("LOGO EMPRESA", M, M + 25, 10, { ancho: a, alinear: "center", color: GRIS.foto });
    texto("ACTA DE RECEPCIÓN", M + a, M + 14, 14, { negrita: true, ancho: b, alinear: "center" });
    texto("Y SERVICIO TÉCNICO", M + a, M + 31, 14, { negrita: true, ancho: b, alinear: "center" });
    texto(limpiar(`TICKET: ${datos.ticketId}`), M + a + b + 6, M + 20, 9, { negrita: true, ancho: c - 12 });
    texto(limpiar(`FECHA: ${datos.fecha}`), M + a + b + 6, M + 34, 8, { ancho: c - 12 });
    y = M + 60 + 10;
  };
  const asegurar = (alto: number) => {
    if (y + alto > FONDO) nuevaPagina();
  };

  const barra = (titulo: string) => {
    doc.rect(M, y, ANCHO, 23).fill(GRIS.cabecera);
    texto(titulo, M + 6, y + 7, 10, { negrita: true });
    y += 23;
  };

  const renglones = (s: string, ancho: number, negrita: boolean): string[] => {
    doc.font(negrita ? "Helvetica-Bold" : "Helvetica").fontSize(9);
    return partirRenglones(s, ancho, (l) => doc.widthOfString(l));
  };

  const seccion = (titulo: string, filas: [string, unknown][]) => {
    const RENGLON = 10.5;
    asegurar(23 + 24);
    barra(titulo);
    const anchoClave = ANCHO / 3;
    for (const [clave, valor] of filas) {
      const izq = renglones(limpiar(clave), anchoClave - 12, true);
      let der = renglones(limpiar(valor), ANCHO - anchoClave - 12, false);
      let primera = true;
      while (der.length || primera) {
        // Una nota muy larga sigue en la página siguiente.
        if (y + 12 + RENGLON * Math.max(primera ? izq.length : 1, Math.min(der.length, 3)) > FONDO) nuevaPagina();
        const caben = Math.max(1, Math.floor((FONDO - y - 12) / RENGLON));
        const tramo = der.slice(0, caben);
        der = der.slice(caben);
        const alto = 12 + RENGLON * Math.max(primera ? izq.length : 1, tramo.length);
        doc.rect(M, y, anchoClave, alto).fill(GRIS.clave);
        doc.lineWidth(0.5).strokeColor(GRIS.borde);
        doc.rect(M, y, anchoClave, alto).stroke().rect(M + anchoClave, y, ANCHO - anchoClave, alto).stroke();
        if (primera) izq.forEach((l, i) => texto(l, M + 6, y + 6.5 + i * RENGLON, 9, { negrita: true }));
        tramo.forEach((l, i) => texto(l, M + anchoClave + 6, y + 6.5 + i * RENGLON, 9));
        y += alto;
        primera = false;
      }
    }
  };

  nuevaPagina();
  y += 10;
  seccion("DATOS DEL CLIENTE", [
    ["Grupo", t.clienteId],
    ["Campamento", t.campamento],
    ["Persona que entrega", t.nombreContacto],
    ["Teléfono de Contacto", t.telefonoContacto ?? "N/A"],
    ["Lugar de recepción", String(t.sede ?? "").toUpperCase()],
  ]);
  y += 15;
  seccion("ESPECIFICACIONES DEL EQUIPO", [
    ["Tipo de Equipo", String(t.equipo ?? "").toUpperCase()],
    ["Número de Serie", t.numeroSerie ?? "No registrado"],
  ]);
  y += 15;
  seccion("INSPECCIÓN TÉCNICA", [
    ["Tipo de Requerimiento", t.tipoRequerimiento],
    ["Falla Reportada (Cliente)", t.fallaReportada],
    ["Notas de Recepción (Físico)", t.notasRecepcion ?? "N/A"],
  ]);
  y += 20;

  const omitidas = datos.fotosOmitidas ?? 0;
  if (datos.fotos.length || omitidas) {
    asegurar(24 + 33 + (datos.fotos.length ? 150 : 14));
    texto("EVIDENCIA FOTOGRÁFICA", M, y, 12, { negrita: true });
    y += 24;
    barra("REGISTRO FOTOGRÁFICO DE RECEPCIÓN");
    y += 10;
    datos.fotos.forEach((foto, i) => {
      const columna = i % 3;
      if (columna === 0 && i > 0) y += 160;
      if (columna === 0) asegurar(150);
      const x = M + columna * 160;
      doc.image(foto, x, y, { width: 150, height: 150 });
      doc.lineWidth(1).strokeColor(GRIS.foto).rect(x, y, 150, 150).stroke();
    });
    if (datos.fotos.length) y += 150;
    if (omitidas) {
      asegurar(20);
      texto(`${omitidas} foto(s) no se pudieron incluir aquí; están guardadas en el requerimiento.`, M, y + 6, 8, { color: GRIS.nota });
      y += 16;
    }
  }

  asegurar(40 + 32);
  y += 40;
  const firma = (centro: number, titulo: string, detalle: string) => {
    doc.rect(centro - 75, y, 150, 1).fill("black");
    texto(titulo, centro - 100, y + 6, 10, { negrita: true, ancho: 200, alinear: "center" });
    texto(detalle, centro - 100, y + 19, 8, { ancho: 200, alinear: "center", color: GRIS.nota });
  };
  firma(M + ANCHO * 0.27, "Firma del Cliente", "Acepta condiciones de recepción");
  firma(M + ANCHO * 0.73, "Firma Técnico Responsable", "Control de Calidad");

  const { count } = doc.bufferedPageRange();
  for (let i = 0; i < count; i++) {
    doc.switchToPage(i);
    texto(`Página ${i + 1} de ${count}`, M, 841.89 - M - 9, 8, { ancho: ANCHO, alinear: "right", color: GRIS.pie });
  }
  doc.end();
  return listo;
}
