# Carga el catalogo propio de camaroneras de Maquinaria en el Firestore REAL
# (documento catalogos/camaroneras_maquinaria, campo "nombres").
#
# Uso (desde la raiz del proyecto; requiere gcloud con sesion iniciada):
#   python -I -X utf8 tool/cargar_camaroneras_maquinaria.py ver       (solo lectura, no escribe)
#   python -I -X utf8 tool/cargar_camaroneras_maquinaria.py aplicar   (respalda y escribe: SOLO con el si del dueno)
#
# Lee tool/camaroneras_maquinaria.json (64 nombres en mayusculas, sin repetir). Antes de escribir guarda
# el documento actual en "Claude outputs/respaldos/<fecha>_antes_camaroneras_maquinaria/". Solo toca ese documento.
import datetime
import json
import os
import subprocess
import sys
import urllib.request

PROYECTO = "aquaspot-postventa"
DOC = f"https://firestore.googleapis.com/v1/projects/{PROYECTO}/databases/(default)/documents/catalogos/camaroneras_maquinaria"
RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


def token():
    return subprocess.run("gcloud auth print-access-token", shell=True, capture_output=True, text=True).stdout.strip()


def pedir(metodo, url, cuerpo=None):
    datos = json.dumps(cuerpo).encode("utf-8") if cuerpo is not None else None
    req = urllib.request.Request(url, data=datos, method=metodo, headers={
        "Authorization": f"Bearer {token()}", "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            return json.loads(r.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None
        raise


def nombres_actuales(doc):
    if not doc:
        return []
    valores = doc.get("fields", {}).get("nombres", {}).get("arrayValue", {}).get("values", [])
    return [v.get("stringValue", "") for v in valores]


def main():
    modo = sys.argv[1] if len(sys.argv) > 1 else "ver"
    nuevos = json.load(open(os.path.join(RAIZ, "tool", "camaroneras_maquinaria.json"), encoding="utf-8"))
    actual = pedir("GET", DOC)
    antes = nombres_actuales(actual)
    print(f"En el catalogo hay {len(antes)} nombres; el archivo trae {len(nuevos)}.")
    if modo != "aplicar":
        print("Solo lectura: no se escribio nada.")
        return
    carpeta = os.path.join(RAIZ, "Claude outputs", "respaldos",
                           datetime.date.today().isoformat() + "_antes_camaroneras_maquinaria")
    os.makedirs(carpeta, exist_ok=True)
    json.dump(actual, open(os.path.join(carpeta, "documento_antes.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    cuerpo = {"fields": {"nombres": {"arrayValue": {"values": [{"stringValue": n} for n in nuevos]}}}}
    pedir("PATCH", DOC + "?updateMask.fieldPaths=nombres", cuerpo)
    print(f"Listo: {len(nuevos)} nombres cargados. Respaldo en {carpeta}")


main()
