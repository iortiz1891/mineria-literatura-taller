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
# **Qué necesitas:** Colab con entorno R, una pareja de trabajo y algún programa de hoja de cálculo.
#
# **Qué tendrás al final:** tus decisiones, una medida de acuerdo con tu pareja, una lista de registros ordenados para seguir cribando y una ficha de uso de IA.
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, en orden.
#
# **Advertencia importante.** Las etiquetas de `etiquetas_modelo_demo.csv` las produjo un modelo de lenguaje (Claude) a partir del título y el inicio del resumen. **No están validadas por personas.** Sirven para practicar, no son la verdad.
# %% [md]
# **Qué vamos a hacer.** Bajar los datos y abrir el corpus depurado y las etiquetas del modelo. Una **etiqueta** es la decisión sobre un registro: 1 = incluir, 0 = excluir.
#
# **Qué deberías ver.** Nada, si todo sale bien.
# %%
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
# Si no existe la carpeta "datos", se crea y se bajan los archivos CSV (tablas de texto) del curso.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("bitacora_busqueda.csv", "corpus_crudo.csv", "corpus_mejorado_crudo.csv", "bitacora_busqueda_mejorada.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"))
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
# ## 3a. Cribado doble humano
#
# **Por qué dos personas.** Cualquiera se equivoca o interpreta distinto. Si dos deciden por separado, los desacuerdos muestran errores y criterios poco claros.
#
# **Qué hacer**
#
# 1. Cambia `PERSONA` a tu letra, `"A"` o `"B"`, y ejecuta.
# 2. En el panel de archivos de Colab (icono de carpeta), entra en `datos` y descarga tu archivo `persona_A.csv` o `persona_B.csv`.
# 3. Ábrelo en una hoja de cálculo. Llena la columna `decision` con 1 o 0 en los 20 registros. **No hablen entre ustedes.**
# 4. Guarda como CSV (UTF-8, separado por comas), con el mismo nombre.
# 5. En **un mismo cuaderno**, sube los dos archivos a la carpeta `datos`, reemplazando los vacíos.
#
# Los dos reciben los mismos 20 registros: los primeros de `muestra_cribado.csv`. La celda no sobrescribe un archivo que ya existe.
#
# **Cuidado:** Colab borra los archivos cuando se cierra la sesión. Conserva tu copia descargada.
#
# **Qué deberías ver.** Un mensaje que te pide llenar la columna `decision`.
# %%
PERSONA <- "A"   # cada integrante pone su letra: "A" o "B"
# Crea tu archivo con 20 registros. Si ya existe, no se sobrescribe, así no pierdes tus decisiones.
destino <- file.path(DATOS, paste0("persona_", PERSONA, ".csv"))
if (!file.exists(destino)) write.csv(head(leer("muestra_cribado.csv"), 20), destino, row.names = FALSE, na = "", fileEncoding = "UTF-8")
cat("Llena la columna decision (1/0) en", destino, "y vuelve a ejecutar lo de abajo.\n")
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
# **Qué deberías ver.**
#
# - Sin archivos llenos: `Aún no hay archivos; ejemplo inventado: kappa = 0.47`.
# - Con los dos: una tabla de 2 × 2 (filas, persona A; columnas, persona B), el kappa y los títulos en que no coincidieron.
#
# **Después.** Se crea `consenso_borrador.csv` en `salidas_r`. Conversen cada desacuerdo, llenen las celdas vacías de la columna `decision` y guarden el resultado como `consenso.csv` en `datos`. El **consenso** es la decisión acordada.
#
# **Piensa:** si su kappa es bajo, ¿el problema es de las personas o de cómo está escrito el criterio?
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
# ## 3b. Errores de un modelo de lenguaje
#
# Un **modelo de lenguaje** es un programa que genera texto; se le puede pedir que decida si incluir un registro. Para saber si lo hace bien se compara con una **referencia**. Aquí la referencia es tu consenso humano (`consenso.csv`).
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
# **Qué deberías ver.** Si no existe `consenso.csv`, solo `Incluidos por el modelo: 49 de 120`. Si existe, además las medidas y los títulos que el modelo perdió.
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
# Solo se evalúa si ya guardaste consenso.csv en "datos". La última línea se muestra siempre.
consenso <- opcional("consenso.csv")
if (!is.null(consenso)) {
  m <- merge(consenso, modelo); print(desempeno(m$decision, m$decision_modelo))
  perdidos <- merge(m[m$decision == 1 & m$decision_modelo == 0, ], corpus[, c("id", "titulo")])
  cat("Estudios que el modelo perdió:", nrow(perdidos), "\n"); print(perdidos$titulo)
}
cat("Incluidos por el modelo:", sum(modelo$decision_modelo), "de", nrow(modelo), "\n")
# %% [md]
# ## 3c. Aprendizaje activo (simulación)
#
# **La idea.** En lugar de leer al azar, el programa aprende de tus primeras decisiones y te muestra antes los registros que parecen relevantes. Después de cada decisión vuelve a aprender. Eso es **aprendizaje activo**.
#
# **El clasificador.** Un **clasificador** asigna una clase o un puntaje a cada documento. El **bayesiano ingenuo** mira palabras. Ejemplo: si "farmers" aparece en 8 de cada 10 incluidos y en 2 de cada 10 excluidos, un documento con "farmers" sube de puntaje. Se llama ingenuo porque trata cada palabra por separado.
#
# **La simulación.** La computadora hace como si cribara los 120 registros, empezando con 3 incluidos y 3 excluidos. Compara dos estrategias, 20 veces cada una:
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
# - activo: mediana de 90 registros para llegar al 95 % (peor caso, 93);
# - al azar: mediana de 114.5 (peor caso, 118).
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
# ## ¿Cuándo dejar de cribar?
#
# La **regla de paro** dice cuándo te detienes. Defínela **antes** de empezar, para no acomodarla a tu cansancio. Un ejemplo de regla sencilla: "paro después de cierto número de registros seguidos sin ninguna inclusión". Para un procedimiento más completo, ver SAFE (Boetje y van de Schoot, 2024).
#
# ## Priorizar el resto del corpus
#
# **Qué vamos a hacer.** Aprender de los registros ya etiquetados y ordenar los que no lo están. Si hiciste consenso, tus decisiones sustituyen a las del modelo.
#
# **Priorizar** es decidir qué leer primero. El puntaje **no** es una decisión ni una probabilidad. Nada queda excluido.
#
# **Qué deberías ver.** Los 10 títulos con mayor puntaje. La lista completa queda en `ranking_cribado.csv`, en `salidas_r`. Si cambiaste etiquetas con tu consenso, tu orden puede ser distinto.
#
# **Piensa:** al preparar el curso, los 10 primeros títulos están en español. ¿Puede el clasificador estar aprendiendo el idioma además del tema? Aquí no se quitan palabras comunes como "de" o "la". Es una hipótesis: revísala leyendo los resúmenes.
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
# **Qué deberías ver.** Con `FALSE`, nada. Con `TRUE`, las medidas comparadas con las etiquetas del **otro modelo**. Eso mide acuerdo entre modelos, no exactitud.
# %%
# Déjalo en FALSE si no quieres usar la API (conexión de un programa con un servicio externo).
# Con TRUE se envían a Anthropic los criterios y el texto de 20 registros, y puede tener costo.
# Puedes cambiar MODELO y CRITERIOS.
USAR_API <- FALSE
MODELO <- "claude-haiku-5-5"
CRITERIOS <- "Cribas registros para una revisión de literatura. Criterios: incluir solo si trata (1) agricultura, pesca o sistemas alimentarios, (2) adaptación al cambio o variabilidad climática y (3) México. Ante la duda, incluir. Responde únicamente 1 o 0."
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
# | Sigue diciendo "Aún no hay archivos" | Los dos archivos deben estar en `datos`, llamarse exactamente `persona_A.csv` y `persona_B.csv` y tener la columna `decision` llena. |
# | Error al leer tu CSV | La hoja de cálculo pudo guardarlo con punto y coma. Guárdalo de nuevo como CSV separado por comas, UTF-8. |
# | La tabla o el kappa salen raros | Usa solo 1 y 0. No escribas "sí" o "no". |
# | kappa sale `NaN` | Ocurre cuando todas las decisiones son iguales. Revisa los archivos. |
# | `object 'consenso' not found` | Ejecuta la celda de 3b antes de la de priorizar. |
# | `object 'base' not found` o similar al usar la API | Ejecuta antes todas las celdas anteriores. |
#
# **Sigue:** cuaderno 4, bibliometría.
