# %% [md]
# # 1a. Buscar con una API
#
# Una **API** es una ventanilla para programas: la pregunta viaja en una dirección web y la respuesta regresa como datos. Así la búsqueda queda escrita en el cuaderno y cualquiera puede repetirla.
#
# **Qué vas a hacer:** armar la dirección, contar resultados, traer unas páginas y anotar la búsqueda en una bitácora.
#
# **Importante.** Los números de hoy pueden ser distintos de los del curso, porque la base cambia. Los demás pasos usan el **corpus congelado**, así que si la API falla puedes seguir.
# %% [md]
# ## La dirección, parte por parte
#
# - `https://api.openalex.org/works?` es **a quién** se le pide.
# - `filter=title_and_abstract.search:` dice **qué buscar** y en qué campos.
# - `select=` elige las **columnas**.
# - `per-page=` y `page=` piden los resultados **en tandas**.
#
# **Prueba tú:** cambia `BUSQUEDA` y vuelve a ejecutar.
# %%
import json, os, time, datetime, urllib.parse, urllib.request
import pandas as pd

BUSQUEDA = '("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico'
CLAVE_OPENALEX = os.environ.get("OPENALEX_API_KEY", "")   # opcional; no escribas tu clave en el cuaderno

def direccion(busqueda, pagina=1, por_pagina=25):
    p = {"filter": "title_and_abstract.search:" + busqueda, "select": "id,doi,title,publication_year,type,language",
         "per-page": por_pagina, "page": pagina}
    if CLAVE_OPENALEX:
        p["api_key"] = CLAVE_OPENALEX
    return "https://api.openalex.org/works?" + urllib.parse.urlencode(p)

print(direccion(BUSQUEDA).split("&api_key=")[0])
# %% [md]
# ## ¿Cuántos hay hoy?
#
# **Qué deberías ver:** un número de varios cientos. Si aparece un aviso de que no respondió (sin internet o límite de consultas), continúa con la siguiente práctica.
# %%
def pedir(url):
    try:
        with urllib.request.urlopen(url, timeout=60) as r:
            return json.load(r)
    except Exception as e:
        print("La API no respondió. Sigue con el corpus congelado. Detalle:", type(e).__name__, getattr(e, "code", ""))
        return None

respuesta = pedir(direccion(BUSQUEDA))
if respuesta:
    print("Registros que cumplen la búsqueda hoy:", respuesta["meta"]["count"])
# %% [md]
# ## Traer los resultados en tandas
#
# Aquí se piden solo **2 páginas de 25** para no gastar el límite compartido. En una revisión se recorren todas.
# %%
PAGINAS = 2
filas = []
if respuesta:
    for p in range(1, PAGINAS + 1):
        r = pedir(direccion(BUSQUEDA, pagina=p))
        if not r or not r["results"]:
            break
        filas += r["results"]
        time.sleep(1)   # una pausa entre peticiones
hallados = pd.DataFrame(filas)
if len(hallados):
    print(len(hallados), "registros traídos")
    for anio, titulo in hallados[["publication_year", "title"]].head(8).itertuples(index=False):
        print(anio, str(titulo)[:80])
# %% [md]
# ## La bitácora
#
# Sin base, cadena, fecha y número de resultados, la búsqueda no se puede repetir.
# %%
if respuesta:
    bitacora_api = pd.DataFrame([{"base": "OpenAlex", "cadena": BUSQUEDA, "fecha": datetime.date.today().isoformat(),
                                  "registros": respuesta["meta"]["count"]}])
    bitacora_api.to_csv("bitacora_api.csv", index=False)
    print(bitacora_api[["base", "fecha", "registros"]].to_string(index=False))
# %% [md]
# ## Opcional: Scopus por API
#
# Necesita **tu propia clave** y, en general, la red de tu institución. Con `USAR_SCOPUS = False` no hace nada. La clave se escribe oculta y no queda guardada.
#
# No publiques los registros de Scopus: tienen condiciones de uso.
# %%
USAR_SCOPUS = False
if USAR_SCOPUS:
    from getpass import getpass
    clave = getpass("Clave API de Scopus: ")
    u = "https://api.elsevier.com/content/search/scopus?" + urllib.parse.urlencode(
        {"query": f"TITLE-ABS-KEY({BUSQUEDA})", "count": 25, "start": 0})
    pet = urllib.request.Request(u, headers={"X-ELS-APIKey": clave, "Accept": "application/json"})
    with urllib.request.urlopen(pet, timeout=60) as r:
        print("Registros en Scopus hoy:", json.load(r)["search-results"]["opensearch:totalResults"])
