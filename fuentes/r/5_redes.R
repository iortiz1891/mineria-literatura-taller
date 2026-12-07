# %% [md]
# # 5. Redes bibliométricas
# **Presentación:** bloque 4, láminas 86–93.
# 
# ¿Quién publica con quién? ¿Qué documentos comparten base? ¿Qué obras se citan juntas?
# Se usa el corpus depurado completo (sin cribar). Las comunidades pueden diferir de las de Python.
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
# Se abren el corpus depurado y una tabla con los datos de las obras más citadas.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
corpus <- read.csv(file.path(DATOS, "corpus_limpio.csv"), encoding = "UTF-8")
titulos <- read.csv(file.path(DATOS, "referencias_cocitadas.csv"), encoding = "UTF-8")
# lista() separa los textos con ";" en listas sin repetidos. "refs": referencias de cada documento.
lista <- function(s) lapply(strsplit(ifelse(is.na(s), "", s), ";"), function(x) sort(unique(trimws(x[nzchar(trimws(x))]))))
refs <- setNames(lista(corpus$referencias), corpus$id)
# En una red, los nodos son los puntos y los enlaces las líneas que los unen.
# Comunidad: grupo de nodos más conectados entre sí que con el resto (método de Louvain).
# resumir() imprime el tamaño de la red; "componente mayor" es el grupo conectado más grande.
# Modularidad: qué tan separadas están las comunidades (más alta, más separadas).
# ARI: qué tanto se parecen las comunidades al cambiar la semilla del azar (1 = iguales).
resumir <- function(G, nombre) {
  set.seed(1); com <- cluster_louvain(G)
  ari <- sapply(2:21, function(s) { set.seed(s); compare(com, cluster_louvain(G), method = "adjusted.rand") })
  cat(nombre, "| nodos:", vcount(G), "| enlaces:", ecount(G), "| componente mayor:", max(components(G)$csize),
      "| comunidades:", length(com), "| modularidad:", round(modularity(com), 2), "| ARI mediano:", round(median(ari), 2), "\n")
  com
}
# dibujar() muestra la red, la guarda como imagen PNG en "salidas_r" y pone etiqueta
# solo a los n nodos más grandes (puedes cambiar n).
dibujar <- function(G, com, etiquetas, tam, archivo, n = 20) {
  e <- ifelse(rank(-tam, ties.method = "first") <= n, etiquetas, NA)
  set.seed(3); pos <- layout_with_fr(G)
  f <- function() plot(G, layout = pos, vertex.size = 2 + sqrt(tam), vertex.color = membership(com), vertex.label = e, vertex.label.cex = .6, vertex.label.color = "black", edge.color = "grey85")
  f(); png(file.path(SAL, paste0(archivo, ".png")), 1800, 1300, res = 150); f(); invisible(dev.off())
}
# enlaces() forma todos los pares posibles dentro de cada lista.
enlaces <- function(listas) do.call(rbind, lapply(listas, function(l) if (length(l) > 1) t(combn(l, 2))))
# %% [md]
# ## Coautoría (unión por nombre: cuidado con homónimos y variantes)
# %%
# Coautoría: dos personas se unen si firman juntas. Solo entran nombres con 2 documentos o más
# (puedes cambiar ese 2). El peso del enlace es el número de documentos que comparten.
aut <- lista(corpus$autores); n_doc <- table(unlist(aut)); frecuentes <- names(n_doc)[n_doc >= 2]
p <- enlaces(lapply(aut, function(l) l[l %in% frecuentes]))
e <- aggregate(weight ~ a + b, data.frame(a = p[, 1], b = p[, 2], weight = 1), sum)
A <- graph_from_data_frame(e, directed = FALSE)
com_a <- resumir(A, "coautoría")
dibujar(A, com_a, V(A)$name, as.numeric(n_doc[V(A)$name]) * 4, "red_coautoria")
# %% [md]
# ## Acoplamiento bibliográfico (Kessler, 1963), coseno de Salton
# %%
# Acoplamiento bibliográfico: dos documentos se unen si citan las mismas obras.
# Entran documentos con 5 referencias o más.
docs <- names(refs)[lengths(refs) >= 5]
M <- table(factor(rep(docs, lengths(refs[docs])), docs), unlist(refs[docs]))
M <- matrix(as.numeric(M), nrow = length(docs), dimnames = list(docs, NULL))
# S cuenta las referencias compartidas. Se enlazan los pares con 3 o más (umbral que puedes cambiar).
# El coseno de Salton ajusta ese conteo según el largo de las dos listas de referencias.
S <- tcrossprod(M); n <- diag(S)
i <- which(S >= 3 & upper.tri(S), arr.ind = TRUE)
B <- graph_from_data_frame(data.frame(a = docs[i[, 1]], b = docs[i[, 2]], weight = S[i] / sqrt(n[i[, 1]] * n[i[, 2]])), directed = FALSE)
com_b <- resumir(B, "acoplamiento")
# Muestra 3 títulos de cada uno de los 6 grupos más grandes y dibuja la red.
# Las etiquetas son la última palabra del nombre de quien firma primero y el año.
m <- match(V(B)$name, corpus$id)
for (g in head(communities(com_b)[order(-sizes(com_b))], 6)) { cat("\nGrupo de", length(g), "documentos\n"); cat(paste(" -", substr(corpus$titulo[match(head(g[order(-strength(B)[g])], 3), corpus$id)], 1, 100)), sep = "\n") }
ap <- sapply(strsplit(corpus$autores[m], ";"), function(x) if (length(x)) tail(strsplit(trimws(x[1]), " ")[[1]], 1) else "")
dibujar(B, com_b, paste(ap, corpus$anio[m]), strength(B) * 8, "red_acoplamiento")
# %% [md]
# ## Co-citación (Small, 1973)
# %%
# Co-citación: dos obras se unen si un mismo documento las cita juntas.
# Entran obras citadas 5 veces o más, y pares citados juntos al menos 3 veces. Puedes cambiar ambos.
# El peso se ajusta según cuántas veces se cita cada obra.
veces <- table(unlist(refs)); citadas <- names(veces)[veces >= 5]
p <- enlaces(lapply(refs, function(l) l[l %in% citadas]))
e <- aggregate(juntas ~ a + b, data.frame(a = p[, 1], b = p[, 2], juntas = 1), sum); e <- e[e$juntas >= 3, ]
e$weight <- e$juntas / sqrt(as.numeric(veces[e$a]) * as.numeric(veces[e$b]))
K <- graph_from_data_frame(e, directed = FALSE)
com_k <- resumir(K, "co-citación")
# Muestra hasta 5 obras principales de cada comunidad, con las veces que se citan, y dibuja la red.
k <- match(V(K)$name, titulos$id)
corto <- paste(sapply(strsplit(titulos$autor[k], " "), tail, 1), titulos$anio[k])
for (g in communities(com_k)) { g <- head(g[order(-as.numeric(veces[g]))], 5); cat("\n"); cat(sprintf("%3d  %s", as.integer(veces[g]), substr(titulos$titulo[match(g, titulos$id)], 1, 90)), sep = "\n") }
dibujar(K, com_k, corto, as.numeric(veces[V(K)$name]) * 4, "red_cocitacion", 25)
# El archivo .graphml se puede abrir en programas de redes como Gephi.
write_graph(K, file.path(SAL, "red_cocitacion.graphml"), "graphml")
# %% [md]
# ## Entregable
# Elige una red: define nodo, enlace y umbrales, y nombra dos comunidades después de leer sus títulos.
