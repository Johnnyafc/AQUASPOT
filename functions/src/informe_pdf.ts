// functions/src/informe_pdf.ts
//
// Informe de evaluación técnica (REVISIÓN TÉCNICA) y Orden de trabajo de
// mantenimiento interno, equivalentes a los que arma la app en
// generador_pdf_evaluacion.dart y generador_pdf_mantenimiento.dart. Si cambia
// uno, cambiar el otro. Los textos llegan ya formateados en `solicitudInforme`.

import * as fs from "fs";
import * as path from "path";
import PDFDocument = require("pdfkit");
import { limpiar, partirRenglones } from "./acta_pdf";

export interface BloqueInforme {
  texto: string;
  incluye?: string;
  observacion?: string;
  /** Fotos ya preparadas con prepararFotoCompleta. */
  fotos: Buffer[];
}

export interface DatosInforme {
  titulo: string;
  datos: { etiqueta: string; valor: string }[];
  /** Vacío en la Orden de trabajo: sus fotos van en cada actividad. */
  hallazgos: BloqueInforme[];
  tituloActividades: string;
  actividades: BloqueInforme[];
  nota?: string;
  firma: string;
  fotosOmitidas?: number;
}

export const FOTO_INFORME = { ancho: 220, alto: 150 };

const AZUL = "#1565C0", AZUL_TITULO = "#0D47A1";
const GRIS = { fondo: "#F5F5F5", borde: "#E0E0E0", linea: "#BDBDBD", pie: "#9E9E9E", etiqueta: "#616161", texto: "#424242" };
// Alto de línea y base de las letras, iguales a los del PDF de la app.
const METRICA = { normal: { alto: 1.156, base: 0.931 - 0.718 }, negrita: { alto: 1.19, base: 0.962 - 0.718 } };

/** Trozo que no se parte entre páginas. */
interface Pieza { alto: number; dibujar?: (y: number) => void }
interface Estilo { negrita?: boolean; color?: string; x?: number }

