# %% [md]
# # 3. Cribar con ayuda de la máquina
# **Incluir** si: (1) agricultura, pesca o sistemas alimentarios; (2) *adaptación* al cambio o variabilidad climática; (3) México. Ante la duda, incluir.
# 
# **Presentación:** bloque 3, láminas 49–76. 3a: lámina 54 (20 min) · 3c: lámina 62 (8 min) · 3b: lámina 76 (6 min).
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
# Cribar es decidir qué documentos se incluyen. Se abren el corpus depurado y las etiquetas
# (decisiones 1 = incluir, 0 = excluir) del modelo. Los resultados se guardan en "salidas_r".
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
leer <- function(f) read.csv(file.path(DATOS, f), encoding = "UTF-8", fileEncoding = "UTF-8-BOM")
corpus <- leer("corpus_limpio.csv"); modelo <- leer("etiquetas_modelo_demo.csv")
# %% [md]
# ## 3a. Cribado doble humano · lámina 54
# Cada persona decide (1/0) los mismos 20 primeros registros de `muestra_cribado.csv`, sin hablar. Guarden `persona_A.csv` y `persona_B.csv` en `datos`.
# %%
PERSONA <- "A"   # cada integrante pone su letra: "A" o "B"
# Crea tu archivo con 20 registros. Si ya existe, no se sobrescribe, así no pierdes tus decisiones.
destino <- file.path(DATOS, paste0("persona_", PERSONA, ".csv"))
if (!file.exists(destino)) write.csv(head(leer("muestra_cribado.csv"), 20), destino, row.names = FALSE, na = "", fileEncoding = "UTF-8")
cat("Llena la columna decision (1/0) en", destino, "y vuelve a ejecutar lo de abajo.\n")
# %%
# tabla() cruza las decisiones de dos personas. kappa (de Cohen) mide su acuerdo descontando
# el que se esperaría por azar: 1 es acuerdo total y 0 es como al azar.
# opcional() abre un archivo solo si existe y ya tiene alguna decisión.
tabla <- function(a, b) table(factor(a, 0:1), factor(b, 0:1))
kappa <- function(a, b) { t <- tabla(a, b); n <- sum(t); po <- sum(diag(t)) / n; pe <- sum(rowSums(t) * colSums(t)) / n^2; (po - pe) / (1 - pe) }
opcional <- function(f) if (file.exists(file.path(DATOS, f))) { x <- leer(f); x <- x[!is.na(x$decision), c("id", "decision")]; if (nrow(x)) x }
A <- opcional("persona_A.csv"); B <- opcional("persona_B.csv")
# Si están los archivos de A y B, verás su tabla, el kappa y los títulos en que no coinciden.
# Si falta alguno, verás un kappa calculado con datos inventados.
if (!is.null(A) && !is.null(B)) {
  ab <- merge(A, B, by = "id", suffixes = c("_A", "_B"))
  print(tabla(ab$decision_A, ab$decision_B)); cat("kappa:", round(kappa(ab$decision_A, ab$decision_B), 2), "\n")
  print(merge(ab[ab$decision_A != ab$decision_B, ], corpus[, c("id", "titulo")]))
  ab$decision <- ifelse(ab$decision_A == ab$decision_B, ab$decision_A, NA)
  write.csv(merge(ab, corpus[, c("id", "titulo")]), file.path(SAL, "consenso_borrador.csv"), row.names = FALSE, na = "")
  cat("Resuelvan las celdas vacías de consenso_borrador.csv y guárdenlo como", file.path(DATOS, "consenso.csv"), "\n")
} else cat("Aún no hay archivos; ejemplo inventado: kappa =", round(kappa(c(1,1,0,0,0,1,0,0), c(1,0,0,0,0,1,0,1)), 2), "\n")
# %% [md]
# ## 3b. Errores de un modelo de lenguaje · lámina 76
# Las etiquetas de `etiquetas_modelo_demo.csv` son de un modelo (Claude), sin validar. Su referencia es el consenso humano (`consenso.csv`).
# %%
# Compara al modelo contra la referencia humana.
# vp/vn: aciertos al incluir/excluir. fn: relevantes que se perdieron. fp: incluidos de más.
# Sensibilidad: parte de los relevantes que encontró. Especificidad: parte de los no relevantes que descartó.
# Precisión: parte de lo que incluyó que sí era relevante.
desempeno <- function(ref, pred) {
  vp <- sum(ref == 1 & pred == 1); fn <- sum(ref == 1 & pred == 0); vn <- sum(ref == 0 & pred == 0); fp <- sum(ref == 0 & pred == 1)
  round(c(n = length(ref), sensibilidad = vp / max(vp + fn, 1), especificidad = vn / max(vn + fp, 1),
          precision = vp / max(vp + fp, 1), relevantes_perdidos = fn, kappa = kappa(ref, pred)), 2)
}
# Solo se evalúa si ya guardaste consenso.csv en "datos". La última línea se muestra siempre.
consenso <- opcional("consenso.csv")
if (!is.null(consenso)) {
  m <- merge(consenso, modelo); print(desempeno(m$decision, m$decision_modelo))
  perdidos <- merge(m[m$decision == 1 & m$decision_modelo == 0, ], corpus[, c("id", "titulo")])
  cat("Estudios que el modelo perdió:", nrow(perdidos), "\n"); print(perdidos$titulo)
}
cat("Incluidos por el modelo:", sum(modelo$decision_modelo), "de", nrow(modelo), "\n")
# %% [md]
# ## 3c. Aprendizaje activo con un clasificador bayesiano ingenuo (simulación) · láminas 58–62
# La «verdad» aquí son las etiquetas del modelo, solo para ver la mecánica.
# %%
# palabras() lista las palabras distintas (de 3 letras o más) de cada documento.
# matriz() arma la matriz documento-término: una fila por documento, una columna por palabra,
# con 1 si aparece y 0 si no. Ignora palabras presentes en menos de 2 documentos (min_df).
palabras <- function(x) { x <- iconv(chartr("áéíóúüñàèìòùâêîôûãõçäëïö", "aeiouunaeiouaeiouaocaeio", tolower(x)), "UTF-8", "ASCII", sub = ""); lapply(strsplit(x, "[^a-z]+"), function(w) unique(w[nchar(w) > 2])) }
matriz <- function(docs, min_df = 2) { voc <- table(unlist(docs)); voc <- names(voc)[voc >= min_df]; t(vapply(docs, function(w) as.numeric(voc %in% w), numeric(length(voc)))) }
# Clasificador bayesiano ingenuo: aprende qué palabras son más comunes en los incluidos que en los
# excluidos y da un puntaje a cada documento. Mayor puntaje = se parece más a los incluidos.
puntuar <- function(X, y, ent) {
  p1 <- (colSums(X[ent[y[ent] == 1], , drop = FALSE]) + 1) / (sum(y[ent] == 1) + 2)
  p0 <- (colSums(X[ent[y[ent] == 0], , drop = FALSE]) + 1) / (sum(y[ent] == 0) + 2)
  drop(X %*% log((p1 / (1 - p1)) / (p0 / (1 - p0)))) + sum(log((1 - p1) / (1 - p0)))   # log-razón (previas iguales)
}
base <- merge(modelo[, c("id", "decision_modelo")], corpus[, c("id", "titulo", "resumen")])
X <- matriz(palabras(paste(base$titulo, base$resumen))); y <- base$decision_modelo
# Simula una revisión. Empieza con 3 incluidos y 3 excluidos y revisa uno por uno.
# Con aprendizaje activo sigue el de mayor puntaje (se reentrena cada vez); si no, uno al azar.
simular <- function(semilla, activo = TRUE) {
  set.seed(semilla); v <- c(sample(which(y == 1), 3), sample(which(y == 0), 3))
  while (length(v) < length(y)) {
    resto <- setdiff(seq_along(y), v)
    v <- c(v, if (activo) resto[which.max(puntuar(X, y, v)[resto])] else resto[sample.int(length(resto), 1)])
  }
  cumsum(y[v]) / sum(y)
}
# Repite cada estrategia 20 veces con distinta semilla (número que fija el azar para poder repetirlo).
# Puede tardar un poco. La gráfica muestra qué parte de los relevantes se lleva encontrada.
# La línea punteada marca 95 %. También verás cuántos registros hubo que revisar para llegar ahí.
act <- sapply(1:20, simular); azar <- sapply(1:20, simular, activo = FALSE)
matplot(cbind(rowMeans(act), rowMeans(azar)), type = "l", lty = 1, col = c("steelblue", "orange"), xlab = "registros revisados", ylab = "sensibilidad acumulada")
abline(h = .95, lty = 3); legend("bottomright", c("aprendizaje activo", "al azar"), col = c("steelblue", "orange"), lty = 1)
for (n in c("act", "azar")) { k <- apply(get(n), 2, function(c) which(c >= .95)[1]); cat(n, ": para 95 %, mediana", median(k), "(peor", max(k), ")\n") }
# %% [md]
# Defina la **regla de paro** antes de cribar (ver SAFE; Boetje y van de Schoot, 2024).
# ## Priorizar el resto del corpus
# %%
# Aprende de los registros ya etiquetados (el consenso humano manda sobre el modelo) y ordena los
# que no tienen etiqueta. Verás los 10 títulos con mayor puntaje; la lista completa queda en
# ranking_cribado.csv. El puntaje sirve para ordenar: no es una decisión ni una probabilidad.
etiq <- modelo$decision_modelo[match(corpus$id, modelo$id)]
if (!is.null(consenso)) { k <- match(consenso$id, corpus$id); etiq[k] <- consenso$decision }
M <- matriz(palabras(paste(corpus$titulo, corpus$resumen)))
corpus$puntaje <- puntuar(M, etiq, which(!is.na(etiq)))
r <- corpus[is.na(etiq), ]; r <- r[order(-r$puntaje), ]
print(head(substr(r$titulo, 1, 90), 10))
write.csv(r[, c("id", "titulo", "puntaje")], file.path(SAL, "ranking_cribado.csv"), row.names = FALSE)
# %% [md]
# ## Opciones
# - **ASReview LAB** (gratis, con interfaz): importa `datos/para_asreview.csv`.
# - **Modelo abierto sin clave:** ver el cuaderno de Python.
# ## Opcional: API (tu clave, puede tener costo; nunca la escribas en el cuaderno)
# %%
# Déjalo en FALSE si no quieres usar la API (conexión de un programa con un servicio externo).
# Con TRUE se envían a Anthropic los criterios y el texto de 20 registros, y puede tener costo.
# Puedes cambiar MODELO y CRITERIOS.
USAR_API <- FALSE
MODELO <- "claude-haiku-5-5"
CRITERIOS <- "Criterios: incluir solo si trata (1) agricultura, pesca o sistemas alimentarios, (2) adaptación al cambio o variabilidad climática y (3) México. Ante la duda, incluir. Responde únicamente 1 o 0."
if (USAR_API) {
  for (p in c("httr2", "askpass")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
  clave <- askpass::askpass("Clave API de Anthropic")
  # Envía un documento (hasta 3000 caracteres) y devuelve 1, 0 o NA si la respuesta no es clara.
  preguntar <- function(texto) {
    r <- httr2::request("https://api.anthropic.com/v1/messages") |>
      httr2::req_headers(`x-api-key` = clave, `anthropic-version` = "2023-06-01") |>
      httr2::req_body_json(list(model = MODELO, max_tokens = 1000, messages = list(list(role = "user", content = paste(CRITERIOS, substr(texto, 1, 3000), sep = "\n\n"))))) |>
      httr2::req_perform() |> httr2::resp_body_json()
    s <- trimws(paste(unlist(lapply(r$content, function(b) b$text)), collapse = ""))
    if (substr(s, 1, 1) %in% c("0", "1")) as.integer(substr(s, 1, 1)) else NA
  }
  # Aquí la referencia son las etiquetas del otro modelo, no personas: mide acuerdo, no exactitud.
  p <- head(base, 20); p$api <- vapply(paste(p$titulo, p$resumen), preguntar, integer(1))
  print(desempeno(p$decision_modelo[!is.na(p$api)], p$api[!is.na(p$api)]))
}
# %% [md]
# ## Entregable: ficha de uso de IA (lámina 74)
# Herramienta y versión · fecha · etapa · instrucción · validación · supervisión.
# 
# **Mi regla de paro:**
# 
# **¿Usaría el modelo? ¿En qué papel?**
