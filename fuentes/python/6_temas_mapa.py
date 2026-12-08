# %% [md]
# # 6. Temas y mapa de evidencia (práctica integrada)
#
# **Para qué sirve.** Primero ves **de qué se habla** en los estudios incluidos; después, **dónde hay y dónde falta evidencia**.
#
# - **Parte A · Temas:** BERTopic agrupa los resúmenes por **significado** y una IA le pone nombre a cada grupo. En este cuaderno **BERTopic se calcula aquí mismo**, paso a paso.
# - **Parte B · Mapa de evidencia:** cruza sistema productivo × respuesta y cuenta estudios por celda.
#
# Las dos partes se conectan: los temas que salen en la parte A (maíz, café, pesca, agua, políticas, percepción) son los ejes del mapa de la parte B.
#
# **Dónde estamos en la revisión:** describir el campo y mapear la evidencia, ya con los estudios incluidos.
#
# **Con qué datos:** solo los **478 incluidos** en el cribado de la práctica 3, con su ficha de extracción (práctica 3b). Cribado y ficha los hizo un modelo, **sin validación humana**: el resultado es un ejercicio, no un hallazgo.
#
# **Qué necesitas:** Colab con entorno Python. No hay que subir archivos. La instalación de BERTopic y la descarga del modelo tardan unos **3 a 5 minutos**.
#
# **Qué tendrás al final:** una tabla de temas con nombre, un mapa de temas, dos mapas de evidencia y una frase prudente.
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, en orden.
# %% [md]
# **Qué vamos a hacer.** Instalar BERTopic. Es lo más lento del cuaderno: ejecútalo apenas abras.
#
# **Qué deberías ver.** Nada, o unas líneas de instalación. Si Colab pide **reiniciar la sesión**, acepta y sigue desde la celda siguiente.
# %%
# Instala BERTopic y lo que necesita (umap-learn, hdbscan, sentence-transformers).
%pip install -q bertopic umap-learn hdbscan sentence-transformers
# %% [md]
# **Qué vamos a hacer.** Bajar los datos y quedarnos con los registros que el modelo incluyó en la práctica 3.
#
# **Qué deberías ver.** `478 registros incluidos de forma PROVISIONAL`.
# %%
import os, textwrap, unicodedata, urllib.request, warnings
warnings.filterwarnings("ignore")   # oculta avisos de las librerías que no afectan el resultado
import numpy as np, pandas as pd, matplotlib.pyplot as plt, matplotlib.colors as mcolors
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
BASE = "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
DATOS = "../datos" if os.path.isdir("../datos") else "datos"
os.makedirs(DATOS, exist_ok=True)
for archivo in ["corpus_limpio.csv", "cribado_modelo.csv", "extraccion_modelo.csv", "temas_bertopic.csv"]:
    if not os.path.exists(os.path.join(DATOS, archivo)):   # solo baja lo que falta
        urllib.request.urlretrieve(BASE + archivo, os.path.join(DATOS, archivo))
