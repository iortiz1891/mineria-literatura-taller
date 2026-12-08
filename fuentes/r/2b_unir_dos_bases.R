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
# **Qué necesitas:** Colab con R. No hay que instalar paquetes.
#
# **Si no tienes Scopus, el cuaderno funciona igual:** crea un ejemplo **simulado** para que practiques. Sus resultados no dicen nada sobre Scopus.
#
# Esta práctica no cambia el corpus que usan los demás cuadernos.
# %% [md]
# ## 0. Las dos búsquedas
#
# **OpenAlex** (abierta). Ya está descargada: es el corpus mejorado del curso, con las cadenas ampliadas.
#
# **Scopus** (necesita acceso institucional). Si lo tienes:
#
# 1. En Scopus abre *Advanced search* y pega:
#
# `TITLE-ABS-KEY(("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico)`
#
# 2. Elige *Export → CSV* y marca autores, título, año, revista, DOI, **resumen**, palabras clave, tipo de documento y EID.
# 3. Cambia el nombre del archivo a `scopus.csv`.
# 4. En Colab, abre el panel de archivos (ícono de carpeta, a la izquierda) y arrastra ahí `scopus.csv`.
#
# **No subas tu exportación de Scopus a un repositorio público:** tiene condiciones de uso.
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
# Ahora Scopus. Si existe `scopus.csv`, se usa. Si no, se crea el **ejemplo simulado**: se toman 80 registros de OpenAlex, se les cambia la forma del título y del DOI, y se borran 25 resúmenes del lado de OpenAlex para que veas cómo se rellenan.
# %%
if (file.exists("scopus.csv")) {
  SIMULADO <- FALSE
  s <- read.csv("scopus.csv", check.names = FALSE, fileEncoding = "UTF-8-BOM")
  col <- function(nombre) if (nombre %in% names(s)) s[[nombre]] else rep(NA, nrow(s))
  stopifnot("Title" %in% names(s))
  scopus <- tabla("Scopus", eid_scopus = col("EID"), doi = col("DOI"), titulo = col("Title"),
                  anio = col("Year"), revista = col("Source title"), autores = col("Authors"),
                  tipo = col("Document Type"), resumen = col("Abstract"),
                  palabras_clave = col("Author Keywords"), citas = col("Cited by"))
} else {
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
cat(if (SIMULADO) "ATENCION: ejemplo SIMULADO, no son datos de Scopus.\n" else "Usando tu archivo scopus.csv\n")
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
todo <- rbind(openalex, scopus)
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
    grupo[con] <- ave(grupo[con], clave[con], FUN = min)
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
unido <- do.call(rbind, lapply(split(todo, todo$grupo), unir))
# %% [md]
# ## 6. ¿Qué ganamos?
# %%
cat("Registros antes:", nrow(todo), "| documentos después:", nrow(unido), "\n\n")
cat("De qué base viene cada documento:\n")
print(table(unido$bases))
cat("\nDocumentos donde un registro completó a otro:", sum(unido$rellenado != ""), "\n")
# Registros de OpenAlex sin resumen cuyo grupo sí consiguió uno.
sin_res <- todo$grupo[todo$base == "OpenAlex" & is.na(todo$resumen)]
con_res <- tapply(!is.na(todo$resumen), todo$grupo, any)
cat("Registros de OpenAlex sin resumen:", length(sin_res),
    "| recuperaron uno al unir:", sum(con_res[as.character(sin_res)]), "\n")
cat("Documentos que siguen sin resumen:", sum(is.na(unido$resumen)), "\n")
cat("Grupos para revisar a mano:", sum(unido$revisar != ""), "\n")
if (SIMULADO) cat("\nRecuerda: es el ejemplo SIMULADO.\n")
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
# 4. ¿Qué documentos sin resumen buscarías a mano?