export function construirInformePdf(d: DatosInforme): Promise<Buffer> {
  const M = 36;
  const ANCHO = 595.28 - M * 2;
  const FONDO = 841.89 - M - 9 * METRICA.normal.alto; // sobre el pie de página
  const doc = new PDFDocument({ size: "A4", margin: 0, bufferPages: true, autoFirstPage: false });
  const partes: Buffer[] = [];
  const listo = new Promise<Buffer>((ok, mal) => {
    doc.on("data", (b: Buffer) => partes.push(b));
    doc.on("end", () => ok(Buffer.concat(partes)));
    doc.on("error", mal);
  });

  let logo: any = null;
  try {
    logo = (doc as any).openImage(fs.readFileSync(path.join(__dirname, "..", "assets", "logo.png")));
  } catch { /* sin logo: se escribe el texto, como en la app */ }

  const fuente = (tam: number, negrita = false) => doc.font(negrita ? "Helvetica-Bold" : "Helvetica").fontSize(tam);
  const escribir = (s: string, x: number, y: number, tam: number, { negrita, color }: Estilo = {}) =>
    fuente(tam, negrita).fillColor(color ?? "black")
      .text(s, x, y + (negrita ? METRICA.negrita : METRICA.normal).base * tam, { lineBreak: false });
  const aLaDerecha = (s: string, y: number, tam: number, estilo: Estilo) =>
    escribir(s, M + ANCHO - fuente(tam, estilo.negrita).widthOfString(s), y, tam, estilo);
  const altoLinea = (tam: number, negrita = false) => (negrita ? METRICA.negrita : METRICA.normal).alto * tam;

  const altoLogo = logo ? (140 * logo.height) / logo.width : altoLinea(18, true);
  const INICIO = M + altoLogo + 16 + 8;
  let y = 0;
  const nuevaPagina = () => {
    doc.addPage();
    if (logo) doc.image(logo, M, M, { width: 140 });
    else escribir("AQUASPOT", M, M, 18, { negrita: true, color: AZUL });
    aLaDerecha(limpiar(d.titulo), M + (altoLogo - altoLinea(16, true)) / 2, 16, { negrita: true, color: AZUL });
    doc.rect(M, M + altoLogo + 7.25, ANCHO, 1.5).fill(AZUL);
    y = INICIO;
  };

  /** Mantiene junto lo que cabe en una página; lo que no, sigue en la siguiente. */
  const bloque = (piezas: Pieza[]) => {
    const total = piezas.reduce((s, p) => s + p.alto, 0);
    if (y + total > FONDO && total <= FONDO - INICIO) nuevaPagina();
    for (const p of piezas) {
      if (y + p.alto > FONDO) nuevaPagina();
      p.dibujar?.(y);
      y += p.alto;
    }
  };
  const espacio = (alto: number): Pieza => ({ alto });
  const parrafo = (s: string, tam: number, { interlinea = 0, prefijo = "", x = 0, negrita, color }: Estilo & { interlinea?: number; prefijo?: string } = {}): Pieza[] => {
    const sangria = prefijo ? fuente(tam, true).widthOfString(prefijo) : 0;
    fuente(tam, negrita);
    const lineas = partirRenglones(limpiar(s), ANCHO - x, (l) => doc.widthOfString(l), sangria);
    return lineas.map((l, i) => ({
      alto: altoLinea(tam, negrita || (i === 0 && !!prefijo)) + (i < lineas.length - 1 ? interlinea : 0),
      dibujar: (yy) => {
        if (i > 0 || !prefijo) {
          escribir(l, M + x, yy, tam, { negrita, color });
          return;
        }
        escribir(prefijo, M + x, yy, tam, { negrita: true });
        escribir(l, M + x + sangria, yy + (METRICA.negrita.base - METRICA.normal.base) * tam, tam, { color });
      },
    }));
  };
  const { ancho: FA, alto: FL } = FOTO_INFORME;
  /** Filas de dos fotos, cada una completa y centrada en su recuadro. */
  const filasDeFotos = (fotos: Buffer[], x: number, entreFilas: number): Pieza[] => {
    const filas: Pieza[] = [];
    for (let i = 0; i < fotos.length; i += 2) {
      const par = fotos.slice(i, i + 2);
      filas.push({
        alto: 8 + FL,
        dibujar: (yy) => par.forEach((foto, k) => {
          const fx = M + x + k * (FA + 12);
          doc.save().roundedRect(fx, yy + 8, FA, FL, 4).clip();
          doc.image(foto, fx, yy + 8, { fit: [FA, FL], align: "center", valign: "center" }).restore();
          doc.lineWidth(1).strokeColor(GRIS.borde).roundedRect(fx + 0.5, yy + 8.5, FA - 1, FL - 1, 4).stroke();
        }),
      });
      if (i + 2 < fotos.length && entreFilas) filas.push(espacio(entreFilas));
    }
    return filas;
  };
  const titulo = (s: string) => bloque([...parrafo(s, 14, { negrita: true, color: AZUL_TITULO }), espacio(10)]);

  // ---------------------------------------------------------- Contenido
  nuevaPagina();
  const esOrden = d.hallazgos.length === 0;
  const anchoEtiqueta = esOrden ? 110 : 100;
  const filas = d.datos.map((f) => ({
    etiqueta: limpiar(f.etiqueta),
    valor: (fuente(10, true), partirRenglones(limpiar(f.valor), ANCHO - 16 - anchoEtiqueta, (l) => doc.widthOfString(l))),
  }));
  const LINEA = altoLinea(10, true);
  doc.roundedRect(M, y, ANCHO, 16 + filas.reduce((s, f) => s + 4 + f.valor.length * LINEA, 0), 4).fill(GRIS.fondo);
  y += 8;
  for (const f of filas) {
    escribir(f.etiqueta, M + 8, y + 2, 10, { negrita: true, color: GRIS.etiqueta });
    f.valor.forEach((l, i) => escribir(l, M + 8 + anchoEtiqueta, y + 2 + i * LINEA, 10, { negrita: true }));
    y += 4 + f.valor.length * LINEA;
  }
  y += 8 + 16;

  if (!esOrden) {
    titulo("HALLAZGOS");
    d.hallazgos.forEach((h, i) => bloque([
      ...parrafo(`${i + 1}. ${h.texto}`, 11, { interlinea: 2 }), ...filasDeFotos(h.fotos, 0, 4), espacio(16),
    ]));
    bloque([
      espacio(16),
      { alto: 16, dibujar: (yy) => doc.rect(M, yy + 7.5, ANCHO, 1).fill(GRIS.linea) },
      espacio(8),
    ]);
  }

  titulo(d.tituloActividades);
  d.actividades.forEach((a, i) => {
    const textos = [
      ...(esOrden ? [espacio(4)] : []),
      ...parrafo(`${i + 1}  ${a.texto}`, 11, { negrita: true }),
      ...(a.incluye ? [espacio(2), ...parrafo(a.incluye, 10, { x: 16, color: GRIS.texto })] : []),
      ...(a.observacion ? [espacio(3), ...parrafo(a.observacion, 10, { x: 16, prefijo: "Observación: " })] : []),
    ];
    bloque(textos);
    filasDeFotos(a.fotos, 16, 0).forEach((f) => bloque([f]));
    y += esOrden ? 14 : 10;
  });

  if (d.fotosOmitidas) {
    bloque([espacio(6), ...parrafo(`${d.fotosOmitidas} foto(s) no se pudieron incluir aquí; están guardadas en el requerimiento.`, 9, { color: GRIS.etiqueta })]);
  }
  y += esOrden ? 30 : 20;
  if (d.nota) bloque([...parrafo(d.nota, 11, { negrita: true }), espacio(20)]);
  bloque([
    ...parrafo("Cordialmente,", 11), espacio(4),
    ...parrafo(d.firma, 11, { negrita: true }), ...parrafo("AQUASPOT", 11, { negrita: true, color: AZUL }),
  ]);

  const { count } = doc.bufferedPageRange();
  for (let i = 0; i < count; i++) {
    doc.switchToPage(i);
    aLaDerecha(`Página ${i + 1} de ${count}`, FONDO, 9, { color: GRIS.pie });
  }
  doc.end();
  return listo;
}
