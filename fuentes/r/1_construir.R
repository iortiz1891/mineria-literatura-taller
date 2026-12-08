# %% [md]
# # 1. Construir el corpus
#
# **Para qué sirve este cuaderno.** Imagina que quieres saber qué se ha escrito sobre un tema. No basta con leer los tres primeros resultados de un buscador. Aquí vas a ver cómo se arma, de forma ordenada y repetible, el conjunto de documentos que después se revisa.
#
# **La pregunta del taller:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México?
#
# **Dos ideas de partida**
#
# - **Síntesis de evidencia:** reunir y resumir los estudios sobre una pregunta con un método escrito, para que otra persona pueda repetirlo.
# - **PCC:** una forma de partir la pregunta en tres piezas. **Población:** agricultura, pesca y sistemas alimentarios. **Concepto:** adaptación. **Contexto:** México.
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
# **Qué vamos a hacer.** Dejar listo un atajo, `leer()`, que abre las tablas del curso directo desde GitHub.
#
# **Por qué.** Sin datos no hay nada que analizar. Un archivo **CSV** es una tabla guardada como texto: filas y columnas, como una hoja de cálculo.
#
# **Qué deberías ver.** Una línea que dice `Listo` y de dónde se leen las tablas.
# %%
# dplyr (ordenar y contar tablas) y stringr (buscar en textos) ya vienen en Colab; se instalan si faltan.
for (p in c("dplyr", "stringr")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
suppressPackageStartupMessages({ library(dplyr); library(stringr) })
# Las tablas del curso están en GitHub. leer() abre una directo desde ahí: no hay que bajar ni subir
# archivos (sirve en Colab y en tu computadora). encoding = "UTF-8" conserva acentos y eñes.
BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
leer <- function(f) read.csv(paste0(BASE, f), encoding = "UTF-8", check.names = FALSE)
cat("Listo: leer() abre las tablas desde", BASE, "\n")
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
# **La búsqueda en vivo ya la hiciste en la práctica 1a.** Aquí no se consulta internet: se trabaja con la descarga congelada, para que todo el grupo vea los mismos números.
# %% [md]
# ## El corpus congelado
#
# El **corpus** es el conjunto de documentos que vas a analizar. Está **congelado**: se descargó en una fecha fija y no cambia. Así todo el grupo trabaja con lo mismo y los números se pueden repetir.
#
# Cada fila es un **registro**: la ficha de un documento (título, año, autores, resumen). No es el texto completo.
#
# **Qué vamos a hacer.** Abrir la **bitácora de búsqueda**, que anota dónde, cuándo y cuánto se encontró, y contar los registros.
#
# **Qué deberías ver.** Dos búsquedas en OpenAlex del 2026-12-02: 372 registros en inglés y 52 en español. En total, 424 registros. Debajo, cada columna del corpus con sus primeros valores: así se ve un registro por dentro.
#
# **Piensa:** ¿por qué importa anotar la fecha de una búsqueda?
# %%
# El corpus es el conjunto de documentos que se analiza. La bitácora anota dónde y cuándo se buscó.
# Verás una tabla con esas búsquedas y el total de registros (un registro = una ficha de documento).
bitacora <- leer("bitacora_busqueda.csv"); crudo <- leer("corpus_crudo.csv")
# select() elige columnas. El símbolo |> pasa la tabla a la siguiente función: "toma bitacora y elige…".
bitacora |> select(base, idioma, registros, fecha)
cat(nrow(crudo), "registros\n\n")
# glimpse() muestra cada columna del corpus con sus primeros valores: así se ve un registro por dentro.
glimpse(crudo)
# %% [md]
# ## Mirar antes de analizar
#
# **Qué vamos a hacer.** Pedirle a **bibliometrix**, el paquete de referencia para bibliometría, una tabla con la información principal del corpus: periodo, fuentes, documentos, citas, tipos de documento y autores. También una gráfica de documentos por año.
#
# **Por qué.** Estos números muestran de qué está hecho el corpus y qué problemas trae.
#
# **Qué deberías ver.**
#
# - Periodo 1971 a 2026, 274 fuentes y 424 documentos (21 registros no traen fuente).
# - Por tipo, la mayoría son artículos (`article`, 266). También hay capítulos, tesis (`dissertation`), libros e informes.
# - Una gráfica de documentos por año. La de 2026 está incompleta.
#
# **Dos renglones que no hay que leer:** *Keywords Plus (ID)* repite las palabras clave de autor, porque OpenAlex no trae otras, e *International co-authorships %* sale 0 porque el corpus no trae países de los autores.
#
# **Paciencia:** en Colab, bibliometrix tarda unos minutos en instalarse la primera vez.
#
# **Cuidado:** que haya más publicaciones en un año no demuestra que haya habido más adaptación ese año. Solo dice qué se publicó y quedó en la base.
# %%
# bibliometrix se instala solo si falta. Antes se instala poppler, una librería del sistema que
# necesita una de sus dependencias (pdftools); sin ella la instalación falla en Colab.
if (!requireNamespace("bibliometrix", quietly = TRUE)) {
  system("apt-get update -qq && apt-get install -y -qq libpoppler-cpp-dev > /dev/null")
  install.packages("bibliometrix")
}
suppressPackageStartupMessages(library(bibliometrix))
# bibliometrix usa nombres de columna cortos y fijos (AU = autores, TI = título, PY = año, SO = fuente,
# DT = tipo, DE = palabras clave, TC = citas, CR = referencias). transmute() crea la tabla con esos nombres.
M <- crudo |> transmute(AU = str_replace_all(autores, "; ", ";"), TI = titulo, PY = anio,
                        SO = na_if(fuente, ""), DT = tipo, DE = palabras_clave, ID = palabras_clave,
                        AB = resumen, TC = citas, CR = referencias, DI = doi, DB = "OPENALEX", SR = id)
# biblioAnalysis() calcula los indicadores; summary() los ordena en tablas (k = 8: los 8 primeros de cada lista).
resultados <- biblioAnalysis(M)
resumen <- summary(resultados, k = 8, pause = FALSE, verbose = FALSE)
resumen$MainInformationDF
# resultados$Years tiene el año de cada documento; table() los cuenta y barplot() dibuja las barras.
barplot(table(resultados$Years), las = 2, main = "Documentos por año (2026 incompleto)", ylab = "documentos")
# %% [md]
# **Lo que la tabla no dice.** Idiomas y registros sin resumen.
#
# **Qué deberías ver.** 349 en inglés (`en`), 72 en español (`es`) y uno en cada uno de `pt`, `ru` y `uk`; 57 registros sin resumen. El idioma del registro no es lo mismo que el idioma de la búsqueda.
#
# **Prueba tú:** mira también `resumen$MostRelSources` (fuentes con más documentos) o `resumen$MostProdAuthors` (autores con más documentos).
# %%
# count() cuenta cuántos registros hay de cada valor; sort = TRUE pone primero los más frecuentes.
crudo |> count(idioma, sort = TRUE)
# filter() deja solo las filas que cumplen la condición: aquí, las que no tienen resumen.
cat("Sin resumen:", crudo |> filter(resumen == "") |> nrow(), "\n")
# %% [md]
# ## Prueba de sensibilidad
#
# ¿Cómo sabes si tu búsqueda dejó fuera algo importante? Una forma es usar **estudios centinela**: estudios que **ya sabes** que son relevantes. Si no aparecen, la cadena tiene un hueco.
#
# **Qué vamos a hacer.** Una versión sencilla de esa idea: contar en cuántos **títulos** aparecen ciertas palabras.
#
# **Qué deberías ver.** `maize 22` y `coffee 18`.
#
# **Prueba tú:** cambia `"maize"` y `"coffee"` por otras palabras, como `"bean"` o `"livestock"`.
#
# **Ojo:** esto cuenta palabras en títulos. No comprueba que un estudio concreto esté en el corpus. Además, los títulos en español dicen "maíz" o "café", y esas formas no se cuentan al buscar en inglés.
# %%
# en_titulos() cuenta cuántos títulos contienen una palabra, sin distinguir mayúsculas.
# str_detect() responde TRUE o FALSE para cada título; sum() cuenta los TRUE.
en_titulos <- function(palabra) sum(str_detect(crudo$titulo, regex(palabra, ignore_case = TRUE)))
# Cambia "maize" y "coffee" por palabras de tus estudios conocidos. Un 0 indica que no aparece en ningún título.
sapply(c("maize", "coffee"), en_titulos)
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
cat(en_titulos(SINONIMO), "títulos contienen", SINONIMO, "\n")
# %% [md]
# ## En resumen
#
# 1. Una pregunta clara (PCC) se traduce en bloques de búsqueda: `OR` dentro de cada bloque y `AND` entre bloques.
# 2. La búsqueda se documenta: base, cadena, fecha y número de registros.
# 3. Esta primera búsqueda tiene 424 registros y todavía no está depurada ni cribada. Después de ampliar la cadena (prácticas 1b y 1c), desde el cuaderno 2 se usa la **búsqueda ampliada** (797 registros).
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
