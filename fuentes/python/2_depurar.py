# %% [md]
# # 2. Depurar y documentar
#
# **Para qué sirve.** Una descarga trae registros repetidos y documentos que no corresponden. **Depurar** es limpiar esa lista antes de leerla. Si no lo haces, lees dos veces lo mismo y tus conteos salen inflados.
#
# **Regla del cuaderno:** nada se borra en silencio. Cada exclusión queda anotada con su motivo.
#
# **Dónde estás en la revisión:** pregunta → búsqueda → **depuración** → cribado → mapa y síntesis.
#
# **Qué corpus se usa.** El **corpus mejorado**: la búsqueda con la cadena ampliada, 797 registros (`corpus_mejorado_crudo.csv`). Los cuadernos 1, 1b y 1c usan la primera búsqueda (424).
#
# **Qué necesitas.** Internet para bajar los datos. Conviene haber visto el cuaderno 1.
#
# **Qué tendrás al final.** Una lista depurada, una lista de excluidos con motivos y los números para tu diagrama de flujo.
#
# **Cómo ejecutar en Colab.** Botón de reproducir a la izquierda de cada celda, o **Shift+Enter**. Hazlo **en orden, de arriba abajo**.
# %% [md]
# ## Paso 0. Cargar herramientas y datos
#
# **Qué vamos a hacer.** Cargar las herramientas, bajar los datos y leer el corpus crudo mejorado (797 registros). Añadimos una columna vacía llamada `motivo`.
#
# **Por qué.** `motivo` será nuestra bitácora: si queda vacía, el registro se conserva.
#
# Un término: el **DOI** es un identificador único y permanente de una publicación, como una matrícula.
#
# **Qué deberías ver.** Ningún mensaje. Se crea la carpeta `salidas`, donde quedarán tus resultados.
# %%
# Herramientas: limpiar texto, medir parecido entre títulos y trabajar con tablas.
import os, re, unicodedata
from difflib import SequenceMatcher
import pandas as pd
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
# Lee el corpus crudo y deja como texto vacío los DOI, resúmenes y títulos faltantes.
# DOI: identificador único y permanente de una publicación.
# La columna "motivo" guarda por qué se excluye cada registro; vacía significa que se conserva.
d = pd.read_csv(f"{DATOS}/corpus_mejorado_crudo.csv").fillna({"doi": "", "resumen": "", "titulo": ""})
d["motivo"] = ""
# %% [md]
# ## Duplicados exactos
#
# Un **duplicado** es la misma publicación que aparece más de una vez. Puede pasar, por ejemplo, si sale en la búsqueda en inglés y también en la de español.
#
# Para comparar títulos primero se **normalizan**: minúsculas, sin acentos y sin signos. Ejemplo inventado:
#
# | Título original | Normalizado |
# |---|---|
# | `Maíz y sequía: Oaxaca` | `maiz y sequia oaxaca` |
# | `MAIZ Y SEQUIA - OAXACA.` | `maiz y sequia oaxaca` |
#
# Para la computadora, los originales son distintos. Los normalizados son iguales.
#
# **Qué vamos a hacer.** Ordenar para que quede primero la versión más completa (con resumen y DOI, y con más citas). Luego marcar como duplicado lo que repite ID, DOI o título normalizado. El primero de cada grupo se queda.
#
# **Qué deberías ver.** Un conteo por motivo: 15 duplicados por título y 10 por ID. El renglón sin nombre, con 772, son los registros que **aún no** tienen motivo.
# %%
# norm deja el título en minúsculas, sin acentos ni signos, para comparar de forma justa.
def norm(t):
    t = unicodedata.normalize("NFKD", t.lower()).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", " ", t).strip()
d["t"] = d["titulo"].map(norm)
# Se conserva primero el registro más completo
d["completo"] = (d["resumen"] != "").astype(int) * 2 + (d["doi"] != "").astype(int)
d = d.sort_values(["completo", "citas", "id"], ascending=[False, False, True])   # orden: más completo, más citado, ID
# marcar anota el motivo solo si el registro todavía no tenía uno.
def marcar(mask, motivo):
    d.loc[mask & (d["motivo"] == ""), "motivo"] = motivo
