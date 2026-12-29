// Levanta el entorno de prueba y lo deja corriendo hasta cortarlo (Ctrl+C):
// emuladores de Firebase + datos ficticios + la app compilada contra ellos.
//   node .claude/skills/probar-app/scripts/entorno.mjs [--recompilar]
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import net from 'node:net';
import path from 'node:path';
import { EMULADORES, HERRAMIENTAS, PROYECTO, PUERTO, RAIZ, TRABAJO, URL_APP, WEB } from './comun.mjs';
import { copiarReglas, reiniciar } from './datos.mjs';

const WINDOWS = process.platform === 'win32';
const NAVEGADOR_NUBE = '/opt/pw-browsers/chromium'; // ya viene en las sesiones en la nube
const VERSIONES = { 'firebase-tools': '15.40.0', '@playwright/cli': '0.1.27' };

function correr(cmd, args, cwd) {
  const r = spawnSync(cmd, args, { cwd, stdio: 'inherit', shell: WINDOWS });
  if (r.status !== 0) {
    throw new Error(`Falló: ${cmd} ${args.join(' ')}${r.error ? ` (${r.error.message})` : ''}`);
  }
}

function masReciente(ruta) {
  const st = fs.statSync(ruta);
  if (!st.isDirectory()) return st.mtimeMs;
  return Math.max(0, ...fs.readdirSync(ruta).map((n) => masReciente(path.join(ruta, n))));
}

const libre = (puerto) => new Promise((ok) => {
  const s = net.connect(puerto, '127.0.0.1');
  s.once('connect', () => { s.destroy(); ok(false); });
  s.once('error', () => ok(true));
});

function compilar() {
  const salida = path.join(WEB, 'main.dart.js');
  const fuentes = ['lib', 'web', 'assets', 'pubspec.yaml', 'pubspec.lock'].map((r) => path.join(RAIZ, r));
  const vigente = fs.existsSync(salida) &&
    fs.statSync(salida).mtimeMs > Math.max(...fuentes.map(masReciente));
  if (vigente && !process.argv.includes('--recompilar')) return console.log('App: ya compilada, sin cambios.');
  console.log('App: compilando (1-2 min)...');
  // En su propia carpeta: nunca en build/web, que es lo que se publica.
  correr('flutter', ['build', 'web', '--release', '--dart-define=USAR_EMULADOR=true',
    '--no-web-resources-cdn', '-o', path.relative(RAIZ, WEB)], RAIZ);
}

// El navegador de pruebas no sale a internet: el SDK web de Firebase se sirve desde npm.
function versionSdkFirebase() {
  const cfg = JSON.parse(fs.readFileSync(path.join(RAIZ, '.dart_tool', 'package_config.json'), 'utf8'));
  const paquete = cfg.packages.find((p) => p.name === 'firebase_core_web');
  const base = new URL(paquete.rootUri.endsWith('/') ? paquete.rootUri : `${paquete.rootUri}/`);
  const codigo = fs.readFileSync(new URL('lib/src/firebase_sdk_version.dart', base), 'utf8');
  return codigo.match(/supportedFirebaseJsSdkVersion = '([\d.]+)'/)[1];
}

function instalarHerramientas() {
  const pedidas = { ...VERSIONES, firebase: versionSdkFirebase() };
  fs.mkdirSync(HERRAMIENTAS, { recursive: true });
  const listo = Object.entries(pedidas).every(([n, v]) => {
    const p = path.join(HERRAMIENTAS, 'node_modules', n, 'package.json');
    return fs.existsSync(p) && JSON.parse(fs.readFileSync(p, 'utf8')).version === v;
  });
  if (listo) return;
  console.log('Herramientas: instalando (solo la primera vez)...');
  fs.writeFileSync(path.join(HERRAMIENTAS, 'package.json'),
    JSON.stringify({ private: true, dependencies: pedidas }, null, 2));
  correr('npm', ['install', '--no-audit', '--no-fund', '--loglevel=error'], HERRAMIENTAS);
  if (!fs.existsSync(NAVEGADOR_NUBE)) {
    correr('node', [path.join('node_modules', '@playwright', 'cli', 'playwright-cli.js'), 'install-browser', 'chromium'], HERRAMIENTAS);
  }
}

