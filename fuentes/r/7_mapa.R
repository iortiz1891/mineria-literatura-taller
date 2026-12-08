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
# **Qué necesitas:** Colab con entorno R. No hay que subir archivos.
#
# **Qué tendrás al final:** una tabla, un mapa de calor y una frase prudente sobre lo que muestra.
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, en orden.
# %% [md]
# **Qué vamos a hacer.** Abrir el corpus y quedarnos con los registros que el ranking de ejemplo marca con `prob` de 0.5 o más.
#
# **Advertencia:** ese ranking se deriva de las etiquetas de un modelo de lenguaje, **sin validación humana**. El mapa es un ejercicio, no un resultado de la revisión.
#
# **Qué deberías ver.** `256 registros incluidos de forma PROVISIONAL`.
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
# Se abren el corpus depurado y un ranking de ejemplo con una probabilidad de inclusión por registro.
# "inc" son los que tienen 0.5 o más. Puedes cambiar ese umbral.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
corpus <- read.csv(file.path(DATOS, "corpus_limpio.csv"), encoding = "UTF-8")
rank <- read.csv(file.path(DATOS, "ranking_demo.csv"), encoding = "UTF-8")
inc <- corpus[corpus$id %in% rank$id[rank$prob >= 0.5], ]
cat(nrow(inc), "registros incluidos de forma PROVISIONAL (falta revisión humana)\n")
# %% [md]
# ## Mapa: sistema productivo × respuesta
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
# Al preparar el curso, la celda más alta es riego / agua × política y gobernanza (28). Las celdas de ganadería son las más vacías: de 3 a 5.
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
par(mar = c(13, 12, 3, 1))   # márgenes anchos para que quepan los nombres
image(1:ncol(mapa), 1:nrow(mapa), t(mapa), col = hcl.colors(20, "Blues", rev = TRUE), axes = FALSE, xlab = "", ylab = "", main = "Registros por celda")
axis(1, 1:ncol(mapa), colnames(mapa), las = 2, tick = FALSE); axis(2, 1:nrow(mapa), rownames(mapa), las = 2, tick = FALSE)
text(c(row(t(mapa))), c(col(t(mapa))), c(t(mapa)), col = ifelse(c(t(mapa)) > max(mapa) / 2, "white", "black"))
write.csv(mapa, file.path(SAL, "mapa_evidencia.csv"))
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
# Un ejemplo prudente: "Entre 256 registros provisionales, pocos mencionan juntos ganadería y conocimiento local; falta revisar la búsqueda y la codificación".
# %% [md]
# ## En resumen
#
# 1. El mapa cuenta estudios por cruce de categorías. No dice si las medidas de adaptación funcionan.
# 2. El resultado depende de cómo defines cada categoría.
# 3. Una celda vacía es una pregunta por investigar, no una conclusión.
# 4. Para un mapa real se necesitan inclusión y codificación revisadas por personas.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `object 'inc' not found` | Ejecuta la primera celda. |
# | `figure margins too large` | Agranda la ventana de gráficas. La tabla impresa tiene los mismos números. |
# | Una categoría cuenta casi todo | Revisa que no haya un `\|\|` ni un `\|` suelto al principio o al final del patrón. |
# | Error al agregar una categoría | Sigue la forma `"nombre" = "patrón"`, separada por comas. |
