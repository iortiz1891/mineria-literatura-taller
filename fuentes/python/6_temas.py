# %% [md]
# # 6. Modelos de temas: NMF y BERTopic
#
# **Para qué sirve.** Un **modelo de temas** agrupa textos que se parecen, sin que tú definas antes las categorías. Con cientos de resúmenes, ayuda a ver de qué se habla. No lee por ti: propone grupos que debes revisar.
#
# **Dónde estás en la revisión:** es parte del **mapa del campo**. Este cuaderno es para después del taller y solo existe en Python.
#
# **Dos caminos:**
#
# - **Parte A:** TF-IDF + NMF. Cuenta palabras. Es ligera.
# - **Parte B:** BERTopic (Grootendorst, 2022). Usa un modelo de lenguaje para representar cada texto. Pide instalar paquetes y descargar un modelo.
#
# **Qué necesitas.** Internet. Para la parte B, además, un paso de instalación que **tienes que hacer tú** (está explicado justo antes de la parte B).
#
# **Qué tendrás al final.** Una lista de temas, una comparación entre métodos, pruebas de estabilidad y un mapa de documentos.
#
# **Cómo ejecutar en Colab.** Botón de reproducir, o **Shift+Enter**, **en orden de arriba abajo**. Ejecuta la parte A aunque te interese solo la B, porque en A se bajan los datos.
# %% [md]
# ## A. Punto de partida: TF-IDF + NMF
#
# - **TF-IDF** convierte cada texto en números. Una palabra pesa más si es frecuente en ese texto y rara en los demás. Si casi todos dicen `farmers`, distingue poco; si pocos dicen `coffee`, distingue mucho.
# - **NMF** busca grupos de palabras que suelen ir juntas. A cada grupo le llamamos **tema**.
#
# Ejemplo inventado: si varios resúmenes juntan `coffee`, `rust`, `shade` y otros juntan `drought`, `yields`, `rainfed`, el método puede proponer dos temas. El método no sabe cómo se llaman: el nombre lo pones tú.
#
# **Qué vamos a hacer.** Cargar herramientas y datos, y quedarnos con el subconjunto incluido de forma **provisional**.
#
# **Advertencia.** Esa inclusión se deriva de etiquetas de un modelo de lenguaje, **sin validación humana**, más un clasificador.
#
# **Qué deberías ver.** `256 registros incluidos de forma PROVISIONAL`.
# %%
# Herramientas. TF-IDF convierte textos en números según qué tan característica es cada palabra.
# NMF busca grupos de palabras que suelen aparecer juntas ("temas").
import warnings; warnings.filterwarnings("ignore", category=RuntimeWarning)
import os, re, collections
import numpy as np, pandas as pd, matplotlib.pyplot as plt
from sklearn.feature_extraction.text import TfidfVectorizer, ENGLISH_STOP_WORDS
from sklearn.decomposition import NMF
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
corpus = pd.read_csv(f"{DATOS}/corpus_limpio.csv").fillna("")
rank = pd.read_csv(f"{DATOS}/ranking_demo.csv")
# UMBRAL: probabilidad mínima para incluir un registro (según ranking_demo.csv). Puedes cambiarlo.
UMBRAL = 0.5
inc = corpus[corpus.id.isin(rank[rank.prob >= UMBRAL].id)].copy()
print(len(inc), "registros incluidos de forma PROVISIONAL (modelo + clasificador; falta revisión humana)")
# %% [md]
# ### Cinco temas a partir de palabras
#
# **Qué vamos a hacer.** Quitar **palabras vacías** (las que no ayudan a distinguir, como `the`, `de` o `Mexico`, que está en la propia búsqueda) y pedir 5 temas.
#
# **Qué deberías ver.** Cinco renglones: número del tema, cuántos documentos pesan más en él y 8 palabras. En la salida guardada, un tema junta `farmers, knowledge, perceptions` y otro `fisheries, gulf, fishing`.
#
# **Mira el tema 1:** `producción, maíz, sistemas...`. Todas son palabras en español. Con textos en dos idiomas, un «tema» puede ser solo el **idioma**. Revisa antes de interpretar.
#
# **Prueba tú.** Cambia `NMF(5, ...)` por 3 o por 8. El número de temas lo eliges tú, no sale de los datos.
# %%
# vacias: palabras que se ignoran por muy comunes (artículos y términos de la propia búsqueda).
# Puedes agregar más, separadas por espacios.
vacias = list(ENGLISH_STOP_WORDS) + "de la el en y los las del que un una por con para se su al es como más sus este esta entre sobre climate change adaptation mexico méxico cambio climático adaptación study results".split()
# min_df=3: la palabra debe estar en 3 textos o más; max_df=.6: en no más del 60 %.
V = TfidfVectorizer(stop_words=vacias, min_df=3, max_df=.6, token_pattern=r"(?u)\b[a-záéíóúñ]{3,}\b")
X = V.fit_transform(inc.titulo + " " + inc.resumen)
# Pide 5 temas (puedes cambiarlo). Por tema verás: número, documentos donde pesa más y 8 palabras.
m = NMF(5, random_state=1, init="nndsvda", max_iter=600); W = m.fit_transform(X); t = np.array(V.get_feature_names_out())
for i, h in enumerate(m.components_): print(i, (W.argmax(1) == i).sum(), ", ".join(t[h.argsort()[::-1][:8]]))
# %% [md]
# ## Requisitos para la parte B: instala antes de seguir
#
# **Haz esto antes de ejecutar cualquier celda de la parte B.** El comando de instalación **no está en una celda de código**. Tienes que ponerlo tú:
#
# 1. En Colab, crea una celda de código nueva aquí mismo (botón **+ Código**).
# 2. Copia y pega esta línea completa en esa celda, incluido el signo `!`:
#
# ```
# !pip install bertopic==0.17.3 sentence-transformers==5.1.2 umap-learn==0.5.12 hdbscan==0.8.42
# ```
#
# 3. Ejecútala y espera a que termine.
# 4. Si Colab te pide reiniciar la sesión, acéptalo y vuelve a ejecutar el cuaderno desde el principio.
#
# Nota: la instalación en Colab con estas versiones **no se ha probado**. En tu computadora, usa la misma línea sin el `!`, en la terminal.
#
# La primera vez también se descarga el modelo que representa los textos (varios cientos de MB). Usa una red estable.
# %% [md]
# ## B. Representaciones semánticas: BERTopic
#
# **Semántico** quiere decir «relacionado con el significado». BERTopic encadena cuatro piezas:
#
# 1. representa cada texto con un modelo de lenguaje;
# 2. reduce la cantidad de números (UMAP);
# 3. agrupa los textos que quedan muy juntos (HDBSCAN);
# 4. describe cada grupo con sus palabras características (TF-IDF por grupo).
#
# Desde aquí se trabaja con el corpus depurado **completo** (754 registros), no con los 256 de la parte A. Por eso no compares los temas de A y B como si fueran de los mismos documentos.
#
# **Qué vamos a hacer.** Cargar los paquetes y volver a leer el corpus.
#
# **Qué deberías ver.** `754 registros · 128 con idioma declarado español · sin resumen: 103`.
#
# Si aparece `ModuleNotFoundError`, no se ha instalado: regresa a los requisitos.
# %%
# Carga las herramientas de BERTopic. Si aparece "ModuleNotFoundError", falta instalar los paquetes
# (ver Requisitos arriba).
import os, collections, warnings
warnings.filterwarnings("ignore")
os.environ["TOKENIZERS_PARALLELISM"] = "false"
import numpy as np, pandas as pd, matplotlib.pyplot as plt
from sentence_transformers import SentenceTransformer
from bertopic import BERTopic
from umap import UMAP
from hdbscan import HDBSCAN
from sklearn.feature_extraction.text import CountVectorizer, TfidfVectorizer, ENGLISH_STOP_WORDS
from sklearn.decomposition import NMF
from sklearn.metrics import adjusted_rand_score, normalized_mutual_info_score
# Vuelve a leer el corpus. es marca los registros en español; dos, los que están en inglés o español.
DATOS = "datos" if os.path.isdir("datos") else "../datos"
SAL = os.path.join(os.path.dirname(DATOS), "salidas"); os.makedirs(SAL, exist_ok=True)
corpus = pd.read_csv(f"{DATOS}/corpus_limpio.csv").fillna("")
textos = (corpus.titulo + ". " + corpus.resumen).tolist()
es = (corpus.idioma == "es").values; dos = corpus.idioma.isin(["en", "es"]).values
print(len(textos), "registros ·", int(es.sum()), "con idioma declarado español · sin resumen:", int((corpus.resumen == "").sum()))
# %% [md]
# ## 1. Representar: un vector por documento
#
# Un **vector** es una lista de números. El modelo convierte cada texto en uno, llamado **embedding**. Textos de significado parecido quedan cercanos. Por ejemplo, se esperaría que un resumen en español sobre sequía en el maíz quede cerca de uno en inglés sobre el mismo asunto.
#
# El modelo es multilingüe. **Límite:** solo lee el principio de textos largos (128 fragmentos de texto por omisión). Lo que viene después no cuenta.
#
# **Qué deberías ver.** `(754, 384) · longitud máxima: 128`: 754 documentos, cada uno con 384 números. Puede tardar unos minutos.
# %%
# Un modelo de lenguaje convierte cada texto en un vector (lista de números, en inglés "embedding");
# textos de significado parecido quedan cercanos. Puede tardar unos minutos.
MODELO = "sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2"
codificador = SentenceTransformer(MODELO, device="cpu")
E = codificador.encode(textos, normalize_embeddings=True, show_progress_bar=False)
print(E.shape, "· longitud máxima:", codificador.max_seq_length)
# %% [md]
# ## 2. Reducir, agrupar y describir
#
# **Qué vamos a hacer.** Entrenar BERTopic y armar una tabla de temas. Tres ajustes que puedes cambiar después:
#
# - `semilla`: fija el azar;
# - `min_grupo`: documentos mínimos para formar un tema;
# - `vecinos`: cuántos textos cercanos se consideran al reducir.
#
# El tema **-1** significa «sin tema».
#
# **Qué deberías ver.** En la salida guardada: solo **2 temas** y ningún documento sin tema. El tema 0 junta casi todo (699 documentos) y el tema 1 es de café (55).
#
# **Para pensar.** Un tema que contiene casi todo no describe nada. Los valores por omisión no sirven para cualquier corpus: prueba otros y dilo.
#
# Tus números pueden no coincidir exactamente si cambian las versiones o la computadora.
# %%
# Palabras que no se usarán para describir los temas.
vacias = list(ENGLISH_STOP_WORDS) + "de la el en y los las del que un una por con para se su al es como más sus este esta entre sobre lo no son ha han fue ser climate change adaptation mexico méxico mexican cambio climático adaptación study results".split()
# ajustar construye y entrena BERTopic. Puedes cambiar: semilla (azar), min_grupo (documentos mínimos
# por tema) y vecinos (más vecinos suele dar una vista más global). El tema -1 es "sin tema".
def ajustar(semilla=42, min_grupo=10, vecinos=15):
    m = BERTopic(embedding_model=codificador,
                 umap_model=UMAP(n_neighbors=vecinos, n_components=5, min_dist=0.0, metric="cosine", random_state=semilla),
                 hdbscan_model=HDBSCAN(min_cluster_size=min_grupo, metric="euclidean", cluster_selection_method="eom", prediction_data=True),
                 vectorizer_model=CountVectorizer(stop_words=vacias, min_df=2, ngram_range=(1, 2), token_pattern=r"(?u)\b[a-záéíóúñ]{3,}\b"),
                 calculate_probabilities=False, verbose=False)
    t, _ = m.fit_transform(textos, E)
    return m, np.array(t)
