# Devuelve stockReservado a los valores guardados en inventario_reservas_antes.json.
# Uso: python -I restaurar_reservas.py
import json, os, subprocess, urllib.error, urllib.parse, urllib.request

PROYECTO = "aquaspot-postventa"
BASE = f"https://firestore.googleapis.com/v1/projects/{PROYECTO}/databases/(default)/documents"
AQUI = os.path.dirname(os.path.abspath(__file__))
token = subprocess.run("gcloud auth print-access-token", shell=True, capture_output=True, text=True).stdout.strip()

with open(os.path.join(AQUI, "inventario_reservas_antes.json"), encoding="utf-8") as f:
    docs = json.load(f)

ok = 0
for d in docs:
    v = d["stockReservadoAntes"]
    fs = {"integerValue": str(int(v))} if float(v).is_integer() else {"doubleValue": float(v)}
    url = (f"{BASE}/inventario_bodega/{urllib.parse.quote(d['id'], safe='')}"
           f"?{urllib.parse.urlencode([('updateMask.fieldPaths', 'stockReservado')])}")
    req = urllib.request.Request(url, method="PATCH", data=json.dumps({"fields": {"stockReservado": fs}}).encode("utf-8"),
                                 headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"})
    try:
        urllib.request.urlopen(req, timeout=120).read()
        ok += 1
    except urllib.error.HTTPError as e:
        print("fallo", d["id"], e.code)
print(f"Restaurados {ok} de {len(docs)} documentos.")
