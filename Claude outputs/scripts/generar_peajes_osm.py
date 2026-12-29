# Claude outputs/scripts/generar_peajes_osm.py
# Script de un solo uso para procesar Claude outputs/peajes_osm.json según .ai/blueprint.md

import json
import math
import os

def dist_m(lat1, lon1, lat2, lon2):
    lat_media = ((lat1 + lat2) / 2.0) * (math.pi / 180.0)
    m_lat = 111320.0
    m_lon = 111320.0 * math.cos(lat_media)
    dx = (lon2 - lon1) * m_lon
    dy = (lat2 - lat1) * m_lat
    return math.sqrt(dx * dx + dy * dy)

# 15 peajes actuales del catálogo base
peajes_actuales = [
    {
        'id': 'duran_tambo',
        'nombre': 'Estación de Peaje Durán - Tambo (Boliche)',
        'via': 'Vía Durán - Tambo / Boliche E49A',
        'latitud': -2.21875,
        'longitud': -79.77503,
    },
    {
        'id': 'yaguachi',
        'nombre': 'Peaje Yaguachi',
        'via': 'Durán - Yaguachi E49',
        'latitud': -2.12785,
        'longitud': -79.74517,
    },
    {
        'id': 'milagro',
        'nombre': 'Peaje Milagro / Km 26',
        'via': 'Yaguachi Viejo - Milagro E25',
        'latitud': -2.23298,
        'longitud': -79.64033,
    },
    {
        'id': 'naranjal',
        'nombre': 'Peaje Naranjal / Puerto Inca',
        'via': 'Vía Puerto Inca - Naranjal E25',
        'latitud': -2.55388,
        'longitud': -79.55087,
    },
    {
        'id': 'el_triunfo',
        'nombre': 'Peaje El Triunfo / Bucay',
        'via': 'El Triunfo E40',
        'latitud': -2.30264,
        'longitud': -79.23871,
    },
    {
        'id': 'chongon',
        'nombre': 'Peaje Chongón',
        'via': 'Vía a la Costa E40',
        'latitud': -2.22175,
        'longitud': -80.08912,
    },
    {
        'id': 'olmedo',
        'nombre': 'Peaje Olmedo',
        'via': 'Vía a la Costa - Santa Elena E40',
        'latitud': -2.39183,
        'longitud': -80.43519,
    },
    {
        'id': 'playas_progreso',
        'nombre': 'Peaje Progreso - Playas',
        'via': 'Vía a Playas E489',
        'latitud': -2.56875,
        'longitud': -80.39164,
    },
    {
        'id': 'chiveria',
        'nombre': 'Peaje Chivería',
        'via': 'Guayaquil - Daule - Nobol E48',
        'latitud': -1.94798,
        'longitud': -80.01213,
    },
    {
        'id': 'samborondon',
        'nombre': 'Peaje Vía Samborondón',
        'via': 'Vía Samborondón - La Aurora',
        'latitud': -2.03621,
        'longitud': -79.82755,
    },
    {
        'id': 'rio_siete',
        'nombre': 'Peaje Río Siete',
        'via': 'Guayas - El Oro E25',
        'latitud': -3.07770,
        'longitud': -79.75490,
    },
    {
        'id': 'el_garrido',
        'nombre': 'Peaje El Garrido',
        'via': 'El Guabo - Machala E25',
        'latitud': -3.12940,
        'longitud': -79.77940,
    },
    {
        'id': 'la_avanzada',
        'nombre': 'Peaje La Avanzada / Santa Rosa',
        'via': 'Santa Rosa - Arenillas E50',
        'latitud': -3.53910,
        'longitud': -79.95650,
    },
    {
        'id': 'babahoyo_jujan',
        'nombre': 'Peaje Jujan / Babahoyo',
        'via': 'Jujan - Babahoyo E25',
        'latitud': -1.89133,
        'longitud': -79.55523,
    },
    {
        'id': 'cerro_guayabal',
        'nombre': 'Peaje Cerro Guayabal',
        'via': 'Portoviejo - Manta E30',
        'latitud': -1.07139,
        'longitud': -80.55111,
    },
]

def escape_dart_str(s):
    # Escapa comillas simples y signos $
    return s.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$')

