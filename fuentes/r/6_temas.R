# %% [md]
# # 6. Temas con BERTopic y nombres puestos por IA
#
# **Para qué sirve.** Tienes cientos de resúmenes. Un **modelo de temas** los agrupa para ver de qué se habla sin leerlos todos primero. **BERTopic** (Grootendorst, 2022) agrupa por **significado**: un modelo de lenguaje convierte cada texto en un vector, y textos parecidos quedan cerca aunque estén en distinto idioma. Después, una IA le pone nombre a cada grupo.
#
# **Dónde estamos en la revisión:** describir el campo, ya con los estudios incluidos.
#
# **Con qué datos:** solo los **478 incluidos** en el cribado de la práctica 3. Ese cribado lo hizo un modelo, **sin validación humana**.
#
# **Qué necesitas:** Colab con entorno R. No hay que subir archivos.
#
# **Qué tendrás al final:** una tabla de temas con nombre, un mapa de temas y tu juicio sobre qué nombres se sostienen.
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, en orden.
# %% [md]
# ## 1. Cómo trabaja BERTopic
#
# | Paso | Qué hace |
# |---|---|
# | 1. Representar | Un modelo de lenguaje convierte cada título + resumen en un vector (*embedding*). Aquí, `paraphrase-multilingual-MiniLM-L12-v2`. |
# | 2. Reducir (UMAP) | Pasa de 384 números a 5, conservando quién está cerca de quién. |
# | 3. Agrupar (HDBSCAN) | Forma grupos donde hay muchos textos juntos. Lo que no cae en ningún grupo queda como tema **-1, sin tema**. |
# | 4. Describir (c-TF-IDF) | Busca las palabras más propias de cada grupo. |
# | 5. Nombrar (IA) | Un modelo de lenguaje (Claude) lee las palabras y cuatro títulos de cada tema y propone un nombre. |
#
# Cada paso tiene ajustes, y cada ajuste es una decisión que se reporta.
#
# **Los datos están congelados.** BERTopic solo existe en Python y tarda en instalarse en Colab. Se calculó al preparar el curso y aquí se abre el resultado: el tema de cada documento, su posición en el mapa y el nombre que le puso la IA. Ajustes usados: UMAP con 15 vecinos y semilla 42; HDBSCAN con grupos de 6 documentos o más, método `leaf`.
# %% [md]
# ## 2. Abrir los temas
#
# **Qué vamos a hacer.** Bajar los resultados de BERTopic y el corpus (para saber el idioma de cada documento).
#
# **Qué deberías ver.** `19 temas · 204 documentos sin tema de 478` y una tabla: por tema, documentos, nombre puesto por la IA y palabras principales. Casi la mitad (43 %) quedó **sin tema**: HDBSCAN prefiere dejar fuera lo que no forma un grupo claro.
# %%
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
# Si no existe la carpeta "datos", se crea y se bajan solo los archivos CSV (tablas de texto) que usa esta práctica.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("corpus_limpio.csv", "temas_mapa.csv", "temas_bertopic.csv"))
    if (!file.exists(file.path("datos", archivo)))   # solo baja lo que falta
      download.file(paste0(BASE, archivo), file.path("datos", archivo), mode = "wb", quiet = TRUE)
}
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
# mapa: el tema y la posición (x, y) de cada uno de los 478 incluidos. temas_bt: un renglón por tema.
mapa <- read.csv(file.path(DATOS, "temas_mapa.csv"), encoding = "UTF-8")
temas_bt <- read.csv(file.path(DATOS, "temas_bertopic.csv"), encoding = "UTF-8")
corpus <- read.csv(file.path(DATOS, "corpus_limpio.csv"), encoding = "UTF-8")
mapa$idioma <- corpus$idioma[match(mapa$id, corpus$id)]
cat(nrow(temas_bt), "temas ·", sum(mapa$tema == -1), "documentos sin tema de", nrow(mapa), "\n")
print(temas_bt[, c("tema", "documentos", "nombre_ia", "terminos")], row.names = FALSE, right = FALSE)
# %% [md]
# ## 3. Leer títulos antes de creer un nombre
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
# ## 4. El prompt que puso los nombres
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
# ## 5. ¿Tema o idioma?
#
# **Por qué.** El modelo es multilingüe, pero los textos en español pueden juntarse solo por estar en español. Si el idioma no influyera, cada tema tendría una proporción de español parecida a la del conjunto.
#
# **Qué deberías ver.** Los 6 temas con más español, junto al conjunto (22 %). Arriba están los dos que la IA llamó "(textos en español)", con 82 % y 71 %: agrupan por **idioma**, no por asunto. "Milpa y semillas nativas" tiene 77 %.
#
# **Piensa:** ¿la milpa es un tema o un idioma? Lee sus títulos en la sección 3.
# %%
# Porcentaje de documentos en español en cada tema y en el conjunto de los 478.
con_tema <- mapa[mapa$tema != -1, ]
pct_es <- round(100 * tapply(con_tema$idioma == "es", con_tema$tema, mean))
tabla <- data.frame(tema = as.numeric(names(pct_es)), pct_espanol = as.vector(pct_es))
tabla$nombre_ia <- temas_bt$nombre_ia[match(tabla$tema, temas_bt$tema)]
print(head(tabla[order(-tabla$pct_espanol), ], 6), row.names = FALSE, right = FALSE)
cat("En el conjunto de los 478:", round(100 * mean(mapa$idioma == "es")), "% en español\n")
# %% [md]
# ## 6. El mapa de temas
#
# **Qué vamos a hacer.** Dibujar cada documento en el plano (UMAP a 2 dimensiones). Los documentos sin tema van en gris; los de cada tema, en su color con un brillo suave, y el nombre que puso la IA alrededor, con una línea hasta el centro del grupo (las líneas no se cruzan). Se guarda `mapa_temas.png`.
#
# **Cómo leerlo.** Puntos cercanos tienen textos de significado parecido. Las distancias largas y la forma general no se interpretan: UMAP conserva sobre todo a los vecinos cercanos.
#
# **Qué deberías ver.** Los grupos grandes: pesca de pequeña escala (45) y agua y riego (36). Dos temas se llaman "(textos en español)": juntan documentos por su **idioma**, no por su asunto. Es lo que viste en la sección 5.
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
# ## Tu entregable
#
# 1. Tres temas con **tu** nombre, puesto después de leer sus títulos, junto al nombre de la IA.
# 2. Qué temas agrupan por idioma y no por asunto.
# 3. Cuántos documentos quedaron sin tema y qué harías con ellos.
# 4. Los ajustes que reportarías: modelo de *embeddings*, vecinos de UMAP, grupo mínimo de HDBSCAN, semilla y modelo que puso los nombres.
#
# **Hacia la práctica 7.** Mira los nombres: maíz, café, pesca, agua y riego, políticas, percepción. Son los **sistemas productivos** y los **tipos de respuesta** de la pregunta del curso. La práctica 7 los cruza en un mapa de evidencia para ver dónde hay estudios y dónde faltan.
# %% [md]
# ## En resumen
#
# 1. BERTopic agrupa por significado; la IA solo propone nombres.
# 2. Un nombre se acepta después de leer los títulos del tema.
# 3. El idioma todavía influye: dos temas son "textos en español".
# 4. Casi la mitad queda sin tema; los ajustes cambian el resultado, así que se reportan.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `object 'mapa' not found` o `object 'temas_bt' not found` | Ejecuta en orden desde arriba. |
# | `cannot open file` en `temas_mapa.csv` | Vuelve a ejecutar la celda de descarga (sección 2). |
# | El mapa sale cortado o muy chico | Es el tamaño de la ventana. Abre `salidas_r/mapa_temas.png`. |
