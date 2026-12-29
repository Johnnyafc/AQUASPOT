---
name: probar-app
description: Prueba la app de Aquaspot Postventa como una persona, en un navegador real (inicia sesión con cualquier rol, llena formularios, pulsa botones, toma capturas), contra emuladores locales de Firebase con datos ficticios; nunca toca la base real. Las pruebas son dinámicas, según lo que pida el dueño. Úsalo cuando diga "prueba la app", "prueba que...", "revisa si se puede...", "prueba lo que cambiaste" o quiera ver cómo queda una pantalla.
---

# Probar la app

Este skill dice **cómo** manejar la app. **Qué** probar sale de lo que pida el dueño: no hay una lista fija.

## Reglas
- Solo contra este entorno. **Nunca** contra producción ni los links `desarrollo` / `prueba-rapida`: usan la base real.
- Probar no es arreglar: si algo falla, repórtalo y plantea el arreglo; no edites código sin aprobación (reglas 2 y 9 de `CLAUDE.md`).
- No des por bueno algo que no viste en pantalla o en la base de prueba.

## 1. Levantar el entorno
Desde la raíz, **en segundo plano** (queda corriendo):

```bash
node .claude/skills/probar-app/scripts/entorno.mjs
```

Está listo al imprimir `LISTO http://localhost:5055` (la primera vez, unos minutos: descarga herramientas y compila).
Necesita Node 20+, Java 21+ y `flutter` en el PATH. Si cambió el código de la app, córtalo y vuelve a ejecutarlo:
recompila solo cuando hace falta. Al terminar las pruebas, detén ese proceso. Todo queda en `build/probar-app/`, fuera de git.

## 2. Decidir qué probar
Convierte el pedido en: rol, recorrido, resultado esperado y cómo comprobarlo.
- "Prueba X": el camino normal y 2 o 3 casos que podrían romperlo (vacíos, valores límite, otro rol, doble clic, volver atrás).
- "Prueba lo que cambiaste": mira `git diff`, y prueba las pantallas afectadas y las que usan lo mismo.
- Si falta un dato que cambia el resultado esperado, pregunta; si no, elige y dilo en el reporte.

## 3. Manejar el navegador
`N` = `node .claude/skills/probar-app/scripts/navegador.mjs` (es `playwright-cli`; `N --help` lista todo).

| Para | Comando |
|---|---|
| Entrar con un rol (sesión limpia) | `N entrar supervisor` |
| Ver la pantalla en texto, con refs | `N snapshot` |
| Pulsar | `N click e12` o `N click "role=button[name=/^Crear Ticket/]"` |
| Escribir | `N click e7`, luego `N fill e7 "texto"` |
| Captura | `N screenshot --filename=capturas/nombre.png` (queda en `build/probar-app/capturas/`) |
| Pantalla de celular | `N resize 390 844` |
| Subir un archivo | pulsar el botón y luego `N upload <ruta>` |

Roles: `admin`, `supervisor`, `tecnico`, `recepcion`, `comercial`, `costos`, `compras`, `bodega`, `procesoTrabajo`,
`logistica`, `operador`, `requerimiento` (`<rol>@prueba.test`) y `maestro` (`adminmaster@aquaspot.ec`). Clave de todos: `prueba123`.

Cosas de Flutter:
- **Los refs cambian** al redibujarse la pantalla: toma otro `snapshot` antes de usarlos, o busca por nombre.
- **Espera 0,5–1 s** entre acciones. Si escribes dos campos seguidos sin pausa, el primero se pierde: comprueba el valor en el `snapshot`.
- Las listas desplegables abren `menuitem`; los diálogos, `alertdialog`. Las listas largas solo publican lo visible: `N mousewheel 0 600`.
- Un `button` sin nombre es un ícono sin etiqueta: ubícalo con una captura, y repórtalo como mejora.
- Mira también la captura: el texto no muestra desbordes, colores ni elementos tapados.

## 4. Comprobar en la base de prueba
`D` = `node .claude/skills/probar-app/scripts/datos.mjs`

| Para | Comando |
|---|---|
| Listar o leer | `D leer tickets` · `D leer tickets/REQ-00001` |
| Preparar un caso | `D poner tickets/REQ-00050 '<json>'` (reemplaza el documento completo) |
| Empezar de cero | `D reiniciar` (también recarga `firestore.rules`) |

`poner` guarda las fechas como texto. Para un caso con fechas reales, agrégalo a `TICKETS` en `datos.mjs`.
Datos iniciales: REQ-00001 a 00004 son reparaciones (creado, evaluación, finalizado, anulado), REQ-00005 es garantía
de servicio y REQ-00006 de máquina nueva; 2 clientes y 2 repuestos (uno sin stock).

## 5. Reportar
Al dueño, en español y corto:
1. **Resultado:** funciona / falla / funciona con observaciones.
2. Tabla `Caso | Qué hice | Qué esperaba | Qué pasó`.
3. Por cada falla: pasos para repetirla, captura (`SendUserFile`, si está disponible) y causa probable con `archivo:línea`.
4. Qué **no** se probó.

Si pide "guárdala", plantea dejarla como prueba repetible antes de crearla.

## Lo que este entorno no prueba
- Correos, notificaciones y Cloud Functions: no se ejecutan (así ninguna prueba envía correos).
- Reglas de Storage: aquí solo se pide sesión. Las de Firestore **sí** se aplican, tal como están en el repositorio,
  que pueden diferir de las publicadas.
- Mapas y todo lo que venga de internet: el navegador solo puede hablar con esta computadora.
- Índices de Firestore: el emulador no los exige; una consulta puede funcionar aquí y pedir índice en la base real.
- El Historial se ordena en memoria (`EmuladorFirebase.docsPorIdDescendente`): el emulador no admite la consulta real.
