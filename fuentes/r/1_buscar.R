# %% [md]
# # 1. Buscar y construir el corpus
#
# **Qué vas a hacer, en orden** (el mismo de las diapositivas):
#
# 1. Escribir la cadena de búsqueda.
# 2. Pedirla a OpenAlex por API.
# 3. Contar la misma cadena en Scopus.
# 4. Anotar la bitácora.
# 5. Abrir el corpus congelado: 424 registros.
# 6. Mirar de qué está hecho.
# 7. Probar si faltan cosas.
# 8. Ampliar la cadena y ver qué trae de nuevo.
# 9. Leer 20 registros nuevos y estimar cuántos sirven.
# 10. Quedarse con la cadena ampliada: 797 registros, que son la entrada de la práctica 2.
#
# **Cómo usar Colab.** Las celdas de código se ejecutan con el botón de play o con **Shift+Enter**, en orden, de arriba abajo. Las líneas que empiezan con `#` dentro del código son comentarios: notas para ti. Un error real dice `Error` y detiene la celda; los mensajes en rojo o gris no siempre lo son.
#
# El caso es un ejercicio de clase. No es un protocolo de revisión registrado.
# %% [md]
# ## 1. La cadena de búsqueda
#
# Una **cadena de búsqueda** es la frase, con reglas, que se escribe en una base de datos. Se arma por **bloques**, uno por pieza de la pregunta (PCC): población, concepto y contexto.
#
# - `OR` (o) va **dentro** de un bloque: basta con que aparezca uno de los sinónimos. Agranda el resultado.
# - `AND` (y) va **entre** bloques: deben aparecer todos. Lo reduce.
# - Las comillas, como en `"food security"`, piden esas palabras juntas y en ese orden.
#
# La cadena del taller, en inglés:
#
# `("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico`
#
# **Perder y estorbar.** La **sensibilidad** es cuánto de lo relevante encontraste; la **precisión**, cuánto de lo que encontraste es relevante. Si existen 10 estudios relevantes y tu búsqueda trae 50 documentos con 8 de ellos: sensibilidad 8/10 (80 %), precisión 8/50 (16 %). En una revisión se cuida primero la sensibilidad.
#
# **Qué vamos a hacer.** Cargar los paquetes y guardar la cadena en `BUSQUEDA`.
# %%
# Un paquete es un conjunto de funciones extra. Se instala solo si falta.
#   openalexR consulta OpenAlex; dplyr ordena y cuenta tablas; stringr busca en textos;
#   getPass sirve para escribir claves sin que se vean (paso 3).
for (p in c("openalexR", "dplyr", "stringr", "getPass")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
suppressPackageStartupMessages({ library(openalexR); library(dplyr); library(stringr) })
BUSQUEDA <- '("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico'
cat("Cadena:", BUSQUEDA, "\n")
# %% [md]
# ## 2. Pedirla a OpenAlex por API
#
# Una **API** es una ventanilla para programas: la pregunta viaja en una dirección web y la respuesta regresa como datos. Así la búsqueda queda escrita y cualquiera puede repetirla.
#
# La dirección tiene partes:
#
# - `https://api.openalex.org/works?` es **a quién** se le pide;
# - `filter=title_and_abstract.search:` dice **qué buscar** y en qué campos;
# - `select=` elige las **columnas**;
# - `per-page=` y `page=` piden los resultados **en tandas**.
#
# El paquete **openalexR** arma esa dirección por ti. Primero se muestra, luego se cuenta cuántos registros hay hoy y al final se traen 2 páginas de 25 (en una revisión se traen todas).
#
# **Qué deberías ver.** La dirección, un número de varios cientos (el 2 de diciembre de 2026 eran 372) y los primeros títulos. Tu número puede ser otro: la base cambia cada día.
# %%
# Clave opcional: si la guardaste como variable de entorno, openalexR la usa. No la escribas en el cuaderno.
if (nzchar(Sys.getenv("OPENALEX_API_KEY"))) options(openalexR.apikey = Sys.getenv("OPENALEX_API_KEY"))
COLUMNAS <- c("id", "doi", "title", "publication_year", "type", "language")
# oa_query() solo arma la dirección y la muestra; todavía no pide nada.
oa_query(entity = "works", title_and_abstract.search = BUSQUEDA, options = oa_options(select = COLUMNAS, per_page = 25))
# oa_fetch() hace la petición. count_only = TRUE: solo cuenta, no descarga.
conteo <- oa_fetch(entity = "works", title_and_abstract.search = BUSQUEDA, count_only = TRUE, verbose = FALSE)
cat("Registros en OpenAlex hoy:", conteo$count, "\n")
# pages = 1:2: dos páginas de 25. suppressMessages() calla los avisos técnicos del paquete.
hallados <- suppressMessages(oa_fetch(entity = "works", title_and_abstract.search = BUSQUEDA, verbose = FALSE,
                                      options = oa_options(select = COLUMNAS, per_page = 25, pages = 1:2)))
cat(nrow(hallados), "registros traídos\n")
print(data.frame(anio = head(hallados$publication_year, 8), titulo = substr(head(hallados$title, 8), 1, 65)), row.names = FALSE, right = FALSE)
# %% [md]
# ## 3. Contar la misma cadena en Scopus
#
# Ninguna base tiene todo. **Scopus** es de pago y más curada. Aquí se cuenta la **misma cadena**, dentro de `TITLE-ABS-KEY( … )` (título, resumen y palabras clave).
#
# **Tu decisión.** Si tienes clave de la API de Scopus (gratuita en dev.elsevier.com, con el correo de tu institución), cambia `USAR_SCOPUS` a `TRUE`. La clave se escribe en un recuadro oculto y no queda en el cuaderno. Sin clave, sigue: el resto funciona igual.
#
# **Qué deberías ver.** El 7 de diciembre de 2026, esta cadena dio **184 en Scopus**; 68 de ellos no estaban en OpenAlex. Por eso en la práctica 2 se juntan las dos bases.
#
# **No publiques los registros de Scopus:** tienen condiciones de uso. Los conteos sí se pueden reportar.
# %%
USAR_SCOPUS <- FALSE   # TRUE si tienes clave de la API de Scopus
if (USAR_SCOPUS) {
  if (!requireNamespace("rscopus", quietly = TRUE)) install.packages("rscopus")
  # getPass() abre un recuadro para la clave; gsub() le quita espacios y comillas que se cuelan al pegarla.
  clave <- gsub("[[:space:]\"']", "", getPass::getPass("Clave API de Scopus"))
  # max_count = 10: solo cuenta y trae 10 registros de muestra.
  scopus <- rscopus::scopus_search(paste0("TITLE-ABS-KEY(", BUSQUEDA, ")"), api_key = clave,
                                   count = 10, max_count = 10, verbose = FALSE)
  rm(clave)
  cat("Registros en Scopus hoy:", scopus$total_results, "\n")
} else cat("Scopus no se consultó: USAR_SCOPUS está en FALSE.\n")
# %% [md]
# ## 4. Anotar la bitácora
#
# La **bitácora** permite que otra persona repita tu búsqueda. Anota en tu cuaderno de trabajo (o en una hoja de cálculo) una fila por base con:
#
# - **Base:** OpenAlex, Scopus…
# - **Cadena:** exactamente como la escribiste, con comillas y paréntesis.
# - **Campos:** título y resumen (en Scopus, también palabras clave).
# - **Fecha:** las bases cambian cada día; sin fecha, el número no se puede comparar después.
# - **Registros:** cuántos encontró.
#
# **Qué deberías ver.** Los datos de hoy listos para copiar.
# %%
# Sys.Date() da la fecha de hoy. Aquí solo se muestran los datos; tú los anotas.
cat("Base: OpenAlex | Fecha:", format(Sys.Date()), "| Registros:", conteo$count, "\nCadena:", BUSQUEDA, "\n")
if (USAR_SCOPUS) cat("Base: Scopus   | Fecha:", format(Sys.Date()), "| Registros:", scopus$total_results, "\n")
# %% [md]
# ## 5. Abrir el corpus congelado
#
# Desde aquí no se consulta internet: se trabaja con una descarga **congelada**, hecha en una fecha fija. Así todo el grupo ve los mismos números.
#
# El **corpus** es el conjunto de documentos que se analiza. Cada fila es un **registro**: la ficha de un documento (título, año, autores, resumen), no el texto completo.
#
# **Qué vamos a hacer.** Abrir, desde el repositorio del curso, la bitácora de la descarga y el corpus.
#
# **Qué deberías ver.** Dos búsquedas en OpenAlex del 2 de diciembre de 2026: 372 registros con la cadena en inglés y 52 con la cadena en español. En total, **424**. Debajo, cada columna del corpus con sus primeros valores: así se ve un registro por dentro.
# %%
# leer() abre una tabla del curso directo desde GitHub: no hay que bajar ni subir archivos.
# encoding = "UTF-8" conserva acentos y eñes.
BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
leer <- function(f) read.csv(paste0(BASE, f), encoding = "UTF-8", check.names = FALSE)
bitacora <- leer("bitacora_busqueda.csv")
crudo <- leer("corpus_crudo.csv")
# select() elige columnas. El símbolo |> pasa la tabla a la siguiente función: "toma bitacora y elige…".
bitacora |> select(base, idioma, registros, fecha)
cat(nrow(crudo), "registros\n\n")
# glimpse() muestra cada columna con sus primeros valores.
glimpse(crudo)
# %% [md]
# ## 6. Mirar de qué está hecho
#
# Antes de analizar, hay que saber qué llegó. **bibliometrix**, el paquete de referencia para bibliometría, resume el corpus en una tabla: periodo, fuentes, documentos, citas, tipos de documento y autores.
#
# **Qué deberías ver.**
#
# - Periodo 1971 a 2026, 274 fuentes y 424 documentos.
# - Por tipo, la mayoría son artículos (`article`, 266), pero también hay capítulos, tesis (`dissertation`), libros, informes y editoriales.
# - Una gráfica de documentos por año (la de 2026 está incompleta).
# - Idiomas: 349 en inglés y 72 en español; **57 registros sin resumen**.
#
# **No leas dos renglones:** *Keywords Plus (ID)* repite las palabras clave de autor, porque OpenAlex no trae otras, e *International co-authorships %* sale 0 porque el corpus no trae países.
#
# **Paciencia:** en Colab, bibliometrix tarda unos minutos en instalarse la primera vez.
# %%
# bibliometrix se instala solo si falta. Antes se instala poppler, una librería del sistema que
# necesita una de sus dependencias (pdftools); sin ella la instalación falla en Colab.
if (!requireNamespace("bibliometrix", quietly = TRUE)) {
  system("apt-get update -qq && apt-get install -y -qq libpoppler-cpp-dev > /dev/null")
  install.packages("bibliometrix")
}
suppressPackageStartupMessages(library(bibliometrix))
# bibliometrix usa nombres de columna cortos y fijos (AU = autores, TI = título, PY = año, SO = fuente,
# DT = tipo, DE = palabras clave, TC = citas, CR = referencias). transmute() crea la tabla con esos nombres.
M <- crudo |> transmute(AU = str_replace_all(autores, "; ", ";"), TI = titulo, PY = anio,
                        SO = na_if(fuente, ""), DT = tipo, DE = palabras_clave, ID = palabras_clave,
                        AB = resumen, TC = citas, CR = referencias, DI = doi, DB = "OPENALEX", SR = id)
# biblioAnalysis() calcula los indicadores; summary() los ordena en tablas (k = 8: los 8 primeros de cada lista).
resultados <- biblioAnalysis(M)
resumen <- summary(resultados, k = 8, pause = FALSE, verbose = FALSE)
resumen$MainInformationDF
barplot(table(resultados$Years), las = 2, main = "Documentos por año (2026 incompleto)", ylab = "documentos")
# Lo que la tabla no dice: idiomas y registros sin resumen. count() cuenta registros por valor.
crudo |> count(idioma, sort = TRUE)
cat("Sin resumen:", sum(crudo$resumen == ""), "\n")
# %% [md]
# ## 7. ¿Falta algo?
#
# Una cadena se **itera**: proponer términos, buscar, probar con estudios que ya conoces y revisar lo que faltó. Si un estudio que sabes relevante no aparece, la cadena tiene un hueco.
#
# **Qué vamos a hacer.** Una versión sencilla: contar en cuántos **títulos** aparecen ciertas palabras, y buscar un estudio concreto que conocemos: el de los **caficultores del Soconusco**, Chiapas (2014).
#
# **Qué deberías ver.** `maize 22`, `coffee 18` y `drought 12`. Y el Soconusco: **0**. Es del tema, pero la cadena no lo recupera: dice *adaptive capacity* (capacidad adaptativa), no *adaptation*.
#
# **Prueba tú:** cambia las palabras entre comillas por otras, como `"bean"` o `"livestock"`. Que una palabra aparezca no significa que haya que agregarla: lee algunos títulos y decide.
# %%
# en_titulos() cuenta cuántos títulos contienen una palabra, sin distinguir mayúsculas.
# str_detect() responde TRUE o FALSE para cada título; sum() cuenta los TRUE.
en_titulos <- function(palabra) sum(str_detect(crudo$titulo, regex(palabra, ignore_case = TRUE)))
sapply(c("maize", "coffee", "drought"), en_titulos)
cat("¿Está el estudio del Soconusco?", en_titulos("Soconusco"), "\n")
# %% [md]
# ## 8. Ampliar la cadena y ver qué trae de nuevo
#
# Se probó una segunda vuelta con más sinónimos: `resilience`, `coping`, `smallholders` y `maize`.
#
# - **Vuelta 1** (la del taller): 372 registros en inglés.
# - **Vuelta 2** (ampliada): 548. Trae **176 más**; aquí hay 175, porque uno ya estaba por la búsqueda en español.
#
# **Qué deberías ver.** Las dos cadenas, el estudio del Soconusco entre los nuevos (entra porque su resumen dice *resilience*) y cuántos nuevos trae cada palabra. Un documento puede tener varias, así que las cifras no suman 175. La última fila cuenta ruido: *New Mexico* (Estados Unidos) coincide con `Mexico`.
# %%
vueltas <- leer("bitacora_cadena_ampliada.csv")
vueltas |> select(vuelta, registros, fecha)
# str_remove() quita el prefijo técnico del filtro de OpenAlex; writeLines() muestra cada cadena en su línea.
writeLines(str_remove(vueltas$filtro, "title_and_abstract.search:"))
# Cada fila de nuevos es un documento que la cadena del taller no encontró.
# mutate() agrega una columna: título y resumen juntos, en minúsculas.
nuevos <- leer("nuevos_cadena_ampliada.csv") |> mutate(texto = str_to_lower(paste(titulo, resumen)))
cat("\nRegistros nuevos:", nrow(nuevos), "\n")
nuevos |> filter(str_detect(texto, "soconusco")) |> select(anio, titulo)
# \\b marca el borde de una palabra: así "coping" no encuentra "escoping".
patrones <- c("resilience / resilient" = "resilien", "coping" = "\\bcoping\\b", "smallholder(s)" = "smallholder",
              "maize" = "\\bmaize\\b", "New Mexico (ruido)" = "new mexico")
sapply(patrones, function(p) sum(str_detect(nuevos$texto, p)))
# %% [md]
# ## 9. Leer 20 nuevos y estimar cuántos sirven
#
# Ganar sensibilidad cuesta lectura. ¿Vale la pena? Leer los 175 tomaría mucho: se leen **20 al azar** (`set.seed` hace que a todo el grupo le toquen los mismos).
#
# **Incluir** si cumple las tres: (1) trata de agricultura, pesca o sistemas alimentarios; (2) trata de adaptación al cambio o a la variabilidad climática; (3) tiene datos o análisis sobre México.
#
# **Qué vamos a hacer.** Mostrar los 20. Tú anotas cada uno en la celda siguiente.
# %%
# slice_sample() elige 20 filas al azar. set.seed() fija el azar: todos ven los mismos 20.
set.seed(2026)
muestra <- nuevos |> slice_sample(n = 20) |>
  mutate(resumen = if_else(is.na(resumen) | resumen == "", "(sin resumen: decide con el título)", str_trunc(resumen, 700)))
# str_wrap() corta el texto en líneas de 90 caracteres.
for (i in 1:20) cat("----- ", i, " -----\n", str_wrap(muestra$titulo[i], 90), "\n\n",
                    str_wrap(muestra$resumen[i], 90), "\nEnlace: ", muestra$doi[i], "\n\n", sep = "")
# %% [md]
# **Anota tus decisiones.** Cambia cada `""` por `"s"` (sí), `"n"` (no) o `"d"` (duda), **en el orden** de la lista, y ejecuta.
#
# **Cómo se estima** (ejemplo: 6 de 20 sirven): proporción 6/20 = 30 %; en los 175 nuevos serían unos 175 × 0.30 ≈ **52**. Con solo 20, la estimación es muy aproximada, por eso se da un **intervalo de 95 %**: `binom.test()` da de 12 % a 54 %, o sea, entre **20 y 95** de los nuevos. Se calcula dos veces: solo con los `s`, y con `s` y `d` (en el cribado, ante la duda se incluye).
#
# **Qué deberías ver.** Cuántas `s`, `n` y `d` pusiste, y las dos estimaciones con su rango.
# %%
respuestas <- c("", "", "", "", "",    # 1 a 5
                "", "", "", "", "",    # 6 a 10
                "", "", "", "", "",    # 11 a 15
                "", "", "", "", "")    # 16 a 20
# tolower(trimws()) acepta " S " como "s". which() da los números de las respuestas que faltan.
respuestas <- tolower(trimws(respuestas))
faltan <- which(!respuestas %in% c("s", "n", "d"))
# estimar(): proporción, intervalo de 95 % (binom.test) y su traducción a los 175 nuevos.
estimar <- function(cuantos, etiqueta) {
  ic <- binom.test(cuantos, 20)$conf.int
  cat(etiqueta, ":", cuantos, "de 20 =", round(100 * cuantos / 20), "%  (intervalo de 95 %:", round(100 * ic[1]), "a", round(100 * ic[2]), "%)\n",
      "  En los", nrow(nuevos), "nuevos serían unos", round(nrow(nuevos) * cuantos / 20),
      "(entre", floor(nrow(nuevos) * ic[1]), "y", ceiling(nrow(nuevos) * ic[2]), ")\n")
}
if (length(faltan)) {
  cat("Faltan o están mal escritos los números:", faltan, "\n")
} else {
  print(table(respuestas))
  estimar(sum(respuestas == "s"), "Solo los 's'")
  estimar(sum(respuestas %in% c("s", "d")), "Los 's' y las dudas")
}
# %% [md]
# ## 10. La cadena final: 797 registros
#
# El curso decidió ampliar. Con lo aprendido se escribieron las **cadenas finales**, en inglés y en español: más sinónimos de clima (*climate variability*), de adaptación (*adaptive capacity*, *resilience*, *coping*) y de sistemas (*maize*, *coffee*, *milpa*, *fisheries*, *livestock*).
#
# **Qué deberías ver.** La bitácora de la búsqueda ampliada (OpenAlex, 7 de diciembre de 2026): **687 en inglés + 110 en español = 797 registros**, y las dos cadenas. Esos 797 son la entrada de la práctica 2. Ahí se juntan con los de Scopus.
#
# **Para discutir:** ¿en cuáles de los 20 no coincidiste con tu compañera o compañero? Si no pudieras ampliar la búsqueda, ¿cómo lo escribirías como limitación?
# %%
final <- leer("bitacora_busqueda_mejorada.csv")
final |> select(base, idioma, registros, fecha)
cat("Total:", sum(final$registros), "registros\n\n")
writeLines(str_remove(final$filtro, "title_and_abstract.search:"))
# %% [md]
# ## En resumen
#
# 1. La pregunta (PCC) se vuelve bloques: `OR` dentro de cada bloque y `AND` entre bloques.
# 2. La búsqueda se pide por API y se anota en la bitácora: base, cadena, campos, fecha y registros.
# 3. Ninguna base tiene todo: Scopus trae registros que OpenAlex no.
# 4. La cadena se prueba con estudios conocidos y se amplía; ganar sensibilidad cuesta lectura.
# 5. Sale un corpus crudo de 797 registros de OpenAlex, todavía sin depurar.
#
# **Errores comunes**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | `object 'leer' not found` o `could not find function` | No ejecutaste una celda anterior. Ejecuta desde arriba. |
# | `cannot open URL` | Revisa tu internet y vuelve a ejecutar la celda. |
# | `unexpected symbol` o `unexpected string constant` | Al editar se borró una comilla, coma o paréntesis. Deshaz (Ctrl+Z o Cmd+Z). |
# | La celda habla de Python | Cambia el entorno de ejecución a R. |
