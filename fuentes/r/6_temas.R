# %% [md]
# # 6. Modelos de temas en R: TF-IDF y NMF
# **Presentación:** bloque 5, láminas 96–104.
#
# BERTopic se trabaja en el cuaderno 6 de Python. Aquí se construye en R un modelo de temas basado en palabras (NMF), escrito con R base para ver cada paso, y se pone a prueba con las mismas dos preguntas: ¿separa por idioma? ¿resiste a la semilla?
# Solo se usa `igraph` para comparar particiones.
# %%
# igraph se usa aquí para comparar agrupaciones. Se instala solo si falta.
if (!requireNamespace("igraph", quietly = TRUE)) install.packages("igraph")
library(igraph)
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
# Si no existe la carpeta "datos", se crea y se bajan los archivos CSV (tablas de texto) del curso.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("bitacora_busqueda.csv", "corpus_crudo.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"))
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
# ## 1. De texto a tabla de términos
# La lista de palabras vacías es corta y está a la vista: cámbiala y observa qué pasa.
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
# ## 2. Factorizar: X ≈ W H
# `W` dice cuánto pesa cada tema en cada documento; `H`, cuánto pesa cada término en cada tema. Las reglas multiplicativas mantienen todo positivo.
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
# %%
# Muestra los 3 títulos con más peso en cada tema.
for (j in 1:K) { cat("\nTema", j, "\n"); cat(paste(" -", substr(corpus$titulo[order(-m$W[, j])][1:3], 1, 80)), sep = "\n") }
# %% [md]
# ## 4. ¿Separa por idioma?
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
# ## 5. ¿Resiste a la semilla y al número de temas?
# ARI = 1 significa la misma partición que la solución base.
# %%
# Repite el modelo con las semillas 2 a 11 y lo compara con la solución base (semilla 1).
# ARI (índice de Rand ajustado) cercano a 0 indica un parecido como al azar. Puede tardar un poco.
estab <- do.call(rbind, lapply(2:11, function(s) {
  t2 <- max.col(nmf(X, K, s)$W, ties.method = "first")
  data.frame(semilla = s, ARI = round(compare(tema, t2, method = "adjusted.rand"), 2),
             NMI_idioma = round(nmi(es[dos], t2[dos]), 2))
}))
print(estab, row.names = FALSE)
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
# ## Entregable
# Nombra tres temas **después** de leer sus documentos y escribe: lista de palabras vacías, número de temas, semilla y qué temas cambiaron con otra semilla.
