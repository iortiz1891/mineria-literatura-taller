# %% [md]
# # 3. Cribar con ayuda de la máquina
#
# **Para qué sirve.** **Cribar** es decidir, documento por documento, cuáles responden tu pregunta. Aquí se lee el título y el resumen. Es una de las partes más laboriosas de una revisión.
#
# **Criterios del taller.** Se incluye si cumple las tres:
#
# 1. trata de agricultura, pesca o sistemas alimentarios;
# 2. trata de *adaptación* al cambio o a la variabilidad climática;
# 3. tiene datos o análisis sobre México.
#
# **Ante la duda, incluir.**
#
# Ejemplos inventados: "Cambios de fecha de siembra del maíz ante la sequía en Oaxaca" cumple las tres. "Proyecciones de lluvia para México" no habla de agricultura ni de adaptación. "Emisiones de la ganadería en México" trata de mitigar (reducir emisiones), no de adaptarse.
#
# **Dónde estamos en la revisión**
#
# 1. Buscar → 2. Depurar → **3. Cribar (este cuaderno)** → 4 a 6. Describir y relacionar → 7. Mapa de evidencia
#
# **Qué tiene este cuaderno**
#
# - **3a.** Dos personas criban y comparan.
# - **3b.** Cómo se mide el error de un modelo de lenguaje.
# - **3c.** Simulación de aprendizaje activo.
#
# **Qué necesitas:** Colab con entorno R y una pareja de trabajo.
#
# **Qué tendrás al final:** tus decisiones, una medida de acuerdo con tu pareja, una lista de registros ordenados para seguir cribando y una ficha de uso de IA.
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, en orden.
#
# **Advertencia importante.** Las etiquetas de `cribado_modelo.csv` las produjo un modelo de lenguaje (Claude) para los 854 registros de la práctica 2, con el título y el resumen (hasta unos 2200 caracteres) y los tres criterios de arriba: los 754 de OpenAlex el 7 de diciembre de 2026 y los 100 de Scopus completados con OpenAlex el 8 de diciembre. **No están validadas por personas.** Sirven para practicar, no son la verdad.
# %% [md]
# **Qué vamos a hacer.** Bajar los datos y abrir el corpus depurado y las etiquetas del modelo. Una **etiqueta** es la decisión sobre un registro: 1 = incluir, 0 = excluir.
#
# Además de la decisión, el archivo trae `dudoso` (1 si el modelo dudó e incluyó por la regla "ante la duda, incluir") y `motivo` (para los excluidos, qué criterio falla: C1, C2 o C3).
#
# **Qué deberías ver.** Nada, si todo sale bien.
# %%
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
# Si no existe la carpeta "datos", se crea y se bajan los archivos CSV (tablas de texto) del curso.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("bitacora_busqueda.csv", "corpus_crudo.csv", "corpus_mejorado_crudo.csv", "bitacora_busqueda_mejorada.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "cribado_modelo.csv", "extraccion_modelo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"))
    if (!file.exists(file.path("datos", archivo)))   # solo baja lo que falta
      download.file(paste0(BASE, archivo), file.path("datos", archivo), mode = "wb", quiet = TRUE)
}
# Cribar es decidir qué documentos se incluyen. Se abren el corpus depurado y las etiquetas
# (decisiones 1 = incluir, 0 = excluir) del modelo. Los resultados se guardan en "salidas_r".
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
leer <- function(f) read.csv(file.path(DATOS, f), encoding = "UTF-8", fileEncoding = "UTF-8-BOM")
corpus <- leer("corpus_limpio.csv"); modelo <- leer("cribado_modelo.csv")
# %% [md]
# ## 3a. Cribado doble humano
#
# **Por qué dos personas.** Cualquiera se equivoca o interpreta distinto. Si dos deciden por separado, los desacuerdos muestran errores y criterios poco claros.
#
# **Qué hacer.** No hay archivos que bajar ni subir.
#
# 1. Ejecuta la celda de abajo: muestra los mismos 20 registros, numerados, a toda la sala.
# 2. Cada quien, **sin hablar**, decide 1 (incluir) o 0 (excluir) en cada uno, en una hoja de papel o en el cuaderno.
# 3. En la celda siguiente escribe tus 20 decisiones en `MIS_DECISIONES`, en orden. Tu pareja te dicta las suyas y las copias en `DECISIONES_PAREJA`.
#
# **Qué deberías ver.** Los 20 títulos con el inicio de su resumen.
# %%
# Los mismos 20 registros para todas las parejas: los primeros de muestra_cribado.csv.
muestra <- head(leer("muestra_cribado.csv"), 20)
for (i in seq_len(nrow(muestra))) {
  r <- gsub("\\s+", " ", muestra$resumen[i])
  cat(sprintf("\n[%d] %s (%s)\n     %s\n", i, muestra$titulo[i], muestra$anio[i],
              if (is.na(r) || r == "") "(sin resumen)" else paste0(substr(r, 1, 300), "…")))
}
# %% [md]
# ## Medir el acuerdo: kappa
#
# Contar "en cuántos coincidimos" engaña. Si casi todo se excluye, dos personas coinciden mucho incluso decidiendo a ciegas. El **kappa de Cohen** descuenta el acuerdo esperado por azar.
#
# Un ejemplo con 8 registros (es el ejemplo inventado del código):
#
# | Registro | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
# |---|---|---|---|---|---|---|---|---|
# | Persona A | 1 | 1 | 0 | 0 | 0 | 1 | 0 | 0 |
# | Persona B | 1 | 0 | 0 | 0 | 0 | 1 | 0 | 1 |
#
# - Coinciden en 6 de 8: acuerdo observado = 0.75.
# - Cada persona incluyó 3 de 8. Por azar coincidirían (3/8 × 3/8) + (5/8 × 5/8) = 0.53.
# - kappa = (0.75 − 0.53) / (1 − 0.53) = 0.47.
#
# 1 es acuerdo total. 0 es igual que al azar.
#
# **Tu decisión.** Escribe las dos listas de 20 números (solo 1 y 0) y ejecuta.
#
# **Qué deberías ver.**
#
# - Mientras falten decisiones: cuántas llevan y el ejemplo inventado, `kappa = 0.47`.
# - Con las dos listas: una tabla de 2 × 2 (filas, tú; columnas, tu pareja), su kappa y los registros en que no coincidieron.
#
# **Piensa:** si su kappa es bajo, ¿el problema es de las personas o de cómo está escrito el criterio?
# %%
MIS_DECISIONES    <- c()   # tus 20 decisiones, en orden; por ejemplo c(1, 0, 0, 1, ...)
DECISIONES_PAREJA <- c()   # las 20 de tu pareja, en el mismo orden
# tabla() cruza las decisiones de dos personas. kappa (de Cohen) mide su acuerdo descontando
# el que se esperaría por azar: 1 es acuerdo total y 0 es como al azar.
tabla <- function(a, b) table(factor(a, 0:1), factor(b, 0:1))
kappa <- function(a, b) { t <- tabla(a, b); n <- sum(t); po <- sum(diag(t)) / n; pe <- sum(rowSums(t) * colSums(t)) / n^2; (po - pe) / (1 - pe) }
listo <- length(MIS_DECISIONES) == 20 && length(DECISIONES_PAREJA) == 20 && all(c(MIS_DECISIONES, DECISIONES_PAREJA) %in% 0:1)
if (listo) {
  t <- tabla(MIS_DECISIONES, DECISIONES_PAREJA); names(dimnames(t)) <- c("yo", "pareja"); print(t)
  cat("kappa:", round(kappa(MIS_DECISIONES, DECISIONES_PAREJA), 2), "\n")
  dif <- which(MIS_DECISIONES != DECISIONES_PAREJA)
  cat("\nNo coincidieron en", length(dif), "registros:\n"); cat(sprintf("[%d] %s\n", dif, muestra$titulo[dif]), sep = "")
} else cat("Llevan", length(MIS_DECISIONES), "y", length(DECISIONES_PAREJA), "de 20 decisiones (solo 1 y 0).",
           "Ejemplo inventado: kappa =", round(kappa(c(1,1,0,0,0,1,0,0), c(1,0,0,0,0,1,0,1)), 2), "\n")
