# %% [md]
# # 5. Redes bibliométricas
# **Presentación:** bloque 4, láminas 86–93.
# 
# Tres preguntas distintas, tres redes distintas: ¿quién publica con quién? ¿qué documentos comparten base? ¿qué obras se citan juntas?
#
# Se usa el corpus depurado **completo (sin cribar)**: describe lo que devolvió la búsqueda, incluido su ruido.
# %%
# Herramientas para tablas, redes y gráficas. En una red, los nodos son puntos y los enlaces, líneas.
import os, itertools, collections
import numpy as np, pandas as pd, networkx as nx, matplotlib.pyplot as plt
from sklearn.metrics import adjusted_rand_score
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
SAL = os.path.join(os.path.dirname(DATOS), "salidas"); os.makedirs(SAL, exist_ok=True)
# titulos tiene autor, año y título de las obras más citadas, para ponerles nombre.
# refs guarda, para cada registro, el conjunto de obras que cita.
corpus = pd.read_csv(f"{DATOS}/corpus_limpio.csv").fillna("")
titulos = pd.read_csv(f"{DATOS}/referencias_cocitadas.csv").fillna("")
def lista(s): return sorted({x.strip() for x in str(s).split(";") if x.strip()})
refs = {i: set(lista(r)) for i, r in zip(corpus.id, corpus.referencias)}
print(len(corpus), "registros ·", sum(bool(r) for r in refs.values()), "con lista de referencias")
# %% [md]
# ## Herramientas comunes: comunidades, modularidad y estabilidad
# %%
# comunidades agrupa nodos muy conectados entre sí (método Louvain), de mayor a menor.
def comunidades(G, semilla=1):
    return sorted(nx.community.louvain_communities(G, weight="weight", seed=semilla), key=lambda c: (-len(c), min(c)))
# resumir describe una red. Densidad: proporción de enlaces posibles que existen. Componente mayor:
# el bloque conectado más grande. Modularidad: qué tan separados están los grupos (más alto, más).
# ARI: parecido entre dos agrupaciones (1 = iguales); se prueban otras 20 semillas.
def resumir(G, nombre):
    com = comunidades(G)
    nodos = list(G)
    def etiquetas(c): m = {n: k for k, g in enumerate(c) for n in g}; return [m[n] for n in nodos]
    ari = [adjusted_rand_score(etiquetas(com), etiquetas(comunidades(G, s))) for s in range(2, 22)]
    comp = max(nx.connected_components(G), key=len)
    r = dict(red=nombre, nodos=G.number_of_nodes(), enlaces=G.number_of_edges(), componente_mayor=len(comp),
             densidad=round(nx.density(G), 4), comunidades=len(com), modularidad=round(float(nx.community.modularity(G, com, weight="weight")), 2),
             ari_mediano=round(float(np.median(ari)), 2), ari_minimo=round(float(min(ari)), 2))
    print(r); return com, r
# dibujar grafica la red y la guarda como imagen (.png) y como archivo .graphml.
# Solo rotula los nodos más grandes (n_etiquetas).
def dibujar(G, com, etiquetas, archivo, tam, n_etiquetas=25):
    color = {n: i for i, c in enumerate(com) for n in c}
    pos = nx.spring_layout(G, seed=3, k=2.2 / np.sqrt(len(G)), iterations=200, weight="weight")
    plt.figure(figsize=(12, 8))
    nx.draw_networkx_edges(G, pos, alpha=.18)
    nx.draw_networkx_nodes(G, pos, node_size=[tam[n] for n in G], node_color=[color[n] % 10 for n in G], cmap="tab10", vmin=0, vmax=9)
    top = sorted(G, key=lambda n: -tam[n])[:n_etiquetas]
    nx.draw_networkx_labels(G, pos, {n: etiquetas[n] for n in top}, font_size=8)
    plt.axis("off"); plt.tight_layout(); plt.savefig(f"{SAL}/{archivo}.png", dpi=150); plt.show()
    H = G.copy(); nx.set_node_attributes(H, {n: etiquetas[n] for n in H}, "etiqueta"); nx.set_node_attributes(H, color, "comunidad")
    nx.write_graphml(H, f"{SAL}/{archivo}.graphml")   # se abre en Gephi
resultados = []
# %% [md]
# ## Red 1 · Coautoría
# Nodo = nombre de autoría con al menos 2 registros; enlace = firman juntos.
# **Cuidado:** se une por nombre. Homónimos se funden y variantes del mismo nombre se separan. No es una medida de calidad de nadie.
# %%
# Une a dos nombres cada vez que firman un mismo registro. El peso del enlace es cuántas veces.
# Solo aparecen nombres con 2+ registros que además comparten firma con otro de ellos.
# Puedes cambiar el 2.
autorias = [lista(a) for a in corpus.autores]
n_doc = collections.Counter(a for l in autorias for a in l)
frecuentes = {a for a, k in n_doc.items() if k >= 2}
A = nx.Graph()
for l in autorias:
    for a, b in itertools.combinations([x for x in l if x in frecuentes], 2):
        A.add_edge(a, b, weight=A.get_edge_data(a, b, {"weight": 0})["weight"] + 1)
