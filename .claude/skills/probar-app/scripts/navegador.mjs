// playwright-cli con la configuración aislada del entorno de prueba.
//   node .claude/skills/probar-app/scripts/navegador.mjs open | snapshot | click e5 | ...
//   node .claude/skills/probar-app/scripts/navegador.mjs entrar <rol|maestro|correo> [clave]
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { CLAVE, HERRAMIENTAS, TRABAJO, URL_APP } from './comun.mjs';

const cli = path.join(HERRAMIENTAS, 'node_modules', '@playwright', 'cli', 'playwright-cli.js');
const config = path.join(TRABAJO, 'navegador.json');
if (!fs.existsSync(cli) || !fs.existsSync(config)) {
  console.error('Falta el entorno: ejecuta primero scripts/entorno.mjs');
  process.exit(1);
}
const correr = (args) =>
  spawnSync(process.execPath, [cli, ...args], { cwd: TRABAJO, stdio: 'inherit' }).status ?? 1;
const abrir = (args = []) =>
  correr(['open', ...(args.some((a) => a.startsWith('http')) ? args : [...args, URL_APP]), `--config=${config}`]);

const [orden, ...resto] = process.argv.slice(2);
if (orden === 'open') process.exit(abrir(resto));
if (orden === 'entrar') {
  // Sesión limpia con un rol (o un correo): entrar supervisor
  const quien = resto[0] ?? 'admin';
  const correo = quien === 'maestro' ? 'adminmaster@aquaspot.ec'
    : quien.includes('@') ? quien : `${quien.toLowerCase()}@prueba.test`;
  correr(['close']);
  if (abrir() !== 0) process.exit(1);
  process.exit(correr(['run-code', `async (page) => {
    const boton = page.getByRole('button', { name: 'INGRESAR' });
    await boton.waitFor({ timeout: 30000 });
    // Flutter pierde un campo si se escribe el siguiente sin pausa.
    const escribir = async (campo, valor) => {
      await page.waitForTimeout(500);
      await page.getByLabel(campo).click();
      await page.waitForTimeout(300);
      await page.getByLabel(campo).fill(valor);
    };
    await escribir('Correo Institucional', ${JSON.stringify(correo)});
    await escribir('Código de Operador', ${JSON.stringify(resto[1] ?? CLAVE)});
    await page.waitForTimeout(500);
    await boton.click();
    // El menú de todos los roles tiene un encabezado; el inicio de sesión no.
    await page.getByRole('heading').first().waitFor({ timeout: 15000 });
    return 'Sesión iniciada: ${correo}';
  }`]));
}
process.exit(correr(process.argv.slice(2)));
