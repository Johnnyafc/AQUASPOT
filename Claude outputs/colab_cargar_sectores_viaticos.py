# =============================================================================
# Colab: cargar "Sectores y viáticos" (Asistencia en sitio) desde el Excel
#        PLAN_DE_MTTO_SPOSTVENTA.xlsx, hoja "COSTO LOGÍSTICO" → Firestore
#
# Qué crea (solo para el equipo indicado en EQUIPO, por defecto Cosechadora):
#
#   sectores_asistencia/{equipo}_{sector}      ej. cosechadora_sector_a
#     equipo, nombre, descripcion, orden, activo
#     camaroneras: [{nombre, kmIdaVuelta, minutosIdaVuelta, peajes, activa}]
#     valoresSector: {horasViaje, desayunos, almuerzos, meriendas, peajes,
#                     diasVehiculo, km}            (cantidades del Excel)
#     comidasPorDefecto: {desayuno, almuerzo, merienda}   (cantidad > 0)
#     rubrosExcel: {horaHombre|desayuno|...: {codigo, descripcion, unidad,
#                   cantidad, costoUnitario, costoTotal, pvpUnitario, pvpTotal}}
#     otrosRubrosExcel: [...]   (filas que no son ninguno de los 7 rubros)
#     totalExcel: {descripcion, costo, pvp}
#     promedioCamaronerasExcel: {km, horas, peajes}   (fila de promedios)
#     notas: [...]              (comentarios sueltos del Excel)
#     origen: {archivo, hoja, filaExcel}, creadoEn, actualizadoEn
#
#   tarifas_asistencia/{Equipo}                ej. Cosechadora
#     equipo, horaHombre, desayuno, almuerzo, merienda, peaje, vehiculoDia,
#     vehiculoKm   → cada uno {costo, pvp, unidad, descripcion}
#     origen, creadoEn, actualizadoEn
#
# Cómo usarlo en Google Colab:
#   1. Firebase Console → Configuración del proyecto → Cuentas de servicio →
#      "Generar nueva clave privada" (.json). NO lo compartas.
#   2. Pega este script en una celda y ejecútalo con MODO_PRUEBA = True.
#      Te pedirá subir (a) el .json de la credencial y (b) el Excel. Ambos se
#      usan solo en memoria y se borran del disco de Colab al subirlos.
#      Solo muestra lo que se cargaría y qué documentos ya existen.
#   3. Si todo está bien, pon MODO_PRUEBA = False y vuelve a ejecutar.
#      - Los documentos que YA existen NO se tocan (salvo SOBRESCRIBIR = True).
#      - Antes de escribir guarda (y descarga) un respaldo JSON de los
#        documentos existentes que se vayan a sobrescribir.
#   4. Al cerrar Colab la credencial desaparece (nunca quedó en disco).
# =============================================================================

# !pip install -q firebase-admin openpyxl   # (descomenta si falla el import)

import io
import json
import os
import re
import unicodedata
from datetime import datetime

import openpyxl

# ----------------------------- CONFIGURACIÓN ---------------------------------
EQUIPO = "Cosechadora"                     # equipo al que pertenecen los sectores
HOJA = "COSTO LOGISTICO"                   # se busca sin importar tildes/mayúsculas
COLECCION_SECTORES = "sectores_asistencia"
COLECCION_TARIFAS = "tarifas_asistencia"
MODO_PRUEBA = True                         # True = no escribe nada; False = aplica
SOBRESCRIBIR = False                       # True = reemplaza documentos existentes
# -----------------------------------------------------------------------------

RUBROS = [  # (clave en Firestore, texto que aparece en la DESCRIPCION del Excel)
    ("horaHombre", "tiempo de viaje"),
    ("desayuno", "desayuno"),
    ("almuerzo", "almuerzo"),
    ("merienda", "merienda"),
    ("peaje", "peaje"),
    ("vehiculoDia", "por dia"),
    ("vehiculoKm", "por km"),
]


def normalizar(texto):
    """Minúsculas, sin tildes y sin espacios extra (para comparar)."""
    t = unicodedata.normalize("NFD", str(texto or "")).encode("ascii", "ignore").decode()
    return " ".join(t.lower().split())


def slug(texto):
    return re.sub(r"[^a-z0-9]+", "_", normalizar(texto)).strip("_")


