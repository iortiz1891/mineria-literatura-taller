# %% [md]
# # 7. Mapa de evidencia
# Cruza dos dimensiones de tu pregunta y cuenta. Se hace **al final**: necesita decisiones de inclusión y una codificación.
#
# **Presentación:** bloque 5, láminas 106–109. Ejercicio: lámina 109.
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
# Se abren el corpus depurado y un ranking de ejemplo con una probabilidad de inclusión por registro.
# "inc" son los que tienen 0.5 o más. Puedes cambiar ese umbral.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
corpus <- read.csv(file.path(DATOS, "corpus_limpio.csv"), encoding = "UTF-8")
rank <- read.csv(file.path(DATOS, "ranking_demo.csv"), encoding = "UTF-8")
inc <- corpus[corpus$id %in% rank$id[rank$prob >= 0.5], ]
cat(nrow(inc), "registros incluidos de forma PROVISIONAL (falta revisión humana)\n")
# %% [md]
# ## Mapa de evidencia: sistema productivo × respuesta (codificación burda; verifica a mano)
# %%
# Cada categoría se define con una expresión regular (patrón de búsqueda de texto).
# La barra | significa "o". Puedes agregar términos o categorías.
# Primero van los sistemas productivos y después las respuestas.
sistemas <- c("maíz / milpa" = "ma[ií]ze?\\b|\\bcorn\\b|milpa", "café" = "coffee|caf[eé]|cafetal", "ganadería" = "livestock|cattle|dairy|ganader", "pesca" = "fisher|pesca|pesquer", "riego / agua" = "irrigat|riego|water|agua")
respuestas <- c("conocimiento local" = "local knowledge|traditional|indigenous|conocimiento|ind[ií]gena", "variedades / diversidad" = "variet|landrace|divers|nativ|criollo",
                "manejo y tecnología" = "technolog|tecnolog|management|manejo|irrigat|riego", "política y gobernanza" = "polic|pol[ií]tica|governance|gobernanza|institu", "migración / medios de vida" = "migra|livelihood|medios de vida|income|ingreso")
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
# ## Entregable
# Elige una celda casi vacía. Antes de llamarla vacío: ¿la búsqueda la cubre? ¿la base la indexa? ¿la codificación la ve? ¿nadie la ha estudiado?
#
# **Mi frase sobre el mapa:**
