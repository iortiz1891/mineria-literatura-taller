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
# **Por qué Scopus no está en el repositorio como OpenAlex:** sus registros tienen condiciones de uso y no se pueden publicar. Por eso el instructor comparte el archivo de Scopus aparte, solo con quienes toman el curso. Los bloques 3 a 5 siguen con los 754 de OpenAlex; en tu revisión, la unión de las dos bases es la que pasa a cribado.
#
# **Antes de empezar:** corre la práctica 2 de este cuaderno. Aquí se usan sus paquetes, la tabla `crudo` (los 797 de OpenAlex) y la función `normalizar()`.
# %% [md]
# ## 0. De dónde sale Scopus
#
# En la celda de Scopus, `FUENTE_SCOPUS` tiene dos opciones:
#
# | Opción | Qué necesitas | Qué pasa |
# |---|---|---|
# | `"archivo"` (la del curso) | el archivo `scopus.csv` que te comparte el instructor, o tu propia exportación de la web de Scopus | Se lee el archivo. Con el del curso, todos trabajan con la misma búsqueda real del 7 de diciembre. |
# | `"api"` | tu clave de la API de Scopus (gratuita en dev.elsevier.com, con el correo de tu institución) | Se bajan hoy los registros de las dos cadenas. La clave se escribe en un recuadro oculto y no queda en el cuaderno. |
#
# **Cómo subir el archivo:** descarga `scopus.csv` del enlace que te dio el instructor y arrástralo al panel de archivos de Colab (ícono de carpeta, a la izquierda). Debe llamarse exactamente `scopus.csv`.
#
# **El archivo del curso viene de la vista STANDARD de la API:** trae EID, DOI, título, año y revista, pero **no** resumen ni autores. Desde la red de tu institución, la API da la vista `"COMPLETE"`, con resumen y palabras clave; desde fuera, solo la `"STANDARD"`. Elige la tuya en `VISTA` si usas la API.
#
# **Para hacer tu propio `scopus.csv` desde la web:** en Scopus, *Advanced search*, pega cada cadena dentro de `TITLE-ABS-KEY( … )`, elige *Export → CSV* y marca autores, título, año, revista, DOI, **resumen**, palabras clave, tipo de documento y EID. Junta las dos exportaciones en un archivo.
#
# **No subas registros de Scopus a un repositorio público ni los compartas fuera del curso:** tienen condiciones de uso.
# %% [md]
# ## 1. OpenAlex en el formato común
#
# Cada base llama distinto a sus columnas. Antes de juntarlas hay que usar **los mismos nombres**:
#
# `base`, `id_openalex`, `eid_scopus`, `doi`, `titulo`, `anio`, `revista`, `autores`, `tipo`, `resumen`, `palabras_clave`, `citas`
#
# **Qué deberías ver.** Los 797 registros de OpenAlex y los nombres de sus columnas.
# %%
# transmute() arma una tabla nueva: a la izquierda el nombre común, a la derecha la columna de OpenAlex.
# across(everything(), as.character) deja todo como texto, para poder juntar después con Scopus.
openalex <- crudo |>
  transmute(base = "OpenAlex", id_openalex = id, doi, titulo, anio, revista = fuente, autores, tipo,
            resumen, palabras_clave, citas) |>
  mutate(across(everything(), as.character))