modelo, temas = ajustar()
# Arma una tabla por tema: cuántos documentos, cuántos en español y sus 7 términos principales.
def tabla_temas(m, t):
    filas = []
    for k in sorted(set(t) - {-1}):
        i = t == k
        filas.append((k, int(i.sum()), int(es[i].sum()), ", ".join(p for p, _ in m.get_topic(k)[:7])))
    return pd.DataFrame(filas, columns=["tema", "documentos", "en_espanol", "terminos"])
T = tabla_temas(modelo, temas)
print("Temas:", len(T), "· documentos sin tema (-1):", int((temas == -1).sum()))
pd.set_option("display.max_colwidth", 120); display(T)
T.to_csv(f"{SAL}/temas_bertopic.csv", index=False)
# %% [md]
# ## 3. Leer documentos, no solo palabras
#
# **Por qué.** Unas cuantas palabras pueden sugerir un nombre equivocado.
#
# **Qué deberías ver.** Para cada tema, los 3 títulos más cercanos al centro del grupo.
#
# **Para pensar.** Lee los títulos del tema 0. ¿Tratan de lo mismo? ¿Todos cumplen los criterios del caso?
# %%
# Para los primeros 6 temas, muestra los 3 títulos más representativos (cercanos al centro del tema).
for k in T.tema[:6]:
    idx = np.where(temas == k)[0]
    centro = E[idx].mean(0); cerca = idx[np.argsort(-(E[idx] @ centro))[:3]]
    print(f"\nTema {k}")
    for i in cerca: print("   ", corpus.titulo[i][:110])
