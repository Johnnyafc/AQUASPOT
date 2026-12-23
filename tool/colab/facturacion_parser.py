"""Funciones puras de parsing para órdenes de venta y facturas en Colab."""

from __future__ import annotations

import datetime
import hashlib
import re


def a_numero(texto: str | None) -> float | None:
    """Convierte texto con coma o punto decimal a float.

    '1.234,56' -> 1234.56
    '250,00' -> 250.0
    '250.00' -> 250.0
    '' / None / 'N/A' -> None
    """
    if texto is None:
        return None
    s = str(texto).strip()
    if not s or s.upper() in ("N/A", "NONE", "NULL", "-"):
        return None
    # Si contiene '%', no es un monto monetario puro (ej. '15 %' -> None)
    if "%" in s:
        return None
    # Quitar formato markdown y caracteres no numéricos excepto coma, punto y signo
    s = re.sub(r"[*`#$]", "", s).strip()
    if not s or s.upper() in ("N/A", "NONE", "NULL", "-"):
        return None

    # Si contiene tanto punto como coma
    if "." in s and "," in s:
        idx_punto = s.rfind(".")
        idx_coma = s.rfind(",")
        if idx_punto < idx_coma:
            # Formato europeo/latino: 1.234,56
            s = s.replace(".", "").replace(",", ".")
        else:
            # Formato anglosajón: 1,234.56
            s = s.replace(",", "")
    elif "," in s:
        # Formato simple con coma decimal: 250,00
        s = s.replace(",", ".")

    try:
        return float(s)
    except ValueError:
        return None


def limpiar(texto: str | None) -> str:
    """Quita markdown (*, `, #, <br>->\\n) y normaliza espacios; tolera texto de pdfplumber."""
    if not texto:
        return ""
    # Convertir <br> a salto de línea
    s = re.sub(r"(?i)<br\s*/?>", "\n", str(texto))
    # Quitar marcas de markdown
    s = re.sub(r"[*`#]", "", s)
    # Normalizar espacios línea por línea
    lineas = [re.sub(r"[ \t]+", " ", linea).strip() for linea in s.splitlines()]
    return "\n".join(lineas).strip()


def extraer_req(texto: str | None) -> list[str]:
    """Extrae todos los 'INFORME: REQ-00095' / 'OT-00001' / 'VENT-00001' (mayúsculas, sin repetir, en orden)."""
    if not texto:
        return []
    encontrados: list[str] = []
    patron = re.compile(
        r"(?:INFORME:?\s*([A-Za-z0-9]+-\d+)|\b((?:REQ|OT|VENT)-\d+)\b)",
        re.IGNORECASE,
    )
    for m in patron.finditer(str(texto)):
        val = (m.group(1) or m.group(2)).strip().upper()
        if val and val not in encontrados:
            encontrados.append(val)
    return encontrados


def traducir_codigos(codigos: list[str], alias: dict[str, str] | None) -> list[str]:
    """Traduce códigos viejos a los vigentes (p. ej. 'REQ-00140' -> 'VENT-00004',
    ventas migradas el 2026-11-17) sin repetir y conservando el orden. Las OV y
    facturas ya emitidas siguen diciendo el código viejo."""
    if not alias:
        return list(codigos)
    traducidos: list[str] = []
    for c in codigos:
        nuevo = alias.get(c, c)
        if nuevo not in traducidos:
            traducidos.append(nuevo)
    return traducidos


def _a_fecha_iso(texto_fecha: str | None) -> str | None:
    """Convierte fecha en formato dd/mm/aaaa a ISO 'YYYY-MM-DD'."""
    if not texto_fecha:
        return None
    s = texto_fecha.strip()
    m = re.search(r"(\d{2})/(\d{2})/(\d{4})", s)
    if m:
        d, mes, y = m.groups()
        return f"{y}-{mes}-{d}"
    m_iso = re.search(r"(\d{4}-\d{2}-\d{2})", s)
    if m_iso:
        return m_iso.group(1)
    return None


def _extraer_fecha(texto: str | None) -> str | None:
    """Extrae la primera fecha en formato dd/mm/aaaa e ignora formatos con mes en texto."""
    if not texto:
        return None
    m = re.search(r"\b(\d{2})/(\d{2})/(\d{4})\b", texto)
    if m:
        d, mes, y = m.groups()
        return f"{y}-{mes}-{d}"
    return None


