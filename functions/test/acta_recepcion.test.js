// Pruebas del acta de recepción del servidor, con Firebase y el correo simulados.
const test = require("node:test");
const assert = require("node:assert/strict");
const zlib = require("node:zlib");
const jpeg = require("jpeg-js");
const { PNG } = require("pngjs");
const { construirActaPdf, prepararFoto } = require("../lib/acta_pdf");
const { atenderCambioTicket, rutaDeFoto } = require("../lib/acta_recepcion");

const foto = (w = 40, h = 30) => jpeg.encode({ width: w, height: h, data: Buffer.alloc(w * h * 4, 120) }, 80).data;
const url = (n) => `https://firebasestorage.googleapis.com/v0/b/b/o/tickets%2FREQ-1%2Fevidencia%2F${n}?alt=media`;

const ticket = (extra = {}) => ({
  estadoActual: "recepcionFisica", clienteId: "Camaronera Ñandú", campamento: "Tenguel", nombreContacto: "José Muñoz",
  telefonoContacto: "099", emailContacto: "cliente@prueba.test", sede: "DURAN", equipo: "Bomba", numeroSerie: "S1",
  tipoRequerimiento: "reparacion", fallaReportada: "No enciende", lugarAtencion: "taller", pdfActaUrl: "",
  solicitudActa: { id: "100", fecha: "2026-12-28", fotosUrls: [url("1_a.jpg")] }, ...extra,
});

/** Firebase de mentira: guarda el ticket y avisa de cada escritura, como el disparador real. */
function servidor(inicial, { fotos = {}, fallaCorreo = false, fallaSubida = 0, alSubir } = {}) {
  const m = { doc: inicial, correos: [], subidas: [], avisos: [], escrituras: [], pendientes: [] };
  m.escribir = (cambios) => {
    const antes = m.doc;
    m.doc = { ...m.doc, ...cambios };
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
    subirActa: async (_, pdf, token) => {
      if (fallaSubida-- > 0) throw new Error("sin red");
      m.subidas.push(pdf);
      await alSubir?.(m);
      return `https://acta/${token}`;
    },
    enviarCorreo: async (...a) => {
      m.correos.push(a);
      if (fallaCorreo) throw new Error("smtp");
    },
    avisar: (x) => m.avisos.push(x),
  };
  m.evento = (antes, despues) => atenderCambioTicket("REQ-1", antes, despues, s);
  /** Entrega los eventos que causaron las escrituras de la propia función. */
  m.drenar = async () => {
    let vueltas = 0;
    while (m.pendientes.length) {
      assert.ok(++vueltas < 20, "bucle de disparos");
      await m.evento(...m.pendientes.shift());
    }
  };
  return m;
}
const antesDe = (t) => ({ ...t, estadoActual: "creado", solicitudActa: undefined });

test("Genera el acta, escribe solo sus campos, envía un correo y no se vuelve a disparar", async () => {
  const m = servidor(ticket());
  await m.evento(antesDe(m.doc), m.doc);
  await m.drenar();
  assert.equal(m.subidas.length, 1);
  assert.equal(m.subidas[0].subarray(0, 5).toString(), "%PDF-");
  assert.equal(m.doc.actaServidor.estado, "listo");
  assert.equal(m.doc.actaServidor.correo, "enviado");
  assert.equal(m.doc.pdfActaUrl, `https://acta/${m.doc.actaServidor.token}`);
  assert.equal(m.correos.length, 1);
  assert.deepEqual([...new Set(m.escrituras.flat())].sort(), ["actaServidor", "pdfActaUrl"]);
});

test("App vieja (sin solicitud): no lee, no escribe, no envía", async () => {
  const viejo = ticket({ solicitudActa: undefined, pdfActaUrl: "https://acta-de-la-app" });
  const m = servidor(viejo);
  await m.evento(undefined, viejo);
  await m.evento({ ...viejo, estadoActual: "creado" }, viejo);
  await m.evento(viejo, undefined);
  assert.deepEqual([m.escrituras, m.correos, m.subidas], [[], [], []]);
});

