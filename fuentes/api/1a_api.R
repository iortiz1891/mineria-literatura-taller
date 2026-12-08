# %% [md]
# # 1a. Buscar con una API
#
# Una **API** es una ventanilla para programas: la pregunta viaja en una dirección web y la respuesta regresa como datos. Así la búsqueda queda escrita en el cuaderno y cualquiera puede repetirla.
#
# **Qué vas a hacer:** armar la dirección, contar resultados en **OpenAlex y en Scopus**, traer unas páginas y anotar las dos búsquedas en una bitácora.
#
# **Importante.** Los números de hoy pueden ser distintos de los del curso, porque la base cambia. Los demás pasos usan el **corpus congelado**, así que si la API falla puedes seguir.
# %% [md]
# ## La dirección, parte por parte
#
# - `https://api.openalex.org/works?` es **a quién** se le pide.
# - `filter=title_and_abstract.search:` dice **qué buscar** y en qué campos.
# - `select=` elige las **columnas**.
# - `per-page=` y `page=` piden los resultados **en tandas**.
#
# **Prueba tú:** cambia `BUSQUEDA` y vuelve a ejecutar.
# %%
# jsonlite convierte la respuesta (texto en formato JSON) en tablas de R.
if (!requireNamespace("jsonlite", quietly = TRUE)) install.packages("jsonlite")
BUSQUEDA <- '("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico'
CLAVE_OPENALEX <- Sys.getenv("OPENALEX_API_KEY")   # opcional; no escribas tu clave en el cuaderno
# direccion() arma la dirección web (URL) que se le pide a OpenAlex:
#   filter = qué buscar (en título y resumen); select = qué columnas devolver;
#   per-page y page = cuántos registros por página y cuál página.
# URLencode() cambia espacios, comillas y paréntesis por códigos que una URL acepta.
# nzchar() responde TRUE si el texto no está vacío: la clave solo se agrega si existe.
direccion <- function(busqueda, pagina = 1, por_pagina = 25) {
  u <- paste0("https://api.openalex.org/works?filter=", URLencode(paste0("title_and_abstract.search:", busqueda), reserved = TRUE),
              "&select=id,doi,title,publication_year,type,language",
              "&per-page=", por_pagina, "&page=", pagina)
  if (nzchar(CLAVE_OPENALEX)) u <- paste0(u, "&api_key=", CLAVE_OPENALEX)
  u
}
# sub() borra la clave antes de mostrar la dirección, para que no quede a la vista.
cat(sub("&api_key=.*", "", direccion(BUSQUEDA)), "\n")
# %% [md]
# ## ¿Cuántos hay hoy?
#
# **Qué deberías ver:** un número de varios cientos. Si aparece un aviso de que no respondió (sin internet o límite de consultas), continúa con la siguiente práctica.
# %%
# pedir() visita la dirección y convierte la respuesta JSON en listas y tablas de R (fromJSON).
# tryCatch() atrapa el error si no hay internet o la API no responde: en vez de detener
# el cuaderno, muestra un aviso (sin la clave) y devuelve NULL ("nada").
# meta$count es cuántos registros cumplen la búsqueda en OpenAlex hoy.
pedir <- function(u) tryCatch(jsonlite::fromJSON(u), error = function(e) {
  cat("La API no respondió. Sigue con el corpus congelado. Detalle:", sub("api_key=[^& ]+", "api_key=***", conditionMessage(e)), "\n"); NULL })
