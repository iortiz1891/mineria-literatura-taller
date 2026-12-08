# %% [md]
# # 2. Depurar y documentar
#
# **Para qué sirve.** Los resultados de una búsqueda llegan "sucios": hay documentos repetidos y cosas que no son estudios. Antes de leerlos hay que limpiarlos, y dejar por escrito qué se quitó.
#
# **La regla de este cuaderno:** nada se borra en silencio. Cada registro excluido queda con su **motivo**.
#
# **Dónde estamos en la revisión**
#
# 1. Buscar → **2. Depurar (este cuaderno)** → 3. Cribar → 4 a 6. Describir y relacionar → 7. Mapa de evidencia
#
# **Qué corpus se usa.** La **búsqueda ampliada**, con las cadenas ampliadas en inglés y español: 797 registros (`corpus_mejorado_crudo.csv`). Los cuadernos 1 y 1c usan la primera búsqueda (424).
#
# **Qué tendrás al final:** una tabla limpia, una tabla de excluidos con su motivo y los tres números de tu **diagrama de flujo** (el esquema que muestra cuántos documentos entran y salen en cada paso).
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, celda por celda y en orden.
# %% [md]
# ## 1. Abrir el corpus
#
# **Qué vamos a hacer.** Cargar los paquetes y abrir la tabla de la búsqueda ampliada desde el repositorio del curso.
#
# - `dplyr` ordena, filtra y agrega columnas a una tabla.
# - `stringr` trabaja con texto.
# - `stringdist` mide qué tan parecidos son dos textos.
#
# **Qué deberías ver.** `797 registros identificados` y cuántos hay de cada tipo de documento.
# %%
# Un paquete es un conjunto de funciones extra. Se instala solo si falta.
for (p in c("dplyr", "stringr", "stringdist")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
suppressPackageStartupMessages({ library(dplyr); library(stringr); library(stringdist) })
BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
crudo <- read.csv(paste0(BASE, "corpus_mejorado_crudo.csv"), encoding = "UTF-8")
cat(nrow(crudo), "registros identificados\n")
# count() cuenta cuántos registros hay de cada valor; sort = TRUE los ordena de mayor a menor.
count(crudo, tipo, sort = TRUE)
# %% [md]
# ## 2. Normalizar títulos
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
normalizar(c("Maíz y sequía en México.", "MAIZ Y SEQUIA EN MEXICO"))
# %% [md]
# ## 3. Duplicados exactos
#
# Un **duplicado** es el mismo documento registrado más de una vez. Si no se quita, lo leerás y lo contarás dos veces.
#
# Hay tres pistas para reconocerlo:
#
# - el mismo **ID** (el identificador del registro en OpenAlex);
# - el mismo **DOI** (un código único y permanente de una publicación);
# - el mismo **título normalizado** (solo títulos de más de 20 caracteres: "Introducción" no basta para decir que dos documentos son el mismo).
#
# **¿Cuál se queda?** Antes de marcar, la tabla se ordena para que el registro **más completo** vaya primero: con resumen, con DOI y con más citas. Así, de cada grupo de repetidos se conserva el primero y se marcan los demás.
#
# **Qué deberías ver.**
#
# | motivo | n |
# |---|---|
# | (vacío: sigue en el corpus) | 772 |
# | duplicado: mismo ID | 10 |
# | duplicado: mismo título | 15 |
#
# Ningún registro aparece como "mismo DOI".
# %%
# arrange() ordena: desc() pone primero los que tienen resumen, luego los que tienen DOI y luego los más citados
# (en empate, por ID, para que el resultado sea siempre el mismo).
# mutate() agrega dos columnas: t (título normalizado) y motivo.
# case_when() revisa las condiciones en orden y anota el primer motivo que se cumple.
# duplicated() es TRUE cuando el valor ya apareció más arriba en la tabla.
d <- crudo |>
  arrange(desc(resumen != ""), desc(doi != ""), desc(citas), id) |>
  mutate(t = normalizar(titulo),
         motivo = case_when(
           duplicated(id)                ~ "duplicado: mismo ID",
           doi != "" & duplicated(doi)   ~ "duplicado: mismo DOI",
           nchar(t) > 20 & duplicated(t) ~ "duplicado: mismo título",
           .default = ""))                # "" = no se excluye
count(d, motivo)
# %% [md]
# ## 4. Tipos de documento no elegibles
#
# Los **criterios de elegibilidad** dicen qué entra y qué no en tu revisión. Aquí se marcan tipos de documento que no son estudios: evaluaciones por pares (`peer-review`), reseñas de libros, conjuntos de datos y registros de estudios.
#
# **Qué deberías ver.** Una fila nueva: `tipo de documento no elegible`, 16.
#
# **Piensa:** ¿excluirías las tesis? ¿Qué podrías perder si lo haces?
# %%
# Puedes agregar o quitar tipos de esta lista según tus criterios de elegibilidad.
NO_ELEGIBLES <- c("peer-review", "book-review", "dataset", "study-registration")
# if_else(): si el registro aún no tiene motivo y su tipo está en la lista, se anota el motivo; si no, se deja como estaba.
d <- d |> mutate(motivo = if_else(motivo == "" & tipo %in% NO_ELEGIBLES, "tipo de documento no elegible", motivo))
count(d, motivo)
# %% [md]
# ## 5. Duplicados difusos: la máquina propone, tú decides
#
# A veces dos registros del mismo trabajo tienen títulos **casi** iguales. A eso le llamamos **duplicado difuso**.
#
# **Cómo se mide el parecido.** Se cuenta cuántas letras hay que cambiar, agregar o quitar para pasar de un título al otro (la **distancia de Levenshtein**). Ejemplo: de "maiz" a "maices" hay 3 cambios (la z por c, y agregar e y s). Luego se divide entre el largo del título más largo y se resta de 1:
#
# similitud = 1 − cambios ÷ largo del título más largo
#
# Para "maiz" y "maices": 1 − 3 ÷ 6 = **0.5**. Títulos iguales dan 1; muy distintos, cerca de 0.
#
# **Qué vamos a hacer.** Comparar todos los títulos que siguen en el corpus y proponer los pares con similitud mayor que 0.8 y a lo más un año de diferencia. Puede tardar unos segundos.
#
# **Qué deberías ver.** Dos pares. La tabla muestra solo los primeros 60 caracteres de cada título.
#
# - `W4212916421` y `W4213360171`, similitud 0.977: los títulos terminan en "Part 2" y "Part 1". **No** son duplicados, son dos partes distintas.
# - `W7198851433` y `W7203592623`, similitud 0.867: empiezan con "impacto del cambio climatico sobre cultivos relevantes". Este sí es un duplicado.
#
# El par más parecido es el que **no** se debe quitar. Por eso una persona confirma cada par.
#
# **Prueba tú:** cambia `0.8` por `0.7` y mira si aparecen más pares. Parecido no es lo mismo que duplicado. Regresa a `0.8` antes de seguir.
# %%
UMBRAL <- 0.8
# Se comparan solo los registros que siguen en el corpus y tienen títulos de más de 20 caracteres.
candidatos <- d |> filter(motivo == "", nchar(t) > 20)
# stringsimmatrix() calcula la similitud de cada título con todos los demás: una tabla de títulos × títulos.
S <- stringsimmatrix(candidatos$t, method = "lv")   # "lv" = Levenshtein
S[lower.tri(S, diag = TRUE)] <- 0                   # cada par se cuenta una sola vez (y no contra sí mismo)
# which(..., arr.ind = TRUE) da la fila y la columna de cada par que pasa el umbral.
pos <- which(S > UMBRAL, arr.ind = TRUE)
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
# **Qué vamos a hacer.** Escribir en `CONFIRMADOS` solo los registros que tú consideres el mismo documento que su pareja.
#
# **Por qué.** Dos informes pueden tener títulos casi iguales y ser distintos, por ejemplo dos partes o dos años de la misma serie. Esa decisión es de una persona.
#
# El ID anotado se revisó al preparar el curso por título, año y repositorio. Compruébalo: abre `https://openalex.org/` seguido del ID.
#
# **Un fallo a la vista.** En la misma celda se marca el "título vacío tras normalizar". Ahí cae un artículo con título en ucraniano: `normalizar()` solo conoce el alfabeto latino y borra las demás letras, así que el título queda vacío. Se deja marcado para que lo veas. En tu revisión, recupéralo o exclúyelo con un motivo real.
#
# **Qué deberías ver.** Primero, el par que queda sin confirmar ("Part 2" y "Part 1"), a propósito. Después, el conteo con dos filas nuevas: `duplicado: título casi igual` (1) y `título vacío tras normalizar` (1).
# %%
# Escribe aquí SOLO los IDs que confirmes después de leer la tabla. Cada ID va entre comillas: c("W1", "W2").
CONFIRMADOS <- c("W7203592623")
pares |> filter(!posible_duplicado %in% CONFIRMADOS) |> select(conserva, posible_duplicado, similitud)   # sin confirmar
d <- d |> mutate(motivo = case_when(
  motivo != ""          ~ motivo,                              # los que ya tenían motivo, igual
  id %in% CONFIRMADOS   ~ "duplicado: título casi igual",
  t == ""               ~ "título vacío tras normalizar",      # el fallo del método
  .default = ""))
count(d, motivo)
# %% [md]
# ## 7. Separar y guardar
#
# **Qué vamos a hacer.** Dividir la tabla en dos: lo que pasa a **cribado** (decidir qué estudios se incluyen) y lo excluido, con su motivo. Luego guardar las dos.
#
# **Qué deberías ver.** Los dos tamaños, que suman 797, y cuántos de los que pasan no tienen resumen:
#
# ```
# A cribado: 754 | excluidos: 43 | total: 797
# A cribado sin resumen: 103
# ```
#
# Los archivos `corpus_limpio.csv` y `excluidos.csv` aparecen en el panel de archivos de Colab (ícono de carpeta). Los cuadernos siguientes leen la copia de `corpus_limpio.csv` que está en el repositorio, **no** la que acabas de crear: si cambias algo aquí, no se reflejará allá.
# %%
# filter() se queda con las filas que cumplen la condición; select(-t, -motivo) quita las columnas de trabajo.
limpio    <- d |> filter(motivo == "") |> select(-t, -motivo)
excluidos <- d |> filter(motivo != "") |> select(id, titulo, motivo)
cat("A cribado:", nrow(limpio), "| excluidos:", nrow(excluidos), "| total:", nrow(limpio) + nrow(excluidos), "\n")
cat("A cribado sin resumen:", sum(limpio$resumen == ""), "\n")
write.csv(limpio, "corpus_limpio.csv", row.names = FALSE)
write.csv(excluidos, "excluidos.csv", row.names = FALSE)
# %% [md]
# ## Tu entregable: el diagrama de flujo
#
# Copia estos tres números en tu cuaderno de trabajo: identificados **797**, excluidos antes del cribado **43**, a cribado **754**.
#
# **Piensa:** alguien lee tu revisión y pregunta por un estudio que no aparece. ¿En qué archivo lo buscarías?
# %% [md]
# ## En resumen
#
# 1. Depurar es quitar repetidos y documentos no elegibles, dejando el motivo de cada uno.
# 2. Las reglas exactas se automatizan; los casos parecidos los decide una persona.
# 3. Todo método de limpieza falla en algo. Revisa lo excluido.
# 4. Los números de este paso van en el diagrama de flujo.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `object 'd' not found` o `could not find function "normalizar"` | Ejecuta desde la primera celda. |
# | Cambiaste el umbral y los números ya no coinciden | Es esperable. Regresa a `0.8` y ejecuta **todo** desde arriba. |
# | Agregaste un ID a `CONFIRMADOS` y hay error | Cada ID va entre comillas y separado por comas: `c("W1", "W2")`. |
