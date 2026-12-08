# %% [md]
# # 1c. ¿Qué está dejando fuera nuestra búsqueda?
#
# **Pregunta del curso:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México?
#
# **El problema.** La cadena del taller no recupera un estudio sobre caficultores del Soconusco, Chiapas, que sí es del tema. El estudio dice *adaptive capacity* (capacidad adaptativa), pero no *adaptation*.
#
# **Qué vas a hacer.** Comparar la cadena del taller (**vuelta 1**) con una cadena con más sinónimos (**vuelta 2**), leer una muestra de lo que la vuelta 2 agrega y estimar cuánto de eso sirve.
#
# **Qué necesitas:** Colab con internet. No hay que instalar paquetes ni subir archivos.
#
# **En Colab:** comprueba que el entorno sea R (*Entorno de ejecución → Cambiar tipo de entorno de ejecución*) y ejecuta celda por celda con **Shift+Enter**.
#
# **Ojo:** esta práctica **no cambia** el corpus de los demás cuadernos. Los registros nuevos se descargaron de OpenAlex el 7 de diciembre de 2026; el corpus del taller, el 2 de diciembre.
# %% [md]
# ## 0. Bajar los datos
#
# Se bajan dos tablas desde GitHub. No imprime nada si todo sale bien.
# %%
# Si no existe la carpeta "../datos" (por ejemplo, en Colab), se bajan los dos archivos a "datos".
if (!dir.exists("../datos")) {
  BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
  dir.create("datos", showWarnings = FALSE)
  for (archivo in c("bitacora_cadena_ampliada.csv", "nuevos_cadena_ampliada.csv"))
    if (!file.exists(file.path("datos", archivo)))   # solo baja lo que falta
      download.file(paste0(BASE, archivo), file.path("datos", archivo), mode = "wb", quiet = TRUE)
}
DATOS <- if (file.exists("datos/nuevos_cadena_ampliada.csv")) "datos" else "../datos"
# %% [md]
# ## 1. Las dos cadenas
#
# La **bitácora** guarda qué se buscó, cuándo y cuántos registros salieron. Fíjate en las palabras que se agregaron en la vuelta 2: `resilience`, `coping`, `smallholders` y `maize`.
# %%
# read.csv abre una tabla; el ciclo "for" imprime cada vuelta en líneas separadas para leerla mejor.
bitacora <- read.csv(file.path(DATOS, "bitacora_cadena_ampliada.csv"), encoding = "UTF-8")
for (i in seq_len(nrow(bitacora))) {
  cat("VUELTA", bitacora$vuelta[i], "·", bitacora$registros[i], "registros ·", bitacora$fecha[i], "\n")
  # sub() quita el prefijo técnico del filtro de OpenAlex y deja solo la cadena.
  cat(sub("title_and_abstract.search:", "", bitacora$filtro[i]), "\n\n")
}
# %% [md]
# ## 2. Los registros nuevos
#
# La vuelta 2 trae 176 registros más que la vuelta 1. Aquí hay **175**: se quitó uno que el corpus ya tenía por la búsqueda en español.
# %%
# Cada fila es un documento que la cadena del taller no encontró.
nuevos <- read.csv(file.path(DATOS, "nuevos_cadena_ampliada.csv"), encoding = "UTF-8")
nuevos$texto <- tolower(paste(nuevos$titulo, nuevos$resumen))   # título y resumen juntos, en minúsculas
cat("Registros nuevos:", nrow(nuevos), "\n\n")
cat("El estudio del Soconusco:\n")
print(nuevos[grepl("soconusco", tolower(nuevos$titulo)), c("anio", "titulo", "doi")], row.names = FALSE)
# %% [md]
# ## 3. ¿Qué palabra nueva trae qué?
#
# Contamos en cuántos de los 175 aparece cada palabra. Un documento puede tener varias, así que las cifras no suman 175.
#
# Es un conteo **aproximado**: OpenAlex también encuentra variantes de las palabras y aquí buscamos el texto tal cual.
#
# La última fila cuenta cuántos mencionan *New Mexico* (Nuevo México, Estados Unidos): coinciden con la palabra `Mexico` aunque no sean de nuestro país.
# %%
# grepl() responde TRUE o FALSE: ¿aparece el patrón en el texto? sum() cuenta los TRUE.
patrones <- c("resilience / resilient" = "resilien", "coping" = "\\bcoping\\b",
              "smallholder(s)" = "smallholder", "maize" = "\\bmaize\\b", "New Mexico (ruido posible)" = "new mexico")
# Los patrones son expresiones regulares: \\b marca el borde de una palabra, así "coping" no
# encuentra "escoping". sapply() aplica la cuenta a cada patrón y devuelve un número por patrón.
data.frame(palabra = names(patrones),
           registros = sapply(patrones, function(p) sum(grepl(p, nuevos$texto))), row.names = NULL)
