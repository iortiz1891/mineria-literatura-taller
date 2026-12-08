# Cómo se calcularon los temas de BERTopic del bloque 5 (práctica 6, parte A).
# Uso, desde la raíz del repositorio:  python scripts/bertopic_temas.py
# Necesita:  pip install bertopic sentence-transformers umap-learn hdbscan pandas
# Escribe salidas_py/temas_mapa.csv y salidas_py/temas_bertopic.csv
# (las copias congeladas del curso están en datos/; los nombres de la IA se agregaron después).
import os
import unicodedata
import numpy as np
import pandas as pd
from sentence_transformers import SentenceTransformer
from umap import UMAP
from hdbscan import HDBSCAN
from bertopic import BERTopic
from sklearn.feature_extraction.text import CountVectorizer, ENGLISH_STOP_WORDS

# 0. Los 478 incluidos por el modelo en la práctica 3: título + resumen de cada uno
corpus = pd.read_csv("datos/corpus_limpio.csv")
cribado = pd.read_csv("datos/cribado_modelo.csv")
inc = corpus[corpus.id.isin(cribado.id[cribado.decision_modelo == 1])].reset_index(drop=True)
textos = (inc.titulo + ". " + inc.resumen.fillna("")).tolist()
print(len(textos), "textos")

# 1. Representar: un modelo de lenguaje convierte cada texto en un vector de 384 números
modelo = SentenceTransformer("sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2", device="cpu")
E = modelo.encode(textos, normalize_embeddings=True)
print("vectores:", E.shape)

# 2. Reducir: UMAP pasa de 384 a 5 dimensiones, conservando a los vecinos cercanos
reducir = UMAP(n_neighbors=15, n_components=5, min_dist=0.0, metric="cosine", random_state=42)
# 3. Agrupar: HDBSCAN forma grupos de 6 textos o más; lo que no cae en ninguno queda como -1 (sin tema)
agrupar = HDBSCAN(min_cluster_size=6, metric="euclidean", cluster_selection_method="leaf", prediction_data=True)
# 4. Describir: c-TF-IDF busca las palabras propias de cada grupo (sin palabras vacías ni las de la búsqueda)
vacias = list(ENGLISH_STOP_WORDS) + (
    "de la el en y los las del que un una por con para se su al es como más sus este esta entre sobre lo no son ha han fue ser "
    "climate change adaptation mexico méxico mexican cambio climático adaptación study results").split()
describir = CountVectorizer(stop_words=vacias, min_df=2, ngram_range=(1, 2), token_pattern=r"(?u)\b[a-záéíóúñ]{3,}\b")

# language="multilingual" conserva los acentos; NFC unifica cómo se escriben las letras acentuadas
bt = BERTopic(language="multilingual", umap_model=reducir, hdbscan_model=agrupar, vectorizer_model=describir)
tema, _ = bt.fit_transform([unicodedata.normalize("NFC", t) for t in textos], E)
tema = np.array(tema)
print(len(set(tema) - {-1}), "temas ·", (tema == -1).sum(), "sin tema")

# Mapa: otra reducción, a 2 dimensiones, solo para dibujar
xy = UMAP(n_neighbors=15, n_components=2, min_dist=0.1, metric="cosine", random_state=42).fit_transform(E)

# Tabla de temas: tamaño, 8 palabras y los 4 títulos más cercanos al centro del grupo (lo que lee la IA para nombrarlo)
filas = []
for k in sorted(set(tema) - {-1}):
    i = np.where(tema == k)[0]
    cerca = i[np.argsort(-(E[i] @ E[i].mean(0)))][:4]
    filas.append({"tema": k, "documentos": len(i),
                  "terminos": ", ".join(w for w, _ in bt.get_topic(k)[:8]),
                  "titulos": " | ".join(inc.titulo[cerca])})

os.makedirs("salidas_py", exist_ok=True)
pd.DataFrame({"id": inc.id, "tema": tema, "x": xy[:, 0].round(4), "y": xy[:, 1].round(4)}).to_csv("salidas_py/temas_mapa.csv", index=False)
pd.DataFrame(filas).to_csv("salidas_py/temas_bertopic.csv", index=False)
print(pd.DataFrame(filas)[["tema", "documentos", "terminos"]].to_string(index=False))