# Marca duplicados exactos (mismo ID, DOI o título normalizado). El primero de cada grupo se queda.
# Por título solo se comparan los de más de 20 caracteres. Verás cuántos cayeron por cada motivo.
marcar(d.duplicated("id"), "duplicado: mismo ID")
marcar((d["doi"] != "") & d.duplicated("doi") , "duplicado: mismo DOI")
vivos = d["motivo"] == ""
marcar(vivos & (d["t"].str.len() > 20) & d[vivos].duplicated("t").reindex(d.index, fill_value=False), "duplicado: mismo título")
print(d["motivo"].value_counts())
# %% [md]
# ## Tipos no elegibles
#
# **Qué vamos a hacer.** Marcar documentos que no son estudios para esta revisión: dictámenes de revisión por pares (`peer-review`), reseñas de libros, conjuntos de datos y registros de estudios.
#
# **Por qué ahora.** Un dictamen editorial o una respuesta de autoría puede tener un título muy parecido al del artículo, pero no es un duplicado. Conviene retirarla antes de comparar títulos parecidos.
#
# **Qué deberías ver.** Nada en pantalla. El conteo (16) aparece más abajo.
#
# **Para pensar.** ¿Excluirías las tesis? Decídelo con tus criterios y escríbelo.
# %%
# Excluye estos tipos de documento. Puedes editar la lista según tus criterios (y declararlo).
marcar(d["tipo"].isin(["peer-review", "book-review", "dataset", "study-registration"]), "tipo de documento no elegible")
# %% [md]
# ## Duplicados difusos: la máquina propone, tú decides
#
# Dos registros pueden ser el mismo trabajo y no coincidir letra por letra. Un **duplicado difuso** es un par de títulos casi iguales. Por ejemplo, uno dice «cultivos relevantes de Centroamérica» y otro «cultivos relevantes para la región de Centroamérica».
#
# **Qué vamos a hacer.** Comparar los títulos de dos en dos, solo si sus años difieren en un año o menos. Cada par recibe una **similitud** de 0 a 1 (1 = idénticos). Se muestran los pares con más de 0.9.
#
# **Qué deberías ver.** Una tabla con dos pares. El más parecido es el de "Part 2" y "Part 1": **no** son duplicados, son dos partes distintas. Esta celda **no excluye nada**. Puede tardar un poco.
#
# **Prueba tú.** Cambia los dos `0.9` por `0.8` y ejecuta. ¿Los pares nuevos son de verdad el mismo trabajo? Antes de seguir, regresa a `0.9`.
# %%
# Compara por pares los títulos que siguen vivos, si sus años difieren en 1 o menos.
# La similitud va de 0 a 1 (1 = iguales); se proponen los pares con más de 0.9.
# Si bajas ese umbral saldrán más pares, incluidos más falsos duplicados. Aquí no se excluye nada.
v = d[d["motivo"] == ""]
pares = []
filas = list(zip(v["id"], v["t"], v["anio"]))
for i, (a, ta, ya) in enumerate(filas):
    for b, tb, yb in filas[i+1:]:
        if abs(ya - yb) <= 1 and len(ta) > 20:
            s = SequenceMatcher(None, ta, tb)
            if s.quick_ratio() > 0.9 and s.ratio() > 0.9:
                pares.append((a, b, round(s.ratio(), 3), ta[:70], tb[:70]))