def num(v):
    if v is None or v == "":
        return None
    try:
        return round(float(v), 4)
    except (TypeError, ValueError):
        return None


def texto(v):
    return str(v).strip() if v not in (None, "") else ""


def es_nota(v):
    """Comentario suelto: texto que no es un número."""
    return v not in (None, "") and num(v) is None and texto(v) != ""


def leer_excel(contenido, nombre_archivo, equipo):
    wb = openpyxl.load_workbook(io.BytesIO(contenido), data_only=True)
    hojas = [w for w in wb.worksheets if normalizar(w.title).startswith(normalizar(HOJA))]
    if not hojas:
        raise SystemExit(f"No encontré la hoja '{HOJA}'. Hojas: {[w.title for w in wb.worksheets]}")
    ws = hojas[0]
    filas = [list(r) for r in ws.iter_rows(values_only=True)]

    def cel(r, c):
        return filas[r][c] if 0 <= r < len(filas) and c < len(filas[r]) else None

    # --- Bloques de costos (izquierda): título en col A, luego fila "PUNTO",
    #     filas de rubros y la fila "TOTAL DE ASISTENCIA EN SITIO".
    izq = []
    for r in range(len(filas)):
        titulo = cel(r, 0)
        if not (titulo and normalizar(cel(r + 1, 0)) == "punto"):
            continue
        bloque = {"nombre": texto(titulo), "rubros": {}, "otros": [], "notas": [], "fila": r + 1}
        k = r + 2
        while k < len(filas) and not normalizar(cel(k, 1)).startswith("total") and normalizar(cel(k, 0)) != "total":
            if any(cel(k, c) not in (None, "") for c in range(1, 9)):
                fila = {
                    "codigo": texto(cel(k, 1)),
                    "descripcion": texto(cel(k, 2)),
                    "unidad": texto(cel(k, 3)),
                    "cantidad": num(cel(k, 4)),
                    "costoUnitario": num(cel(k, 5)),
                    "costoTotal": num(cel(k, 6)),
                    "pvpUnitario": num(cel(k, 7)),
                    "pvpTotal": num(cel(k, 8)),
                }
                desc = normalizar(cel(k, 2))
                clave = next((c for c, palabra in RUBROS if palabra in desc), None)
                if clave and clave not in bloque["rubros"]:
                    bloque["rubros"][clave] = fila
                else:
                    bloque["otros"].append(fila)
            for c in (9, 10):  # comentarios a la derecha de la tabla (ej. "TPI 1 DIA?")
                if es_nota(cel(k, c)) and not normalizar(cel(k, c)).startswith(("sector", "grupo")):
                    bloque["notas"].append(texto(cel(k, c)))
            k += 1
        if normalizar(cel(k, 1)).startswith("total"):
            bloque["total"] = {"descripcion": texto(cel(k, 2)), "costo": num(cel(k, 6)), "pvp": num(cel(k, 8))}
        izq.append(bloque)

    # --- Bloques de camaroneras (derecha): nombre del sector en col K y
    #     descripción en col L; debajo, camaroneras (L nombre, M km, N min, O peajes).
    der = {}
    for r in range(len(filas)):
        if not (cel(r, 10) and normalizar(cel(r, 10)).startswith(("sector", "grupo")) and cel(r, 11)):
            continue
        info = {"descripcion": texto(cel(r, 11)), "camaroneras": [], "notas": [], "promedio": None}
        for c in range(12, len(filas[r])):
            if es_nota(cel(r, c)):
                info["notas"].append(texto(cel(r, c)))
        k = r + 1
        while k < len(filas) and normalizar(cel(k, 11)) != "camaronera":
            if k != r + 1 and cel(k, 10) and normalizar(cel(k, 10)).startswith(("sector", "grupo")):
                break
            nombre = cel(k, 11)
            if nombre not in (None, ""):
                info["camaroneras"].append({
                    "nombre": texto(nombre),
                    "kmIdaVuelta": num(cel(k, 12)),
                    "minutosIdaVuelta": num(cel(k, 13)),
                    "peajes": num(cel(k, 14)),
                    "activa": True,
                })
                if es_nota(cel(k, 15)):
                    info["notas"].append(f"{texto(nombre)}: {texto(cel(k, 15))}")
            elif num(cel(k, 12)) is not None and info["promedio"] is None:
                # Fila sin nombre bajo las camaroneras = promedios del Excel.
                info["promedio"] = {"km": num(cel(k, 12)), "horas": num(cel(k, 13)), "peajes": num(cel(k, 14))}
            elif cel(k, 0) and normalizar(cel(k + 1, 0)) == "punto":
                break
            k += 1
        der[normalizar(cel(r, 10))] = info

    sectores = []
    for orden, b in enumerate(izq, start=1):
        d = der.pop(normalizar(b["nombre"]), None) or {"descripcion": "", "camaroneras": [], "notas": [], "promedio": None}
        rub = b["rubros"]
        cant = lambda clave: (rub.get(clave) or {}).get("cantidad")
        sectores.append({
            "id": f"{slug(equipo)}_{slug(b['nombre'])}",
            "equipo": equipo,
            "nombre": b["nombre"],
            "descripcion": d["descripcion"],
            "orden": orden,
            "activo": True,
            "camaroneras": d["camaroneras"],
            "valoresSector": {
                "horasViaje": cant("horaHombre"),
                "desayunos": cant("desayuno"),
                "almuerzos": cant("almuerzo"),
                "meriendas": cant("merienda"),
                "peajes": cant("peaje"),
                "diasVehiculo": cant("vehiculoDia"),
                "km": cant("vehiculoKm"),
            },
            "comidasPorDefecto": {
                "desayuno": (cant("desayuno") or 0) > 0,
                "almuerzo": (cant("almuerzo") or 0) > 0,
                "merienda": (cant("merienda") or 0) > 0,
            },
            "rubrosExcel": rub,
            "otrosRubrosExcel": b["otros"],
            "totalExcel": b.get("total"),
            "promedioCamaronerasExcel": d["promedio"],
            "notas": b["notas"] + d["notas"],
            "origen": {"archivo": nombre_archivo, "hoja": ws.title, "filaExcel": b["fila"]},
        })

    sin_costos = list(der.keys())  # bloques de camaroneras sin tabla de costos

    # Tarifas del equipo: las del primer sector que tenga cada rubro; se avisa
    # si algún sector trae precios distintos.
    tarifas, diferencias = {}, []
    for b in izq:
        for clave, v in b["rubros"].items():
            t = {"costo": v["costoUnitario"], "pvp": v["pvpUnitario"], "unidad": v["unidad"], "descripcion": v["descripcion"]}
            if clave not in tarifas:
                tarifas[clave] = t
            elif (tarifas[clave]["costo"], tarifas[clave]["pvp"]) != (t["costo"], t["pvp"]):
                diferencias.append(f"{b['nombre']} · {clave}: costo {t['costo']} / PVP {t['pvp']} "
                                   f"(se usa {tarifas[clave]['costo']} / {tarifas[clave]['pvp']})")
    faltantes = [c for c, _ in RUBROS if c not in tarifas]
    doc_tarifas = {"equipo": equipo, **tarifas, "origen": {"archivo": nombre_archivo, "hoja": ws.title}}
    return sectores, doc_tarifas, diferencias, faltantes, sin_costos