SAL = "salidas"; os.makedirs(SAL, exist_ok=True)
# El corpus depurado y el cribado del modelo (práctica 3): 1 = incluir, 0 = excluir.
corpus = pd.read_csv(os.path.join(DATOS, "corpus_limpio.csv"))
cribado = pd.read_csv(os.path.join(DATOS, "cribado_modelo.csv"))
inc = corpus[corpus.id.isin(cribado.id[cribado.decision_modelo == 1])].reset_index(drop=True)
print(len(inc), "registros incluidos de forma PROVISIONAL (cribado por un modelo, falta revisión humana)")
# %% [md]
# ## Parte A · Temas con BERTopic
#
# ### 1. Cómo trabaja BERTopic
#
# | Paso | Qué hace |
# |---|---|
# | 1. Representar | Un modelo de lenguaje convierte cada título + resumen en un vector (*embedding*). Aquí, `paraphrase-multilingual-MiniLM-L12-v2`. |
# | 2. Reducir (UMAP) | El modelo del paso 1 siempre da **384 números** por texto (así está hecho). UMAP los resume en **5**, conservando quién está cerca de quién. |
# | 3. Agrupar (HDBSCAN) | Forma grupos donde hay muchos textos juntos. Lo que no cae en ningún grupo queda como tema **-1, sin tema**. |
# | 4. Describir (c-TF-IDF) | Busca las palabras más propias de cada grupo. |
# | 5. Nombrar (IA) | Un modelo de lenguaje (Claude) lee las palabras y cuatro títulos de cada tema y propone un nombre. |
#
# **¿Por qué reducir de 384 a 5?** Con 384 dimensiones, todas las distancias se parecen: cada texto queda casi igual de lejos de todos los demás, y HDBSCAN no encuentra dónde hay "muchos textos juntos". Con 5 dimensiones, los grupos densos vuelven a notarse. Se usan 5 porque es el valor por defecto de BERTopic. El mapa de la sección 6 usa otra reducción, a **2**, solo para poder dibujarlo.
#
# Cada paso tiene ajustes, y cada ajuste es una decisión que se reporta.
# %% [md]
# ### 2. Representar: cada texto se vuelve un vector
#
# **Qué vamos a hacer.** Juntar título y resumen de cada uno de los 478, bajar el modelo de lenguaje y convertir cada texto en 384 números.
#
# **Qué deberías ver.** `(478, 384)`: 478 textos, 384 números cada uno. La primera vez baja el modelo (unos 500 MB).
# %%
from sentence_transformers import SentenceTransformer
# Cada texto es el título más el resumen. NFC unifica cómo se escriben las letras acentuadas.
textos = [unicodedata.normalize("NFC", t) for t in (inc.titulo + ". " + inc.resumen.fillna(""))]
modelo = SentenceTransformer("sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2", device="cpu")
E = modelo.encode(textos, normalize_embeddings=True)   # una fila por texto
print(E.shape)
print("Primeros 4 números del primer texto:", E[0, :4].round(2))
# %% [md]
# ### 3. Reducir, agrupar y describir
#
# **Qué vamos a hacer.** Elegir una pieza para cada paso y dejar que BERTopic las encadene.
#
# - `reducir`: UMAP, de 384 a 5 dimensiones, mirando 15 vecinos.
# - `agrupar`: HDBSCAN, grupos de **6 textos o más**, método `leaf` (prefiere grupos más chicos).
# - `describir`: cuenta palabras de 3 letras o más, sin palabras vacías ni las de la búsqueda (que estarían en todos los temas).
#
# `random_state=42` es la **semilla**: fija el azar de UMAP para que salga lo mismo cada vez.
#
# **Qué deberías ver.** `19 temas · 204 documentos sin tema de 478`. Casi la mitad (43 %) queda **sin tema**: HDBSCAN prefiere dejar fuera lo que no forma un grupo claro. Con otra versión de las librerías el número puede cambiar un poco.
#
# **Prueba tú (después de la práctica):** cambia `min_cluster_size=6` por 10, o `n_neighbors=15` por 30. ¿Cuántos temas salen?
# %%
from umap import UMAP
from hdbscan import HDBSCAN
from bertopic import BERTopic
from sklearn.feature_extraction.text import CountVectorizer, ENGLISH_STOP_WORDS
reducir = UMAP(n_neighbors=15, n_components=5, min_dist=0.0, metric="cosine", random_state=42)
agrupar = HDBSCAN(min_cluster_size=6, metric="euclidean", cluster_selection_method="leaf", prediction_data=True)
vacias = list(ENGLISH_STOP_WORDS) + (
    "de la el en y los las del que un una por con para se su al es como más sus este esta entre sobre lo no son ha han fue ser "
    "climate change adaptation mexico méxico mexican cambio climático adaptación study results").split()
describir = CountVectorizer(stop_words=vacias, min_df=2, ngram_range=(1, 2), token_pattern=r"(?u)\b[a-záéíóúñ]{3,}\b")
# BERTopic encadena las tres piezas. language="multilingual" conserva los acentos.
bt = BERTopic(language="multilingual", umap_model=reducir, hdbscan_model=agrupar, vectorizer_model=describir)
tema, _ = bt.fit_transform(textos, E)   # un tema por texto; -1 = sin tema
tema = np.array(tema)
print(len(set(tema) - {-1}), "temas ·", (tema == -1).sum(), "documentos sin tema de", len(tema))
# %% [md]
# ### 4. La tabla de temas
#
# **Qué vamos a hacer.** Para cada tema: cuántos documentos tiene, sus 8 palabras principales y los 4 títulos más cercanos al centro del grupo. Es lo que lee la IA para ponerle nombre.
#
# Los nombres los puso Claude al preparar el curso (sección 5) y se traen de `temas_bertopic.csv`. La celda revisa que tus temas sean los mismos que los del curso; si no lo son, los nombres pueden no corresponder.
#
# **Qué deberías ver.** `Temas iguales a los del curso: 19 de 19` y la tabla. Los más grandes: pesca (45) y agua y riego (36).
# %%
filas = []
for k in sorted(set(tema) - {-1}):
    i = np.where(tema == k)[0]
    cerca = i[np.argsort(-(E[i] @ E[i].mean(0)))][:4]   # los 4 más parecidos al promedio del grupo
    filas.append({"tema": k, "documentos": len(i),
                  "terminos": ", ".join(w for w, _ in bt.get_topic(k)[:8]),
                  "titulos": " | ".join(inc.titulo[cerca])})
