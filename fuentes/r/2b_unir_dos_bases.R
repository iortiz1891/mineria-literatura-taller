# %% [md]
# # 2b. Buscar en dos bases, unirlas y completar los registros
#
# **Pregunta del curso:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México?
#
# **Qué vas a hacer**
#
# 1. Juntar resultados de **OpenAlex** y de **Scopus**.
# 2. Poner las dos tablas en el mismo formato y limpiar el texto.
# 3. Encontrar **duplicados**: el mismo documento en las dos bases, o repetido en una.
# 4. Dejar **un registro por documento**, partiendo del más completo y **rellenando sus huecos** (por ejemplo, el resumen) con los otros.
# 5. Revisar qué se ganó.
#
# **Por qué dos bases.** Ninguna base tiene todo. OpenAlex es abierta y trae más registros; Scopus es de pago y está más curada. Con las cadenas ampliadas, el 7 de diciembre de 2026: OpenAlex dio 797 registros y Scopus 375. Al unirlas quedaron 890 documentos: 256 estaban en las dos bases, 516 solo en OpenAlex y **118 solo en Scopus**.
#
# **Qué necesitas:** Colab con R y, para Scopus, **una de estas dos cosas**:
#
# - tu exportación de la web de Scopus (`scopus.csv`), o
# - tu clave de la API de Scopus (gratuita en dev.elsevier.com, con el correo de tu institución).
#
# **Si no tienes ninguna, el cuaderno funciona igual:** crea un ejemplo **simulado** para que practiques. Sus resultados no dicen nada sobre Scopus.
#
# **Por qué Scopus no está congelado como OpenAlex:** sus registros tienen condiciones de uso y no se pueden publicar en un repositorio abierto. Cada quien los baja en su sesión. Por eso los bloques 3 a 5 del curso siguen con los 754 de OpenAlex; en tu revisión, la unión de las dos bases es la que pasa a cribado.
# %% [md]
# ## 0. Las dos búsquedas
#
# **OpenAlex** (abierta). Ya está descargada: es el corpus mejorado del curso, con las cadenas ampliadas.
#
# **Scopus**, con **las mismas dos cadenas** (en inglés y en español). Hay dos caminos:
#
# **A. Por la API (recomendado en el curso).** Pon `USAR_API_SCOPUS <- TRUE` en la celda de Scopus y escribe tu clave cuando la pida. Baja todos los registros de las dos cadenas.
#
# - Desde la red de tu institución, Scopus da la **vista completa**, con resumen y palabras clave.
# - Desde fuera (por ejemplo, Colab en casa), suele dar solo la **vista estándar**: título, DOI, año, revista y primer autor, **sin resumen**. El cuaderno te dice cuál obtuvo.
#
# **B. Por la web.** En Scopus, *Advanced search*, pega cada cadena dentro de `TITLE-ABS-KEY( … )`, elige *Export → CSV* y marca autores, título, año, revista, DOI, **resumen**, palabras clave, tipo de documento y EID. Junta las dos exportaciones en un archivo, llámalo `scopus.csv` y arrástralo al panel de archivos de Colab (ícono de carpeta). Si existe `scopus.csv`, el cuaderno lo usa antes que la API.
#
# **No subas tus registros de Scopus a un repositorio público:** tienen condiciones de uso.
# %% [md]
# ### Datos del curso
#
# Se baja la tabla de OpenAlex desde GitHub. No imprime nada si todo sale bien.
# %%
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  if (!file.exists("datos/corpus_mejorado_crudo.csv"))
    download.file(paste0(BASE, "corpus_mejorado_crudo.csv"), "datos/corpus_mejorado_crudo.csv", mode = "wb", quiet = TRUE)
}
DATOS <- if (file.exists("datos/corpus_mejorado_crudo.csv")) "datos" else "../datos"
crudo <- read.csv(file.path(DATOS, "corpus_mejorado_crudo.csv"), encoding = "UTF-8")
cat("Registros de OpenAlex:", nrow(crudo), "\n")
# %% [md]
# ## 1. El mismo formato para las dos
#
# Cada base llama distinto a sus columnas. Antes de juntarlas hay que usar **los mismos nombres**.
#
# La función `tabla()` arma una tabla con las columnas comunes. Si una base no trae un dato, queda como `NA` (vacío).
# %%
COLUMNAS <- c("id_openalex", "eid_scopus", "doi", "titulo", "anio", "revista",
              "autores", "tipo", "resumen", "palabras_clave", "citas")
