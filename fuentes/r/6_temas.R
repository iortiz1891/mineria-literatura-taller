# %% [md]
# # 6. Modelos de temas en R: TF-IDF y NMF
#
# **Para qué sirve.** Tienes cientos de resúmenes. Un **modelo de temas** agrupa los que usan palabras parecidas, para ver de qué se habla sin leerlos todos primero. El modelo no entiende los textos: cuenta palabras.
#
# **Dónde estamos en la revisión:** describir el campo. Es material para después del taller.
#
# **Qué necesitas:** Colab con entorno R. No hay que subir archivos. Se usa el corpus depurado, **sin cribar**.
#
# **Qué tendrás al final:** una propuesta de temas, con una prueba de qué tan estable es.
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, en orden. Algunas celdas tardan.
#
# Al final, la sección 6 muestra un mapa de temas hecho con **BERTopic** sobre los 478 incluidos, con nombres puestos por una IA (resultado congelado). Antes, aquí se construye un modelo basado en palabras (NMF), escrito con R base para ver cada paso. Se pone a prueba con dos preguntas: ¿separa por idioma? ¿resiste a la semilla? Solo se usa `igraph` para comparar agrupaciones.
# %% [md]
# **Qué vamos a hacer.** Abrir el corpus y pegar el título con el resumen de cada documento.
#
# **Qué deberías ver.** `853 registros`. Los avisos sobre objetos `masked` son normales.
# %%
# igraph se usa aquí para comparar agrupaciones. Se instala solo si falta.
if (!requireNamespace("igraph", quietly = TRUE)) install.packages("igraph")
library(igraph)
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
# Si no existe la carpeta "datos", se crea y se bajan solo los archivos CSV (tablas de texto) que usa esta práctica.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("corpus_limpio.csv", "temas_mapa.csv", "temas_bertopic.csv"))
    if (!file.exists(file.path("datos", archivo)))   # solo baja lo que falta
      download.file(paste0(BASE, archivo), file.path("datos", archivo), mode = "wb", quiet = TRUE)
}
# Se abre el corpus depurado y se junta el título con el resumen de cada documento.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
corpus <- read.csv(file.path(DATOS, "corpus_limpio.csv"), encoding = "UTF-8")
textos <- paste(corpus$titulo, corpus$resumen)
cat(length(textos), "registros\n")
# %% [md]
# ## 1. De texto a tabla de números
#
# La computadora necesita números. Se arma una **matriz documento-término**: una fila por documento, una columna por palabra, y en cada celda cuántas veces aparece.
#
# | | maiz | sequia | pesca |
# |---|---|---|---|
# | Documento 1 | 2 | 1 | 0 |
# | Documento 2 | 0 | 0 | 3 |
#
# **Palabras vacías:** palabras muy comunes que no distinguen temas, como "de", "the" o "para". También se quitan las propias de la búsqueda ("mexico", "adaptation"), porque están en casi todo. La lista está a la vista: cámbiala y observa qué pasa.
#
# **TF-IDF** da más peso a una palabra que se repite en un documento pero es rara en el conjunto. Con la fórmula de este código y 853 documentos:
#
# - una palabra presente en 3 documentos se multiplica por cerca de 6.4;
# - una presente en 200, por cerca de 2.4.
#
# Así, "milpa" (si es rara) pesaría más que una palabra que está en medio corpus.
#
# **Qué deberías ver.** `853 documentos x 8259 términos`.
#
# **Prueba tú:** agrega `food` al final de la última línea de palabras vacías, antes de la comilla, separado por un espacio. Ejecuta lo que sigue y compara. Luego quítala.
# %%
# Palabras vacías: palabras muy comunes que no ayudan a distinguir temas. Se incluyen en inglés,
# en español y las propias de la búsqueda (por ejemplo "mexico"). Puedes agregar o quitar.
vacias <- strsplit(paste(
  "the and for with that this from are was were has have had been its their these those which who whom into than then also such can may more most between among within without about over under through during after before while where when how what there here other others some each both only not but all any our they them his her will would could should being does did using used use based new two one",
  "de la el en y los las del que un una por con para se su al es como mas sus este esta estos estas entre sobre lo no son ha han fue ser pero sin tambien desde hasta donde cuando cual cuales asi muy entre ante bajo cada porque",
  "climate change adaptation mexico mexican cambio climatico adaptacion study results"), " ")[[1]]
