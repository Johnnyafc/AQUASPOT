import importlib.util, json, os, urllib.parse
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
spec = importlib.util.spec_from_file_location("cr", os.path.join(RAIZ, ".claude", "skills", "auditar-reservas", "corregir_reservas.py"))
cr = importlib.util.module_from_spec(spec); spec.loader.exec_module(cr)
a = json.load(open(os.path.join(AQUI, "antes.json"), encoding="utf-8"))
ev = a["ticket"]["fields"]["evaluacionTecnica"]["mapValue"]["fields"]
def patch(ruta, mascara, cuerpo):
    q = urllib.parse.urlencode([("updateMask.fieldPaths", m) for m in mascara])
    return cr.pedir(f"{cr.BASE}/{ruta}?{q}", "PATCH", {"fields": cuerpo})
patch("tickets/REQ-00154", ["evaluacionTecnica.actividades", "evaluacionTecnica.totalHorasHombre", "historialEventos"],
      {"evaluacionTecnica": {"mapValue": {"fields": {"actividades": ev["actividades"], "totalHorasHombre": ev["totalHorasHombre"]}}},
       "historialEventos": a["ticket"]["fields"]["historialEventos"]})
patch("catalogo_actividades/cosechadora_csc000036", ["itemsInternos"], {"itemsInternos": a["catalogo"]["fields"]["itemsInternos"]})
print("Restaurado REQ-00154 y catalogo CSC000036 a su estado anterior.")
