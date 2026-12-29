// Rutas y constantes compartidas por los scripts del skill probar-app.
import { fileURLToPath } from 'node:url';
import path from 'node:path';

export const RAIZ = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../..');
export const TRABAJO = path.join(RAIZ, 'build', 'probar-app'); // build/ está en .gitignore
export const WEB = path.join(TRABAJO, 'web');
export const HERRAMIENTAS = path.join(TRABAJO, 'herramientas');
export const EMULADORES = path.join(TRABAJO, 'emuladores');
export const PROYECTO = 'demo-aquaspot'; // "demo-": no existe en la nube
export const PUERTO = { web: 5055, auth: 9099, firestore: 8080, storage: 9199 };
export const URL_APP = `http://localhost:${PUERTO.web}`;
export const CLAVE = 'prueba123';
export const ROLES = [
  'admin', 'supervisor', 'tecnico', 'recepcion', 'comercial', 'costos', 'compras',
  'bodega', 'procesoTrabajo', 'logistica', 'operador', 'requerimiento',
];
