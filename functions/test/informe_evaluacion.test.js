// Pruebas del informe técnico y la Orden de trabajo del servidor, con Firebase simulado.
const test = require("node:test");
const assert = require("node:assert/strict");
const jpeg = require("jpeg-js");
const { prepararFotoCompleta } = require("../lib/acta_pdf");
const { construirInformePdf } = require("../lib/informe_pdf");
const { atenderCambioInforme } = require("../lib/informe_evaluacion");

const foto = (w = 40, h = 30) => jpeg.encode({ width: w, height: h, data: Buffer.alloc(w * h * 4, 120) }, 80).data;
const url = (n) => `https://firebasestorage.googleapis.com/v0/b/b/o/tickets%2FREQ-1%2Fevidencia%2F${n}?alt=media`;
const paginas = (pdf) => (pdf.toString("latin1").match(/\/Type \/Page\b/g) ?? []).length;

const solicitud = (extra = {}) => ({
  id: "100", titulo: "REVISIÓN TÉCNICA #REQ-1", datos: [{ etiqueta: "CLIENTE:", valor: "Camaronera Ñandú" }],
  hallazgos: [{ texto: "Eje desgastado", fotosUrls: [url("1.jpg")] }],
  tituloActividades: "ACTIVIDADES A REALIZAR",
  actividades: [{ nombre: "CAMBIO DE EJE", incluye: "Incluye: 1 EJE.", observacion: "", fotosUrls: [] }],
  nota: "NOTA: daños ocultos", firma: "Ing. Ana", ...extra,
});
const ticket = (extra = {}) => ({
  estadoActual: "comercial", solicitudInforme: solicitud(),
  evaluacionTecnica: { observacion: "x", urlsAdjuntosPdf: [] }, ...extra,
});

/** Firebase de mentira: guarda el ticket y avisa de cada escritura, como el disparador real. */
function servidor(inicial, { fotos = {}, fallaSubida = 0, alSubir } = {}) {
  const m = { doc: inicial, subidas: [], avisos: [], escrituras: [], pendientes: [] };
  m.escribir = (cambios) => {
    const antes = m.doc;
    m.doc = structuredClone(m.doc);
    for (const [ruta, valor] of Object.entries(cambios)) {
      const partes = ruta.split(".");
      const ultimo = partes.pop();
      partes.reduce((o, k) => (o[k] ??= {}), m.doc)[ultimo] = valor;
    }
    m.escrituras.push(Object.keys(cambios));
    m.pendientes.push([antes, m.doc]);
  };
  const s = {
    transaccion: async (_, decidir) => {
      const c = decidir(structuredClone(m.doc));
      if (c) m.escribir(c);
      return c;
    },
    descargarFoto: async (_, u) => {
      const f = fotos[u] ?? foto();
      if (f instanceof Error) throw f;
      return f;
    },
    subirInforme: async (_, pdf, id, token) => {
      if (fallaSubida-- > 0) throw new Error("sin red");
      m.subidas.push(pdf);
      await alSubir?.(m);
      return `https://informe/${id}/${token}`;
    },
    avisar: (x) => m.avisos.push(x),
  };
  m.evento = (antes, despues) => atenderCambioInforme("REQ-1", antes, despues, s);
  m.drenar = async () => {
    let vueltas = 0;
    while (m.pendientes.length) {
      assert.ok(++vueltas < 20, "bucle de disparos");
      await m.evento(...m.pendientes.shift());
    }
  };
  return m;
}
const antesDe = (t) => ({ ...t, solicitudInforme: undefined, evaluacionTecnica: undefined });
const urls = (m) => m.doc.evaluacionTecnica.urlsAdjuntosPdf;

test("Genera el informe, agrega su enlace sin tocar el resto y no se vuelve a disparar", async () => {
  const m = servidor(ticket({ evaluacionTecnica: { observacion: "x", urlsAdjuntosPdf: ["https://otro.pdf"] } }));
  await m.evento(antesDe(m.doc), m.doc);
  await m.drenar();
  assert.equal(m.subidas.length, 1);
  assert.equal(m.subidas[0].subarray(0, 5).toString(), "%PDF-");
  assert.equal(m.doc.informeServidor.estado, "listo");
  assert.deepEqual(urls(m), ["https://otro.pdf", m.doc.informeServidor.url]);
  assert.equal(m.doc.evaluacionTecnica.observacion, "x");
  assert.equal(m.doc.estadoActual, "comercial");
  assert.deepEqual([...new Set(m.escrituras.flat())].sort(), ["evaluacionTecnica.urlsAdjuntosPdf", "informeServidor"]);
});

test("App vieja (sin solicitud): no lee ni escribe", async () => {
  const viejo = ticket({ solicitudInforme: undefined });
  const m = servidor(viejo);
  await m.evento(undefined, viejo);
  await m.evento({ ...viejo, estadoActual: "recepcionFisica" }, viejo);
  await m.evento(viejo, undefined);
  assert.deepEqual([m.escrituras, m.subidas], [[], []]);
});