# Pasa a minúsculas, quita acentos y separa en palabras de 3 letras o más.
limpiar <- function(x) iconv(chartr("áéíóúüñàèìòùâêîôûãõçäëïö", "aeiouunaeiouaeiouaocaeio", tolower(x)), "UTF-8", "ASCII", sub = "")
docs <- lapply(strsplit(limpiar(textos), "[^a-z]+"), function(w) w[nchar(w) > 2 & !w %in% vacias])
# Vocabulario: palabras que están en al menos 3 documentos y en no más del 60 %. Puedes cambiarlo.
df <- table(unlist(lapply(docs, unique)))
voc <- names(df)[df >= 3 & df <= 0.6 * length(docs)]
# Matriz documento-término: una fila por documento, una columna por palabra, con las veces que aparece.
TF <- t(vapply(docs, function(w) as.numeric(table(factor(w, voc))), numeric(length(voc))))
# TF-IDF: da más peso a las palabras frecuentes en un documento pero raras en el conjunto.
idf <- log((1 + nrow(TF)) / (1 + colSums(TF > 0))) + 1
X <- sweep(TF, 2, idf, "*")
X <- X / pmax(sqrt(rowSums(X^2)), 1e-12)   # cada documento con longitud 1
colnames(X) <- voc
cat(nrow(X), "documentos x", ncol(X), "términos\n")
# %% [md]
# ## 2. Encontrar los temas: NMF
#
# **NMF** (factorización de matrices no negativas) busca dos tablas más pequeñas que, multiplicadas, se parezcan a la grande:
#
# - **W:** cuánto pesa cada tema en cada documento.
# - **H:** cuánto pesa cada palabra en cada tema.
#
# Imagina que cada resumen es una mezcla de ingredientes. Los temas son los ingredientes y W dice la proporción. "No negativas" quiere decir que no hay cantidades menores que cero.
#
# **Tú eliges el número de temas** (`K <- 5`). El modelo no sabe cuántos hay.
#
# **Qué deberías ver.** Para cada tema: documentos, cuántos en español y sus 7 palabras principales. Al preparar el curso:
#
# | Tema | Documentos | En español | Algunas palabras |
# |---|---|---|---|
# | 1 | 119 | 115 | maiz, produccion, desarrollo |
# | 2 | 109 | 2 | water, irrigation, management |
# | 3 | 402 | 10 | food, species, environmental |
# | 4 | 123 | 6 | maize, landraces, crop |
# | 5 | 100 | 3 | coffee, farmers, production |
#
# El tema 3 junta 402 documentos, casi la mitad del corpus, con palabras muy generales. Es un cajón de sastre más que un tema.
#
# Cada documento se asigna a un solo tema, el de mayor peso, aunque hable de varios.
#
# **Piensa:** mira el tema 1. ¿Es un tema o es un idioma?
# %%
# NMF (factorización de matrices no negativas) descompone la tabla en k temas.
# Empieza con números al azar (según la semilla) y los ajusta "pasos" veces.
# "error" mide qué tanto se aleja la aproximación de la tabla original.
nmf <- function(X, k, semilla = 1, pasos = 200) {
  set.seed(semilla)
  W <- matrix(runif(nrow(X) * k), nrow(X)); H <- matrix(runif(k * ncol(X)), k)
  for (i in seq_len(pasos)) {
    H <- H * crossprod(W, X) / (crossprod(W) %*% H + 1e-9)
    W <- W * tcrossprod(X, H) / (W %*% tcrossprod(H) + 1e-9)
  }
  escala <- sqrt(rowSums(H^2))                 # temas comparables entre sí
  list(W = sweep(W, 2, escala, "*"), H = H / escala, error = sqrt(sum((X - W %*% H)^2)))
}
# K es el número de temas; puedes cambiarlo. Cada documento se asigna a su tema de mayor peso.
# Verás, por tema, cuántos documentos tiene, cuántos en español y sus 7 palabras principales.
K <- 5
m <- nmf(X, K)
tema <- max.col(m$W, ties.method = "first")
es <- corpus$idioma == "es"
for (j in 1:K) cat(sprintf("Tema %d | %3d docs | %2d en español | %s\n", j, sum(tema == j), sum(es[tema == j]),
                           paste(voc[order(-m$H[j, ])][1:7], collapse = ", ")))
