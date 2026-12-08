# Minería de literatura para síntesis de evidencia

Curso-taller · IIES, UNAM · 8 de diciembre de 2026
Una aproximación desde la ciencia de datos y la IA.

**Caso de estudio:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México?

## Un cuaderno por bloque (empieza aquí)

| Bloque | Contenido | R | Python |
|---|---|---|---|
| 1 | Buscar en OpenAlex y Scopus, juntar y comparar (cadena del taller y ampliada) | [R](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/r/bloque1_corpus.ipynb) | [Python](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/python/bloque1_corpus.ipynb) |
| 2 | Depurar la base completa (OpenAlex + Scopus) | [R](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/r/bloque2_depurar.ipynb) | [Python](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/python/bloque2_depurar.ipynb) |
| 3 | Cribar | [R](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/r/bloque3_cribar.ipynb) | [Python](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/python/bloque3_cribar.ipynb) |
| 4 | Bibliometría y redes | [R](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/r/bloque4_bibliometria.ipynb) | [Python](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/python/bloque4_bibliometria.ipynb) |
| 5 | Temas y mapa de evidencia | [R](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/r/bloque5_temas_mapa.ipynb) | [Python](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/bloques/python/bloque5_temas_mapa.ipynb) |

Los cuadernos de bloque de R siguen el orden de la presentación. En Python, los bloques 1 y 2 siguen la versión anterior, sin Scopus.

Las prácticas 1 y 2 necesitan `scopus.csv`, que el instructor comparte solo con quienes toman el curso: los registros de Scopus no se pueden publicar.

## Cómo usarlo
1. Haz clic en **Abrir en Colab** en el cuaderno que toque (necesitas una cuenta de Google).
2. Ejecuta las celdas en orden. Los datos se bajan solos desde este repositorio.
3. El código tiene notas en español que explican qué hace cada parte.
4. Para conservar tus cambios: *Archivo → Guardar una copia en Drive*.

## Cuadernos sueltos (versión anterior)
La versión anterior, con las prácticas por separado. Para el curso, usa los cuadernos de bloque de arriba.

| # | Tema | R (recomendada) | Python |
|---|---|---|---|
| 1 | Construir el corpus | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/r/1_construir.ipynb) | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/python/1_construir.ipynb) |
| 1b | Cadenas de búsqueda con litsearchr (opcional; fuera del curso por ahora) | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/r/1b_cadenas_litsearchr.ipynb) | — |
| 1c | ¿Qué deja fuera la búsqueda? Comparar cadenas | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/r/1c_comparar_cadenas.ipynb) | — |
| 2 | Depurar y documentar | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/r/2_depurar.ipynb) | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/python/2_depurar.ipynb) |
| 2b | Unir OpenAlex y Scopus, duplicados y registros completos | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/r/2b_unir_dos_bases.ipynb) | — |
| 3 | Cribado | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/r/3_cribar.ipynb) | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/python/3_cribar.ipynb) |
| 4 | Bibliometría | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/r/4_bibliometria.ipynb) | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/python/4_bibliometria.ipynb) |
| 5 | Redes (para después del taller) | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/r/5_redes.ipynb) | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/python/5_redes.ipynb) |
| 6 | Modelos de temas (para después del taller) | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/r/6_temas.ipynb) | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/python/6_temas.ipynb) |
| 7 | Mapa de evidencia | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/r/7_mapa.ipynb) | [![Abrir en Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/iortiz1891/mineria-literatura-taller/blob/main/cuadernos/python/7_mapa.ipynb) |

La [guía de participantes](guia_participante.md) tiene el programa, los criterios y las lecturas.

## Contenido
| Carpeta | Qué hay |
|---|---|
| `cuadernos/` | cuadernos para Colab o Jupyter |
| `fuentes/` | el mismo código en texto (.R y .py) |
| `datos/` | corpus y archivos de práctica |
| `scripts/` | cómo se descargó el corpus y cómo se generan los cuadernos |

## Sobre los datos
- Registros descargados de [OpenAlex](https://openalex.org). Los resúmenes pertenecen a sus autores o editoriales.
- **Hay dos corpus.** La primera búsqueda (`corpus_crudo.csv`, 424 registros, 2 de diciembre de 2026) y la búsqueda ampliada (`corpus_mejorado_crudo.csv`, 797 registros, 7 de diciembre de 2026) se comparan en la práctica 1 con lo que trae Scopus (184 y 375 registros). En la práctica 2 se depura la base ampliada completa, OpenAlex + Scopus: quedan 872 sin duplicados, 754 de ellos de OpenAlex, que son los que siguen en el curso.
- La búsqueda ampliada trae más material útil y también más ruido (por ejemplo, estudios de *New Mexico*): se quita en el cribado.
- Los dos archivos `*_cadena_ampliada.csv` (práctica 1, pasos 8 y 9) se consultaron el 7 de diciembre de 2026.
- Se omitieron las direcciones de correo que aparecían dentro de algunos resúmenes.
- `cribado_modelo.csv` (decisión de inclusión de los 754 registros) y `extraccion_modelo.csv` (ficha corta de los 416 incluidos: sistema, respuesta, región, tipo de estudio y escala) los produjo un modelo de lenguaje (Claude) con título y resumen el 7 de diciembre de 2026, **sin validación humana**. Los usan los cuadernos de R. Son solo para practicar.
- `etiquetas_modelo_demo.csv` (120 registros) y `ranking_demo.csv` son etiquetas de un modelo para una muestra de 120 registros, también sin validación humana; los usan los cuadernos de Python.
