# %% [md]
# # 1. Buscar en dos bases y comparar
#
# **Qué vas a hacer, en orden** (el mismo de las diapositivas):
#
# 1. Descargar de OpenAlex, por API, lo que trae la cadena del taller.
# 2. Descargar de Scopus (con tu clave) o ver cómo se hace.
# 3. Abrir las copias congeladas de las dos bases y compararlas con tu descarga.
# 4. Juntar las dos bases en una sola tabla.
# 5. Contar qué tiene cada una y qué comparten.
# 6. Ver idiomas y tipos de documento.
# 7. Probar si falta un estudio que conocemos.
# 8. Repetir todo con la búsqueda ampliada.
# 9. Comparar las dos búsquedas.
#
# La base que sale del paso 8 (OpenAlex + Scopus, búsqueda ampliada) es la que se depura en la práctica 2.
#
# **Antes de empezar: sube `scopus.csv`.** Son los registros reales que dio Scopus el 7 de diciembre de 2026 con las dos cadenas (la del taller y la ampliada). Descárgalo del enlace que te dio el instructor y arrástralo al panel de archivos de Colab (ícono de carpeta, a la izquierda). Debe llamarse exactamente `scopus.csv`. **No lo subas a un repositorio público ni lo compartas fuera del curso:** los registros de Scopus tienen condiciones de uso.
#
# **Cómo usar Colab.** Ejecuta las celdas en orden con el botón de play o con **Shift+Enter**. Las líneas que empiezan con `#` dentro del código son notas para ti.
# %% [md]
# ## 1. Descargar de OpenAlex por API
#
# La cadena del taller tiene tres bloques unidos con `AND`; dentro de cada bloque, los sinónimos van con `OR`. Se busca en inglés y en español:
#
# - `("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico`
# - `("cambio climático" AND adaptación) AND (agricultura OR "seguridad alimentaria" OR campesinos OR agricultores) AND México`
#
# El paquete **openalexR** arma la dirección de la API por ti. `oa_query()` la muestra, para que veas qué se le pide a OpenAlex. `oa_fetch()` **descarga** los registros: una línea por cadena. `title_and_abstract.search` dice que se busca en título y resumen.
#
# **Necesitas una clave de OpenAlex (gratis).** Sin clave, OpenAlex da un presupuesto diario muy chico que comparten todos los que usan la misma red, y en Colab ya está agotado. Para sacar la tuya:
#
# 1. Entra a [openalex.org](https://openalex.org), crea una cuenta con tu correo y confírmala.
# 2. En tu perfil, copia tu **API key** (más detalles en [help.openalex.org/api/authentication](https://help.openalex.org/api/authentication/)).
# 3. Al ejecutar la celda de abajo aparece un recuadro: pega ahí tu clave y presiona Enter. La clave no queda escrita en el código. No la compartas.
#
# **Qué deberías ver.** La dirección, cuántos registros bajaste con cada cadena y el total recuperado (el 2 de diciembre de 2026 eran 372 en inglés y 52 en español: 424). Tu número puede ser otro: la base cambia cada día. Anótalo en tu **bitácora** con la base, la cadena, los campos y la fecha. Tarda unos segundos.
# %%
# Un paquete es un conjunto de funciones extra. Se instala solo si falta.
for (p in c("openalexR", "dplyr", "stringr")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
suppressPackageStartupMessages({ library(openalexR); library(dplyr); library(stringr) })
CADENA_EN <- '("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico'
CADENA_ES <- '("cambio climático" AND adaptación) AND (agricultura OR "seguridad alimentaria" OR campesinos OR agricultores) AND México'
# oa_query(): arma la dirección de la API sin descargar. entity = "works": documentos; title_and_abstract.search: busca la cadena en título y resumen.
oa_query(entity = "works", title_and_abstract.search = CADENA_EN)
# readline(): pide un texto en un recuadro. options(openalexR.apikey = ...): openalexR usará esa clave en cada consulta.
options(openalexR.apikey = readline("Pega tu clave de OpenAlex y presiona Enter: "))
# oa_fetch(): descarga los registros (mismos parámetros que oa_query; verbose = FALSE no imprime el avance).
# bind_rows(): pone una tabla debajo de otra; .id = "cadena" guarda de qué cadena (en/es) viene cada fila.
mi_descarga <- bind_rows(
  en = oa_fetch(entity = "works", title_and_abstract.search = CADENA_EN, verbose = FALSE),
  es = oa_fetch(entity = "works", title_and_abstract.search = CADENA_ES, verbose = FALSE),
  .id = "cadena")
# count(): cuántas filas hay por cada valor de la columna indicada.
print(count(mi_descarga, cadena))
cat("Total recuperado:", nrow(mi_descarga), "registros | Fecha de hoy:", format(Sys.Date()), "\n")
# %% [md]
# Así se ve lo que bajaste: cada fila es un documento, con su identificador, título, año, tipo e idioma.
# %%
# select(): elige columnas. head(): muestra las primeras 6 filas. |> pasa el resultado a la siguiente función.
mi_descarga |> select(id, title, publication_year, type, language) |> head()
# %% [md]
# ## 2. Descargar de Scopus
#
# Scopus pide permiso: una clave personal (se saca gratis en [dev.elsevier.com](https://dev.elsevier.com) con una cuenta de tu institución) y, en general, estar en la red de tu institución. Hay dos caminos.
#
# **A · En la página** (scopus.com):
#
# 1. *Advanced document search* y pega: `TITLE-ABS-KEY(("climate change" AND adaptation) AND (agriculture OR "food security" OR farmers) AND Mexico)`. `TITLE-ABS-KEY` busca en título, resumen y palabras clave.
# 2. Selecciona todos los resultados y elige *Export* → *CSV*.
# 3. Marca los campos que quieras (título, DOI, año, revista, tipo de documento, idioma, resumen) y descarga.
#
# **B · Por programa**, con el paquete **rscopus**: es lo que hace la celda de abajo, con la cadena del taller en inglés. Al ejecutarla aparece un recuadro: pega ahí tu clave de Scopus y presiona Enter. Si no tienes clave, salta esta celda.
#
# **Qué deberías ver.** El total que tiene Scopus hoy (el 7 de diciembre de 2026 eran 184) y las primeras filas: identificador (`eid`), título, fecha y tipo de documento, y una tabla de tipos de documento con una columna por base (OpenAlex y Scopus). Algunos tipos existen solo en una base (por ejemplo, `dissertation` en OpenAlex o `note` en Scopus). El **idioma** no viene en la vista básica de Scopus: solo en la vista completa (`view = "COMPLETE"`), que en general pide estar en la red de tu institución. En la exportación de la página sí puedes marcarlo. Tarda unos segundos: Scopus entrega de 25 en 25.
#
# Para seguir, todos usamos `scopus.csv`: es lo que dio esta misma descarga el 7 de diciembre.
# %%
if (!requireNamespace("rscopus", quietly = TRUE)) install.packages("rscopus")
library(rscopus)
CLAVE_SCOPUS <- readline("Pega tu clave de Scopus y presiona Enter: ")
# scopus_search(): busca en Scopus. TITLE-ABS-KEY(): título, resumen y palabras clave; view = "STANDARD": campos básicos;
#   count = 25: cuántos registros por página; max_count = Inf: baja todas las páginas.
mi_scopus <- scopus_search(paste0("TITLE-ABS-KEY(", CADENA_EN, ")"), api_key = CLAVE_SCOPUS,
                           view = "STANDARD", count = 25, max_count = Inf, verbose = FALSE)
cat("Total recuperado de Scopus:", mi_scopus$total_results, "registros | Fecha de hoy:", format(Sys.Date()), "\n")
# gen_entries_to_df(): convierte la respuesta de Scopus en tabla. any_of(): toma esas columnas si existen.
tabla_scopus <- gen_entries_to_df(mi_scopus$entries)$df
tabla_scopus |> select(any_of(c("eid", "dc:title", "prism:coverDate", "subtypeDescription"))) |> head()
# Tipo de documento en tus dos descargas: transmute() deja las mismas columnas en las dos bases;
#   str_replace_all() y str_to_lower() pasan "Book Chapter" a "book-chapter", como en OpenAlex.
#   table(filas, columnas): cuenta cruzando dos columnas, una columna por base.
tipos <- bind_rows(transmute(mi_descarga, base = "OpenAlex", tipo = type),
                   transmute(tabla_scopus, base = "Scopus", tipo = str_to_lower(str_replace_all(subtypeDescription, " ", "-"))))
table(tipos$tipo, tipos$base)
# %% [md]
# **Opcional: idioma, con la vista completa.** `view = "COMPLETE"` trae todos los campos que Scopus tiene de cada registro, también el resumen. Scopus suele darla solo desde la red de tu institución: si responde `Unauthorized (HTTP 401)`, tu clave no tiene ese permiso desde aquí.
#
# **Qué deberías ver.** Los nombres de las columnas que llegaron y, si viene el campo `language`, una tabla de idiomas con una columna por base.
# %%
# Mismos parámetros que arriba; solo cambia view = "COMPLETE".
mi_scopus_c <- scopus_search(paste0("TITLE-ABS-KEY(", CADENA_EN, ")"), api_key = CLAVE_SCOPUS,
                             view = "COMPLETE", count = 25, max_count = Inf, verbose = FALSE)
tabla_scopus_c <- gen_entries_to_df(mi_scopus_c$entries)$df
# names(): los nombres de las columnas que llegaron.
names(tabla_scopus_c)
# Idioma en las dos bases. OpenAlex usa códigos ("en", "es"); Scopus, nombres ("English", "Spanish").
idiomas <- bind_rows(transmute(mi_descarga, base = "OpenAlex", idioma = language),
                     transmute(tabla_scopus_c, base = "Scopus", idioma = language))
table(idiomas$idioma, idiomas$base)
# %% [md]
# ## 3. Abrir las copias congeladas y comparar
#
# Para que todo el grupo vea los mismos números, desde aquí se usan descargas **congeladas** (hechas en una fecha fija):
#
# - **OpenAlex**, 2 de diciembre de 2026: lo mismo que acabas de bajar, pero ese día. Está en el repositorio del curso.
# - **Scopus**, 7 de diciembre de 2026: la cadena en inglés. Está en tu `scopus.csv`.
#
# Cada base nombra distinto sus columnas. `transmute()` deja las dos con **los mismos nombres**. Como lo haremos dos veces (aquí y con la búsqueda ampliada), se guarda en dos atajos: `de_openalex()` y `de_scopus()`.
#
# **Qué deberías ver.** Tu descarga de hoy junto a la congelada (`424`), y `184` registros de Scopus. Si tu número es distinto de 424, es porque OpenAlex cambió desde el 2 de diciembre: por eso se anota la fecha.
# %%
BASE <- "https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/datos/"
# read.csv(): abre un archivo CSV. check.names = FALSE respeta los nombres de columna con espacios ("Source title").
scopus <- read.csv("scopus.csv", check.names = FALSE)
# paste0(): pega textos (la dirección BASE + el nombre del archivo).
# transmute(): crea las columnas indicadas y deja solo esas; nuevo = viejo cambia el nombre.
# str_remove(): quita el inicio "https://doi.org/" para que el DOI se escriba igual en las dos bases.
# filter(): deja las filas que cumplen la condición (aquí, la búsqueda "taller" o "ampliada").
# str_replace_all(Tipo, " ", "-") y str_to_lower(): "Book Chapter" pasa a "book-chapter", como en OpenAlex.
de_openalex <- function(archivo) read.csv(paste0(BASE, archivo)) |>
  transmute(base = "OpenAlex", cadena = busqueda, id, doi = str_remove(doi, "https://doi.org/"), titulo, anio, tipo, idioma)
de_scopus <- function(busqueda) scopus |> filter(Busqueda == busqueda) |>
  transmute(base = "Scopus", cadena = Cadena, id = EID, doi = DOI, titulo = Title, anio = Year,
            tipo = str_to_lower(str_replace_all(Tipo, " ", "-")))
oa_taller <- de_openalex("corpus_crudo.csv")
sc_taller <- de_scopus("taller")
cat("OpenAlex congelado:", nrow(oa_taller), "| Scopus:", nrow(sc_taller), "\n")
# %%
# Tu descarga de hoy contra la copia congelada del 2 de diciembre.
cat("OpenAlex hoy:", nrow(mi_descarga), "| OpenAlex congelado:", nrow(oa_taller), "\n")
# %% [md]
# ## 4. Juntarlas en una sola tabla
#
# `bind_rows()` pone una tabla debajo de la otra. La columna `base` dice de dónde viene cada registro.
#
# Para reconocer un mismo documento en las dos bases se le da una **clave**: su DOI (código único de una publicación) o, si no tiene, su título en minúsculas.
#
# **Qué deberías ver.** Cuántos registros trae cada base con cada cadena: OpenAlex 372 en inglés y 52 en español; Scopus 184 en inglés.
# %%
# mutate(): agrega una columna. coalesce(): toma el DOI y, si falta, el título.
# na_if(x, ""): trata el texto vacío como faltante. str_to_lower(): pasa todo a minúsculas.
juntar <- function(oa, sc) bind_rows(oa, sc) |> mutate(clave = coalesce(na_if(str_to_lower(doi), ""), str_to_lower(titulo)))
taller <- juntar(oa_taller, sc_taller)
count(taller, base, cadena)
# %% [md]
# ## 5. ¿Qué tiene cada una y qué comparten?
#
# Con las claves se cuenta en una línea cada cosa:
#
# - `intersect()`: las claves que están **en las dos** bases;
# - `setdiff()`: las que están en una y **no** en la otra;
# - `n_distinct()`: cuántos **documentos distintos** hay en total.
#
# **Qué deberías ver.** 608 registros, pero solo **489 documentos distintos**: 113 están en las dos bases, 307 solo en OpenAlex y **69 solo en Scopus**. Además, 3 registros de OpenAlex salieron dos veces (en la búsqueda en inglés y en la de español).
# %%
# intersect(a, b): lo que está en a y en b. setdiff(a, b): lo que está en a y no en b.
# n_distinct(): cuántos valores distintos. length(): cuántos elementos. tibble(): arma una tabla.
comparar <- function(j) {
  oa <- j$clave[j$base == "OpenAlex"]
  sc <- j$clave[j$base == "Scopus"]
  tibble(registros = nrow(j), documentos = n_distinct(j$clave),
         en_las_dos = length(intersect(oa, sc)), solo_openalex = length(setdiff(oa, sc)), solo_scopus = length(setdiff(sc, oa)))
}
comparar(taller)
# duplicated(): marca TRUE cada valor que ya apareció antes; sum() cuenta los TRUE.
cat("IDs repetidos dentro de OpenAlex:", sum(duplicated(oa_taller$id)), "\n")
# %% [md]
# ## 6. Idiomas y tipos de documento
#
# `count()` cuenta cuántos registros hay de cada valor. El idioma solo lo trae OpenAlex (Scopus no lo da por API sin acceso institucional); el tipo de documento lo traen las dos bases.
#
# **Qué deberías ver.** 349 en inglés y 72 en español (el idioma del documento no es lo mismo que el idioma de la cadena). En la tabla de tipos, una columna por base: en las dos dominan los artículos (266 en OpenAlex, 154 en Scopus), pero OpenAlex trae además tesis (`dissertation`), informes y editoriales que Scopus casi no indexa.
# %%
# sort = TRUE: ordena de mayor a menor.
count(oa_taller, idioma, sort = TRUE)
# table(filas, columnas): cuenta cruzando dos columnas; aquí, una columna por base.
table(taller$tipo, taller$base)
# %% [md]
# ## 7. ¿Falta algo?
#
# Una cadena se prueba con estudios que ya sabes relevantes. Uno: el de los **caficultores del Soconusco**, Chiapas (2014).
#
# **Qué deberías ver.** Una tabla vacía: con la cadena del taller **no** aparece en ninguna de las dos bases. El estudio dice *adaptive capacity* (capacidad adaptativa) y *resilience*, no *adaptation*. Por eso se amplió la cadena.
# %%
# str_detect(texto, "soconusco"): TRUE si el texto contiene esa palabra.
taller |> filter(str_detect(str_to_lower(titulo), "soconusco")) |> select(base, anio, titulo)
# %% [md]
# ## 8. Lo mismo con la búsqueda ampliada
#
# Las cadenas ampliadas agregan sinónimos de clima, de adaptación y de sistemas productivos (en **negritas**, lo nuevo):
#
# - Inglés: `("climate change" OR` **`"climate variability"`**`) AND (adaptation OR` **`"adaptive capacity" OR resilience OR coping`**`) AND (agriculture OR "food security" OR farmers OR` **`smallholders OR maize OR coffee OR milpa OR fisheries OR livestock`**`) AND Mexico`
# - Español: `("cambio climático" OR` **`"variabilidad climática"`**`) AND (adaptación OR` **`"capacidad adaptativa" OR resiliencia OR afrontamiento`**`) AND (agricultura OR "seguridad alimentaria" OR campesinos OR agricultores OR` **`maíz OR café OR milpa OR pesca OR ganadería`**`) AND México`
#
# Se buscaron el 7 de diciembre de 2026 en OpenAlex (título y resumen) y en Scopus (`TITLE-ABS-KEY`: título, resumen y palabras clave). Anótalas en tu bitácora como una vuelta nueva de la búsqueda.
#
# Se repiten los pasos 3 a 7 con los mismos atajos.
#
# **Qué deberías ver.** OpenAlex 687 + 110 = **797**; Scopus 372 + 3 = **375**; juntas, **1172 registros**. Y ahora el Soconusco sí aparece, en las dos bases.
# %%
oa_ampliada <- de_openalex("corpus_mejorado_crudo.csv")
sc_ampliada <- de_scopus("ampliada")
ampliada <- juntar(oa_ampliada, sc_ampliada)
count(ampliada, base, cadena)
cat("Total:", nrow(ampliada), "registros\n")
ampliada |> filter(str_detect(str_to_lower(titulo), "soconusco")) |> select(base, anio, titulo)
# %% [md]
# ## 9. Comparar las dos búsquedas
#
# **Qué deberías ver.**
#
# | búsqueda | registros | documentos | en las dos | solo OpenAlex | solo Scopus |
# |---|---|---|---|---|---|
# | taller | 608 | 489 | 113 | 307 | 69 |
# | ampliada | 1172 | 906 | 253 | 532 | 121 |
#
# La ampliada casi duplica lo que hay que revisar: trae el estudio que faltaba y también más ruido (por ejemplo, estudios de *New Mexico*, en Estados Unidos). Y con las dos cadenas, Scopus trae documentos que OpenAlex no tiene.
#
# **Para discutir:** ¿vale la pena leer casi el doble? Si no pudieras buscar en Scopus, ¿cómo lo escribirías como limitación?
# %%
# .id = "busqueda": nueva columna con el nombre de cada tabla (taller, ampliada).
bind_rows(taller = comparar(taller), ampliada = comparar(ampliada), .id = "busqueda")
count(oa_ampliada, idioma, sort = TRUE)
table(ampliada$tipo, ampliada$base)
# %% [md]
# ## En resumen
#
# 1. Una cadena se descarga por API en una línea; la misma cadena se busca en dos bases y cada búsqueda se anota en la bitácora con su fecha.
# 2. Juntas, las bases tienen registros repetidos: el mismo documento en las dos, o dos veces en una.
# 3. Ninguna base tiene todo: cada una trae documentos que la otra no.
# 4. La cadena se prueba con estudios conocidos y se amplía; ganar sensibilidad cuesta lectura.
# 5. Sale la base completa de la búsqueda ampliada: 1172 registros de dos bases, todavía con duplicados. Se depura en la práctica 2.
#
# **Errores comunes**
#
# | Lo que pasa | Qué hacer |
# |---|---|
# | La descarga de OpenAlex falla: `HTTP 429`, `Rate limit exceeded` o un error raro que menciona `"email"` | OpenAlex rechazó la consulta por falta de clave o porque la clave es incorrecta. Vuelve a ejecutar la celda y pega tu clave completa en el recuadro, sin espacios. Revisa también que confirmaste el correo de OpenAlex. |
# | Scopus: `Unauthorized (HTTP 401)` o `APIKEY_INVALID` | La clave de Scopus está mal pegada, o Scopus pide estar en la red de tu institución. Revisa la clave o salta la celda del paso 2: el resto funciona con `scopus.csv`. |
# | `cannot open file 'scopus.csv'` | Sube el archivo al panel de archivos de Colab, con ese nombre exacto. |
# | `could not find function` u `object not found` | No ejecutaste una celda anterior. Ejecuta desde arriba. |
# | La celda habla de Python | Cambia el entorno de ejecución a R. |