# %% [md]
# ## El consenso
#
# El **consenso** es la decisión acordada. Conversen cada desacuerdo.
#
# - Donde coincidieron, se queda su decisión.
# - Donde no, se **incluye** por omisión: ante la duda, incluir.
# - Si acuerdan otra cosa, anótenla en `ACUERDO` con el número del registro: `c("3" = 0, "17" = 1)`.
#
# **Qué deberías ver.** Cuántos de los 20 incluye el consenso. Se guarda en `salidas_r/consenso.csv`, y la práctica 3b lo usa para auditar al modelo.
# %%
ACUERDO <- c()   # por ejemplo c("3" = 0): el registro 3 se excluye
consenso <- NULL
if (listo) {
  dec <- ifelse(MIS_DECISIONES == DECISIONES_PAREJA, MIS_DECISIONES, 1)
  if (length(ACUERDO)) dec[as.integer(names(ACUERDO))] <- ACUERDO
  consenso <- data.frame(id = muestra$id, decision = dec)
  write.csv(merge(consenso, muestra[, c("id", "titulo")]), file.path(SAL, "consenso.csv"), row.names = FALSE, fileEncoding = "UTF-8")
  cat("El consenso incluye", sum(dec), "de 20. Guardado en", file.path(SAL, "consenso.csv"), "\n")
} else cat("Sin consenso todavía: la práctica 3b solo mostrará el total del modelo.\n")
# %% [md]
# ## 3b. Errores de un modelo de lenguaje
#
# Un **modelo de lenguaje** es un programa que genera texto; se le puede pedir que decida si incluir un registro. Para saber si lo hace bien se compara con una **referencia**. Aquí la referencia es el consenso de tu pareja (práctica 3a).
#
# Hay cuatro resultados posibles:
#
# | | Modelo incluye | Modelo excluye |
# |---|---|---|
# | **Personas incluyen** | verdadero positivo (vp) | falso negativo (fn): se pierde un estudio |
# | **Personas excluyen** | falso positivo (fp): sobra | verdadero negativo (vn) |
#
# Ejemplo inventado: de 20 registros, 5 son relevantes. El modelo incluye 6, y 4 de ellos son relevantes.
#
# - **Sensibilidad** = 4/5 = 0.80. De los relevantes, cuántos encontró.
# - **Precisión** = 4/6 = 0.67. De lo que incluyó, cuánto servía.
# - **Especificidad** = 13/15 = 0.87. De los no relevantes, cuántos descartó.
#
# En cribado, un falso negativo suele ser el error más grave: ese estudio ya no se vuelve a ver.
#
# **Qué deberías ver.**
#
# - Siempre: `Incluidos por el modelo: 479 de 854 (189 con duda)` y una tabla de por qué excluyó los otros 375. Al preparar el curso: 161 por C3 (no es sobre México), 119 por C1 (no es agricultura, pesca ni alimentación), 90 por C2 (no es adaptación) y 5 sin información suficiente.
# - Si hay consenso: además, las medidas y los títulos que el modelo perdió.
#
# **Ojo:** con 20 registros, un solo error cambia mucho los porcentajes. No generalices.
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
# Solo se evalúa si ya hay consenso (práctica 3a). La última línea se muestra siempre.
if (!is.null(consenso)) {
  m <- merge(consenso, modelo); print(desempeno(m$decision, m$decision_modelo))
  perdidos <- merge(m[m$decision == 1 & m$decision_modelo == 0, ], corpus[, c("id", "titulo")])
  cat("Estudios que el modelo perdió:", nrow(perdidos), "\n"); print(perdidos$titulo)
}
cat("Incluidos por el modelo:", sum(modelo$decision_modelo), "de", nrow(modelo),
    "(", sum(modelo$dudoso[modelo$decision_modelo == 1]), "con duda )\n")
