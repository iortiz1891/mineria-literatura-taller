# %% [md]
# # 1. Construir el corpus
#
# **Para qué sirve.** Una **síntesis de evidencia** reúne y resume, con un método explícito, lo que se ha publicado sobre una pregunta. Antes de resumir hay que juntar los textos. A ese conjunto le llamamos **corpus**: aquí, una tabla donde cada fila es un **registro** (los datos de una publicación: título, año, resumen, etcétera).
#
# **Pregunta del caso:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México?
#
# Para ordenar la pregunta usamos **PCC**: Población, Concepto y Contexto.
#
# | PCC | En este caso |
# |---|---|
# | Población | agricultura, pesca, sistemas alimentarios, personas productoras |
# | Concepto | adaptación al cambio climático |
# | Contexto | México |
#
# **Dónde estás en la revisión:** pregunta → **búsqueda** → depuración → cribado → mapa y síntesis. Este cuaderno cubre las dos primeras.
#
# **Qué necesitas.** Un navegador y una cuenta de Google (para usar Colab). No necesitas saber programar ni subir archivos: los datos se bajan solos desde GitHub.
#
# **Qué tendrás al final.** Entenderás cómo se arma una cadena de búsqueda, conocerás el corpus del taller y habrás hecho una primera prueba de si la búsqueda recupera lo que esperas.
# %% [md]
# ## Cómo usar este cuaderno
#
# Un cuaderno mezcla **celdas de texto** (como esta) y **celdas de código** (instrucciones en Python).
#
# - Para ejecutar una celda de código, haz clic en el botón de reproducir que está a su izquierda, o presiona **Shift+Enter**.
# - Ejecuta las celdas **en orden, de arriba abajo**. Cada una usa lo que dejaron las anteriores.
# - Las líneas que empiezan con `#` dentro del código son notas para ti. Python no las ejecuta.
# - Si quieres conservar tus cambios: *Archivo → Guardar una copia en Drive*.
#
# No pasa nada si rompes algo. Puedes volver a abrir el cuaderno original.
# %% [md]
# ## Paso 0. Preparar las herramientas
#
# **Qué vamos a hacer.** Cargar **bibliotecas** (paquetes de funciones que otras personas ya programaron). La principal es `pandas`, que trabaja con tablas. También bajamos los datos del curso.
#
# **Qué deberías ver.** Nada, o casi nada. En Python, que no haya mensaje de error suele significar que todo salió bien. Necesitas internet.
# %%
# Cargamos herramientas. pandas (pd) sirve para trabajar con tablas.
import os, json, urllib.parse, urllib.request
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
# %% [md]
# ## Anatomía de la cadena de búsqueda
#
# Una **cadena de búsqueda** es la instrucción que le das a una base de datos. Se arma con un bloque de términos por cada concepto y dos **operadores**:
#
# - `OR` (o): basta con que aparezca **uno** de los términos. Se usa **dentro** de un bloque, para sinónimos. Hace que recuperes más.
# - `AND` (y): deben aparecer **todos**. Se usa **entre** bloques. Hace que recuperes menos, pero más enfocado.
# - Las comillas piden la frase junta: `"food security"`.
# - Los paréntesis agrupan, como en una operación de aritmética.
#
# Un ejemplo inventado con cuatro títulos:
#
# | Título | `maize OR coffee` | `(maize OR coffee) AND drought` |
# |---|---|---|
# | Maize and drought | sí | sí |
# | Coffee farmers | sí | no |
# | Drought in cattle ranching | no | no |
# | Coffee under drought | sí | sí |
#
# Con `OR` entran 3 títulos. Al añadir `AND drought` quedan 2.
#
# Dos palabras que usarás todo el día:
#
# - **Sensibilidad** de una búsqueda: de todo lo relevante que existe, cuánto logras recuperar.
# - **Precisión**: de todo lo que recuperaste, cuánto sí es relevante.
#
# Casi siempre, al ganar una pierdes algo de la otra.
# %% [md]
# **La búsqueda en vivo ya la hiciste en la práctica 1a.** Aquí no se consulta internet: se trabaja con la descarga congelada, para que todo el grupo vea los mismos números.
# %% [md]
# ## El corpus congelado
#
# Las bases de datos cambian todos los días. Para que todas las personas veamos los mismos resultados, trabajamos con una **descarga congelada**: una copia guardada en una fecha.
#
# La **bitácora** dice qué se buscó, en qué base, en qué fecha y cuántos registros salieron. Sin ella, nadie puede repetir tu búsqueda.
#
# **Qué vamos a hacer.** Leer dos archivos **CSV** (tablas guardadas como texto, separadas por comas): la bitácora y el corpus **crudo**, es decir, sin limpiar.
#
# **Qué deberías ver.** Una tabla con dos búsquedas del 2 de diciembre de 2026: 372 registros con la cadena en inglés y 52 con la cadena en español. Debajo, el total: 424 registros.
#
# **Para pensar.** ¿Esos 424 son 424 publicaciones distintas? Lo revisarás en el cuaderno 2.
# %%
# Lee la bitácora y el corpus crudo (todos los registros, sin depurar).
# CSV es una tabla guardada como texto. Verás la bitácora y el total de registros.
bitacora = pd.read_csv(f"{DATOS}/bitacora_busqueda.csv")
crudo = pd.read_csv(f"{DATOS}/corpus_crudo.csv")
display(bitacora)
print(len(crudo), "registros")
# %% [md]
# ## Conocer lo que descargaste
#
# **Qué vamos a hacer.** Contar tipos de documento, idiomas y registros sin resumen. Después, graficar registros por año.
#
# **Por qué.** Si no miras tus datos, no sabes qué problemas traen. Un registro sin resumen, por ejemplo, es más difícil de evaluar.
#
# **Qué deberías ver.**
#
# - Tipos: sobre todo artículos (`article`, 266), pero también capítulos, tesis (`dissertation`), libros e informes.
# - Idiomas: inglés (`en`, 349), español (`es`, 72) y tres registros en otros idiomas.
# - 57 registros sin resumen.
# - Una gráfica de barras desde el año 2000. El año 2026 está incompleto, así que no compares su barra con las demás como si fuera un año entero.
#
# **Para pensar.** Que haya más registros en años recientes, ¿quiere decir que hay más adaptación en el campo? Solo muestra que hay más registros indexados que cumplen la cadena.
# %%
# Resumen rápido: tipos de documento, idiomas, registros sin resumen y una gráfica por año.
# Puedes cambiar el año inicial (2000).
display(crudo["tipo"].value_counts().head(8))
display(crudo["idioma"].value_counts())
print("Sin resumen:", crudo["resumen"].isna().sum())
ax = crudo.query("anio >= 2000")["anio"].value_counts().sort_index().plot.bar(figsize=(10, 3), title="Registros por año (2026 incompleto)", ylabel="registros", xlabel="año")
# %% [md]
# ## Prueba de sensibilidad
#
# Antes de confiar en una cadena, comprueba que recupera cosas que **ya sabes** que deben estar. A esos estudios o términos se les llama **centinela**: si falta uno, algo está mal.
#
# **Qué vamos a hacer.** Contar cuántos **títulos** del corpus contienen cada palabra de una lista. Empieza con `maize` (maíz) y `coffee` (café).
#
# **Qué deberías ver.** `maize -> 22` y `coffee -> 18`.
#
# **Cuidado.** Esta prueba es sencilla: mira solo el título y busca exactamente esas letras. `maize` no encuentra un título que diga `maíz`. Una prueba más fuerte usa estudios completos que conoces.
#
# **Prueba tú.** Cambia la lista por tres palabras o fragmentos de títulos de estudios que conozcas. Cada uno va entre comillas y separados por comas.
# %%
# Estudios o palabras "centinela": cosas que sabes que deben aparecer. Cámbialas por las tuyas.
# Para cada una se cuenta cuántos títulos la contienen (no se revisa el resumen).
# Un 0 es una señal para revisar la palabra o la cadena de búsqueda.
conocidos = ["maize", "coffee"]
for c in conocidos:
    print(c, "->", crudo["titulo"].str.contains(c, case=False, na=False).sum())