# %% [md]
# ## 3. Leer documentos, no solo palabras
#
# **Por qué.** Una lista de palabras se presta a inventar una historia. Los títulos muestran de qué tratan de verdad.
#
# **Qué deberías ver.** Los 3 títulos con más peso en cada tema. En el tema 3 los títulos van de sistemas agroalimentarios periurbanos a conservación de biodiversidad y alimentación en la pesca: demasiado distintos para un solo nombre. El corpus no está cribado.
# %%
# Muestra los 3 títulos con más peso en cada tema.
for (j in 1:K) { cat("\nTema", j, "\n"); cat(paste(" -", substr(corpus$titulo[order(-m$W[, j])][1:3], 1, 80)), sep = "\n") }
# %% [md]
# ## 4. ¿Separa por idioma?
#
# La **información mutua normalizada (NMI)** mide cuánto te dice una agrupación sobre otra. 0: saber el tema no dice nada del idioma. 1: coinciden por completo. Solo se comparan inglés y español.
#
# **Qué deberías ver.**
#
# - NMI entre tema e idioma: 0.34.
# - Máxima proporción de español en un tema: 0.97 (un tema es casi todo en español).
# - Proporción de español en el corpus: 0.16.
#
# **Qué significa.** Si el idioma no influyera, cada tema tendría una proporción de español parecida a 0.16. No es así. Parte de la agrupación refleja el idioma.
# %%
# Información mutua normalizada (NMI): cuánto dice el tema sobre el idioma.
# 0 = nada (son independientes); 1 = coinciden por completo. Solo se comparan inglés y español.
entropia <- function(x) { p <- table(x) / length(x); p <- p[p > 0]; -sum(p * log(p)) }
nmi <- function(a, b) { i <- entropia(a) + entropia(b) - entropia(paste(a, b)); i / ((entropia(a) + entropia(b)) / 2) }
dos <- corpus$idioma %in% c("en", "es")
cat("Información mutua normalizada tema-idioma:", round(nmi(es[dos], tema[dos]), 2), "\n")
cat("Máxima proporción de español en un tema:", round(max(tapply(es[dos], tema[dos], mean)), 2), "\n")
cat("Proporción de español en el corpus:", round(mean(es[dos]), 2), "\n")
# %% [md]
# ## 5. ¿Resiste a la semilla?
#
# El modelo empieza con números al azar. La **semilla** fija ese azar. Si los temas son sólidos, deberían parecerse con otra semilla.
#
# El **ARI** compara dos agrupaciones: 1 es la misma partición que la base; cerca de 0, parecido como al azar.
#
# **Qué deberías ver.** Una tabla con las semillas 2 a 11. Al preparar el curso, el ARI va de 0.40 a 0.84: ninguna semilla repite exactamente la solución base. El NMI con el idioma se mantiene entre 0.31 y 0.36. Puede tardar.
#
# **Qué significa.** Los documentos cambian bastante de grupo según la semilla. No presentes estos temas como algo fijo.
# %%
# Repite el modelo con las semillas 2 a 11 y lo compara con la solución base (semilla 1).
# ARI (índice de Rand ajustado) cercano a 0 indica un parecido como al azar. Puede tardar un poco.
estab <- do.call(rbind, lapply(2:11, function(s) {
  t2 <- max.col(nmf(X, K, s)$W, ties.method = "first")
  data.frame(semilla = s, ARI = round(compare(tema, t2, method = "adjusted.rand"), 2),
             NMI_idioma = round(nmi(es[dos], t2[dos]), 2))
}))
print(estab, row.names = FALSE)
# %% [md]
# ## ¿Y con otro número de temas?
#
# **Qué vamos a hacer.** Probar de 3 a 8 temas y guardar los resultados.
#
# **Qué deberías ver.** Para cada número: el **error** (qué tanto se aleja la aproximación de la tabla original), el NMI con el idioma y el tamaño del tema más pequeño. Al preparar el curso, el error baja de 28.38 a 27.80. Con 3 temas el NMI con el idioma cae a 0.02: el tema en español desaparece. Con 4 sube a 0.46: el idioma pesa más. Desde 6 temas, el más pequeño se queda en unos 51 documentos.
#
# El error suele bajar al agregar temas. Por eso no basta para decidir cuántos usar. Hay que leer y juzgar.
#
# Se guardan `temas_nmf.csv` y `temas_nmf_estabilidad.csv` en `salidas_r`.
# %%
# Prueba de 3 a 8 temas: error, relación con el idioma y tamaño del tema más pequeño.
# El error suele bajar al agregar temas, así que no basta para elegir cuántos.
# Se guardan el tema de cada documento (solución base) y la tabla de estabilidad.
porK <- do.call(rbind, lapply(3:8, function(k) {
  r <- nmf(X, k); t2 <- max.col(r$W, ties.method = "first")
  data.frame(temas = k, error = round(r$error, 2), NMI_idioma = round(nmi(es[dos], t2[dos]), 2), menor_tema = min(table(t2)))
}))
print(porK, row.names = FALSE)
write.csv(data.frame(id = corpus$id, tema = tema), file.path(SAL, "temas_nmf.csv"), row.names = FALSE)
write.csv(estab, file.path(SAL, "temas_nmf_estabilidad.csv"), row.names = FALSE)
# %% [md]
# ## 6. Un mapa de temas con nombres: BERTopic + IA
#
# **Para qué sirve.** NMF agrupa por palabras. **BERTopic** (Grootendorst, 2022) agrupa por **significado**: un modelo de lenguaje convierte cada texto en un vector, y textos parecidos quedan cerca aunque estén en distinto idioma. Encadena cuatro piezas:
#
# | Paso | Qué hace |
# |---|---|
# | 1. Representar | Un modelo de lenguaje convierte cada título + resumen en un vector (*embedding*). Aquí, `paraphrase-multilingual-MiniLM-L12-v2`. |
# | 2. Reducir (UMAP) | Pasa de 384 números a 5, conservando quién está cerca de quién. |
# | 3. Agrupar (HDBSCAN) | Forma grupos donde hay muchos textos juntos. Lo que no cae en ningún grupo queda como tema **-1, sin tema**. |
# | 4. Describir (c-TF-IDF) | Busca las palabras más propias de cada grupo. |
#
# Después, **un modelo de lenguaje (Claude) le pone nombre a cada tema** a partir de sus palabras y de cuatro títulos representativos.
#
# **Con qué datos:** los **478 incluidos** por el modelo en la práctica 3.
#
# **Los datos están congelados.** BERTopic solo existe en Python y tarda en instalarse en Colab. Se calculó al preparar el curso y aquí se abre el resultado: el tema de cada documento, su posición en el mapa y el nombre que le puso la IA. Ajustes usados: UMAP con 15 vecinos y semilla 42; HDBSCAN con grupos de 6 documentos o más, método `leaf`.
#
# **Qué deberías ver.** 19 temas y 204 documentos sin tema (43%). La tabla trae, por tema: documentos, nombre puesto por la IA y palabras principales.
# %%
# Se abren los dos resultados congelados de BERTopic: el tema y la posición de cada documento, y la tabla de temas.
mapa <- read.csv(file.path(DATOS, "temas_mapa.csv"), encoding = "UTF-8")
temas_bt <- read.csv(file.path(DATOS, "temas_bertopic.csv"), encoding = "UTF-8")
cat(nrow(temas_bt), "temas ·", sum(mapa$tema == -1), "documentos sin tema de", nrow(mapa), "\n")
print(temas_bt[, c("tema", "documentos", "nombre_ia", "terminos")], row.names = FALSE, right = FALSE)
# %% [md]
# ### El prompt que puso los nombres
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
# ### El mapa
#
# **Qué vamos a hacer.** Dibujar cada documento en el plano (UMAP a 2 dimensiones). Los documentos sin tema van en gris; los de cada tema, en su color con un brillo suave, y el nombre que puso la IA alrededor, con una línea hasta el centro del grupo (las líneas no se cruzan). Se guarda `mapa_temas.png`.
#
# **Cómo leerlo.** Puntos cercanos tienen textos de significado parecido. Las distancias largas y la forma general no se interpretan: UMAP conserva sobre todo a los vecinos cercanos.
#
# **Qué deberías ver.** Los grupos grandes: pesca de pequeña escala (45) y agua y riego (36). Dos temas se llaman "(textos en español)": juntan documentos por su **idioma**, no por su asunto. Es la misma trampa que con NMF, aunque el modelo sea multilingüe.
#
# **Piensa:** elige un tema y lee sus cuatro títulos (`temas_bt$titulos`). ¿El nombre de la IA lo describe? ¿Qué nombre le pondrías tú?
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
# Nombra tres temas **después** de leer sus documentos. Anota: lista de palabras vacías, número de temas, semilla y qué temas cambiaron con otra semilla. La tabla de estabilidad da un solo número por semilla. Para ver qué temas cambian, modifica la semilla en `m <- nmf(X, K)` escribiendo `m <- nmf(X, K, 2)`, ejecuta y compara las palabras. Después regresa al original.
# %% [md]
# ## En resumen
#
# 1. Un modelo de temas agrupa por palabras compartidas; no comprende los textos.
# 2. Las palabras vacías, el número de temas y la semilla cambian el resultado, así que se reportan.
# 3. En este corpus el idioma influye en los temas.
# 4. Un tema se nombra leyendo documentos, y se desconfía de él si no resiste a la semilla.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `object 'X' not found` o `object 'm' not found` | Ejecuta en orden desde arriba. |
# | La celda parece detenida | Las repeticiones tardan. Espera a que termine. |
# | Cambiaste `K` y los números no coinciden | Es esperable. Regresa a 5 para comparar con este texto. |
# | Error al editar las palabras vacías | Van separadas por espacios, dentro de las comillas. Cuida comillas y comas. |
