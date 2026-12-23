# Audita y corrige los DOS contadores de reserva de inventario_bodega en Firestore REAL
# (proyecto aquaspot-postventa):
#   - stockReservado          (guia de compra: todo lo apartado desde la Evaluacion Tecnica)
#   - stockReservadoAprobado  (reserva OFICIAL: solo requerimientos que ya pasaron a Costos, u OT)
# y la marca reservaAprobadaAplicada / fechaReservaAprobada de los tickets oficiales.
#
# Uso (desde la raiz del proyecto):
#   python -I .claude/skills/auditar-reservas/corregir_reservas.py auditar
#   python -I .claude/skills/auditar-reservas/corregir_reservas.py aplicar
#   python -I .claude/skills/auditar-reservas/corregir_reservas.py restaurar [carpeta_de_respaldo]
#
# - auditar:   SOLO LECTURA. Muestra los codigos cuyos contadores no coinciden con lo que justifican
#              los tickets, y los tickets oficiales que aun no estan marcados.
# - aplicar:   guarda el respaldo en "Claude outputs/respaldos/<fecha-hora>_antes_corregir_reservas/"
#              y corrige. Solo toca stockReservado / stockReservadoAprobado (inventario) y
#              reservaAprobadaAplicada / fechaReservaAprobada (tickets), con precondicion de
#              updateTime: si alguien cambio el documento entre la lectura y la escritura, NO lo pisa.
# - restaurar: devuelve todo a los valores del respaldo (por defecto, el mas reciente). Los campos que
#              no existian se borran.
#
# Requiere la sesion de gcloud iniciada (gcloud auth print-access-token).
#
# Esperado por codigo (pendiente = repuestosTaller.cantidad - itemsDespachoBodega.cantidadDespachada,
# sin negativos; solo tickets con flujo automatico -usaFlujoReportesAutomaticos o Caracol-, no ventas,
# con repuestos y sin reservaPendienteLiberada):
#   - stockReservado:         tickets no anulados ni finalizados.
#   - stockReservadoAprobado: tickets OFICIALES (mismas reglas que ReservaAprobadaService): marcados, OT,
#                             o en costos/compras/bodega/procesoTrabajo; nunca en validacionFacturacion,
#                             entrega, finalizado ni anulado.
import datetime
import glob
import json
import os
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
from collections import defaultdict

PROYECTO = "aquaspot-postventa"
BASE = f"https://firestore.googleapis.com/v1/projects/{PROYECTO}/databases/(default)/documents"
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
RESPALDOS = os.path.join(RAIZ, "Claude outputs", "respaldos")
ARCHIVO = "reservas_antes.json"            # formato actual (dos contadores + tickets)
ARCHIVO_ANTIGUO = "inventario_reservas_antes.json"  # respaldos de antes del 19/11 (solo stockReservado)

CONTADORES = ("stockReservado", "stockReservadoAprobado")
ESTADOS_APROBADOS = {"costos", "compras", "bodega", "procesoTrabajo"}
SIN_NECESIDAD = {"validacionFacturacion", "entrega", "finalizado", "anulado"}


def token():
    return subprocess.run("gcloud auth print-access-token", shell=True, capture_output=True, text=True).stdout.strip()


TOKEN = token()


def pedir(url, metodo="GET", cuerpo=None):
    req = urllib.request.Request(url, method=metodo,
                                 headers={"Authorization": f"Bearer {TOKEN}", "Content-Type": "application/json"})
    if cuerpo is not None:
        req.data = json.dumps(cuerpo).encode("utf-8")
    with urllib.request.urlopen(req, timeout=120) as r:
        return json.load(r)


def listar(col, masks=None):
    docs, tok = [], None
    while True:
        params = [("pageSize", "300")] + [("mask.fieldPaths", m) for m in (masks or [])]
        if tok:
            params.append(("pageToken", tok))
        data = pedir(f"{BASE}/{col}?{urllib.parse.urlencode(params)}")
        docs += data.get("documents", [])
        tok = data.get("nextPageToken")
        if not tok:
            return docs


def val(v):
    if v is None:
        return None
    k, x = next(iter(v.items()))
    if k == "integerValue":
        return int(x)
    if k == "doubleValue":
        return float(x)
    if k == "mapValue":
        return {a: val(b) for a, b in x.get("fields", {}).items()}
    if k == "arrayValue":
        return [val(i) for i in x.get("values", [])]
    if k == "nullValue":
        return None
    return x


def plano(d):
    return {k: val(v) for k, v in d.get("fields", {}).items()}


def fecha_aprobacion(t):
    """Orden de llegada del reparto oficial (igual que ReservaAprobadaService.fechaAprobacion)."""
    eventos = t.get("historialEventos") or []
    for e in eventos:
        if e.get("proceso") == "aprobacionCliente" and e.get("hito") == "fin":
            return e.get("timestamp")
    for e in eventos:
        if (e.get("accion") or "").upper().startswith("GARANTÍA APROBADA"):
            return e.get("timestamp")
    for e in eventos:
        if e.get("proceso") == "evaluacion" and e.get("hito") == "fin":
            return e.get("timestamp")
    return None