# tabla() recibe columnas con nombre (por ejemplo titulo = …) y arma una tabla con TODAS las
# columnas de COLUMNAS, en el mismo orden. list(...) junta lo que recibió; lengths() mide cada
# columna; lapply() recorre COLUMNAS y, si falta una, la llena de NA.
tabla <- function(base, ...) {
  datos <- list(...)
  n <- max(lengths(datos))
  salida <- as.data.frame(lapply(setNames(COLUMNAS, COLUMNAS), function(col)
    if (is.null(datos[[col]])) rep(NA_character_, n) else as.character(datos[[col]])))
  salida$base <- base
  salida
}
openalex <- tabla("OpenAlex", id_openalex = crudo$id, doi = crudo$doi, titulo = crudo$titulo,
                  anio = crudo$anio, revista = crudo$fuente, autores = crudo$autores, tipo = crudo$tipo,
                  resumen = crudo$resumen, palabras_clave = crudo$palabras_clave, citas = crudo$citas)
# %% [md]
# ### Scopus por API
#
# `scopus_api()` hace lo mismo que la práctica 1a hizo con OpenAlex, pero con Scopus: arma la dirección, pide los registros de 25 en 25 y los deja en una tabla. Usa los **mismos nombres de columna** que la exportación de la web, para que lo que sigue sirva para los dos caminos.
#
# **Qué deberías ver.** Nada: esta celda solo define la función.
# %%
# Las dos cadenas ampliadas del curso: las mismas que se usaron en OpenAlex.
CADENAS <- c(
  en = '("climate change" OR "climate variability") AND (adaptation OR "adaptive capacity" OR resilience OR coping) AND (agriculture OR "food security" OR farmers OR smallholders OR maize OR coffee OR milpa OR fisheries OR livestock) AND Mexico',
  es = '("cambio climático" OR "variabilidad climática") AND (adaptación OR "capacidad adaptativa" OR resiliencia OR afrontamiento) AND (agricultura OR "seguridad alimentaria" OR campesinos OR agricultores OR maíz OR café OR milpa OR pesca OR ganadería) AND México')