cat("OpenAlex:", nrow(openalex), "registros\n")
names(openalex)
# %% [md]
# ## 2. Scopus en el mismo formato
#
# **Tu decisión.** Elige `FUENTE_SCOPUS` (y, si usas la API, `VISTA`).
#
# - **Archivo:** se lee `scopus.csv`.
# - **API:** `rscopus::scopus_search()` hace lo mismo que la práctica 1a, pero baja **todos** los registros de cada cadena. Pide la clave con `getPass()`.
#
# En los dos casos, `rename()` pone los nombres comunes. Si Scopus no trae una columna (por ejemplo, el resumen), simplemente no aparece y al juntar queda vacía.
#
# **Qué deberías ver.** Con el archivo del curso: `Scopus: 375 registros` (372 de la cadena en inglés y 3 de la cadena en español, el 7 de diciembre).
# %%
FUENTE_SCOPUS <- "archivo"   # "archivo" o "api"
VISTA <- "STANDARD"           # con la API: "COMPLETE" si estás en la red de tu institución
# Las dos cadenas ampliadas del curso: las mismas que se usaron en OpenAlex.
CADENAS <- c(
  en = '("climate change" OR "climate variability") AND (adaptation OR "adaptive capacity" OR resilience OR coping) AND (agriculture OR "food security" OR farmers OR smallholders OR maize OR coffee OR milpa OR fisheries OR livestock) AND Mexico',
  es = '("cambio climático" OR "variabilidad climática") AND (adaptación OR "capacidad adaptativa" OR resiliencia OR afrontamiento) AND (agricultura OR "seguridad alimentaria" OR campesinos OR agricultores OR maíz OR café OR milpa OR pesca OR ganadería) AND México')
# Nombre común = nombre en la API de Scopus o en la exportación de la web.
NOMBRES_API <- c(eid_scopus = "eid", doi = "prism:doi", titulo = "dc:title", anio = "prism:coverDate",
                 revista = "prism:publicationName", autores = "dc:creator", tipo = "subtypeDescription",
                 resumen = "dc:description", palabras_clave = "authkeywords", citas = "citedby-count")
NOMBRES_WEB <- c(eid_scopus = "EID", doi = "DOI", titulo = "Title", anio = "Year", revista = "Source title",
                 autores = "Authors", tipo = "Document Type", resumen = "Abstract",
                 palabras_clave = "Author Keywords", citas = "Cited by")

if (FUENTE_SCOPUS == "api") {
  if (!requireNamespace("rscopus", quietly = TRUE)) install.packages("rscopus")
  if (!requireNamespace("getPass", quietly = TRUE)) install.packages("getPass")
  clave <- gsub("[[:space:]\"']", "", getPass::getPass("Clave API de Scopus"))   # no se ve ni se guarda
  # Una búsqueda por cadena; max_count = Inf baja todas las páginas.
  bajar <- function(cadena) {
    r <- rscopus::scopus_search(paste0("TITLE-ABS-KEY(", cadena, ")"), api_key = clave, view = VISTA,
                                count = 25, max_count = Inf, verbose = FALSE)
    cat("Scopus:", r$total_results, "registros para esta cadena\n")
    rscopus::gen_entries_to_df(r$entries)$df
  }
  scopus <- bind_rows(lapply(CADENAS, bajar)) |> rename(any_of(NOMBRES_API)) |>
    mutate(anio = substr(anio, 1, 4))   # la fecha viene completa: se deja el año
  rm(clave)
}
if (FUENTE_SCOPUS == "archivo") {
  scopus <- read.csv("scopus.csv", check.names = FALSE, fileEncoding = "UTF-8-BOM") |> rename(any_of(NOMBRES_WEB))
}
# Se dejan solo las columnas comunes, todo como texto, y se anota la base.
scopus <- scopus |> select(any_of(names(NOMBRES_WEB))) |> mutate(across(everything(), as.character), base = "Scopus")
cat("Scopus:", nrow(scopus), "registros\n")
# %% [md]
# ## 3. Juntar y limpiar
#
# `bind_rows()` pone una tabla debajo de la otra. Si a una base le falta una columna, la llena con `NA` (vacío).
#
# Luego se limpia:
#
# - etiquetas como `<i>` dentro del texto, y espacios de más;
# - lo que no es un dato real (celdas vacías, `[No abstract available]`) pasa a `NA`;
# - el DOI, siempre en minúsculas y sin `https://doi.org/`;
# - la nota de derechos (`© ...`) al final de algunos resúmenes.
#
# **Qué deberías ver.** `Registros juntos: 1172` con el archivo del curso (797 + 375).
# %%
limpiar <- function(x) {
  x <- x |> str_replace_all("<[^>]+>", " ") |> str_squish()    # quita etiquetas y espacios de más
  replace(x, x %in% c("", "NA", "[No abstract available]", "[No author name available]"), NA)
}
todo <- bind_rows(openalex, scopus) |>
  mutate(across(-base, limpiar),
         doi = str_remove(str_to_lower(doi), "^https?://(dx\\.)?doi\\.org/"),
         resumen = limpiar(str_remove(resumen, "\\s*©[^©]{0,150}$")))