def _extraer_ruc_cliente(texto: str | None) -> str | None:
    """Extrae el RUC del cliente según §2b.

    Primer número de 13 dígitos que NO sea el del emisor (0992964332001) ni el que
    sigue a 'RUC Proveedor' (ej. 0992980591001).
    """
    if not texto:
        return None

    candidatos = list(re.finditer(r"\b(\d{13})\b", texto))
    for m in candidatos:
        ruc = m.group(1)
        if ruc == "0992964332001":
            continue

        start = max(0, m.start() - 100)
        end = min(len(texto), m.end() + 100)
        contexto = texto[start:end].lower()
        if "proveedor" in contexto:
            continue

        return ruc

    # Fallback para cédulas / RUC con etiqueta explícita
    m_fall = re.search(r"(?i)RUC\s*(?:/\s*CI)?\s*:\*?\*?\s*(\d{10,13})", texto)
    if m_fall and m_fall.group(1) != "0992964332001":
        return m_fall.group(1).strip()

    return None


def _extraer_montos_documento(texto: str | None) -> tuple[float | None, float | None, float | None]:
    """Extrae (subtotal, iva, total) usando las reglas de patrones de §2b.

    - Tokens monetarios: r"\\b\\d{1,3}(?:\\.\\d{3})*,\\d{2}\\b"
    - total = mayor monto del documento
    - buscar iva y subtotal con abs(subtotal + iva - total) < 0.01 e iva > 0 (mayor subtotal posible)
    - Si no hay IVA: subtotal = total, iva = 0.0
    """
    if not texto:
        return None, None, None

    coincidencias = re.findall(r"\b\d{1,3}(?:\.\d{3})*,\d{2}\b", texto)
    montos: list[float] = []
    for c in coincidencias:
        n = a_numero(c)
        if n is not None:
            montos.append(n)

    if not montos:
        coincidencias_punto = re.findall(r"\b\d{1,3}(?:,\d{3})*\.\d{2}\b", texto)
        for c in coincidencias_punto:
            n = a_numero(c)
            if n is not None:
                montos.append(n)

    if not montos:
        return None, None, None

    total = max(montos)

    mejor_par: tuple[float, float] | None = None
    mejor_subtotal = -1.0

    valores_unicos = sorted(set(montos), reverse=True)
    for s in valores_unicos:
        for i in valores_unicos:
            if i > 0 and abs(s + i - total) < 0.01:
                if s > mejor_subtotal:
                    mejor_subtotal = s
                    mejor_par = (s, i)

    if mejor_par is not None:
        return round(mejor_par[0], 2), round(mejor_par[1], 2), round(total, 2)

    return round(total, 2), 0.0, round(total, 2)


def _parsear_tabla_items(texto: str) -> list[dict]:
    """Parsea filas de ítems desde una tabla markdown."""
    items: list[dict] = []
    lineas = texto.splitlines()
    col_map: dict[str, int] = {}
    en_tabla = False

    for linea in lineas:
        linea_str = linea.strip()
        if not linea_str.startswith("|"):
            if en_tabla:
                break
            continue

        celdas = [c.strip() for c in linea_str.split("|")[1:-1]]
        if not celdas:
            continue

        linea_lower = linea_str.lower()
        if "código" in linea_lower or "codigo" in linea_lower:
            en_tabla = True
            col_map = {}
            for idx, c in enumerate(celdas):
                c_clean = c.lower().strip()
                if "código" in c_clean or "codigo" in c_clean:
                    col_map["codigo"] = idx
                elif "cant" in c_clean:
                    col_map["cantidad"] = idx
                elif "descrip" in c_clean:
                    col_map["descripcion"] = idx
                elif (
                    "p/unit" in c_clean
                    or "precio unit" in c_clean
                    or "p. unit" in c_clean
                    or "unitario" in c_clean
                ):
                    col_map["precio_unitario"] = idx
                elif (
                    "dsc.tot" in c_clean
                    or "descuento" in c_clean
                    or "desc." in c_clean
                    or "dsc" in c_clean
                ):
                    if "descuento" not in col_map or "%" not in c_clean:
                        col_map["descuento"] = idx
                elif "total" in c_clean or "precio total" in c_clean:
                    col_map["total"] = idx
            continue

        if any(set(c).issubset({":", "-", " "}) for c in celdas):
            continue

        if not en_tabla or not col_map:
            continue

        def _val(col_nombre: str) -> str | None:
            idx = col_map.get(col_nombre)
            if idx is not None and idx < len(celdas):
                return celdas[idx]
            return None

        cod = _val("codigo")
        if cod:
            cod = re.sub(r"[*`#]", "", cod).strip()

        desc = _val("descripcion")
        cant = a_numero(_val("cantidad"))
        pu = a_numero(_val("precio_unitario"))
        desc_monto = a_numero(_val("descuento"))
        tot = a_numero(_val("total"))

        if cod or desc or tot is not None:
            items.append({
                "codigo": cod or None,
                "descripcion": limpiar(desc) if desc else None,
                "cantidad": cant,
                "precio_unitario": pu,
                "descuento": desc_monto,
                "total": tot,
            })

    return items


