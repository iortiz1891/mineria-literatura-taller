# %% [md]
# # 5. Redes bibliométricas
#
# **Para qué sirve.** Una **red** representa relaciones: los **nodos** son puntos y los **enlaces** son líneas que los unen. Aquí haces tres preguntas distintas, y cada una tiene su red:
#
# | Pregunta | Red | Nodo | Enlace |
# |---|---|---|---|
# | ¿Quién publica con quién? | coautoría | un nombre de autoría | firman un mismo trabajo |
# | ¿Qué documentos comparten base? | acoplamiento bibliográfico | un documento del corpus | citan obras en común |
# | ¿Qué obras se citan juntas? | co-citación | una obra citada | aparecen en las mismas listas de referencias |
#
# **Dónde estás en la revisión:** es parte del **mapa del campo**. Este cuaderno es para después del taller.
#
# **Importante.** Se usa el corpus depurado **completo (sin cribar)**. Describe lo que devolvió la búsqueda, incluido su ruido (registros que no responden a la pregunta).
#
# **Verlas en VOSviewer, sin instalar nada.** Mapas del curso ya preparados: [coautoría](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/coautoria.json) · [acoplamiento](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/acoplamiento.json) · [co-citación](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/cocitacion.json). Este cuaderno guarda además tus propios archivos `.json`.
#
# **Cómo abrir tu archivo.** En Colab, abre el panel de archivos (icono de carpeta), descarga el `.json` de la carpeta `salidas`, entra a [app.vosviewer.com](https://app.vosviewer.com), usa el botón **Open** y elige tu archivo.
#
# Ahí puedes acercar, buscar un nombre y ver los vecinos de cada punto. Las posiciones y los grupos son los que calculó este cuaderno, no los que calcularía VOSviewer.
#
# **Qué necesitas.** Internet. Ayuda haber hecho el cuaderno 4.
#
# **Qué tendrás al final.** Tres dibujos, archivos `.graphml` y tablas comparativas en la carpeta `salidas`.
#
# **Cómo ejecutar en Colab.** Botón de reproducir, o **Shift+Enter**, **en orden de arriba abajo**.
# %% [md]
# ## Paso 0. Datos
#
# **Qué vamos a hacer.** Leer el corpus y una tabla con autor, año y título de obras muy citadas. Para cada registro guardamos el conjunto de obras que cita.
#
# **Qué deberías ver.** `754 registros · 552 con lista de referencias`. Los registros sin lista no pueden aparecer en las redes 2 y 3 como documentos que citan.
# %%
# Herramientas para tablas, redes y gráficas. En una red, los nodos son puntos y los enlaces, líneas.
import os, json, itertools, collections
import numpy as np, pandas as pd, networkx as nx, matplotlib.pyplot as plt
from sklearn.metrics import adjusted_rand_score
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
SAL = os.path.join(os.path.dirname(DATOS), "salidas"); os.makedirs(SAL, exist_ok=True)
# titulos tiene autor, año y título de las obras más citadas, para ponerles nombre.
# refs guarda, para cada registro, el conjunto de obras que cita.
corpus = pd.read_csv(f"{DATOS}/corpus_limpio.csv").fillna("")
titulos = pd.read_csv(f"{DATOS}/referencias_cocitadas.csv").fillna("")
def lista(s): return sorted({x.strip() for x in str(s).split(";") if x.strip()})
refs = {i: set(lista(r)) for i, r in zip(corpus.id, corpus.referencias)}
print(len(corpus), "registros ·", sum(bool(r) for r in refs.values()), "con lista de referencias")
# %% [md]
# ## Herramientas comunes
#
# Antes de dibujar definimos tres funciones: agrupar, resumir y dibujar. Esta celda **no muestra nada**; solo las deja listas.
#
# Los términos que verás en los resúmenes:
#
# - **Comunidad:** grupo de nodos más conectados entre sí que con el resto. Se busca con el método Louvain.
# - **Densidad:** de todos los enlaces posibles, qué proporción existe. Con 4 nodos hay 6 enlaces posibles; si existen 3, la densidad es 0.5.
# - **Componente mayor:** el pedazo conectado más grande de la red.
# - **Modularidad:** qué tan separados están los grupos. Más alta, más separados.
# - **Semilla:** número que fija el azar para poder repetir un resultado.
# - **ARI** (índice de Rand ajustado): parecido entre dos formas de agrupar. 1 significa idénticas; cerca de 0, parecido como al azar. Aquí compara la semilla 1 con otras 20.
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
    a_vosviewer(G, pos, etiquetas, com, {n: tam[n] for n in G}, "Tamaño", archivo.replace("red_", "vos_"))
