# %% [md]
# # 1. Construir el corpus
# **Pregunta:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura y los sistemas alimentarios en México?
#
# | PCC | |
# |---|---|
# | Población | agricultura, sistemas alimentarios, personas productoras |
# | Concepto | adaptación al cambio climático |
# | Contexto | México |
#
# En Colab no hay que subir archivos: los datos se bajan solos desde GitHub.
# 
# **Presentación:** bloque 1, láminas 18–37. Ejercicio: lámina 37 (15 min).
# %%
# Cargamos herramientas. pandas (pd) sirve para trabajar con tablas.
import os, json, urllib.parse, urllib.request
import pandas as pd
# Prepara los datos: si no hay carpeta datos, baja los archivos del curso (necesita internet).
# DATOS guarda la ruta de la carpeta. No necesitas cambiar nada aquí.
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
if not os.path.isdir("../datos"):
    import urllib.request
    BASE = "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
    os.makedirs("datos", exist_ok=True)
    for archivo in ["bitacora_busqueda.csv", "corpus_crudo.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"]:
        if not os.path.exists("datos/" + archivo):  # solo baja lo que falta
            urllib.request.urlretrieve(BASE + archivo, "datos/" + archivo)
DATOS = "datos" if os.path.isdir("datos") else "../datos"
# %% [md]
# ## Anatomía de la cadena
# Un bloque por concepto; `OR` dentro del bloque (sensibilidad), `AND` entre bloques (precisión).
# %%
# Tu cadena de búsqueda. Puedes cambiar los términos; respeta las comillas y los paréntesis.
# La función contar pregunta a OpenAlex (base abierta de literatura académica) cuántos trabajos
# tienen esa cadena en el título o el resumen. No descarga los trabajos.
BUSQUEDA = '("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico'
def contar(q):
    p = {"filter": "title_and_abstract.search:" + q, "per-page": 1}
    # Si definiste la variable de entorno OPENALEX_API_KEY (tu clave), se usa.
    if os.environ.get("OPENALEX_API_KEY"): p["api_key"] = os.environ["OPENALEX_API_KEY"]
    try:
        with urllib.request.urlopen("https://api.openalex.org/works?" + urllib.parse.urlencode(p), timeout=30) as r:
            return json.load(r)["meta"]["count"]
    except Exception as e:
        return f"sin conexión o sin cuota ({e})"
# Con False no se consulta internet y esta celda no muestra nada. Con True verás un número
# (o un aviso si no hay conexión o se acabó la cuota).
EN_VIVO = False   # cambia a True si tienes tu clave gratuita de OpenAlex
if EN_VIVO:
    print(contar(BUSQUEDA))
# %% [md]
# **Tu turno:** quita el bloque de agricultura, o añade `OR maize OR coffee`. ¿Cuánto cambia el número? ¿Qué ganas y qué pierdes?
# %% [md]
# ## El corpus congelado
# Todas las personas trabajamos con la misma descarga. La bitácora dice qué se buscó, dónde y cuándo.
# %%
# Lee la bitácora y el corpus crudo (todos los registros, sin depurar).
# CSV es una tabla guardada como texto. Verás la bitácora y el total de registros.
bitacora = pd.read_csv(f"{DATOS}/bitacora_busqueda.csv")
crudo = pd.read_csv(f"{DATOS}/corpus_crudo.csv")
display(bitacora)
print(len(crudo), "registros")
# %%
# Resumen rápido: tipos de documento, idiomas, registros sin resumen y una gráfica por año.
# Puedes cambiar el año inicial (2000).
display(crudo["tipo"].value_counts().head(8))
display(crudo["idioma"].value_counts())
print("Sin resumen:", crudo["resumen"].isna().sum())
ax = crudo.query("anio >= 2000")["anio"].value_counts().sort_index().plot.bar(figsize=(10, 3), title="Registros por año (2026 incompleto)", ylabel="registros", xlabel="año")
# %% [md]
# ## Prueba de sensibilidad
# Antes de confiar en una cadena, comprueba que recupera estudios que **ya sabes** que son relevantes. Escribe palabras del título de 3 que conozcas.
# %%
# Estudios o palabras "centinela": cosas que sabes que deben aparecer. Cámbialas por las tuyas.
# Para cada una se cuenta cuántos títulos la contienen (no se revisa el resumen).
# Un 0 es una señal para revisar la palabra o la cadena de búsqueda.
conocidos = ["maize", "coffee"]
for c in conocidos:
    print(c, "->", crudo["titulo"].str.contains(c, case=False, na=False).sum())
# %% [md]
# ## Entregable (lámina 37)
# - Bloques de la cadena:
# - Tres estudios o términos centinela y si aparecen:
# - Un sinónimo que falta (pruébalo abajo):
# %%
# Cambia la palabra entre comillas y vuelve a ejecutar. Usa términos en el idioma de los títulos que buscas.
SINONIMO = "drought"
print(crudo["titulo"].str.contains(SINONIMO, case=False, na=False).sum(), "títulos contienen", SINONIMO)