test("Evento repetido, seguido o a la vez: un solo correo y el mismo enlace", async () => {
  const m = servidor(ticket());
  const [a, d] = [antesDe(m.doc), m.doc];
  await Promise.all([m.evento(a, d), m.evento(a, d)]);
  const enlace = m.doc.pdfActaUrl;
  await m.evento(a, d);
  await m.drenar();
  assert.equal(m.correos.length, 1);
  assert.equal(m.doc.pdfActaUrl, enlace);
  assert.equal(m.doc.actaServidor.estado, "listo");
});

test("Foto dañada, HEIC o que no baja: el acta sale igual y lo dice", async () => {
  const fotosUrls = ["1_a.jpg", "2_rota.jpg", "3_x.heic", "4_perdida.jpg", "5_video.mp4"].map(url);
  const m = servidor(ticket({ solicitudActa: { id: "1", fecha: "2026-12-28", fotosUrls } }), {
    fotos: {
      [fotosUrls[1]]: foto().subarray(0, 60), [fotosUrls[2]]: Buffer.from("....ftypheic...."),
      [fotosUrls[3]]: new Error("404"),
    },
  });
  await m.evento(antesDe(m.doc), m.doc);
  assert.equal(m.doc.actaServidor.estado, "listo");
  assert.equal(m.doc.actaServidor.fotosOmitidas, 3); // el video no cuenta
  assert.equal(m.correos.length, 1);
});

test("El Guabo: en camino no envía (lo hará el orquestador al recibir)", async () => {
  const m = servidor(ticket({ estadoActual: "enCamino" }));
  await m.evento(antesDe(m.doc), m.doc);
  assert.ok(m.doc.pdfActaUrl);
  assert.equal(m.correos.length, 0);
  assert.equal(m.doc.actaServidor.correo, undefined);
});

test("Si lo recibieron mientras se generaba, el acuse lo envía esta función", async () => {
  const m = servidor(ticket({ estadoActual: "enCamino" }), {
    alSubir: (x) => x.escribir({ estadoActual: "recepcionFisica" }), // el orquestador corta: aún no hay acta
  });
  await m.evento(antesDe(m.doc), m.doc);
  assert.equal(m.correos.length, 1);
});

test("Sin acuse: campo, venta, migrado, sin correo y acta que ya existía", async () => {
  for (const extra of [{ lugarAtencion: "campo" }, { tipoRequerimiento: "ventaRepuesto" }, { migradoDesde: "x" },
    { emailContacto: "" }, { pdfActaUrl: "https://anterior" }]) {
    const m = servidor(ticket(extra));
    await m.evento(antesDe(m.doc), m.doc);
    assert.equal(m.correos.length, 0, JSON.stringify(extra));
    assert.equal(m.doc.actaServidor.estado, "listo");
  }
});

test("Si el correo falla no se repite; queda anotado y el acta sigue disponible", async () => {
  const m = servidor(ticket(), { fallaCorreo: true });
  const [a, d] = [antesDe(m.doc), m.doc];
  await m.evento(a, d);
  await m.evento(a, d);
  await m.drenar();
  assert.equal(m.correos.length, 1);
  assert.equal(m.doc.actaServidor.correo, "error");
  assert.ok(m.doc.pdfActaUrl);
});

test("Si no se puede subir queda en error, y volver a pedirla la genera y envía un correo", async () => {
  const m = servidor(ticket(), { fallaSubida: 2 });
  await m.evento(antesDe(m.doc), m.doc);
  await m.drenar();
  assert.equal(m.doc.actaServidor.estado, "error");
  assert.deepEqual([m.doc.pdfActaUrl, m.correos.length], ["", 0]);
  m.escribir({ solicitudActa: { ...m.doc.solicitudActa, id: "200" } });
  await m.drenar();
  assert.equal(m.doc.actaServidor.estado, "listo");
  assert.equal(m.correos.length, 1);
});

test("Un guardado con copia vieja que borra el acta: se repone sin otro correo", async () => {
  const m = servidor(ticket());
  await m.evento(antesDe(m.doc), m.doc);
  await m.drenar();
  const enlace = m.doc.pdfActaUrl;
  m.escribir({ pdfActaUrl: "", notasRecepcion: "x" });
  await m.drenar();
  assert.equal(m.doc.pdfActaUrl, enlace);
  assert.equal(m.doc.notasRecepcion, "x");
  assert.equal(m.correos.length, 1);
  assert.equal(m.subidas.length, 1);
});

