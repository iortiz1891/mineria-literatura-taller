# %% [md]
# # 3. Cribar con ayuda de la máquina
#
# **Para qué sirve.** **Cribar** es decidir qué registros entran en la revisión, leyendo primero título y resumen. Aquí lo harás tú, medirás qué tanto coincides con otra persona y verás cómo puede ayudar (y fallar) una máquina.
#
# La máquina propone; el equipo responde por las decisiones.
#
# **Dónde estás en la revisión:** pregunta → búsqueda → depuración → **cribado** → mapa y síntesis.
#
# **Criterios de este caso.** **Incluir** si cumple las tres:
#
# - (P) agricultura, pesca o sistemas alimentarios;
# - (C) *adaptación* al cambio o variabilidad climática;
# - (Cx) datos o análisis sobre México.
#
# **Excluir** si es solo mitigación (reducir emisiones), solo impactos (qué daña el clima, sin respuesta), o no trata de México. Ante la duda en título y resumen, **incluir**.
#
# Dos ejemplos inventados: «Variedades de maíz que usan productores de Tlaxcala ante la sequía» se incluye. «Emisiones de metano del ganado en Sonora» se excluye, porque es mitigación.
#
# **Qué necesitas.** Internet y, para la parte 3a, otra persona que haga de pareja.
#
# **Qué tendrás al final.** Tus decisiones, una medida de acuerdo, una lista priorizada y una ficha sobre el uso de IA.
#
# **Las partes:** 3a, cribado humano en pareja; 3b, errores de un modelo de lenguaje; 3c, aprendizaje activo; y dos opcionales.
#
# **Cómo ejecutar en Colab.** Botón de reproducir, o **Shift+Enter**, **en orden de arriba abajo**. Las partes dependen de las anteriores.
# %% [md]
# ## Paso 0. Cargar herramientas y datos
#
# **Qué vamos a hacer.** Cargar bibliotecas, bajar datos y leer dos tablas: `corpus` (754 registros depurados) y `modelo` (decisiones de un modelo de lenguaje sobre 120 de ellos).
#
# **Qué deberías ver.** Ningún mensaje.
#
# Los nombres raros que se importan (TF-IDF y regresión logística) se explican en la parte 3c.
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
    for archivo in ["bitacora_busqueda.csv", "bitacora_busqueda_mejorada.csv", "corpus_crudo.csv", "corpus_mejorado_crudo.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"]:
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
# ## 3a. Cribado doble humano
#
# **Por qué dos personas.** Una sola se cansa, interpreta a su manera y se equivoca. Si dos deciden por separado, los desacuerdos muestran dónde los criterios no son claros.
#
# **Pasos:**
#
# 1. Cada integrante de la pareja crea su hoja con los **mismos 20 primeros** registros.
# 2. Decide cada uno **sin hablar**: en la columna `decision` escribe 1 (incluir) o 0 (excluir).
# 3. Junten los dos archivos, midan el acuerdo y discutan cada desacuerdo.
# %% [md]
# **Qué vamos a hacer.** Crear tu hoja. Cambia `PERSONA` a `"B"` si eres la segunda persona. Si la hoja ya existe, no se sobrescribe.
#
# **Qué deberías ver.** Un mensaje con el nombre del archivo, por ejemplo `datos/persona_A.csv`.
#
# **En Colab**, abre el panel de archivos (icono de carpeta), descarga tu archivo, llénalo y guárdalo como **CSV separado por comas**. Súbelo a la carpeta `datos` con el mismo nombre. Si cada quien usa su computadora, una persona debe enviar su archivo a la otra para que ambos estén en la misma carpeta `datos`.
# %%
# Crea tu hoja con 20 registros; si ya existe, no la sobrescribe. Puedes cambiar el 20.
# En Colab: descarga el archivo, llénalo, guárdalo como CSV y súbelo a datos con el mismo nombre.
PERSONA = "A"   # cada integrante pone su letra: "A" o "B"
destino = f"{DATOS}/persona_{PERSONA}.csv"
if not os.path.exists(destino):
    pd.read_csv(f"{DATOS}/muestra_cribado.csv").head(20).to_csv(destino, index=False, encoding="utf-8-sig")
