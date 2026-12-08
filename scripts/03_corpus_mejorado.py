"""Descarga el corpus MEJORADO (cadenas ampliadas, última vuelta) desde OpenAlex. Solo biblioteca estándar.
Uso: python scripts/03_corpus_mejorado.py   (opcional: variable de entorno OPENALEX_API_KEY)"""
import csv, datetime, json, os, pathlib, re, time, urllib.error, urllib.parse, urllib.request

OUT = pathlib.Path(__file__).resolve().parent.parent / "datos"
BUSQUEDAS = {
    "en": '("climate change" OR "climate variability") AND (adaptation OR "adaptive capacity" OR resilience OR coping) '
          'AND (agriculture OR "food security" OR farmers OR smallholders OR maize OR coffee OR milpa OR fisheries OR livestock) AND Mexico',
    "es": '("cambio climático" OR "variabilidad climática") AND (adaptación OR "capacidad adaptativa" OR resiliencia OR afrontamiento) '
          'AND (agricultura OR "seguridad alimentaria" OR campesinos OR agricultores OR maíz OR café OR milpa OR pesca OR ganadería) AND México',
}
CAMPOS = "id,doi,title,publication_year,type,language,abstract_inverted_index,authorships,primary_location,cited_by_count,referenced_works,keywords"
CORREO = re.compile(r"[\w.+-]+@[\w-]+(\.[\w-]+)+")

def resumen(inv):
    if not inv: return ""
    pos = sorted((i, w) for w, ii in inv.items() for i in ii)
    return CORREO.sub("[correo omitido]", " ".join(w for _, w in pos))

def pedir(filtro, pagina):
    p = {"filter": filtro, "per-page": 200, "page": pagina, "select": CAMPOS}
    if os.environ.get("OPENALEX_API_KEY"): p["api_key"] = os.environ["OPENALEX_API_KEY"]
    for espera in (10, 30, 60, None):
        time.sleep(2)
        try:
            with urllib.request.urlopen("https://api.openalex.org/works?" + urllib.parse.urlencode(p), timeout=90) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            if e.code != 429 or espera is None: raise
            time.sleep(espera)

filas, registro = [], []
for idioma, q in BUSQUEDAS.items():
    filtro, pagina, n = "title_and_abstract.search:" + q, 1, 0
    while pagina:
        j = pedir(filtro, pagina)
        for w in j["results"]:
            loc = w.get("primary_location") or {}
            filas.append({
                "id": w["id"].rsplit("/", 1)[-1], "doi": w.get("doi") or "", "titulo": w.get("title") or "",
                "anio": w.get("publication_year"), "tipo": w.get("type"), "idioma": w.get("language") or "",
                "busqueda": idioma, "fuente": ((loc.get("source") or {}).get("display_name")) or "",
                "autores": "; ".join(a["author"]["display_name"] or "" for a in w.get("authorships", [])),
                "palabras_clave": "; ".join(k["display_name"] for k in w.get("keywords") or []),
                "citas": w.get("cited_by_count"),
                "referencias": ";".join(r.rsplit("/", 1)[-1] for r in w.get("referenced_works") or []),
                "resumen": resumen(w.get("abstract_inverted_index")),
            })
            n += 1
        pagina = pagina + 1 if j["results"] and n < j["meta"]["count"] else None
    registro.append({"base": "OpenAlex", "idioma": idioma, "filtro": filtro, "registros": n,
                     "fecha": datetime.date.today().isoformat()})
    print(idioma, n)

with open(OUT / "corpus_mejorado_crudo.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=list(filas[0])); w.writeheader(); w.writerows(filas)
with open(OUT / "bitacora_busqueda_mejorada.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=list(registro[0])); w.writeheader(); w.writerows(registro)