# %% [md]
# ## 4. ¿Separa por idioma?
#
# **Qué vamos a hacer.** Hacer temas con TF-IDF + NMF sobre los mismos 754 textos y comparar con BERTopic.
#
# La **información mutua** con el idioma indica cuánto te dice el tema sobre el idioma del texto. 0: nada. 1: todo. También se muestra la mayor proporción de español dentro de un tema.
#
# **Qué deberías ver.**
#
# | Método | Información mutua | Máxima proporción de español |
# |---|---|---|
# | TF-IDF + NMF | 0.73 | 0.97 |
# | BERTopic multilingüe | 0.00 | 0.22 |
#
# En el corpus (inglés y español), 0.17 está en español. Aquí, TF-IDF + NMF tiene un tema formado casi solo por textos en español; BERTopic mezcla más los idiomas. Eso no demuestra que sus temas sean mejores en todo.
# %%
# Hace temas con TF-IDF + NMF, en igual número, para compararlos con BERTopic.
V = TfidfVectorizer(stop_words=vacias, min_df=3, max_df=.6, token_pattern=r"(?u)\b[a-záéíóúñ]{3,}\b")
X = V.fit_transform(textos)
W = NMF(max(len(T), 2), random_state=1, init="nndsvda", max_iter=800).fit_transform(X); t_nmf = W.argmax(1)
# Información mutua con el idioma: 0 = los temas no dicen nada del idioma; 1 = lo reflejan por completo.
# También se reporta la mayor proporción de español dentro de un tema.
def idioma(t):
    v = dos & (t != -1)
    nmi = normalized_mutual_info_score(es[v], t[v])
    peor = max(es[v & (t == k)].mean() for k in set(t[v]))
    return round(float(nmi), 2), round(float(peor), 2)