temas_bt = pd.DataFrame(filas)
# Los nombres de la IA, guardados al preparar el curso
curso = pd.read_csv(os.path.join(DATOS, "temas_bertopic.csv"))
iguales = (temas_bt.merge(curso, on="tema").pipe(lambda d: d.titulos_x == d.titulos_y)).sum()
print("Temas iguales a los del curso:", iguales, "de", len(curso))
temas_bt = temas_bt.merge(curso[["tema", "nombre_ia"]], on="tema", how="left")
pd.set_option("display.max_colwidth", 70); pd.set_option("display.width", 200)
print(temas_bt[["tema", "documentos", "nombre_ia", "terminos"]].to_string(index=False))
temas_bt.to_csv(os.path.join(SAL, "temas_bertopic.csv"), index=False)
# %% [md]
# ### 5. Leer títulos antes de creer un nombre
#
# **Por qué.** Un nombre corto se presta a contar una historia. Los títulos muestran de qué tratan de verdad.
#
# **Qué deberías ver.** Cada tema con su nombre y sus cuatro títulos.
#
# **Piensa:** elige dos temas. ¿El nombre de la IA los describe? ¿Qué nombre les pondrías tú?
# %%
for _, t in temas_bt.iterrows():
    print(f"\nTema {t.tema} · {t.nombre_ia} · {t.documentos} documentos")
    for titulo in t.titulos.split(" | "):
        print("  -", titulo[:90])
# %% [md]
# ### El prompt que puso los nombres
#
# Para cada tema se armó un texto con sus palabras principales y sus cuatro títulos, y se le dio a Claude con la instrucción de abajo.
#
# Se envía por API: necesita **tu clave** y **puede tener costo**. Hoy no hace falta: con `USAR_API = False` solo se ve el prompt del primer tema.
# %%
MODELO = "claude-haiku-5-5"
INSTRUCCION_TEMAS = "\n".join([
    "Ayudas en una revisión de literatura sobre adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México.",
    "Te doy las palabras principales y cuatro títulos representativos de un tema que formó un algoritmo.",
    "Propón un nombre corto en español, de 2 a 5 palabras, que diga de qué trata el tema.",
    "Si los títulos comparten idioma pero no asunto, dilo en el nombre.",
    "Responde solo con el nombre."])
def armar_tema(t):
    return INSTRUCCION_TEMAS + "\n\nPalabras: " + t.terminos + "\nTítulos:\n- " + t.titulos.replace(" | ", "\n- ")
print(armar_tema(temas_bt.iloc[0]))
# %%
# Déjalo en False si no quieres usar la API. Con True se envían a Anthropic las palabras y 4 títulos de cada tema, y puede tener costo.
USAR_API = False
if USAR_API:
    %pip install -q anthropic
    import anthropic, getpass
    cliente = anthropic.Anthropic(api_key=getpass.getpass("Clave API de Anthropic: "))
    temas_bt["tu_corrida"] = [cliente.messages.create(model=MODELO, max_tokens=50, messages=[{"role": "user", "content": armar_tema(t)}]).content[0].text.strip()
                              for _, t in temas_bt.iterrows()]
    print(temas_bt[["tema", "nombre_ia", "tu_corrida"]].to_string(index=False))
else:
    print("USAR_API es False: no se envió nada a la API.")
