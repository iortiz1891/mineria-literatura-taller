# %% [md]
# # 3. Cribar con ayuda de la máquina
# La máquina propone; el equipo responde por las decisiones.
#
# **Incluir** si cumple las tres: (P) agricultura, pesca o sistemas alimentarios; (C) *adaptación* al cambio o variabilidad climática; (Cx) datos o análisis sobre México.
# **Excluir** si es solo mitigación, solo impactos, o no trata de México. Ante la duda en título y resumen, **incluir**.
# 
# **Presentación:** bloque 3, láminas 49–76. 3a: lámina 54 (20 min) · 3c: lámina 62 (8 min) · 3b: lámina 76 (6 min).
# %%
# Oculta avisos numéricos y carga las herramientas. TF-IDF convierte cada texto en números: pesa más
# las palabras frecuentes en ese texto y raras en los demás. La regresión logística es un clasificador
# que aprende de ejemplos ya decididos. Cribar es decidir qué registros se incluyen.
import warnings; warnings.filterwarnings("ignore", category=RuntimeWarning)
import os, getpass, json, urllib.request
import numpy as np, pandas as pd, matplotlib.pyplot as plt
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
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
# SAL es la carpeta "salidas", donde se guardan los resultados; se crea si no existe.
SAL = os.path.join(os.path.dirname(DATOS), "salidas")
os.makedirs(SAL, exist_ok=True)
# corpus: registros depurados. modelo: decisiones de ejemplo hechas por un modelo de lenguaje.
corpus = pd.read_csv(f"{DATOS}/corpus_limpio.csv").fillna({"resumen": ""})
modelo = pd.read_csv(f"{DATOS}/etiquetas_modelo_demo.csv")
# %% [md]
# ## 3a. Cribado doble humano · lámina 54
# 1. Cada persona de la pareja copia `muestra_cribado.csv` y decide (1 = incluir, 0 = excluir) los **mismos 20 primeros** registros, sin hablar.
# 2. Guarden `datos/persona_A.csv` y `datos/persona_B.csv`.
# 3. Midan el acuerdo y discutan cada desacuerdo.
# %%
# Crea tu hoja con 20 registros; si ya existe, no la sobrescribe. Puedes cambiar el 20.
# En Colab: descarga el archivo, llénalo, guárdalo como CSV y súbelo a datos con el mismo nombre.
PERSONA = "A"   # cada integrante pone su letra: "A" o "B"
destino = f"{DATOS}/persona_{PERSONA}.csv"
if not os.path.exists(destino):
    pd.read_csv(f"{DATOS}/muestra_cribado.csv").head(20).to_csv(destino, index=False, encoding="utf-8-sig")
print("Llena la columna decision (1/0) en", destino, "y vuelve a ejecutar lo de abajo.")
# %%
# tabla cruza las decisiones de dos personas (cuántas veces coinciden y cuántas no).
# kappa mide el acuerdo descontando el que se esperaría por azar: 1 = total, 0 = como al azar.
def tabla(a, b):
    return pd.crosstab(pd.Series(a, name="A"), pd.Series(b, name="B")).reindex(index=[0, 1], columns=[0, 1], fill_value=0)
def kappa(a, b):
    t = tabla(a, b).values; n = t.sum()
    po = np.trace(t) / n; pe = (t.sum(0) * t.sum(1)).sum() / n**2
    return (po - pe) / (1 - pe) if pe < 1 else float("nan")
# leer abre un archivo de decisiones e ignora las filas sin decisión. Si no hay nada, devuelve None.
def leer(nombre):
    f = f"{DATOS}/{nombre}"
    if not os.path.exists(f): return None
    x = pd.read_csv(f).dropna(subset=["decision"])
    return x[["id", "decision"]].astype({"decision": int}) if len(x) else None