# Por qué excluyó: el motivo empieza con el criterio que falla (C1, C2 o C3).
mot <- modelo$motivo[modelo$decision_modelo == 0]
cat("\nExcluidos por criterio:\n")
print(table(criterio = ifelse(grepl("^C[1-3]", mot), substr(mot, 1, 2), "sin información")))
# %% [md]
# ## 3c. Aprendizaje activo (simulación)
#
# **La idea.** En lugar de leer al azar, el programa aprende de tus primeras decisiones y te muestra antes los registros que parecen relevantes. Después de cada decisión vuelve a aprender. Eso es **aprendizaje activo**.
#
# **El clasificador.** Un **clasificador** asigna una clase o un puntaje a cada documento. El **bayesiano ingenuo** mira palabras. Ejemplo: si "farmers" aparece en 8 de cada 10 incluidos y en 2 de cada 10 excluidos, un documento con "farmers" sube de puntaje. Se llama ingenuo porque trata cada palabra por separado.
#
# **La simulación.** La computadora hace como si cribara 120 registros (la muestra de `muestra_ids.csv`), empezando con 3 incluidos y 3 excluidos. Compara dos estrategias, 20 veces cada una:
#
# - aprendizaje activo: sigue el de mayor puntaje;
# - al azar: sigue cualquiera.
#
# La **semilla** es un número que fija el azar, para que se pueda repetir.
#
# **Cuidado:** aquí la "verdad" son las etiquetas del modelo, sin validación humana. Solo muestra la mecánica; no dice cuánto trabajo ahorrarías en tu revisión.
#
# **Qué deberías ver.** Puede tardar. Una gráfica: en horizontal, registros revisados; en vertical, la parte de los relevantes ya encontrados. La línea punteada marca 95 %. Debajo:
#
# - activo: mediana de 92 registros para llegar al 95 % (peor caso, 96);
# - al azar: mediana de 115 (peor caso, 117).
#
# La **mediana** es el valor del centro de las 20 repeticiones.
#
# **Piensa:** ¿quién llega antes al 95 %? ¿Es mucho o poco ahorro? ¿Qué pasa con el 5 % restante?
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
# La simulación usa una muestra de 120 registros, para que no tarde demasiado.
muestra_ids <- leer("muestra_ids.csv")$id
base <- merge(modelo[modelo$id %in% muestra_ids, c("id", "decision_modelo")], corpus[, c("id", "titulo", "resumen")])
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
# ## ¿Cuándo dejar de cribar?
#
# La **regla de paro** dice cuándo te detienes. Defínela **antes** de empezar, para no acomodarla a tu cansancio. Un ejemplo de regla sencilla: "paro después de cierto número de registros seguidos sin ninguna inclusión". Para un procedimiento más completo, ver SAFE (Boetje y van de Schoot, 2024).
#
# ## Priorizar el resto del corpus
#
# **Qué vamos a hacer.** Hacer como si solo hubieras cribado la muestra de 120: aprender de esas decisiones y ordenar los otros 734. Si hiciste consenso, tus decisiones sustituyen a las del modelo.
#
# **Priorizar** es decidir qué leer primero. El puntaje **no** es una decisión ni una probabilidad. Nada queda excluido.
#
# Como el modelo cribó los 854, se puede revisar si el orden sirve: ¿cuántos de sus incluidos quedan arriba de la lista?
#
# **Qué deberías ver.** Los 10 títulos con mayor puntaje y cuántos incluidos del modelo caen entre los primeros 100, 200 y 300 de los 734. La lista completa queda en `ranking_cribado.csv`, en `salidas_r`. Si cambiaste etiquetas con tu consenso, tu orden puede ser distinto.
#
# Al preparar el curso: de los 411 incluidos del modelo entre los 734, el orden puso 77 en los primeros 100, 144 en los primeros 200 y 223 en los primeros 300. Leyendo al azar se esperarían unos 56, 112 y 168.
#
# **Piensa:** al preparar el curso, los 10 primeros títulos están en español. ¿Puede el clasificador estar aprendiendo el idioma además del tema? Aquí no se quitan palabras comunes como "de" o "la". Es una hipótesis: revísala leyendo los resúmenes.
# %%
# Aprende solo de la muestra de 120 (el consenso humano manda sobre el modelo) y ordena los otros
# 734. Verás los 10 títulos con mayor puntaje; la lista completa queda en ranking_cribado.csv.
# El puntaje sirve para ordenar: no es una decisión ni una probabilidad.
decision_modelo <- modelo$decision_modelo[match(corpus$id, modelo$id)]
etiq <- ifelse(corpus$id %in% muestra_ids, decision_modelo, NA)   # lo "ya cribado"
if (!is.null(consenso)) { k <- match(consenso$id, corpus$id); etiq[k] <- consenso$decision }
M <- matriz(palabras(paste(corpus$titulo, corpus$resumen)))
corpus$puntaje <- puntuar(M, etiq, which(!is.na(etiq)))
r <- corpus[is.na(etiq), ]; r <- r[order(-r$puntaje), ]
print(head(substr(r$titulo, 1, 90), 10))
write.csv(r[, c("id", "titulo", "puntaje")], file.path(SAL, "ranking_cribado.csv"), row.names = FALSE)
# ¿Sirve el orden? Cuenta cuántos incluidos del modelo caen arriba de la lista.
inc_r <- decision_modelo[match(r$id, corpus$id)] == 1
cat("\nIncluidos del modelo entre los", nrow(r), "por ordenar:", sum(inc_r), "\n")
for (n in c(100, 200, 300))
  cat(sprintf("  en los primeros %d: %d (%.0f %% de los incluidos)\n", n, sum(inc_r[1:n]), 100 * sum(inc_r[1:n]) / sum(inc_r)))
