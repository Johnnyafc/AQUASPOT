// Datos ficticios del entorno de prueba. Solo habla con los emuladores locales.
//   node .../datos.mjs reiniciar            borra todo y vuelve a sembrar (recarga las reglas)
//   node .../datos.mjs leer tickets         lista los ids de una colección
//   node .../datos.mjs leer tickets/REQ-00001
//   node .../datos.mjs poner clientes/c9 '{"camaronera":"X"}'   crea o reemplaza un documento
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { CLAVE, EMULADORES, PROYECTO, PUERTO, RAIZ, ROLES } from './comun.mjs';

const FIRESTORE = `http://127.0.0.1:${PUERTO.firestore}`;
const DOCS = `${FIRESTORE}/v1/projects/${PROYECTO}/databases/(default)/documents`;
const AUTH = `http://127.0.0.1:${PUERTO.auth}`;

async function pedir(url, method = 'GET', cuerpo) {
  const r = await fetch(url, {
    method,
    headers: { authorization: 'Bearer owner', 'content-type': 'application/json' },
    body: cuerpo && JSON.stringify(cuerpo),
  });
  if (!r.ok) throw new Error(`${method} ${url}: ${r.status} ${await r.text()}`);
  return r.json();
}

const aFirestore = (v) => {
  if (v === null || v === undefined) return { nullValue: null };
  if (v instanceof Date) return { timestampValue: v.toISOString() };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(aFirestore) } };
  if (typeof v === 'object') return { mapValue: { fields: campos(v) } };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  return { stringValue: String(v) };
};
const campos = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, aFirestore(v)]));

const desdeFirestore = (v) => {
  if ('mapValue' in v) return plano(v.mapValue.fields ?? {});
  if ('arrayValue' in v) return (v.arrayValue.values ?? []).map(desdeFirestore);
  if ('integerValue' in v) return Number(v.integerValue);
  return Object.values(v)[0];
};
const plano = (f) => Object.fromEntries(Object.entries(f).map(([k, v]) => [k, desdeFirestore(v)]));

const poner = (ruta, datos) => pedir(`${DOCS}/${ruta}`, 'PATCH', { fields: campos(datos) });

/// Copia las reglas del repositorio; el emulador las recarga solo.
export function copiarReglas() {
  fs.copyFileSync(path.join(RAIZ, 'firestore.rules'), path.join(EMULADORES, 'firestore.rules'));
  // Las reglas de Storage no están en el repositorio: estas solo piden sesión.
  fs.writeFileSync(path.join(EMULADORES, 'storage.rules'), `rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /{todo=**} { allow read, write: if request.auth != null; }
  }
}
`);
}

const hace = (dias, horas = 0) => new Date(Date.now() - (dias * 24 + horas) * 3600e3);
const evento = (accion, dias, proceso, hito, habilita = []) => ({
  accion, usuarioNombre: 'Usuario de Prueba', usuarioRol: 'ADMIN', timestamp: hace(dias), proceso, hito, habilita,
});

function ticket(id, { tipo = 'reparacion', estado, equipo, cliente = 'CAMARONERA PRUEBA UNO', garantia = 'pendiente', eventos = [], ...extra }) {
  return {
    id, estadoActual: estado, tipoRequerimiento: tipo, tipoGarantia: garantia, equipo,
    sede: 'DURAN', clienteId: cliente, campamento: 'Campamento A', nombreContacto: 'Contacto Prueba',
    telefonoContacto: '0990000000', emailContacto: 'contacto@prueba.test', marca: 'AQUASPOT',
    numeroSerie: `SERIE-${id.slice(-3)}`, fallaReportada: `Falla de prueba de ${id}`, lugarAtencion: 'taller',
    accesoriosRecibidos: {}, fotosUrls: [], esRegistroCompleto: true, esGarantia: false,
    responsableFacturacion: 'cliente',
    historialEventos: [evento('CREACIÓN DE REQUERIMIENTO', 20, 'recepcion', 'inicio', ['recepcion']), ...eventos],
    ...extra,
  };
}

