// Pruebas de las decisiones de avisos de maquinaria (funciones puras, sin Firebase).
// Se corren con: npm test   (compila y usa node --test)
const test = require("node:test");
const assert = require("node:assert/strict");
const {
  avisosDeMovimientoNuevo,
  avisosDeMovimientoActualizado,
  avisoDeDisponibilidad,
} = require("../lib/maquinaria_avisos");

const movimiento = (extra = {}) => ({
  codigo: "MOV-0001",
  tipo: "salida",
  camaronera: "VITAPRO",
  activos: { serieMaquina: "AQ1" },
  reporta: { uid: "tec1" },
  recibe: { uid: "op1" },
  confirmacion: { confirmada: false },
  ...extra,
});

test("Una salida avisa al operador que recibe", () => {
  const [a] = avisosDeMovimientoNuevo(movimiento());
  assert.deepEqual(a.uids, ["op1"]);
  assert.match(a.titulo, /Recepción pendiente/);
  assert.match(a.cuerpo, /AQ1/);
});

test("Un retorno avisa al técnico que recibe", () => {
  const [a] = avisosDeMovimientoNuevo(movimiento({ tipo: "retorno", recibe: { uid: "tec9" } }));
  assert.deepEqual(a.uids, ["tec9"]);
  assert.match(a.titulo, /Retorno/);
});

test("Sin quien recibe no hay aviso", () => {
  assert.deepEqual(avisosDeMovimientoNuevo(movimiento({ recibe: {} })), []);
});

test("Confirmar la recepción avisa a quien entregó", () => {
  const antes = movimiento();
  const ahora = movimiento({ confirmacion: { confirmada: true, porNombre: "Op Uno" } });
  const avisos = avisosDeMovimientoActualizado(antes, ahora);
  assert.equal(avisos.length, 1);
  assert.deepEqual(avisos[0].uids, ["tec1"]);
  assert.match(avisos[0].cuerpo, /Op Uno/);
});

test("Confirmar en nombre de otro lo menciona", () => {
  const ahora = movimiento({
    confirmacion: { confirmada: true, porNombre: "Admin", enNombreDeNombre: "Op Uno" },
  });
  const [a] = avisosDeMovimientoActualizado(movimiento(), ahora);
  assert.match(a.cuerpo, /en nombre de Op Uno/);
});

test("Una discrepancia nueva avisa a los supervisores", () => {
  const ahora = movimiento({
    discrepancia: { serie: "AQ1", porNombre: "Op Uno", ticketId: "OT-00001", estado: "pendiente" },
  });
  const [a] = avisosDeMovimientoActualizado(movimiento(), ahora);
  assert.deepEqual(a.roles, ["supervisor"]);
  assert.deepEqual(a.uids, []);
  assert.match(a.cuerpo, /OT-00001/);
});

test("Resolver la discrepancia avisa a quien la reportó y a quien entregó, sin repetir", () => {
  const base = { serie: "AQ1", porUid: "op1", ticketId: "OT-00001" };
  const antes = movimiento({ discrepancia: { ...base, estado: "pendiente" } });
  const validada = movimiento({ discrepancia: { ...base, estado: "validada" } });
  const rechazada = movimiento({ discrepancia: { ...base, estado: "rechazada" } });
  const [v] = avisosDeMovimientoActualizado(antes, validada);
  assert.deepEqual(v.uids.sort(), ["op1", "tec1"]);
  assert.match(v.titulo, /validada/);
  const [r] = avisosDeMovimientoActualizado(antes, rechazada);
  assert.match(r.titulo, /rechazada/);
});

test("Con varias OT: avisa a los supervisores con todas y, al resolver, dice cuál sigue y cuál se anuló", () => {
  const ots = (a, b) => [
    { serie: "AQ1", ticketId: "OT-00001", estado: a },
    { serie: "CP1", ticketId: "OT-00002", estado: b },
  ];
  const nueva = movimiento({
    discrepancia: { porNombre: "Op Uno", porUid: "op1", estado: "pendiente", ots: ots("pendiente", "pendiente") },
  });
  const [a] = avisosDeMovimientoActualizado(movimiento(), nueva);
  assert.match(a.cuerpo, /OT-00001, OT-00002/);
  const resuelta = movimiento({
    discrepancia: { porNombre: "Op Uno", porUid: "op1", estado: "validada", ots: ots("validada", "rechazada") },
  });
  const [r] = avisosDeMovimientoActualizado(nueva, resuelta);
  assert.match(r.cuerpo, /OT-00001 sigue su curso/);
  assert.match(r.cuerpo, /se anuló la OT OT-00002/);
});

test("Un guardado sin cambios relevantes no avisa", () => {
  const m = movimiento();
  assert.deepEqual(avisosDeMovimientoActualizado(m, { ...m }), []);
});

test("Cambiar la disponibilidad avisa a técnicos y operadores", () => {
  const a = avisoDeDisponibilidad(
    { serie: "AQ1" },
    { serie: "AQ1", disponible: false, disponibilidadMotivo: "En reparación" }
  );
  assert.deepEqual(a.roles, ["tecnico", "operador"]);
  assert.match(a.titulo, /no disponible/);
  assert.match(a.cuerpo, /En reparación/);
});

test("Sin cambio de disponibilidad no avisa; undefined cuenta como disponible", () => {
  assert.equal(avisoDeDisponibilidad({ serie: "AQ1" }, { serie: "AQ1", disponible: true }), null);
  assert.equal(avisoDeDisponibilidad({ disponible: false }, { disponible: false, x: 1 }), null);
  const vuelve = avisoDeDisponibilidad({ disponible: false }, { serie: "AQ1", disponible: true });
  assert.match(vuelve.titulo, /disponible/);
});