def _parsear_items_bloque(texto: str, doc_total: float | None = None) -> list[dict]:
    """Parsea ítems según §2b cuando el texto proviene de PDF (sin tablas markdown).

    Regla §2b:
    - código: r"\\b[A-Z]{3,}\\d{3,}\\b" (sin guion)
    - bloque: líneas entre código anterior/encabezado y siguiente código o sección
    - descripcion: línea siguiente al código
    - cantidad: primer monto del bloque
    - total: mayor monto del bloque
    - precio_unitario / descuento: si se identifican, si no None
    """
    if not texto:
        return []

    lineas = [linea.strip() for linea in texto.splitlines()]
    codigos_pos: list[tuple[int, str]] = []
    patron_codigo = re.compile(r"\b([A-Z]{3,}\d{3,})\b")

    for idx, linea in enumerate(lineas):
        if len(linea) > 40 and not (" " in linea):
            continue
        m = patron_codigo.search(linea)
        if m:
            codigos_pos.append((idx, m.group(1)))

    if not codigos_pos:
        return []

    patron_fin_seccion = re.compile(
        r"(?i)^(?:total[:\s]|total\b|subtotal|iva\b|informaci[oó]n adicional|forma de pago|t[eé]rmino de pago|termino de pago|resumen)",
    )
    patron_monto_aislado = re.compile(r"^\d{1,3}(?:\.\d{3})*,\d{2}$")

    items: list[dict] = []

    for i, (idx_cod, cod) in enumerate(codigos_pos):
        # 1. Inicio del bloque
        if i == 0:
            inicio = max(0, idx_cod - 20)
            patron_encabezado = re.compile(r"(?i)^(?:cant\.?|cantidad|c[oó]digo|p/?unit|precio|descrip)")
            for j in range(idx_cod - 1, inicio - 1, -1):
                if patron_encabezado.search(lineas[j]):
                    inicio = j
                    break
        else:
            inicio = codigos_pos[i - 1][0] + 2

        # 2. Fin del bloque
        if i + 1 < len(codigos_pos):
            fin = codigos_pos[i + 1][0]
        else:
            fin = len(lineas)
            for j in range(idx_cod + 1, len(lineas)):
                linea_j = lineas[j]
                if patron_fin_seccion.search(linea_j):
                    # Si la línea anterior es un monto aislado que pertenece al resumen de valores (ej. total 287,50)
                    if j - 1 > idx_cod + 1 and patron_monto_aislado.match(lineas[j - 1]):
                        val_prev = a_numero(lineas[j - 1])
                        if doc_total is not None and val_prev == doc_total:
                            fin = j - 1
                        else:
                            fin = j
                    else:
                        fin = j
                    break

        lineas_bloque = lineas[inicio:fin]

        # 3. Descripción: línea siguiente al código
        desc: str | None = None
        if idx_cod + 1 < len(lineas):
            desc_candidata = lineas[idx_cod + 1].strip()
            if desc_candidata and not patron_codigo.search(desc_candidata):
                desc = desc_candidata

        # 4. Montos del bloque
        montos_bloque: list[float] = []
        for l_b in lineas_bloque:
            if l_b == desc or patron_codigo.search(l_b):
                continue
            matches_monto = re.findall(r"\b\d{1,3}(?:\.\d{3})*,\d{2}\b", l_b)
            for m_str in matches_monto:
                val = a_numero(m_str)
                if val is not None:
                    montos_bloque.append(val)

        cant = montos_bloque[0] if montos_bloque else None
        tot = max(montos_bloque) if montos_bloque else None

        items.append({
            "codigo": cod,
            "descripcion": desc,
            "cantidad": cant,
            "precio_unitario": None,
            "descuento": None,
            "total": tot,
        })

    return items


def parsear_ov(texto: str) -> dict:
    """Parsea el contenido de texto de una Orden de Venta."""
    if not texto:
        return {
            "tipo": "ov",
            "numero": None,
            "fecha": None,
            "cliente": None,
            "ruc_cliente": None,
            "items": [],
            "subtotal": None,
            "iva": None,
            "total": None,
            "reqs": [],
        }

    # Número de OV: OV-[A-Z]+-\d+
    m_num = re.search(r"\b(OV-[A-Z]+-\d+)\b", texto)
    numero = m_num.group(1) if m_num else None

    # Fecha según §2b
    fecha = _extraer_fecha(texto)

    # Cliente y RUC
    m_cli = re.search(r"(?i)\*?\*?Cliente:\*?\*?\s*([^\n\r*]+)", texto)
    cliente = m_cli.group(1).strip() if m_cli else None

    # RUC cliente según §2b
    ruc_cliente = _extraer_ruc_cliente(texto)

    # Subtotal, IVA, Total según §2b
    subtotal, iva, total = _extraer_montos_documento(texto)

    # Ítems
    items = _parsear_tabla_items(texto)
    if not items:
        items = _parsear_items_bloque(texto, total)

    # Requerimientos asociados
    reqs = extraer_req(texto)

    return {
        "tipo": "ov",
        "numero": numero,
        "fecha": fecha,
        "cliente": cliente,
        "ruc_cliente": ruc_cliente,
        "items": items,
        "subtotal": subtotal,
        "iva": iva,
        "total": total,
        "reqs": reqs,
    }


