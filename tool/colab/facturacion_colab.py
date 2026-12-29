"""Script para ejecutar en Google Colab o localmente para procesar facturación por ticket."""

from __future__ import annotations

import io
import os
import sys
from collections import Counter
from typing import Any

import pymupdf
import requests
import firebase_admin
from firebase_admin import credentials, firestore

try:
    from tool.colab.facturacion_parser import (
        determinar_estado,
        dias_entre,
        diferencia,
        extraer_req,
        hash_fuentes,
        parsear_factura,
        parsear_ov,
        traducir_codigos,
    )
except ImportError:
    from facturacion_parser import (
        determinar_estado,
        dias_entre,
        diferencia,
        extraer_req,
        hash_fuentes,
        parsear_factura,
        parsear_ov,
        traducir_codigos,
    )

# ==============================================================================
# CONFIGURACIÓN Y CONSTANTES
# ==============================================================================
MODO_PRUEBA = True
RUTA_CREDENCIALES = "serviceAccountKey.json"
VERSION_PARSER = "2"  # 2026-11-13: subtotal (sin IVA) -> Valor Total (con IVA); fuerza reprocesar todo.
LIMITE_TICKETS = None


def descargar_y_extraer_texto(url: str, timeout: int = 60) -> str:
    """Descarga un PDF desde una URL y extrae su texto completo con PyMuPDF."""
    resp = requests.get(url, timeout=timeout)
    resp.raise_for_status()
    with pymupdf.open(stream=resp.content, filetype="pdf") as doc:
        return "".join(p.get_text() for p in doc)


def extraer_urls_proforma(ticket: dict[str, Any]) -> list[str]:
    """Extrae y consolida las URLs de proforma del ticket."""
    urls: list[str] = []
    proforma = ticket.get("proforma") or {}
    pdf_urls = proforma.get("pdfUrls") or []
    if isinstance(pdf_urls, list):
        urls.extend([u for u in pdf_urls if isinstance(u, str) and u.strip()])
    elif isinstance(pdf_urls, str) and pdf_urls.strip():
        urls.append(pdf_urls.strip())

    excel_urls = proforma.get("excelUrls") or []
    if isinstance(excel_urls, list):
        urls.extend([u for u in excel_urls if isinstance(u, str) and u.strip()])
    elif isinstance(excel_urls, str) and excel_urls.strip():
        urls.append(excel_urls.strip())

    eval_tec = ticket.get("evaluacionTecnica") or {}
    url_excel = eval_tec.get("urlProformaExcel")
    if isinstance(url_excel, str) and url_excel.strip():
        urls.append(url_excel.strip())

    vistas: set[str] = set()
    resultado: list[str] = []
    for u in urls:
        if u not in vistas:
            vistas.add(u)
            resultado.append(u)
    return resultado


def extraer_urls_ov(ticket: dict[str, Any]) -> list[str]:
    """Extrae las URLs de orden de venta (OV) desde codigoOrdenVenta."""
    val = ticket.get("codigoOrdenVenta")
    urls: list[str] = []
    if isinstance(val, list):
        for item in val:
            if isinstance(item, str) and item.strip().startswith("http"):
                urls.append(item.strip())
    elif isinstance(val, str) and val.strip().startswith("http"):
        urls.append(val.strip())
    return urls


def extraer_url_factura(ticket: dict[str, Any]) -> str | None:
    """Extrae la URL de factura desde urlFactura."""
    val = ticket.get("urlFactura")
    if isinstance(val, str) and val.strip().startswith("http"):
        return val.strip()
    return None


