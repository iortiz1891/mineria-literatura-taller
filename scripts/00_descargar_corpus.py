"""Descarga y congela el corpus del taller desde OpenAlex (solo biblioteca estándar).
Uso: python 00_descargar_corpus.py   (opcional: variable de entorno OPENALEX_API_KEY)"""
import csv, json, os, urllib.parse, urllib.request, datetime, pathlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "datos"
BUSQUEDAS = {
    "en": '("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico',
    "es": '("cambio climático" AND adaptación) AND (agricultura OR "seguridad alimentaria" OR campesinos OR agricultores) AND México',
}
CAMPOS = "id,doi,title,publication_year,type,language,abstract_inverted_index,authorships,primary_location,cited_by_count,referenced_works,keywords"

def resumen(inv):
    if not inv: return ""
    pos = sorted((i, w) for w, ii in inv.items() for i in ii)
    return " ".join(w for _, w in pos)

def pedir(filtro, pagina):
    p = {"filter": filtro, "per-page": 200, "page": pagina, "select": CAMPOS}
    if os.environ.get("OPENALEX_API_KEY"): p["api_key"] = os.environ["OPENALEX_API_KEY"]
    with urllib.request.urlopen("https://api.openalex.org/works?" + urllib.parse.urlencode(p), timeout=90) as r:
        return json.load(r)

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

with open(OUT / "corpus_crudo.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=list(filas[0])); w.writeheader(); w.writerows(filas)
with open(OUT / "bitacora_busqueda.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=list(registro[0])); w.writeheader(); w.writerows(registro)
