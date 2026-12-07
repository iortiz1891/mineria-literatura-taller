# %% [md]
# # 4. Bibliometría: describir y relacionar
# Primero lo sencillo: contar. Después, relacionar. Todo describe **lo que se publicó y quedó indexado**, no la realidad.
#
# **Presentación:** bloque 4, láminas 77–85. Ejercicio: lámina 109 (junto con el cuaderno 7).
# %%
# igraph es el paquete para trabajar con redes. Se instala solo si falta.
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
# Se abren el corpus depurado y un ranking de ejemplo con una probabilidad de inclusión por registro.
# "inc" son los que tienen 0.5 o más. Puedes cambiar ese umbral.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
corpus <- read.csv(file.path(DATOS, "corpus_limpio.csv"), encoding = "UTF-8")
rank <- read.csv(file.path(DATOS, "ranking_demo.csv"), encoding = "UTF-8")
inc <- corpus[corpus$id %in% rank$id[rank$prob >= 0.5], ]
cat(nrow(inc), "registros incluidos de forma PROVISIONAL (falta revisión humana)\n")
# %% [md]
# ## Primero, describir (corpus depurado completo, sin cribar)
# %%
# Total de registros, rango de años, tipos de documento e idiomas más frecuentes.
cat(nrow(corpus), "registros ·", min(corpus$anio), "a", max(corpus$anio), "\n")
print(head(sort(table(corpus$tipo), decreasing = TRUE), 5))
print(head(sort(table(corpus$idioma), decreasing = TRUE), 3))
# %% [md]
# ## ¿Dónde se publica?
# La «fuente» mezcla revistas, repositorios y editoriales: revísala antes de hablar de revistas.
# %%
# Cuenta registros por fuente y grafica las 8 principales.
fuentes <- sort(table(corpus$fuente[corpus$fuente != ""]), decreasing = TRUE)
cat("Sin fuente:", sum(corpus$fuente == ""), "· fuentes distintas:", length(fuentes), "· con un solo registro:", sum(fuentes == 1), "\n")
top8 <- rev(head(fuentes, 8)); par(mar = c(4, 20, 1, 1))
barplot(as.numeric(top8), names.arg = substr(names(top8), 1, 40), horiz = TRUE, las = 1, xlab = "registros", cex.names = .8)
# %% [md]
# ## ¿Qué se cita más?
# El número de citas depende de la edad del documento, del campo y de la base. No mide calidad.
# %%
# Los 8 documentos más citados: citas, año y título.
mas <- head(corpus[order(-corpus$citas), ], 8)
cat(sprintf("%5d  %d  %s", mas$citas, mas$anio, substr(mas$titulo, 1, 70)), sep = "\n")
# %% [md]
# ## ¿Cuántas personas publican una sola vez?
# %%
# Cuenta en cuántos registros aparece cada nombre. La tabla muestra cuántos nombres
# aparecen en 1 registro, en 2, etc. Un mismo nombre escrito de dos formas cuenta como dos.
nombres <- table(unlist(lapply(strsplit(corpus$autores, ";"), function(a) unique(trimws(a[nzchar(trimws(a))])))))
print(table(factor(nombres), dnn = "registros por nombre"))
# %% [md]
# ## Coocurrencia de palabras clave
# %%
# "gen" son palabras clave demasiado generales que se quitan. Puedes editar la lista.
gen <- c("climate change", "geography", "political science", "environmental science", "business", "biology", "adaptation (eye)", "adaptation")
listas <- lapply(strsplit(tolower(inc$palabras_clave), ";"), function(k) sort(setdiff(unique(trimws(k[nzchar(trimws(k))])), gen)))
# Coocurrencia: dos palabras clave aparecen en el mismo documento.
# Se usan las palabras presentes en 4 documentos o más, y los pares que coinciden al menos 2 veces.
# Puedes cambiar esos dos números (4 y 2).
frec <- table(unlist(listas))
pares <- do.call(rbind, lapply(listas, function(l) { l <- l[frec[l] >= 4]; if (length(l) > 1) t(combn(l, 2)) }))
e <- aggregate(w ~ a + b, data.frame(a = pares[, 1], b = pares[, 2], w = 1), sum); e <- e[e$w >= 2, ]
names(e)[3] <- "weight"
# Se arma la red: cada nodo (punto) es una palabra y cada enlace, una coincidencia.
# Comunidad: grupo de nodos más conectados entre sí que con el resto; se detecta con el método de Louvain.
# set.seed() fija la semilla del azar para que el resultado se pueda repetir.
G <- graph_from_data_frame(e, directed = FALSE)
set.seed(1); com <- cluster_louvain(G)
# Dibuja la red (el color indica la comunidad), la guarda como red_palabras.png
# y lista hasta 6 palabras principales de cada comunidad.
dibujar <- function() plot(G, vertex.size = 2 + sqrt(as.numeric(frec[V(G)$name])) * 2, vertex.color = membership(com), vertex.label.cex = .7, vertex.label.color = "black", edge.color = "grey85", layout = layout_with_fr(G))
dibujar()
png(file.path(SAL, "red_palabras.png"), 1800, 1300, res = 150); dibujar(); invisible(dev.off())
for (g in communities(com)) cat("-", paste(head(g[order(-frec[g])], 6), collapse = ", "), "\n")
# %% [md]
# Cambia la semilla, la frecuencia mínima o usa `cluster_leiden` (Traag et al., 2019). ¿Qué grupos sobreviven?
# ## Co-citación: la base intelectual
# %%
# Aquí se cuentan las obras más citadas por los registros incluidos: las 10 primeras, con su enlace.
# (Co-citación es cuando dos obras aparecen juntas en una lista de referencias; esa red se hace en el cuaderno 5.)
refs <- unlist(strsplit(inc$referencias, ";")); top <- head(sort(table(refs), decreasing = TRUE), 10)
print(data.frame(enlace = paste0("https://openalex.org/", names(top)), veces = as.integer(top)))
# %% [md]
# ## Entregable
# Tres cifras descriptivas con su advertencia y un nombre para cada comunidad.
# %%
# Muestra las 4 palabras principales de cada comunidad para que le pongas nombre.
for (g in communities(com)) cat("(ponle nombre) ->", paste(head(g[order(-frec[g])], 4), collapse = ", "), "\n")