# %% [md]
# ## Opciones
#
# - **ASReview LAB** (gratis, con interfaz gráfica): importa `datos/para_asreview.csv`.
# - **Modelo abierto sin clave:** ver el cuaderno de Python.
#
# ## Opcional: preguntar a un modelo por API
#
# Una **API** es la puerta por la que un programa usa un servicio externo. Necesita **tu clave** y **puede tener costo**. Nunca escribas la clave en el cuaderno.
#
# Con `USAR_API <- TRUE`, la celda envía a Anthropic los criterios y el texto de 20 registros. Pide la clave aparte. El nombre del modelo en `MODELO` puede cambiar con el tiempo: revísalo en la documentación del proveedor antes de usarlo.
#
# **Qué deberías ver.** Con `FALSE` o `TRUE`: el **prompt** (la instrucción que recibe el modelo) armado para el primer registro. Con `FALSE`, además, el aviso de que no se envió nada. Con `TRUE`, las medidas comparadas con las etiquetas del **otro modelo**. Eso mide acuerdo entre modelos, no exactitud.
# %%
# Puedes cambiar MODELO y CRITERIOS.
MODELO <- "claude-haiku-5-5"
CRITERIOS <- "Cribas registros para una revisión de literatura. Criterios: incluir solo si trata (1) agricultura, pesca o sistemas alimentarios, (2) adaptación al cambio o variabilidad climática y (3) México. Ante la duda, incluir. Responde únicamente 1 o 0."
# armar_prompt(): junta los criterios y el título + resumen del registro (hasta 3000 caracteres).
armar_prompt <- function(texto) paste(CRITERIOS, substr(texto, 1, 3000), sep = "\n\n")
# preguntar(): envía el prompt a la API de Anthropic y devuelve 1, 0 o NA si la respuesta no es clara.
#   model: qué modelo responde; max_tokens: largo máximo de la respuesta; x-api-key: tu clave.
preguntar <- function(texto, clave) {
  r <- httr2::request("https://api.anthropic.com/v1/messages") |>
    httr2::req_headers(`x-api-key` = clave, `anthropic-version` = "2023-06-01") |>
    httr2::req_body_json(list(model = MODELO, max_tokens = 1000, messages = list(list(role = "user", content = armar_prompt(texto))))) |>
    httr2::req_perform() |> httr2::resp_body_json()
  s <- trimws(paste(unlist(lapply(r$content, function(b) b$text)), collapse = ""))
  if (substr(s, 1, 1) %in% c("0", "1")) as.integer(substr(s, 1, 1)) else NA
}
# strwrap(): corta el texto en líneas de 100 caracteres para leerlo mejor.
cat(strwrap(armar_prompt(paste(base$titulo[1], base$resumen[1])), 100), sep = "\n")
# %% [md]
# Ahora sí, el envío. Con `USAR_API <- TRUE`, la celda pide tu clave en un recuadro y manda los 20 registros, uno por uno.
# %%
# Déjalo en FALSE si no quieres usar la API. Con TRUE se envían a Anthropic los criterios y el texto de 20 registros, y puede tener costo.
USAR_API <- FALSE
if (USAR_API) {
  for (p in c("httr2", "askpass")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
  clave <- askpass::askpass("Clave API de Anthropic")
  # vapply(): aplica preguntar() a cada registro. Aquí la referencia son las etiquetas del otro modelo: mide acuerdo, no exactitud.
  p <- head(base, 20); p$api <- vapply(paste(p$titulo, p$resumen), preguntar, integer(1), clave = clave)
  print(desempeno(p$decision_modelo[!is.na(p$api)], p$api[!is.na(p$api)]))
} else cat("USAR_API es FALSE: no se envió nada a la API.\n")
# %% [md]
# ## Tu entregable: ficha de uso de IA
#
# Herramienta y versión · fecha · etapa · instrucción · validación · supervisión.
#
# **Mi regla de paro:**
#
# **¿Usaría el modelo? ¿En qué papel?**
# %% [md]
# ## En resumen
#
# 1. Cribar es aplicar criterios escritos. Si dos personas discrepan, revisen el criterio.
# 2. Kappa mide el acuerdo descontando el azar.
# 3. Un modelo se evalúa contra decisiones humanas, mirando sobre todo qué estudios pierde.
# 4. El aprendizaje activo ordena la lectura; la decisión y la regla de paro son tuyas.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | Sigue diciendo "Llevan … de 20 decisiones" | Cada lista debe tener exactamente 20 números, separados por comas, solo 1 y 0. |
# | La tabla o el kappa salen raros | Usa solo 1 y 0. No escribas "sí" o "no". |
# | kappa sale `NaN` | Ocurre cuando todas las decisiones son iguales. Revisa las dos listas. |
# | `object 'consenso' not found` | Ejecuta la celda del consenso (3a) antes de la de priorizar. |
# | `object 'base' not found` o similar al usar la API | Ejecuta antes todas las celdas anteriores. |
#
# **Sigue:** cuaderno 4, bibliometría.
