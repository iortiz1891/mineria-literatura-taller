"""Obtiene de OpenAlex título, año y autoría de las referencias citadas al menos 5 veces en el corpus.
Sirve para poner nombre a los nodos de la red de co-citación. Uso: python scripts/01_titulos_referencias.py"""
import collections, csv, json, os, pathlib, urllib.parse, urllib.request

D = pathlib.Path(__file__).resolve().parent.parent / "datos"
filas = list(csv.DictReader(open(D / "corpus_limpio.csv", encoding="utf-8-sig")))
n = collections.Counter(r for f in filas for r in set(f["referencias"].split(";")) if r)
ids = sorted((r for r, k in n.items() if k >= 5), key=lambda r: (-n[r], r))
salida = {}
for i in range(0, len(ids), 40):
    p = {"filter": "openalex:" + "|".join(ids[i:i + 40]), "per-page": 50,
         "select": "id,title,publication_year,authorships,doi"}
    if os.environ.get("OPENALEX_API_KEY"):
        p["api_key"] = os.environ["OPENALEX_API_KEY"]
    with urllib.request.urlopen("https://api.openalex.org/works?" + urllib.parse.urlencode(p), timeout=90) as r:
        for w in json.load(r)["results"]:
            a = w.get("authorships") or []
            salida[w["id"].rsplit("/", 1)[-1]] = {
                "autor": (a[0]["author"]["display_name"] if a else "") or "", "n_autores": len(a),
                "anio": w.get("publication_year"), "titulo": w.get("title") or "", "doi": w.get("doi") or ""}
with open(D / "referencias_cocitadas.csv", "w", newline="", encoding="utf-8") as f:
    e = csv.DictWriter(f, fieldnames=["id", "veces", "autor", "n_autores", "anio", "titulo", "doi"])
    e.writeheader()
    for r in ids:
        e.writerow({"id": r, "veces": n[r], **salida.get(r, {})})
print(len(ids), "referencias;", len(salida), "con datos")
