# %% [md]
# # 4. Bibliometría: describir y relacionar
#
# **Para qué sirve.** La **bibliometría** estudia las publicaciones con números: cuántas hay, dónde salen, qué se cita, qué temas aparecen juntos. Te da un panorama antes de leer a fondo.
#
# **La advertencia principal:** todo describe **lo que se publicó y quedó indexado** (registrado en la base), no lo que ocurre en el campo. Muchas experiencias de adaptación de comunidades no se publican.
#
# **Dónde estamos en la revisión**
#
# 1. Buscar → 2. Depurar → 3. Cribar → 3b. Extraer → **4. Describir y relacionar (este cuaderno)** → 7. Mapa de evidencia
#
# **Qué necesitas:** Colab con entorno R. No hay que subir archivos.
#
# **Qué tendrás al final:** cifras descriptivas, una red de palabras clave con grupos que tú vas a nombrar y una lista de obras muy citadas.
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, en orden.
# %% [md]
# **Qué vamos a hacer.** Cargar `igraph` (un paquete para redes) y abrir dos tablas: el corpus depurado y el cribado de la práctica 3 (`cribado_modelo.csv`).
#
# Los registros que el modelo incluyó se guardan en `inc`, los "incluidos".
#
# **Advertencia:** ese cribado lo hizo un modelo de lenguaje (Claude) con título y resumen, **sin validación humana**. Es solo para practicar.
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
  for (archivo in c("corpus_limpio.csv", "cribado_modelo.csv"))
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
# ## Primero, describir
#
# Esta parte y las tres siguientes usan el corpus depurado **completo (853), sin cribar**.
#
# **Qué deberías ver.** 853 registros, de 1981 a 2026. Predominan los artículos (569). Los tres idiomas más frecuentes: inglés (712), español (136) y portugués (3).
#
# **Piensa:** 2026 aún no terminaba cuando se descargó el corpus. ¿Cómo afectaría eso a una gráfica por año?
# %%
# Total de registros, rango de años, tipos de documento e idiomas más frecuentes.
cat(nrow(corpus), "registros ·", min(corpus$anio), "a", max(corpus$anio), "\n")
print(head(sort(table(corpus$tipo), decreasing = TRUE), 5))
print(head(sort(table(corpus$idioma), decreasing = TRUE), 3))
# %% [md]
# ## ¿Dónde se publica?
#
# **Qué vamos a hacer.** Contar registros por **fuente** y graficar las 8 principales. La "fuente" mezcla revistas, repositorios y editoriales: revísala antes de hablar de revistas.
#
# **Qué deberías ver.** 42 registros sin fuente, 486 fuentes distintas y 349 con un solo registro. Después, una gráfica de barras horizontales.
#
# **Qué significa.** Las publicaciones están muy dispersas. Una búsqueda limitada a pocas revistas perdería mucho.
# %%
# Cuenta registros por fuente y grafica las 8 principales.
fuentes <- sort(table(corpus$fuente[corpus$fuente != ""]), decreasing = TRUE)
cat("Sin fuente:", sum(corpus$fuente == ""), "· fuentes distintas:", length(fuentes), "· con un solo registro:", sum(fuentes == 1), "\n")
top8 <- rev(head(fuentes, 8)); par(mar = c(4, 20, 1, 1))
barplot(as.numeric(top8), names.arg = substr(names(top8), 1, 40), horiz = TRUE, las = 1, xlab = "registros", cex.names = .8)
# %% [md]
# ## ¿Qué se cita más?
#
# Una **cita** es la mención de un trabajo en las referencias de otro.
#
# **Qué deberías ver.** Los 8 documentos con más citas: número de citas, año y título. El primero tiene 1388 y trata de fósforo y eutrofización: **no responde la pregunta**. Un documento muy citado puede estar fuera de tema si el corpus no está cribado.
#
# El número de citas depende de la edad del documento, del campo y de la base. **No mide calidad.**
#
# **Piensa:** en la lista aparecen títulos sobre inundaciones y salud o sobre introducción de especies. ¿Responden la pregunta del taller? Esto pasa porque el corpus aún no está cribado.
# %%
# Los 8 documentos más citados: citas, año y título.
mas <- head(corpus[order(-corpus$citas), ], 8)
cat(sprintf("%5d  %d  %s", mas$citas, mas$anio, substr(mas$titulo, 1, 70)), sep = "\n")
# %% [md]
# ## ¿Cuántas personas publican una sola vez?
#
# **Qué vamos a hacer.** Contar en cuántos registros aparece cada nombre.
#
# **Cómo leer la tabla.** La fila de arriba es "número de registros"; la de abajo, "cuántos nombres". Al preparar el curso, 2676 nombres aparecen en 1 registro, 240 en 2, y solo uno llega a 17.
#
# **Cuidado:** se cuentan **nombres**, no personas. "J. Pérez" y "Juan Pérez" cuentan como dos. Dos personas distintas con el mismo nombre cuentan como una.
# %%
# Cuenta en cuántos registros aparece cada nombre. La tabla muestra cuántos nombres
# aparecen en 1 registro, en 2, etc. Un mismo nombre escrito de dos formas cuenta como dos.
nombres <- table(unlist(lapply(strsplit(corpus$autores, ";"), function(a) unique(trimws(a[nzchar(trimws(a))])))))
print(table(factor(nombres), dnn = "registros por nombre"))
# %% [md]
# ## Coocurrencia de palabras clave
#
# Dos palabras clave **coocurren** si aparecen en el mismo documento.
#
# | Documento | Palabras clave |
# |---|---|
# | 1 | drought, maize |
# | 2 | drought, maize, migration |
# | 3 | drought, migration |
#
# drought y maize coocurren 2 veces. drought y migration, 2 veces. maize y migration, 1 vez.
#
# Con esos conteos se arma una **red**: cada palabra es un **nodo** (punto) y cada coincidencia, un **enlace** (línea). Una **comunidad** es un grupo de nodos más unidos entre sí que con el resto. El método que las busca se llama **Louvain**.
#
# **Qué vamos a hacer.** Con los 478 incluidos provisionales: quitar palabras demasiado generales, usar las que están en 4 documentos o más y conservar los pares que coinciden al menos 2 veces.
#
# **Qué deberías ver.** Un dibujo de la red, con un color por comunidad, y siete listas de palabras. También se guarda `red_palabras.png`. Por ejemplo, una comunidad junta "drought" (sequía), "climate variability" y "water scarcity" (escasez de agua); otra, "milpa", "agroecology" y "food sovereignty".
#
# **Cómo leer el dibujo.** La red completa tiene 241 palabras y no se lee; el dibujo muestra solo las 50 más frecuentes, con el color de su comunidad. El tamaño del punto depende de la frecuencia de la palabra y el grosor de la línea, de cuántas veces coinciden. La posición solo ayuda a ver; las distancias no son una medida exacta.
#
# **Prueba tú:** cambia `>= 4` por `>= 3`. Entran más palabras. ¿Siguen los mismos grupos?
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
# Con todas las palabras el dibujo no se lee. Se dibujan solo las 50 más frecuentes,
# cada una con el color de la comunidad que le tocó en la red completa.
V(G)$comunidad <- membership(com)
top <- names(sort(frec[V(G)$name], decreasing = TRUE))[1:50]
H <- induced_subgraph(G, top)
# Tamaño del punto: frecuencia de la palabra. Grosor de la línea: número de coincidencias.
set.seed(1); pos <- layout_with_fr(H)
dibujar <- function() plot(H, layout = pos, vertex.size = 2 + sqrt(as.numeric(frec[V(H)$name])) * 1.2, vertex.color = V(H)$comunidad, vertex.frame.color = "white", vertex.label.cex = .75, vertex.label.color = "black", vertex.label.family = "sans", vertex.label.dist = 1, edge.color = adjustcolor("grey50", .3), edge.width = E(H)$weight / 3)
# Lo dibuja (más ancho que alto), lo guarda como red_palabras.png y lista hasta 6 palabras principales de cada comunidad.
options(repr.plot.width = 10, repr.plot.height = 7)
par(mar = c(0, 0, 0, 0), bg = "white"); dibujar()
png(file.path(SAL, "red_palabras.png"), 1800, 1300, res = 150); par(mar = c(0, 0, 0, 0), bg = "white"); dibujar(); invisible(dev.off())
for (g in communities(com)) cat("-", paste(head(g[order(-frec[g])], 6), collapse = ", "), "\n")
# %% [md]
# ## La misma red en VOSviewer
#
# **Mapa del curso ya preparado** (calculado con este mismo cuaderno con los 478 incluidos; si cambias algo, tu red será distinta): [abrir la red de palabras](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/palabras.json). No requiere instalar nada.
#
# **Qué vamos a hacer.** Guardar tu red en un archivo que VOSviewer Online puede abrir.
#
# **Cómo abrir tu archivo.** En Colab, abre el panel de archivos (icono de carpeta), descarga el `.json` de la carpeta `salidas_r`, entra a [app.vosviewer.com](https://app.vosviewer.com), usa el botón **Open** y elige tu archivo.
#
# Ahí puedes acercar, buscar un nombre y ver los vecinos de cada punto. Las posiciones y los grupos son los que calculó este cuaderno, no los que calcularía VOSviewer.
# %%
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
set.seed(3); a_vosviewer(G, layout_with_fr(G), V(G)$name, com, frec[V(G)$name], "Registros", "vos_palabras")
# %% [md]
# **Prueba tú:** cambia la semilla en `set.seed(1)`. También puedes sustituir `cluster_louvain(G)` por `cluster_leiden(G, objective_function = "modularity")`, otro método (Traag et al., 2019). ¿Qué grupos sobreviven? Un grupo que desaparece con un cambio pequeño es poco confiable.
#
# ## Obras más citadas por los incluidos
#
# La **co-citación** ocurre cuando dos obras aparecen juntas en una misma lista de referencias. Ejemplo: un artículo sobre café cita las obras X e Y; entonces X e Y están co-citadas.
#
# Esta celda **todavía no arma esa red**. Solo cuenta las obras más citadas por los registros incluidos. La red de co-citación está en el cuaderno 5.
#
# **Qué deberías ver.** Una tabla con 10 enlaces de OpenAlex y las veces que se cita cada obra (la primera, 34). Abre algunos enlaces para saber qué son.
# %%
# Aquí se cuentan las obras más citadas por los registros incluidos: las 10 primeras, con su enlace.
# (Co-citación es cuando dos obras aparecen juntas en una lista de referencias; esa red se hace en el cuaderno 5.)
refs <- unlist(strsplit(inc$referencias, ";")); top <- head(sort(table(refs), decreasing = TRUE), 10)
print(data.frame(enlace = paste0("https://openalex.org/", names(top)), veces = as.integer(top)))
# %% [md]
# ## Tu entregable
#
# Escribe tres cifras descriptivas, cada una con su advertencia, y un nombre para cada comunidad.
#
# Ejemplo de cifra con advertencia: "853 registros sin cribar; incluyen documentos que no responden la pregunta".
#
# **Qué deberías ver.** Las 4 palabras principales de cada comunidad. Antes de poner nombre, piensa en qué documentos las usan.
# %%
# Muestra las 4 palabras principales de cada comunidad para que le pongas nombre.
for (g in communities(com)) cat("(ponle nombre) ->", paste(head(g[order(-frec[g])], 4), collapse = ", "), "\n")
# %% [md]
# ## En resumen
#
# 1. Describir (contar) va antes de relacionar (redes).
# 2. Citas y número de publicaciones no miden calidad ni importancia en el terreno.
# 3. Las comunidades dependen de tus umbrales y del método. Nombrarlas es interpretar.
# 4. Di siempre sobre qué conjunto calculaste: los 853 sin cribar o los 478 provisionales.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `could not find function "graph_from_data_frame"` | Ejecuta la primera celda, que carga `igraph`. |
# | `object 'inc' not found` | Ejecuta desde arriba. |
# | `figure margins too large` | Agranda la ventana de gráficas o, en tu computadora, reinicia R. |
# | La red queda vacía o hay error al subir los umbrales | Pediste demasiado. Regresa a 4 y 2. |
#
# **Sigue:** cuaderno 7, mapa de evidencia. Los cuadernos 5 y 6 son para después del taller.
