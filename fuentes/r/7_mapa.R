# %% [md]
# # 7. Mapa de evidencia
#
# **Para qué sirve.** Un **mapa de evidencia** es una tabla que cruza dos aspectos de tu pregunta y cuenta cuántos estudios hay en cada cruce. Muestra dónde se concentra la investigación y dónde parece haber poca.
#
# Aquí se cruzan:
#
# - el **sistema productivo** (maíz, café, ganadería, pesca, riego o agua);
# - el tipo de **respuesta** (conocimiento local, variedades, tecnología, política, migración).
#
# **Dónde estamos en la revisión**
#
# 1. Buscar → 2. Depurar → 3. Cribar → 4 a 6. Describir → **7. Mapa (este cuaderno)**
#
# Se hace **al final**, porque necesita decisiones de inclusión y una **codificación**: asignar categorías a cada estudio.
#
# **Dos maneras de codificar, dos mapas**
#
# - **Mapa A, contando palabras:** rápido y burdo. Un estudio cae en una celda si su resumen menciona ciertas palabras.
# - **Mapa B, con una ficha de extracción:** alguien lee cada estudio y llena una ficha corta (sistema, respuesta, región, tipo de estudio, escala). Aquí la llenó un modelo de lenguaje (Claude) con título y resumen, para los 416 incluidos: `extraccion_modelo.csv`. **Sin validación humana.**
#
# **Qué necesitas:** Colab con entorno R. No hay que subir archivos.
#
# **Qué tendrás al final:** dos mapas de calor, unas tablas de la ficha y una frase prudente sobre lo que muestran.
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, en orden.
# %% [md]
# **Qué vamos a hacer.** Abrir el corpus y quedarnos con los registros que el modelo incluyó en la práctica 3 (`cribado_modelo.csv`).
#
# **Advertencia:** ese cribado lo hizo un modelo de lenguaje, **sin validación humana**. El mapa es un ejercicio, no un resultado de la revisión.
#
# **Qué deberías ver.** `416 registros incluidos de forma PROVISIONAL`.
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
# Se abren el corpus depurado y el cribado del modelo (práctica 3): 1 = incluir, 0 = excluir.
# "inc" son los registros que el modelo incluyó.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
corpus <- read.csv(file.path(DATOS, "corpus_limpio.csv"), encoding = "UTF-8")
cribado <- read.csv(file.path(DATOS, "cribado_modelo.csv"), encoding = "UTF-8")
inc <- corpus[corpus$id %in% cribado$id[cribado$decision_modelo == 1], ]
cat(nrow(inc), "registros incluidos de forma PROVISIONAL (cribado por un modelo, falta revisión humana)\n")
# %% [md]
# ## Mapa A: sistema productivo × respuesta, contando palabras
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
# Al preparar el curso, la celda más alta es riego / agua × manejo y tecnología (59). La más vacía es ganadería × conocimiento local (3).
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
mapa <- t(sapply(sistemas, function(s) sapply(respuestas, function(r) sum(grepl(s, texto, perl = TRUE) & grepl(r, texto, perl = TRUE)))))
print(mapa)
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
dibujar(mapa, "Mapa A: registros por celda (palabras)")
write.csv(mapa, file.path(SAL, "mapa_evidencia.csv"))
# %% [md]
# ## Mapa B: sistema productivo × respuesta, con la ficha de extracción
#
# **Qué vamos a hacer.** Abrir la ficha que llenó el modelo para los 416 incluidos y cruzar las mismas dos dimensiones, ahora con categorías leídas y no con palabras.
#
# Cada estudio tiene uno o más sistemas y una o más respuestas, separados por `; `. Un estudio con dos sistemas y una respuesta cuenta en dos celdas.
#
# Hay una respuesta nueva: **vulnerabilidad/percepción (sin respuesta concreta)**. Son estudios que describen el riesgo o lo que perciben los productores, pero no una medida de adaptación. El mapa A no la podía ver.
#
# **Qué deberías ver.** Una tabla de 8 sistemas × 7 respuestas, su mapa de calor y el archivo `mapa_ficha.csv`.
#
# Al preparar el curso: la celda más llena es agricultura en general × vulnerabilidad/percepción (47), es decir, estudios sin una respuesta concreta. Entre las respuestas concretas destacan maíz × variedades/diversidad (39) y agricultura en general × política (37). Finanzas/seguros casi no aparece (8 estudios), y hay celdas en cero, como agua/riego × conocimiento local.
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
# ## Lo demás que trae la ficha
#
# **Qué vamos a hacer.** Contar los otros tres campos: región (estado de México, "nacional" o "no indicado"), tipo de estudio y escala.
#
# **Qué deberías ver.** Las 10 regiones más frecuentes y dos tablas cortas. Al preparar el curso: 142 estudios sin región indicada, 96 de alcance nacional y, entre los estados, Chiapas al frente (37).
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
# Elige una celda casi vacía. Antes de llamarla "vacío de investigación", pregunta:
#
# - ¿La búsqueda la cubre?
# - ¿La base de datos la indexa?
# - ¿La codificación la ve?
# - ¿O de verdad nadie la ha estudiado?
#
# **Mi frase sobre el mapa:**
#
# Un ejemplo prudente: "Entre 416 registros incluidos por un modelo, sin revisión humana, pocos tratan ganadería con conocimiento local; falta revisar la búsqueda y la codificación".
# %% [md]
# ## En resumen
#
# 1. El mapa cuenta estudios por cruce de categorías. No dice si las medidas de adaptación funcionan.
# 2. El resultado depende de cómo defines cada categoría.
# 3. Una celda vacía es una pregunta por investigar, no una conclusión.
# 4. Contar palabras es rápido; una ficha leída es más fiel. Para un mapa real, la inclusión y la ficha las revisan personas.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `object 'inc' not found` | Ejecuta la primera celda. |
# | `figure margins too large` | Agranda la ventana de gráficas. La tabla impresa tiene los mismos números. |
# | Una categoría cuenta casi todo | Revisa que no haya un `\|\|` ni un `\|` suelto al principio o al final del patrón. |
# | Error al agregar una categoría | Sigue la forma `"nombre" = "patrón"`, separada por comas. |