def subir(mensaje):
    """Pide un archivo, lo devuelve en memoria y lo borra del disco de Colab."""
    from google.colab import files

    print(mensaje)
    subidos = files.upload()
    if not subidos:
        raise SystemExit("No se subió ningún archivo.")
    nombre, contenido = next(iter(subidos.items()))
    for n in subidos:
        try:
            os.remove(n)
        except OSError:
            pass
    return nombre, contenido


# ================================ EJECUCIÓN ==================================
import firebase_admin
from firebase_admin import credentials, firestore

if not firebase_admin._apps:
    _, cred = subir("1) Sube el .json de la cuenta de servicio de Firebase:")
    firebase_admin.initialize_app(credentials.Certificate(json.loads(cred.decode("utf-8"))))
    del cred
db = firestore.client()

archivo, excel = subir("2) Sube el Excel PLAN_DE_MTTO_SPOSTVENTA.xlsx:")
sectores, tarifas, diferencias, faltantes, sin_costos = leer_excel(excel, archivo, EQUIPO)

# --------------------------------- Resumen -----------------------------------
print(f"\nArchivo: {archivo} · Equipo: {EQUIPO}")
print(f"\nTARIFAS → {COLECCION_TARIFAS}/{EQUIPO}")
for clave, _ in RUBROS:
    t = tarifas.get(clave)
    print(f"  {clave:12s} " + (f"costo {t['costo']} · PVP {t['pvp']} · {t['unidad']} · {t['descripcion']}" if t else "— NO ENCONTRADO"))