respuesta <- pedir(direccion(BUSQUEDA))
if (!is.null(respuesta)) cat("Registros que cumplen la búsqueda hoy:", respuesta$meta$count, "\n")
# %% [md]
# ## Traer los resultados en tandas
#
# Aquí se piden solo **2 páginas de 25** para no gastar el límite compartido. En una revisión se recorren todas.
# %%
PAGINAS <- 2
hallados <- NULL
if (!is.null(respuesta)) {
  for (p in seq_len(PAGINAS)) {
    r <- pedir(direccion(BUSQUEDA, pagina = p))
    if (is.null(r) || length(r$results) == 0) break
    hallados <- rbind(hallados, r$results)   # rbind() pega las filas de esta página debajo de las anteriores
    Sys.sleep(1)   # una pausa entre peticiones
  }
}
if (!is.null(hallados)) { cat(nrow(hallados), "registros traídos\n"); print(data.frame(anio = head(hallados$publication_year, 8), titulo = substr(head(hallados$title, 8), 1, 65)), row.names = FALSE, right = FALSE) }
# %% [md]
# ## La misma búsqueda en Scopus
#
# OpenAlex es abierta; **Scopus** es de pago y más curada. Ninguna tiene todo: por eso una revisión busca en más de una base. Aquí se cuenta la **misma cadena** en Scopus.
#
# **Tu decisión.** Si tienes clave de la API de Scopus (gratuita en dev.elsevier.com, con el correo de tu institución), cambia `USAR_SCOPUS` a `TRUE`. La clave se escribe en una ventana y no queda en el cuaderno. Sin clave, sigue: el resto funciona igual.
#
# **Qué deberías ver.** El número de registros en Scopus y sus primeros títulos. El 7 de diciembre de 2026, esta cadena dio **184 en Scopus** contra 372 en OpenAlex (2 de diciembre), y 68 de los de Scopus no estaban en el corpus del curso.
#
# **No publiques los registros de Scopus:** tienen condiciones de uso. Los conteos sí se pueden reportar.
# %%
USAR_SCOPUS <- FALSE   # TRUE si tienes clave de la API de Scopus
# La API de Scopus funciona como la de OpenAlex, con dos diferencias: la cadena va dentro de
# TITLE-ABS-KEY( … ) (busca en título, resumen y palabras clave) y la clave viaja en un
# encabezado (X-ELS-APIKey), no en la dirección. url(…, headers = …) permite mandar ese encabezado;
# readLines() lee la respuesta y fromJSON() la convierte en listas de R.
pedir_scopus <- function(busqueda, clave, cuantos = 10) {
  u <- paste0("https://api.elsevier.com/content/search/scopus?query=",
              URLencode(paste0("TITLE-ABS-KEY(", busqueda, ")"), reserved = TRUE), "&count=", cuantos)
  con <- url(u, headers = c("X-ELS-APIKey" = clave, Accept = "application/json"), method = "libcurl")
  on.exit(close(con))
  jsonlite::fromJSON(paste(readLines(con, warn = FALSE, encoding = "UTF-8"), collapse = "\n"))[["search-results"]]
}
scopus <- NULL
if (USAR_SCOPUS) {
  if (!requireNamespace("askpass", quietly = TRUE)) install.packages("askpass")
  clave <- Sys.getenv("SCOPUS_API_KEY")
  if (!nzchar(clave)) clave <- askpass::askpass("Clave API de Scopus")   # no se muestra ni se guarda
  scopus <- tryCatch(pedir_scopus(BUSQUEDA, clave), error = function(e) {
    cat("Scopus no respondió. Revisa la clave; algunas solo funcionan desde la red de tu institución.\n"); NULL })
  rm(clave)
}
if (!is.null(scopus)) {
  cat("Registros en Scopus hoy:", scopus[["opensearch:totalResults"]], "\n")
  print(data.frame(anio = substr(scopus$entry[["prism:coverDate"]], 1, 4),
                   titulo = substr(scopus$entry[["dc:title"]], 1, 65)), row.names = FALSE, right = FALSE)
}
# %% [md]
# ## La bitácora
#
# Sin base, cadena, fecha y número de resultados, la búsqueda no se puede repetir. Se anota una fila por base.
#
# **Qué deberías ver.** Una tabla con OpenAlex y, si la usaste, Scopus, con la fecha de hoy.
# %%
# Sys.Date() da la fecha de hoy: sin fecha, el conteo no se puede comparar después.
# rbind() junta las filas; las de una base que no se consultó quedan fuera (NULL).
hoy <- as.character(Sys.Date())
bitacora_api <- rbind(
  if (!is.null(respuesta)) data.frame(base = "OpenAlex", cadena = BUSQUEDA, fecha = hoy, registros = respuesta$meta$count),
  if (!is.null(scopus)) data.frame(base = "Scopus", cadena = paste0("TITLE-ABS-KEY(", BUSQUEDA, ")"), fecha = hoy,
                                   registros = as.integer(scopus[["opensearch:totalResults"]])))
if (!is.null(bitacora_api)) {
  write.csv(bitacora_api, "bitacora_api.csv", row.names = FALSE)
  print(bitacora_api[, c("base", "fecha", "registros")], row.names = FALSE)
}
