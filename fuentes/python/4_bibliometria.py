# %% [md]
# # 4. Bibliometría: describir y relacionar
# Primero lo sencillo: contar. Después, relacionar. Todo describe **lo que se publicó y quedó indexado**, no la realidad.
#
# **Presentación:** bloque 4, láminas 77–85. Ejercicio: lámina 109 (junto con el cuaderno 7).
# %%
# Herramientas para contar, hacer redes (networkx) y gráficas.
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
# UMBRAL: probabilidad mínima (0 a 1) para considerar incluido un registro, según ranking_demo.csv
# (una lista ya calculada). Súbelo para ser más estricto; bájalo para incluir más.
UMBRAL = 0.5
inc = corpus[corpus.id.isin(rank[rank.prob >= UMBRAL].id)].copy()
print(len(inc), "registros incluidos de forma PROVISIONAL (modelo + clasificador; falta revisión humana)")
# %% [md]
# ## Primero, describir (corpus depurado completo, sin cribar)
# %%
# Total de registros, rango de años, tipos de documento e idiomas más comunes.
print(len(corpus), "registros ·", corpus.anio.min(), "a", corpus.anio.max())
print(corpus.tipo.value_counts().head(5).to_string())
print(corpus.idioma.value_counts().head(3).to_string())
# %% [md]
# ## ¿Dónde se publica?
# La «fuente» mezcla revistas, repositorios y editoriales: revísala antes de hablar de revistas.
# %%
# Cuenta registros por fuente y grafica las 8 principales (puedes cambiar el 8).
fuentes = corpus.fuente[corpus.fuente != ""].value_counts()
print("Sin fuente:", int((corpus.fuente == "").sum()), "· fuentes distintas:", len(fuentes), "· con un solo registro:", int((fuentes == 1).sum()))
ax = fuentes.head(8)[::-1].rename(lambda s: s[:45]).plot.barh(figsize=(9, 4)); ax.set_xlabel("registros"); ax.set_ylabel(""); plt.tight_layout(); plt.show()
# %% [md]
# ## ¿Qué se cita más?
# El número de citas depende de la edad del documento, del campo y de la base. No mide calidad.
# %%
# Los 8 registros con más citas.
display(corpus.sort_values("citas", ascending=False)[["titulo", "anio", "citas"]].head(8))
# %% [md]
# ## ¿Cuántas personas publican una sola vez?
# %%
# Cuenta en cuántos registros aparece cada nombre y luego cuántos nombres tienen 1, 2, 3... registros.
nombres = collections.Counter(a.strip() for s in corpus.autores for a in set(s.split(";")) if a.strip())
prod = collections.Counter(nombres.values())
for k in sorted(prod): print(f"{k} registro(s): {prod[k]} nombres")
# %% [md]
# ## Coocurrencia de palabras clave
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
# **Prueba de estabilidad:** cambia `seed`, el mínimo de frecuencia y `UMBRAL`. ¿Qué grupos sobreviven?
# %% [md]
# ## Co-citación: la base intelectual (Small, 1973)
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
# Tres cifras descriptivas con su advertencia y un nombre para cada comunidad.
# %%
# Pon un nombre a cada comunidad, por ejemplo añadiendo debajo: NOMBRES[0] = "agua y riego"
NOMBRES = {i: "(ponle nombre)" for i in range(len(com))}
for i, c in enumerate(com): print(NOMBRES[i], "->", ", ".join(sorted(c, key=frec.get, reverse=True)[:4]))
