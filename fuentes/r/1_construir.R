# %% [md]
# # 1. Construir el corpus
# **Pregunta:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura y los sistemas alimentarios en México?
# PCC: **población** agricultura y sistemas alimentarios; **concepto** adaptación; **contexto** México.
# En Colab (entorno R) no hay que subir archivos: los datos se bajan solos desde GitHub.
# 
# **Presentación:** bloque 1, láminas 18–37. Ejercicio: lámina 37 (15 min).
# %%
# Los datos del curso se bajan solos desde GitHub (sirve en Colab y en tu computadora)
# Si no existe la carpeta "datos", se crea y se bajan los archivos CSV (tablas de texto) del curso.
# No tienes que cambiar nada aquí.
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("bitacora_busqueda.csv", "corpus_crudo.csv", "corpus_limpio.csv", "etiquetas_modelo_demo.csv", "muestra_cribado.csv", "muestra_ids.csv", "para_asreview.csv", "ranking_demo.csv", "referencias_cocitadas.csv"))
    if (!file.exists(file.path("datos", archivo)))   # solo baja lo que falta
      download.file(paste0(BASE, archivo), file.path("datos", archivo), mode = "wb", quiet = TRUE)
}
# DATOS guarda dónde quedaron los archivos. leer() es un atajo para abrir una tabla de esa carpeta.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
leer <- function(f) read.csv(file.path(DATOS, f), encoding = "UTF-8", check.names = FALSE)
# %% [md]
# ## Anatomía de la cadena
# `OR` dentro de cada concepto (sensibilidad), `AND` entre conceptos (precisión).
# %%
# BUSQUEDA es la cadena de búsqueda. Puedes cambiar sus términos.
# Solo se usa si EN_VIVO es TRUE: entonces pregunta a OpenAlex (base abierta de literatura científica)
# cuántos documentos encuentra. No cambia el corpus guardado que usas abajo.
BUSQUEDA <- '("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico'
EN_VIVO <- FALSE   # TRUE si tienes tu clave gratuita en la variable OPENALEX_API_KEY
if (EN_VIVO) {
  if (!requireNamespace("openalexR", quietly = TRUE)) install.packages("openalexR")
  options(openalexR.apikey = Sys.getenv("OPENALEX_API_KEY"))
  print(openalexR::oa_fetch(entity = "works", title_and_abstract.search = BUSQUEDA, count_only = TRUE))
}
# %% [md]
# ## El corpus congelado
# %%
# El corpus es el conjunto de documentos que se analiza. La bitácora anota dónde y cuándo se buscó.
# Verás una tabla con esas búsquedas y el total de registros (un registro = una ficha de documento).
bitacora <- leer("bitacora_busqueda.csv"); crudo <- leer("corpus_crudo.csv")
print(bitacora[, c("base", "idioma", "registros", "fecha")])
cat(nrow(crudo), "registros\n")
# %%
# Exploración rápida: tipos de documento más comunes, idiomas, cuántos no tienen resumen
# y una gráfica de barras de registros por año desde 2000 (puedes cambiar ese año).
print(head(sort(table(crudo$tipo), decreasing = TRUE), 8))
print(sort(table(crudo$idioma), decreasing = TRUE))
cat("Sin resumen:", sum(crudo$resumen == ""), "\n")
barplot(table(crudo$anio[crudo$anio >= 2000]), las = 2, main = "Registros por año (2026 incompleto)", ylab = "registros")
# %% [md]
# ## Prueba de sensibilidad
# Escribe palabras del título de estudios que **ya sabes** que son relevantes.
# %%
# Cuenta cuántos títulos contienen cada palabra, sin distinguir mayúsculas.
# Cambia "maize" y "coffee" por palabras de tus estudios conocidos. Un 0 indica que no aparece en ningún título.
for (c in c("maize", "coffee")) cat(c, "->", sum(grepl(c, crudo$titulo, ignore.case = TRUE)), "\n")
# %% [md]
# ## Entregable (lámina 37)
# - Bloques de la cadena:
# - Tres estudios o términos centinela y si aparecen:
# - Un sinónimo que falta (pruébalo abajo):
# %%
# Cambia "drought" por el sinónimo que quieras probar. Solo revisa títulos, no resúmenes.
SINONIMO <- "drought"
cat(sum(grepl(SINONIMO, crudo$titulo, ignore.case = TRUE)), "títulos contienen", SINONIMO, "\n")
