# %% [md]
# # 2. Depurar la base completa
#
# **Qué vas a hacer, en orden** (el mismo de las diapositivas):
#
# 1. Abrir la base completa de la práctica 1: OpenAlex + Scopus, búsqueda ampliada (1172 registros).
# 2. Normalizar los títulos.
# 3. Quitar duplicados en cascada, de lo seguro a lo dudoso: mismo ID, mismo DOI, mismo título.
# 4. Marcar los tipos de documento no elegibles.
# 5. Revisar los títulos casi iguales: la máquina propone.
# 6. Confirmar a mano: tú decides.
# 7. Separar lo que pasa a cribado de lo excluido, sin borrar nada.
# 8. Llenar el diagrama de flujo.
# 9. Completar con OpenAlex los registros que solo trae Scopus.
# 10. Abrir la base congelada con la que sigue el curso: 853 registros.
# 11. Juntar los números finales en una tabla.
#
# **La regla:** nada se borra en silencio. Cada registro excluido queda con su **motivo**.
#
# **Antes de empezar: sube otra vez `scopus.csv`** (el mismo de la práctica 1) al panel de archivos de Colab: cada cuaderno abre una sesión nueva. **No lo subas a un repositorio público ni lo compartas fuera del curso.**
# %% [md]
# ## 1. Abrir la base completa
#
# Es la misma base con la que terminó la práctica 1: las dos bases, con la búsqueda ampliada, juntas en una tabla. Ahora se **depura una sola vez**: los duplicados se quitan dentro de cada base y entre las dos.
#
# **Qué deberías ver.** `OpenAlex 797` y `Scopus 375`: **1172 registros identificados**.
#
# El archivo de Scopus trae ID, DOI, título, año, revista y tipo de documento, pero **no** resumen.
# %%
# Un paquete es un conjunto de funciones extra. Se instala solo si falta.
#   dplyr ordena y agrega columnas; stringr trabaja con texto; stringdist mide qué tan parecidos son dos textos.
for (p in c("dplyr", "stringr", "stringdist")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
suppressPackageStartupMessages({ library(dplyr); library(stringr); library(stringdist) })
BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
# Las mismas líneas de la práctica 1: cada base con los mismos nombres de columna, una debajo de la otra.
openalex <- read.csv(paste0(BASE, "corpus_mejorado_crudo.csv")) |>
  transmute(base = "OpenAlex", id, doi = str_remove(doi, "https://doi.org/"), titulo, anio, tipo, resumen, citas)
scopus <- read.csv("scopus.csv", check.names = FALSE) |> filter(Busqueda == "ampliada") |>
  transmute(base = "Scopus", id = EID, doi = DOI, titulo = Title, anio = Year, tipo = str_to_lower(str_replace_all(Tipo, " ", "-")), resumen = "")
juntos <- bind_rows(openalex, scopus) |> mutate(doi = str_to_lower(doi))
count(juntos, base)
cat("Registros identificados:", nrow(juntos), "\n")
# %% [md]
# ## 2. Normalizar los títulos
#
# Para saber si dos títulos son iguales hay que escribirlos de la misma forma: minúsculas, sin acentos y sin signos. A eso se le llama **normalizar**.
#
# **Qué deberías ver.** Dos títulos escritos distinto que quedan iguales: `maiz y sequia en mexico`.
# %%
# normalizar() hace cuatro pasos, uno por línea:
normalizar <- function(x) x |>
  str_to_lower() |>                                  # 1. todo en minúsculas
  stringi::stri_trans_general("Latin-ASCII") |>      # 2. quita acentos: "í" pasa a "i"
  str_replace_all("[^a-z0-9]+", " ") |>              # 3. lo que no es letra o número pasa a espacio
  str_trim()                                         # 4. quita espacios de las orillas
# c(): junta valores en un vector. stri_trans_general("Latin-ASCII"): pasa letras con acento a su forma simple.
normalizar(c("Maíz y sequía en México.", "MAIZ Y SEQUIA EN MEXICO"))
# %% [md]
# ## 3. Duplicados en cascada
#
# Un **duplicado** es el mismo documento registrado más de una vez. Se reconoce por tres pistas, de la más segura a la menos:
#
# 1. el mismo **ID**: sale en dos búsquedas de la misma base (la de inglés y la de español);
# 2. el mismo **DOI** (código único de una publicación): sale en las dos bases;
# 3. el mismo **título normalizado** (solo títulos de más de 20 caracteres: "Introducción" no basta).
#
# **¿Cuál se queda?** La tabla se ordena para que el registro **más completo** vaya primero: OpenAlex (trae resumen), luego con resumen, con DOI y con más citas. De cada grupo de repetidos se conserva el primero y se marcan los demás.
#
# **Qué deberías ver.**
#
# | base | motivo | n |
# |---|---|---|
# | OpenAlex | (vacío: sigue) | 772 |
# | OpenAlex | duplicado: mismo ID | 10 |
# | OpenAlex | duplicado: mismo título | 15 |
# | Scopus | (vacío: sigue) | 118 |
# | Scopus | duplicado: mismo DOI | 251 |
# | Scopus | duplicado: mismo ID | 1 |
# | Scopus | duplicado: mismo título | 5 |
#
# Casi todo lo de Scopus ya estaba en OpenAlex (256 de 375): sale por DOI o por título. Quedan **118 que solo trae Scopus**.
# %%
# arrange() ordena: primero OpenAlex, luego con resumen, con DOI y más citas (en empate, por ID). desc(): de mayor a menor.
# mutate() agrega dos columnas: t (título normalizado) y motivo.
# case_when() revisa las condiciones en orden y anota el primer motivo que se cumple; .default: lo que queda si ninguna se cumple.
# nchar(): cuántos caracteres tiene el texto.
# duplicated() es TRUE cuando el valor ya apareció más arriba en la tabla.
d <- juntos |>
  arrange(base != "OpenAlex", desc(resumen != ""), desc(doi != ""), desc(citas), id) |>
  mutate(t = normalizar(titulo),
         motivo = case_when(
           duplicated(id)                ~ "duplicado: mismo ID",
           doi != "" & duplicated(doi)   ~ "duplicado: mismo DOI",
           nchar(t) > 20 & duplicated(t) ~ "duplicado: mismo título",
           .default = ""))                # "" = sigue en el corpus
count(d, base, motivo)
# %% [md]
# ## 4. Tipos de documento no elegibles
#
# Los **criterios de elegibilidad** dicen qué entra y qué no. Aquí se marcan tipos que no son estudios: evaluaciones por pares (`peer-review`), reseñas de libros, conjuntos de datos y registros de estudios. Aplica a las dos bases: el tipo de Scopus se escribió igual que el de OpenAlex (`conference-paper`, `book-chapter`).
#
# **Qué deberías ver.** Una fila nueva: `tipo de documento no elegible`, 16.
#
# **Piensa:** ¿excluirías las tesis? ¿Qué podrías perder si lo haces?
# %%
# Puedes agregar o quitar tipos de esta lista según tus criterios de elegibilidad.
NO_ELEGIBLES <- c("peer-review", "book-review", "dataset", "study-registration")
# if_else(condición, si sí, si no). x %in% lista: TRUE si x está en la lista.
d <- d |> mutate(motivo = if_else(motivo == "" & tipo %in% NO_ELEGIBLES, "tipo de documento no elegible", motivo))
count(d, motivo)
# %% [md]
# ## 5. Títulos casi iguales: la máquina propone
#
# A veces dos registros del mismo trabajo tienen títulos **casi** iguales.
#
# **Cómo se mide el parecido.** Se cuenta cuántas letras hay que cambiar, agregar o quitar para pasar de un título al otro (**distancia de Levenshtein**) y se divide entre el largo del título más largo:
#
# similitud = 1 − cambios ÷ largo del título más largo
#
# De "maiz" a "maices" hay 3 cambios: 1 − 3 ÷ 6 = **0.5**. Títulos iguales dan 1.
#
# **Qué vamos a hacer.** Comparar todos los títulos que siguen y proponer los pares con similitud mayor que 0.8 y a lo más un año de diferencia.
#
# **Qué deberías ver.** Cinco pares, y ninguno es obvio:
#
# - dos de OpenAlex terminan en "Part 2" y "Part 1": dos partes de la misma obra;
# - dos de OpenAlex empiezan con "impacto del cambio climatico sobre cultivos relevantes": el mismo documento con títulos un poco distintos;
# - tres registros de Scopus son los volúmenes 1, 2 y 3 de las memorias de un mismo congreso (salen tres pares).
#
# La máquina solo propone. Una persona revisa cada par y decide.
# %%
UMBRAL <- 0.8
# Se comparan solo los registros que siguen y tienen títulos de más de 20 caracteres.
candidatos <- d |> filter(motivo == "", nchar(t) > 20)
# stringsimmatrix() calcula la similitud de cada título con todos los demás: una tabla de títulos × títulos.
S <- stringsimmatrix(candidatos$t, method = "lv")   # "lv" = Levenshtein
S[lower.tri(S, diag = TRUE)] <- 0                   # lower.tri(): mitad inferior; diag = TRUE incluye la diagonal. Así cada par sale una vez
# which(..., arr.ind = TRUE) da la fila y la columna de cada par que pasa el umbral.
pos <- which(S > UMBRAL, arr.ind = TRUE)
# round(x, 3): redondea a 3 decimales. abs(): valor absoluto. str_trunc(x, 60): corta el texto a 60 caracteres.
pares <- tibble(conserva          = candidatos$id[pos[, 1]],   # el primero es el más completo
                posible_duplicado = candidatos$id[pos[, 2]],
                similitud         = round(S[pos], 3),
                dif_anios         = abs(candidatos$anio[pos[, 1]] - candidatos$anio[pos[, 2]]),
                titulo_1          = str_trunc(candidatos$t[pos[, 1]], 60),
                titulo_2          = str_trunc(candidatos$t[pos[, 2]], 60)) |>
  filter(dif_anios <= 1)
as.data.frame(pares)
# %% [md]
# ## 6. Confirmar a mano
#
# **Qué vamos a hacer.** Escribir en `CONFIRMADOS` solo los registros que tú consideres el mismo documento que su pareja. En el curso se confirmaron cuatro, y de cada grupo se conserva uno: "Part 1" (se queda "Part 2"), el título más corto de "impacto del cambio climático sobre cultivos" y los volúmenes 2 y 3 del congreso (se queda el 1). Los de OpenAlex se pueden revisar en `https://openalex.org/` seguido del ID.
#
# **Un fallo a la vista.** En la misma celda se marca el "título vacío tras normalizar": un artículo con título en ucraniano. `normalizar()` solo conoce el alfabeto latino y borra las demás letras. Se deja marcado para que lo veas; en tu revisión, recupéralo o exclúyelo con un motivo real.
#
# **Qué deberías ver.** Dos filas nuevas en el conteo: `duplicado: título casi igual` (4) y `título vacío tras normalizar` (1).
# %%
# Escribe aquí SOLO los IDs que confirmes. Cada ID va entre comillas: c("W1", "W2").
CONFIRMADOS <- c("W4213360171", "W7203592623", "2-s2.0-84890684959", "2-s2.0-84890694490")
d <- d |> mutate(motivo = case_when(
  motivo != ""          ~ motivo,                              # los que ya tenían motivo, igual
  id %in% CONFIRMADOS   ~ "duplicado: título casi igual",
  t == ""               ~ "título vacío tras normalizar",      # el fallo del método
  .default = ""))
count(d, motivo)
# %% [md]
# ## 7. Separar sin borrar
#
# **Trazabilidad:** la tabla original no se edita. Se divide en dos: lo que pasa a **cribado** y lo excluido, con su motivo. Las dos deben sumar lo identificado; si no, algo se perdió.
#
# **Qué deberías ver.**
#
# ```
# A cribado: 869 | excluidos: 303 | total: 1172
# ```
#
# y, de los 869, cuántos vienen de cada base: **753 de OpenAlex y 116 solo de Scopus**.
#
# Los archivos `corpus_limpio.csv` y `excluidos.csv` aparecen en el panel de archivos de Colab.
# %%
# filter() se queda con las filas que cumplen la condición; select(-t, -motivo) quita las columnas de trabajo.
limpio    <- d |> filter(motivo == "") |> select(-t, -motivo)
excluidos <- d |> filter(motivo != "") |> select(base, id, titulo, motivo)
cat("A cribado:", nrow(limpio), "| excluidos:", nrow(excluidos), "| total:", nrow(limpio) + nrow(excluidos), "\n")
stopifnot(nrow(limpio) + nrow(excluidos) == nrow(juntos))   # stopifnot(): da error si no se cumple; aquí, que nada se perdió
count(limpio, base)
# write.csv(): guarda la tabla en un archivo; row.names = FALSE no agrega una columna con el número de fila.
write.csv(limpio, "corpus_limpio.csv", row.names = FALSE)
write.csv(excluidos, "excluidos.csv", row.names = FALSE)
# %% [md]
# ## 8. El diagrama de flujo
#
# El **diagrama de flujo** (PRISMA o ROSES) muestra cuántos registros entran y salen en cada paso. Se llena desde el primer día.
#
# **Qué deberías ver.** Los números para tu diagrama y cuántos de los que pasan no tienen resumen: **219** (103 de OpenAlex y los 116 de Scopus, que vienen sin resumen). La falta de resumen **no** es motivo de exclusión: esos se criban por título.
#
# Los 116 de Scopus llegan sin resumen, sin autores y sin referencias. Con eso no se puede cribar bien ni hacer bibliometría: el paso 9 los completa.
# %%
cat("Identificados:", nrow(juntos), "(OpenAlex", sum(juntos$base == "OpenAlex"), "+ Scopus", sum(juntos$base == "Scopus"), ")\n")
cat("Excluidos antes del cribado:", nrow(excluidos), "\n")
cat("A cribado:", nrow(limpio), "\n")
cat("A cribado sin resumen:", sum(limpio$resumen == ""), "\n")
# %% [md]
# ## 9. Completar lo que solo trae Scopus
#
# A los 116 de Scopus les falta el resumen, los autores, las palabras clave y las referencias. Muchos **sí** están en OpenAlex, aunque la búsqueda de OpenAlex no los encontró: el DOI sirve de llave para pedirlos uno por uno.
#
# Necesitas tu clave de OpenAlex otra vez (cada cuaderno abre una sesión nueva). Al ejecutar la celda aparece un recuadro: pega la clave y presiona Enter.
#
# **Qué deberías ver.** Cuántos de los 116 tienen DOI (**98**) y cuántos encontró OpenAlex (**97**), con su resumen y sus referencias.
# %%
if (!requireNamespace("openalexR", quietly = TRUE)) install.packages("openalexR")
suppressPackageStartupMessages(library(openalexR))
options(openalexR.apikey = readline("Pega tu clave de OpenAlex y presiona Enter: "))
solo_scopus <- limpio |> filter(base == "Scopus", doi != "")
cat("De Scopus a cribado:", sum(limpio$base == "Scopus"), "| con DOI:", nrow(solo_scopus), "\n")
# oa_fetch(doi = ...): pide a OpenAlex los documentos de una lista de DOI, en lotes.
completados <- oa_fetch(entity = "works", doi = solo_scopus$doi, verbose = FALSE)
cat("Encontrados en OpenAlex:", nrow(completados), "| con resumen:", sum(!is.na(completados$abstract)), "\n")
completados |> select(id, title, publication_year, type, language) |> head()
# %% [md]
# ## 10. La base depurada y completada
#
# Todavía **no** se criba: aquí solo se ve la base que entra al cribado, ya completa. El curso usa una **copia congelada**: los 753 de OpenAlex más los registros de Scopus que se completaron con OpenAlex. En la copia, además del DOI, se buscó por título exacto: se completaron **100**. Los otros **16** no están en OpenAlex y se quedan fuera del repositorio, porque los registros de Scopus no se pueden publicar. En tu propia revisión, esos 16 siguen con lo que trae Scopus.
#
# La columna `busqueda` dice de dónde viene cada registro: `en` y `es` son las búsquedas de OpenAlex; `scopus`, los completados.
#
# **Qué deberías ver.** `en 653`, `es 100` y `scopus 100`: **853 registros**, y cuántos de cada origen traen resumen, autores y referencias. Los de Scopus ya no llegan vacíos.
# %%
corpus <- read.csv(paste0(BASE, "corpus_limpio.csv"))
lleno <- function(x) !is.na(x) & x != ""   # TRUE si la celda tiene algo
# summarise(): una fila por grupo con los conteos que le pidas.
corpus |> group_by(busqueda) |>
  summarise(registros = n(), con_resumen = sum(lleno(resumen)), con_autores = sum(lleno(autores)), con_referencias = sum(lleno(referencias)))
cat("Registros en la base depurada y completada:", nrow(corpus), "\n")
# %% [md]
# Así se ven los que vinieron de Scopus, ya con los datos de OpenAlex.
# %%
corpus |> filter(busqueda == "scopus") |> select(id, titulo, anio, tipo, idioma) |> head()
# %% [md]
# ## 11. Los números finales
#
# **Qué vamos a hacer.** Juntar en una tabla todos los conteos de la práctica, del primero al último. Son los números del diagrama de flujo.
#
# **Qué deberías ver.**
#
# | paso | registros |
# |---|---|
# | Identificados | 1172 |
# | Excluidos antes del cribado | 303 |
# | Pasan a cribado | 869 |
# | De OpenAlex | 753 |
# | Solo de Scopus | 116 |
# | Solo de Scopus completados con OpenAlex | 100 |
# | Solo de Scopus que quedan fuera del repositorio | 16 |
# | Base final del curso | 853 |
#
# Y debajo, los 303 excluidos por motivo.
# %%
# tibble(): arma una tabla columna por columna.
finales <- tibble(
  paso = c("Identificados", "Excluidos antes del cribado", "Pasan a cribado",
           "De OpenAlex", "Solo de Scopus", "Solo de Scopus completados con OpenAlex",
           "Solo de Scopus que quedan fuera del repositorio", "Base final del curso"),
  registros = c(nrow(juntos), nrow(excluidos), nrow(limpio),
                sum(limpio$base == "OpenAlex"), sum(limpio$base == "Scopus"), sum(corpus$busqueda == "scopus"),
                sum(limpio$base == "Scopus") - sum(corpus$busqueda == "scopus"), nrow(corpus)))
as.data.frame(finales)
count(excluidos, motivo)
# %% [md]
# ## En resumen
#
# 1. Primero se juntan todas las bases; después se depura una sola vez.
# 2. Los duplicados se quitan en cascada: ID, DOI y título exactos los decide la máquina; los casi iguales, una persona.
# 3. Nada se borra: cada excluido tiene su motivo y limpio + excluidos = identificados.
# 4. Todo método de limpieza falla en algo. Revisa lo excluido.
# 5. Los números van al diagrama de flujo: la tabla del paso 11 los junta.
# 6. Lo que falta en una base se completa con otra, usando el DOI como llave.
#
# **Errores comunes**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `cannot open file 'scopus.csv'` | Sube el archivo al panel de archivos de Colab, con ese nombre exacto. |
# | Error de OpenAlex con `{email}` o `429` | Falta tu clave o no la pegaste bien. Ejecuta otra vez la celda del paso 9. |
# | `object 'd' not found` o `could not find function "normalizar"` | Ejecuta desde la primera celda. |
# | Cambiaste el umbral y los números ya no coinciden | Es esperable. Regresa a `0.8` y ejecuta **todo** desde arriba. |
# | Agregaste un ID a `CONFIRMADOS` y hay error | Cada ID va entre comillas y separado por comas: `c("W1", "W2")`. |