SCOPUS_URL <- "https://api.elsevier.com/content/search/scopus"
# scopus_api() baja todos los registros de una cadena.
#   - pedir() arma la dirección (TITLE-ABS-KEY busca en título, resumen y palabras clave),
#     manda la clave en un encabezado (X-ELS-APIKey), no en la dirección, y convierte la
#     respuesta JSON en listas de R. url(…, headers = …) permite mandar ese encabezado.
#   - Primero intenta la vista COMPLETE (con resumen). Si Scopus la niega, usa STANDARD.
#   - campo() saca una columna de la página; si Scopus no la mandó, la deja vacía (NA).
#   - do.call(rbind, …) pega todas las páginas en una sola tabla.
scopus_api <- function(cadena, clave, maximo = 2000) {
  pedir <- function(inicio, vista) {
    u <- paste0(SCOPUS_URL, "?query=", URLencode(paste0("TITLE-ABS-KEY(", cadena, ")"), reserved = TRUE),
                "&start=", inicio, "&count=25&view=", vista)
    con <- url(u, headers = c("X-ELS-APIKey" = clave, Accept = "application/json"), method = "libcurl")
    on.exit(close(con))
    jsonlite::fromJSON(paste(readLines(con, warn = FALSE, encoding = "UTF-8"), collapse = "\n"))[["search-results"]]
  }
  vista <- "COMPLETE"
  r <- tryCatch(pedir(0, vista), error = function(e) NULL)
  if (is.null(r)) { vista <- "STANDARD"; r <- pedir(0, vista) }
  total <- as.integer(r[["opensearch:totalResults"]])
  paginas <- list(r$entry)
  inicio <- 25
  while (inicio < min(total, maximo)) {
    paginas[[length(paginas) + 1]] <- pedir(inicio, vista)$entry
    inicio <- inicio + 25
    Sys.sleep(0.2)   # una pausa corta entre peticiones
  }
  campo <- function(e, n) if (n %in% names(e)) as.character(e[[n]]) else rep(NA_character_, nrow(e))
  filas <- do.call(rbind, lapply(paginas, function(e) {
    if (!is.data.frame(e) || !"eid" %in% names(e)) return(NULL)   # página vacía o con aviso de error
    data.frame(EID = campo(e, "eid"), DOI = campo(e, "prism:doi"), Title = campo(e, "dc:title"),
               Year = substr(campo(e, "prism:coverDate"), 1, 4), "Source title" = campo(e, "prism:publicationName"),
               Authors = campo(e, "dc:creator"), "Document Type" = campo(e, "subtypeDescription"),
               "Cited by" = campo(e, "citedby-count"), Abstract = campo(e, "dc:description"),
               "Author Keywords" = campo(e, "authkeywords"), check.names = FALSE)
  }))
  cat("Scopus:", total, "registros para esta cadena · vista", vista, "\n")
  filas
}
# %% [md]
# ### La segunda base
#
# **Tu decisión.** Si tienes clave de Scopus, cambia `USAR_API_SCOPUS` a `TRUE`. La clave se escribe en una ventana y no queda en el cuaderno.
#
# El orden es: tu archivo `scopus.csv` (si lo subiste) → la API (si `USAR_API_SCOPUS <- TRUE`) → el **ejemplo simulado**.
#
# **Qué deberías ver.** Con la API: cuántos registros hay para cada cadena y qué vista dio Scopus. El 7 de diciembre fueron 372 en inglés y 3 en español.
#
# El ejemplo simulado: se toman 80 registros de OpenAlex, se les cambia la forma del título y del DOI, y se borran 25 resúmenes del lado de OpenAlex para que veas cómo se rellenan.
# %%
USAR_API_SCOPUS <- FALSE   # TRUE si tienes clave de la API de Scopus
s <- NULL
if (file.exists("scopus.csv")) {
  s <- read.csv("scopus.csv", check.names = FALSE, fileEncoding = "UTF-8-BOM")
  cat("Usando tu archivo scopus.csv\n")
} else if (USAR_API_SCOPUS) {
  if (!requireNamespace("askpass", quietly = TRUE)) install.packages("askpass")
  clave <- Sys.getenv("SCOPUS_API_KEY")
  if (!nzchar(clave)) clave <- askpass::askpass("Clave API de Scopus")   # no se muestra ni se guarda
  s <- tryCatch(do.call(rbind, lapply(CADENAS, scopus_api, clave = clave)), error = function(e) {
    cat("Scopus no respondió. Revisa la clave (y la red de tu institución). Sigue con el ejemplo simulado.\n",
        "Detalle:", conditionMessage(e), "\n"); NULL })
  rm(clave)
}
if (!is.null(s) && nrow(s)) {
  SIMULADO <- FALSE
  col <- function(nombre) if (nombre %in% names(s)) s[[nombre]] else rep(NA, nrow(s))
  stopifnot("Title" %in% names(s))
  scopus <- tabla("Scopus", eid_scopus = col("EID"), doi = col("DOI"), titulo = col("Title"),
                  anio = col("Year"), revista = col("Source title"), autores = col("Authors"),
                  tipo = col("Document Type"), resumen = col("Abstract"),
                  palabras_clave = col("Author Keywords"), citas = col("Cited by"))
} else {
  # col() toma una columna de la exportación; si no viene, la deja vacía.
  SIMULADO <- TRUE
  set.seed(2026)
  i <- sample(which(!is.na(crudo$resumen) & nchar(crudo$resumen) > 200), 80)
  scopus <- openalex[i, ]
  scopus$base <- "Scopus (simulado)"
  scopus$id_openalex <- NA
  scopus$eid_scopus <- paste0("SIM-", seq_along(i))
  scopus$titulo[1:30] <- toupper(scopus$titulo[1:30])                      # título en mayúsculas
  scopus$doi <- sub("^https?://doi.org/", "", scopus$doi)                  # DOI sin la dirección
  scopus$doi[31:45] <- NA                                                  # algunos sin DOI
  scopus$resumen[1:40] <- paste(scopus$resumen[1:40], "© 2020 Editorial.")  # nota de derechos
  scopus$resumen[46:55] <- "[No abstract available]"
  openalex$resumen[i[1:25]] <- NA                                          # huecos que se podrán rellenar
}
cat(if (SIMULADO) "ATENCION: ejemplo SIMULADO, no son datos de Scopus.\n" else "Registros de Scopus listos.\n")
cat("OpenAlex:", nrow(openalex), "| segunda base:", nrow(scopus), "\n")
# %% [md]
# ## 2. Limpieza básica
#
# Se juntan las dos tablas, una debajo de la otra, y se limpia:
#
# - espacios de más y celdas vacías;
# - etiquetas como `<i>` dentro del texto;
# - el DOI, siempre en minúsculas y sin `https://doi.org/`;
# - el texto `[No abstract available]`, que **no es un resumen**;
# - la nota de derechos (`© ...`) al final de algunos resúmenes.
# %%
todo <- rbind(openalex, scopus)   # una tabla debajo de la otra
# limpiar(): gsub("<[^>]+>") quita etiquetas como <i>; \\s+ junta espacios repetidos; trimws()
# quita los de las orillas; lo que no es un dato real (vacío, "[No abstract available]") pasa a NA.
limpiar <- function(x) {
  x <- gsub("<[^>]+>", " ", x)
  x <- trimws(gsub("\\s+", " ", x))
  x[x %in% c("", "NA", "[No abstract available]", "[No author name available]")] <- NA
  x
}
todo[COLUMNAS] <- lapply(todo[COLUMNAS], limpiar)
todo$doi <- sub("^https?://(dx\\.)?doi\\.org/", "", tolower(todo$doi))
todo$resumen <- limpiar(sub("\\s*©[^©]{0,150}$", "", todo$resumen))
cat("Registros juntos:", nrow(todo), "\n")
# %% [md]
# ## 3. ¿Qué tan completa viene cada base?
#
# Porcentaje de registros que **sí** traen cada dato.
# %%
# colMeans(!is.na(…)) da la proporción de celdas llenas de cada columna; split() separa por base.
completitud <- function(d) round(100 * colMeans(!is.na(d[c("doi", "resumen", "autores", "revista", "palabras_clave")])))
do.call(rbind, lapply(split(todo, todo$base), completitud))
# %% [md]
# ## 4. Encontrar duplicados
#
# Dos registros son el mismo documento si comparten el **DOI** o el **título normalizado** (minúsculas, sin acentos ni signos).
#
# Los títulos muy cortos, como "Introducción", no se usan para comparar, porque juntarían documentos distintos.
#
# Si en un grupo hay **dos DOI diferentes**, se marca para revisarlo a mano: puede ser un preprint y su artículo, o dos cosas distintas.
# %%
# norm() deja el título comparable: minúsculas (tolower), sin acentos (chartr cambia letra por
# letra), solo letras y números (iconv quita lo que no es ASCII; gsub cambia signos por espacios).
norm <- function(t) {
  t <- iconv(chartr("áéíóúüñàèìòùâêîôûãõçäëïö", "aeiouunaeiouaeiouaocaeio", tolower(t)), "UTF-8", "ASCII", sub = "")
  trimws(gsub("[^a-z0-9]+", " ", t))
}
clave_titulo <- norm(todo$titulo)
clave_titulo[is.na(todo$titulo) | nchar(clave_titulo) <= 25] <- NA
# Cada registro empieza en su propio grupo; los que comparten DOI o título pasan al mismo.
grupo <- seq_len(nrow(todo))
repeat {
  antes <- grupo
  for (clave in list(todo$doi, clave_titulo)) {
    con <- !is.na(clave)
    grupo[con] <- ave(grupo[con], clave[con], FUN = min)   # ave(): a todos los que comparten clave les pone el grupo más chico
  }
  if (identical(antes, grupo)) break
}
todo$grupo <- grupo
tam <- table(grupo)
cat("Documentos distintos:", length(tam), "| grupos con duplicados:", sum(tam > 1),
    "| registros que sobran:", nrow(todo) - length(tam), "\n")