if diferencias:
    print("  ⚠ Sectores con precios distintos (se guardan igual en rubrosExcel de cada sector):")
    for d in diferencias:
        print("   -", d)
if faltantes:
    print("  ⚠ Rubros no encontrados:", faltantes)

print(f"\nSECTORES → {COLECCION_SECTORES} ({len(sectores)})")
for s in sectores:
    print(f"\n  [{s['orden']}] {s['id']} · {s['nombre']} · {s['descripcion']}")
    print(f"      valores: {s['valoresSector']}")
    print(f"      comidas por defecto: {s['comidasPorDefecto']}")
    print(f"      total Excel: {s['totalExcel']}")
    if s["promedioCamaronerasExcel"]:
        print(f"      promedio camaroneras: {s['promedioCamaronerasExcel']}")
    if s["otrosRubrosExcel"]:
        print(f"      otros rubros: {s['otrosRubrosExcel']}")
    if s["notas"]:
        print(f"      notas: {s['notas']}")
    print(f"      camaroneras ({len(s['camaroneras'])}):")
    for c in s["camaroneras"]:
        print(f"        - {c['nombre']}: {c['kmIdaVuelta']} km · {c['minutosIdaVuelta']} min · peajes {c['peajes']}")
if sin_costos:
    print(f"\n⚠ Bloques de camaroneras SIN tabla de costos (no se cargan): {sin_costos}")

# -------------------------- Qué existe ya en Firestore -----------------------
refs = [(db.collection(COLECCION_SECTORES).document(s["id"]), {k: v for k, v in s.items() if k != "id"}) for s in sectores]
refs.append((db.collection(COLECCION_TARIFAS).document(EQUIPO), tarifas))
existentes = {}
for ref, _ in refs:
    snap = ref.get()
    if snap.exists:
        existentes[ref.path] = snap.to_dict()

nuevos = [(r, d) for r, d in refs if r.path not in existentes]
a_sobrescribir = [(r, d) for r, d in refs if r.path in existentes] if SOBRESCRIBIR else []
omitidos = [] if SOBRESCRIBIR else [r.path for r, _ in refs if r.path in existentes]

print(f"\nDocumentos nuevos: {len(nuevos)} · ya existen: {len(existentes)}"
      + (f" (se SOBRESCRIBEN: {len(a_sobrescribir)})" if SOBRESCRIBIR else " (se dejan como están)"))
for p in existentes:
    print("   existe:", p)

# --------------------------------- Escritura ---------------------------------
if MODO_PRUEBA:
    print("\nMODO_PRUEBA = True: no se escribió nada. Revisa la lista y pon MODO_PRUEBA = False para aplicar.")
elif not nuevos and not a_sobrescribir:
    print("\nNo hay nada que escribir.")
else:
    if a_sobrescribir:
        from google.colab import files

        marca = datetime.now().strftime("%Y%m%d_%H%M%S")
        ruta = f"/content/respaldo_sectores_viaticos_{marca}.json"
        with open(ruta, "w", encoding="utf-8") as f:
            json.dump({r.path: existentes[r.path] for r, _ in a_sobrescribir}, f, ensure_ascii=False, indent=2, default=str)
        print(f"\nRespaldo de los documentos existentes: {ruta}")
        files.download(ruta)

    lote, n = db.batch(), 0
    for ref, datos in nuevos:
        lote.set(ref, {**datos, "creadoEn": firestore.SERVER_TIMESTAMP, "actualizadoEn": firestore.SERVER_TIMESTAMP})
        n += 1
    for ref, datos in a_sobrescribir:
        creado = existentes[ref.path].get("creadoEn") or firestore.SERVER_TIMESTAMP
        lote.set(ref, {**datos, "creadoEn": creado, "actualizadoEn": firestore.SERVER_TIMESTAMP})
        n += 1
    lote.commit()  # son pocos documentos: un solo lote (máx. 500)
    print(f"\nListo: {len(nuevos)} creado(s), {len(a_sobrescribir)} sobrescrito(s), {len(omitidos)} sin tocar.")
