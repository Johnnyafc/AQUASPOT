# Backfill de la reserva OFICIAL (stockReservadoAprobado) en Firestore REAL.
#
# Uso (desde la raiz del proyecto):
#   python -X utf8 backfill_reserva_oficial.py previsualizar       -> SOLO LECTURA
#   python -X utf8 backfill_reserva_oficial.py aplicar             -> respaldo + escritura
#   python -X utf8 backfill_reserva_oficial.py restaurar <carpeta> -> deja todo como antes
#
# Reglas (mismas que ReservaAprobadaService): ticket activo, con flujo automatico,
# no venta, con repuestos pendientes, sin reservaPendienteLiberada, y en
# costos/compras/bodega/procesoTrabajo (o OT). Su pendiente se suma a
# stockReservadoAprobado del codigo y el ticket queda con reservaAprobadaAplicada
# y fechaReservaAprobada (OV anexada / garantia aprobada / evaluacion).
#
# Escrituras: solo esos campos (updateMask) y con precondicion de updateTime:
# si alguien cambio el documento entre la lectura y la escritura, NO lo pisa y
# lo reporta. Los tickets ya marcados se saltan (no se cuenta dos veces).
import datetime
import json
import os
import shutil
import sys
import urllib.error
import urllib.parse
from collections import defaultdict

sys.path.insert(0, os.path.join(os.getcwd(), ".claude", "skills", "auditar-reservas"))
import corregir_reservas as cr  # token, pedir, listar, plano

BASE = cr.BASE
RESPALDOS = os.path.join(os.getcwd(), "Claude outputs", "respaldos")
ESTADOS_APROBADOS = {"costos", "compras", "bodega", "procesoTrabajo"}
SIN_NECESIDAD = {"validacionFacturacion", "entrega", "finalizado", "anulado"}


def fecha_aprobacion(t):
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
    for d in cr.listar("inventario_bodega", ["codigo", "stockDisponible", "stockReservado", "stockReservadoAprobado"]):
        f = cr.plano(d)
        id_ = d["name"].split("/")[-1]
        cod = (f.get("codigo") or id_).strip().upper()
        inv[cod] = {"id": id_, "disp": float(f.get("stockDisponible") or 0),
                    "aprob": f.get("stockReservadoAprobado"), "updateTime": d["updateTime"]}
    tickets = cr.listar("tickets", [
        "estadoActual", "equipo", "tipoRequerimiento", "usaFlujoReportesAutomaticos",
        "evaluacionTecnica.repuestosTaller", "itemsDespachoBodega", "reservaPendienteLiberada",
        "reservaAprobadaAplicada", "fechaReservaAprobada", "historialEventos",
    ])
    aprobado = defaultdict(float)
    a_marcar = []
    for d in tickets:
        t = cr.plano(d)
        tid = d["name"].split("/")[-1]
        estado = t.get("estadoActual")
        if t.get("reservaPendienteLiberada") is True or estado in SIN_NECESIDAD:
            continue
        if t.get("reservaAprobadaAplicada") is True:
            continue  # ya marcado por la app: su reserva ya esta en el contador
        es_mi = t.get("tipoRequerimiento") == "mantenimientoInterno"
        usa = (t.get("usaFlujoReportesAutomaticos") is True or t.get("equipo") == "Caracol") \
            and t.get("tipoRequerimiento") != "ventaRepuesto"
        rep = (t.get("evaluacionTecnica") or {}).get("repuestosTaller") or []
        if not usa or not rep or not (es_mi or estado in ESTADOS_APROBADOS):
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
        pendiente = {c: n - desp.get(c, 0.0) for c, n in need.items() if n - desp.get(c, 0.0) > 0}
        if not pendiente:
            continue
        for c, p in pendiente.items():
            if c in inv:
                aprobado[c] += p
        a_marcar.append({"ticket": tid, "estado": estado, "updateTime": d["updateTime"],
                         "fecha": fecha_aprobacion(t), "pendiente": pendiente})
    return inv, aprobado, a_marcar


def mostrar(inv, aprobado, a_marcar):
    print(f"Tickets a marcar: {len(a_marcar)}")
    for t in a_marcar:
        print(f"  {t['ticket']:10} {t['estado']:14} fecha {t['fecha']}  {len(t['pendiente'])} codigos, "
              f"{sum(t['pendiente'].values()):g} unidades")
    print(f"Codigos a escribir: {len(aprobado)} | total oficial {sum(aprobado.values()):g}")
    for c, v in sorted(aprobado.items(), key=lambda x: -x[1]):
        actual = inv[c]["aprob"]
        nuevo = (float(actual) if actual is not None else 0.0) + v
        print(f"  {c:14} actual {actual if actual is not None else '(no existe)'} -> {nuevo:g}"
              f"   (fisico {inv[c]['disp']:g})")