# %% [md]
# ### ¿Tema o idioma?
#
# **Por qué.** El modelo es multilingüe, pero los textos en español pueden juntarse solo por estar en español. Si el idioma no influyera, cada tema tendría una proporción de español parecida a la del conjunto.
#
# **Qué deberías ver.** Los 6 temas con más español, junto al conjunto (22 %). Arriba están los dos que la IA llamó "(textos en español)", con 82 % y 71 %: agrupan por **idioma**, no por asunto. "Milpa y semillas nativas" tiene 77 %.
# %%
docs = pd.DataFrame({"id": inc.id, "tema": tema, "idioma": inc.idioma})
pct = (docs[docs.tema != -1].groupby("tema").idioma.apply(lambda s: round(100 * (s == "es").mean()))
       .rename("pct_espanol").reset_index().merge(temas_bt[["tema", "nombre_ia"]], on="tema"))
print(pct.sort_values("pct_espanol", ascending=False).head(6).to_string(index=False))
print("En el conjunto de los 478:", round(100 * (docs.idioma == "es").mean()), "% en español")
# %% [md]
# ### 6. El mapa de temas
#
# **Qué vamos a hacer.** Otra reducción con UMAP, ahora a **2** dimensiones, solo para dibujar. Los documentos sin tema van en gris; los de cada tema, en su color, y el nombre de la IA alrededor, con una línea hasta el centro del grupo (las líneas no se cruzan). Se guarda `mapa_temas.png`.
#
# **Cómo leerlo.** Puntos cercanos tienen textos de significado parecido. Las distancias largas y la forma general no se interpretan: UMAP conserva sobre todo a los vecinos cercanos.
#
# **Piensa:** ¿qué temas quedan cerca entre sí? ¿Y cuáles quedan aislados, como el café?
# %%
xy = UMAP(n_neighbors=15, n_components=2, min_dist=0.1, metric="cosine", random_state=42).fit_transform(E)
docs["x"], docs["y"] = xy[:, 0], xy[:, 1]
sin = docs.tema == -1
centro = docs[~sin].groupby("tema")[["x", "y"]].median().reset_index().merge(temas_bt[["tema", "nombre_ia"]], on="tema")
# Las etiquetas van en un óvalo por fuera de la nube, repartidas a distancias iguales.
cx, cy = (docs.x.min() + docs.x.max()) / 2, (docs.y.min() + docs.y.max()) / 2
radio = 1.1 * np.sqrt((docs.x - cx) ** 2 + (docs.y - cy) ** 2).max()
rx, ry = 1.3 * radio, radio
n = len(centro); a = 2 * np.pi * np.arange(n) / n
lugar = np.argsort(np.argsort(np.arctan2(centro.y - cy, centro.x - cx)))   # primer reparto: por ángulo
# Se intercambian lugares mientras eso acorte las líneas. Al final, ninguna línea cruza a otra.
largo = lambda i, k: np.hypot(centro.x[i] - cx - rx * np.cos(a[k]), centro.y[i] - cy - ry * np.sin(a[k]))
cambio = True
while cambio:
    cambio = False
    for i in range(n - 1):
        for j in range(i + 1, n):
            if largo(i, lugar[j]) + largo(j, lugar[i]) < largo(i, lugar[i]) + largo(j, lugar[j]) - 1e-9:
                lugar[i], lugar[j] = lugar[j], lugar[i]; cambio = True
centro["a"] = a[lugar]
centro["ex"], centro["ey"] = cx + rx * np.cos(centro.a), cy + ry * np.sin(centro.a)
# Un color por tema (tonos repartidos; vecinos en el óvalo con tonos distintos).
tono = ((lugar * 7) % n) / n
color = {t: mcolors.hsv_to_rgb((h, 0.65, 0.75)) for t, h in zip(centro.tema, tono)}
color_txt = {t: mcolors.hsv_to_rgb((h, 0.75, 0.45)) for t, h in zip(centro.tema, tono)}
fig, ax = plt.subplots(figsize=(12, 9))
ax.scatter(docs.x[sin], docs.y[sin], s=6, color="0.65")
col = [color[t] for t in docs.tema[~sin]]
for s in (260, 110):   # brillo suave
    ax.scatter(docs.x[~sin], docs.y[~sin], s=s, color=col, alpha=0.06, linewidths=0)