comp = pd.DataFrame([("TF-IDF + NMF", *idioma(t_nmf)), ("BERTopic multilingüe", *idioma(temas))], columns=["metodo", "informacion_mutua_con_idioma", "max_proporcion_espanol_en_un_tema"])
display(comp); comp.to_csv(f"{SAL}/temas_idioma.csv", index=False)
print("Proporción de español en el corpus:", round(float(es[dos].mean()), 2))
# %% [md]
# ## 5. ¿Resisten a la semilla y a los parámetros?
#
# **Por qué.** Si los temas cambian mucho al cambiar el azar, no son un hallazgo firme.
#
# **Qué vamos a hacer.** Repetir con 10 semillas y con otros tamaños mínimos. Cada resultado se compara con el inicial usando **ARI**: 1 significa agrupaciones iguales; cerca de 0, parecido como al azar. `ARI_sin_ruido` omite los documentos sin tema.
#
# **Qué deberías ver.** Tarda varios minutos. En la salida guardada:
#
# - con las semillas 1 a 9 salen 2 temas, casi iguales al original (ARI de 0.99 a 1);
# - con la semilla 10 salen 4 temas y 12 documentos sin tema (ARI 0.30);
# - con `min_grupo` 8 salen 3 temas (ARI 0.46).
#
# **Conclusión importante:** que un resultado sea estable **no** lo hace útil: dos temas, uno con casi todo, dicen muy poco. Y una sola semilla puede cambiarlo.
# %%
# Repite con 10 semillas y con otros tamaños mínimos, y compara con el resultado inicial (ARI: 1 = iguales).
# Tarda varios minutos. ARI_sin_ruido omite los documentos sin tema. Puedes cambiar los valores.
filas = []
for s in range(1, 11):
    _, t = ajustar(semilla=s)
    v = (t != -1) & (temas != -1)
    filas.append(("semilla", s, len(set(t) - {-1}), int((t == -1).sum()), round(float(adjusted_rand_score(temas, t)), 2), round(float(adjusted_rand_score(temas[v], t[v])), 2)))
