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
# No hace falta escribir esa dirección a mano: el paquete **openalexR** la arma por ti. `oa_query()` te deja verla antes de pedir nada.
#
# **Prueba tú:** cambia `BUSQUEDA` y vuelve a ejecutar.
# %%
# openalexR es un paquete para consultar OpenAlex desde R. Se instala solo si falta.
if (!requireNamespace("openalexR", quietly = TRUE)) install.packages("openalexR")
library(openalexR)
BUSQUEDA <- '("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico'
# Clave opcional: si la guardaste como variable de entorno, openalexR la usa. No la escribas en el cuaderno.
if (nzchar(Sys.getenv("OPENALEX_API_KEY"))) options(openalexR.apikey = Sys.getenv("OPENALEX_API_KEY"))
# oa_query() solo arma la dirección y la muestra; todavía no pide nada.
#   title_and_abstract.search = qué buscar (en título y resumen); select = qué columnas devolver.
COLUMNAS <- c("id", "doi", "title", "publication_year", "type", "language")
oa_query(entity = "works", title_and_abstract.search = BUSQUEDA,
         options = oa_options(select = COLUMNAS, per_page = 25))
# %% [md]
# ## ¿Cuántos hay hoy?
#
# **Qué deberías ver:** un número de varios cientos. Si aparece un aviso de que no respondió (sin internet o límite de consultas), continúa con la siguiente práctica.
# %%
# oa_fetch() hace la petición. count_only = TRUE: solo cuenta, no descarga.
# tryCatch() atrapa el error si no hay internet o la API no responde: en vez de detener
# el cuaderno, muestra un aviso y deja NULL ("nada").
# Si hay un error o un aviso (por ejemplo, demasiadas consultas desde la misma red), sin_respuesta()
# lo explica en una línea y deja NULL.
sin_respuesta <- function(e) { cat("La API no respondió (sin internet o demasiadas consultas). Sigue con el corpus congelado.\n"); NULL }
conteo <- tryCatch(oa_fetch(entity = "works", title_and_abstract.search = BUSQUEDA, count_only = TRUE, verbose = FALSE),
                   error = sin_respuesta, warning = sin_respuesta)
if (!is.null(conteo)) cat("Registros que cumplen la búsqueda hoy:", conteo$count, "\n")
# %% [md]
# ## Traer los resultados en tandas
#
# Aquí se piden solo **2 páginas de 25** para no gastar el límite compartido. En una revisión se recorren todas.
# %%
# pages = 1:2 y per_page = 25: dos páginas de 25. openalexR recorre las páginas y pega las filas.
hallados <- NULL
# suppressMessages() calla los avisos técnicos del paquete.
if (!is.null(conteo)) hallados <- tryCatch(suppressMessages(
  oa_fetch(entity = "works", title_and_abstract.search = BUSQUEDA, verbose = FALSE,
           options = oa_options(select = COLUMNAS, per_page = 25, pages = 1:2))),
  error = sin_respuesta, warning = sin_respuesta)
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
# rscopus hace con Scopus lo que openalexR hace con OpenAlex. La cadena va dentro de
# TITLE-ABS-KEY( … ) (busca en título, resumen y palabras clave). max_count = 10: solo 10 registros.
scopus <- NULL
if (USAR_SCOPUS) {
  for (p in c("rscopus", "askpass")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
  clave <- Sys.getenv("SCOPUS_API_KEY")
  if (!nzchar(clave)) clave <- askpass::askpass("Clave API de Scopus")   # no se muestra ni se guarda
  scopus <- tryCatch(rscopus::scopus_search(paste0("TITLE-ABS-KEY(", BUSQUEDA, ")"), api_key = clave,
                                            count = 10, max_count = 10, verbose = FALSE),
                     error = function(e) { cat("Scopus no respondió. Revisa la clave; algunas solo funcionan desde la red de tu institución.\n"); NULL })
  rm(clave)
}
if (!USAR_SCOPUS) cat("Scopus no se consultó: USAR_SCOPUS está en FALSE.\n")
if (!is.null(scopus)) {
  cat("Registros en Scopus hoy:", scopus$total_results, "\n")
  tabla <- rscopus::gen_entries_to_df(scopus$entries)$df   # convierte la respuesta en una tabla
  print(data.frame(anio = substr(tabla[["prism:coverDate"]], 1, 4), titulo = substr(tabla[["dc:title"]], 1, 65)),
        row.names = FALSE, right = FALSE)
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
  if (!is.null(conteo)) data.frame(base = "OpenAlex", cadena = BUSQUEDA, fecha = hoy, registros = conteo$count),
  if (!is.null(scopus)) data.frame(base = "Scopus", cadena = paste0("TITLE-ABS-KEY(", BUSQUEDA, ")"), fecha = hoy,
                                   registros = as.integer(scopus$total_results)))
if (!is.null(bitacora_api)) {
  write.csv(bitacora_api, "bitacora_api.csv", row.names = FALSE)
  print(bitacora_api[, c("base", "fecha", "registros")], row.names = FALSE)
}
