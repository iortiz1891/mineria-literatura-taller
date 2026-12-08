# %% [md]
# # 6. Temas y mapa de evidencia (práctica integrada)
#
# **Para qué sirve.** Primero ves **de qué se habla** en los estudios incluidos; después, **dónde hay y dónde falta evidencia**.
#
# - **Parte A · Temas:** BERTopic agrupa los resúmenes por **significado** y una IA le pone nombre a cada grupo.
# - **Parte B · Mapa de evidencia:** cruza sistema productivo × respuesta y cuenta estudios por celda.
#
# Las dos partes se conectan: los temas que salen en la parte A (maíz, café, pesca, agua, políticas, percepción) son los ejes del mapa de la parte B.
#
# **Dónde estamos en la revisión:** describir el campo y mapear la evidencia, ya con los estudios incluidos.
#
# **Con qué datos:** solo los **478 incluidos** en el cribado de la práctica 3, con su ficha de extracción (práctica 3b). Cribado y ficha los hizo un modelo, **sin validación humana**: el resultado es un ejercicio, no un hallazgo.
#
# **Qué necesitas:** Colab con entorno R. No hay que subir archivos.
#
# **Qué tendrás al final:** una tabla de temas con nombre, un mapa de temas, dos mapas de evidencia y una frase prudente.
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, en orden.
# %% [md]
# **Qué vamos a hacer.** Bajar los datos y quedarnos con los registros que el modelo incluyó en la práctica 3.
#
# **Qué deberías ver.** `478 registros incluidos de forma PROVISIONAL`.
# %%
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
# Si no existe la carpeta "datos", se crea y se bajan solo los archivos CSV (tablas de texto) que usa esta práctica.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("corpus_limpio.csv", "cribado_modelo.csv", "extraccion_modelo.csv", "temas_mapa.csv", "temas_bertopic.csv"))
    if (!file.exists(file.path("datos", archivo)))   # solo baja lo que falta
      download.file(paste0(BASE, archivo), file.path("datos", archivo), mode = "wb", quiet = TRUE)
}
# Se abren el corpus depurado y el cribado del modelo (práctica 3): 1 = incluir, 0 = excluir.
# "inc" son los registros que el modelo incluyó.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
corpus <- read.csv(file.path(DATOS, "corpus_limpio.csv"), encoding = "UTF-8")
cribado <- read.csv(file.path(DATOS, "cribado_modelo.csv"), encoding = "UTF-8")
inc <- corpus[corpus$id %in% cribado$id[cribado$decision_modelo == 1], ]
cat(nrow(inc), "registros incluidos de forma PROVISIONAL (cribado por un modelo, falta revisión humana)\n")
# %% [md]
# ## Parte A · Temas con BERTopic
#
# ### 1. Cómo trabaja BERTopic
#
# | Paso | Qué hace |
# |---|---|
# | 1. Representar | Un modelo de lenguaje convierte cada título + resumen en un vector (*embedding*). Aquí, `paraphrase-multilingual-MiniLM-L12-v2`. |
# | 2. Reducir (UMAP) | El modelo del paso 1 siempre da **384 números** por texto (así está hecho). UMAP los resume en **5**, conservando quién está cerca de quién. |
# | 3. Agrupar (HDBSCAN) | Forma grupos donde hay muchos textos juntos. Lo que no cae en ningún grupo queda como tema **-1, sin tema**. |
# | 4. Describir (c-TF-IDF) | Busca las palabras más propias de cada grupo. |
# | 5. Nombrar (IA) | Un modelo de lenguaje (Claude) lee las palabras y cuatro títulos de cada tema y propone un nombre. |
#
# **¿Por qué reducir de 384 a 5?** Con 384 dimensiones, todas las distancias se parecen: cada texto queda casi igual de lejos de todos los demás, y HDBSCAN no encuentra dónde hay "muchos textos juntos". Con 5 dimensiones, los grupos densos vuelven a notarse. Se usan 5 porque es el valor por defecto de BERTopic: bastan para no perder la estructura y son pocas para que el agrupamiento funcione. El mapa de la sección 7 usa otra reducción, a **2**, solo para poder dibujarlo.
#
# Cada paso tiene ajustes, y cada ajuste es una decisión que se reporta.
#
# **Los datos están congelados.** BERTopic solo existe en Python y tarda en instalarse en Colab. Se calculó al preparar el curso con el código de la sección 3, y aquí se abre el resultado: el tema de cada documento, su posición en el mapa y el nombre que le puso la IA. Ajustes usados: UMAP con 15 vecinos y semilla 42; HDBSCAN con grupos de 6 documentos o más, método `leaf`.
# %% [md]
# ### 2. Abrir los temas
#
# **Qué vamos a hacer.** Abrir los resultados de BERTopic y anotar el idioma de cada documento.
#
# **Qué deberías ver.** `19 temas · 204 documentos sin tema de 478` y una tabla: por tema, documentos, nombre puesto por la IA y palabras principales. Casi la mitad (43 %) quedó **sin tema**: HDBSCAN prefiere dejar fuera lo que no forma un grupo claro.
# %%
# mapa: el tema y la posición (x, y) de cada uno de los 478 incluidos. temas_bt: un renglón por tema.
mapa <- read.csv(file.path(DATOS, "temas_mapa.csv"), encoding = "UTF-8")
temas_bt <- read.csv(file.path(DATOS, "temas_bertopic.csv"), encoding = "UTF-8")
mapa$idioma <- corpus$idioma[match(mapa$id, corpus$id)]
cat(nrow(temas_bt), "temas ·", sum(mapa$tema == -1), "documentos sin tema de", nrow(mapa), "\n")
print(temas_bt[, c("tema", "documentos", "nombre_ia", "terminos")], row.names = FALSE, right = FALSE)
# %% [md]
# ### 3. Cómo se calculó: el código de BERTopic
#
# El resultado congelado sale de un programa corto en Python: [`scripts/bertopic_temas.py`](https://github.com/iortiz1891/mineria-literatura-taller/blob/main/scripts/bertopic_temas.py). Con los mismos datos y la misma semilla da exactamente los mismos temas. Estas son sus partes, en el orden de la tabla de la sección 1.
#
# **0. Los textos.** Los 478 incluidos; cada texto es el título más el resumen.
#
# ```python
# inc = corpus[corpus.id.isin(cribado.id[cribado.decision_modelo == 1])]
# textos = (inc.titulo + ". " + inc.resumen.fillna("")).tolist()
# ```
#
# **1. Representar.** Cada texto se vuelve un vector de 384 números.
#
# ```python
# modelo = SentenceTransformer("sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2")
# E = modelo.encode(textos, normalize_embeddings=True)      # 478 x 384
# ```
#
# **2 a 4. Reducir, agrupar y describir.** Cada pieza se elige y se ajusta por separado; BERTopic las encadena.
#
# ```python
# reducir   = UMAP(n_neighbors=15, n_components=5, min_dist=0.0, metric="cosine", random_state=42)
# agrupar   = HDBSCAN(min_cluster_size=6, cluster_selection_method="leaf")
# describir = CountVectorizer(stop_words=vacias, min_df=2, ngram_range=(1, 2))
# bt = BERTopic(language="multilingual", umap_model=reducir, hdbscan_model=agrupar, vectorizer_model=describir)
# tema, _ = bt.fit_transform(textos, E)                      # un tema por texto; -1 = sin tema
# ```
#
# **Para el mapa.** Otra reducción, a 2 dimensiones, solo para dibujar.
#
# ```python
# xy = UMAP(n_neighbors=15, n_components=2, min_dist=0.1, metric="cosine", random_state=42).fit_transform(E)
# ```
#
# **Para nombrar.** De cada tema se guardan sus 8 palabras y los 4 títulos más cercanos al centro del grupo. Eso es lo que lee la IA (sección 5).
#
# **Cada número de arriba es una decisión:** 15 vecinos, 5 dimensiones, grupos de 6, método `leaf`, semilla 42. Con otros valores salen otros temas.
#
# **Verlo correr paso a paso:** la misma práctica en Python calcula BERTopic en vivo, celda por celda: [abrir en Colab](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/python/bloque5_temas_mapa.ipynb).
#
# **Correrlo tú (opcional).** La celda de abajo instala BERTopic en Colab, baja el programa, lo ejecuta y compara con el resultado congelado. Tarda unos **5 minutos** (instalación y descarga del modelo). Hoy déjala en `FALSE`.
#
# **Qué deberías ver** con `TRUE`: `19 temas · 204 sin tema` y el porcentaje de documentos con el mismo tema que el congelado. Con otra versión de las librerías puede no ser 100 %.
# %%
# Déjalo en FALSE para usar el resultado congelado. Con TRUE se instala BERTopic y se recalculan los temas (unos 5 minutos).
CORRER_BERTOPIC <- FALSE
if (CORRER_BERTOPIC) {
  invisible(system("pip install -q bertopic umap-learn hdbscan sentence-transformers 2>&1", intern = TRUE))
  download.file("https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/scripts/bertopic_temas.py", "bertopic_temas.py", quiet = TRUE)
  salida <- system("python3 bertopic_temas.py 2>&1", intern = TRUE)
  cat(grep("temas|textos|vectores", salida, value = TRUE), sep = "\n")
  nuevo <- read.csv("salidas_py/temas_mapa.csv")
  # Compara, documento por documento, el tema recalculado con el congelado
  igual <- mean(nuevo$tema[match(mapa$id, nuevo$id)] == mapa$tema)
  cat("Documentos con el mismo tema que el resultado congelado:", round(100 * igual), "%\n")
} else cat("CORRER_BERTOPIC es FALSE: se usa el resultado congelado.\n")
# %% [md]
# ### 4. Leer títulos antes de creer un nombre
#
# **Por qué.** Un nombre corto se presta a contar una historia. Los títulos muestran de qué tratan de verdad.
#
# **Qué deberías ver.** Cada tema con su nombre y sus cuatro títulos más cercanos al centro del grupo.
#
# **Piensa:** elige dos temas. ¿El nombre de la IA los describe? ¿Qué nombre les pondrías tú?
# %%
# Para cada tema: su nombre y sus cuatro títulos representativos.
for (k in seq_len(nrow(temas_bt))) {
  cat("\nTema", temas_bt$tema[k], "·", temas_bt$nombre_ia[k], "·", temas_bt$documentos[k], "documentos\n")
  cat(paste(" -", substr(strsplit(temas_bt$titulos[k], " | ", fixed = TRUE)[[1]], 1, 90)), sep = "\n")
}
# %% [md]
# ### 5. El prompt que puso los nombres
#
# Para cada tema se armó un texto con sus palabras principales y sus cuatro títulos más cercanos al centro del grupo, y se le dio a Claude con la instrucción de abajo.
#
# Se envía por API: necesita **tu clave** y **puede tener costo**. Hoy no hace falta: con `USAR_API <- FALSE` solo se ve el prompt del primer tema.
#
# **Qué deberías ver.** La instrucción y, debajo, lo que se envía para el tema 0.
# %%
MODELO <- "claude-haiku-5-5"
# La instrucción para nombrar temas.
INSTRUCCION_TEMAS <- paste(c(
  "Ayudas en una revisión de literatura sobre adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México.",
  "Te doy las palabras principales y cuatro títulos representativos de un tema que formó un algoritmo.",
  "Propón un nombre corto en español, de 2 a 5 palabras, que diga de qué trata el tema.",
  "Si los títulos comparten idioma pero no asunto, dilo en el nombre.",
  "Responde solo con el nombre."), collapse = "\n")