def calcular():
    inv = {}
    for d in listar("inventario_bodega", ["codigo", "stockDisponible", *CONTADORES]):
        f = plano(d)
        id_ = d["name"].split("/")[-1]
        cod = (f.get("codigo") or id_).strip().upper()
        inv[cod] = {"id": id_, "codigo": f.get("codigo"), "disp": float(f.get("stockDisponible") or 0),
                    # None = el campo no existe en el documento (se lee como 0 en la app).
                    "stockReservado": f.get("stockReservado"),
                    "stockReservadoAprobado": f.get("stockReservadoAprobado"),
                    "updateTime": d["updateTime"]}
    esperado = {c: defaultdict(float) for c in CONTADORES}
    a_marcar = []
    tickets = listar("tickets", ["estadoActual", "equipo", "tipoRequerimiento", "usaFlujoReportesAutomaticos",
                                 "evaluacionTecnica.repuestosTaller", "itemsDespachoBodega",
                                 "reservaPendienteLiberada", "reservaAprobadaAplicada", "historialEventos"])
    for d in tickets:
        t = plano(d)
        estado = t.get("estadoActual")
        # Desde 2026-11-17 al cerrar Proceso de Trabajo (y al anular) se libera lo
        # pendiente y el ticket queda marcado: ya no aparta nada.
        if t.get("reservaPendienteLiberada") is True:
            continue
        usa = (t.get("usaFlujoReportesAutomaticos") is True or t.get("equipo") == "Caracol") \
            and t.get("tipoRequerimiento") != "ventaRepuesto"
        rep = (t.get("evaluacionTecnica") or {}).get("repuestosTaller") or []
        if not usa or not rep or estado in ("anulado", "finalizado"):
            continue
        need, desp = defaultdict(float), defaultdict(float)
        for r in rep:
            c = (r.get("codigo") or "").strip().upper()
            if c:
                need[c] += float(r.get("cantidad") or 0)
        for i in (t.get("itemsDespachoBodega") or []):
            c = (i.get("codigo") or "").strip().upper()
            if c:
                desp[c] += float(i.get("cantidadDespachada") or 0)
        pendiente = {c: max(n - desp.get(c, 0.0), 0.0) for c, n in need.items()}
        pendiente = {c: p for c, p in pendiente.items() if p > 0 and c in inv}
        for c, p in pendiente.items():
            esperado["stockReservado"][c] += p

        marcado = t.get("reservaAprobadaAplicada") is True
        oficial = estado not in SIN_NECESIDAD and (
            marcado or t.get("tipoRequerimiento") == "mantenimientoInterno" or estado in ESTADOS_APROBADOS)
        if not oficial or not pendiente:
            continue
        for c, p in pendiente.items():
            esperado["stockReservadoAprobado"][c] += p
        if not marcado:
            a_marcar.append({"ticket": d["name"].split("/")[-1], "estado": estado,
                             "fecha": fecha_aprobacion(t), "updateTime": d["updateTime"],
                             "unidades": sum(pendiente.values())})

    difs = []  # un elemento por codigo con diferencia en alguno de los dos contadores
    for c, v in inv.items():
        cambios = {}
        for campo in CONTADORES:
            actual = float(v[campo] or 0)
            e = esperado[campo].get(c, 0.0)
            # Un campo inexistente que deberia ser 0 no se crea: la app ya lo lee como 0.
            if abs(actual - e) > 1e-9:
                cambios[campo] = e
        if cambios:
            difs.append({"clave": c, **v, "cambios": cambios})
    return inv, difs, a_marcar


def resumen(inv, difs, a_marcar):
    print(f"inventario: {len(inv)} codigos | tickets oficiales sin marcar: {len(a_marcar)}")
    for campo in CONTADORES:
        con = [d for d in difs if campo in d["cambios"]]
        de_mas = sum(float(d[campo] or 0) - d["cambios"][campo] for d in con if float(d[campo] or 0) > d["cambios"][campo])
        de_menos = sum(d["cambios"][campo] - float(d[campo] or 0) for d in con if float(d[campo] or 0) < d["cambios"][campo])
        total = sum(float(v[campo] or 0) for v in inv.values())
        print(f"  {campo:23} con diferencia: {len(con):4} | total real={total:g} | de mas={de_mas:g} | de menos={de_menos:g}")


def auditar():
    inv, difs, a_marcar = calcular()
    resumen(inv, difs, a_marcar)
    for campo in CONTADORES:
        con = [d for d in difs if campo in d["cambios"]]
        if not con:
            continue
        print(f"\n{campo} (peores 30):")
        for d in sorted(con, key=lambda x: -abs(float(x[campo] or 0) - x["cambios"][campo]))[:30]:
            print(f"  {d['clave']:20} real={d[campo] if d[campo] is not None else '(no existe)'} "
                  f"esperado={d['cambios'][campo]:g}")
    if a_marcar:
        print("\nTickets oficiales sin marcar (se marcan al aplicar):")
        for t in a_marcar:
            print(f"  {t['ticket']:12} {t['estado']:14} fecha {t['fecha']}  {t['unidades']:g} unidades")


