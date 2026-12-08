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
# BERTopic, otro método, se trabaja en el cuaderno 6 de Python. Aquí se construye un modelo basado en palabras (NMF), escrito con R base para ver cada paso. Se pone a prueba con dos preguntas: ¿separa por idioma? ¿resiste a la semilla? Solo se usa `igraph` para comparar agrupaciones.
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
  for (archivo in c("corpus_limpio.csv"))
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
