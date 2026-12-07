# %% [md]
# # 2. Depurar y documentar
# Nada se borra en silencio: cada exclusión queda con su motivo.
# 
# **Presentación:** bloque 2, láminas 38–48. Ejercicio: lámina 48 (18 min).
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
# DATOS es la carpeta de entrada y SAL ("salidas_r") la carpeta donde se guardan los resultados.
# Se abre el corpus crudo. La columna "motivo" queda vacía; ahí se anotará por qué se excluye un registro.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
d <- read.csv(file.path(DATOS, "corpus_crudo.csv"), encoding = "UTF-8")
d$motivo <- ""
# norm() normaliza un título: minúsculas, sin acentos ni signos. Así se comparan mejor.
norm <- function(t) { t <- iconv(chartr("áéíóúüñàèìòùâêîôûãõçäëïö", "aeiouunaeiouaeiouaocaeio", tolower(t)), "UTF-8", "ASCII", sub = ""); trimws(gsub("[^a-z0-9]+", " ", t)) }
d$t <- norm(d$titulo)
# Se conserva primero el registro más completo
d <- d[order(-(2 * (d$resumen != "") + (d$doi != "")), -d$citas, d$id), ]
# marcar() anota el motivo solo si el registro cumple la condición y aún no tenía otro motivo.
marcar <- function(cond, motivo) d$motivo[cond & d$motivo == ""] <<- motivo
# Duplicados exactos: mismo identificador, mismo DOI (código único y permanente de una publicación)
# o mismo título normalizado (solo títulos de más de 20 caracteres).
marcar(duplicated(d$id), "duplicado: mismo ID")
marcar(d$doi != "" & duplicated(d$doi), "duplicado: mismo DOI")
dup <- rep(FALSE, nrow(d)); v <- d$motivo == ""; dup[v] <- duplicated(d$t[v])
marcar(dup & nchar(d$t) > 20, "duplicado: mismo título")
# %% [md]
# ## Tipos no elegibles
# Se retiran antes de comparar títulos parecidos: una evaluación editorial o una respuesta de autoría no es un duplicado.
# %%
# Puedes agregar o quitar tipos de esta lista según tus criterios de elegibilidad.
marcar(d$tipo %in% c("peer-review", "book-review", "dataset", "study-registration"), "tipo de documento no elegible")
# %% [md]
# ## Duplicados difusos: la máquina propone, tú decides
# %%
# Duplicados difusos: títulos muy parecidos pero no idénticos. adist() cuenta cuántas letras hay que
# cambiar para pasar de un título a otro; con eso se calcula una similitud de 0 a 1.
# Se proponen pares con similitud mayor que 0.8 y a lo más un año de diferencia. Puedes cambiar ambos valores.
# Verás una tabla de pares. Todavía no se excluye nada.
v <- d[d$motivo == "" & nchar(d$t) > 20, ]
D <- adist(v$t)
S <- 1 - D / outer(nchar(v$t), nchar(v$t), pmax)
i <- which(S > 0.8 & upper.tri(S) & abs(outer(v$anio, v$anio, "-")) <= 1, arr.ind = TRUE)
pares <- data.frame(conserva = v$id[i[, 1]], posible_duplicado = v$id[i[, 2]], similitud = round(S[i], 3),
                    titulo_1 = substr(v$t[i[, 1]], 1, 60), titulo_2 = substr(v$t[i[, 2]], 1, 60))
print(pares)
# %%
# Escribe aquí SOLO los pares que confirmes después de leer la tabla.
# El par ya anotado se revisó al preparar el curso por título, año y repositorio: compruébalo.
CONFIRMADOS <- c("W7203592623")
print(pares[!pares$posible_duplicado %in% CONFIRMADOS, ])   # propuestos que aún no has confirmado
marcar(d$id %in% CONFIRMADOS, "duplicado: título casi igual")
# OJO: aquí cae un artículo con título en ucraniano porque norm() borra los alfabetos no latinos.
# Es un fallo del método. Se deja marcado para que lo veas: en tu revisión, recupéralo o exclúyelo con un motivo real.
marcar(d$t == "", "título vacío tras normalizar")
# %%
# Separa lo que sigue a cribado (revisión para decidir qué estudios se incluyen) de lo excluido.
# Verás el conteo por motivo. Se guardan corpus_limpio.csv y excluidos.csv en "salidas_r".
# Los cuadernos siguientes leen la copia de corpus_limpio.csv de "datos", no la que acabas de crear.
limpio <- d[d$motivo == "", setdiff(names(d), c("t", "motivo"))]; excluidos <- d[d$motivo != "", ]
cat("identificados:", nrow(d), "\n"); print(table(excluidos$motivo))
cat("a cribado:", nrow(limpio), "| sin resumen:", sum(limpio$resumen == ""), "\n")
write.csv(limpio, file.path(SAL, "corpus_limpio.csv"), row.names = FALSE)
write.csv(excluidos[, c("id", "titulo", "motivo")], file.path(SAL, "excluidos.csv"), row.names = FALSE)
# Control: si las cuentas no suman el total, el código se detiene con un error.
stopifnot(nrow(limpio) + nrow(excluidos) == nrow(d))
# %% [md]
# ## Entregable (láminas 43 y 48): tu diagrama de flujo
# Copia estos números en tu cuaderno de trabajo.
# %%
# Resumen de los tres números para el diagrama de flujo.
cat("Identificados:", nrow(d), "\nExcluidos antes del cribado:", nrow(excluidos), "\nA cribado:", nrow(limpio), "\n")
