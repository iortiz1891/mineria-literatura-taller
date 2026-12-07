"""Compara en OpenAlex la cadena del taller (vuelta 1) con una ampliada (vuelta 2), solo en inglés.
Guarda los registros que la vuelta 2 agrega y que no están en el corpus. Lo usa el cuaderno 1c.
Uso: python 02_cadena_ampliada.py   (opcional: variable de entorno OPENALEX_API_KEY)"""
import csv, datetime, json, os, pathlib, re, urllib.parse, urllib.request

DATOS = pathlib.Path(__file__).resolve().parent.parent / "datos"
CADENAS = {
    "1": '("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico',
    "2": '("climate change" AND (adaptation OR resilience OR coping)) AND (agriculture OR "food security" OR farmers OR smallholders OR maize) AND Mexico',
}
CAMPOS = "id,doi,title,publication_year,type,abstract_inverted_index"

def resumen(inv):
    texto = " ".join(w for _, w in sorted((i, w) for w, ii in (inv or {}).items() for i in ii))
    return re.sub(r"[\w.+-]+@[\w-]+(\.[\w-]+)+", "[correo omitido]", texto)

def buscar(filtro):
    salida, pagina = [], 1
    while True:
        p = {"filter": filtro, "per-page": 200, "page": pagina, "select": CAMPOS}
        if os.environ.get("OPENALEX_API_KEY"): p["api_key"] = os.environ["OPENALEX_API_KEY"]
        with urllib.request.urlopen("https://api.openalex.org/works?" + urllib.parse.urlencode(p), timeout=90) as r:
            j = json.load(r)
        salida += j["results"]
        if not j["results"] or len(salida) >= j["meta"]["count"]: return salida
        pagina += 1

corto = lambda w: w["id"].rsplit("/", 1)[-1]
with open(DATOS / "corpus_crudo.csv", encoding="utf-8") as f:
    en_corpus = {r["id"] for r in csv.DictReader(f)}

res, bitacora = {}, []
for vuelta, q in CADENAS.items():
    filtro = "title_and_abstract.search:" + q
    res[vuelta] = buscar(filtro)
    bitacora.append({"vuelta": vuelta, "base": "OpenAlex", "idioma": "en", "filtro": filtro,
                     "registros": len(res[vuelta]), "fecha": datetime.date.today().isoformat()})

ids_1 = {corto(w) for w in res["1"]}
nuevos = [{"id": corto(w), "doi": w.get("doi") or "", "titulo": w.get("title") or "", "anio": w.get("publication_year"),
           "tipo": w.get("type"), "resumen": resumen(w.get("abstract_inverted_index"))}
          for w in res["2"] if corto(w) not in ids_1 and corto(w) not in en_corpus]
nuevos.sort(key=lambda r: r["id"])

for nombre, filas in [("nuevos_cadena_ampliada.csv", nuevos), ("bitacora_cadena_ampliada.csv", bitacora)]:
    with open(DATOS / nombre, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(filas[0])); w.writeheader(); w.writerows(filas)
print({b["vuelta"]: b["registros"] for b in bitacora}, "nuevos:", len(nuevos),
      "| de la vuelta 1 que no están en la 2:", len(ids_1 - {corto(w) for w in res["2"]}))