armar_tema <- function(k) paste0(INSTRUCCION_TEMAS, "\n\nPalabras: ", temas_bt$terminos[k], "\nTítulos:\n- ", gsub(" \\| ", "\n- ", temas_bt$titulos[k]))
# nombrar(): envía el prompt de un tema a la API de Anthropic y devuelve el nombre.
nombrar <- function(k, clave) {
  r <- httr2::request("https://api.anthropic.com/v1/messages") |>
    httr2::req_headers(`x-api-key` = clave, `anthropic-version` = "2023-06-01") |>
    httr2::req_body_json(list(model = MODELO, max_tokens = 50, messages = list(list(role = "user", content = armar_tema(k))))) |>
    httr2::req_perform() |> httr2::resp_body_json()
  trimws(paste(unlist(lapply(r$content, function(b) b$text)), collapse = ""))
}
cat(armar_tema(1), "\n")
# %% [md]
# El envío. Con `USAR_API <- TRUE`, la celda pide tu clave en un recuadro, pide un nombre para cada tema y los pone junto a los del curso. Con `FALSE` (lo normal hoy) avisa que no se envió nada.
#
# Un modelo no nombra igual dos veces: compara los dos nombres y quédate con el que diga mejor lo que leíste.
# %%
# Déjalo en FALSE si no quieres usar la API. Con TRUE se envían a Anthropic las palabras y 4 títulos de cada tema, y puede tener costo.
USAR_API <- FALSE
if (USAR_API) {
  for (p in c("httr2", "askpass")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
  clave <- askpass::askpass("Clave API de Anthropic")
  tu_nombre <- sapply(seq_len(nrow(temas_bt)), nombrar, clave = clave)
  print(data.frame(tema = temas_bt$tema, del_curso = temas_bt$nombre_ia, tu_corrida = tu_nombre), row.names = FALSE, right = FALSE)
} else cat("USAR_API es FALSE: no se envió nada a la API.\n")
# %% [md]
# ### 6. ¿Tema o idioma?
#
# **Por qué.** El modelo es multilingüe, pero los textos en español pueden juntarse solo por estar en español. Si el idioma no influyera, cada tema tendría una proporción de español parecida a la del conjunto.
#
# **Qué deberías ver.** Los 6 temas con más español, junto al conjunto (22 %). Arriba están los dos que la IA llamó "(textos en español)", con 82 % y 71 %: agrupan por **idioma**, no por asunto. "Milpa y semillas nativas" tiene 77 %.
#
# **Piensa:** ¿la milpa es un tema o un idioma? Lee sus títulos en la sección 4.
# %%
# Porcentaje de documentos en español en cada tema y en el conjunto de los 478.
con_tema <- mapa[mapa$tema != -1, ]
pct_es <- round(100 * tapply(con_tema$idioma == "es", con_tema$tema, mean))
tabla <- data.frame(tema = as.numeric(names(pct_es)), pct_espanol = as.vector(pct_es))
tabla$nombre_ia <- temas_bt$nombre_ia[match(tabla$tema, temas_bt$tema)]
print(head(tabla[order(-tabla$pct_espanol), ], 6), row.names = FALSE, right = FALSE)
cat("En el conjunto de los 478:", round(100 * mean(mapa$idioma == "es")), "% en español\n")
# %% [md]
# ### 7. El mapa de temas
#
# **Qué vamos a hacer.** Dibujar cada documento en el plano (UMAP a 2 dimensiones). Los documentos sin tema van en gris; los de cada tema, en su color con un brillo suave, y el nombre que puso la IA alrededor, con una línea hasta el centro del grupo (las líneas no se cruzan). Se guarda `mapa_temas.png`.
#
# **Cómo leerlo.** Puntos cercanos tienen textos de significado parecido. Las distancias largas y la forma general no se interpretan: UMAP conserva sobre todo a los vecinos cercanos.
#
# **Qué deberías ver.** Los grupos grandes: pesca de pequeña escala (45) y agua y riego (36). Dos temas se llaman "(textos en español)": juntan documentos por su **idioma**, no por su asunto. Es lo que viste en la sección 6.
#
# **Piensa:** ¿qué temas quedan cerca entre sí? ¿Y cuáles quedan aislados, como el café?
# %%
# Centro de cada tema (mediana de sus puntos) y su nombre. Los documentos sin tema (-1) van en gris.
sin <- mapa$tema == -1
centro <- aggregate(cbind(x, y) ~ tema, mapa[!sin, ], median)
centro$nombre <- temas_bt$nombre_ia[match(centro$tema, temas_bt$tema)]
# Las etiquetas van en un óvalo por fuera de la nube, repartidas a distancias iguales.
cx <- mean(range(mapa$x)); cy <- mean(range(mapa$y)); radio <- 1.1 * max(sqrt((mapa$x - cx)^2 + (mapa$y - cy)^2))
rx <- 1.3 * radio; ry <- radio   # más ancho que alto, como la diapositiva
n <- nrow(centro); a <- 2 * pi * (seq_len(n) - 1) / n
lugar <- order(atan2(centro$y - cy, centro$x - cx))   # primer reparto: por ángulo
# Cada tema se queda con el lugar más cercano posible: se intercambian lugares
# mientras eso acorte las líneas. Al final, ninguna línea cruza a otra.
largo <- function(i, k) sqrt((centro$x[i] - cx - rx * cos(a[k]))^2 + (centro$y[i] - cy - ry * sin(a[k]))^2)
repeat {
  cambio <- FALSE
  for (i in 1:(n - 1)) for (j in (i + 1):n)
    if (largo(i, lugar[j]) + largo(j, lugar[i]) < largo(i, lugar[i]) + largo(j, lugar[j]) - 1e-9) {
      lugar[c(i, j)] <- lugar[c(j, i)]; cambio <- TRUE }
  if (!cambio) break
}
centro$a <- a[lugar]
centro$ex <- cx + rx * cos(centro$a); centro$ey <- cy + ry * sin(centro$a)
# Un color por tema (tonos repartidos; vecinos en el círculo con tonos distintos).
tono <- (lugar * 7) %% n * 360 / n
color <- setNames(hcl(tono, 70, 55), centro$tema)       # puntos
color_txt <- setNames(hcl(tono, 60, 35), centro$tema)   # nombres, más oscuros
dibujar_mapa <- function() {
  par(mar = c(0, 0, 0, 0), bg = "white")
  plot(NA, xlim = cx + c(-1.75, 1.75) * radio, ylim = cy + c(-1.22, 1.22) * radio, asp = 1, axes = FALSE, xlab = "", ylab = "")
  points(mapa$x[sin], mapa$y[sin], pch = 16, cex = 0.45, col = "grey65")
  col <- color[as.character(mapa$tema[!sin])]
  for (k in c(3.5, 2.2)) points(mapa$x[!sin], mapa$y[!sin], pch = 16, cex = k, col = adjustcolor(col, 0.06))   # brillo suave
  points(mapa$x[!sin], mapa$y[!sin], pch = 16, cex = 0.5, col = col)
  segments(centro$ex, centro$ey, centro$x, centro$y, col = "grey30", lwd = 0.7)
  nombre <- sapply(centro$nombre, function(s) paste(strwrap(s, 18), collapse = "\n"))
  for (i in seq_len(n))   # el borde de la etiqueta toca el final de su línea
    text(centro$ex[i], centro$ey[i], nombre[i], col = color_txt[i], cex = 1.05,
         adj = c(0.5 - 0.6 * cos(centro$a[i]), 0.5 - 0.75 * sin(centro$a[i])))
  box(col = "grey75")
}
options(repr.plot.width = 12, repr.plot.height = 9)
dibujar_mapa()
png(file.path(SAL, "mapa_temas.png"), 2400, 1800, res = 200); dibujar_mapa(); invisible(dev.off())
# %% [md]
# ### De los temas al mapa
#
# Mira los nombres de la parte A: pesca, agua y riego, maíz, café, milpa y semillas, políticas, percepción. Unos son **sistemas productivos** y otros son **tipos de respuesta**. La parte B los cruza para contar cuántos estudios hay en cada combinación.
# %% [md]
# ## Parte B · Mapa de evidencia
#
# Un **mapa de evidencia** es una tabla que cruza dos aspectos de la pregunta y cuenta cuántos estudios hay en cada cruce. Aquí se cruzan el **sistema productivo** (maíz, café, ganadería, pesca, riego o agua) y el tipo de **respuesta** (conocimiento local, variedades, tecnología, política, migración). Muestra dónde se concentra la investigación y dónde parece haber poca.
#
# Se hace con dos codificaciones: **Mapa A**, contando palabras (rápido y burdo), y **Mapa B**, con la ficha de extracción de la práctica 3b (la llenó Claude con título y resumen, **sin validación humana**).
#
# ### Mapa A: sistema productivo × respuesta, contando palabras
#
# La codificación es **burda**: se hace buscando palabras. Verifica a mano.
#
# Cada categoría se define con una **expresión regular**, un patrón para buscar texto. Dos símbolos bastan para empezar:
#
# - `|` significa "o": `coffee|caf[eé]` encuentra "coffee", "cafe" o "café".
# - `[eé]` significa "una de estas letras".
#
# **Ejemplo.** Un resumen dice "coffee farmers use traditional knowledge". Cuenta en la celda café × conocimiento local. Si además menciona "policy", cuenta también en café × política. Por eso la suma de las celdas no es el número de documentos.
#
# **Qué deberías ver.** Una tabla de 5 × 5, el mapa de calor y el archivo `mapa_evidencia.csv`. Más oscuro significa más registros. En el dibujo, la primera fila de la tabla (maíz) queda **abajo**.
#
# Al preparar el curso, la celda más alta es riego / agua × manejo y tecnología (67). La más vacía es ganadería × conocimiento local (3).
#
# **Antes de interpretar, conoce las trampas del método**
#
# - Cada término debe estar en una sola dimensión. Si "riego" definiera a la vez un sistema y una respuesta, esa celda se llenaría sola.
# - El patrón busca pedazos de palabra. `agua` también coincide con "aguacate", e `institu` con "Instituto". En `\\bnativ`, `\\b` marca el inicio de una palabra, para no contar "alternative".
# - Que un resumen mencione dos cosas no prueba que se hayan estudiado juntas.
#
# **Prueba tú:** agrega un sinónimo a una categoría, separado por `|` y sin espacios alrededor. Por ejemplo, `|aquacultur` en pesca. Compara la tabla antes y después.
# %%
# Cada categoría se define con una expresión regular (patrón de búsqueda de texto).
# La barra | significa "o". Puedes agregar términos o categorías.
# Primero van los sistemas productivos y después las respuestas.
sistemas <- c("maíz / milpa" = "ma[ií]ze?\\b|\\bcorn\\b|milpa", "café" = "coffee|caf[eé]|cafetal", "ganadería" = "livestock|cattle|dairy|ganader", "pesca" = "fisher|pesca|pesquer", "riego / agua" = "irrigat|riego|water|agua")
respuestas <- c("conocimiento local" = "local knowledge|traditional|indigenous|conocimiento|ind[ií]gena", "variedades / diversidad" = "variet|landrace|divers|\\bnativ|criollo",
                "manejo y tecnología" = "technolog|tecnolog|management|manejo", "política y gobernanza" = "polic|pol[ií]tica|governance|gobernanza|institu", "migración / medios de vida" = "migra|livelihood|medios de vida|income|ingreso")
# Cada celda cuenta los documentos cuyo título o resumen menciona el sistema y la respuesta.
# Un documento puede contar en varias celdas. Que se mencionen no prueba que se estudien juntos.
texto <- tolower(paste(inc$titulo, inc$resumen))
mapa_a <- t(sapply(sistemas, function(s) sapply(respuestas, function(r) sum(grepl(s, texto, perl = TRUE) & grepl(r, texto, perl = TRUE)))))
print(mapa_a)
# Dibuja la tabla como mapa de calor (más oscuro = más registros), escribe el número en cada celda
# y guarda la tabla en mapa_evidencia.csv.
# dibujar() pinta una tabla como mapa de calor: image() colorea las celdas, axis() pone los nombres
# y text() escribe el número de cada celda (en blanco si la celda es oscura).
dibujar <- function(m, titulo) {
  par(mar = c(14, 12, 3, 1))   # márgenes anchos para que quepan los nombres
  image(1:ncol(m), 1:nrow(m), t(m), col = hcl.colors(20, "Blues", rev = TRUE), axes = FALSE, xlab = "", ylab = "", main = titulo)
  axis(1, 1:ncol(m), substr(colnames(m), 1, 26), las = 2, tick = FALSE, cex.axis = 0.8)
  axis(2, 1:nrow(m), rownames(m), las = 2, tick = FALSE, cex.axis = 0.8)
  text(c(row(t(m))), c(col(t(m))), c(t(m)), col = ifelse(c(t(m)) > max(m) / 2, "white", "black"))
}
dibujar(mapa_a, "Mapa A: registros por celda (palabras)")
write.csv(mapa_a, file.path(SAL, "mapa_evidencia.csv"))
# %% [md]
# ### Mapa B: sistema productivo × respuesta, con la ficha de extracción
#
# **Qué vamos a hacer.** Abrir la ficha que llenó el modelo para los 478 incluidos y cruzar las mismas dos dimensiones, ahora con categorías leídas y no con palabras.
#
# Cada estudio tiene uno o más sistemas y una o más respuestas, separados por `; `. Un estudio con dos sistemas y una respuesta cuenta en dos celdas.
#
# Hay una respuesta nueva: **vulnerabilidad/percepción (sin respuesta concreta)**. Son estudios que describen el riesgo o lo que perciben los productores, pero no una medida de adaptación. El mapa A no la podía ver.
#
# **Qué deberías ver.** Una tabla de 8 sistemas × 7 respuestas, su mapa de calor y el archivo `mapa_ficha.csv`.
#
# Al preparar el curso: la celda más llena es agricultura en general × vulnerabilidad/percepción (54), es decir, estudios sin una respuesta concreta. Entre las respuestas concretas destacan maíz × variedades/diversidad (43) y agricultura en general × política (40). Finanzas/seguros casi no aparece (10 estudios), y hay celdas en cero, como pesca × variedades/diversidad o ganadería × finanzas/seguros.
#
# **Piensa:** compara con el mapa A. ¿Las celdas más llenas son las mismas? ¿Cuál de los dos mapas te creerías más, y por qué?
# %%
ficha <- read.csv(file.path(DATOS, "extraccion_modelo.csv"), encoding = "UTF-8")
# Un estudio puede tener varios sistemas o respuestas. expand.grid() arma todas las combinaciones
# sistema × respuesta de un estudio; do.call(rbind, ...) junta las de todos en una sola tabla.
pares <- do.call(rbind, lapply(seq_len(nrow(ficha)), function(i)
  expand.grid(id = ficha$id[i], sistema = strsplit(ficha$sistema[i], "; ")[[1]],
              respuesta = strsplit(ficha$respuesta[i], "; ")[[1]], stringsAsFactors = FALSE)))
mapa_b <- table(pares$sistema, pares$respuesta)
print(mapa_b)
dibujar(mapa_b, "Mapa B: estudios por celda (ficha)")
write.csv(as.data.frame.matrix(mapa_b), file.path(SAL, "mapa_ficha.csv"))
# %% [md]
# ### Lo demás que trae la ficha
#
# **Qué vamos a hacer.** Contar los otros tres campos: región (estado de México, "nacional" o "no indicado"), tipo de estudio y escala.
#
# **Qué deberías ver.** Las 10 regiones más frecuentes y dos tablas cortas. Al preparar el curso: 161 estudios sin región indicada, 110 de alcance nacional y, entre los estados, Chiapas al frente (41).
#
# **Piensa:** ¿qué estados casi no aparecen? ¿Es porque no hay estudios o porque los resúmenes no dicen dónde se hizo el trabajo ("no indicado")?
# %%
# contar() separa los valores múltiples ("Chiapas; Oaxaca") y cuenta cada uno.
contar <- function(x) sort(table(trimws(unlist(strsplit(x, ";")))), decreasing = TRUE)
print(head(contar(ficha$region), 10))
print(contar(ficha$tipo_estudio))
print(contar(ficha$escala))
# %% [md]
# ## Tu entregable
#
# **Parte A, temas**
#
# 1. Tres temas con **tu** nombre, puesto después de leer sus títulos, junto al nombre de la IA.
# 2. Qué temas agrupan por idioma y no por asunto, y cuántos documentos quedaron sin tema.
#
# **Parte B, mapa.** Elige una celda casi vacía. Antes de llamarla "vacío de investigación", pregunta:
#
# - ¿La búsqueda la cubre?
# - ¿La base de datos la indexa?
# - ¿La codificación la ve?
# - ¿O de verdad nadie la ha estudiado?
#
# **Mi frase sobre el mapa.** Un ejemplo prudente: "Entre 478 registros incluidos por un modelo, sin revisión humana, pocos tratan ganadería con conocimiento local; falta revisar la búsqueda y la codificación".
# %% [md]
# ## En resumen
#
# 1. BERTopic agrupa por significado; la IA solo propone nombres, que se aceptan después de leer los títulos.
# 2. El idioma todavía influye en los temas, y casi la mitad de los documentos queda sin tema.
# 3. El mapa de evidencia cuenta estudios por cruce de categorías. No dice si las medidas de adaptación funcionan.
# 4. Contar palabras es rápido; una ficha leída es más fiel. Una celda vacía es una pregunta, no una conclusión.
# 5. Ajustes, inclusión y ficha se reportan, y para un trabajo real los revisan personas.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `object 'inc' not found`, `object 'mapa' not found` u otro objeto | Ejecuta en orden desde arriba. |
# | El mapa de temas sale cortado o muy chico | Es el tamaño de la ventana. Abre `salidas_r/mapa_temas.png`. |
# | `figure margins too large` | Agranda la ventana de gráficas. La tabla impresa tiene los mismos números. |
# | Una categoría cuenta casi todo | Revisa que no haya un `\|\|` ni un `\|` suelto al principio o al final del patrón. |
# | Error al agregar una categoría | Sigue la forma `"nombre" = "patrón"`, separada por comas. |