def valor_fs(x):
    return {"integerValue": str(int(x))} if float(x).is_integer() else {"doubleValue": float(x)}


def patch(ruta, campos, update_time=None):
    """PATCH solo de [campos]; un valor None BORRA el campo (updateMask sin valor)."""
    params = [("updateMask.fieldPaths", k) for k in campos]
    if update_time:
        params.append(("currentDocument.updateTime", update_time))
    url = f"{BASE}/{ruta}?{urllib.parse.urlencode(params)}"
    return pedir(url, "PATCH", {"fields": {k: v for k, v in campos.items() if v is not None}})


def aplicar():
    inv, difs, a_marcar = calcular()
    resumen(inv, difs, a_marcar)
    if not difs and not a_marcar:
        print("Nada que corregir.")
        return
    # Fecha Y hora en el nombre: dos correcciones el mismo día nunca se pisan.
    sello = datetime.datetime.now().strftime("%Y-%m-%d_%H%M%S")
    carpeta = os.path.join(RESPALDOS, f"{sello}_antes_corregir_reservas")
    os.makedirs(carpeta, exist_ok=False)
    ruta = os.path.join(carpeta, ARCHIVO)
    with open(ruta, "w", encoding="utf-8") as f:
        json.dump({
            "inventario": [{"id": d["id"], "codigo": d["codigo"], "stockDisponible": d["disp"],
                            "antes": {c: d[c] for c in d["cambios"]}, "nuevo": d["cambios"],
                            "updateTime": d["updateTime"]} for d in difs],
            "ticketsMarcados": [{"ticket": t["ticket"], "fecha": t["fecha"]} for t in a_marcar],
        }, f, ensure_ascii=False, indent=2)
    print(f"RESPALDO guardado: {ruta} ({len(difs)} codigos, {len(a_marcar)} tickets)")
    ok, fallos = 0, []
    for d in difs:
        try:
            patch(f"inventario_bodega/{urllib.parse.quote(d['id'], safe='')}",
                  {c: valor_fs(v) for c, v in d["cambios"].items()}, d["updateTime"])
            ok += 1
        except urllib.error.HTTPError as e:
            fallos.append((d["clave"], e.code, e.read().decode("utf-8")[:120]))
    for t in a_marcar:
        campos = {"reservaAprobadaAplicada": {"booleanValue": True}}
        if t["fecha"]:
            campos["fechaReservaAprobada"] = {"timestampValue": t["fecha"]}
        try:
            patch(f"tickets/{urllib.parse.quote(t['ticket'], safe='')}", campos, t["updateTime"])
            ok += 1
        except urllib.error.HTTPError as e:
            fallos.append((t["ticket"], e.code, e.read().decode("utf-8")[:120]))
    print(f"CORREGIDOS: {ok} | omitidos por cambio concurrente o error: {len(fallos)}")
    for x in fallos:
        print("  ", x)


def restaurar(carpeta=None):
    if not carpeta:
        candidatas = sorted(
            glob.glob(os.path.join(RESPALDOS, "*_antes_corregir_reservas", ARCHIVO))
            + glob.glob(os.path.join(RESPALDOS, "*_antes_corregir_reservas", ARCHIVO_ANTIGUO)),
            key=os.path.getmtime)
        if not candidatas:
            print("No hay respaldos.")
            return
        ruta = candidatas[-1]
    else:
        nueva = os.path.join(carpeta, ARCHIVO)
        ruta = nueva if os.path.exists(nueva) else os.path.join(carpeta, ARCHIVO_ANTIGUO)
    with open(ruta, encoding="utf-8") as f:
        datos = json.load(f)
    if isinstance(datos, list):  # respaldo antiguo: solo stockReservado
        inventario = [{"id": d["id"], "antes": {"stockReservado": d["stockReservadoAntes"]}} for d in datos]
        tickets = []
    else:
        inventario, tickets = datos["inventario"], datos.get("ticketsMarcados", [])
    ok = 0
    for d in inventario:
        try:
            patch(f"inventario_bodega/{urllib.parse.quote(d['id'], safe='')}",
                  {c: (valor_fs(v) if v is not None else None) for c, v in d["antes"].items()})
            ok += 1
        except urllib.error.HTTPError as e:
            print("fallo", d["id"], e.code)
    for t in tickets:
        try:
            patch(f"tickets/{urllib.parse.quote(t['ticket'], safe='')}",
                  {"reservaAprobadaAplicada": None, "fechaReservaAprobada": None})
            ok += 1
        except urllib.error.HTTPError as e:
            print("fallo", t["ticket"], e.code)
    print(f"Restaurados {ok} de {len(inventario) + len(tickets)} documentos desde {ruta}")


if __name__ == "__main__":
    modo = sys.argv[1] if len(sys.argv) > 1 else "auditar"
    if modo == "aplicar":
        aplicar()
    elif modo == "restaurar":
        restaurar(sys.argv[2] if len(sys.argv) > 2 else None)
    else:
        auditar()