# %% [md]
# ## Tu entregable
#
# Escribe en tu cuaderno de trabajo (o haz doble clic en esta celda para editarla):
#
# - Bloques de la cadena:
# - Tres estudios o términos centinela y si aparecen:
# - Un sinónimo que falta (pruébalo abajo):
# %% [md]
# **Qué vamos a hacer.** Probar un sinónimo o término relacionado. El ejemplo es `drought` (sequía).
#
# **Qué deberías ver.** Con `drought`, 12 títulos.
#
# **Prueba tú.** Cambia la palabra entre comillas, por ejemplo `sequía` o `milpa`. ¿En qué idioma están los títulos que quieres encontrar?
# %%
# Cambia la palabra entre comillas y vuelve a ejecutar. Usa términos en el idioma de los títulos que buscas.
SINONIMO = "drought"
print(crudo["titulo"].str.contains(SINONIMO, case=False, na=False).sum(), "títulos contienen", SINONIMO)
# %% [md]
# ## En resumen
#
# 1. Una cadena de búsqueda se arma por bloques: `OR` para sinónimos, `AND` para combinar conceptos.
# 2. Registrar base, cadena, fecha y número de resultados permite repetir y revisar tu trabajo.
# 3. Conoce tu corpus antes de analizarlo: tipos, idiomas, años y datos faltantes.
# 4. Comprueba la cadena con estudios o términos centinela.
#
# **Errores comunes y cómo resolverlos**
#
# - `NameError: name ... is not defined`: te saltaste una celda. Ejecuta desde la primera, en orden.
# - `SyntaxError` al cambiar la cadena o una lista: falta o sobra una comilla, una coma o un paréntesis. Compara con el original.
# - Un error al bajar los datos: revisa tu internet y vuelve a ejecutar el paso 0.
# - Un conteo de 0 en la prueba centinela: revisa la ortografía y el idioma antes de culpar a la cadena.
