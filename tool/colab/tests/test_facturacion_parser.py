"""Tests pytest para facturacion_parser generados por @capataz según §4 de .ai/blueprint.md."""

from __future__ import annotations

import sys
from pathlib import Path
import pytest

_COLAB_DIR = Path(__file__).resolve().parent.parent
if str(_COLAB_DIR) not in sys.path:
    sys.path.insert(0, str(_COLAB_DIR))

try:
    from tool.colab.facturacion_parser import (
        a_numero,
        extraer_req,
        parsear_ov,
        parsear_factura,
        determinar_estado,
        diferencia,
        dias_entre,
        hash_fuentes,
    )
except ImportError:
    from facturacion_parser import (
        a_numero,
        extraer_req,
        parsear_ov,
        parsear_factura,
        determinar_estado,
        diferencia,
        dias_entre,
        hash_fuentes,
    )

_FIXTURES_DIR = Path(__file__).resolve().parent / "fixtures"


@pytest.fixture
def fixture_ov() -> str:
    return (_FIXTURES_DIR / "ov_ejemplo.md").read_text(encoding="utf-8")


@pytest.fixture
def fixture_factura() -> str:
    return (_FIXTURES_DIR / "factura_ejemplo.md").read_text(encoding="utf-8")


# Caso: a_numero coma decimal
def test_a_numero_coma_decimal():
    assert a_numero("1.234,56") == 1234.56


# Caso: a_numero simple
def test_a_numero_simple():
    assert a_numero("250,00") == 250.0


# Caso: a_numero vacío
def test_a_numero_vacio():
    assert a_numero("N/A") is None


# Caso: extraer_req factura
def test_extraer_req_factura(fixture_factura):
    assert extraer_req(fixture_factura) == ["REQ-00095"]


# Caso: extraer_req sin informe
def test_extraer_req_sin_informe():
    assert extraer_req("texto sin informe") == []


# Caso: extraer_req OT
def test_extraer_req_ot():
    assert extraer_req("INFORME: ot-00012") == ["OT-00012"]


# Caso: parsear_ov número
def test_parsear_ov_numero(fixture_ov):
    res = parsear_ov(fixture_ov)
    assert res.get("numero") == "OV-SJ-001642"


# Caso: parsear_ov fecha
def test_parsear_ov_fecha(fixture_ov):
    res = parsear_ov(fixture_ov)
    assert res.get("fecha") == "2026-11-06"


# Caso: parsear_ov subtotal/iva/total
def test_parsear_ov_subtotal_iva_total(fixture_ov):
    res = parsear_ov(fixture_ov)
    assert res.get("subtotal") == 250.0
    assert res.get("iva") == 37.5
    assert res.get("total") == 287.5


# Caso: parsear_ov ítems
def test_parsear_ov_items(fixture_ov):
    res = parsear_ov(fixture_ov)
    items = res.get("items", [])
    assert len(items) == 1
    assert items[0].get("codigo") == "SEVTA006"
    assert items[0].get("cantidad") == 1.0
    assert items[0].get("total") == 250.0


# Caso: parsear_ov req
def test_parsear_ov_req(fixture_ov):
    res = parsear_ov(fixture_ov)
    assert res.get("reqs") == ["REQ-00095"]


# Caso: parsear_factura número
def test_parsear_factura_numero(fixture_factura):
    res = parsear_factura(fixture_factura)
    assert res.get("numero") == "001-002-000005489"


# Caso: parsear_factura fecha
def test_parsear_factura_fecha(fixture_factura):
    res = parsear_factura(fixture_factura)
    assert res.get("fecha") == "2026-11-09"


# Caso: parsear_factura subtotal sin IVA
def test_parsear_factura_subtotal_sin_iva(fixture_factura):
    res = parsear_factura(fixture_factura)
    assert res.get("subtotal") == 250.0
    assert res.get("iva") == 37.5
    assert res.get("total") == 287.5


# Caso: parsear_factura ítems
def test_parsear_factura_items(fixture_factura):
    res = parsear_factura(fixture_factura)
    items = res.get("items", [])
    assert len(items) == 1
    assert items[0].get("codigo") == "SEVTA006"
    assert items[0].get("total") == 250.0


# Caso: parsear_factura cliente
def test_parsear_factura_cliente(fixture_factura):
    res = parsear_factura(fixture_factura)
    assert res.get("ruc_cliente") == "0992976020001"


# Caso: parsear texto vacío
def test_parsear_texto_vacio():
    res_ov = parsear_ov("")
    assert res_ov.get("numero") is None
    assert res_ov.get("items") == []

    res_fac = parsear_factura("")
    assert res_fac.get("numero") is None
    assert res_fac.get("items") == []


# Caso: estado facturado
def test_estado_facturado():
    assert determinar_estado(True, 250.0, 250.0) == "facturado"


# Caso: estado aprobado sin facturar
def test_estado_aprobado_sin_facturar():
    assert determinar_estado(True, 250.0, None) == "aprobado_sin_facturar"


# Caso: estado proformado sin OV
def test_estado_proformado_sin_ov():
    assert determinar_estado(True, None, None) == "proformado_sin_ov"


# Caso: estado sin proforma
def test_estado_sin_proforma():
    assert determinar_estado(False, None, None) == "sin_proforma"


# Caso: diferencia
def test_diferencia():
    assert diferencia(250.0, 240.0) == -10.0


# Caso: diferencia falta dato
def test_diferencia_falta_dato():
    assert diferencia(250.0, None) is None


