# %% [md]
# # 1b. Construir cadenas de búsqueda con litsearchr
#
# **Pregunta:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México?
#
# **Para qué sirve.** Cuando escribes una búsqueda, usas las palabras que conoces. Otras personas usan otras: "resilience", "coping strategies", "milpa". Este cuaderno te ayuda a descubrir términos que aparecen en los documentos y a armar con ellos una cadena mejor.
#
# **La idea central:** el programa **propone** términos; las personas **deciden** cuáles sirven y comprueban el resultado.
#
# **Dónde estamos en la revisión:** al principio, al diseñar la búsqueda. Es un complemento del cuaderno 1.
#
# **Qué necesitas:** Colab con internet. Haber visto el cuaderno 1 ayuda.
#
# **Qué tendrás al final:** una lista de términos candidatos, una cadena de búsqueda en el archivo `cadena.txt` y una comprobación con artículos conocidos.
#
# **Antes de empezar, en Colab**
#
# 1. Menú *Entorno de ejecución → Cambiar tipo de entorno de ejecución → R*. Normalmente el cuaderno ya abre en R; compruébalo.
# 2. Ejecuta celda por celda con el botón de play o con **Shift+Enter**, en orden. También puedes usar *Entorno de ejecución → Ejecutar todo*.
# 3. **No hay que subir archivos:** los datos se bajan desde GitHub.
#
# La copia publicada de este cuaderno no trae resultados guardados. Por eso aquí se describe qué tipo de salida verás, no los números exactos.
#
# Fuentes: Grames et al. (2019), https://doi.org/10.1111/2041-210X.13268 · viñeta del paquete, https://elizagrames.github.io/litsearchr/litsearchr_vignette.html
# %% [md]
# ## 0. Instalar
#
# Un **paquete** es un conjunto de herramientas extra para R. `litsearchr` es un paquete para ayudar a construir búsquedas. No está en CRAN (el repositorio oficial), así que se instala desde GitHub.
#
# **Qué deberías ver.** Muchos mensajes de instalación y, al final, un número de versión. Anótalo: sirve para que otra persona repita tu trabajo.
#
# **Paciencia:** la instalación puede tardar varios minutos. Mientras la celda siga girando, no la detengas.
# %%
# Un paquete es un conjunto de funciones extra para R. Aquí se instalan solo los que faltan.
# CRAN es el repositorio oficial de paquetes; litsearchr se baja aparte, desde GitHub.
# Al final debe aparecer el número de versión de litsearchr: anótalo para tu reporte.
dependencias <- c("remotes", "changepoint", "SnowballC", "igraph", "ngram", "synthesisr", "stopwords", "tm", "jsonlite")
# requireNamespace() responde TRUE si el paquete ya está instalado; se instalan solo los que faltan.
faltan <- dependencias[!sapply(dependencias, requireNamespace, quietly = TRUE)]
if (length(faltan)) install.packages(faltan)
if (!requireNamespace("litsearchr", quietly = TRUE))
  remotes::install_url("https://github.com/elizagrames/litsearchr/archive/refs/heads/main.tar.gz", upgrade = "never")
library(litsearchr)
packageVersion("litsearchr")
# %% [md]
# ## 1. Búsqueda inicial
#
# Partimos de una búsqueda sencilla ya hecha en OpenAlex. El **corpus** es el conjunto de documentos que salió de ella. Usamos solo los registros de la búsqueda en inglés.
#
# **Qué vamos a hacer.** Quitar **duplicados**: el mismo documento repetido. A veces el título cambia muy poco. "Maize and drought in Mexico" y "Maize and drought in Mexico." son casi iguales. `litsearchr` compara los títulos y quita los repetidos o casi iguales.
#
# **Por qué.** Un documento repetido haría que sus palabras contaran dos veces.
#
# **Qué deberías ver.** Una línea con cuántos registros había y cuántos quedan sin títulos duplicados, y algunos de los pares que se consideraron el mismo documento.
# %%
# Se abre el corpus (conjunto de documentos) y se dejan los de la búsqueda en inglés.
# Se arma una tabla con título, resumen y palabras clave, y se quitan títulos repetidos o casi iguales.
# Verás cuántos registros había y cuántos quedan.
crudo <- leer("corpus_crudo.csv")   # leer() se preparó al inicio del cuaderno
ingles <- crudo[crudo$busqueda == "en", ]
inicial <- data.frame(title = ingles$titulo, abstract = ingles$resumen, keywords = ingles$palabras_clave)
# remove_duplicates() quita títulos repetidos. "string_osa" mide cuántas letras hay que cambiar
# para pasar de un título a otro: así también detecta títulos casi iguales.
inicial <- litsearchr::remove_duplicates(inicial, field = "title", method = "string_osa")
cat(nrow(ingles), "registros;", nrow(inicial), "sin títulos duplicados\n\n")
# Para ver qué se quitó: find_duplicates() da el mismo número de grupo a los títulos que considera iguales.
# Se muestran los grupos que tienen más de un título.
ingles |> mutate(grupo = synthesisr::find_duplicates(titulo, method = "string_osa", to_lower = TRUE, rm_punctuation = TRUE)) |>
  group_by(grupo) |> filter(n() > 1) |> ungroup() |> arrange(grupo) |> select(grupo, anio, titulo) |> head(8)