# %% [md]
# ## 5. Un registro por documento, lo más completo posible
#
# Para cada grupo:
#
# 1. se ordena del registro **más completo** (más datos llenos) al menos completo;
# 2. de cada columna se toma el primer dato que exista;
# 3. del resumen se toma **el más largo**;
# 4. se anota en `rellenado` qué datos le faltaban a alguno de los registros y se completaron con otro.
#
# El número de citas es distinto en cada base: queda el del registro principal.
# %%
# unir() recibe todos los registros de un documento (un grupo) y devuelve uno solo.
# order(-rowSums(!is.na(…))) pone primero el que tiene más datos llenos.
unir <- function(g) {
  g <- g[order(-rowSums(!is.na(g[COLUMNAS]))), ]
  uno <- g[1, COLUMNAS]
  for (col in COLUMNAS) {
    valores <- g[[col]][!is.na(g[[col]])]
    if (length(valores)) uno[[col]] <- if (col == "resumen") valores[which.max(nchar(valores))] else valores[1]
  }
  faltaba <- sapply(g[COLUMNAS], anyNA) & !is.na(unlist(uno))
  propios <- c("id_openalex", "eid_scopus")      # los identificadores no cuentan como relleno
  uno$rellenado <- paste(setdiff(COLUMNAS[faltaba], propios), collapse = "; ")
  uno$bases <- paste(sort(unique(g$base)), collapse = " + ")
  uno$n_registros <- nrow(g)
  uno$revisar <- if (length(unique(g$doi[!is.na(g$doi)])) > 1) "DOI distintos" else ""
  uno
}
# split() parte la tabla por grupo, lapply() aplica unir() a cada uno, do.call(rbind) los vuelve a juntar.
unido <- do.call(rbind, lapply(split(todo, todo$grupo), unir))
# %% [md]
# ## 6. ¿Qué ganamos?
# %%
cat("Registros antes:", nrow(todo), "| documentos después:", nrow(unido), "\n\n")
cat("De qué base viene cada documento:\n")
print(table(unido$bases))   # "OpenAlex + Scopus" = estaba en las dos; "Scopus" = solo en Scopus
cat("\nDocumentos donde un registro completó a otro:", sum(unido$rellenado != ""), "\n")
# Registros de OpenAlex sin resumen cuyo grupo sí consiguió uno.
sin_res <- todo$grupo[todo$base == "OpenAlex" & is.na(todo$resumen)]
con_res <- tapply(!is.na(todo$resumen), todo$grupo, any)   # tapply(…, any): ¿algún registro del grupo tiene resumen?
cat("Registros de OpenAlex sin resumen:", length(sin_res),
    "| recuperaron uno al unir:", sum(con_res[as.character(sin_res)]), "\n")