pares = pd.DataFrame(pares, columns=["conserva", "posible_duplicado", "similitud", "titulo_1", "titulo_2"])
display(pares)
# %% [md]
# ## Confirmar a mano
#
# **Qué vamos a hacer.** Escribir en `CONFIRMADOS` solo los pares que **tú** confirmes después de leerlos. Ya viene uno, revisado al preparar el curso. Compruébalo: la tabla muestra solo el inicio de cada título, así que busca los dos ID en `corpus_mejorado_crudo.csv` y compara título, año y tipo de documento.
#
# **Por qué.** Un título parecido no basta. Podrían ser, por ejemplo, la primera y la segunda parte de un estudio.
#
# **Qué deberías ver.** Queda un solo par sin confirmar: el de "Part 2" y "Part 1". Se queda así a propósito, porque son documentos distintos.
#
# Esta celda también marca un registro cuyo título queda vacío al normalizar. Es un artículo con título en ucraniano: la normalización borra los alfabetos que no son latinos. **Es un fallo del método**, no del artículo. Se deja marcado para que lo veas. En tu revisión, recupéralo o exclúyelo con un motivo real.
#
# **Si cambias la lista** `CONFIRMADOS`, las marcas anteriores no se deshacen solas. Vuelve a ejecutar desde el paso 0.
# %%
# Escribe aquí SOLO los pares que confirmes después de leer la tabla.
# El par ya anotado se revisó al preparar el curso por título, año y repositorio: compruébalo.
CONFIRMADOS = ["W7203592623"]   # IDs de la columna posible_duplicado
display(pares[~pares["posible_duplicado"].isin(CONFIRMADOS)])   # propuestos que aún no has confirmado
marcar(d["id"].isin(CONFIRMADOS), "duplicado: título casi igual")
# OJO: aquí cae un artículo con título en ucraniano porque norm() borra los alfabetos no latinos.
# Es un fallo del método. Se deja marcado para que lo veas: en tu revisión, recupéralo o exclúyelo con un motivo real.
marcar(d["t"] == "", "título vacío tras normalizar")
# %% [md]
# ## Contar, separar y guardar
#
# Los registros **sin resumen no se excluyen**: pasan a revisión por título.
#
# El siguiente paso de una revisión es el **cribado**: decidir, registro por registro, cuáles se incluyen. **PRISMA** es una guía muy usada para reportar revisiones. Su diagrama de flujo muestra cuántos registros entran y salen en cada paso.
#
# **Qué vamos a hacer.** Separar lo que pasa a cribado de lo excluido, contar y guardar tres archivos en `salidas`. La última línea (`assert`) comprueba que ningún registro se haya perdido en el camino.
#
# **Qué deberías ver.**
#
# | Concepto | n |
# |---|---|
# | identificados | 797 |
# | tipo de documento no elegible | 16 |
# | duplicado: mismo título | 15 |
# | duplicado: mismo ID | 10 |
# | título vacío tras normalizar | 1 |
# | duplicado: título casi igual | 1 |
# | a cribado | 754 |
# | a cribado sin resumen | 103 |
#
# Los 103 sin resumen son parte de los 754, no se restan.
#
# Los cuadernos siguientes leen la copia ya preparada `datos/corpus_limpio.csv`, no la que guardas aquí. Así, tus cambios no afectan los demás cuadernos.
#
# En Colab, los archivos están en el panel de archivos (icono de carpeta, a la izquierda). Descarga los que quieras conservar: se borran al terminar la sesión.
# %%
# Separa lo que pasa a cribado de lo excluido y cuenta cada grupo (cifras para el diagrama PRISMA,
# el esquema estándar que muestra cuántos registros entran y salen en cada paso).
limpio = d[d["motivo"] == ""].drop(columns=["t", "completo", "motivo"]).sort_values("id")
excluidos = d[d["motivo"] != ""]
conteos = pd.concat([pd.Series({"identificados": len(d)}), excluidos["motivo"].value_counts(),
                     pd.Series({"a cribado": len(limpio), "a cribado sin resumen": (limpio["resumen"] == "").sum()})])
display(conteos.to_frame("n"))
# Guarda tres archivos en salidas. Ojo: los cuadernos siguientes leen la copia ya preparada
# de datos/corpus_limpio.csv, no la que guardas aquí.
limpio.to_csv(f"{SAL}/corpus_limpio.csv", index=False)
excluidos[["id", "titulo", "motivo"]].to_csv(f"{SAL}/excluidos.csv", index=False)
conteos.to_csv(f"{SAL}/conteos_prisma.csv", header=["n"])
# Comprobación: ningún registro se perdió. Si no se cumple, aparece un error.
assert len(limpio) + len(excluidos) == len(d)
# %% [md]
# ## Tu entregable: el diagrama de flujo
#
# **Qué vamos a hacer.** Imprimir las tres cifras principales.
#
# **Qué deberías ver.** 797 identificados, 43 excluidos antes del cribado y 754 a cribado. Revisa que la resta cuadre y copia los números en tu cuaderno de trabajo.
# %%
# Imprime las tres cifras principales de tu diagrama de flujo.
print(f"Identificados: {len(d)}\nExcluidos antes del cribado: {len(excluidos)}\nA cribado: {len(limpio)}")
# %% [md]
# ## En resumen
#
# 1. Cada exclusión lleva un motivo. Así otra persona puede revisarla o revertirla.
# 2. Los duplicados exactos se pueden marcar con reglas. Los difusos necesitan que una persona los lea.
# 3. Las reglas automáticas se equivocan: aquí, la normalización vacía un título en ucraniano.
# 4. Los conteos de cada paso alimentan el diagrama de flujo.
#
# **Errores comunes y cómo resolverlos**
#
# - `NameError`: te saltaste una celda. Ejecuta desde el principio.
# - Cambiaste algo y los números no cambian, o salen raros: la columna `motivo` conserva marcas anteriores. Vuelve a ejecutar desde el paso 0.
# - `AssertionError`: las dos listas no suman el total. Revisa lo que modificaste y ejecuta de nuevo desde el paso 0.
# - Un ID confirmado no se marca: cópialo completo, entre comillas, tomado de la columna `posible_duplicado`.