# %% [md]
# ## 4. Leer una muestra al azar
#
# Leer los 175 tomaría mucho. Se sacan **20 al azar**. `set.seed` hace que a todo el grupo le toquen los mismos, para comparar decisiones.
#
# **Incluir** si cumple las tres:
#
# 1. trata de agricultura, pesca o sistemas alimentarios;
# 2. trata de adaptación al cambio o a la variabilidad climática;
# 3. tiene datos o análisis sobre México.
#
# Para cada uno anota: **`s`** (sí), **`n`** (no) o **`d`** (duda). Lee sin ver las respuestas de tu compañera o compañero.
# %%
# sample() elige 20 filas al azar. Se muestra el título y el inicio del resumen.
set.seed(2026)   # fija el azar: todos ven los mismos 20 registros
muestra <- nuevos[sample(nrow(nuevos), 20), ]
for (i in seq_len(nrow(muestra))) {
  cat("-----", i, "-----\n")
  cat(strwrap(muestra$titulo[i], 90), sep = "\n")   # strwrap() corta el texto en líneas de 90 caracteres
  cat("\n")
  res <- muestra$resumen[i]
  if (is.na(res) || res == "") res <- "(sin resumen: decide con el título)"
  if (nchar(res) > 700) res <- paste0(substr(res, 1, 700), " […]")
  cat(strwrap(res, 90), sep = "\n")
  cat("Enlace:", muestra$doi[i], "\n\n")
}
# %% [md]
# ## 5. Anota tus decisiones
#
# Cambia cada `""` por `"s"`, `"n"` o `"d"`, **en el mismo orden** de la lista. Después ejecuta la celda.
# %%
# Hay 20 espacios: el primero es el documento 1, y así sucesivamente.
respuestas <- c("", "", "", "", "",    # 1 a 5
                "", "", "", "", "",    # 6 a 10
                "", "", "", "", "",    # 11 a 15
                "", "", "", "", "")    # 16 a 20
# trimws() quita espacios sobrantes y tolower() pasa a minúsculas: " S " cuenta como "s".
# %in% pregunta si cada respuesta está en la lista; which() da los números de las que no.
respuestas <- tolower(trimws(respuestas))
faltan <- which(!respuestas %in% c("s", "n", "d"))
if (length(faltan)) cat("Faltan o están mal escritos los números:", faltan, "\n") else print(table(respuestas))
# %% [md]
# ## 6. Estimar cuánto se estaba perdiendo
#
# Si en la muestra una parte sirve, algo parecido pasa en los 175. Con solo 20 la estimación es **muy aproximada**, y por eso se da un **intervalo**: un rango de valores compatibles con lo que viste.
#
# Se calcula dos veces: contando solo los `s`, y contando `s` y `d` (en el cribado de título y resumen, ante la duda se incluye).
# %%
# estimar() pasa de la muestra a los nuevos: si 6 de 20 sirven (30 %), serían unos 30 % de todos.
# binom.test() calcula el intervalo de confianza de 95 % para esa proporción: con 20 registros
# el rango es amplio. floor() y ceiling() redondean hacia abajo y hacia arriba.
estimar <- function(cuantos, etiqueta) {
  ic <- binom.test(cuantos, 20)$conf.int
  total <- nrow(nuevos)
  cat(etiqueta, ":", cuantos, "de 20 en la muestra\n")
  cat("  En los", total, "nuevos serían unos", round(total * cuantos / 20),
      "(entre", floor(total * ic[1]), "y", ceiling(total * ic[2]), ")\n")
}
if (length(faltan)) {
  cat("Primero completa las 20 respuestas del paso 5.\n")
} else {
  estimar(sum(respuestas == "s"), "Solo los 's'")
  estimar(sum(respuestas %in% c("s", "d")), "Los 's' y las dudas")
  # Se guardan tus decisiones para compararlas con las de otra persona.
  muestra$decision <- respuestas
  write.csv(muestra[, c("id", "titulo", "doi", "decision")], "mi_muestra_cadena.csv",
            row.names = FALSE, fileEncoding = "UTF-8")
}
# %% [md]
# ## 7. Para discutir
#
# 1. ¿En cuáles no coincidiste con tu compañera o compañero? ¿Qué criterio había que precisar?
# 2. ¿Vale la pena la cadena ampliada? Piensa en cuánto se gana y cuánto hay que leer de más.
# 3. ¿Qué otra palabra agregarías? ¿*milpa*, *coffee*, *adaptive capacity*, *drought*?
# 4. Si no pudieras cambiar la búsqueda, ¿cómo lo escribirías como limitación?
#
# **Lo que esta práctica no responde:** no dice cuánto sigue sin encontrarse. La vuelta 2 también puede dejar estudios fuera. Para eso sirven los centinelas elegidos antes de buscar, el seguimiento de citas y una segunda base de datos.