cat("Documentos que siguen sin resumen:", sum(is.na(unido$resumen)), "\n")
cat("Grupos para revisar a mano:", sum(unido$revisar != ""), "\n")
# Qué datos le faltaban a un registro de OpenAlex y los trajo su gemelo de la otra base.
# intersect() deja los grupos que están en las dos listas.
cat("\nDatos que la otra base le agregó a OpenAlex:\n")
for (col in c("doi", "resumen", "revista", "palabras_clave")) {
  oa_vacio <- todo$grupo[todo$base == "OpenAlex" & is.na(todo[[col]])]
  otra_llena <- todo$grupo[todo$base != "OpenAlex" & !is.na(todo[[col]])]
  cat(" ", col, ":", length(intersect(oa_vacio, otra_llena)), "\n")
}
if (SIMULADO) cat("\nRecuerda: es el ejemplo SIMULADO.\n")
# %% [md]
# ## 6b. Lo que solo trajo Scopus
#
# Estos documentos **no estaban** en el corpus de OpenAlex. Son la razón de buscar en dos bases. Lee algunos: ¿cumplen los criterios? ¿Por qué OpenAlex no los encontró (sin resumen, otro idioma, otra forma de escribir los términos)?
#
# **Qué deberías ver.** Cuántos son, de qué años y revistas, y sus primeros títulos.
# %%
solo_scopus <- unido[!grepl("OpenAlex", unido$bases), ]
cat("Documentos que solo están en Scopus:", nrow(solo_scopus), "\n")
if (nrow(solo_scopus)) {
  revistas <- head(sort(table(solo_scopus$revista), decreasing = TRUE), 6)
  print(data.frame(revista = substr(names(revistas), 1, 70), documentos = as.integer(revistas)), row.names = FALSE)
  print(substr(head(solo_scopus$titulo, 10), 1, 100))
}
# %% [md]
# ## 7. Revisar antes de confiar
#
# Una unión automática puede equivocarse. Mira algunos casos rellenados y todos los marcados para revisar.
# %%
head(unido[unido$rellenado != "", c("titulo", "bases", "rellenado")], 8)
head(unido[unido$revisar != "", c("titulo", "doi", "n_registros")], 8)
# %% [md]
# ## 8. Guardar
#
# El archivo `corpus_unido.csv` queda en el panel de archivos de Colab. Descárgalo si quieres conservarlo: Colab lo borra al cerrar la sesión.
# %%
nombre <- if (SIMULADO) "corpus_unido_SIMULADO.csv" else "corpus_unido.csv"
write.csv(unido, nombre, row.names = FALSE, na = "", fileEncoding = "UTF-8")
cat("Guardado:", nombre, "\n")
# %% [md]
# ## Para discutir
#
# 1. ¿Qué base traía más resúmenes? ¿Y más palabras clave?
# 2. ¿Encontraste algún grupo que **no** debió unirse?
# 3. ¿Qué anotarías en tu diagrama PRISMA o ROSES? (registros de cada base, duplicados eliminados y documentos que pasan a cribado).
# 4. ¿Vale la pena pagar Scopus para esta pregunta? ¿Cuántos de los que solo trajo Scopus servirían?
# 5. ¿Qué documentos sin resumen buscarías a mano?
