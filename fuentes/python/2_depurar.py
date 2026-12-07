# %% [md]
# # 2. Depurar y documentar
# Regla: nada se borra en silencio. Cada exclusión queda con su motivo.
# 
# **Presentación:** bloque 2, láminas 38–48. Ejercicio: lámina 48 (18 min).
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
    for archivo in ["bitacora_busqueda.csv", "corpus_crudo.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"]:
        if not os.path.exists("datos/" + archivo):  # solo baja lo que falta
            urllib.request.urlretrieve(BASE + archivo, "datos/" + archivo)
DATOS = "datos" if os.path.isdir("datos") else "../datos"
# SAL es la carpeta "salidas", donde se guardan los resultados; se crea si no existe.
SAL = os.path.join(os.path.dirname(DATOS), "salidas")
os.makedirs(SAL, exist_ok=True)
# Lee el corpus crudo y deja como texto vacío los DOI, resúmenes y títulos faltantes.
# DOI: identificador único y permanente de una publicación.
# La columna "motivo" guarda por qué se excluye cada registro; vacía significa que se conserva.
d = pd.read_csv(f"{DATOS}/corpus_crudo.csv").fillna({"doi": "", "resumen": "", "titulo": ""})
d["motivo"] = ""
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
# Se retiran antes de comparar títulos parecidos: una evaluación editorial o una respuesta de autoría no es un duplicado.
# %%
# Excluye estos tipos de documento. Puedes editar la lista según tus criterios (y declararlo).
marcar(d["tipo"].isin(["peer-review", "book-review", "dataset", "study-registration"]), "tipo de documento no elegible")
# %% [md]
# ## Duplicados difusos: la máquina propone, tú decides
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
# ## Registros sin resumen
# No se excluyen: pasan a revisión por título.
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
# ## Entregable (láminas 43 y 48): tu diagrama de flujo
# Copia estos números en tu cuaderno de trabajo.
# %%
# Imprime las tres cifras principales de tu diagrama de flujo.
print(f"Identificados: {len(d)}\nExcluidos antes del cribado: {len(excluidos)}\nA cribado: {len(limpio)}")
