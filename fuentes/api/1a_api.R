# %% [md]
# # 1a. Buscar con una API
#
# Una **API** es una ventanilla para programas: la pregunta viaja en una dirección web y la respuesta regresa como datos. Así la búsqueda queda escrita en el cuaderno y cualquiera puede repetirla.
#
# **Qué vas a hacer:** armar la dirección, contar resultados, traer unas páginas y anotar la búsqueda en una bitácora.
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
direccion <- function(busqueda, pagina = 1, por_pagina = 25) {
  u <- paste0("https://api.openalex.org/works?filter=", URLencode(paste0("title_and_abstract.search:", busqueda), reserved = TRUE),
              "&select=id,doi,title,publication_year,type,language",
              "&per-page=", por_pagina, "&page=", pagina)
  if (nzchar(CLAVE_OPENALEX)) u <- paste0(u, "&api_key=", CLAVE_OPENALEX)
  u
}
cat(sub("&api_key=.*", "", direccion(BUSQUEDA)), "\n")
# %% [md]
# ## ¿Cuántos hay hoy?
#
# **Qué deberías ver:** un número de varios cientos. Si aparece un aviso de que no respondió (sin internet o límite de consultas), continúa con la siguiente práctica.
# %%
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
    hallados <- rbind(hallados, r$results)
    Sys.sleep(1)   # una pausa entre peticiones
  }
}
if (!is.null(hallados)) { cat(nrow(hallados), "registros traídos\n"); print(data.frame(anio = head(hallados$publication_year, 8), titulo = substr(head(hallados$title, 8), 1, 65)), row.names = FALSE, right = FALSE) }
# %% [md]
# ## La bitácora
#
# Sin base, cadena, fecha y número de resultados, la búsqueda no se puede repetir.
# %%
if (!is.null(respuesta)) {
  bitacora_api <- data.frame(base = "OpenAlex", cadena = BUSQUEDA, fecha = as.character(Sys.Date()), registros = respuesta$meta$count)
  write.csv(bitacora_api, "bitacora_api.csv", row.names = FALSE)
  print(bitacora_api[, c("base", "fecha", "registros")], row.names = FALSE)
}
# %% [md]
# ## Opcional: Scopus por API
#
# Necesita **tu propia clave** y, en general, la red de tu institución. Con `USAR_SCOPUS <- FALSE` no hace nada.
#
# **Cuidado:** al escribir la clave puede quedar visible en pantalla. Borra las salidas antes de compartir el cuaderno y no publiques los registros de Scopus: tienen condiciones de uso.
# %%
USAR_SCOPUS <- FALSE
if (USAR_SCOPUS) {
  for (p in c("httr2", "askpass")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
  clave <- askpass::askpass("Clave API de Scopus")
  r <- httr2::request("https://api.elsevier.com/content/search/scopus") |>
    httr2::req_url_query(query = paste0("TITLE-ABS-KEY(", BUSQUEDA, ")"), count = 25, start = 0) |>
    httr2::req_headers(`X-ELS-APIKey` = clave, Accept = "application/json") |>
    httr2::req_perform() |> httr2::resp_body_json()
  cat("Registros en Scopus hoy:", r[["search-results"]][["opensearch:totalResults"]], "\n")
}