# %% [md]
# **¿Tienes tus propias exportaciones** (Scopus o Web of Science en `.ris` o `.bib`)? Súbelas a una carpeta `mis_busquedas` y cambia `USAR_MIS_ARCHIVOS` a `TRUE`. Si no, deja `FALSE`.
#
# Esta celda también crea `texto`: el título y el resumen de cada documento, pegados. Verás cuántos documentos hay y el inicio del primero.
# %%
# Déjalo en FALSE para usar los datos del curso. "texto" junta título y resumen de cada documento.
USAR_MIS_ARCHIVOS <- FALSE
if (USAR_MIS_ARCHIVOS) {
  # import_results() lee los archivos exportados de tus bases (RIS, BibTeX, CSV) de esa carpeta.
  inicial <- litsearchr::import_results(directory = "mis_busquedas", verbose = TRUE)
  inicial <- litsearchr::remove_duplicates(inicial, field = "title", method = "string_osa")
}
texto <- paste(inicial$title, inicial$abstract)
cat(length(texto), "documentos. Así empieza el primero:\n", str_trunc(texto[1], 300), "\n")
# %% [md]
# ## 2. Extraer términos candidatos
#
# **Qué vamos a hacer.** Buscar frases de dos o más palabras que se repiten, en dos lugares:
#
# - los títulos y resúmenes (método llamado `fakerake`);
# - las **palabras clave** de cada registro. En OpenAlex se asignan automáticamente; no las escriben las personas autoras.
#
# **Por qué.** Frases como "food security" o "adaptive capacity" dicen más que palabras sueltas.
#
# Dos ajustes que verás en el código:
#
# - `min_freq = 5`: la frase debe aparecer al menos 5 veces.
# - `min_n = 2`: la frase debe tener al menos 2 palabras.
#
# **Qué deberías ver.** El número de frases candidatas y algunos ejemplos de cada fuente. Muchas no servirán. Es normal.
#
# **Prueba tú:** sube `min_freq` a 10 en las dos llamadas. Debes obtener menos frases o las mismas. Anota el valor que uses al final.
# %%
# Primero se sacan frases de los títulos y resúmenes ("fakerake" es el método que las detecta);
# después, de las palabras clave. min_freq = 5: la frase debe aparecer al menos 5 veces.
# min_n = 2: solo frases de dos palabras o más. Puedes subir o bajar min_freq.
de_texto <- litsearchr::extract_terms(text = texto, method = "fakerake",
                                      min_freq = 5, ngrams = TRUE, min_n = 2, language = "English")
# method = "tagged": usa las palabras clave que pusieron los autores, tal cual.
de_claves <- litsearchr::extract_terms(keywords = inicial$keywords, method = "tagged",
                                       min_freq = 5, ngrams = TRUE, min_n = 2, language = "English")
