import importlib.util, json, os, urllib.parse
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
spec = importlib.util.spec_from_file_location("cr", os.path.join(RAIZ, ".claude", "skills", "auditar-reservas", "corregir_reservas.py"))
cr = importlib.util.module_from_spec(spec); spec.loader.exec_module(cr)
a = json.load(open(os.path.join(AQUI, "antes.json"), encoding="utf-8"))
# 1) recrea REQ-00161 (si ya existe no lo pisa)
try:
    cr.pedir(f"{cr.BASE}/tickets?documentId=REQ-00161", "POST", {"fields": a["ticket"]["fields"]})
    print("REQ-00161 recreado")
except Exception as e:
    print("REQ-00161 no se recreo:", str(e)[:80])
# 2) borra VENT-00010 si existe
try:
    cr.pedir(f"{cr.BASE}/tickets/VENT-00010", "DELETE"); print("VENT-00010 borrado")
except Exception as e:
    print("VENT-00010 no se borro:", str(e)[:80])
# 3) vent_count a 9
q = urllib.parse.urlencode([("updateMask.fieldPaths", "vent_count")])
cr.pedir(f"{cr.BASE}/metadata/contadores?{q}", "PATCH", {"fields": {"vent_count": {"integerValue": "9"}}})
print("vent_count = 9")
