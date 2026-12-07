# %% [md]
# # Construir cadenas de búsqueda con litsearchr
# **Pregunta:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura y los sistemas alimentarios en México?
#
# **Antes de empezar, en Colab**
# 1. Menú *Entorno de ejecución → Cambiar tipo de entorno de ejecución → R*.
#    (Normalmente el cuaderno ya abre en R; compruébalo.)
# 2. Menú *Entorno de ejecución → Ejecutar todo*, o celda por celda. **No hay que subir archivos**: los datos se bajan desde GitHub.
#
# **La idea:** el programa propone términos; las personas deciden cuáles sirven y comprueban el resultado.
#
# Fuentes: Grames et al. (2019), https://doi.org/10.1111/2041-210X.13268 · viñeta del paquete, https://elizagrames.github.io/litsearchr/litsearchr_vignette.html
# %% [md]
# ## 0. Instalar
# `litsearchr` no está en CRAN: se instala desde GitHub. La instalación puede tardar varios minutos.
# %%
# Un paquete es un conjunto de funciones extra para R. Aquí se instalan solo los que faltan.
# CRAN es el repositorio oficial de paquetes; litsearchr se baja aparte, desde GitHub.
# Al final debe aparecer el número de versión de litsearchr: anótalo para tu reporte.
dependencias <- c("remotes", "changepoint", "SnowballC", "igraph", "ngram", "synthesisr", "stopwords", "tm", "jsonlite")
faltan <- dependencias[!sapply(dependencias, requireNamespace, quietly = TRUE)]
if (length(faltan)) install.packages(faltan)
if (!requireNamespace("litsearchr", quietly = TRUE))
  remotes::install_url("https://github.com/elizagrames/litsearchr/archive/refs/heads/main.tar.gz", upgrade = "never")
library(litsearchr)
packageVersion("litsearchr")
# %% [md]
# ### Datos del curso
# La siguiente celda baja los datos desde el repositorio del curso en GitHub. No hay que subir archivos.
# %%
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
# Si no existe la carpeta "datos", se crea y se bajan los archivos CSV (tablas de texto) del curso.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("bitacora_busqueda.csv", "corpus_crudo.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"))
    if (!file.exists(file.path("datos", archivo)))   # solo baja lo que falta
      download.file(paste0(BASE, archivo), file.path("datos", archivo), mode = "wb", quiet = TRUE)
}
# %% [md]
# ## 1. Búsqueda inicial
# Partimos de una búsqueda sencilla ya hecha en OpenAlex (el corpus del curso). Usamos los registros de la búsqueda en inglés.
# %%
# Se abre el corpus (conjunto de documentos) y se dejan los de la búsqueda en inglés.
# Se arma una tabla con título, resumen y palabras clave, y se quitan títulos repetidos o casi iguales.
# Verás cuántos registros había y cuántos quedan.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
crudo <- read.csv(file.path(DATOS, "corpus_crudo.csv"), encoding = "UTF-8", check.names = FALSE)
ingles <- crudo[crudo$busqueda == "en", ]
inicial <- data.frame(title = ingles$titulo, abstract = ingles$resumen, keywords = ingles$palabras_clave)
inicial <- litsearchr::remove_duplicates(inicial, field = "title", method = "string_osa")
cat(nrow(ingles), "registros;", nrow(inicial), "sin títulos duplicados\n")
# %% [md]
# **¿Tienes tus propias exportaciones** (Scopus, Web of Science en `.ris` o `.bib`)? Súbelas a una carpeta `mis_busquedas` y cambia `USAR_MIS_ARCHIVOS` a `TRUE`.
# %%
# Déjalo en FALSE para usar los datos del curso. "texto" junta título y resumen de cada documento.
USAR_MIS_ARCHIVOS <- FALSE
if (USAR_MIS_ARCHIVOS) {
  inicial <- litsearchr::import_results(directory = "mis_busquedas", verbose = TRUE)
  inicial <- litsearchr::remove_duplicates(inicial, field = "title", method = "string_osa")
}
texto <- paste(inicial$title, inicial$abstract)
# %% [md]
# ## 2. Extraer términos candidatos
# De dos lugares: frases de títulos y resúmenes, y palabras clave. En OpenAlex las palabras clave se asignan automáticamente, no las escriben las personas autoras.
# %%
# Primero se sacan frases de los títulos y resúmenes ("fakerake" es el método que las detecta);
# después, de las palabras clave. min_freq = 5: la frase debe aparecer al menos 5 veces.
# min_n = 2: solo frases de dos palabras o más. Puedes subir o bajar min_freq.
de_texto <- litsearchr::extract_terms(text = texto, method = "fakerake",
                                      min_freq = 5, ngrams = TRUE, min_n = 2, language = "English")
de_claves <- litsearchr::extract_terms(keywords = inicial$keywords, method = "tagged",
                                       min_freq = 5, ngrams = TRUE, min_n = 2, language = "English")