def procesar_ticket(
    ticket_id: str,
    ticket_data: dict[str, Any],
    db: firestore.firestore.Client,
    alias: dict[str, str] | None = None,
) -> tuple[str, dict[str, Any] | None, list[str]]:
    """Procesa un ticket individual.

    Retorna (resultado, doc_data, lista_errores).
    resultado: 'saltado' | 'procesado'
    """
    errores_ticket: list[str] = []

    proforma_urls = extraer_urls_proforma(ticket_data)
    proforma_existe = len(proforma_urls) > 0

    ov_urls = extraer_urls_ov(ticket_data)
    factura_url = extraer_url_factura(ticket_data)
    factura_urls = [factura_url] if factura_url else []

    todas_urls = proforma_urls + ov_urls + factura_urls
    hash_actual = hash_fuentes(todas_urls, VERSION_PARSER)

    # Verificar si ya existe en facturacion_tickets y tiene el mismo hash
    doc_ref = db.collection("facturacion_tickets").document(ticket_id)
    doc_snap = doc_ref.get()
    if doc_snap.exists:
        existente = doc_snap.to_dict() or {}
        if existente.get("hash_fuentes") == hash_actual:
            return "saltado", None, []

    # Procesar OVs
    ovs: list[dict[str, Any]] = []
    for u in ov_urls:
        try:
            texto = descargar_y_extraer_texto(u)
            parsed_ov = parsear_ov(texto)
            ovs.append(parsed_ov)
            reqs = traducir_codigos(parsed_ov.get("reqs") or [], alias)
            if len(reqs) > 1:
                otros = [r for r in reqs if r != ticket_id] or reqs
                otros_str = ", ".join(otros)
                num = parsed_ov.get("numero")
                errores_ticket.append(
                    f"OV {num} compartida con {otros_str}: monto no atribuible por ticket"
                )
        except Exception as e:
            errores_ticket.append(f"Error descargando/parseando OV ({u}): {e}")

    # Valor Total de las OV (CON IVA), decisión del dueño 2026-11-13: antes se
    # tomaba 'subtotal' (sin impuestos); ahora se toma 'total' (Valor Total,
    # el número que ve y aprueba el cliente). El campo en Firestore se sigue
    # llamando 'ov_subtotal' por compatibilidad con lo ya guardado.
    ov_subtotales = [ov.get("total") for ov in ovs if ov.get("total") is not None]
    ov_subtotal: float | None = round(sum(ov_subtotales), 2) if ov_subtotales else None

    # Procesar Factura
    factura: dict[str, Any] | None = None
    if factura_url:
        try:
            texto = descargar_y_extraer_texto(factura_url)
            factura = parsear_factura(texto)
            reqs = traducir_codigos(factura.get("reqs") or [], alias)
            if len(reqs) > 1:
                otros = [r for r in reqs if r != ticket_id] or reqs
                otros_str = ", ".join(otros)
                num = factura.get("numero")
                errores_ticket.append(
                    f"Factura {num} compartida con {otros_str}: monto no atribuible por ticket"
                )
        except Exception as e:
            errores_ticket.append(f"Error descargando/parseando Factura ({factura_url}): {e}")

    # Valor Total de la factura (CON IVA); ver comentario en ov_subtotal arriba.
    factura_subtotal = factura.get("total") if factura else None

    # Fechas para cálculo de días
    fecha_ov = ovs[0].get("fecha") if ovs else None
    fecha_factura = factura.get("fecha") if factura else None

    estado = determinar_estado(proforma_existe, ov_subtotal, factura_subtotal)
    dif = diferencia(ov_subtotal, factura_subtotal)
    dias = dias_entre(fecha_ov, fecha_factura)

    hay_error_descarga = any(
        e.startswith("Error descargando/parseando") for e in errores_ticket
    )
    hash_guardar = None if hay_error_descarga else hash_actual

    doc_data = {
        "ticketId": ticket_id,
        "equipo": ticket_data.get("equipo"),
        "tipoRequerimiento": ticket_data.get("tipoRequerimiento"),
        "clienteId": ticket_data.get("clienteId"),
        "proforma": {
            "existe": proforma_existe,
            "urls": proforma_urls,
        },
        "ovs": ovs,
        "ov_subtotal": ov_subtotal,
        "factura": factura,
        "factura_subtotal": factura_subtotal,
        "estado": estado,
        "diferencia_ov_factura": dif,
        "dias_ov_a_factura": dias,
        "errores": errores_ticket,
        "hash_fuentes": hash_guardar,
        "version_parser": VERSION_PARSER,
        "procesado_en": firestore.SERVER_TIMESTAMP,
    }

    if not MODO_PRUEBA:
        doc_ref.set(doc_data)

    return "procesado", doc_data, errores_ticket