cat("Registros juntos:", nrow(todo), "\n")
# %% [md]
# ## 4. ¿Qué tan completa viene cada base?
#
# Porcentaje de registros que **sí** traen cada dato.
#
# **Qué deberías ver.** Una fila por base. Con el archivo del curso, Scopus tiene 0 % de resumen, autores y palabras clave: la vista STANDARD no los trae.
# %%
# mean(!is.na(x)) es la proporción de celdas llenas; por 100, el porcentaje.
todo |> group_by(base) |>
  summarise(across(c(doi, resumen, autores, revista, palabras_clave), ~ round(100 * mean(!is.na(.x)))))
# %% [md]
# ## 5. Encontrar duplicados con una red
#
# Dos registros son el mismo documento si comparten el **DOI** o el **título normalizado**. Los títulos muy cortos, como "Introducción", no se usan para comparar.
#
# **La idea.** Piensa en una red: cada registro se conecta con su DOI y con su título. Si el registro A comparte el DOI con B, y B comparte el título con C, los tres quedan conectados. Cada grupo de registros conectados es **un documento**. `igraph::components()` encuentra esos grupos.
#
# **Qué deberías ver.** Con el archivo del curso: `890 documentos distintos`, `274 grupos con duplicados` y `282 registros que sobran`.
# %%
todo <- todo |> mutate(registro = paste0("r", row_number()),              # un nombre para cada registro
                       clave_titulo = normalizar(titulo),
                       clave_titulo = if_else(nchar(clave_titulo) > 25, clave_titulo, NA))
# Las conexiones de la red: registro – DOI y registro – título (solo donde hay dato).
conexiones <- bind_rows(
  todo |> filter(!is.na(doi))          |> transmute(registro, clave = paste("doi:", doi)),
  todo |> filter(!is.na(clave_titulo)) |> transmute(registro, clave = paste("titulo:", clave_titulo)))
red <- igraph::graph_from_data_frame(conexiones, directed = FALSE,
                                     vertices = unique(c(todo$registro, conexiones$clave)))
todo$grupo <- igraph::components(red)$membership[todo$registro]   # el grupo de cada registro
cat("Documentos distintos:", n_distinct(todo$grupo),
    "| grupos con duplicados:", sum(table(todo$grupo) > 1),
    "| registros que sobran:", nrow(todo) - n_distinct(todo$grupo), "\n")
# %% [md]
# ## 6. Un registro por documento, lo más completo posible
#
# Para cada grupo:
#
# 1. se ordenan sus registros del **más completo** (más datos llenos) al menos completo;
# 2. de cada columna se toma el primer dato que exista (`first(na.omit(...))`);
# 3. del resumen se toma **el más largo**;
# 4. se anota de qué bases viene, cuántos registros tenía y si hay **DOI distintos**, que hay que revisar a mano: puede ser un preprint y su artículo, o dos cosas distintas.
#
# El número de citas es distinto en cada base: queda el del registro más completo.
#
# **Qué deberías ver.** Los primeros documentos unidos, con sus bases.
# %%
# el_mas_largo() devuelve el texto con más caracteres (o NA si no hay ninguno).
el_mas_largo <- function(x) { x <- na.omit(x); if (length(x)) x[which.max(nchar(x))] else NA }
unido <- todo |>
  mutate(llenos = rowSums(!is.na(pick(id_openalex:citas)))) |>   # cuántos datos tiene cada registro
  arrange(grupo, desc(llenos)) |>                                # en cada grupo, el más completo primero
  group_by(grupo) |>
  summarise(revisar     = if_else(n_distinct(na.omit(doi)) > 1, "DOI distintos", ""),   # antes de resumir el DOI
            bases       = paste(sort(unique(base)), collapse = " + "),
            n_registros = n(),
            resumen     = el_mas_largo(resumen),
            across(c(id_openalex, eid_scopus, doi, titulo, anio, revista, autores, tipo, palabras_clave, citas),
                   ~ first(na.omit(.x))))
