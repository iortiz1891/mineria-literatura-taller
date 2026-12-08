# %% [md]
# # 1. Construir el corpus
#
# **Para qué sirve este cuaderno.** Imagina que quieres saber qué se ha escrito sobre un tema. No basta con leer los tres primeros resultados de un buscador. Aquí vas a ver cómo se arma, de forma ordenada y repetible, el conjunto de documentos que después se revisa.
#
# **La pregunta del taller:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura y los sistemas alimentarios en México?
#
# **Dos ideas de partida**
#
# - **Síntesis de evidencia:** reunir y resumir los estudios sobre una pregunta con un método escrito, para que otra persona pueda repetirlo.
# - **PCC:** una forma de partir la pregunta en tres piezas. **Población:** agricultura y sistemas alimentarios. **Concepto:** adaptación. **Contexto:** México.
#
# **Dónde estamos en la revisión**
#
# **1. Buscar (este cuaderno)** → 2. Depurar → 3. Cribar → 4 a 6. Describir y relacionar → 7. Mapa de evidencia
#
# **Qué necesitas:** una computadora con internet y una cuenta de Google para usar Colab. No hace falta saber programar ni subir archivos.
#
# **Qué tendrás al final:** una idea clara de cómo se escribe una cadena de búsqueda, cuántos documentos trae el corpus del curso y una primera prueba de si faltan cosas.
#
# El caso es un ejercicio de clase. No es un protocolo de revisión registrado.
# %% [md]
# ## Cómo usar este cuaderno en Colab
#
# - Un cuaderno tiene **celdas de texto** (como esta) y **celdas de código** (instrucciones en el lenguaje R).
# - En el menú *Entorno de ejecución → Cambiar tipo de entorno de ejecución*, comprueba que diga **R**.
# - Para ejecutar una celda, haz clic en el botón de play a su izquierda, o presiona **Shift+Enter**.
# - Ejecuta **en orden, de arriba abajo**. Cada celda usa cosas que crearon las anteriores.
# - Las líneas que empiezan con `#` dentro del código son comentarios. R no las ejecuta; son notas para ti.
# - Si quieres conservar tus cambios: *Archivo → Guardar una copia en Drive*.
#
# Los mensajes de color rojo o gris no siempre son errores. Un error real suele decir `Error` y detiene la celda.
# %% [md]
# ## Traer los datos
#
# **Qué vamos a hacer.** Bajar las tablas del curso y dejar listo un atajo, `leer()`, para abrirlas.
#
# **Por qué.** Sin datos no hay nada que analizar. Un archivo **CSV** es una tabla guardada como texto: filas y columnas, como una hoja de cálculo.
#
# **Qué deberías ver.** Nada. Si la celda termina sin la palabra `Error`, salió bien.
# %%
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
# Si no existe la carpeta "datos", se crea y se bajan los archivos CSV (tablas de texto) del curso.
# No tienes que cambiar nada aquí.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("bitacora_busqueda.csv", "corpus_crudo.csv", "corpus_mejorado_crudo.csv", "bitacora_busqueda_mejorada.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"))
    if (!file.exists(file.path("datos", archivo)))   # solo baja lo que falta
      download.file(paste0(BASE, archivo), file.path("datos", archivo), mode = "wb", quiet = TRUE)
}
# DATOS guarda dónde quedaron los archivos. leer() es un atajo para abrir una tabla de esa carpeta.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
leer <- function(f) read.csv(file.path(DATOS, f), encoding = "UTF-8", check.names = FALSE)
# %% [md]
# ## La cadena de búsqueda
#
# Una **cadena de búsqueda** es la frase, con reglas, que se escribe en una base de datos. Una **base de datos bibliográfica** es un catálogo de publicaciones. Aquí usamos **OpenAlex**, que es abierto.
#
# La cadena usa dos operadores:
#
# - `OR` (o): basta con que aparezca **uno** de los términos. Va **dentro** de un mismo concepto, para juntar sinónimos.
# - `AND` (y): deben aparecer **los dos**. Va **entre** conceptos distintos.
#
# Un ejemplo con cuatro títulos inventados:
#
# | Título | agriculture OR farmers | ... AND Mexico |
# |---|---|---|
# | A. Farmers and drought in Mexico | sí | sí |
# | B. Agriculture and adaptation in Peru | sí | no |
# | C. Urban heat in Mexico | no | no |
# | D. Agriculture under climate change in Mexico | sí | sí |
#
# `OR` agranda el resultado. `AND` lo reduce. Las comillas, como en `"food security"`, piden esas palabras juntas y en ese orden.
#
# Dos palabras que usaremos todo el día:
#
# - **Sensibilidad:** de todo lo relevante que existe, cuánto encontraste.
# - **Precisión:** de todo lo que encontraste, cuánto es relevante.
#
# Ejemplo: existen 10 estudios relevantes. Tu búsqueda trae 50 documentos y 8 de ellos son relevantes. Sensibilidad = 8/10 (80 %). Precisión = 8/50 (16 %). En una revisión se suele cuidar primero la sensibilidad.
#
# **Qué vamos a hacer.** Guardar la cadena en una variable llamada `BUSQUEDA`. Una **variable** es un nombre que guarda un valor; `<-` significa "guarda esto aquí".
#
# **Qué deberías ver.** Nada, porque `EN_VIVO` está en `FALSE` (apagado). Si lo cambias a `TRUE`, la celda pregunta a OpenAlex cuántos documentos hay hoy. Eso requiere una **clave**: un código personal que identifica a quien consulta. No la escribas en un cuaderno que vayas a compartir.
# %%
# BUSQUEDA es la cadena de búsqueda. Puedes cambiar sus términos.
# Solo se usa si EN_VIVO es TRUE: entonces pregunta a OpenAlex (base abierta de literatura científica)
# cuántos documentos encuentra. No cambia el corpus guardado que usas abajo.
BUSQUEDA <- '("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico'
EN_VIVO <- FALSE   # TRUE si tienes tu clave gratuita en la variable OPENALEX_API_KEY
if (EN_VIVO) {
  if (!requireNamespace("openalexR", quietly = TRUE)) install.packages("openalexR")
  options(openalexR.apikey = Sys.getenv("OPENALEX_API_KEY"))
  print(openalexR::oa_fetch(entity = "works", title_and_abstract.search = BUSQUEDA, count_only = TRUE))
}
# %% [md]
# ## El corpus congelado
#
# El **corpus** es el conjunto de documentos que vas a analizar. Está **congelado**: se descargó en una fecha fija y no cambia. Así todo el grupo trabaja con lo mismo y los números se pueden repetir.
#
# Cada fila es un **registro**: la ficha de un documento (título, año, autores, resumen). No es el texto completo.
#
# **Qué vamos a hacer.** Abrir la **bitácora de búsqueda**, que anota dónde, cuándo y cuánto se encontró, y contar los registros.
#
# **Qué deberías ver.** Dos búsquedas en OpenAlex del 2026-12-02: 372 registros en inglés y 52 en español. En total, 424 registros.
#
# **Piensa:** ¿por qué importa anotar la fecha de una búsqueda?
# %%
# El corpus es el conjunto de documentos que se analiza. La bitácora anota dónde y cuándo se buscó.
# Verás una tabla con esas búsquedas y el total de registros (un registro = una ficha de documento).
bitacora <- leer("bitacora_busqueda.csv"); crudo <- leer("corpus_crudo.csv")
print(bitacora[, c("base", "idioma", "registros", "fecha")])
cat(nrow(crudo), "registros\n")
# %% [md]
# ## Mirar antes de analizar
#
# **Qué vamos a hacer.** Contar tipos de documento, idiomas, registros sin resumen y registros por año.
#
# **Por qué.** Estos números muestran de qué está hecho el corpus y qué problemas trae. Por ejemplo, un registro sin resumen es más difícil de evaluar después.
#
# **Qué deberías ver.**
#
# - La mayoría son artículos (`article`, 266). También hay capítulos, tesis (`dissertation`), libros e informes.
# - Por idioma: 349 en inglés (`en`), 72 en español (`es`) y uno en cada uno de `pt`, `ru` y `uk`. El idioma del registro no es lo mismo que el idioma de la búsqueda.
# - 57 registros sin resumen.
# - Una gráfica de barras por año, desde 2000. La barra de 2026 está incompleta.
#
# **Prueba tú:** cambia `2000` por `2010` y vuelve a ejecutar. Solo cambia la gráfica.
#
# **Cuidado:** que haya más publicaciones en un año no demuestra que haya habido más adaptación ese año. Solo dice qué se publicó y quedó en la base.
# %%
# Exploración rápida: tipos de documento más comunes, idiomas, cuántos no tienen resumen
# y una gráfica de barras de registros por año desde 2000 (puedes cambiar ese año).
print(head(sort(table(crudo$tipo), decreasing = TRUE), 8))
print(sort(table(crudo$idioma), decreasing = TRUE))
cat("Sin resumen:", sum(crudo$resumen == ""), "\n")
barplot(table(crudo$anio[crudo$anio >= 2000]), las = 2, main = "Registros por año (2026 incompleto)", ylab = "registros")
# %% [md]
# ## Prueba de sensibilidad
#
# ¿Cómo sabes si tu búsqueda dejó fuera algo importante? Una forma es usar **estudios centinela**: estudios que **ya sabes** que son relevantes. Si no aparecen, la cadena tiene un hueco.
#
# **Qué vamos a hacer.** Una versión sencilla de esa idea: contar en cuántos **títulos** aparecen ciertas palabras.
#
# **Qué deberías ver.** `maize -> 22` y `coffee -> 18`.
#
# **Prueba tú:** cambia `"maize"` y `"coffee"` por otras palabras, como `"bean"` o `"livestock"`.
#
# **Ojo:** esto cuenta palabras en títulos. No comprueba que un estudio concreto esté en el corpus. Además, los títulos en español dicen "maíz" o "café", y esas formas no se cuentan al buscar en inglés.
# %%
# Cuenta cuántos títulos contienen cada palabra, sin distinguir mayúsculas.
# Cambia "maize" y "coffee" por palabras de tus estudios conocidos. Un 0 indica que no aparece en ningún título.
for (c in c("maize", "coffee")) cat(c, "->", sum(grepl(c, crudo$titulo, ignore.case = TRUE)), "\n")
# %% [md]
# ## Tu entregable
#
# Escribe aquí tus respuestas (haz doble clic en la celda para editarla):
#
# - Bloques de la cadena (población, concepto, contexto):
# - Tres estudios o términos centinela y si aparecen:
# - Un sinónimo que falta (pruébalo en la celda de abajo):
# %% [md]
# **Qué vamos a hacer.** Probar un sinónimo. Con `"drought"` (sequía) deberías ver `12 títulos contienen drought`.
#
# **Prueba tú:** cambia solo la palabra entre comillas. Deja las comillas.
#
# **Recuerda:** que una palabra aparezca no significa que la debas agregar a la cadena. Lee algunos de esos títulos y decide.
# %%
# Cambia "drought" por el sinónimo que quieras probar. Solo revisa títulos, no resúmenes.
SINONIMO <- "drought"
cat(sum(grepl(SINONIMO, crudo$titulo, ignore.case = TRUE)), "títulos contienen", SINONIMO, "\n")
# %% [md]
# ## En resumen
#
# 1. Una pregunta clara (PCC) se traduce en bloques de búsqueda: `OR` dentro de cada bloque y `AND` entre bloques.
# 2. La búsqueda se documenta: base, cadena, fecha y número de registros.
# 3. Esta primera búsqueda tiene 424 registros y todavía no está depurada ni cribada. Después de mejorar la cadena (cuaderno 1c), desde el cuaderno 2 se usa el **corpus mejorado** (797 registros).
# 4. Siempre prueba tu cadena con estudios o términos que ya conoces.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `object 'leer' not found` | No ejecutaste la primera celda de código. Ejecútala y repite. |
# | `cannot open URL` al bajar datos | Revisa tu internet y vuelve a ejecutar la primera celda. |
# | `unexpected symbol` o `unexpected string constant` | Al editar se borró una comilla, una coma o un paréntesis. Deshaz el cambio (Ctrl+Z o Cmd+Z). |
# | La celda dice que la sintaxis no es de R, o habla de Python | Cambia el entorno de ejecución a R. |
#
# **Sigue:** cuaderno 2, depurar y documentar.