def patch(ruta, campos, update_time=None):
    params = [("updateMask.fieldPaths", k) for k in campos]
    if update_time:
        params.append(("currentDocument.updateTime", update_time))
    fields = {k: v for k, v in campos.items() if v is not None}
    url = f"{BASE}/{ruta}?{urllib.parse.urlencode(params)}"
    return cr.pedir(url, "PATCH", {"fields": fields})


def numero(x):
    return {"integerValue": str(int(x))} if float(x).is_integer() else {"doubleValue": float(x)}


def aplicar():
    inv, aprobado, a_marcar = calcular()
    mostrar(inv, aprobado, a_marcar)
    if not a_marcar:
        print("Nada que hacer.")
        return
    sello = datetime.datetime.now().strftime("%Y-%m-%d_%H%M%S")
    carpeta = os.path.join(RESPALDOS, f"{sello}_antes_backfill_reserva_oficial")
    os.makedirs(carpeta, exist_ok=False)
    respaldo = {
        "inventario": [{"codigo": c, "id": inv[c]["id"], "stockReservadoAprobadoAntes": inv[c]["aprob"],
                        "sumado": v} for c, v in aprobado.items()],
        "tickets": [{"ticket": t["ticket"], "pendiente": t["pendiente"], "fecha": t["fecha"]} for t in a_marcar],
    }
    with open(os.path.join(carpeta, "respaldo.json"), "w", encoding="utf-8") as f:
        json.dump(respaldo, f, ensure_ascii=False, indent=2)
    shutil.copy(os.path.abspath(__file__), os.path.join(carpeta, "backfill_reserva_oficial.py"))
    print(f"RESPALDO: {carpeta}")

    ok, fallos = 0, []
    for c, v in aprobado.items():
        actual = float(inv[c]["aprob"]) if inv[c]["aprob"] is not None else 0.0
        try:
            patch(f"inventario_bodega/{urllib.parse.quote(inv[c]['id'], safe='')}",
                  {"stockReservadoAprobado": numero(actual + v)}, inv[c]["updateTime"])
            ok += 1
        except urllib.error.HTTPError as e:
            fallos.append((c, e.code, e.read().decode("utf-8")[:120]))
    for t in a_marcar:
        campos = {"reservaAprobadaAplicada": {"booleanValue": True}}
        if t["fecha"]:
            campos["fechaReservaAprobada"] = {"timestampValue": t["fecha"]}
        try:
            patch(f"tickets/{urllib.parse.quote(t['ticket'], safe='')}", campos, t["updateTime"])
            ok += 1
        except urllib.error.HTTPError as e:
            fallos.append((t["ticket"], e.code, e.read().decode("utf-8")[:120]))
    print(f"ESCRITOS: {ok} | omitidos por cambio concurrente o error: {len(fallos)}")
    for x in fallos:
        print("  ", x)


def restaurar(carpeta):
    with open(os.path.join(carpeta, "respaldo.json"), encoding="utf-8") as f:
        r = json.load(f)
    for i in r["inventario"]:
        antes = i["stockReservadoAprobadoAntes"]
        # Si el campo no existia, se borra (updateMask sin valor = borrar).
        patch(f"inventario_bodega/{urllib.parse.quote(i['id'], safe='')}",
              {"stockReservadoAprobado": numero(antes) if antes is not None else None})
    for t in r["tickets"]:
        patch(f"tickets/{urllib.parse.quote(t['ticket'], safe='')}",
              {"reservaAprobadaAplicada": None, "fechaReservaAprobada": None})
    print(f"Restaurado: {len(r['inventario'])} codigos y {len(r['tickets'])} tickets.")


if __name__ == "__main__":
    modo = sys.argv[1] if len(sys.argv) > 1 else "previsualizar"
    if modo == "previsualizar":
        mostrar(*calcular())
        print("\n(SOLO LECTURA: no se escribio nada)")
    elif modo == "aplicar":
        aplicar()
    elif modo == "restaurar":
        restaurar(sys.argv[2])
    else:
        print("Modo desconocido:", modo)