const TICKETS = [
  ticket('REQ-00001', { estado: 'creado', equipo: 'Cosechadora' }),
  ticket('REQ-00002', { estado: 'recepcionFisica', equipo: 'Caracol',
    eventos: [evento('RECEPCIÓN FÍSICA Y EMISIÓN DE ACTA', 18, 'recepcion', 'fin', ['evaluacion'])] }),
  ticket('REQ-00003', { estado: 'finalizado', equipo: 'Contador', cliente: 'CAMARONERA PRUEBA DOS',
    eventos: [evento('RECEPCIÓN FÍSICA Y EMISIÓN DE ACTA', 18, 'recepcion', 'fin', ['evaluacion']),
      evento('CIERRE DE TICKET DE PRUEBA', 10, 'entrega', 'fin')] }),
  ticket('REQ-00004', { estado: 'anulado', equipo: 'Cosechadora',
    eventos: [evento('ANULACIÓN DE TICKET', 15, 'otro', 'fin')] }),
  ticket('REQ-00005', { tipo: 'reclamoGarantia', garantia: 'servicio', estado: 'revisionGarantia', equipo: 'Caracol',
    responsableFacturacion: 'tallerInterno' }),
  ticket('REQ-00006', { tipo: 'reclamoGarantia', garantia: 'maquinaNueva', estado: 'comercial', equipo: 'Cosechadora',
    esGarantia: true, responsableFacturacion: 'agrispotsa',
    eventos: [evento('GARANTÍA APROBADA POR INGENIERÍA', 12, 'garantia', 'fin', ['comercial'])] }),
];

export async function reiniciar() {
  copiarReglas();
  await pedir(`${FIRESTORE}/emulator/v1/projects/${PROYECTO}/databases/(default)/documents`, 'DELETE');
  await pedir(`${AUTH}/emulator/v1/projects/${PROYECTO}/accounts`, 'DELETE');

  const cuentas = [
    ...ROLES.map((rol) => ({ uid: `u-${rol}`, rol, email: `${rol.toLowerCase()}@prueba.test` })),
    { uid: 'u-maestro', rol: 'admin', email: 'adminmaster@aquaspot.ec' }, // cuenta maestra, solo en el emulador
  ];
  await Promise.all(cuentas.map(async ({ uid, rol, email }) => {
    await pedir(`${AUTH}/identitytoolkit.googleapis.com/v1/projects/${PROYECTO}/accounts`, 'POST',
      { localId: uid, email, password: CLAVE, emailVerified: true });
    await poner(`usuarios/${uid}`, { uid, email, rol, nombre: `Prueba ${rol}`, segmento: 'general', fechaCreacion: hace(30) });
  }));

  const cliente = (camaronera) => ({
    camaronera, celular: '0990000000', direccion: 'Dirección de prueba', emailContacto: 'contacto@prueba.test',
    estadoActual: 'activo', nombreContacto: 'Contacto Prueba', subSector: 'Sector A', fechaRegistro: hace(60),
  });
  const repuesto = (codigo, descripcion, stockDisponible) => ({
    codigo, descripcion, stockDisponible, stockReservado: 0, stockReservadoAprobado: 0,
    unidad: 'UNIDAD', ubicacion: 'A1', costoUnitario: 12.5, fechaActualizacion: hace(1),
  });
  await Promise.all([
    poner('metadata/contadores', { ticket_count: TICKETS.length, ot_count: 0, vent_count: 0 }),
    poner('clientes/c1', cliente('CAMARONERA PRUEBA UNO')),
    poner('clientes/c2', cliente('CAMARONERA PRUEBA DOS')),
    poner('inventario_bodega/REP-001', repuesto('REP-001', 'RODAMIENTO DE PRUEBA', 10)),
    poner('inventario_bodega/REP-002', repuesto('REP-002', 'SELLO DE PRUEBA', 0)),
    poner('catalogo_tecnicos/u-tecnico', { id: 'u-tecnico', nombre: 'Prueba tecnico', rol: 'Técnico Enrolado', activo: true, esExterno: false, usuarioUid: 'u-tecnico' }),
    ...TICKETS.map((t) => poner(`tickets/${t.id}`, t)),
  ]);
  console.log(`Datos: ${cuentas.length} usuarios (clave ${CLAVE}) y ${TICKETS.length} tickets ficticios.`);
}

async function leer(ruta) {
  const r = await pedir(`${DOCS}/${ruta}?pageSize=300`);
  if (ruta.split('/').length % 2 === 0) return plano(r.fields ?? {});
  return (r.documents ?? []).map((d) => d.name.split('/').pop());
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [orden, ruta, json] = process.argv.slice(2);
  if (orden === 'reiniciar') await reiniciar();
  else if (orden === 'leer' && ruta) console.log(JSON.stringify(await leer(ruta), null, 2));
  else if (orden === 'poner' && ruta && json) await poner(ruta, JSON.parse(json));
  else {
    console.error('Uso: datos.mjs reiniciar | leer <coleccion[/id]> | poner <coleccion/id> <json>');
    process.exit(1);
  }
}