print("Llena la columna decision (1/0) en", destino, "y vuelve a ejecutar lo de abajo.")
# %% [md]
# ## Medir el acuerdo: kappa
#
# Contar en cuántos casos coinciden no basta: dos personas que deciden al azar también coinciden a veces. **Kappa** (Cohen, 1960) descuenta ese acuerdo esperado por azar. 1 es acuerdo total y 0 es lo que se esperaría por azar.
#
# Ejemplo inventado con 8 registros (es el mismo que usa el código):
#
# | Registro | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
# |---|---|---|---|---|---|---|---|---|
# | Persona A | 1 | 1 | 0 | 0 | 0 | 1 | 0 | 0 |
# | Persona B | 1 | 0 | 0 | 0 | 0 | 1 | 0 | 1 |
#
# - Coinciden en 6 de 8: acuerdo observado = 0.75.
# - Cada una incluyó 3 de 8. Por azar coincidirían en (3/8 × 3/8) + (5/8 × 5/8) = 0.53.
# - kappa = (0.75 − 0.53) / (1 − 0.53) = **0.47**.
#
# Así, un 75 % de coincidencia es bastante menos impresionante de lo que parece.
#
# **Qué vamos a hacer.** Si ya están los dos archivos, mostrar la tabla cruzada, kappa y los desacuerdos, y crear un borrador de consenso.
#
# **Qué deberías ver.** Mientras falte un archivo, solo un aviso y `kappa = 0.47` del ejemplo inventado.
#
# **Después.** Discutan cada desacuerdo. Llenen las celdas vacías de la columna `decision` en `salidas/consenso_borrador.csv` y guárdenlo como `datos/consenso.csv`. El **consenso** es la decisión acordada entre las dos personas.
#
# **Para pensar.** Cuando no coincidieron, ¿falló una persona o el criterio estaba mal escrito?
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
# ## 3b. ¿Qué tanto se equivoca un modelo de lenguaje?
#
# Un **modelo de lenguaje** es un programa de inteligencia artificial que procesa y genera texto. `etiquetas_modelo_demo.csv` contiene las decisiones de uno (Claude) sobre 120 registros. El archivo indica que usó el título y solo el inicio del resumen (unos 400 caracteres).
#
# **Advertencia: estas etiquetas no son la verdad. Ninguna persona las ha validado.** La referencia para evaluarlas es el consenso de tu pareja.
#
# Para comparar usamos estas medidas. Ejemplo inventado: de 10 registros, 4 son relevantes. El modelo marca 5 para incluir, y 3 de ellos sí eran relevantes.
#
# | Medida | Pregunta que responde | En el ejemplo |
# |---|---|---|
# | Sensibilidad (en inglés, *recall*) | De los relevantes, ¿cuántos detectó? | 3 de 4 = 0.75 |
# | Especificidad | De los no relevantes, ¿cuántos excluyó? | 4 de 6 = 0.67 |
# | Precisión | De los que marcó para incluir, ¿cuántos sí lo eran? | 3 de 5 = 0.60 |
# | Relevantes perdidos | ¿Cuántos relevantes dejó fuera? | 1 |
#
# En el cribado suele preocupar más la sensibilidad: un estudio excluido por error ya no se vuelve a leer.
#
# **Qué vamos a hacer.** Calcular esas medidas contra tu consenso, si existe, y listar lo que el modelo perdió.
#
# **Qué deberías ver.** Sin `datos/consenso.csv`, un recordatorio para guardarlo. Siempre aparece: el modelo incluyó 49 de 120 y marcó 44 como dudosos.
#
# Con solo 20 registros, un cambio de una decisión mueve mucho las cifras. No concluyas demasiado.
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
# ## 3c. Aprendizaje activo (simulación)
#
# En lugar de leer en cualquier orden, el programa puede aprender de lo que ya decidiste y poner primero lo que parece más probable de incluir. Se llama **aprendizaje activo**. Tiene tres piezas:
#
# 1. **Pasar texto a números con TF-IDF.** Una palabra pesa más si es frecuente en un texto y rara en los demás. Ejemplo: si casi todos los resúmenes dicen `Mexico`, esa palabra casi no distingue. Si pocos dicen `coffee`, esa sí ayuda a reconocerlos.
# 2. **Un clasificador** (regresión logística): aprende de ejemplos ya decididos y da a cada texto una probabilidad de incluir, de 0 a 1.
# 3. **Un ciclo:** lees el más probable, anotas la decisión, el clasificador se vuelve a entrenar y propone el siguiente.
#
# **Importante.** Aquí la «verdad» son las etiquetas del modelo de lenguaje, que nadie validó. Sirven **solo para ver la mecánica**. No demuestran que el método funcione así en tu revisión. Si tuvieras consenso de los 120, convendría usarlo; el código de esta parte no lo hace solo.
#
# **Qué vamos a hacer.** Convertir los 120 textos en números y simular 20 veces dos estrategias: aprendizaje activo y orden al azar. Cada simulación empieza con 3 incluidos y 3 excluidos conocidos.
#
# **Qué deberías ver.** Tarda un poco. Luego, una gráfica:
#
# - eje horizontal: cuántos registros llevas revisados;
# - eje vertical: qué parte de los relevantes ya encontraste;
# - línea: promedio; sombra: del peor al mejor caso;
# - línea punteada: 95 %.
#
# Debajo, en la salida guardada: para llegar a 95 %, el aprendizaje activo necesitó una mediana (el valor de en medio) de 82 registros y el orden al azar, 115.
#
# **Para pensar.** En este conjunto pequeño, ¿cuánta lectura se ahorra? ¿Te parece suficiente para justificar el método?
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
# ## ¿Cuándo parar?
#
# La simulación sabe cuántos relevantes hay. En una revisión real **no lo sabes**. Por eso la regla de paro se define **antes** de empezar. Puede combinar:
#
# - un mínimo de registros revisados;
# - una racha de registros irrelevantes seguidos (por ejemplo, decides cuántos antes de empezar);
# - una comprobación con una muestra al azar de lo no leído.
#
# Consulta el procedimiento SAFE (Boetje y van de Schoot, 2024).
# %% [md]
# ## Priorizar el resto del corpus
#
# **Qué vamos a hacer.** Entrenar el clasificador con los 120 registros etiquetados y estimar la probabilidad de incluir de los 754. Donde exista tu consenso, reemplaza a la etiqueta del modelo (solo en registros que estén entre esos 120).
#
# **Qué deberías ver.** Los 10 registros sin etiquetar con probabilidad más alta. También se guarda `salidas/ranking_cribado.csv`.
#
# **Cómo leerlo.** La probabilidad sirve para **ordenar la lectura**, no para decidir. En la salida guardada, el primero de la lista trata, según su título, de Jamaica: no cumpliría el criterio de México. Léelo antes de decidir.
#
# Necesitas haber ejecutado la celda de 3b, porque ahí se lee `consenso`.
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
#
# ASReview LAB es un programa para cribar con aprendizaje activo haciendo clic, sin escribir código. En tu computadora: `pip install asreview`, luego `asreview lab`, e importa `datos/para_asreview.csv`. Es opcional.
# %% [md]
# ## Opcional A: un modelo abierto en Colab (sin clave)
#
# **Zero-shot** quiere decir que el modelo clasifica sin que lo entrenes con tus ejemplos: solo le das los nombres de las categorías. El que usa el código es multilingüe.
#
# **Qué vamos a hacer.** Clasificar 10 registros. Para activarlo, cambia `USAR_MODELO_ABIERTO` a `True`. La primera vez descarga el modelo. Conviene activar GPU (un procesador que acelera estos cálculos) en *Entorno de ejecución → Cambiar tipo de entorno de ejecución*; al cambiarlo hay que ejecutar de nuevo desde el principio.
#
# **Qué deberías ver.** Con `False`, nada. Con `True`, una línea por registro: categoría elegida, puntaje, etiqueta de ejemplo y título. El puntaje no es una prueba de que acierte.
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
# ## Opcional B: la API de un modelo de lenguaje (con tu clave)
#
# Una **API** es la puerta por la que un programa pide algo a un servicio en internet. La **clave** es como una contraseña: identifica quién paga.
#
# - La clave se escribe al ejecutar. **Nunca la pegues en el cuaderno.**
# - Puede tener costo.
# - No envíes textos confidenciales.
#
# **Qué vamos a hacer.** Con `USAR_API = True`, enviar 20 registros con los criterios escritos en `CRITERIOS`, y guardar las respuestas, el nombre del modelo y la instrucción.
#
# **Qué deberías ver.** Con `False`, nada.
#
# **Cuidado al leer el resultado.** Las medidas comparan la API con las etiquetas de ejemplo de **otro modelo**, no con un consenso humano. Miden qué tanto coinciden dos máquinas, no cuál acierta.
# %%
# Cambia a True solo si tienes clave. PROVEEDOR y MODELO se pueden cambiar.
# CRITERIOS es la instrucción que recibe el modelo; adáptala a tu pregunta.
USAR_API = False
PROVEEDOR, MODELO = "anthropic", "claude-haiku-5-5"   # o "openai" (o compatible) y el nombre de su modelo
URL_OPENAI = "https://api.openai.com/v1/chat/completions"
CRITERIOS = ("Cribas registros para una revisión de literatura. Criterios: incluir solo si trata (1) agricultura, pesca o sistemas alimentarios, (2) adaptación al cambio o "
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
# ## Entregable: ficha de uso de IA
#
# Escribe: herramienta y versión · fecha · etapa · instrucción · validación (n, sensibilidad, especificidad) · supervisión.
#
# **Mi regla de paro:**
#
# **¿Usaría el modelo? ¿En qué papel?**
# %% [md]
# ## En resumen
#
# 1. Escribe criterios claros y pruébalos en pareja antes de cribar todo.
# 2. Kappa mide el acuerdo descontando el azar; los desacuerdos se leen y se discuten.
# 3. Una máquina puede ordenar o sugerir, pero se valida contra decisiones humanas. Las etiquetas de ejemplo de este cuaderno **no** están validadas.
# 4. Decide la regla de paro antes de empezar y reporta cómo usaste la IA.
#
# **Errores comunes y cómo resolverlos**
#
# - Sigue apareciendo «Aún no están persona_A.csv y persona_B.csv»: revisa que ambos estén en `datos`, con ese nombre exacto, y que la columna `decision` tenga valores.
# - `KeyError: 'decision'`: la hoja se guardó con otro separador (por ejemplo `;`) o cambiaste el nombre de la columna. Guarda como CSV separado por comas.
# - `ValueError` al leer decisiones: escribiste texto como «sí». Usa solo 1 o 0.
# - `NameError: name 'consenso' is not defined`: ejecuta la celda de 3b antes de priorizar.
# - Perdiste tus archivos en Colab: se borran al terminar la sesión. Descárgalos.
