# %% [md]
# # 4. Bibliometría: describir y relacionar
#
# **Para qué sirve.** La **bibliometría** estudia las publicaciones con números: cuántas hay, dónde salen, qué se cita y qué temas aparecen juntos. Te ayuda a conocer la forma de un campo. No te dice qué medidas de adaptación funcionan: para eso hay que leer los estudios.
#
# Primero lo sencillo: contar. Después, relacionar. Todo describe **lo que se publicó y quedó indexado** (incluido en la base), no la realidad.
#
# **Dónde estás en la revisión:** búsqueda → depuración → cribado → **mapa del campo** → síntesis.
#
# **Qué necesitas.** Internet para bajar los datos.
#
# **Qué tendrás al final.** Unas cifras descriptivas, una red de palabras clave y una lista de las obras más citadas.
#
# **Cómo ejecutar en Colab.** Botón de reproducir, o **Shift+Enter**, **en orden de arriba abajo**.
# %% [md]
# ## Paso 0. Datos e inclusión provisional
#
# **Qué vamos a hacer.** Leer el corpus depurado y una lista ya calculada, `ranking_demo.csv`, que da a cada registro una probabilidad de incluir (de 0 a 1). Se consideran incluidos los que llegan al `UMBRAL` de 0.5.
#
# **Por qué.** Nadie ha cribado a mano todo el corpus. Esto permite practicar.
#
# **Advertencia.** La inclusión es **provisional**. La lista se deriva de las etiquetas de un modelo de lenguaje, **sin validación humana**, más un clasificador. No la uses como resultado.
#
# **Qué deberías ver.** `256 registros incluidos de forma PROVISIONAL`.
#
# **Prueba tú.** Cambia `UMBRAL` a 0.7 o a 0.3 y mira cuántos quedan. Regresa a 0.5 para comparar con el texto.
# %%
# Herramientas para contar, hacer redes (networkx) y gráficas.
import warnings; warnings.filterwarnings("ignore", category=RuntimeWarning)
import os, re, json, itertools, collections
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
# UMBRAL: probabilidad mínima (0 a 1) para considerar incluido un registro, según ranking_demo.csv
# (una lista ya calculada). Súbelo para ser más estricto; bájalo para incluir más.
UMBRAL = 0.5
inc = corpus[corpus.id.isin(rank[rank.prob >= UMBRAL].id)].copy()
print(len(inc), "registros incluidos de forma PROVISIONAL (modelo + clasificador; falta revisión humana)")
# %% [md]
# ## Primero, describir
#
# Aquí se usa el corpus depurado **completo** (754 registros, sin cribar).
#
# **Qué vamos a hacer.** Contar registros, años, tipos de documento e idiomas.
#
# **Qué deberías ver.** 754 registros, de 1981 a 2026. Predominan los artículos (488) y el inglés (623); hay 128 en español y 2 en portugués.
# %%
# Total de registros, rango de años, tipos de documento e idiomas más comunes.
print(len(corpus), "registros ·", corpus.anio.min(), "a", corpus.anio.max())
print(corpus.tipo.value_counts().head(5).to_string())
print(corpus.idioma.value_counts().head(3).to_string())
# %% [md]
# ## ¿Dónde se publica?
#
# La columna `fuente` mezcla revistas, repositorios (archivos en línea, como los de universidades) y editoriales. Revísala antes de hablar de «las principales revistas».
#
# **Qué vamos a hacer.** Contar registros por fuente y graficar las 8 primeras.
#
# **Qué deberías ver.** 43 registros sin fuente, 437 fuentes distintas y 322 con un solo registro. Después, una gráfica de barras horizontales.
#
# **Para pensar.** Si la mayoría de las fuentes aporta un solo registro, ¿bastaría con buscar en unas cuantas revistas?
# %%
# Cuenta registros por fuente y grafica las 8 principales (puedes cambiar el 8).
fuentes = corpus.fuente[corpus.fuente != ""].value_counts()
print("Sin fuente:", int((corpus.fuente == "").sum()), "· fuentes distintas:", len(fuentes), "· con un solo registro:", int((fuentes == 1).sum()))
ax = fuentes.head(8)[::-1].rename(lambda s: s[:45]).plot.barh(figsize=(9, 4)); ax.set_xlabel("registros"); ax.set_ylabel(""); plt.tight_layout(); plt.show()
# %% [md]
# ## ¿Qué se cita más?
#
# Una **cita** es cuando un trabajo menciona a otro en su lista de referencias.
#
# **Qué deberías ver.** Los 8 registros más citados. El primero tiene 1388 citas y trata de fósforo y eutrofización: **no responde la pregunta**. El corpus no está cribado.
#
# El número de citas depende de la edad del documento, del campo y de la base. **No mide calidad.**
#
# **Para pensar.** Lee los títulos. En la lista aparece, por ejemplo, uno sobre efectos de las inundaciones en la salud mundial. ¿Cumple los criterios del caso? Este corpus no está cribado: trae ruido.
# %%
# Los 8 registros con más citas.
display(corpus.sort_values("citas", ascending=False)[["titulo", "anio", "citas"]].head(8))
# %% [md]
# ## ¿Cuántas personas publican una sola vez?
#
# **Qué vamos a hacer.** Contar en cuántos registros aparece cada nombre.
#
# **Qué deberías ver.** 2343 nombres aparecen en un solo registro; 192 en dos; muy pocos en más. Los máximos son 10 y 14 registros, con un nombre cada uno.
#
# **Cuidado.** Se cuentan **nombres**, no personas. Dos personas con el mismo nombre se suman; una persona que firma de dos formas se separa.
# %%
# Cuenta en cuántos registros aparece cada nombre y luego cuántos nombres tienen 1, 2, 3... registros.
nombres = collections.Counter(a.strip() for s in corpus.autores for a in set(s.split(";")) if a.strip())
prod = collections.Counter(nombres.values())
for k in sorted(prod): print(f"{k} registro(s): {prod[k]} nombres")
# %% [md]
# ## Coocurrencia de palabras clave
#
# Dos palabras clave **coocurren** cuando aparecen en el mismo registro. Con eso se arma una **red**: cada palabra es un **nodo** (punto) y cada coocurrencia es un **enlace** (línea).
#
# Ejemplo inventado:
#
# | Registro | Palabras clave |
# |---|---|
# | 1 | drought, maize |
# | 2 | drought, maize, migration |
# | 3 | drought, coffee |
#
# El enlace `drought`–`maize` pesa 2, porque coinciden en dos registros. `drought`–`coffee` pesa 1.
#
# Una **comunidad** es un grupo de nodos más conectados entre sí que con el resto. El código la busca con el método Louvain.
#
# **Qué vamos a hacer.** Usar las palabras clave que trae OpenAlex para los 256 registros incluidos de forma provisional. Se quitan algunas muy genéricas. Entran las palabras presentes en 4 registros o más, y los enlaces que se repiten al menos 2 veces.
#
# **Qué deberías ver.** Un dibujo donde el tamaño es la frecuencia y el color es la comunidad. `climate change adaptation` es el nodo más grande. Debajo, 4 grupos con sus palabras principales. También se guarda `salidas/red_palabras.png`.
#
# La posición de los puntos solo sirve para que se vea bien. No leas las distancias como medidas.
#
# Las palabras clave están en inglés y no son perfectas. La lista de genéricas incluye `adaptation (eye)`, que se refiere al ojo y no al clima: una etiqueta puede estar mal puesta.
# %%
# Coocurrencia: dos palabras clave aparecen en el mismo registro. Se quitan las muy genéricas
# (puedes editar la lista). Cada palabra es un nodo (punto) y cada coocurrencia un enlace (línea).
GENERICAS = {"climate change", "geography", "political science", "environmental science", "business", "biology", "adaptation (eye)", "adaptation"}
listas = [sorted({k.strip().lower() for k in s.split(";") if k.strip()} - GENERICAS) for s in inc.palabras_clave]
frec = collections.Counter(k for l in listas for k in l)
# Solo entran palabras presentes en 4 o más registros, y enlaces que se repiten al menos 2 veces.
# Puedes cambiar el 4 y el 2.
G = nx.Graph()
for l in listas:
    for a, b in itertools.combinations([k for k in l if frec[k] >= 4], 2):
        G.add_edge(a, b, weight=G.get_edge_data(a, b, {"weight": 0})["weight"] + 1)