def main():
    if not os.path.exists(RUTA_CREDENCIALES):
        raise FileNotFoundError(
            f"Archivo de credenciales no encontrado en: '{RUTA_CREDENCIALES}'. "
            "Sube tu archivo JSON de cuenta de servicio (service_account) a Colab "
            "o especifica RUTA_CREDENCIALES."
        )

    if not firebase_admin._apps:
        cred = credentials.Certificate(RUTA_CREDENCIALES)
        firebase_admin.initialize_app(cred)

    db = firestore.client()

    # Equivalencias de códigos viejos -> vigentes (ventas REQ -> VENT, 2026-11-17).
    alias_doc = db.collection("metadata").document("alias_codigos").get()
    alias: dict[str, str] = (alias_doc.to_dict() or {}).get("codigos", {}) if alias_doc.exists else {}

    print(f"Iniciando procesamiento de facturación (MODO_PRUEBA = {MODO_PRUEBA})...")
    tickets_ref = db.collection("tickets")
    query = tickets_ref.stream()

    total_leidos = 0
    total_saltados = 0
    total_escritos = 0
    conteo_estados: Counter[str] = Counter()
    todos_errores: list[str] = []
    tickets_ov_sin_monto: list[str] = []
    tickets_factura_sin_monto: list[str] = []

    for doc in query:
        total_leidos += 1
        ticket_id = doc.id
        ticket_data = doc.to_dict() or {}

        try:
            res, doc_data, errs = procesar_ticket(ticket_id, ticket_data, db, alias)
            if res == "saltado":
                total_saltados += 1
            else:
                total_escritos += 1
                if doc_data:
                    conteo_estados[doc_data.get("estado", "desconocido")] += 1

                    tiene_ov = bool(
                        extraer_urls_ov(ticket_data) or doc_data.get("ovs")
                    )
                    if tiene_ov and doc_data.get("ov_subtotal") is None:
                        tickets_ov_sin_monto.append(ticket_id)

                    tiene_fac = bool(
                        extraer_url_factura(ticket_data) or doc_data.get("factura")
                    )
                    if tiene_fac and doc_data.get("factura_subtotal") is None:
                        tickets_factura_sin_monto.append(ticket_id)

            if errs:
                for e in errs:
                    todos_errores.append(f"[{ticket_id}] {e}")
        except Exception as e:
            todos_errores.append(f"[{ticket_id}] Error no controlado: {e}")

        if LIMITE_TICKETS and total_leidos >= LIMITE_TICKETS:
            print(f"Límite de {LIMITE_TICKETS} tickets alcanzado.")
            break

    print("\n" + "=" * 50)
    print("RESUMEN DE EJECUCIÓN")
    print("=" * 50)
    print(f"Tickets leídos: {total_leidos}")
    print(f"Tickets saltados (sin cambios): {total_saltados}")
    accion = "Se escribirían" if MODO_PRUEBA else "Escritos"
    print(f"Tickets {accion.lower()}: {total_escritos}")
    print("\nConteo por estado:")
    for est, cnt in conteo_estados.items():
        print(f"  - {est}: {cnt}")
    if not conteo_estados:
        print("  (ningún ticket nuevo procesado)")

    muestra_ov = (
        f" ({', '.join(tickets_ov_sin_monto[:10])})" if tickets_ov_sin_monto else ""
    )
    print(f"\nTickets con OV pero sin monto leído: {len(tickets_ov_sin_monto)}{muestra_ov}")
    muestra_fac = (
        f" ({', '.join(tickets_factura_sin_monto[:10])})"
        if tickets_factura_sin_monto
        else ""
    )
    print(
        f"Tickets con factura pero sin monto leído: {len(tickets_factura_sin_monto)}{muestra_fac}"
    )

    print(f"\nTotal errores registrados: {len(todos_errores)}")
    if todos_errores:
        print("Lista de errores (máx. 30):")
        for err in todos_errores[:30]:
            print(f"  * {err}")
    print("=" * 50)


if __name__ == "__main__":
    main()