# Si están los archivos de A y B: muestra la tabla, kappa y los desacuerdos, y crea un borrador
# de consenso (deja vacías las celdas en desacuerdo). Si falta alguno, muestra un ejemplo inventado.
A, B = leer("persona_A.csv"), leer("persona_B.csv")
if A is not None and B is not None:
    ab = A.merge(B, on="id", suffixes=("_A", "_B"))
    display(tabla(ab.decision_A.values, ab.decision_B.values)); print("kappa:", round(kappa(ab.decision_A.values, ab.decision_B.values), 2))
    display(ab[ab.decision_A != ab.decision_B].merge(corpus[["id", "titulo"]]))
    borrador = ab.assign(decision=ab.decision_A.where(ab.decision_A == ab.decision_B)).merge(corpus[["id", "titulo"]])
    borrador.to_csv(f"{SAL}/consenso_borrador.csv", index=False, encoding="utf-8-sig")
    print(f"Resuelvan las celdas vacías de {SAL}/consenso_borrador.csv y guárdenlo como {DATOS}/consenso.csv")
else:
    print("Aún no están persona_A.csv y persona_B.csv; ejemplo inventado: kappa =", round(kappa([1,1,0,0,0,1,0,0], [1,0,0,0,0,1,0,1]), 2))
# %% [md]
# ## 3b. ¿Qué tanto se equivoca un modelo de lenguaje? · lámina 76
# `etiquetas_modelo_demo.csv` contiene decisiones de un modelo de lenguaje (Claude) sobre 120 registros. **No son la verdad**: nadie las ha validado. Su referencia es el consenso de ustedes.
# %%
# Compara una decisión de referencia (ref) con una predicción (pred).
# Sensibilidad: de los relevantes, cuántos se detectan. Especificidad: de los no relevantes, cuántos
# se excluyen. Precisión: de los que se marcan para incluir, cuántos sí eran relevantes.
def desempeno(ref, pred):
    ref, pred = np.asarray(ref), np.asarray(pred)
    vp = ((ref == 1) & (pred == 1)).sum(); fn = ((ref == 1) & (pred == 0)).sum()
    vn = ((ref == 0) & (pred == 0)).sum(); fp = ((ref == 0) & (pred == 1)).sum()
    return pd.Series({"n": len(ref), "sensibilidad": vp / max(vp + fn, 1), "especificidad": vn / max(vn + fp, 1),
                      "precision": vp / max(vp + fp, 1), "relevantes_perdidos": fn, "kappa": kappa(ref, pred)}).round(2)
# Si existe consenso.csv, evalúa al modelo contra él y lista los estudios que perdió.
# Al final siempre dice cuántos incluyó el modelo y cuántos marcó como dudosos.
consenso = leer("consenso.csv")
if consenso is not None:
    c = consenso.merge(modelo, on="id"); display(desempeno(c.decision, c.decision_modelo))
    perdidos = c[(c.decision == 1) & (c.decision_modelo == 0)].merge(corpus[["id", "titulo", "resumen"]])
    print("Estudios que el modelo perdió:", len(perdidos)); display(perdidos[["titulo", "resumen"]])
else:
    print("Guarda el consenso de tu pareja en datos/consenso.csv (columnas id, decision).")
print("Incluidos por el modelo:", modelo.decision_modelo.sum(), "de", len(modelo), "| marcados como dudosos:", modelo.dudoso.sum())
# %% [md]
# ## 3c. Aprendizaje activo (simulación) · láminas 58–62
# El algoritmo ordena lo no leído según lo ya decidido; se revisa primero lo más probable. Aquí la «verdad» son las etiquetas del modelo, **solo para ver la mecánica**. Si tienes consenso para los 120, úsalo.
# %%
# Prepara los 120 registros: X son los textos en números (palabras sueltas y en pares) e
# y las decisiones del modelo (1/0). min_df=2 ignora términos que salen en un solo texto.
base = modelo.merge(corpus[["id", "titulo", "resumen"]], on="id")
X = TfidfVectorizer(strip_accents="unicode", ngram_range=(1, 2), min_df=2, sublinear_tf=True).fit_transform(base.titulo + " " + base.resumen)
y = base.decision_modelo.values
# Simula una revisión: empieza con 3 incluidos y 3 excluidos al azar y lee uno por uno.
# Con activo=True elige el que el clasificador ve más probable; con False, uno al azar.
# Devuelve qué parte de los relevantes llevas encontrada después de cada lectura.
def simular(semilla, activo=True):
    rng = np.random.default_rng(semilla)
    vistos = list(rng.choice(np.where(y == 1)[0], 3, replace=False)) + list(rng.choice(np.where(y == 0)[0], 3, replace=False))
    while len(vistos) < len(y):
        resto = np.setdiff1d(np.arange(len(y)), vistos)
        if activo:
            clf = LogisticRegression(class_weight="balanced", C=5, max_iter=1000).fit(X[vistos], y[vistos])
            vistos.append(resto[np.argmax(clf.predict_proba(X[resto])[:, 1])])
        else:
            vistos.append(rng.choice(resto))
    return np.cumsum(y[vistos]) / y.sum()