# Caso: dias_entre
def test_dias_entre():
    assert dias_entre("2026-11-06", "2026-11-09") == 3


# Caso: hash estable
def test_hash_estable():
    urls1 = ["https://ejemplo.com/b.pdf", "https://ejemplo.com/a.pdf"]
    urls2 = ["https://ejemplo.com/a.pdf", "https://ejemplo.com/b.pdf"]
    assert hash_fuentes(urls1, "1") == hash_fuentes(urls2, "1")


# Caso: hash cambia con versión
def test_hash_cambia_con_version():
    urls = ["https://ejemplo.com/a.pdf"]
    assert hash_fuentes(urls, "1") != hash_fuentes(urls, "2")


# Caso: pdf OV número
def test_pdf_ov_numero():
    with open(_FIXTURES_DIR / "pdf_ov_REQ-00095.txt", encoding="utf-8") as f:
        texto = f.read()
    res = parsear_ov(texto)
    assert res.get("numero") == "OV-SJ-001642"


# Caso: pdf OV fecha
def test_pdf_ov_fecha():
    with open(_FIXTURES_DIR / "pdf_ov_REQ-00095.txt", encoding="utf-8") as f:
        texto = f.read()
    res = parsear_ov(texto)
    assert res.get("fecha") == "2026-11-06"


# Caso: pdf OV montos
def test_pdf_ov_montos():
    with open(_FIXTURES_DIR / "pdf_ov_REQ-00095.txt", encoding="utf-8") as f:
        texto = f.read()
    res = parsear_ov(texto)
    assert res.get("subtotal") == 250.0
    assert res.get("iva") == 37.5
    assert res.get("total") == 287.5


# Caso: pdf OV ítems
def test_pdf_ov_items():
    with open(_FIXTURES_DIR / "pdf_ov_REQ-00095.txt", encoding="utf-8") as f:
        texto = f.read()
    res = parsear_ov(texto)
    items = res.get("items", [])
    assert len(items) == 1
    assert items[0].get("codigo") == "SEVTA006"
    assert items[0].get("cantidad") == 1.0
    assert items[0].get("total") == 250.0


# Caso: pdf OV req y ruc
def test_pdf_ov_req_y_ruc():
    with open(_FIXTURES_DIR / "pdf_ov_REQ-00095.txt", encoding="utf-8") as f:
        texto = f.read()
    res = parsear_ov(texto)
    assert res.get("reqs") == ["REQ-00095"]
    assert res.get("ruc_cliente") == "0992976020001"


# Caso: pdf factura número
def test_pdf_factura_numero():
    with open(_FIXTURES_DIR / "pdf_factura_REQ-00095.txt", encoding="utf-8") as f:
        texto = f.read()
    res = parsear_factura(texto)
    assert res.get("numero") == "001-002-000005489"


# Caso: pdf factura fecha
def test_pdf_factura_fecha():
    with open(_FIXTURES_DIR / "pdf_factura_REQ-00095.txt", encoding="utf-8") as f:
        texto = f.read()
    res = parsear_factura(texto)
    assert res.get("fecha") == "2026-11-09"


# Caso: pdf factura montos
def test_pdf_factura_montos():
    with open(_FIXTURES_DIR / "pdf_factura_REQ-00095.txt", encoding="utf-8") as f:
        texto = f.read()
    res = parsear_factura(texto)
    assert res.get("subtotal") == 250.0
    assert res.get("iva") == 37.5
    assert res.get("total") == 287.5


# Caso: pdf factura ítems
def test_pdf_factura_items():
    with open(_FIXTURES_DIR / "pdf_factura_REQ-00095.txt", encoding="utf-8") as f:
        texto = f.read()
    res = parsear_factura(texto)
    items = res.get("items", [])
    assert len(items) == 1
    assert items[0].get("codigo") == "SEVTA006"
    assert items[0].get("cantidad") == 1.0
    assert items[0].get("total") == 250.0


# Caso: pdf factura req y ruc
def test_pdf_factura_req_y_ruc():
    with open(_FIXTURES_DIR / "pdf_factura_REQ-00095.txt", encoding="utf-8") as f:
        texto = f.read()
    res = parsear_factura(texto)
    assert res.get("reqs") == ["REQ-00095"]
    assert res.get("ruc_cliente") == "0992976020001"


# Caso: "15 %" no es monto
def test_15_porciento_no_es_monto():
    import re

    texto = "IVA 15 %\n37,50"
    tokens = re.findall(r"\b\d{1,3}(?:\.\d{3})*,\d{2}\b", texto)
    montos = [a_numero(t) for t in tokens if a_numero(t) is not None]
    assert montos == [37.5]
    assert 15.0 not in montos
    assert a_numero("15 %") is None



# Caso: extraer_req VENT (ventas de repuesto desde 2026-11-17)
def test_extraer_req_vent():
    assert extraer_req("Ref vent-00004 y REQ-00095") == ["VENT-00004", "REQ-00095"]


# Caso: traducir códigos viejos de ventas migradas
def test_traducir_codigos_alias():
    from facturacion_parser import traducir_codigos as tc
    alias = {"REQ-00140": "VENT-00004"}
    assert tc(["REQ-00140", "REQ-00095"], alias) == ["VENT-00004", "REQ-00095"]
    assert tc(["REQ-00140", "VENT-00004"], alias) == ["VENT-00004"]
    assert tc(["REQ-00095"], None) == ["REQ-00095"]