for g in (5, 8, 15, 20):
    _, t = ajustar(min_grupo=g)
    v = (t != -1) & (temas != -1)
    filas.append(("min_grupo", g, len(set(t) - {-1}), int((t == -1).sum()), round(float(adjusted_rand_score(temas, t)), 2), round(float(adjusted_rand_score(temas[v], t[v])), 2)))
estab = pd.DataFrame(filas, columns=["cambia", "valor", "temas", "sin_tema", "ARI_todos", "ARI_sin_ruido"])
display(estab); estab.to_csv(f"{SAL}/temas_estabilidad.csv", index=False)
# %% [md]
# ## 6. Los documentos sin tema
#
# `-1` no es basura: son textos que no caen en una zona con muchos textos juntos. Se pueden reasignar al tema más cercano, pero hay que decirlo.
#
# **Qué deberías ver.** En la salida guardada no hay documentos sin tema, así que la celda no imprime nada. Con otra semilla sí puede haberlos.
#
# **Para pensar.** Que se puedan reasignar no quiere decir que encajen bien. Lee algunos antes de decidir.
# %%
# Prueba reasignar los documentos sin tema al más cercano. Solo muestra el conteo; "temas" no cambia.
if (temas == -1).any():
    nuevos = np.array(modelo.reduce_outliers(textos, list(temas), strategy="embeddings", embeddings=E))
    print("Sin tema antes:", int((temas == -1).sum()), "· después de reasignar por cercanía:", int((nuevos == -1).sum()))
# %% [md]
# ## 7. Dibujar los documentos
#
# **Qué vamos a hacer.** Poner cada documento como un punto en dos dimensiones. Gris: sin tema. Color y número: tema.
#
# Esta **proyección** aplasta muchos números en solo dos. Sirve para mirar; las distancias entre grupos **no se interpretan**.
#
# **Qué deberías ver.** El dibujo. Se guardan `temas_mapa.png` y `temas_documentos.csv` en `salidas`.
# %%
# Dibuja un punto por documento: gris = sin tema, color y número = tema. Guarda la imagen y una tabla.
P = UMAP(n_neighbors=15, n_components=2, min_dist=0.1, metric="cosine", random_state=42).fit_transform(E)
plt.figure(figsize=(11, 7))
plt.scatter(*P[temas == -1].T, s=10, c="lightgrey")
plt.scatter(*P[temas != -1].T, s=14, c=temas[temas != -1] % 20, cmap="tab20", vmin=0, vmax=19)
for k in T.tema:
    c = np.median(P[temas == k], 0); plt.text(*c, str(k), fontsize=14, weight="bold")
plt.axis("off"); plt.tight_layout(); plt.savefig(f"{SAL}/temas_mapa.png", dpi=150); plt.show()
pd.DataFrame({"id": corpus.id, "tema": temas, "x": P[:, 0].round(3), "y": P[:, 1].round(3)}).to_csv(f"{SAL}/temas_documentos.csv", index=False)
# %% [md]
# ## Entregable
#
# Nombra tres temas **después** de leer sus documentos. Escribe: modelo, semilla, tamaño mínimo de grupo, número de documentos sin tema y qué temas cambiaron con otra semilla.
# %% [md]
# ## En resumen
#
# 1. Un modelo de temas propone grupos; los nombres y su validez dependen de que leas documentos.
# 2. En textos de varios idiomas, revisa si los temas solo separan por idioma.
# 3. Prueba otras semillas y parámetros. Aquí el número de temas cambia mucho.
# 4. Reporta modelo, ajustes y documentos sin tema.
#
# **Errores comunes y cómo resolverlos**
#
# - `ModuleNotFoundError`: falta la instalación. Pega la línea `!pip install ...` en una celda nueva y ejecútala.
# - `FileNotFoundError` al empezar la parte B: no ejecutaste la parte A, que baja los datos.
# - `NameError` después de reiniciar la sesión: se borró la memoria. Ejecuta de nuevo desde el principio.
# - Falla la descarga del modelo: revisa la conexión y vuelve a ejecutar esa celda.
# - Tus temas no coinciden con los descritos: puede deberse a versiones, ajustes o equipo. Describe lo que **tú** obtuviste.