G.remove_edges_from([(a, b) for a, b, w in G.edges(data="weight") if w < 2]); G.remove_nodes_from(list(nx.isolates(G)))
# Detecta comunidades: grupos de palabras más conectadas entre sí que con el resto (método Louvain).
# seed es la semilla del azar; al cambiarla pueden cambiar los grupos.
com = nx.community.louvain_communities(G, weight="weight", seed=1)
color = {n: i for i, c in enumerate(com) for n in c}
# Dibuja y guarda la red: tamaño = frecuencia, color = comunidad. Luego lista las palabras
# principales de cada grupo.
pos = nx.spring_layout(G, seed=3, k=.9)
plt.figure(figsize=(12, 8))
nx.draw_networkx_edges(G, pos, alpha=.2)
nx.draw_networkx_nodes(G, pos, node_size=[frec[n] * 18 for n in G], node_color=[color[n] for n in G], cmap="tab10")
nx.draw_networkx_labels(G, pos, font_size=8); plt.axis("off"); plt.savefig(f"{SAL}/red_palabras.png", dpi=150, bbox_inches="tight"); plt.show()
for i, c in enumerate(com): print(i, ", ".join(sorted(c, key=frec.get, reverse=True)[:6]))
# %% [md]
# ## La misma red en VOSviewer
#
# **Mapa del curso ya preparado:** [abrir la red de palabras](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/palabras.json). No requiere instalar nada.
#
# **Qué vamos a hacer.** Guardar tu red en un archivo que VOSviewer Online puede abrir.
#
# **Cómo abrir tu archivo.** En Colab, abre el panel de archivos (icono de carpeta), descarga el `.json` de la carpeta `salidas`, entra a [app.vosviewer.com](https://app.vosviewer.com), usa el botón **Open** y elige tu archivo.
#
# Ahí puedes acercar, buscar un nombre y ver los vecinos de cada punto. Las posiciones y los grupos son los que calculó este cuaderno, no los que calcularía VOSviewer.
# %%
# a_vosviewer guarda la red en el formato de VOSviewer Online (un archivo .json).
# Nodos: nombre, posición, grupo (color) y peso (tamaño). Enlaces: par de nodos y fuerza.
def a_vosviewer(G, pos, nombres, com, peso, nombre_peso, archivo):
    grupo = {n: i + 1 for i, c in enumerate(com) for n in c}
    num = {n: i + 1 for i, n in enumerate(G)}
    items = [{"id": num[n], "label": str(nombres[n]), "x": round(float(pos[n][0]), 4), "y": round(float(pos[n][1]), 4),
              "cluster": grupo[n], "weights": {nombre_peso: float(peso[n]), "Enlaces": float(G.degree(n))}} for n in G]
    enlaces = [{"source_id": num[a], "target_id": num[b], "strength": round(float(w), 4)} for a, b, w in G.edges(data="weight")]
    with open(f"{SAL}/{archivo}.json", "w", encoding="utf-8") as f:
        json.dump({"network": {"items": items, "links": enlaces}}, f, ensure_ascii=False)
    print("Guardado para VOSviewer:", f"{SAL}/{archivo}.json")