test("Evento repetido, seguido o a la vez: un solo enlace, siempre el mismo", async () => {
  const m = servidor(ticket());
  const [a, d] = [antesDe(m.doc), m.doc];
  await Promise.all([m.evento(a, d), m.evento(a, d)]);
  const enlace = urls(m)[0];
  await m.evento(a, d);
  await m.drenar();
  assert.deepEqual(urls(m), [enlace]);
});

test("Foto dañada o que no baja: el informe sale igual y lo cuenta", async () => {
  const fotosUrls = ["1.jpg", "2_rota.jpg", "3_perdida.jpg", "4_video.mp4"].map(url);
  const m = servidor(ticket({ solicitudInforme: solicitud({ hallazgos: [{ texto: "h", fotosUrls }] }) }), {
    fotos: { [fotosUrls[1]]: foto().subarray(0, 60), [fotosUrls[2]]: new Error("404") },
  });
  await m.evento(antesDe(m.doc), m.doc);
  assert.equal(m.doc.informeServidor.estado, "listo");
  assert.equal(m.doc.informeServidor.fotosOmitidas, 2);
});

test("Si falla queda en error sin enlace; al volver a pedirlo sale", async () => {
  const m = servidor(ticket(), { fallaSubida: 2 });
  await m.evento(antesDe(m.doc), m.doc);
  assert.equal(m.doc.informeServidor.estado, "error");
  assert.deepEqual(urls(m), []);
  const antes = m.doc;
  m.pendientes = [];
  m.escribir({ "solicitudInforme.id": "200" });
  await m.evento(antes, m.doc);
  assert.equal(m.doc.informeServidor.estado, "listo");
  assert.equal(urls(m).length, 1);
});

test("Una copia vieja borra el enlace: se repone; el PDF propio de una app anterior se respeta", async () => {
  const m = servidor(ticket());
  await m.evento(antesDe(m.doc), m.doc);
  const enlace = urls(m)[0];
  m.pendientes = [];
  m.escribir({ evaluacionTecnica: { observacion: "x", urlsAdjuntosPdf: [] } });
  await m.drenar();
  assert.deepEqual(urls(m), [enlace]);
  m.escribir({ evaluacionTecnica: { observacion: "x", urlsAdjuntosPdf: ["https://app-vieja.pdf"] } });
  await m.drenar();
  assert.deepEqual(urls(m), ["https://app-vieja.pdf"]);
});

test("Nueva evaluación mientras se genera la anterior: solo queda la nueva", async () => {
  let primera = true;
  const m = servidor(ticket(), {
    alSubir: async (x) => {
      if (!primera) return;
      primera = false;
      x.escribir({ solicitudInforme: solicitud({ id: "200" }) });
    },
  });
  await m.evento(antesDe(m.doc), m.doc);
  await m.drenar();
  assert.equal(m.doc.informeServidor.solicitud, "200");
  assert.deepEqual(urls(m), [m.doc.informeServidor.url]);
  assert.match(urls(m)[0], /\/200\//);
});

test("La evaluación desapareció: no se crea una a medias", async () => {
  const m = servidor(ticket({ evaluacionTecnica: null }));
  await m.evento(antesDe(m.doc), m.doc);
  await m.drenar();
  assert.equal(m.doc.evaluacionTecnica, null);
});

test("Foto completa: conserva la proporción, no agranda y respeta el giro de la cámara", () => {
  const medidas = (b) => { const j = jpeg.decode(b); return [j.width, j.height]; };
  assert.deepEqual(medidas(prepararFotoCompleta(foto(1760, 600), 880, 600)), [880, 300]);
  assert.deepEqual(medidas(prepararFotoCompleta(foto(40, 30), 880, 600)), [40, 30]);
  const exif = Buffer.from("ffe1002245786966000049492a00080000000100120103000100000006000000000000000000", "hex").subarray(0, 36);
  const girada = Buffer.concat([foto(1200, 600).subarray(0, 2), exif, foto(1200, 600).subarray(2)]);
  assert.deepEqual(medidas(prepararFotoCompleta(girada, 880, 600)), [300, 600]);
});

test("Paginación: textos larguísimos, símbolos raros y muchas fotos", async () => {
  const largo = "Desgaste en el sello mecánico 🔧 → revisar ".repeat(250);
  const f = foto();
  const base = { titulo: "T", datos: [{ etiqueta: "CLIENTE:", valor: "X".repeat(300) }], tituloActividades: "A", firma: "Ing. A" };
  const pdf = await construirInformePdf({
    ...base, hallazgos: [{ texto: largo, fotos: Array(13).fill(f) }], actividades: [{ texto: "N", incluye: largo, fotos: [] }], nota: largo,
  });
  assert.ok(paginas(pdf) >= 7);
  const orden = await construirInformePdf({ ...base, hallazgos: [], actividades: [{ texto: "N", observacion: largo, fotos: Array(7).fill(f) }] });
  assert.ok(paginas(orden) >= 3);
  assert.equal(paginas(await construirInformePdf({ ...base, hallazgos: [], actividades: [] })), 1);
});