def procesar():
    json_path = 'Claude outputs/peajes_osm.json'
    with open(json_path, 'r', encoding='utf-8') as f:
        data = json.load(f)

    elements = data.get('elements', [])
    print(f"Total elementos cargados de OSM: {len(elements)}")

    # 1. Parsear elementos
    parsed = []
    descartados = []
    for el in elements:
        el_type = el['type']
        el_id = el['id']
        tags = el.get('tags', {})
        if el_type == 'node':
            lat = el['lat']
            lon = el['lon']
        elif el_type == 'way':
            lat = el['center']['lat']
            lon = el['center']['lon']
        else:
            descartados.append({'elemento': el, 'motivo': 'Tipo de elemento no soportado'})
            continue

        # Validación Ecuador continental: lat [-5.1, 1.5], lon [-81.2, -75.1]
        if not (-5.1 <= lat <= 1.5 and -81.2 <= lon <= -75.1):
            descartados.append({'elemento': el, 'motivo': 'Fuera de rango geográfico Ecuador continental'})
            continue

        prefix = 'n' if el_type == 'node' else 'w'
        osm_id = f"osm_{prefix}{el_id}"
        name = tags.get('name') or tags.get('name:es') or tags.get('name:en') or tags.get('alt_name') or ''
        ref = tags.get('ref') or tags.get('highway') or ''

        parsed.append({
            'type': el_type,
            'id': el_id,
            'osm_id': osm_id,
            'lat': lat,
            'lon': lon,
            'tags': tags,
            'name': name.strip(),
            'ref': ref.strip(),
        })

    # 2. Agrupación: puntos a <= 300 m entre sí
    n = len(parsed)
    adj = [[] for _ in range(n)]
    for i in range(n):
        for j in range(i + 1, n):
            d = dist_m(parsed[i]['lat'], parsed[i]['lon'], parsed[j]['lat'], parsed[j]['lon'])
            if d <= 300.0:
                adj[i].append(j)
                adj[j].append(i)

    visited = [False] * n
    clusters = []
    for i in range(n):
        if not visited[i]:
            comp = []
            queue = [i]
            visited[i] = True
            while queue:
                curr = queue.pop(0)
                comp.append(parsed[curr])
                for neighbor in adj[curr]:
                    if not visited[neighbor]:
                        visited[neighbor] = True
                        queue.append(neighbor)
            clusters.append(comp)

    # Determinar coordenadas y atributos de cada cluster
    grupos_procesados = []
    for comp in clusters:
        # Blueprint §1.1: Coordenada = la del elemento con nombre; si ninguno tiene, el promedio del grupo.
        con_nombre = [x for x in comp if x['name']]
        if con_nombre:
            rep_coord = con_nombre[0]
            lat_final = rep_coord['lat']
            lon_final = rep_coord['lon']
            nombre_cluster = rep_coord['name']
        else:
            rep_coord = comp[0]
            lat_final = sum(x['lat'] for x in comp) / len(comp)
            lon_final = sum(x['lon'] for x in comp) / len(comp)
            nombre_cluster = ''

        # Blueprint §1.3: id = 'osm_<n|w><id>' (del primer elemento del grupo)
        rep_id = comp[0]['osm_id']

        # Buscar ref o highway si hay en algún elemento
        ref_cluster = ''
        for x in comp:
            if x['ref']:
                ref_cluster = x['ref']
                break

        grupos_procesados.append({
            'elementos': comp,
            'rep_id': rep_id,
            'lat': lat_final,
            'lon': lon_final,
            'nombre': nombre_cluster,
            'via': ref_cluster,
        })

    # 3. Cruce con las 15 actuales (Blueprint §1.2)
    casetas_actuales_matched = {}
    grupos_matched_actual = {}

    for p_act in peajes_actuales:
        act_id = p_act['id']
        act_lat = p_act['latitud']
        act_lon = p_act['longitud']

        mejor_grupo_idx = -1
        menor_dist = float('inf')

        for idx, g in enumerate(grupos_procesados):
            d = dist_m(act_lat, act_lon, g['lat'], g['lon'])
            if d < menor_dist:
                menor_dist = d
                mejor_grupo_idx = idx

        if menor_dist <= 1000.0:
            casetas_actuales_matched[act_id] = {
                'peaje_actual': p_act,
                'distancia': menor_dist,
                'grupo_idx': mejor_grupo_idx,
                'lat_nueva': grupos_procesados[mejor_grupo_idx]['lat'],
                'lon_nueva': grupos_procesados[mejor_grupo_idx]['lon'],
            }
            grupos_matched_actual[mejor_grupo_idx] = act_id
        else:
            casetas_actuales_matched[act_id] = None

    catalogo_final = []

    # A. Las 15 actuales
    for act_id, match in casetas_actuales_matched.items():
        p_act = [p for p in peajes_actuales if p['id'] == act_id][0]
        if match is not None:
            catalogo_final.append({
                'id': p_act['id'],
                'nombre': p_act['nombre'],
                'via': p_act['via'],
                'latitud': match['lat_nueva'],
                'longitud': match['lon_nueva'],
                'origen': 'actual_matched_osm',
                'osm_id': grupos_procesados[match['grupo_idx']]['rep_id'],
                'dist_corr': match['distancia'],
                'coord_vieja': (p_act['latitud'], p_act['longitud']),
            })
        else:
            catalogo_final.append({
                'id': p_act['id'],
                'nombre': p_act['nombre'],
                'via': p_act['via'],
                'latitud': p_act['latitud'],
                'longitud': p_act['longitud'],
                'origen': 'actual_sin_match',
                'osm_id': None,
                'dist_corr': 0.0,
                'coord_vieja': (p_act['latitud'], p_act['longitud']),
            })

    # B. Nuevas casetas de OSM
    for idx, g in enumerate(grupos_procesados):
        if idx in grupos_matched_actual:
            continue

        osm_id = g['rep_id']
        nom = g['nombre'] if g['nombre'] else f"Peaje ({osm_id.replace('osm_', 'OSM ')})"
        via = g['via'] if g['via'] else ''

        catalogo_final.append({
            'id': osm_id,
            'nombre': nom,
            'via': via,
            'latitud': g['lat'],
            'longitud': g['lon'],
            'origen': 'nueva_osm',
            'osm_id': osm_id,
            'dist_corr': 0.0,
            'coord_vieja': None,
        })

    # Ordenar por latitud norte -> sur (mayor latitud a menor latitud)
    catalogo_final.sort(key=lambda x: x['latitud'], reverse=True)

    return catalogo_final, casetas_actuales_matched, grupos_procesados, descartados