terminos <- unique(c(de_claves, de_texto))   # unique() junta las dos listas sin repetir
cat(length(terminos), "frases candidatas:", length(de_claves), "de palabras clave y", length(de_texto), "de títulos y resúmenes\n\n")
cat("Ejemplos de palabras clave:", paste(head(de_claves, 8), collapse = " · "), "\n")
cat("Ejemplos de títulos y resúmenes:", paste(head(de_texto, 8), collapse = " · "), "\n")
# %% [md]
# ## 3. Red de coocurrencia
#
# **Coocurrencia** significa aparecer juntos. Si "food security" y "smallholder farmers" salen en el mismo documento, coocurren una vez.
#
# Un ejemplo pequeño, con tres documentos:
#
# | Documento | maize | drought | migration |
# |---|---|---|---|
# | 1 | sí | sí | no |
# | 2 | sí | sí | no |
# | 3 | no | sí | sí |
#
# La tabla anterior es una **matriz documento-término**. A partir de ella se dibuja una **red**: cada término es un punto (**nodo**) y dos términos se unen con una línea (**enlace**) si aparecen en los mismos documentos. "maize" y "drought" quedan unidos con más peso que "drought" y "migration".
#
# **Qué vamos a hacer.** Armar esa red y quedarnos con los términos más conectados. La **fuerza** de un término es cuánto se conecta con los demás.
#
# **Qué deberías ver.** El tamaño de la red, los 10 términos más conectados, una gráfica con la fuerza de cada término y la línea de corte, y la lista de términos propuestos en orden alfabético.
#
# **Prueba tú:** en `percent = 0.80`, usa `0.60` para una lista más corta o `0.90` para una más larga.
#
# **Cuidado:** muy conectado no significa relevante. Un término muy general puede salir muy conectado.
# %%
# Matriz documento-término: tabla con un documento por fila y un término por columna,
# que indica qué términos aparecen en cada documento. Con ella se arma la red.
matriz <- litsearchr::create_dfm(elements = texto, features = terminos)
# min_studies y min_occ piden un mínimo de 3 documentos y 3 apariciones para que un término entre.
red <- litsearchr::create_network(search_dfm = matriz, min_studies = 3, min_occ = 3)
# La red es un objeto de igraph: vcount() cuenta nodos (términos) y ecount() enlaces.
cat("Red:", igraph::vcount(red), "términos y", igraph::ecount(red), "enlaces\n\n")
# strength() da la fuerza de cada término. Los 10 más conectados:
fuerza <- sort(igraph::strength(red), decreasing = TRUE)
head(fuerza, 10)
# Fuerza de un término: cuánto se conecta con los demás. percent = 0.80 conserva los términos más
# fuertes que juntos suman cerca del 80 % de la fuerza total. Súbelo para obtener más términos o bájalo para menos.
# find_cutoff() calcula el valor de fuerza que separa los términos que se quedan;
# reduce_graph() quita los que quedan por debajo; get_keywords() lista los que sobreviven.
corte <- litsearchr::find_cutoff(red, method = "cumulative", percent = 0.80, imp_method = "strength")
red_reducida <- litsearchr::reduce_graph(red, cutoff_strength = corte[1])
# Cada punto es un término, ordenados de menor a mayor fuerza. Se quedan los que están arriba de la línea roja.
# log = "y" usa escala logarítmica: así "climate change", que es mucho más fuerte, no aplasta a los demás.
plot(sort(fuerza), log = "y", xlab = "términos (de menor a mayor fuerza)", ylab = "fuerza (escala logarítmica)", main = "¿Dónde se corta?")
abline(h = corte[1], col = "red")
propuestos <- sort(litsearchr::get_keywords(red_reducida))
cat(length(propuestos), "términos propuestos\n")
print(propuestos)
# %% [md]
# ## 4. Agrupar en conceptos (trabajo de las personas)
#
# Ahora decides tú. Lee la lista y pregunta, para cada término: ¿es del fenómeno, de la población, del concepto, del contexto o no sirve?
#
# La pregunta tiene **cuatro conceptos**: el fenómeno (cambio climático), la población (agricultura), el concepto (adaptación) y el contexto (México). Si falta uno, la cadena deja de exigirlo y trae muchos documentos que no son del tema: sin la lista del fenómeno, esta cadena encontraba en OpenAlex 1777 registros.
#
# **Qué vamos a hacer.** Guardar la lista en `terminos_para_agrupar.csv` y definir cuatro listas, una por concepto.
#
# Las listas del código son un punto de partida **propuesto a mano, no producido por el programa**. Edítalas.
#
# **Cómo editar sin romper nada.** Cada término va entre comillas y se separa con comas:
# `c("adaptation", "resilience")`
#
# **Qué deberías ver.** Tus cuatro listas. En el panel de archivos de Colab (icono de carpeta) aparece `terminos_para_agrupar.csv`. Es solo para tu revisión: el programa no lo vuelve a leer.
#
# **Piensa:** ¿qué términos en inglés usaría alguien que estudia pesca? ¿Están en la lista de población?
# %%
# Guarda los términos propuestos con una columna "concepto" vacía, para que puedas clasificarlos.
# El programa no vuelve a leer ese archivo: tus decisiones se escriben en las cuatro listas de abajo.
write.csv(data.frame(termino = propuestos, concepto = ""), "terminos_para_agrupar.csv", row.names = FALSE)
# Edita estas listas (en inglés): una por cada concepto de la pregunta.
fenomeno  <- c("climate change")
poblacion <- c("agriculture", "agricultural", "farmers", "food security", "food system", "maize", "coffee")
concepto  <- c("adaptation", "adaptive capacity", "resilience", "coping strategies")
contexto  <- c("Mexico", "Mexican")
grupos <- list(fenomeno, poblacion, concepto, contexto)
cat("Fenómeno: ", paste(fenomeno, collapse = ", "), "\nPoblación:", paste(poblacion, collapse = ", "), "\nConcepto: ", paste(concepto, collapse = ", "),
    "\nContexto: ", paste(contexto, collapse = ", "), "\n")
