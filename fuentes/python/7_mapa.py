# %% [md]
# # 7. Mapa de evidencia
#
# **Para qué sirve.** Un **mapa de evidencia** cruza dos dimensiones de tu pregunta y cuenta cuántos estudios hay en cada combinación. Muestra dónde se concentran las publicaciones y dónde hay pocas. No dice si algo funciona.
#
# Aquí las dimensiones son el **sistema productivo** (maíz, café, ganadería...) y el tipo de **respuesta** de adaptación (conocimiento local, política...).
#
# **Dónde estás en la revisión:** búsqueda → depuración → cribado → **mapa y síntesis**. Se hace **al final**, porque necesita saber qué estudios se incluyen y **codificarlos**, es decir, asignarles categorías.
#
# **Qué necesitas.** Internet para bajar los datos.
#
# **Qué tendrás al final.** Una cuadrícula coloreada, guardada como imagen y como tabla en `salidas`.
#
# **Cómo ejecutar en Colab.** Botón de reproducir, o **Shift+Enter**, **en orden de arriba abajo**.
# %% [md]
# ## Paso 0. Qué registros entran
#
# **Qué vamos a hacer.** Leer el corpus y quedarnos con los registros cuya probabilidad en `ranking_demo.csv` llega al `UMBRAL` de 0.5.
#
# **Advertencia.** La inclusión es **provisional**. Se deriva de etiquetas de un modelo de lenguaje, **sin validación humana**, más un clasificador. En una revisión real, aquí van los estudios que tu equipo incluyó.
#
# **Qué deberías ver.** `256 registros incluidos de forma PROVISIONAL`.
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
    for archivo in ["bitacora_busqueda.csv", "bitacora_busqueda_mejorada.csv", "corpus_crudo.csv", "corpus_mejorado_crudo.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"]:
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
# ## Sistema productivo × respuesta
#
# La codificación se hace buscando palabras. Es rápida y burda.
#
# Cada categoría tiene un **patrón de texto** (en programación, «expresión regular»). La barra vertical significa «o»: el patrón `coffee|cafetal` encuentra textos con una palabra o la otra.
#
# Ejemplo inventado: «Maize farmers adopt irrigation» cuenta para el sistema `maíz / milpa` y para `riego / agua`. En respuestas, cuenta para `manejo y tecnología`. Así que un registro puede sumar en **varias casillas**, y la suma de la cuadrícula no es el número de estudios.
#
# **Qué vamos a hacer.** Buscar en título y resumen, contar y dibujar. Más oscuro = más registros.
#
# **Qué deberías ver.** Una cuadrícula de 5 por 5. En la salida guardada, la casilla mayor es `riego / agua` con `política y gobernanza` (28). Las menores tienen 3.
#
# **Cuida los patrones:** cada término debe estar en una sola dimensión. Si `riego` definiera a la vez un sistema y una respuesta, esa casilla se llenaría sola.
#
# Los patrones también encuentran pedazos de palabras: `agua` aparece dentro de `Aguascalientes`, e `institu` dentro de `Instituto`. En `\bnativ`, `\b` marca el inicio de una palabra, para no contar `alternative`. Verifica a mano una muestra de cada casilla.
#
# **Prueba tú.** Añade un término a una categoría, separado con `|` y sin espacios alrededor. Por ejemplo, `|rust` (roya) en `café`. ¿Cambian los conteos? No añadas ni quites categorías sin ajustar también los `range(5)`.
# %%
# Cada categoría se busca con un patrón de texto ("expresión regular"): la barra | significa "o".
# Puedes editar los términos. Si cambias el número de categorías, cambia también los range(5) de abajo.
SISTEMAS = {"maíz / milpa": r"ma[ií]ze?\b|\bcorn\b|milpa", "café": r"coffee|caf[eé]|cafetal", "ganadería": r"livestock|cattle|dairy|ganader",
            "pesca": r"fisher|pesca|pesquer", "riego / agua": r"irrigat|riego|water|agua"}
RESPUESTAS = {"conocimiento local": r"local knowledge|traditional|indigenous|conocimiento|ind[ií]gena", "variedades / diversidad": r"variet|landrace|divers|\bnativ|criollo",
              "manejo y tecnología": r"technolog|tecnolog|management|manejo", "política y gobernanza": r"polic|pol[ií]tica|governance|gobernanza|institu",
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
# ## Cómo leer una celda vacía o casi vacía
#
# Puede ser un vacío de evidencia, de la búsqueda, de la base o de tu codificación. El mapa solo no te dice cuál.
# %% [md]
# ## Entregable
#
# Elige una celda casi vacía. Antes de llamarla vacío, responde:
#
# - ¿La búsqueda la cubre?
# - ¿La base la indexa?
# - ¿La codificación la ve?
# - ¿De verdad nadie la ha estudiado?
#
# **Mi frase sobre el mapa, sin sobreinterpretar:**
#
# Un ejemplo de forma cuidadosa: «Entre los registros incluidos de forma provisional, encontramos pocas menciones de...».
# %% [md]
# ## En resumen
#
# 1. Un mapa de evidencia cuenta estudios por combinación; no evalúa efectos ni calidad.
# 2. La codificación por palabras es un borrador: se verifica leyendo.
# 3. Las categorías que comparten términos inflan casillas.
# 4. Un vacío en el mapa es una pregunta por investigar, no una conclusión.
#
# **Errores comunes y cómo resolverlos**
#
# - `NameError`: ejecuta primero el paso 0.
# - `IndexError` o rótulos que no cuadran: cambiaste el número de categorías sin cambiar los `range(5)`.
# - `SyntaxError`: falta una comilla, una coma o una llave en `SISTEMAS` o `RESPUESTAS`.
# - Una categoría cuenta demasiado: quedó una barra `|` al inicio, al final o doble. Eso hace que coincida con cualquier texto.
