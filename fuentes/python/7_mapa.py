# %% [md]
# # 7. Mapa de evidencia
# Cruza dos dimensiones de tu pregunta y cuenta. Se hace **al final**: necesita decisiones de inclusión y una codificación.
#
# **Presentación:** bloque 5, láminas 106–109. Ejercicio: lámina 109.
# %%
# Herramientas para tablas y gráficas.
import warnings; warnings.filterwarnings("ignore", category=RuntimeWarning)
import os, re, itertools, collections
import numpy as np, pandas as pd, networkx as nx, matplotlib.pyplot as plt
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
SAL = os.path.join(os.path.dirname(DATOS), "salidas")
os.makedirs(SAL, exist_ok=True)  # crea la carpeta de resultados si no existe
corpus = pd.read_csv(f"{DATOS}/corpus_limpio.csv").fillna("")
rank = pd.read_csv(f"{DATOS}/ranking_demo.csv")
# UMBRAL: probabilidad mínima para incluir un registro (según ranking_demo.csv). Puedes cambiarlo.
UMBRAL = 0.5
inc = corpus[corpus.id.isin(rank[rank.prob >= UMBRAL].id)].copy()
print(len(inc), "registros incluidos de forma PROVISIONAL (modelo + clasificador; falta revisión humana)")
# %% [md]
# ## Mapa de evidencia: sistema productivo × respuesta
# Codificación por palabras: rápida y burda. Verifica a mano una muestra de cada celda.
# %%
# Cada categoría se busca con un patrón de texto ("expresión regular"): la barra | significa "o".
# Puedes editar los términos. Si cambias el número de categorías, cambia también los range(5) de abajo.
SISTEMAS = {"maíz / milpa": r"ma[ií]ze?\b|\bcorn\b|milpa", "café": r"coffee|caf[eé]|cafetal", "ganadería": r"livestock|cattle|dairy|ganader",
            "pesca": r"fisher|pesca|pesquer", "riego / agua": r"irrigat|riego|water|agua"}
RESPUESTAS = {"conocimiento local": r"local knowledge|traditional|indigenous|conocimiento|ind[ií]gena", "variedades / diversidad": r"variet|landrace|divers|nativ|criollo",
              "manejo y tecnología": r"technolog|tecnolog|management|manejo|irrigat|riego", "política y gobernanza": r"polic|pol[ií]tica|governance|gobernanza|institu",
              "migración / medios de vida": r"migra|livelihood|medios de vida|income|ingreso"}
# Junta título y resumen en minúsculas y cuenta los registros que mencionan a la vez cada sistema y
# cada respuesta. Un mismo registro puede contar en varias casillas.
texto = (inc.titulo + " " + inc.resumen).str.lower()
mapa = pd.DataFrame([[(texto.str.contains(s) & texto.str.contains(r)).sum() for r in RESPUESTAS.values()] for s in SISTEMAS.values()], SISTEMAS, RESPUESTAS)
# Dibuja el mapa (azul más oscuro = más registros), escribe las cifras y guarda imagen y tabla.
plt.figure(figsize=(9, 4)); plt.imshow(mapa, cmap="Blues"); plt.xticks(range(5), mapa.columns, rotation=30, ha="right"); plt.yticks(range(5), mapa.index)
for i in range(5):
    for j in range(5): plt.text(j, i, mapa.iat[i, j], ha="center", va="center", color="white" if mapa.iat[i, j] > mapa.values.max() / 2 else "black")
plt.tight_layout(); plt.savefig(f"{SAL}/mapa_evidencia.png", dpi=150); plt.show()
mapa.to_csv(f"{SAL}/mapa_evidencia.csv")
# %% [md]
# Una celda vacía puede ser un vacío de evidencia, de la búsqueda, de la base o de tu codificación.
# %% [md]
# ## Entregable
# Elige una celda casi vacía. Antes de llamarla vacío: ¿la búsqueda la cubre? ¿la base la indexa? ¿la codificación la ve? ¿nadie la ha estudiado?
#
# **Mi frase sobre el mapa, sin sobreinterpretar:**
