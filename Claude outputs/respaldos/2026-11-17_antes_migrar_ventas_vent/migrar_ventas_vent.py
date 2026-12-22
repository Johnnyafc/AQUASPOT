# Migra las ventas de repuesto existentes de REQ-xxxxx a VENT-xxxxx en Firestore REAL (aquaspot-postventa).
#
# Uso (desde la raiz del proyecto):
#   python -I "Claude outputs/respaldos/2026-11-17_antes_migrar_ventas_vent/migrar_ventas_vent.py" simular
#   python -I "Claude outputs/respaldos/2026-11-17_antes_migrar_ventas_vent/migrar_ventas_vent.py" aplicar
#   python -I "Claude outputs/respaldos/2026-11-17_antes_migrar_ventas_vent/migrar_ventas_vent.py" restaurar
#
# REQUISITO para 'aplicar': Cloud Functions desplegadas con el freno 'migradoDesde' (si no, la creacion
# del documento nuevo enviaria push de "Nuevo Requerimiento" y quizas correo al cliente).
#
# Por cada venta, en UNA escritura atomica (commit):
#   - crea tickets/VENT-0000N (copia exacta, id nuevo, codigoAnterior y migradoDesde = REQ viejo)
#   - borra tickets/REQ-xxxxx (solo si nadie lo cambio desde la lectura: precondicion updateTime)
#   - mueve facturacion_tickets/REQ-xxxxx -> VENT-0000N (si existe)
# Al final: metadata/alias_codigos.codigos (REQ -> VENT) y metadata/contadores.vent_count = N.
# Respaldo completo en ventas_antes.json (en esta carpeta); 'restaurar' lo revierte.
import json
import os
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

PROYECTO = "aquaspot-postventa"
RAIZ_DOCS = f"projects/{PROYECTO}/databases/(default)/documents"
BASE = f"https://firestore.googleapis.com/v1/{RAIZ_DOCS}"
AQUI = os.path.dirname(os.path.abspath(__file__))
RESPALDO = os.path.join(AQUI, "ventas_antes.json")
TOKEN = subprocess.run("gcloud auth print-access-token", shell=True, capture_output=True, text=True).stdout.strip()


def pedir(url, metodo="GET", cuerpo=None):
    req = urllib.request.Request(url, method=metodo,
                                 headers={"Authorization": f"Bearer {TOKEN}", "Content-Type": "application/json"})
    if cuerpo is not None:
        req.data = json.dumps(cuerpo).encode("utf-8")
    with urllib.request.urlopen(req, timeout=120) as r:
        texto = r.read().decode("utf-8")
        return json.loads(texto) if texto else {}


def obtener(ruta):
    try:
        return pedir(f"{BASE}/{ruta}")
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None
        raise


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


def commit(writes):
    return pedir(f"{BASE}:commit", "POST", {"writes": writes})


def nombre(ruta):
    return f"{RAIZ_DOCS}/{ruta}"


def s(v):
    return {"stringValue": v}


def fecha_creacion(doc):
    eventos = doc.get("fields", {}).get("historialEventos", {}).get("arrayValue", {}).get("values", [])
    fechas = []
    for e in eventos:
        ts = e.get("mapValue", {}).get("fields", {}).get("timestamp", {})
        valor = ts.get("timestampValue") or ts.get("stringValue")
        if valor:
            fechas.append(valor)
    return min(fechas) if fechas else "9999"


def planear():
    contadores = obtener("metadata/contadores") or {"fields": {}}
    vent_count = contadores.get("fields", {}).get("vent_count")
    if vent_count and int(next(iter(vent_count.values()))) > 0:
        sys.exit(f"ABORTADO: metadata/contadores.vent_count ya existe ({vent_count}); ya hay ventas VENT.")
    resumen = listar("tickets", ["tipoRequerimiento"])
    ids = [d["name"].split("/")[-1] for d in resumen
           if d.get("fields", {}).get("tipoRequerimiento", {}).get("stringValue") == "ventaRepuesto"]
    ya_vent = [i for i in ids if i.startswith("VENT-")]
    if ya_vent:
        sys.exit(f"ABORTADO: ya existen ventas VENT: {ya_vent}")
    ventas = []
    for tid in ids:
        if not tid.startswith("REQ-"):
            continue
        doc = obtener(f"tickets/{tid}")
        subcols = pedir(f"{BASE}/tickets/{tid}:listCollectionIds", "POST", {}).get("collectionIds", [])
        if subcols:
            sys.exit(f"ABORTADO: {tid} tiene subcolecciones {subcols}; hay que revisarlas antes de migrar.")
        ventas.append((fecha_creacion(doc), tid, doc))
    ventas.sort(key=lambda x: (x[0], x[1]))
    plan = []
    for n, (fecha, tid, doc) in enumerate(ventas, start=1):
        nuevo = f"VENT-{n:05d}"
        if obtener(f"tickets/{nuevo}") is not None:
            sys.exit(f"ABORTADO: tickets/{nuevo} ya existe.")
        fac = obtener(f"facturacion_tickets/{tid}")
        plan.append({"viejo": tid, "nuevo": nuevo, "creado": fecha, "ticket": doc, "facturacion": fac})
    return plan, contadores


