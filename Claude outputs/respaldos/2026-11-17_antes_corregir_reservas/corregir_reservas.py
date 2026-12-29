# Corrige inventario_bodega.stockReservado para que coincida con lo que justifican los tickets.
# Uso:  python -I corregir_reservas.py auditar      (solo lectura, muestra diferencias)
#       python -I corregir_reservas.py aplicar      (respalda en inventario_reservas_antes.json y corrige)
# Solo toca el campo stockReservado, con precondicion de updateTime (si alguien cambio el
# documento entre la lectura y la escritura, NO lo pisa y lo reporta).
import json, os, subprocess, sys, urllib.error, urllib.parse, urllib.request
from collections import defaultdict

PROYECTO = "aquaspot-postventa"
BASE = f"https://firestore.googleapis.com/v1/projects/{PROYECTO}/databases/(default)/documents"
AQUI = os.path.dirname(os.path.abspath(__file__))
token = subprocess.run("gcloud auth print-access-token", shell=True, capture_output=True, text=True).stdout.strip()


def pedir(url, metodo="GET", cuerpo=None):
    req = urllib.request.Request(url, method=metodo, headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"})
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


def calcular():
    inv = {}
    for d in listar("inventario_bodega"):
        f = plano(d)
        id_ = d["name"].split("/")[-1]
        cod = (f.get("codigo") or id_).strip().upper()
        inv[cod] = {"id": id_, "codigo": f.get("codigo"), "disp": float(f.get("stockDisponible") or 0),
                    "res": float(f.get("stockReservado") or 0), "updateTime": d["updateTime"]}
    esperado = defaultdict(float)
    tickets = listar("tickets", ["estadoActual", "equipo", "tipoRequerimiento", "usaFlujoReportesAutomaticos",
                                 "evaluacionTecnica.repuestosTaller", "itemsDespachoBodega"])
    for d in tickets:
        t = plano(d)
        estado = t.get("estadoActual")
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
        for c, n in need.items():
            pend = max(n - desp.get(c, 0.0), 0.0)
            if pend > 0 and c in inv:
                esperado[c] += pend
    difs = []
    for c, v in inv.items():
        e = esperado.get(c, 0.0)
        if abs(v["res"] - e) > 1e-9:
            difs.append({"clave": c, **v, "esperado": e})
    return inv, difs


def valor_fs(x):
    return {"integerValue": str(int(x))} if float(x).is_integer() else {"doubleValue": float(x)}


def parchar(id_, nuevo, update_time=None):
    params = [("updateMask.fieldPaths", "stockReservado")]
    if update_time:
        params.append(("currentDocument.updateTime", update_time))
    url = f"{BASE}/inventario_bodega/{urllib.parse.quote(id_, safe='')}?{urllib.parse.urlencode(params)}"
    return pedir(url, "PATCH", {"fields": {"stockReservado": valor_fs(nuevo)}})


def main():
    modo = sys.argv[1] if len(sys.argv) > 1 else "auditar"
    inv, difs = calcular()
    print(f"inventario: {len(inv)} codigos | con diferencia: {len(difs)} | "
          f"reservado real total={sum(v['res'] for v in inv.values()):g} "
          f"| de mas={sum(d['res'] - d['esperado'] for d in difs if d['res'] > d['esperado']):g} "
          f"| de menos={sum(d['esperado'] - d['res'] for d in difs if d['res'] < d['esperado']):g}")
    if modo != "aplicar":
        for d in sorted(difs, key=lambda x: -abs(x["res"] - x["esperado"]))[:60]:
            print(f"  {d['clave']:20} reservado={d['res']:g} esperado={d['esperado']:g}")
        return
    ruta = os.path.join(AQUI, "inventario_reservas_antes.json")
    with open(ruta, "w", encoding="utf-8") as f:
        json.dump([{"id": d["id"], "codigo": d["codigo"], "stockReservadoAntes": d["res"],
                    "stockDisponible": d["disp"], "esperado": d["esperado"], "updateTime": d["updateTime"]}
                   for d in difs], f, ensure_ascii=False, indent=2)
    print(f"RESPALDO guardado: {ruta} ({len(difs)} documentos)")
    ok, fallos = 0, []
    for d in difs:
        try:
            parchar(d["id"], d["esperado"], d["updateTime"])
            ok += 1
        except urllib.error.HTTPError as e:
            fallos.append((d["clave"], e.code, e.read().decode("utf-8")[:120]))
    print(f"CORREGIDOS: {ok} | omitidos por cambio concurrente o error: {len(fallos)}")
    for x in fallos:
        print("  ", x)


main()