a_vosviewer(G, pos, {n: n for n in G}, com, frec, "Registros", "vos_palabras")
# %% [md]
# **Prueba de estabilidad.** Un resultado es **estable** si no cambia mucho cuando cambias decisiones menores. Prueba, una a la vez:
#
# 1. En `louvain_communities`, cambia `seed=1` por otro número. La **semilla** fija el azar del algoritmo.
# 2. Cambia el mínimo de frecuencia (`>= 4`).
# 3. Cambia `UMBRAL` en el paso 0 y ejecuta de nuevo desde ahí.
#
# ¿Qué grupos sobreviven? Regresa a los valores originales al terminar.
# %% [md]
# ## Co-citación: la base intelectual (Small, 1973)
#
# Dos obras están **co-citadas** cuando un mismo trabajo las cita a las dos. Ejemplo inventado: si el estudio 1 cita X e Y, y el estudio 2 también, X e Y se co-citan 2 veces. Las obras que muchos citan forman la base sobre la que se apoya el campo.
#
# **Qué vamos a hacer.** Aquí damos solo el primer paso: contar qué obras cita más el conjunto incluido. Las parejas se analizan en el cuaderno 5.
#
# **Qué deberías ver.** Una tabla con 10 obras identificadas por un código de OpenAlex y un enlace. La más citada aparece en 18 registros. Además, 47 de los 256 registros no traen lista de referencias, así que no participan.
#
# **Prueba tú.** Abre uno o dos enlaces. ¿De qué tratan las obras? ¿Son sobre México?
# %%
# Cuenta las obras más citadas por los registros incluidos. Co-citación es cuando dos obras se citan
# juntas; aquí solo se cuentan las obras (las parejas se analizan en el cuaderno 5).
refs = collections.Counter(r for s in inc.referencias for r in s.split(";") if r)
top = pd.DataFrame(refs.most_common(10), columns=["id_openalex", "veces_citado_en_el_corpus"])
top["enlace"] = "https://openalex.org/" + top.id_openalex
display(top)
print("Registros sin lista de referencias:", (inc.referencias == "").sum(), "de", len(inc))
# %% [md]
# ## Entregable
#
# Anota tres cifras descriptivas, cada una con su advertencia. Por ejemplo: «43 registros no tienen fuente, así que el conteo por fuente está incompleto». Después, ponle nombre a cada comunidad.
# %% [md]
# **Qué vamos a hacer.** Escribir tus nombres para las comunidades.
#
# **Cómo.** Dentro de la celda, entre la línea que crea `NOMBRES` y la línea `for`, añade líneas como `NOMBRES[0] = "agua y riego"` (es solo un ejemplo de formato). La numeración empieza en 0.
#
# **Qué deberías ver.** Cada nombre junto a sus palabras. Si no cambias nada, dirá `(ponle nombre)`.
#
# El nombre es una interpretación tuya. Antes de ponerlo, lee algunos títulos.
# %%
# Pon un nombre a cada comunidad, por ejemplo añadiendo debajo: NOMBRES[0] = "agua y riego"
NOMBRES = {i: "(ponle nombre)" for i in range(len(com))}
for i, c in enumerate(com): print(NOMBRES[i], "->", ", ".join(sorted(c, key=frec.get, reverse=True)[:4]))
# %% [md]
# ## En resumen
#
# 1. Contar describe lo que está indexado y lo que devolvió tu búsqueda, no lo que ocurre en el campo.
# 2. Las citas no miden calidad.
# 3. Las redes y sus comunidades cambian con los umbrales y la semilla: prueba antes de interpretar.
# 4. La inclusión usada aquí es provisional y no está validada por personas.
#
# **Errores comunes y cómo resolverlos**
#
# - `NameError`: ejecuta desde el paso 0, en orden.
# - La red sale vacía o con muy pocos puntos: los umbrales son muy altos. Baja el mínimo de frecuencia o `UMBRAL`.
# - Un nombre que escribiste no aparece: usaste un número de comunidad que no existe. Recuerda que empiezan en 0.
# - Los grupos no coinciden con el texto: revisa si cambiaste `UMBRAL`, la semilla o los mínimos.