def simular():
    plan, _ = planear()
    for p in plan:
        estado = p["ticket"]["fields"].get("estadoActual", {}).get("stringValue")
        print(f"  {p['viejo']} -> {p['nuevo']}  creado={p['creado'][:10]} estado={estado} "
              f"facturacion={'si' if p['facturacion'] else 'no'}")
    print(f"Total: {len(plan)} ventas. vent_count quedaria en {len(plan)}. (SIMULACION: no se escribio nada)")


def aplicar():
    plan, contadores = planear()
    alias_doc = obtener("metadata/alias_codigos")
    with open(RESPALDO, "w", encoding="utf-8") as f:
        json.dump({"plan": plan, "contadores": contadores, "alias": alias_doc}, f, ensure_ascii=False, indent=1)
    print(f"RESPALDO guardado: {RESPALDO}")
    hechos = []
    for p in plan:
        viejo, nuevo, doc, fac = p["viejo"], p["nuevo"], p["ticket"], p["facturacion"]
        campos = dict(doc["fields"])
        campos["id"] = s(nuevo)
        campos["codigoAnterior"] = s(viejo)
        campos["migradoDesde"] = s(viejo)
        writes = [
            {"update": {"name": nombre(f"tickets/{nuevo}"), "fields": campos}, "currentDocument": {"exists": False}},
            {"delete": nombre(f"tickets/{viejo}"), "currentDocument": {"updateTime": doc["updateTime"]}},
        ]
        if fac:
            campos_fac = dict(fac["fields"])
            if "ticketId" in campos_fac:
                campos_fac["ticketId"] = s(nuevo)
            writes += [
                {"update": {"name": nombre(f"facturacion_tickets/{nuevo}"), "fields": campos_fac},
                 "currentDocument": {"exists": False}},
                {"delete": nombre(f"facturacion_tickets/{viejo}"), "currentDocument": {"updateTime": fac["updateTime"]}},
            ]
        try:
            commit(writes)
            hechos.append(p)
            print(f"  OK {viejo} -> {nuevo}")
        except urllib.error.HTTPError as e:
            print(f"  FALLO {viejo} -> {nuevo}: {e.code} {e.read().decode('utf-8')[:200]}")
            print("  Se detiene la migracion. Lo hecho hasta aqui es consistente; correr 'restaurar' para revertir.")
            break
    if not hechos:
        return
    codigos = {}
    if alias_doc:
        codigos = {k: v.get("stringValue") for k, v in alias_doc.get("fields", {}).get("codigos", {})
                   .get("mapValue", {}).get("fields", {}).items()}
    codigos.update({p["viejo"]: p["nuevo"] for p in hechos})
    pedir(f"{BASE}/metadata/alias_codigos?updateMask.fieldPaths=codigos", "PATCH",
          {"fields": {"codigos": {"mapValue": {"fields": {k: s(v) for k, v in codigos.items()}}}}})
    pedir(f"{BASE}/metadata/contadores?updateMask.fieldPaths=vent_count", "PATCH",
          {"fields": {"vent_count": {"integerValue": str(len(hechos))}}})
    print(f"MIGRADAS: {len(hechos)} de {len(plan)} | alias_codigos y vent_count={len(hechos)} actualizados")


def restaurar():
    with open(RESPALDO, encoding="utf-8") as f:
        datos = json.load(f)
    for p in datos["plan"]:
        viejo, nuevo, doc, fac = p["viejo"], p["nuevo"], p["ticket"], p["facturacion"]
        writes = []
        if obtener(f"tickets/{nuevo}") is not None:
            writes.append({"delete": nombre(f"tickets/{nuevo}")})
        writes.append({"update": {"name": nombre(f"tickets/{viejo}"), "fields": doc["fields"]}})
        if fac:
            if obtener(f"facturacion_tickets/{nuevo}") is not None:
                writes.append({"delete": nombre(f"facturacion_tickets/{nuevo}")})
            writes.append({"update": {"name": nombre(f"facturacion_tickets/{viejo}"), "fields": fac["fields"]}})
        commit(writes)
        print(f"  restaurado {viejo} (borrado {nuevo})")
    alias = datos.get("alias")
    if alias:
        commit([{"update": {"name": alias["name"], "fields": alias.get("fields", {})}}])
    else:
        commit([{"delete": nombre("metadata/alias_codigos")}])
    vc = datos["contadores"].get("fields", {}).get("vent_count")
    if vc:
        pedir(f"{BASE}/metadata/contadores?updateMask.fieldPaths=vent_count", "PATCH", {"fields": {"vent_count": vc}})
    else:
        pedir(f"{BASE}/metadata/contadores?updateMask.fieldPaths=vent_count", "PATCH", {"fields": {}})
    print("RESTAURACION terminada.")


if __name__ == "__main__":
    modo = sys.argv[1] if len(sys.argv) > 1 else "simular"
    {"aplicar": aplicar, "restaurar": restaurar}.get(modo, simular)()