# Repite 20 veces cada estrategia, con distinta semilla (número que fija el azar para poder repetirlo).
# Puede tardar un poco. La gráfica muestra el promedio y, sombreado, del mínimo al máximo.
# La línea punteada marca 95 %.
curvas = {n: np.array([simular(s, a) for s in range(20)]) for n, a in [("aprendizaje activo", True), ("orden al azar", False)]}
for n, c in curvas.items():
    plt.plot(range(1, len(y) + 1), c.mean(0), label=n)
    plt.fill_between(range(1, len(y) + 1), c.min(0), c.max(0), alpha=.15)
plt.axhline(.95, ls=":", c="gray"); plt.xlabel("registros revisados"); plt.ylabel("sensibilidad acumulada"); plt.legend(); plt.show()
# Cuántos registros hubo que revisar para llegar al 95 % (mediana y peor caso).
for n, c in curvas.items():
    k = np.argmax(c >= .95, axis=1) + 1
    print(f"{n}: para llegar a 95 %, mediana {int(np.median(k))} registros (peor caso {k.max()})")
# %% [md]
# ## ¿Cuándo parar? · lámina 61
# En una revisión real no conoces el total de relevantes. Define la regla **antes** (mínimo revisado, racha de irrelevantes, comprobación con una muestra al azar). Ver el procedimiento SAFE (Boetje y van de Schoot, 2024).
# %% [md]
# ## Priorizar el resto del corpus
# Si hay consenso humano, sustituye al modelo en esos registros.
# %%
# Junta las etiquetas: las del modelo, reemplazadas por tu consenso donde exista.
etiq = modelo.set_index("id").decision_modelo.copy()
if consenso is not None: etiq.update(consenso.set_index("id").decision)
# Entrena con los registros etiquetados y estima para todo el corpus la probabilidad de incluir (0 a 1).
# En los ya etiquetados se pone su decisión (0 o 1).
V = TfidfVectorizer(strip_accents="unicode", ngram_range=(1, 2), min_df=2, sublinear_tf=True)
M = V.fit_transform(corpus.titulo + " " + corpus.resumen)
es = corpus.id.isin(etiq.index).values
clf = LogisticRegression(class_weight="balanced", C=5, max_iter=1000).fit(M[es], etiq.loc[corpus.id[es]].values)
corpus["prob"] = clf.predict_proba(M)[:, 1]
corpus.loc[es, "prob"] = etiq.loc[corpus.id[es]].values.astype(float)
corpus["etiquetado"] = es.astype(int)
# Guarda la lista ordenada y muestra los 10 sin etiquetar con mayor probabilidad: léelos primero.
corpus.sort_values("prob", ascending=False)[["id", "titulo", "prob", "etiquetado"]].to_csv(f"{SAL}/ranking_cribado.csv", index=False)
display(corpus[~es].sort_values("prob", ascending=False)[["titulo", "prob"]].head(10))
# %% [md]
# ## ASReview LAB (gratis, con interfaz)
# `pip install asreview` y `asreview lab`; importa `datos/para_asreview.csv`.
# %% [md]
# ## Opcional A: modelo abierto en Colab (sin clave)
# Clasificación *zero-shot* multilingüe. Descarga el modelo la primera vez; conviene activar GPU.
# %%
# Cambia a True para probarlo. Etiqueta los textos sin entrenamiento previo ("zero-shot") en 10
# registros e imprime: categoría elegida, puntaje, decisión de ejemplo y título.
USAR_MODELO_ABIERTO = False
if USAR_MODELO_ABIERTO:
    from transformers import pipeline
    zs = pipeline("zero-shot-classification", model="MoritzLaurer/mDeBERTa-v3-base-mnli-xnli")
    for _, r in base.head(10).iterrows():
        s = zs((r.titulo + ". " + r.resumen)[:1500], ["climate change adaptation in Mexican agriculture or food systems", "other topic"])
        print(s["labels"][0][:12], round(s["scores"][0], 2), r.decision_modelo, r.titulo[:70])
