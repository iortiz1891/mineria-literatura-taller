# %% [md]
# # 3b. Extraer datos de los estudios incluidos
#
# **Para qué sirve.** Cribar dice qué estudios entran. **Extraer** dice qué dice cada uno: de cada estudio incluido se llena la misma **ficha**, una fila por estudio y las mismas columnas para todos. Con esa tabla se hace el mapa de evidencia de la práctica 7.
#
# **Qué tendrás al final:** tu ficha de 5 estudios, cuánto coincide con la del modelo y una mirada a la ficha completa de los 478 incluidos.
#
# **Advertencia importante.** La ficha del curso (`extraccion_modelo.csv`) la llenó un modelo de lenguaje (Claude) para los 478 incluidos, leyendo solo título y resumen, con la instrucción del paso 4. **No está validada por personas.** En una revisión real se extrae del texto completo y lo revisa otra persona.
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
# list(): guarda varias listas con nombre. Cada campo tiene sus categorías, en el orden de la instrucción del paso 4.
LIBRO <- list(
  sistema      = c("maíz/milpa", "café", "otros cultivos", "ganadería", "pesca/acuicultura",
                   "agua/riego", "sistema alimentario", "agricultura en general"),
  respuesta    = c("conocimiento local/tradicional", "variedades/diversidad", "manejo y tecnología",
                   "política y gobernanza", "migración/medios de vida", "finanzas/seguros",
                   "vulnerabilidad/percepción (sin respuesta concreta)"),
  tipo_estudio = c("empírico cualitativo", "empírico cuantitativo", "mixto", "modelación", "revisión", "otro"),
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
# **Tu decisión.** `MI_FICHA` ya trae la ficha del instructor, hecha leyendo los 5 resúmenes. Si quieres comparar la tuya, cambia los números: una lista por campo, 5 números, uno por estudio y en orden.
#
# **La revisión del instructor:**
#
# | | sistema | respuesta | tipo de estudio | escala | Por qué |
# |---|---|---|---|---|---|
# | 1 | maíz/milpa | vulnerabilidad/percepción | empírico cuantitativo | nacional | Mide el efecto del clima en el maíz y en la desnutrición con datos de 2196 municipios. La adaptación solo se recomienda; no se evalúa. |
# | 2 | pesca/acuicultura | conocimiento local/tradicional | empírico cualitativo | local/comunidad | Documenta prácticas tradicionales de pescadores en la reserva de Río Lagartos. |
# | 3 | agricultura en general | manejo y tecnología | mixto | local/comunidad | Observación y encuesta a nueve agricultores sobre conservación de suelo. |
# | 4 | café | política y gobernanza | otro | multinacional | El resumen no es de este estudio. Sistema y escala salen del título; el tipo no se puede saber ("otro"). Respuesta: no hay categoría "no indicado", así que se eligió la más cercana. |
# | 5 | maíz/milpa | vulnerabilidad/percepción | empírico cuantitativo | regional/estatal | Calcula el periodo de crecimiento con datos de 13 estaciones. Recomienda semillas de ciclo corto, pero no las evalúa. |
#
# Se cuenta que **coinciden** si la categoría del instructor está entre las que anotó el modelo (el modelo pudo anotar varias).
#
# **Qué deberías ver.** Las dos fichas lado a lado. Con la del instructor: sistema 5 de 5, respuesta 4 de 5, tipo de estudio 4 de 5 y escala 5 de 5.
#
# - [1], respuesta: el modelo anotó "migración/medios de vida; política y gobernanza", que el resumen solo menciona como opciones. El instructor anotó "vulnerabilidad/percepción", porque el estudio no evalúa ninguna medida.
# - [4], tipo de estudio: el modelo anotó "empírico cualitativo" sin texto que lo respalde.
#
# **Piensa:** el piloto descubrió dos cosas del libro de códigos. ¿Cuándo una medida "mencionada" cuenta como respuesta? ¿Y qué se anota en respuesta cuando el texto no lo dice?
# %%
# La ficha del instructor: números del paso 1, uno por estudio y en orden. Cámbialos por los tuyos.
MI_FICHA <- list(
  sistema      = c(1, 5, 8, 2, 1),   # maíz, pesca, agricultura en general, café, maíz
  respuesta    = c(7, 1, 3, 4, 7),   # vulnerabilidad, conocimiento local, manejo, política, vulnerabilidad
  tipo_estudio = c(2, 1, 3, 6, 2),   # cuantitativo, cualitativo, mixto, otro, cuantitativo
  escala       = c(3, 1, 1, 4, 2))   # nacional, local, local, multinacional, regional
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
# ## 4. El prompt que usamos para la ficha
#
# **De dónde salió la ficha del curso.** La llenó Claude con las instrucciones de abajo, **tal cual**. Se le dieron junto con los criterios de cribado de la práctica 3, por lotes de registros: para cada registro devolvió una línea con la decisión y, si lo incluía, la ficha. Aquí se muestra solo la parte de la ficha. Lo único agregado es la última línea, que pide la respuesta de un solo estudio.
#
# **Qué pide:** decidir solo con título y resumen, usar **exactamente** las categorías del libro de códigos y, si el texto no dice la región, poner "no indicado".
#
# **Qué no pide:** la frase del texto que respalda cada dato. Por eso la ficha del curso no se puede comprobar dato por dato. Es lo que recomienda agregar la diapositiva «Un prompt para extraer, parte por parte».
#
# Se envía por API: necesita **tu clave** y **puede tener costo**. Hoy no hace falta: con `USAR_API <- FALSE` solo se ve el prompt.
#
# **Qué deberías ver.** El prompt armado para el primer estudio del piloto.
# %%
MODELO <- "claude-haiku-5-5"
# La instrucción con la que se llenó la ficha del curso, tal cual (solo la parte de la ficha).
INSTRUCCION <- paste(c(
  "Lees cada registro (título + resumen) y decides con base SOLO en ese texto. No busques en internet. Si no hay resumen, decide con el título.",
  "",
  "Ficha de extracción. Usa EXACTAMENTE estas categorías; varias se separan con «; ».",
  "- sistema: maíz/milpa; café; otros cultivos; ganadería; pesca/acuicultura; agua/riego; sistema alimentario; agricultura en general",
  "- respuesta: conocimiento local/tradicional; variedades/diversidad; manejo y tecnología; política y gobernanza; migración/medios de vida; finanzas/seguros; vulnerabilidad/percepción (sin respuesta concreta)",
  "- region: estado(s) de México con su nombre en español y con acentos (p. ej. «Chiapas; Oaxaca»), o «nacional», o «no indicado». Usa la península de Yucatán como «Yucatán; Campeche; Quintana Roo» solo si lo dice.",
  "- tipo_estudio: empírico cualitativo; empírico cuantitativo; mixto; modelación; revisión; otro",
  "- escala: local/comunidad; regional/estatal; nacional; multinacional",
  "",
  "No inventes: si el texto no dice la región, pon «no indicado».",
  "",
  # Esta línea es la única agregada: pide la ficha de un solo estudio.
  "Responde solo con una línea JSON con estas claves: sistema, respuesta, region, tipo_estudio, escala."),
  collapse = "\n")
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
# El envío. Con `USAR_API <- TRUE`, la celda pide tu clave en un recuadro y manda los 5 estudios del piloto, uno por uno. Muestra la ficha de tu corrida y, campo por campo, cuántos de 5 coinciden con la ficha del curso. Con `FALSE` (lo normal hoy) avisa que no se envió nada.
#
# Si lo usas: un modelo no responde igual dos veces. Que coincida con la ficha del curso mide acuerdo entre dos corridas, no si la ficha es correcta.
# %%
# Déjalo en FALSE si no quieres usar la API. Con TRUE se envían a Anthropic la instrucción y el texto de 5 estudios, y puede tener costo.
USAR_API <- FALSE
if (USAR_API) {
  for (p in c("httr2", "askpass", "jsonlite")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
  clave <- askpass::askpass("Clave API de Anthropic")
  # lapply(): aplica extraer() a cada estudio; do.call(rbind, ...) junta las filas en una tabla.
  tu_corrida <- do.call(rbind, lapply(paste(piloto$titulo, piloto$resumen), extraer, clave = clave))
  print(cbind(estudio = 1:5, tu_corrida), row.names = FALSE)
  # Coinciden si comparten al menos una categoría.
  for (k in c("sistema", "respuesta", "region", "tipo_estudio", "escala"))
    cat(k, ": coinciden con la ficha del curso ", sum(mapply(function(a, b) any(strsplit(a, "; ")[[1]] %in% strsplit(b, "; ")[[1]]), tu_corrida[[k]], del_modelo[[k]])), " de 5\n", sep = "")
} else cat("USAR_API es FALSE: no se envió nada a la API.\n")
# %% [md]
# ## 5. Examinar la ficha completa: 478 estudios
#
# **Qué vamos a hacer.** Contar qué anotó el modelo en cada campo para los 478 incluidos. Un estudio puede tener varias categorías en sistema y respuesta: se cuenta una vez en cada una.
#
# **Qué deberías ver.**
#
# - Respuesta: "manejo y tecnología" en 142 estudios y, casi igual, "vulnerabilidad/percepción (sin respuesta concreta)" en 134. Muchos estudios describen el riesgo, pero no evalúan una medida de adaptación.
# - Tipo de estudio: 96 quedaron como "otro".
# - Región: 161 con "no indicado" y 110 "nacional"; el estado más estudiado es Chiapas (41). "No indicado" es un **vacío explícito**: el resumen no dice dónde, y eso no es lo mismo que una celda en blanco.
#
# **Piensa:** si estos números van a un artículo, ¿qué parte revisarías a mano primero?
# %%
# contar(): separa las categorías de cada estudio (por "; ") y cuenta cuántos estudios tiene cada una.
contar <- function(x) sort(table(unlist(strsplit(x, "; "))), decreasing = TRUE)
for (k in names(LIBRO)) { cat("\n", k, "\n", sep = ""); print(contar(ficha[[k]])) }
cat("\nregion: las 10 más frecuentes\n"); print(head(contar(ficha$region), 10))
# %% [md]
# ## En resumen
#
# 1. Extraer es llenar la misma ficha para cada estudio incluido. Los campos salen de la pregunta.
# 2. El libro de códigos se escribe antes, se prueba en un piloto y se ajusta lo que se entienda distinto.
# 3. Si un modelo ayuda, conviene pedirle la cita de cada dato, y que una persona la compruebe. La ficha del curso no la tiene.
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
