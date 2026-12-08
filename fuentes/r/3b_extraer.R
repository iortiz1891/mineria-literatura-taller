# %% [md]
# # 3b. Extraer datos de los estudios incluidos
#
# **Para qué sirve.** Cribar dice qué estudios entran. **Extraer** dice qué dice cada uno: de cada estudio incluido se llena la misma **ficha**, una fila por estudio y las mismas columnas para todos. Con esa tabla se hace el mapa de evidencia de la práctica 7.
#
# **Qué tendrás al final:** tu ficha de 5 estudios, cuánto coincide con la del modelo y una mirada a la ficha completa de los 478 incluidos.
#
# **Advertencia importante.** La ficha del curso (`extraccion_modelo.csv`) la llenó un modelo de lenguaje (Claude) para los 478 incluidos, leyendo solo título y resumen, con los campos y categorías del paso 1. **No está validada por personas.** En una revisión real se extrae del texto completo y lo revisa otra persona.
# %% [md]
# **Qué vamos a hacer.** Bajar los datos y abrir el corpus y la ficha del modelo.
#
# **Qué deberías ver.** `Estudios en la ficha: 478`.
# %%
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora).
# Si no existe la carpeta "datos", se crea y se bajan solo los archivos que usa esta práctica.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("corpus_limpio.csv", "extraccion_modelo.csv"))
    if (!file.exists(file.path("datos", archivo)))   # solo baja lo que falta
      download.file(paste0(BASE, archivo), file.path("datos", archivo), mode = "wb", quiet = TRUE)
}
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
leer <- function(f) read.csv(file.path(DATOS, f), encoding = "UTF-8", fileEncoding = "UTF-8-BOM")
corpus <- leer("corpus_limpio.csv")
ficha  <- leer("extraccion_modelo.csv")
cat("Estudios en la ficha:", nrow(ficha), "\n")
# %% [md]
# ## 1. El libro de códigos
#
# El **libro de códigos** dice qué campos tiene la ficha y qué categorías vale usar en cada uno. Se escribe **antes** de extraer y se reporta con la revisión.
#
# | Campo | Qué anota | ¿Cuántas categorías? |
# |---|---|---|
# | sistema | el sistema productivo | una o varias |
# | respuesta | el tipo de adaptación que estudia | una o varias |
# | tipo_estudio | cómo se hizo el estudio | una |
# | escala | de qué tamaño es el lugar estudiado | una |
#
# La ficha del curso trae además `region` (el estado de México o "nacional"). Aquí no se usa: es texto libre y no se compara fácil.
#
# Ojo con una categoría: **"vulnerabilidad/percepción (sin respuesta concreta)"** es para estudios que miden riesgo o lo que la gente percibe, pero no evalúan ninguna medida de adaptación.
#
# **Qué deberías ver.** Las categorías de cada campo, numeradas. Usarás esos números en el paso 2.
# %%
# list(): guarda varias listas con nombre. Cada campo tiene sus categorías, en orden.
LIBRO <- list(
  sistema      = c("maíz/milpa", "café", "otros cultivos", "agricultura en general", "ganadería",
                   "pesca/acuicultura", "agua/riego", "sistema alimentario"),
  respuesta    = c("manejo y tecnología", "variedades/diversidad", "conocimiento local/tradicional",
                   "política y gobernanza", "migración/medios de vida", "finanzas/seguros",
                   "vulnerabilidad/percepción (sin respuesta concreta)"),
  tipo_estudio = c("empírico cuantitativo", "empírico cualitativo", "mixto", "modelación", "revisión", "otro"),
  escala       = c("local/comunidad", "regional/estatal", "nacional", "multinacional"))
