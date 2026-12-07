# %% [md]
# # 6. Modelos de temas: NMF y BERTopic
# **Presentación:** bloque 5, láminas 96–104.
# 
# BERTopic (Grootendorst, 2022) encadena cuatro piezas: representación de cada texto con un modelo de lenguaje, reducción de dimensiones (UMAP), agrupamiento por densidad (HDBSCAN) y descripción de cada grupo con TF-IDF por clase.
#
# **Requisitos:** en Colab, `!pip install bertopic==0.17.3 sentence-transformers==5.1.2 umap-learn==0.5.12 hdbscan==0.8.42` (instalación en Colab no probada). La primera vez se descarga el modelo de representación (varios cientos de MB). Solo en Python.
# %% [md]
# ## A. Punto de partida: TF-IDF + NMF
# Sin descargas grandes. Se usa el subconjunto **provisionalmente** incluido.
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
    for archivo in ["bitacora_busqueda.csv", "corpus_crudo.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"]:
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
# ### Cinco temas con matriz de palabras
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
# Con textos en dos idiomas, un «tema» puede ser solo el **idioma**. Revisa antes de interpretar. Alternativa multilingüe: embeddings + BERTopic (Grootendorst, 2022).
# %% [md]
# ## B. Representaciones semánticas: BERTopic
# Desde aquí se trabaja con el corpus depurado completo.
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
# El modelo es multilingüe. **Límite:** solo lee el principio de textos largos (128 fragmentos por omisión).
# %%
# Un modelo de lenguaje convierte cada texto en un vector (lista de números, en inglés "embedding");
# textos de significado parecido quedan cercanos. Puede tardar unos minutos.
MODELO = "sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2"
codificador = SentenceTransformer(MODELO, device="cpu")
E = codificador.encode(textos, normalize_embeddings=True, show_progress_bar=False)
print(E.shape, "· longitud máxima:", codificador.max_seq_length)
# %% [md]
# ## 2. Reducir, agrupar y describir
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
# %%
# Para los primeros 6 temas, muestra los 3 títulos más representativos (cercanos al centro del tema).
for k in T.tema[:6]:
    idx = np.where(temas == k)[0]
    centro = E[idx].mean(0); cerca = idx[np.argsort(-(E[idx] @ centro))[:3]]
    print(f"\nTema {k}")
    for i in cerca: print("   ", corpus.titulo[i][:110])
# %% [md]
# ## 4. ¿Separa por idioma? Comparación con TF-IDF + NMF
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
# `-1` no es basura: son textos que no caen en una región densa. Se pueden reasignar, pero hay que decirlo.
# %%
# Prueba reasignar los documentos sin tema al más cercano. Solo muestra el conteo; "temas" no cambia.
if (temas == -1).any():
    nuevos = np.array(modelo.reduce_outliers(textos, list(temas), strategy="embeddings", embeddings=E))
    print("Sin tema antes:", int((temas == -1).sum()), "· después de reasignar por cercanía:", int((nuevos == -1).sum()))
# %% [md]
# ## 7. Dibujar los documentos
# La proyección en dos dimensiones sirve para mirar; las distancias entre grupos no se interpretan.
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
# Nombra tres temas **después** de leer sus documentos y escribe: modelo, semilla, tamaño mínimo de grupo, documentos sin tema y qué temas cambiaron con otra semilla.
