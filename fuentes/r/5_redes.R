# %% [md]
# # 5. Redes bibliométricas
#
# **Para qué sirve.** Una **red** dibuja relaciones. Tiene **nodos** (puntos) y **enlaces** (líneas). Según qué pongas en cada uno, respondes preguntas distintas:
#
# | Red | Nodo | Enlace | Pregunta |
# |---|---|---|---|
# | Coautoría | una persona | firmaron juntas | ¿quién publica con quién? |
# | Acoplamiento bibliográfico | un documento del corpus | citan obras en común | ¿qué documentos comparten base? |
# | Co-citación | una obra citada | se citan juntas | ¿qué obras forman la base del tema? |
#
# **Dónde estamos en la revisión:** describir y relacionar, después del cuaderno 4. Es material para después del taller.
#
# **Verlas en VOSviewer, sin instalar nada.** Mapas del curso ya preparados (calculados con este mismo cuaderno): [coautoría](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/coautoria.json) · [acoplamiento](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/acoplamiento.json) · [co-citación](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/cocitacion.json). Tus propios archivos `.json` se guardan en la sección final del cuaderno, "Las tres redes en VOSviewer".
#
# **Cómo abrir tu archivo.** En Colab, abre el panel de archivos (icono de carpeta), descarga el `.json` de la carpeta `salidas_r`, entra a [app.vosviewer.com](https://app.vosviewer.com), usa el botón **Open** y elige tu archivo.
#
# Ahí puedes acercar, buscar un nombre y ver los vecinos de cada punto. Las posiciones y los grupos son los que calculó este cuaderno, no los que calcularía VOSviewer.
#
# **Qué necesitas:** Colab con entorno R. No hay que subir archivos.
#
# **Qué tendrás al final:** tres redes en imagen y un archivo para abrir una de ellas en Gephi.
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, en orden.
#
**Con qué datos:** solo los **478 incluidos por el modelo** en la práctica 3, de forma provisional. Las comunidades pueden diferir de las del cuaderno de Python.
# %% [md]
# **Qué vamos a hacer.** Abrir los datos y definir herramientas que se usarán tres veces: una resume una red, otra la dibuja y otra forma pares.
#
# Términos que verás en los resultados:
#
# - **Componente mayor:** el grupo conectado más grande. Dentro de él se puede llegar de cualquier nodo a otro siguiendo líneas.
# - **Comunidad:** grupo de nodos más unidos entre sí que con el resto (método de **Louvain**).
# - **Modularidad (Q):** qué tan separadas quedan las comunidades. Compara los enlaces dentro de cada grupo con los que habría si las líneas se repartieran al azar. 0 = como al azar; arriba de 0.3 ya hay grupos claros. Louvain busca justo la Q más alta: una Q alta dice que los grupos existen en la red, no que sean temas reales.
# - **ARI** (índice de Rand ajustado): compara dos formas de agrupar. 1 = iguales; cerca de 0 = parecido como al azar. Aquí se repite el agrupamiento con 20 semillas distintas y se reporta el ARI mediano. La **semilla** fija el azar.
#
# **Qué deberías ver.** `478 registros incluidos de forma PROVISIONAL`. Los avisos sobre objetos `masked` al cargar `igraph` son normales.
# %%
# igraph es el paquete para trabajar con redes. Se instala solo si falta.
if (!requireNamespace("igraph", quietly = TRUE)) install.packages("igraph")
library(igraph)
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
# Si no existe la carpeta "datos", se crea y se bajan solo los archivos CSV (tablas de texto) que usa esta práctica.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("corpus_limpio.csv", "cribado_modelo.csv", "referencias_cocitadas.csv"))
    if (!file.exists(file.path("datos", archivo)))   # solo baja lo que falta
      download.file(paste0(BASE, archivo), file.path("datos", archivo), mode = "wb", quiet = TRUE)
}
# Se abren el corpus depurado, el cribado del modelo y una tabla con los datos de las obras más citadas.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
corpus <- read.csv(file.path(DATOS, "corpus_limpio.csv"), encoding = "UTF-8")
# Solo se usan los registros que el modelo incluyó en la práctica 3: "inc".
cribado <- read.csv(file.path(DATOS, "cribado_modelo.csv"), encoding = "UTF-8")
inc <- corpus[corpus$id %in% cribado$id[cribado$decision_modelo == 1], ]
cat(nrow(inc), "registros incluidos de forma PROVISIONAL (cribado por un modelo, falta revisión humana)\n")
titulos <- read.csv(file.path(DATOS, "referencias_cocitadas.csv"), encoding = "UTF-8")
# lista() separa los textos con ";" en listas sin repetidos. "refs": referencias de cada documento.
lista <- function(s) lapply(strsplit(ifelse(is.na(s), "", s), ";"), function(x) sort(unique(trimws(x[nzchar(trimws(x))]))))
refs <- setNames(lista(inc$referencias), inc$id)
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
# a_vosviewer() guarda la red en el formato de VOSviewer Online (un archivo .json).
# Nodos: nombre, posición, grupo (color) y peso (tamaño). Enlaces: par de nodos y fuerza.
if (!requireNamespace("jsonlite", quietly = TRUE)) install.packages("jsonlite")
a_vosviewer <- function(G, pos, nombres, com, peso, nombre_peso, archivo) {
  items <- lapply(seq_len(vcount(G)), function(i) list(id = i, label = as.character(nombres[i]),
    x = round(pos[i, 1], 4), y = round(pos[i, 2], 4), cluster = as.integer(membership(com)[i]),
    weights = setNames(list(as.numeric(peso[i]), as.numeric(degree(G)[i])), c(nombre_peso, "Enlaces"))))
  p <- ends(G, E(G), names = FALSE)
  enlaces <- lapply(seq_len(nrow(p)), function(i) list(source_id = p[i, 1], target_id = p[i, 2], strength = round(E(G)$weight[i], 4)))
  jsonlite::write_json(list(network = list(items = items, links = enlaces)), file.path(SAL, paste0(archivo, ".json")), auto_unbox = TRUE, digits = NA)
  cat("Guardado para VOSviewer:", file.path(SAL, paste0(archivo, ".json")), "\n")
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
# ## Coautoría
#
# **Ejemplo.** Un artículo firmado por Ana, Beto y Carla crea tres enlaces: Ana-Beto, Ana-Carla y Beto-Carla. Si Ana y Beto firman otro, su enlace pesa 2.
#
# **Qué vamos a hacer.** Incluir solo nombres con 2 documentos o más que tengan al menos una coautoría entre ellos.
#
# **Cuidado:** la unión es por nombre. Hay riesgo con homónimos (dos personas, un nombre) y con variantes (una persona, dos nombres).
#
# **Qué deberías ver.** 260 nodos, 907 enlaces, componente mayor de 146, 34 comunidades, modularidad 0.79 y ARI mediano 0.92. Y el dibujo, con etiqueta en algunos nodos.
#
# **Qué significa.** El componente mayor junta a poco más de la mitad de los nodos (146 de 260): el resto son grupos que no publican con los demás, al menos entre los incluidos.
#
# **Prueba tú:** cambia `>= 2` por `>= 3`. La red se hará más pequeña.
# %%
# Coautoría: dos personas se unen si firman juntas. Solo entran nombres con 2 documentos o más
# (puedes cambiar ese 2). El peso del enlace es el número de documentos que comparten.
aut <- lista(inc$autores); n_doc <- table(unlist(aut)); frecuentes <- names(n_doc)[n_doc >= 2]
p <- enlaces(lapply(aut, function(l) l[l %in% frecuentes]))
e <- aggregate(weight ~ a + b, data.frame(a = p[, 1], b = p[, 2], weight = 1), sum)
A <- graph_from_data_frame(e, directed = FALSE)
com_a <- resumir(A, "coautoría")
dibujar(A, com_a, V(A)$name, as.numeric(n_doc[V(A)$name]) * 4, "red_coautoria")
# %% [md]
# ## Acoplamiento bibliográfico (Kessler, 1963)
#
# Dos documentos están **acoplados** si citan las mismas obras.
#
# **Ejemplo.** El documento 1 cita X, Y, Z, W. El documento 2 cita X, Y, Z, V. Comparten 3 referencias, así que aquí quedan unidos.
#
# No basta contar: compartir 3 de 4 referencias es más que compartir 3 de 200. El **coseno de Salton** ajusta: compartidas ÷ raíz de (referencias del 1 × referencias del 2). En el ejemplo, 3 ÷ raíz de (4 × 4) = 0.75.
#
# **Qué vamos a hacer.** Usar documentos con 5 referencias o más y unir los pares con 3 o más en común.
#
# **Qué deberías ver.** 228 nodos, 892 enlaces, componente mayor de 209, 19 comunidades, modularidad 0.63 y ARI mediano 0.75. Luego, 3 títulos de cada uno de los 6 grupos más grandes y el dibujo. En los títulos se asoman temas como maíz y semillas, pesca de pequeña escala, pequeños productores, café, sequía y migración, y la Mixteca de Oaxaca.
#
# Sin cribar salía un grupo sobre el agua en **New Mexico** (Estados Unidos), porque la búsqueda de "Mexico" también lo atrapa. Entre los 478 ya no está: el cribado lo quitó.
#
# **Piensa:** lee los títulos de un grupo. ¿Qué nombre le pondrías? ¿Hay alguno que no encaje?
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
m <- match(V(B)$name, inc$id)
for (g in head(communities(com_b)[order(-sizes(com_b))], 6)) { cat("\nGrupo de", length(g), "documentos\n"); cat(paste(" -", substr(inc$titulo[match(head(g[order(-strength(B)[g])], 3), inc$id)], 1, 100)), sep = "\n") }
ap <- sapply(strsplit(inc$autores[m], ";"), function(x) if (length(x)) tail(strsplit(trimws(x[1]), " ")[[1]], 1) else "")
dibujar(B, com_b, paste(ap, inc$anio[m]), strength(B) * 8, "red_acoplamiento")
# %% [md]
# ## Co-citación (Small, 1973)
#
# Ahora los nodos son las **obras citadas**, que pueden no estar en tu corpus.
#
# **Ejemplo.** Tres artículos distintos citan a la vez las obras X e Y. Entonces X e Y se co-citan 3 veces.
#
# **Qué vamos a hacer.** Usar obras citadas 5 veces o más, y pares citados juntos al menos 3 veces.
#
# **Qué deberías ver.** 183 nodos, 728 enlaces, componente mayor de 172, 12 comunidades, modularidad 0.62 y ARI mediano 0.91. Después, hasta 5 obras por comunidad con las veces que se citan. Una comunidad reúne obras sobre café; otra, varias sobre maíz.
#
# Se guarda `red_cocitacion.graphml`, que puedes abrir en Gephi (un programa para explorar redes).
#
# **Prueba tú:** sube `>= 5` a `>= 7`. No lo bajes: la tabla de títulos del curso solo cubre obras citadas 5 veces o más, y verías datos faltantes (`NA`).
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
# ## Tu entregable
#
# Elige una red. Define qué es un nodo, qué es un enlace y qué umbrales se usaron. Nombra dos comunidades **después** de leer sus títulos.
# %% [md]
# ## En resumen
#
# 1. Una red solo se entiende si dices qué es el nodo, qué es el enlace y qué umbral usaste.
# 2. Acoplamiento une documentos por lo que citan; co-citación une obras por quién las cita juntas.
# 3. Un ARI menor que 1 indica que las comunidades cambian con la semilla.
# 4. Una comunidad es una pista para leer, no una conclusión.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `could not find function "resumir"` o `"dibujar"` | Ejecuta la primera celda. |
# | El dibujo es ilegible | Baja `n` en `dibujar()` o abre el PNG de la carpeta `salidas_r`. |
# | Error al subir mucho un umbral | La red quedó sin enlaces. Regresa al valor original. |
# | Tus números difieren | Revisa que no hayas cambiado umbrales y ejecuta todo desde arriba. |