def generar_codigo_dart(catalogo_final):
    lineas = [
        "  // Datos de casetas: © OpenStreetMap contributors (ODbL)",
        "  static const List<PeajeVialEcuador> catalogoPeajesEcuador = [",
    ]
    for p in catalogo_final:
        p_id = escape_dart_str(p['id'])
        p_nombre = escape_dart_str(p['nombre'])
        p_via = escape_dart_str(p['via'])
        lat = f"{p['latitud']:.7f}".rstrip('0').rstrip('.')
        lon = f"{p['longitud']:.7f}".rstrip('0').rstrip('.')
        lineas.extend([
            "    PeajeVialEcuador(",
            f"      id: '{p_id}',",
            f"      nombre: '{p_nombre}',",
            f"      via: '{p_via}',",
            f"      latitud: {lat},",
            f"      longitud: {lon},",
            "    ),",
        ])
    lineas.append("  ];")
    return "\n".join(lineas)

def generar_reporte_md(catalogo_final, casetas_actuales_matched, grupos_procesados, descartados):
    # Tablas del reporte según Blueprint §4
    # (a) las 15 actuales con coordenada vieja -> nueva y distancia corregida en metros
    # (b) actuales sin match OSM
    # (c) nuevas con nombre
    # (d) nuevas sin nombre (id OSM + coordenada, para que el dueño las nombre después)
    # (e) descartadas y motivo
    # Totales al final

    actuales_con_match = []
    actuales_sin_match = []
    for act_id, match in casetas_actuales_matched.items():
        p_act = [p for p in peajes_actuales if p['id'] == act_id][0]
        if match is not None:
            actuales_con_match.append({
                'id': act_id,
                'nombre': p_act['nombre'],
                'via': p_act['via'],
                'lat_vieja': p_act['latitud'],
                'lon_vieja': p_act['longitud'],
                'lat_nueva': match['lat_nueva'],
                'lon_nueva': match['lon_nueva'],
                'distancia': match['distancia'],
                'osm_id': grupos_procesados[match['grupo_idx']]['rep_id'],
            })
        else:
            actuales_sin_match.append(p_act)

    nuevas_con_nombre = []
    nuevas_sin_nombre = []
    for p in catalogo_final:
        if p['origen'] == 'nueva_osm':
            if p['nombre'].startswith('Peaje (OSM '):
                nuevas_sin_nombre.append(p)
            else:
                nuevas_con_nombre.append(p)

    md = []
    md.append("# Reporte de Migración — Catálogo de Peajes de Ecuador desde OpenStreetMap")
    md.append("")
    md.append("**Fecha:** 2026-11-11 · **Fuente:** OpenStreetMap / Overpass API (`Claude outputs/peajes_osm.json`)  ")
    md.append("**Licencia de Datos:** © OpenStreetMap contributors (ODbL)  ")
    md.append("")
    md.append("---")
    md.append("")
    md.append("## (a) Casillas Actuales Actualizadas con Coordenada OSM (Match ≤ 1 km)")
    md.append("")
    md.append("| ID | Nombre | Vía | Coord. Anterior | Coord. OSM Nueva | Corrección (m) | ID OSM |")
    md.append("|---|---|---|---|---|---:|---|")
    for a in actuales_con_match:
        md.append(f"| `{a['id']}` | {a['nombre']} | {a['via']} | `{a['lat_vieja']:.5f}, {a['lon_vieja']:.5f}` | `{a['lat_nueva']:.7f}, {a['lon_nueva']:.7f}` | {a['distancia']:.1f} m | `{a['osm_id']}` |")

    md.append("")
    md.append("## (b) Casillas Actuales Conservadas sin Match OSM (Distancia > 1 km)")
    md.append("")
    md.append("> Estas casetas no contaban con nodo `barrier=toll_booth` mapeado en OSM dentro de 1 km; se conservan con su coordenada base intacta.")
    md.append("")
    md.append("| ID | Nombre | Vía | Coordenada Conservada | Estado |")
    md.append("|---|---|---|---|---|")
    for b in actuales_sin_match:
        md.append(f"| `{b['id']}` | {b['nombre']} | {b['via']} | `{b['latitud']:.5f}, {b['longitud']:.5f}` | Conservada intacta |")

    md.append("")
    md.append("## (c) Nuevas Casetas OSM con Nombre Propio")
    md.append("")
    md.append("| ID Asignado | Nombre OSM | Vía / Ref | Latitud | Longitud |")
    md.append("|---|---|---|---:|---:|")
    for c in nuevas_con_nombre:
        md.append(f"| `{c['id']}` | {c['nombre']} | {c['via'] if c['via'] else '—'} | {c['latitud']:.7f} | {c['longitud']:.7f} |")

    md.append("")
    md.append("## (d) Nuevas Casetas OSM sin Nombre (Pendientes de Denominación por el Dueño)")
    md.append("")
    md.append("| ID Asignado | Nombre Asignado | Vía / Ref | Latitud | Longitud |")
    md.append("|---|---|---|---:|---:|")
    for d in nuevas_sin_nombre:
        md.append(f"| `{d['id']}` | `{d['nombre']}` | {d['via'] if d['via'] else '—'} | {d['latitud']:.7f} | {d['longitud']:.7f} |")

    md.append("")
    md.append("## (e) Elementos Descartados y Motivo")
    md.append("")
    if not descartados:
        md.append("*(Ningún elemento fue descartado: todos los 145 elementos de OSM se encontraban en el rango geográfico válido de Ecuador continental y correspondían a nodos o vías válidas).*")
    else:
        md.append("| Elemento | Tipo | Motivo de Descarte |")
        md.append("|---|---|---|")
        for e in descartados:
            md.append(f"| `{e['elemento']['id']}` | {e['elemento']['type']} | {e['motivo']} |")

    md.append("")
    md.append("---")
    md.append("")
    md.append("## Resumen de Totales")
    md.append("")
    total_elementos = sum(len(g['elementos']) for g in grupos_procesados) + len(descartados)
    md.append(f"- **Elementos OSM cargados:** {total_elementos}")
    md.append(f"- **Elementos OSM descartados:** {len(descartados)}")
    md.append(f"- **Grupos conexos (plazas de peaje a ≤ 300 m):** {len(grupos_procesados)}")
    md.append(f"- **Casetas preexistentes actualizadas con OSM:** {len(actuales_con_match)}")
    md.append(f"- **Casetas preexistentes conservadas (sin match):** {len(actuales_sin_match)}")
    md.append(f"- **Nuevas casetas incorporadas con nombre:** {len(nuevas_con_nombre)}")
    md.append(f"- **Nuevas casetas incorporadas sin nombre:** {len(nuevas_sin_nombre)}")
    md.append(f"- **Total casetas en el catálogo ampliado:** **{len(catalogo_final)}**")
    md.append("")
    return "\n".join(md)

def main():
    catalogo_final, casetas_actuales_matched, grupos_procesados, descartados = procesar()

    # Guardar reporte
    reporte_content = generar_reporte_md(catalogo_final, casetas_actuales_matched, grupos_procesados, descartados)
    reporte_path = '.ai/peajes_reporte.md'
    with open(reporte_path, 'w', encoding='utf-8') as f:
        f.write(reporte_content)
    print(f"Reporte generado en: {reporte_path}")

    # Guardar fragmento Dart
    dart_code = generar_codigo_dart(catalogo_final)
    fragmento_path = 'Claude outputs/catalogo_peajes_ecuador_osm.dart'
    with open(fragmento_path, 'w', encoding='utf-8') as f:
        f.write(dart_code)
    print(f"Fragmento Dart generado en: {fragmento_path}")

if __name__ == '__main__':
    main()