function configurarNavegador() {
  const launchOptions = {
    // Doble seguro: el navegador solo puede hablar con esta computadora.
    args: ['--no-proxy-server', '--host-resolver-rules=MAP * ~NOTFOUND , EXCLUDE localhost , EXCLUDE 127.0.0.1'],
  };
  if (fs.existsSync(NAVEGADOR_NUBE)) launchOptions.executablePath = NAVEGADOR_NUBE;
  fs.writeFileSync(path.join(TRABAJO, 'navegador.json'), JSON.stringify({
    browser: {
      browserName: 'chromium',
      isolated: true,
      launchOptions,
      contextOptions: { viewport: { width: 1280, height: 900 }, locale: 'es-EC', serviceWorkers: 'block' },
    },
    outputDir: path.join(TRABAJO, 'capturas'),
  }, null, 2));
}

async function levantarEmuladores() {
  fs.mkdirSync(EMULADORES, { recursive: true });
  copiarReglas();
  fs.writeFileSync(path.join(EMULADORES, 'firebase.json'), JSON.stringify({
    firestore: { rules: 'firestore.rules' },
    storage: { rules: 'storage.rules' },
    emulators: {
      auth: { port: PUERTO.auth },
      firestore: { port: PUERTO.firestore },
      storage: { port: PUERTO.storage },
      ui: { enabled: false },
      singleProjectMode: true,
    },
  }, null, 2));
  const registro = fs.openSync(path.join(TRABAJO, 'emuladores.log'), 'w');
  const cli = path.join(HERRAMIENTAS, 'node_modules', 'firebase-tools', 'lib', 'bin', 'firebase.js');
  const hijo = spawn(process.execPath,
    [cli, 'emulators:start', '--project', PROYECTO, '--only', 'auth,firestore,storage'],
    { cwd: EMULADORES, stdio: ['ignore', registro, registro] });
  let murio = false;
  hijo.on('exit', () => { murio = true; });
  for (let i = 0; i < 180; i++) {
    if (murio) break;
    if (fs.readFileSync(path.join(TRABAJO, 'emuladores.log'), 'utf8').includes('All emulators ready')) return hijo;
    await new Promise((r) => setTimeout(r, 1000));
  }
  hijo.kill('SIGINT');
  throw new Error(`Los emuladores no arrancaron (¿Java 21 o superior?). Ver ${path.join(TRABAJO, 'emuladores.log')}`);
}

const TIPOS = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png', '.css': 'text/css',
};

function servir() {
  const sdk = path.join(HERRAMIENTAS, 'node_modules', 'firebase');
  const local = (texto) => texto.replaceAll('https://www.gstatic.com/firebasejs/', `${URL_APP}/__firebasejs/`);
  return http.createServer((req, res) => {
    const ruta = decodeURIComponent(new URL(req.url, URL_APP).pathname);
    const esSdk = ruta.startsWith('/__firebasejs/');
    const base = esSdk ? sdk : WEB;
    let archivo = path.join(base, esSdk ? path.basename(ruta) : ruta);
    if (!archivo.startsWith(base)) return res.writeHead(403).end();
    if (!fs.existsSync(archivo) || fs.statSync(archivo).isDirectory()) {
      if (esSdk || path.extname(ruta)) return res.writeHead(404).end();
      archivo = path.join(WEB, 'index.html');
    }
    res.writeHead(200, {
      'content-type': TIPOS[path.extname(archivo)] ?? 'application/octet-stream',
      'cache-control': 'no-store',
    });
    if (esSdk || path.basename(archivo) === 'main.dart.js') return res.end(local(fs.readFileSync(archivo, 'utf8')));
    if (path.basename(archivo) === 'index.html') {
      // El aviso del emulador de Auth tapa la barra inferior de la app.
      return res.end(fs.readFileSync(archivo, 'utf8')
        .replace('</head>', '<style>.firebase-emulator-warning{display:none!important}</style></head>'));
    }
    fs.createReadStream(archivo).pipe(res);
  }).listen(PUERTO.web, '127.0.0.1');
}

for (const [nombre, puerto] of Object.entries(PUERTO)) {
  if (!(await libre(puerto))) {
    console.error(`El puerto ${puerto} (${nombre}) está ocupado: ¿ya hay un entorno de prueba corriendo?`);
    process.exit(1);
  }
}
fs.mkdirSync(path.join(TRABAJO, 'capturas'), { recursive: true });
compilar();
instalarHerramientas();
configurarNavegador();
console.log('Emuladores: arrancando...');
const emuladores = await levantarEmuladores();
await reiniciar();
const servidor = servir();
console.log(`LISTO ${URL_APP}`);

let cerrando = false;
const cerrar = () => {
  if (cerrando) return;
  cerrando = true;
  servidor.close();
  emuladores.kill('SIGINT');
};
process.on('SIGINT', cerrar);
process.on('SIGTERM', cerrar);
emuladores.on('exit', () => process.exit(cerrando ? 0 : 1));