for (campo in names(LIBRO)) {
  cat("\n", campo, "\n", sep = "")
  cat(sprintf("  %d = %s\n", seq_along(LIBRO[[campo]]), LIBRO[[campo]]), sep = "")
}
# %% [md]
# ## 2. Piloto: extraer 5 estudios a mano
#
# Un **piloto** es probar la ficha con pocos estudios antes de llenarla para todos. Sirve para ver qué categorías se entienden distinto.
#
# **Qué hacer.**
#
# 1. Ejecuta la celda de abajo: muestra 5 estudios incluidos, los mismos para toda la sala.
# 2. Lee cada uno y, sin hablar, elige **una** categoría por campo: la principal. Anota su número del paso 1.
#
# **Qué deberías ver.** 5 títulos, cada uno con su resumen completo.
#
# **Ojo con el [4].** Su resumen no corresponde al título: habla de la reconstrucción de Chiapas tras un desastre, no de café. Es un error de OpenAlex. ¿Qué anotas cuando el texto no dice lo que necesitas?
# %%
# Los 5 estudios del piloto: elegidos a mano para que haya cultivos, pesca, español e inglés.
PILOTO <- c("W3170306847", "W2605040973", "W3130105001", "W1952183208", "W7163341438")
piloto <- corpus[match(PILOTO, corpus$id), c("id", "titulo", "anio", "resumen")]
for (i in seq_len(nrow(piloto))) {
  # strwrap(): corta el texto en líneas de 90 caracteres para que no se salga de la pantalla.
  cat("\n", strrep("─", 90), "\n", sep = "")
  cat(strwrap(sprintf("[%d] %s (%s)", i, piloto$titulo[i], piloto$anio[i]), 90, exdent = 5), sep = "\n")
  cat(strwrap(gsub("\\s+", " ", piloto$resumen[i]), 90, indent = 5, exdent = 5), sep = "\n")
}
# %% [md]
# ## 3. Comparar tu ficha con la del modelo
#
# **Tu decisión.** Escribe tus números en `MI_FICHA`: una lista por campo, con 5 números, uno por estudio y en orden.
#
# Se cuenta que **coinciden** si tu categoría está entre las que anotó el modelo (el modelo pudo anotar varias).
#
# **Qué deberías ver.**
#
# - Mientras falten números: cuántos llevas en cada campo.
# - Con la ficha completa: tu ficha y la del modelo lado a lado, y cuántos de 5 coinciden en cada campo.
#
# **Piensa:** ¿en qué campo coinciden menos? ¿Es culpa de quien lee o de cómo está definida la categoría? Y en el [4]: el modelo anotó café, política, cualitativo y multinacional. ¿Lo sacó del resumen o lo infirió del título?
# %%
MI_FICHA <- list(
  sistema      = c(),   # 5 números del paso 1; por ejemplo c(1, 6, 4, 2, 1)
  respuesta    = c(),
  tipo_estudio = c(),
  escala       = c())
# coincide(): TRUE si tu categoría está entre las del modelo (separadas por "; ").
coincide <- function(mia, del_modelo) mia %in% strsplit(del_modelo, "; ")[[1]]
del_modelo <- ficha[match(PILOTO, ficha$id), ]
listo <- all(sapply(names(LIBRO), function(k) length(MI_FICHA[[k]]) == 5 && all(MI_FICHA[[k]] %in% seq_along(LIBRO[[k]]))))
if (listo) {
  for (k in names(LIBRO)) {
    mia <- LIBRO[[k]][MI_FICHA[[k]]]                     # de número a categoría
    si  <- mapply(coincide, mia, del_modelo[[k]])
    cat("\n", k, ": coinciden ", sum(si), " de 5\n", sep = "")
    print(data.frame(estudio = 1:5, yo = mia, modelo = del_modelo[[k]], coincide = si), row.names = FALSE)
  }
} else cat("Llevas", paste(sapply(MI_FICHA, length), collapse = ", "), "de 5 números en sistema, respuesta, tipo_estudio y escala.\n")
# %% [md]
# ## 4. Extraer con un modelo de lenguaje
#
# Para extraer con un modelo se usa un prompt con la misma anatomía que el de cribado, con tres cambios:
#
# - pide los campos y solo las categorías del libro de códigos;
# - pide, para cada campo, la **frase del texto que lo respalda** (la cita), para que una persona la pueda comprobar;
# - prohíbe inferir: si el texto no lo dice, "no indicado".
#
# La respuesta se pide en **JSON**, un formato de texto con pares `"campo": "valor"` que R convierte en tabla.
#
# **De dónde salió la ficha del curso.** La llenó Claude con título y resumen, con estos mismos campos y categorías. Pero **no** se hizo con esta celda y **no** guardó citas. El prompt de abajo pide además las citas: es lo que recomienda la diapositiva «Un prompt para extraer, parte por parte».
#
# Se envía por API: necesita **tu clave** y **puede tener costo**. Hoy no hace falta: con `USAR_API <- FALSE` solo se ve el prompt.
#
# **Qué deberías ver.** El prompt armado para el primer estudio del piloto.
# %%
MODELO <- "claude-haiku-5-5"
# Las categorías salen del libro de códigos del paso 1, para que prompt y ficha usen las mismas.
categorias <- paste0("- ", names(LIBRO), ": ", sapply(LIBRO, paste, collapse = ", "), collapse = "\n")
INSTRUCCION <- paste(
  "Extraes datos de estudios para una revisión de literatura sobre adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México. Lee el título y el resumen y llena la ficha.",
  paste0("Campos y categorías. Usa solo estas; en sistema y respuesta puedes poner varias, separadas por \"; \":\n", categorias),
  "Para cada campo, copia en <campo>_cita la frase del texto que lo respalda. Si el texto no lo dice, escribe \"no indicado\" y deja la cita vacía; no infieras.",
  "Responde solo con un objeto JSON con estas 8 claves: sistema, sistema_cita, respuesta, respuesta_cita, tipo_estudio, tipo_estudio_cita, escala, escala_cita.",
  sep = "\n\n")