terminos <- unique(c(de_claves, de_texto))
cat(length(terminos), "frases candidatas\n")
# %% [md]
# ## 3. Red de coocurrencia
# Dos términos se unen si aparecen en los mismos documentos. Nos quedamos con los más conectados.
# %%
# Matriz documento-término: tabla con un documento por fila y un término por columna,
# que indica qué términos aparecen en cada documento. Con ella se arma la red.
matriz <- litsearchr::create_dfm(elements = texto, features = terminos)
# min_studies y min_occ piden un mínimo de 3 documentos y 3 apariciones para que un término entre.
red <- litsearchr::create_network(search_dfm = matriz, min_studies = 3, min_occ = 3)
# Fuerza de un término: cuánto se conecta con los demás. percent = 0.80 conserva los términos más
# fuertes que juntos suman cerca del 80 % de la fuerza total. Súbelo para obtener más términos o bájalo para menos.
corte <- litsearchr::find_cutoff(red, method = "cumulative", percent = 0.80, imp_method = "strength")
red_reducida <- litsearchr::reduce_graph(red, cutoff_strength = corte[1])
propuestos <- sort(litsearchr::get_keywords(red_reducida))
cat(length(propuestos), "términos propuestos\n")
print(propuestos)
# %% [md]
# ## 4. Agrupar en conceptos (trabajo de las personas)
# Se guarda la lista en `terminos_para_agrupar.csv`. Léela y decide qué sirve para cada concepto.
# Abajo hay un punto de partida **propuesto a mano, no producido por el programa**: edítalo.
# %%
# Guarda los términos propuestos con una columna "concepto" vacía, para que puedas clasificarlos.
# El programa no vuelve a leer ese archivo: tus decisiones se escriben en las tres listas de abajo.
write.csv(data.frame(termino = propuestos, concepto = ""), "terminos_para_agrupar.csv", row.names = FALSE)
# Edita estas listas (en inglés): una por cada concepto de la pregunta.
poblacion <- c("agriculture", "agricultural", "farmers", "food security", "food system", "maize", "coffee")
concepto  <- c("adaptation", "adaptive capacity", "resilience", "coping strategies")
contexto  <- c("Mexico", "Mexican")
grupos <- list(poblacion, concepto, contexto)
# %% [md]
# ## 5. Escribir la cadena
# `OR` dentro de cada concepto y `AND` entre conceptos.
# %%
# Arma la cadena con tus tres listas y pone entre comillas las frases exactas.
cadena <- litsearchr::write_search(groupdata = grupos, languages = "English", stemming = FALSE,
                                   closure = "none", exactphrase = TRUE, writesearch = FALSE, verbose = FALSE)
# Quita las barras invertidas, muestra la cadena y la guarda en cadena.txt.
cadena_limpia <- gsub("\\", "", cadena, fixed = TRUE)
cat(cadena_limpia, sep = "\n")
writeLines(cadena_limpia, "cadena.txt")
# %% [md]
# ## 6. Correr la cadena sobre el corpus
# Esto **imita** una búsqueda en título y resumen: sirve para comparar versiones, no sustituye a la base de datos.
# %%
# tiene() marca los documentos que contienen al menos un término de la lista.
# Busca desde el inicio de palabra: "farmers" no encuentra "farmer", pero "farm" encontraría ambos.
tiene <- function(docs, lista) {
  patron <- paste0("\\b(", paste(tolower(lista), collapse = "|"), ")")
  grepl(patron, tolower(docs), perl = TRUE)
}
# Para cada documento revisa los tres conceptos. "Recuperado" significa que cumple los tres.
# Verás cuántos documentos cumplen cada concepto y cuántos cumplen todos.
cumple <- sapply(grupos, function(g) tiene(texto, g))
colnames(cumple) <- c("poblacion", "concepto", "contexto")
recuperados <- rowSums(cumple) == length(grupos)
print(colSums(cumple))
cat("Cumplen los tres conceptos:", sum(recuperados), "de", length(texto), "\n")
# %% [md]
# ## 7. Comprobar con artículos conocidos
# Escribe títulos de artículos que **ya sabes** que son relevantes. Lo ideal es que no salgan de la misma búsqueda inicial: si salen de ella, el resultado se ve mejor de lo que es.
# %%
# Cambia estos títulos por los de tus artículos conocidos. Recall (exhaustividad) es la parte
# de los artículos conocidos que la búsqueda sí encontró.
conocidos <- c(
  "Maize Landraces and Adaptation to Climate Change in Mexico",
  "Crop yield simulations in Mexican agriculture for climate change adaptation"
)
litsearchr::check_recall(true_hits = conocidos, retrieved = inicial$title[recuperados])
# %% [md]
# La función muestra el título **más parecido** y su similitud. Lee los dos títulos: un parecido bajo significa que el artículo no se recuperó.
#
# ## 8. Llevarla a la base de datos
# Copia `cadena.txt` en la búsqueda avanzada de tu base y revisa la sintaxis (en Scopus, por ejemplo, va dentro de `TITLE-ABS-KEY( ... )`).
#
# Opcional, en OpenAlex: requiere **tu propia** clave gratuita (https://help.openalex.org/guides/authentication). No la escribas en un cuaderno que vayas a compartir.
# %%
# Déjalo en FALSE si no tienes clave. Con TRUE, R te pide la clave y muestra cuántos documentos
# encuentra OpenAlex con tu cadena. Solo los cuenta, no los descarga.
EN_VIVO <- FALSE
if (EN_VIVO) {
  if (!requireNamespace("openalexR", quietly = TRUE)) install.packages("openalexR")
  options(openalexR.apikey = readline("Clave de OpenAlex: "))
  una_linea <- gsub("[\r\n]+", " ", paste(cadena_limpia, collapse = " "))
  print(openalexR::oa_fetch(entity = "works", title_and_abstract.search = una_linea, count_only = TRUE))
}
# %% [md]
# ## Entregable
# - Un término que el programa propuso y no habías pensado:
# - Un término que descartaste y por qué:
# - Cadena final y fecha:
# - ¿Qué artículos conocidos no recuperó?
#
# **Para reportar:** búsqueda inicial, puntos de corte (`min_freq`, `percent`), versión del paquete y decisiones manuales. Pide a otra persona que revise la cadena (lista PRESS).