unido |> select(titulo, bases, n_registros) |> mutate(titulo = str_trunc(titulo, 70)) |> head()
# %% [md]
# ## 7. ¿Qué ganamos?
#
# **Qué deberías ver.** Con el archivo del curso: 516 documentos solo en OpenAlex, 256 en las dos bases y **118 solo en Scopus**. Como el archivo no trae resúmenes, Scopus no le agrega resúmenes a OpenAlex: su aporte son documentos nuevos (y una revista que faltaba).
# %%
cat("Registros antes:", nrow(todo), "| documentos después:", nrow(unido), "\n")
# "OpenAlex + Scopus" = estaba en las dos; "Scopus" = solo en Scopus.
count(unido, bases)
cat("Documentos que siguen sin resumen:", sum(is.na(unido$resumen)),
    "| grupos para revisar a mano:", sum(unido$revisar != ""), "\n")
# Para cada dato: ¿en cuántos documentos OpenAlex lo tenía vacío y la otra base sí lo traía?
todo |> group_by(grupo) |>
  summarise(across(c(doi, resumen, revista, palabras_clave),
                   ~ any(base == "OpenAlex" & is.na(.x)) & any(base != "OpenAlex" & !is.na(.x)))) |>
  summarise(across(-grupo, sum))
# %% [md]
# ## 7b. Lo que solo trajo Scopus
#
# Estos documentos **no estaban** en el corpus de OpenAlex. Son la razón de buscar en dos bases. Lee algunos: ¿cumplen los criterios? ¿Por qué OpenAlex no los encontró (sin resumen, otro idioma, otra forma de escribir los términos)?
#
# **Qué deberías ver.** 118 documentos, sus revistas más frecuentes y los primeros títulos. Ninguno trae resumen: para cribarlos habrá que buscarlo.
# %%
solo_scopus <- unido |> filter(!str_detect(bases, "OpenAlex"))
cat("Documentos que solo están en Scopus:", nrow(solo_scopus), "\n")
count(solo_scopus, revista, sort = TRUE) |> head(6)
solo_scopus |> select(anio, titulo) |> mutate(titulo = str_trunc(titulo, 90)) |> head(10)
# %% [md]
# ## 8. Revisar antes de confiar
#
# Una unión automática puede equivocarse. Mira los grupos marcados con **DOI distintos**: ¿son el mismo documento?
# %%
unido |> filter(revisar != "") |> select(titulo, doi, n_registros) |> mutate(titulo = str_trunc(titulo, 70)) |> head(8)
# %% [md]
# ## 9. Guardar
#
# El archivo `corpus_unido.csv` queda en el panel de archivos de Colab. Descárgalo si quieres conservarlo: Colab lo borra al cerrar la sesión. Como tiene registros de Scopus, no lo publiques.
# %%
write.csv(unido, "corpus_unido.csv", row.names = FALSE, na = "", fileEncoding = "UTF-8")
cat("Guardado: corpus_unido.csv\n")
# %% [md]
# ## Para discutir
#
# 1. ¿Qué base traía más resúmenes? ¿Y más palabras clave?
# 2. ¿Encontraste algún grupo que **no** debió unirse?
# 3. ¿Qué anotarías en tu diagrama PRISMA o ROSES? (registros de cada base, duplicados eliminados y documentos que pasan a cribado).
# 4. ¿Vale la pena pagar Scopus para esta pregunta? ¿Cuántos de los que solo trajo Scopus servirían?
# 5. ¿Qué documentos sin resumen buscarías a mano?