com_a, r = resumir(A, "coautoría"); resultados.append(r)
print("Nombres distintos:", len(n_doc), "· con 2 o más registros:", len(frecuentes))
print("Tamaños de los 8 grupos mayores:", [len(c) for c in com_a[:8]])
dibujar(A, com_a, {n: n for n in A}, "red_coautoria", {n: n_doc[n] * 40 for n in A}, 20)
# %% [md]
# ## Red 2 · Acoplamiento bibliográfico (Kessler, 1963)
# Nodo = documento del corpus; enlace = comparten referencias. Se normaliza con el coseno de Salton, compartidas / √(na·nb), para que las listas largas no dominen.
# %%
# MIN_REFS: referencias mínimas para entrar. MIN_COMPARTIDAS: referencias en común para unir dos
# documentos. Puedes cambiarlos; si son muy altos la red queda vacía y habrá un error.
MIN_REFS, MIN_COMPARTIDAS = 5, 3
docs = [i for i, r in refs.items() if len(r) >= MIN_REFS]
B = nx.Graph()
for a, b in itertools.combinations(docs, 2):
    s = len(refs[a] & refs[b])
    if s >= MIN_COMPARTIDAS:
        B.add_edge(a, b, weight=s / np.sqrt(len(refs[a]) * len(refs[b])), compartidas=s)
print(len(docs), "documentos con al menos", MIN_REFS, "referencias;", len(docs) - len(B), "sin ningún enlace")
com_b, r = resumir(B, "acoplamiento"); resultados.append(r)
# Muestra, de los 6 grupos mayores, los 3 documentos más conectados. Léelos para nombrar cada grupo.
fila = corpus.set_index("id")
grado = dict(B.degree(weight="weight"))
for k, c in enumerate(com_b[:6]):
    print(f"\nGrupo {k} ({len(c)} documentos)")
    for n in sorted(c, key=lambda n: -grado[n])[:3]:
        print("   ", fila.titulo[n][:100], f"({fila.anio[n]})")
# En el dibujo cada documento se rotula con la última palabra del primer autor y el año.
dibujar(B, com_b, {n: f"{str(fila.autores[n]).split(';')[0].split()[-1] if fila.autores[n] else n} {fila.anio[n]}" for n in B}, "red_acoplamiento", {n: 20 + grado[n] * 25 for n in B}, 18)
# %% [md]
# ## Red 3 · Co-citación (Small, 1973)
# Nodo = obra **citada** al menos 5 veces; enlace = aparecen juntas en 3 o más listas de referencias.
# %%
# MIN_CITAS: veces que debe ser citada una obra. MIN_JUNTAS: listas en las que deben coincidir dos obras.
# El archivo de títulos se preparó para obras con 5+ citas: si bajas MIN_CITAS, algunas saldrán solo con su ID.
MIN_CITAS, MIN_JUNTAS = 5, 3
veces = collections.Counter(r for s in refs.values() for r in s)
citadas = {r for r, k in veces.items() if k >= MIN_CITAS}
juntas = collections.Counter()
for s in refs.values():
    juntas.update(itertools.combinations(sorted(s & citadas), 2))
K = nx.Graph()
for (a, b), k in sorted(juntas.items()):
    if k >= MIN_JUNTAS:
        K.add_edge(a, b, weight=k / np.sqrt(veces[a] * veces[b]), juntas=k)
print(len(citadas), "obras citadas al menos", MIN_CITAS, "veces")
com_k, r = resumir(K, "co-citación"); resultados.append(r)
# Muestra las 5 obras más citadas de cada grupo (veces citada, autor, año y título).
ficha = titulos.set_index("id")
def corto(n): return f"{ficha.autor[n].split()[-1]} {int(float(ficha.anio[n]))}" if n in ficha.index and ficha.autor[n] else n
for k, c in enumerate(com_k):
    print(f"\nGrupo {k} ({len(c)} obras)")
    for n in sorted(c, key=lambda n: -veces[n])[:5]:
        print(f"    {veces[n]:>3}  {corto(n):<22} {ficha.titulo.get(n, '')[:85]}")
dibujar(K, com_k, {n: corto(n) for n in K}, "red_cocitacion", {n: veces[n] * 45 for n in K}, 25)
# %% [md]
# ## Comparar y decidir
# %%
# Tabla comparativa de las tres redes; también se guarda en salidas.
tabla = pd.DataFrame(resultados); display(tabla); tabla.to_csv(f"{SAL}/redes_resumen.csv", index=False)
# %% [md]
# **ARI** compara la partición de la semilla 1 con otras 20 (1 = idénticas).
#
# ## Sensibilidad al umbral
# %%
# Reconstruye la red de co-citación con distintos mínimos (2, 3 y 4) para ver cuánto cambia.
# Puedes probar otros valores.
filas = []
for m in (2, 3, 4):
    G = nx.Graph()
    for (a, b), k in sorted(juntas.items()):
        if k >= m: G.add_edge(a, b, weight=k / np.sqrt(veces[a] * veces[b]))
    c = comunidades(G)
    filas.append((m, len(G), G.number_of_edges(), len(c), round(float(nx.community.modularity(G, c, weight="weight")), 2)))
umbrales = pd.DataFrame(filas, columns=["min_juntas", "nodos", "enlaces", "comunidades", "modularidad"]); display(umbrales)
umbrales.to_csv(f"{SAL}/redes_umbrales.csv", index=False)
# %% [md]
# ## Entregable
# Elige **una** red. Escribe: qué es un nodo, qué es un enlace, los umbrales, y nombra dos comunidades después de leer sus títulos.