armar_prompt <- function(texto) paste(INSTRUCCION, substr(texto, 1, 2200), sep = "\n\n")
# extraer(): envía el prompt a la API de Anthropic y convierte la respuesta JSON en una fila de tabla.
#   jsonlite::fromJSON() lee el JSON; max_tokens: largo máximo de la respuesta; x-api-key: tu clave.
extraer <- function(texto, clave) {
  r <- httr2::request("https://api.anthropic.com/v1/messages") |>
    httr2::req_headers(`x-api-key` = clave, `anthropic-version` = "2023-06-01") |>
    httr2::req_body_json(list(model = MODELO, max_tokens = 1000, messages = list(list(role = "user", content = armar_prompt(texto))))) |>
    httr2::req_perform() |> httr2::resp_body_json()
  as.data.frame(jsonlite::fromJSON(paste(unlist(lapply(r$content, function(b) b$text)), collapse = "")))
}
# Se muestra la instrucción y, debajo, el texto del estudio cortado en líneas de 100 caracteres.
cat(INSTRUCCION, "\n\n")
cat(strwrap(substr(paste(piloto$titulo[1], piloto$resumen[1]), 1, 2200), 100), sep = "\n")
# %% [md]
# El envío. Con `USAR_API <- TRUE`, la celda pide tu clave en un recuadro y manda los 5 estudios del piloto, uno por uno. Muestra lo que extrajo tu corrida, con sus citas, y cuántos de 5 coinciden con la ficha del curso en cada campo. Con `FALSE` (lo normal hoy) avisa que no se envió nada.
#
# Si lo usas: **comprueba cada cita en el resumen**. Un modelo puede escribir un dato creíble que no está en el texto; la cita es lo que permite detectarlo.
# %%
# Déjalo en FALSE si no quieres usar la API. Con TRUE se envían a Anthropic la instrucción y el texto de 5 estudios, y puede tener costo.
USAR_API <- FALSE
if (USAR_API) {
  for (p in c("httr2", "askpass", "jsonlite")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
  clave <- askpass::askpass("Clave API de Anthropic")
  # lapply(): aplica extraer() a cada estudio; do.call(rbind, ...) junta las filas en una tabla.
  tu_corrida <- do.call(rbind, lapply(paste(piloto$titulo, piloto$resumen), extraer, clave = clave))
  print(cbind(estudio = 1:5, tu_corrida), row.names = FALSE)
  for (k in names(LIBRO))
    cat(k, ": coinciden con la ficha del curso ", sum(mapply(function(a, b) any(strsplit(a, "; ")[[1]] %in% strsplit(b, "; ")[[1]]), tu_corrida[[k]], del_modelo[[k]])), " de 5\n", sep = "")
} else cat("USAR_API es FALSE: no se envió nada a la API.\n")
# %% [md]
# ## 5. La ficha completa: 478 estudios
#
# **Qué vamos a hacer.** Contar qué anotó el modelo en cada campo para los 478 incluidos. Un estudio puede tener varias categorías en sistema y respuesta: se cuenta una vez en cada una.
#
# **Qué deberías ver.**
#
# - Respuesta: "manejo y tecnología" en 142 estudios y, casi igual, "vulnerabilidad/percepción (sin respuesta concreta)" en 134. Muchos estudios describen el riesgo, pero no evalúan una medida de adaptación.
# - Tipo de estudio: 96 quedaron como "otro".
# - Región: 161 estudios con "no indicado". Es un **vacío explícito**: el resumen no dice dónde, y eso no es lo mismo que una celda en blanco.
#
# **Piensa:** si estos números van a un artículo, ¿qué parte revisarías a mano primero?
# %%
# contar(): separa las categorías de cada estudio (por "; ") y cuenta cuántos estudios tiene cada una.
contar <- function(x) sort(table(unlist(strsplit(x, "; "))), decreasing = TRUE)
for (k in names(LIBRO)) { cat("\n", k, "\n", sep = ""); print(contar(ficha[[k]])) }
cat("\nRegión 'no indicado':", sum(ficha$region == "no indicado"), "de", nrow(ficha), "\n")
# %% [md]
# ## En resumen
#
# 1. Extraer es llenar la misma ficha para cada estudio incluido. Los campos salen de la pregunta.
# 2. El libro de códigos se escribe antes, se prueba en un piloto y se ajusta lo que se entienda distinto.
# 3. Si un modelo ayuda, cada dato debe venir con su cita, y una persona la comprueba.
# 4. "No indicado" es un dato: dice que el estudio no lo informa.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | Sigue diciendo "Llevas … de 5 números" | Cada campo necesita 5 números, separados por comas, y solo los del paso 1. |
# | `object 'LIBRO' not found` | Ejecuta antes la celda del paso 1. |
# | Con la API sale un error de `fromJSON` | El modelo no respondió solo con JSON. Vuelve a ejecutar la celda o revisa la instrucción. |
#
# **Sigue:** la práctica 7 usa esta ficha para el mapa de evidencia.
