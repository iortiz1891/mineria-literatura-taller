# %% [md]
# # 2. Depurar y documentar
#
# **Para qué sirve.** Los resultados de una búsqueda llegan "sucios": hay documentos repetidos y cosas que no son estudios. Antes de leerlos hay que limpiarlos, y dejar por escrito qué se quitó.
#
# **La regla de este cuaderno:** nada se borra en silencio. Cada exclusión queda con su motivo.
#
# **Dónde estamos en la revisión**
#
# 1. Buscar → **2. Depurar (este cuaderno)** → 3. Cribar → 4 a 6. Describir y relacionar → 7. Mapa de evidencia
#
# **Qué corpus se usa.** La **búsqueda ampliada**, con las cadenas ampliadas en inglés y español: 797 registros (`corpus_mejorado_crudo.csv`). Los cuadernos 1, 1b y 1c usan la primera búsqueda (424).
#
# **Qué necesitas:** Colab con entorno R. No hay que subir archivos.
#
# **Qué tendrás al final:** una lista limpia de registros, una lista de excluidos con motivo y los números para tu **diagrama de flujo** (el esquema que muestra cuántos documentos entran y salen en cada paso).
#
# **Cómo ejecutar:** botón de play o **Shift+Enter**, celda por celda y en orden.
# %% [md]
# ## Preparar los datos y marcar duplicados exactos
#
# Un **duplicado** es el mismo documento registrado más de una vez. Si no se quita, lo leerás dos veces y lo contarás dos veces.
#
# Hay tres pistas para reconocerlo:
#
# - el mismo **ID** (el identificador del registro en OpenAlex);
# - el mismo **DOI** (un código único y permanente de una publicación);
# - el mismo **título normalizado**.
#
# **Normalizar** es escribir los títulos de la misma forma para poder compararlos. Por ejemplo:
#
# | Título original | Normalizado |
# |---|---|
# | Maíz y sequía en México. | maiz y sequia en mexico |
# | MAIZ Y SEQUIA EN MEXICO | maiz y sequia en mexico |
#
# Ahora se ven iguales.
#
# **Qué vamos a hacer.** Abrir el corpus, crear una columna `motivo` vacía, ordenar para conservar primero el registro más completo y marcar duplicados.
#
# **Qué deberías ver.** Nada todavía. Las marcas quedan guardadas en la tabla.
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
# DATOS es la carpeta de entrada y SAL ("salidas_r") la carpeta donde se guardan los resultados.
# Se abre el corpus crudo. La columna "motivo" queda vacía; ahí se anotará por qué se excluye un registro.
DATOS <- if (dir.exists("datos")) "datos" else "../datos"
SAL <- "salidas_r"; dir.create(SAL, showWarnings = FALSE)
d <- read.csv(file.path(DATOS, "corpus_mejorado_crudo.csv"), encoding = "UTF-8")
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
#
# Los **criterios de elegibilidad** dicen qué entra y qué no en tu revisión. Aquí se marcan tipos de documento que no son estudios que queramos revisar: evaluaciones por pares (`peer-review`), reseñas de libros, conjuntos de datos y registros de estudios.
#
# Se hace antes de comparar títulos parecidos: una evaluación editorial o una respuesta de autoría no es un duplicado del artículo.
#
# **Qué deberías ver.** Nada. El conteo aparece más abajo.
#
# **Piensa:** ¿excluirías las tesis? ¿Qué podrías perder si lo haces?
# %%
# Puedes agregar o quitar tipos de esta lista según tus criterios de elegibilidad.
marcar(d$tipo %in% c("peer-review", "book-review", "dataset", "study-registration"), "tipo de documento no elegible")
# %% [md]
# ## Duplicados difusos: la máquina propone, tú decides
#
# A veces dos registros del mismo trabajo tienen títulos **casi** iguales. A eso le llamamos **duplicado difuso**.
#
# La computadora cuenta cuántos caracteres hay que cambiar, agregar o quitar para convertir un título en otro. Ejemplo: de "maiz" a "maices" hay que cambiar la z y agregar dos letras. Mientras menos cambios, más parecidos. Con eso calcula una **similitud** entre 0 y 1.
#
# **Qué vamos a hacer.** Proponer pares con similitud mayor que 0.8 y a lo más un año de diferencia.
#
# **Qué deberías ver.** Dos pares. Puede tardar unos segundos. La tabla muestra solo los primeros 60 caracteres.
#
# - `W4212916421` y `W4213360171`, similitud 0.977: los títulos terminan en "Part 2" y "Part 1". **No** son duplicados, son dos partes distintas.
# - `W7198851433` y `W7203592623`, similitud 0.867: empiezan con "impacto del cambio climatico sobre cultivos relevantes". Este sí se confirma como duplicado.
#
# El par más parecido es el que **no** se debe quitar. Por eso una persona confirma cada par.
#
# **Prueba tú:** baja `0.8` a `0.7` y mira si aparecen más pares. Léelos con cuidado: parecido no es lo mismo que duplicado. Regresa a `0.8` antes de seguir.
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
# %% [md]
# ## Confirmar a mano
#
# **Qué vamos a hacer.** Anotar en `CONFIRMADOS` solo los pares que tú consideres el mismo documento.
#
# **Por qué.** Dos informes pueden tener títulos casi iguales y ser distintos, por ejemplo dos años de la misma serie. Esa decisión es de una persona.
#
# El par anotado se revisó al preparar el curso por título, año y repositorio. Compruébalo: puedes abrir `https://openalex.org/` seguido del ID.
#
# **Qué deberías ver.** Queda un solo par sin confirmar: el de "Part 2" y "Part 1". Se queda sin confirmar a propósito, porque son documentos distintos.
#
# **Un fallo a la vista.** La misma celda marca "título vacío tras normalizar". Ahí cae un artículo con título en ucraniano, porque la función de normalizar borra los alfabetos que no son latinos. Se deja marcado para que lo veas. En tu revisión, recupéralo o exclúyelo con un motivo real.
# %%
# Escribe aquí SOLO los pares que confirmes después de leer la tabla.
# El par ya anotado se revisó al preparar el curso por título, año y repositorio: compruébalo.
CONFIRMADOS <- c("W7203592623")
print(pares[!pares$posible_duplicado %in% CONFIRMADOS, ])   # propuestos que aún no has confirmado
marcar(d$id %in% CONFIRMADOS, "duplicado: título casi igual")
# OJO: aquí cae un artículo con título en ucraniano porque norm() borra los alfabetos no latinos.
# Es un fallo del método. Se deja marcado para que lo veas: en tu revisión, recupéralo o exclúyelo con un motivo real.
marcar(d$t == "", "título vacío tras normalizar")
# %% [md]
# ## Separar y guardar
#
# **Qué vamos a hacer.** Dividir la tabla en dos: lo que pasa a **cribado** (decidir qué estudios se incluyen) y lo excluido. Luego contar y guardar.
#
# **Qué deberías ver.**
#
# | Motivo | Registros |
# |---|---|
# | duplicado: mismo ID | 10 |
# | duplicado: mismo título | 15 |
# | duplicado: título casi igual | 1 |
# | tipo de documento no elegible | 16 |
# | título vacío tras normalizar | 1 |
#
# De 797 identificados quedan 754 a cribado, 103 de ellos sin resumen. Ningún registro aparece como "mismo DOI". Cada registro recibe un solo motivo: el primero que cumple.
#
# Los archivos `corpus_limpio.csv` y `excluidos.csv` se guardan en la carpeta `salidas_r`. Los cuadernos siguientes leen la copia de `corpus_limpio.csv` que viene en `datos`, **no** la que acabas de crear. Si cambias algo aquí, no se reflejará allá.
#
# La última línea comprueba que limpios más excluidos sumen el total. Si no suman, la celda se detiene.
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
# ## Tu entregable: el diagrama de flujo
#
# Copia estos tres números en tu cuaderno de trabajo.
#
# **Qué deberías ver.** Identificados 797, excluidos antes del cribado 43, a cribado 754.
#
# **Piensa:** alguien lee tu revisión y pregunta por un estudio que no aparece. ¿En qué archivo lo buscarías?
# %%
# Resumen de los tres números para el diagrama de flujo.
cat("Identificados:", nrow(d), "\nExcluidos antes del cribado:", nrow(excluidos), "\nA cribado:", nrow(limpio), "\n")
# %% [md]
# ## En resumen
#
# 1. Depurar es quitar repetidos y documentos no elegibles, dejando el motivo de cada uno.
# 2. Las reglas exactas se automatizan; los casos parecidos los decide una persona.
# 3. Todo método de limpieza falla en algo. Revisa lo excluido.
# 4. Los números de este paso van en el diagrama de flujo.
#
# **Errores comunes y cómo arreglarlos**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `object 'd' not found` o `could not find function "marcar"` | Ejecuta desde la primera celda. |
# | Cambiaste un umbral y los números ya no coinciden | Es esperable. Para volver a empezar, restaura el valor y ejecuta **todo** desde arriba: las marcas anteriores no se borran solas. |
# | Agregaste un ID a `CONFIRMADOS` y hay error | Cada ID va entre comillas y separado por comas: `c("W1", "W2")`. |
# | `stopifnot` detiene la celda | Las cuentas no suman. Ejecuta todo desde arriba. |
#
# **Sigue:** cuaderno 3, cribado.
