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
# ## 1. Las dos cadenas
#
# La **bitácora** guarda qué se buscó, cuándo y cuántos registros salieron. Fíjate en las palabras que se agregaron en la vuelta 2: `resilience`, `coping`, `smallholders` y `maize`. Son sinónimos y términos más específicos de los conceptos que ya estaban en la cadena.
# %%
bitacora <- leer("bitacora_cadena_ampliada.csv")   # leer() se preparó al inicio del cuaderno
bitacora |> select(vuelta, registros, fecha)
# str_remove() quita el prefijo técnico del filtro de OpenAlex; writeLines() muestra cada cadena en su línea.
writeLines(str_remove(bitacora$filtro, "title_and_abstract.search:"))
# %% [md]
# ## 2. Los registros nuevos
#
# La vuelta 2 trae 176 registros más que la vuelta 1. Aquí hay **175**: se quitó uno que el corpus ya tenía por la búsqueda en español.
# %%
# Cada fila es un documento que la cadena del taller no encontró.
# mutate() agrega una columna: título y resumen juntos, en minúsculas (str_to_lower).
nuevos <- leer("nuevos_cadena_ampliada.csv") |> mutate(texto = str_to_lower(paste(titulo, resumen)))
cat("Registros nuevos:", nrow(nuevos), "\n\n")
cat("El estudio del Soconusco:\n")
nuevos |> filter(str_detect(texto, "soconusco")) |> select(anio, titulo, doi)
# %% [md]
# ## 3. ¿Qué palabra nueva trae qué?
#
# Contamos en cuántos de los 175 aparece cada palabra. Un documento puede tener varias, así que las cifras no suman 175.
#
# Es un conteo **aproximado**: OpenAlex también encuentra variantes de las palabras y aquí buscamos el texto tal cual.
#
# La última fila cuenta cuántos mencionan *New Mexico* (Nuevo México, Estados Unidos): coinciden con la palabra `Mexico` aunque no sean de nuestro país.
# %%
# str_detect() responde TRUE o FALSE: ¿aparece el patrón en el texto? sum() cuenta los TRUE.
patrones <- c("resilience / resilient" = "resilien", "coping" = "\\bcoping\\b",
              "smallholder(s)" = "smallholder", "maize" = "\\bmaize\\b", "New Mexico (ruido posible)" = "new mexico")
# Los patrones son expresiones regulares: \\b marca el borde de una palabra, así "coping" no
# encuentra "escoping". sapply() aplica la cuenta a cada patrón y devuelve un número por patrón.
sapply(patrones, function(p) sum(str_detect(nuevos$texto, p)))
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
# slice_sample() elige 20 filas al azar. set.seed() fija el azar: todos ven los mismos 20.
set.seed(2026)
muestra <- nuevos |> slice_sample(n = 20) |>
  # str_trunc() corta el resumen a 700 caracteres; si no hay resumen, se avisa.
  mutate(resumen = if_else(is.na(resumen) | resumen == "", "(sin resumen: decide con el título)", str_trunc(resumen, 700)))
# Se muestra cada documento: número, título, resumen y enlace. str_wrap() corta el texto en líneas de 90 caracteres.
for (i in 1:20) cat("----- ", i, " -----\n", str_wrap(muestra$titulo[i], 90), "\n\n",
                    str_wrap(muestra$resumen[i], 90), "\nEnlace: ", muestra$doi[i], "\n\n", sep = "")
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
# **Cómo se calcula, paso a paso** (ejemplo: 6 de los 20 sirven):
#
# 1. **Proporción en la muestra:** 6 / 20 = 0.30, es decir, 30 %.
# 2. **Estimación para los nuevos:** 175 × 0.30 ≈ **52** registros que servirían.
# 3. **Intervalo de confianza de 95 % para la proporción:** el rango de proporciones con las que es razonable haber visto 6 de 20. Si la proporción real fuera 5 %, casi nunca saldrían 6 de 20; si fuera 30 %, sería lo esperado; si fuera 60 %, sería raro. `binom.test()` busca los límites de ese rango con la **distribución binomial** (la que describe cuántos "sí" salen al sacar 20 al azar). Para 6 de 20 da **de 12 % a 54 %**.
# 4. **Llevar el intervalo a los 175:** 175 × 0.12 ≈ **20** y 175 × 0.54 ≈ **95**. Se lee: con lo que vimos, entre 20 y 95 de los nuevos servirían.
#
# **Por qué es tan ancho:** 20 registros son pocos. Con una muestra más grande, el intervalo se angosta.
#
# Se calcula dos veces: contando solo los `s`, y contando `s` y `d` (en el cribado de título y resumen, ante la duda se incluye).
#
# **Qué deberías ver.** Para cada cálculo, la proporción de tu muestra con su intervalo, y la estimación para los 175 con su rango.
# %%
# estimar() hace los pasos 1 a 4 de arriba con tus respuestas.
estimar <- function(cuantos, etiqueta) {
  total <- nrow(nuevos)                       # 175 registros nuevos
  p  <- cuantos / 20                          # 1. proporción en la muestra
  ic <- binom.test(cuantos, 20)$conf.int      # 3. intervalo de 95 % para la proporción (ic[1] = inferior, ic[2] = superior)
  cat(etiqueta, ":", cuantos, "de 20 =", round(100 * p), "%   intervalo de 95 %:", round(100 * ic[1]), "a", round(100 * ic[2]), "%\n")
  # 2 y 4. Se multiplica por 175; floor() y ceiling() redondean hacia abajo y hacia arriba.
  cat("  En los", total, "nuevos serían unos", round(total * p), "(entre", floor(total * ic[1]), "y", ceiling(total * ic[2]), ")\n\n")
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