# %% [md]
# ## 5. Escribir la cadena
#
# **Qué vamos a hacer.** Unir tus listas: `OR` dentro de cada concepto y `AND` entre conceptos. Las frases de varias palabras van entre comillas.
#
# Con listas cortas, la forma sería:
# `"climate change" AND (maize OR coffee) AND (adaptation OR resilience) AND (Mexico OR Mexican)`
#
# Lo que imprima el programa puede diferir en detalles de formato.
#
# **Qué deberías ver.** Tu cadena completa. También se guarda en `cadena.txt`.
# %%
# Arma la cadena con tus cuatro listas y pone entre comillas las frases exactas.
# write_search() une cada lista con OR y las cuatro listas con AND. exactphrase = TRUE pone las frases
# entre comillas; stemming = FALSE no recorta palabras a su raíz; writesearch = FALSE no escribe archivo.
cadena <- litsearchr::write_search(groupdata = grupos, languages = "English", stemming = FALSE,
                                   closure = "none", exactphrase = TRUE, writesearch = FALSE, verbose = FALSE)
# Quita las barras invertidas, muestra la cadena y la guarda en cadena.txt.
# gsub() reemplaza todas las apariciones; fixed = TRUE busca el texto tal cual (sin expresión regular).
cadena_limpia <- gsub("\\", "", cadena, fixed = TRUE)
cat(cadena_limpia, sep = "\n")
writeLines(cadena_limpia, "cadena.txt")
# %% [md]
# ## 6. Probar la cadena sobre el corpus
#
# Esto **imita** una búsqueda en título y resumen. Sirve para comparar versiones de tu cadena. No sustituye a la base de datos, y solo mira documentos que ya estaban en el corpus: no puede mostrarte lo que falta fuera de él.
#
# **Un detalle que importa.** La función busca desde el **inicio** de la palabra. `farm` encuentra "farm", "farmer" y "farmers". `farmers` no encuentra "farmer".
#
# **Qué deberías ver.** Cuántos documentos cumplen cada concepto y cuántos cumplen los cuatro a la vez. El último número nunca es mayor que los anteriores, por el `AND`.
#
# **Prueba tú:** agrega un término a `poblacion` en la celda del paso 4. Vuelve a ejecutar desde ahí. ¿Cambia el total?
# %%
# tiene() marca los documentos que contienen al menos un término de la lista.
# Busca desde el inicio de palabra: "farmers" no encuentra "farmer", pero "farm" encontraría ambos.
tiene <- function(docs, lista) {
  # paste(collapse = "|") une los términos con |, que en una expresión regular significa "o".
  # \\b marca el inicio de palabra.
  patron <- paste0("\\b(", paste(lista, collapse = "|"), ")")
  str_detect(docs, regex(patron, ignore_case = TRUE))   # ignore_case = TRUE: sin distinguir mayúsculas
}
# Para cada documento revisa los cuatro conceptos. "Recuperado" significa que cumple los cuatro.
# Verás cuántos documentos cumplen cada concepto y cuántos cumplen todos.
# sapply() aplica tiene() a cada concepto: sale una tabla con un documento por fila y un concepto
# por columna (TRUE/FALSE). rowSums() cuenta cuántos conceptos cumple cada documento.
cumple <- sapply(grupos, function(g) tiene(texto, g))
colnames(cumple) <- c("fenomeno", "poblacion", "concepto", "contexto")
recuperados <- rowSums(cumple) == length(grupos)
print(colSums(cumple))
cat("Cumplen los cuatro conceptos:", sum(recuperados), "de", length(texto), "\n")
# %% [md]
# ## 7. Comprobar con artículos conocidos
#
# **Recall** (en español, exhaustividad o sensibilidad) es la parte de los artículos conocidos que tu búsqueda sí encontró. Si conoces 4 y recupera 3, el recall es 3 de 4.
#
# **Qué vamos a hacer.** Dar títulos de artículos que **ya sabes** que son relevantes y ver si están entre los recuperados.
#
# **Ojo con este ejemplo:** los dos títulos escritos en el código vienen del mismo corpus. Sirven para ver cómo funciona. En tu revisión, usa artículos que conozcas por otra vía. Si salen de la misma búsqueda inicial, el resultado se ve mejor de lo que es.
#
# **Qué deberías ver.** Para cada título conocido, el título recuperado **más parecido** y su similitud. Lee los dos. La función siempre propone uno, aunque no sea el mismo artículo. Un parecido bajo indica que no se recuperó.
# %%
# Cambia estos títulos por los de tus artículos conocidos. Recall (exhaustividad) es la parte
# de los artículos conocidos que la búsqueda sí encontró.
conocidos <- c(
  "Maize Landraces and Adaptation to Climate Change in Mexico",
  "Crop yield simulations in Mexican agriculture for climate change adaptation"
)
# check_recall() busca cada título conocido entre los recuperados y muestra el más parecido.
litsearchr::check_recall(true_hits = conocidos, retrieved = inicial$title[recuperados])
# %% [md]
# ## 8. Llevar la cadena a una base de datos
#
# Copia el contenido de `cadena.txt` en la búsqueda avanzada de tu base y revisa la sintaxis. Cada base tiene sus reglas. En Scopus, por ejemplo, la cadena va dentro de `TITLE-ABS-KEY( ... )`.
#
# **En OpenAlex, directo desde R.** La celda cuenta cuántos documentos encuentra OpenAlex con tu cadena, con el mismo paquete `openalexR` del inicio. No necesita clave.
#
# **Qué deberías ver.** Un número: los registros que trae tu cadena hoy.
# %%
# gsub() junta en una sola línea la cadena, que litsearchr escribió en varias.
# count_only = TRUE: solo cuenta, no descarga.
una_linea <- gsub("[\r\n]+", " ", paste(cadena_limpia, collapse = " "))
n <- oa_fetch(entity = "works", title_and_abstract.search = una_linea, count_only = TRUE, verbose = FALSE)
cat("Registros en OpenAlex con tu cadena hoy:", n$count, "\n")
# %% [md]
# ## Tu entregable
#
# - Un término que el programa propuso y no habías pensado:
# - Un término que descartaste y por qué:
# - Cadena final y fecha:
# - ¿Qué artículos conocidos no recuperó?
#
# **Para reportar:** búsqueda inicial, puntos de corte (`min_freq`, `percent`), versión del paquete y decisiones manuales. Pide a otra persona que revise la cadena (la lista PRESS es una guía para esa revisión).
# %% [md]
# ## En resumen
#
# 1. Los programas ayudan a descubrir términos. No saben cuáles responden tu pregunta.
# 2. Cada decisión (cortes, términos incluidos y descartados) se anota.
# 3. Probar la cadena sobre el mismo corpus del que salió no demuestra que esté completa.
# 4. Antes de usarla, adapta la sintaxis a cada base y pide una revisión.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | Falla la instalación de `litsearchr` | Revisa tu internet, ejecuta otra vez la celda 0 y lee el primer mensaje de error. |
# | `could not find function` | No se ejecutó la celda 0 (o se reinició Colab). Ejecuta desde arriba. |
# | `object 'texto' not found` | Te saltaste una celda. Ejecuta en orden. |
# | Error al editar las listas | Falta una comilla o una coma. |
# | 0 documentos cumplen los cuatro | Revisa que los términos estén en inglés y bien escritos. |