resultados = []
# %% [md]
# ## Red 1 · Coautoría
#
# Nodo = nombre de autoría con al menos 2 registros. Enlace = firman juntos. Ejemplo inventado: si Ana y Luis firman 3 artículos, hay un enlace de peso 3 entre ellos.
#
# **Cuidado:** se une **por nombre**. Homónimos (personas distintas con el mismo nombre) se funden, y variantes del mismo nombre se separan. No es una medida de calidad de nadie.
#
# **Qué deberías ver.**
#
# - Una línea con el resumen: 248 nodos, 650 enlaces, 41 comunidades, modularidad 0.88.
# - De 2625 nombres, 281 tienen 2 o más registros. En la red solo entran los que comparten firma con otro de esos 281.
# - El grupo mayor tiene 46 nombres.
# - Un dibujo con muchos grupos pequeños. Hay 10 colores, así que se repiten.
#
# **Para pensar.** La modularidad es muy alta. ¿Es porque hay escuelas de pensamiento, o porque la red está rota en pedazos pequeños?
#
# **Prueba tú.** Cambia `k >= 2` por `k >= 3`. ¿Cuántos nombres quedan? Regresa a 2.
#
# Cada vez que repites la celda de una red, se añade otra fila a la tabla comparativa del final. Después de hacer pruebas, vuelve a ejecutar desde «Herramientas comunes» hacia abajo.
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
#
# Dos documentos están **acoplados** cuando citan obras en común. Nodo = documento del corpus; enlace = comparten referencias.
#
# Una lista de 200 referencias comparte cosas con casi cualquiera. Para compensar se **normaliza** con el coseno de Salton: compartidas / √(na · nb), donde na y nb son los tamaños de cada lista.
#
# Ejemplo inventado: A cita 20 obras, B cita 45 y comparten 6. El peso es 6 / √(20 × 45) = 6 / 30 = 0.2.
#
# **Qué vamos a hacer.** Considerar documentos con al menos 5 referencias y unir los que compartan al menos 3.
#
# **Qué deberías ver.**
#
# - 496 documentos cumplen el mínimo, y 244 de ellos quedan sin ningún enlace.
# - La red tiene 252 nodos, 785 enlaces y 23 comunidades.
# - Para los 6 grupos mayores, 3 títulos de los documentos más conectados.
# - Un dibujo. Cada rótulo es la última palabra del nombre del primer autor y el año; con dos apellidos, puede salir el segundo.
#
# **Lee los títulos** de cada grupo antes de ponerle nombre. Los grupos mayores incluyen, por ejemplo, trabajos sobre pequeños productores, maíz, migración, café o pesca. Un grupo trata del agua en **New Mexico** (Estados Unidos): está fuera de la pregunta y hay que quitarlo en el cribado.
#
# **Para pensar.** ¿Qué pasa con los 244 documentos sin enlace? ¿No son importantes, o la red no puede verlos?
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
#
# Ahora los nodos no son tus documentos, sino las obras que ellos **citan**. Nodo = obra citada al menos 5 veces. Enlace = dos obras aparecen juntas en 3 o más listas de referencias.
#
# No la confundas con la anterior: el acoplamiento une documentos **que citan**; la co-citación une obras **que son citadas**.
#
# **Qué deberías ver.**
#
# - 197 obras citadas al menos 5 veces. En la red quedan 154 nodos, 486 enlaces y 10 comunidades.
# - Por grupo, las obras más citadas: veces, autor, año y título. En algunos grupos predominan, por los títulos, el café o el maíz.
# - Un dibujo de la red.
#
# **Prueba tú.** Sube `MIN_JUNTAS` a 4 y ejecuta. Regresa a 3 y vuelve a ejecutar desde «Herramientas comunes», para que la tabla comparativa no quede con filas repetidas.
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
# ## Comparar las tres redes
#
# **Qué deberías ver.** Una tabla con una fila por red. También se guarda en `salidas/redes_resumen.csv`.
#
# Cómo leerla:
#
# - `ari_mediano` y `ari_minimo` dicen cuánto cambian los grupos al cambiar la semilla.
# - En la salida guardada, coautoría tiene ARI 1.0; acoplamiento, mediana 0.84; co-citación, mediana 0.98 y mínimo 0.86.
#
# Una comunidad que cambia con la semilla no debe presentarse como un hecho firme.
# %%
# Tabla comparativa de las tres redes; también se guarda en salidas.
tabla = pd.DataFrame(resultados); display(tabla); tabla.to_csv(f"{SAL}/redes_resumen.csv", index=False)
# %% [md]
# ## Sensibilidad al umbral
#
# Un **umbral** es un corte que tú decides, como «al menos 3 listas». Aquí se reconstruye la red de co-citación con 2, 3 y 4.
#
# **Qué deberías ver.**
#
# | min_juntas | nodos | enlaces | comunidades | modularidad |
# |---|---|---|---|---|
# | 2 | 192 | 1318 | 7 | 0.57 |
# | 3 | 154 | 486 | 10 | 0.67 |
# | 4 | 108 | 189 | 11 | 0.71 |
#
# **Para pensar.** El número de comunidades depende del corte. ¿Cuál reportarías y por qué? Di siempre qué umbral usaste.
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
#
# Elige **una** red. Escribe: qué es un nodo, qué es un enlace, los umbrales que usaste, y el nombre de dos comunidades **después de leer sus títulos**.
# %% [md]
# ## En resumen
#
# 1. Cada red responde una pregunta distinta. Define nodo y enlace antes de interpretar.
# 2. Los umbrales y la semilla cambian el resultado; repórtalos.
# 3. Los nombres de las comunidades son tu interpretación y requieren leer documentos.
# 4. Las redes se hicieron sin cribar y con los datos que trae la base.
#
# **Errores comunes y cómo resolverlos**
#
# - `NameError`: ejecuta desde el paso 0. Las redes usan las funciones definidas arriba.
# - La tabla comparativa tiene filas repetidas: ejecutaste una red más de una vez. Vuelve a ejecutar desde «Herramientas comunes».
# - Error al resumir una red: los umbrales son tan altos que la red quedó vacía. Bájalos.
# - Obras que aparecen solo con un código: bajaste `MIN_CITAS` y el archivo de títulos se preparó para 5 citas o más.
# - Quieres abrir el `.graphml`: descárgalo desde el panel de archivos y ábrelo en Gephi, un programa aparte.