test("Copia vieja que además marca la recepción: se repone y sale el acuse que se cortó", async () => {
  const m = servidor(ticket({ estadoActual: "enCamino" }));
  await m.evento(antesDe(m.doc), m.doc);
  await m.drenar();
  m.escribir({ pdfActaUrl: null, estadoActual: "recepcionFisica" });
  await m.drenar();
  assert.ok(m.doc.pdfActaUrl);
  assert.equal(m.correos.length, 1);
});

test("Solo se leen fotos del propio ticket y del propio almacenamiento", () => {
  assert.equal(rutaDeFoto(url("1_a%20b.jpg"), "b", "REQ-1"), "tickets/REQ-1/evidencia/1_a b.jpg");
  assert.throws(() => rutaDeFoto(url("1_a.jpg"), "otro", "REQ-1"));
  assert.throws(() => rutaDeFoto(url("1_a.jpg"), "b", "REQ-2"));
  assert.throws(() => rutaDeFoto("https://otro.sitio/x.jpg", "b", "REQ-1"));
});

test("Fotos: JPG con giro de cámara, PNG transparente y formato desconocido", () => {
  // Mitad izquierda roja, derecha azul, con orientación 6 (girar 90° a la derecha).
  const data = Buffer.alloc(100 * 100 * 4, 255);
  for (let i = 0; i < 10000; i++) data.set(i % 100 < 50 ? [255, 0, 0] : [0, 0, 255], i * 4);
  const plano = jpeg.encode({ width: 100, height: 100, data }, 95).data;
  const tiff = Buffer.from("49492a00080000000100120103000100000006000000" + "00000000", "hex");
  const exif = Buffer.concat([Buffer.from("Exif\0\0", "latin1"), tiff]);
  const cab = Buffer.from([0xff, 0xe1, 0, exif.length + 2]);
  const girada = jpeg.decode(prepararFoto(Buffer.concat([plano.subarray(0, 2), cab, exif, plano.subarray(2)])));
  const px = (x, y) => [...girada.data.subarray((y * girada.width + x) * 4, (y * girada.width + x) * 4 + 3)];
  assert.ok(px(50, 10)[0] > 200 && px(50, 90)[2] > 200); // rojo arriba, azul abajo

  const png = new PNG({ width: 10, height: 10 }); // todo transparente → blanco
  assert.ok(jpeg.decode(prepararFoto(PNG.sync.write(png))).data[0] > 250);
  assert.throws(() => prepararFoto(Buffer.from("no soy una foto, de verdad que no")), /no soportado/);
});

test("PDF: tildes y ñ, textos enormes, símbolos raros y muchas fotos, con páginas numeradas", async () => {
  const pdf = await construirActaPdf({
    ticketId: "REQ-1", fecha: "2026-12-28", fotos: Array.from({ length: 14 }, () => prepararFoto(foto())),
    ticket: ticket({ fallaReportada: "Fuga de aceite señalada 🔧 ".repeat(300), notasRecepcion: "x".repeat(4000) }),
  });
  const paginas = pdf.toString("latin1").match(/\/Type \/Page\b/g).length;
  assert.ok(paginas >= 4, `páginas: ${paginas}`);
  // Los textos van comprimidos y en hexadecimal: se buscan los trozos dibujados.
  const crudo = pdf.toString("latin1");
  let textos = "";
  for (const m of crudo.matchAll(/stream\n([\s\S]*?)\nendstream/g)) {
    try { textos += zlib.inflateSync(Buffer.from(m[1], "latin1")).toString("latin1"); } catch { /* imagen */ }
  }
  const dibujado = [...textos.matchAll(/\[(.*?)\] TJ/g)]
    .map((m) => [...m[1].matchAll(/<([0-9a-f]+)>/g)].map((h) => Buffer.from(h[1], "hex").toString("latin1")).join("")).join("|");
  for (const s of ["Camaronera Ñandú", "José Muñoz", "INSPECCIÓN TÉCNICA", `Página ${paginas} de ${paginas}`]) {
    assert.ok(dibujado.includes(s), s);
  }
});