def parsear_factura(texto: str) -> dict:
    """Parsea el contenido de texto de una Factura electrónica SRI."""
    if not texto:
        return {
            "tipo": "factura",
            "numero": None,
            "fecha": None,
            "clave_acceso": None,
            "cliente": None,
            "ruc_cliente": None,
            "items": [],
            "subtotal": None,
            "iva": None,
            "total": None,
            "reqs": [],
        }

    # Número: \d{3}-\d{3}-\d{9}
    m_num = re.search(r"\b(\d{3}-\d{3}-\d{9})\b", texto)
    numero = m_num.group(1) if m_num else None

    # Fecha de Emisión según §2b
    fecha = _extraer_fecha(texto)

    # Clave de acceso (49 dígitos)
    m_ca = re.search(r"(?i)Clave\s*de\s*Acceso\s*:\*?\*?\s*[`*]*(\d{49})[`*]*", texto)
    if not m_ca:
        m_ca = re.search(r"\b(\d{49})\b", texto)
    clave_acceso = m_ca.group(1).strip() if m_ca else None

    # Cliente
    m_cli = re.search(
        r"(?i)(?:Raz[oó]n\s*Social(?:\s*/\s*Nombres\s*y\s*Apellidos)?|Cliente)\s*:\*?\*?\s*([^\n\r*]+)",
        texto,
    )
    cliente = m_cli.group(1).strip() if m_cli else None

    # RUC del cliente según §2b
    ruc_cliente = _extraer_ruc_cliente(texto)

    # Subtotal sin impuestos, IVA, Total según §2b
    subtotal, iva, total = _extraer_montos_documento(texto)

    # Ítems
    items = _parsear_tabla_items(texto)
    if not items:
        items = _parsear_items_bloque(texto, total)

    # Requerimientos asociados
    reqs = extraer_req(texto)

    return {
        "tipo": "factura",
        "numero": numero,
        "fecha": fecha,
        "clave_acceso": clave_acceso,
        "cliente": cliente,
        "ruc_cliente": ruc_cliente,
        "items": items,
        "subtotal": subtotal,
        "iva": iva,
        "total": total,
        "reqs": reqs,
    }


def determinar_estado(
    proforma: bool,
    ov_subtotal: float | None,
    factura_subtotal: float | None,
) -> str:
    """Determina el estado del ticket según la presencia de proforma, OV y factura."""
    if factura_subtotal is not None:
        return "facturado"
    if ov_subtotal is not None:
        return "aprobado_sin_facturar"
    if proforma:
        return "proformado_sin_ov"
    return "sin_proforma"


def diferencia(ov: float | None, factura: float | None) -> float | None:
    """Calcula factura - ov redondeado a 2 decimales; None si falta alguno."""
    if ov is None or factura is None:
        return None
    return round(factura - ov, 2)


def dias_entre(fecha_ov: str | None, fecha_factura: str | None) -> int | None:
    """Calcula la cantidad de días transcurridos entre fecha_ov y fecha_factura."""
    if not fecha_ov or not fecha_factura:
        return None
    try:
        d1 = datetime.date.fromisoformat(fecha_ov)
    except ValueError:
        try:
            d1 = datetime.datetime.strptime(fecha_ov, "%d/%m/%Y").date()
        except ValueError:
            return None
    try:
        d2 = datetime.date.fromisoformat(fecha_factura)
    except ValueError:
        try:
            d2 = datetime.datetime.strptime(fecha_factura, "%d/%m/%Y").date()
        except ValueError:
            return None
    return (d2 - d1).days


def hash_fuentes(urls: list[str], version_parser: str) -> str:
    """Genera hash sha256 de las URLs ordenadas y la versión del parser."""
    urls_ordenadas = sorted(str(u) for u in urls if u)
    contenido = f"{version_parser}|" + "|".join(urls_ordenadas)
    return hashlib.sha256(contenido.encode("utf-8")).hexdigest()