ax.scatter(docs.x[~sin], docs.y[~sin], s=8, color=col)
for _, c in centro.iterrows():
    ax.plot([c.ex, c.x], [c.ey, c.y], color="0.3", lw=0.7)
    ha = "left" if np.cos(c.a) > 0.3 else "right" if np.cos(c.a) < -0.3 else "center"
    va = "bottom" if np.sin(c.a) > 0.3 else "top" if np.sin(c.a) < -0.3 else "center"
    ax.text(c.ex, c.ey, textwrap.fill(c.nombre_ia, 18), color=color_txt[c.tema], fontsize=10, ha=ha, va=va)
ax.set_xlim(cx - 1.75 * radio, cx + 1.75 * radio); ax.set_ylim(cy - 1.22 * radio, cy + 1.22 * radio)
ax.set_aspect("equal"); ax.set_xticks([]); ax.set_yticks([])
fig.savefig(os.path.join(SAL, "mapa_temas.png"), dpi=200, bbox_inches="tight")
plt.show()
# %% [md]
# ### De los temas al mapa
#
# Mira los nombres de la parte A: pesca, agua y riego, maíz, café, milpa y semillas, políticas, percepción. Unos son **sistemas productivos** y otros son **tipos de respuesta**. La parte B los cruza para contar cuántos estudios hay en cada combinación.
# %% [md]
# ## Parte B · Mapa de evidencia
#
# Un **mapa de evidencia** es una tabla que cruza dos aspectos de la pregunta y cuenta cuántos estudios hay en cada cruce. Aquí se cruzan el **sistema productivo** (maíz, café, ganadería, pesca, riego o agua) y el tipo de **respuesta** (conocimiento local, variedades, tecnología, política, migración).
#
# Se hace con dos codificaciones: **Mapa A**, contando palabras (rápido y burdo), y **Mapa B**, con la ficha de extracción de la práctica 3b (la llenó Claude con título y resumen, **sin validación humana**).
#
# ### Mapa A: sistema productivo × respuesta, contando palabras
#
# Cada categoría se define con una **expresión regular**, un patrón para buscar texto:
#
# - `|` significa "o": `coffee|caf[eé]` encuentra "coffee", "cafe" o "café".
# - `[eé]` significa "una de estas letras".
#
# Un documento puede contar en varias celdas; que un resumen mencione dos cosas no prueba que se hayan estudiado juntas.
#
# **Qué deberías ver.** Una tabla de 5 × 5, el mapa de calor y `mapa_evidencia.csv`. La celda más alta es riego / agua × manejo y tecnología (67); la más vacía, ganadería × conocimiento local (3).
#
# **Prueba tú:** agrega un sinónimo a una categoría, separado por `|`. Por ejemplo, `|aquacultur` en pesca.
# %%
sistemas = {"maíz / milpa": r"ma[ií]ze?\b|\bcorn\b|milpa", "café": r"coffee|caf[eé]|cafetal", "ganadería": r"livestock|cattle|dairy|ganader",
            "pesca": r"fisher|pesca|pesquer", "riego / agua": r"irrigat|riego|water|agua"}
respuestas = {"conocimiento local": r"local knowledge|traditional|indigenous|conocimiento|ind[ií]gena", "variedades / diversidad": r"variet|landrace|divers|\bnativ|criollo",
              "manejo y tecnología": r"technolog|tecnolog|management|manejo", "política y gobernanza": r"polic|pol[ií]tica|governance|gobernanza|institu",
              "migración / medios de vida": r"migra|livelihood|medios de vida|income|ingreso"}
texto = (inc.titulo + " " + inc.resumen.fillna("")).str.lower()
mapa_a = pd.DataFrame({r: {s: (texto.str.contains(ps) & texto.str.contains(pr)).sum() for s, ps in sistemas.items()} for r, pr in respuestas.items()})
print(mapa_a)
# dibujar() pinta una tabla como mapa de calor y escribe el número de cada celda.
def dibujar(m, titulo):
    fig, ax = plt.subplots(figsize=(1.3 * m.shape[1] + 3, 0.6 * m.shape[0] + 2))
    ax.imshow(m.values, cmap="Blues")
    ax.set_xticks(range(m.shape[1]), m.columns, rotation=45, ha="right"); ax.set_yticks(range(m.shape[0]), m.index)
    for (i, j), v in np.ndenumerate(m.values):
        ax.text(j, i, v, ha="center", va="center", color="white" if v > m.values.max() / 2 else "black")
    ax.set_title(titulo); plt.show()