# %% [md]
# ## Opcional B: API de un modelo de lenguaje (con tu clave)
# La clave se escribe al ejecutar; **nunca la pegues en el cuaderno**. Puede tener costo. No envíes textos confidenciales.
# %%
# Cambia a True solo si tienes clave. PROVEEDOR y MODELO se pueden cambiar.
# CRITERIOS es la instrucción que recibe el modelo; adáptala a tu pregunta.
USAR_API = False
PROVEEDOR, MODELO = "anthropic", "claude-haiku-5-5"   # o "openai" (o compatible) y el nombre de su modelo
URL_OPENAI = "https://api.openai.com/v1/chat/completions"
CRITERIOS = ("Criterios: incluir solo si trata (1) agricultura, pesca o sistemas alimentarios, (2) adaptación al cambio o "
             "variabilidad climática y (3) México. Ante la duda, incluir. Responde únicamente 1 o 0.")
# preguntar envía el texto (máximo 3000 caracteres) a la API (la puerta de entrada de un programa
# a un servicio en internet) y devuelve 1, 0 o None.
def preguntar(texto, clave):
    msg = [{"role": "user", "content": CRITERIOS + "\n\n" + texto[:3000]}]
    if PROVEEDOR == "anthropic":
        url, h = "https://api.anthropic.com/v1/messages", {"x-api-key": clave, "anthropic-version": "2023-06-01"}
        cuerpo = {"model": MODELO, "max_tokens": 1000, "messages": msg}
    else:
        url, h = URL_OPENAI, {"Authorization": "Bearer " + clave}
        cuerpo = {"model": MODELO, "messages": msg}
    h["content-type"] = "application/json"
    j = json.load(urllib.request.urlopen(urllib.request.Request(url, json.dumps(cuerpo).encode(), h), timeout=60))
    if PROVEEDOR == "anthropic": s = "".join(b.get("text", "") for b in j["content"])
    else: s = j["choices"][0]["message"]["content"]
    s = s.strip()
    return int(s[0]) if s[:1] in ("0", "1") else None   # None = revisar a mano
# Pide la clave sin mostrarla, prueba con 20 registros y guarda las respuestas.
# Ojo: aquí se compara con las etiquetas de ejemplo del otro modelo, no con un consenso humano.
if USAR_API:
    clave = getpass.getpass("Clave API: ")
    prueba = base.head(20).copy()
    prueba["api"] = [preguntar(r.titulo + "\n" + r.resumen, clave) for r in prueba.itertuples()]
    ok = prueba.dropna(subset=["api"]); display(desempeno(ok.decision_modelo, ok.api.astype(int)))
    prueba.assign(modelo_usado=MODELO, instruccion=CRITERIOS)[["id", "api", "modelo_usado", "instruccion"]].to_csv(f"{SAL}/decisiones_api.csv", index=False)
# %% [md]
# ## Entregable: ficha de uso de IA (lámina 74)
# Herramienta y versión · fecha · etapa · instrucción · validación (n, sensibilidad, especificidad) · supervisión.
# 
# **Mi regla de paro:**
# 
# **¿Usaría el modelo? ¿En qué papel?**