dibujar(mapa_a, "Mapa A: registros por celda (palabras)")
mapa_a.to_csv(os.path.join(SAL, "mapa_evidencia.csv"))
# %% [md]
# ### Mapa B: sistema productivo × respuesta, con la ficha de extracción
#
# **Qué vamos a hacer.** Abrir la ficha que llenó el modelo para los 478 incluidos y cruzar las mismas dos dimensiones, ahora con categorías leídas y no con palabras. Cada estudio tiene uno o más sistemas y una o más respuestas, separados por `; `.
#
# Hay una respuesta nueva: **vulnerabilidad/percepción (sin respuesta concreta)**: estudios que describen el riesgo, pero no una medida de adaptación. El mapa A no la podía ver.
#
# **Qué deberías ver.** Una tabla de 8 sistemas × 7 respuestas y `mapa_ficha.csv`. La celda más llena es agricultura en general × vulnerabilidad/percepción (54). Entre las respuestas concretas destacan maíz × variedades/diversidad (43) y agricultura en general × política (40).
#
# **Piensa:** compara con el mapa A. ¿Cuál de los dos mapas te creerías más, y por qué?
# %%
ficha = pd.read_csv(os.path.join(DATOS, "extraccion_modelo.csv"))
# Un renglón por combinación sistema × respuesta de cada estudio
pares = (ficha.assign(sistema=ficha.sistema.str.split("; "), respuesta=ficha.respuesta.str.split("; "))
         .explode("sistema").explode("respuesta"))
mapa_b = pd.crosstab(pares.sistema, pares.respuesta)
print(mapa_b)
dibujar(mapa_b, "Mapa B: estudios por celda (ficha)")
mapa_b.to_csv(os.path.join(SAL, "mapa_ficha.csv"))
# %% [md]
# ### Lo demás que trae la ficha
#
# **Qué deberías ver.** Las 10 regiones más frecuentes, el tipo de estudio y la escala. Al preparar el curso: 161 estudios sin región indicada, 110 de alcance nacional y, entre los estados, Chiapas al frente (41).
#
# **Piensa:** ¿qué estados casi no aparecen? ¿Es porque no hay estudios o porque los resúmenes no dicen dónde se hizo el trabajo?
# %%
# contar() separa los valores múltiples ("Chiapas; Oaxaca") y cuenta cada uno.
contar = lambda x: x.str.split(";").explode().str.strip().value_counts()
print(contar(ficha.region).head(10), "\n")
print(contar(ficha.tipo_estudio), "\n")
print(contar(ficha.escala))
# %% [md]
# ## Tu entregable
#
# **Parte A, temas**
#
# 1. Tres temas con **tu** nombre, puesto después de leer sus títulos, junto al nombre de la IA.
# 2. Qué temas agrupan por idioma y no por asunto, y cuántos documentos quedaron sin tema.
# 3. Qué ajuste de la sección 3 cambiarías y por qué.
#
# **Parte B, mapa.** Elige una celda casi vacía. Antes de llamarla "vacío de investigación", pregunta: ¿la búsqueda la cubre? ¿La base la indexa? ¿La codificación la ve? ¿O de verdad nadie la ha estudiado?
#
# **Mi frase sobre el mapa.** Un ejemplo prudente: "Entre 478 registros incluidos por un modelo, sin revisión humana, pocos tratan ganadería con conocimiento local; falta revisar la búsqueda y la codificación".
# %% [md]
# ## En resumen
#
# 1. BERTopic agrupa por significado en cuatro pasos (representar, reducir, agrupar, describir); cada ajuste es una decisión.
# 2. La IA solo propone nombres, que se aceptan después de leer los títulos.
# 3. El idioma todavía influye en los temas, y casi la mitad de los documentos queda sin tema.
# 4. El mapa de evidencia cuenta estudios por cruce de categorías. No dice si las medidas funcionan. Una celda vacía es una pregunta, no una conclusión.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `ModuleNotFoundError: bertopic` | Ejecuta la celda de instalación; si Colab pidió reiniciar, reinicia y sigue desde la celda de datos. |
# | `NameError` (`inc`, `E`, `tema`…) | Ejecuta en orden desde arriba. |
# | `Temas iguales a los del curso` menor a 19 | Otra versión de las librerías. Sigue: los nombres pueden no corresponder a tus temas. |
# | Una categoría cuenta casi todo | Revisa que no haya un `\|\|` ni un `\|` suelto en el patrón. |
