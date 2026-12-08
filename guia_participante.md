# Guía de participantes · Minería de literatura para síntesis de evidencia
IIES, UNAM · SUM 2 · 8 de diciembre de 2026

## Antes del taller (15 min)
1. Trae tu computadora portátil y cargador.
2. Elige ruta: **R** (recomendada) o **Python**. Funciona en Google Colab (necesitas cuenta de Google; para R, cambia el entorno de ejecución a R) o en tu instalación.
3. En R local: `install.packages("igraph")`. En Python local: `pip install pandas numpy scikit-learn networkx matplotlib jupyter`.
4. Abre los cuadernos desde la portada de este repositorio ([README](README.md)). En Colab los datos se bajan solos; no hay que subir archivos.
5. Opcional: clave gratuita de OpenAlex (https://openalex.org/settings/api) para buscar en vivo. Sin clave, la cuota es pequeña y se comparte por red.
6. Opcional: ASReview LAB (`pip install asreview`).
7. Opcional: clave de API de un modelo de lenguaje (puede tener costo). No la pegues en ningún archivo.

## Programa del día (10:00–16:00)
| Hora | Bloque | Práctica |
|---|---|---|
| 10:00 | Apertura y síntesis de evidencia | cuaderno de trabajo |
| 10:40 | Construir el corpus | Cuaderno 1 |
| 11:45 | Receso |  |
| 12:00 | Depurar y documentar | Cuaderno 2 |
| 12:45 | Cribado humano | Cuaderno 3a |
| 13:30 | Comida |  |
| 14:10 | Aprendizaje activo y modelos de lenguaje | Cuaderno 3b y 3c |
| 14:55 | Mapear el campo I: bibliometría | Cuaderno 4 |
| 15:20 | Mapear el campo II: temas y mapa de evidencia | Cuadernos 4 y 7 |
| 15:45 | Cierre | lista de verificación |

## Caso de estudio
¿Qué se sabe sobre la adaptación al cambio climático de la agricultura y los sistemas alimentarios en México?

**Incluir** si cumple las tres: agricultura, pesca o sistemas alimentarios; adaptación al cambio o variabilidad climática; datos o análisis sobre México. Ante la duda en título y resumen, incluir.

## Qué trae el repositorio
| Carpeta o archivo | Contenido |
|---|---|
| `cuadernos/r`, `cuadernos/python` | cuadernos 1 a 7; 1b (cadenas de búsqueda), 1c (comparar cadenas) y 2b (unir dos bases) (el 5 y el 6, para después del taller) |
| `datos/` | corpus y archivos de práctica |

## Archivos de datos
| Archivo | Contenido |
|---|---|
| `corpus_crudo.csv` | primera búsqueda en OpenAlex, 2 de diciembre de 2026 (cuadernos 1, 1b y 1c) |
| `corpus_mejorado_crudo.csv` | búsqueda con cadenas ampliadas, 7 de diciembre de 2026 (desde el cuaderno 2) |
| `bitacora_busqueda_mejorada.csv` | cadenas ampliadas, fecha y número de registros |
| `bitacora_busqueda.csv` | cadenas, fecha y número de registros |
| `corpus_limpio.csv` | resultado de la depuración |
| `muestra_cribado.csv` | 120 registros para decidir (1/0) |
| `etiquetas_modelo_demo.csv` | decisiones de un modelo de lenguaje (Claude), **sin validación humana** |
| `ranking_demo.csv` | priorización derivada de esas etiquetas; solo para practicar el mapa |
| `para_asreview.csv` | corpus para importar en ASReview |

## Plantilla de tu propia revisión
- Pregunta (PCC):
- Criterios de inclusión y exclusión:
- Bases, cadenas y fecha:
- Estudios conocidos para probar la cadena:
- Regla de paro del cribado:
- Uso de IA (herramienta, versión, instrucción, validación, errores):

## Lecturas
**Para empezar:** Gurevitch et al. (2018) https://doi.org/10.1038/nature25753 · James et al. (2016) https://doi.org/10.1186/s13750-016-0059-6 · Page et al. (2021) https://doi.org/10.1136/bmj.n71 · Flemyng et al. (2025) https://doi.org/10.11124/JBIES-25-00480

## Referencias completas del curso
- Aria & Cuccurullo (2017). https://doi.org/10.1016/j.joi.2017.08.007
- Aria et al. (2024). openalexR. https://doi.org/10.32614/RJ-2023-089
- Boetje & van de Schoot (2024). https://doi.org/10.1186/s13643-024-02502-7
- Callaghan et al. (2021). https://doi.org/10.1038/s41558-021-01168-6
- Chang et al. (2009). https://proceedings.neurips.cc/paper/2009/hash/f92586a25bb3145facd64ab20fd554ff-Abstract.html
- Cohen, A. M. et al. (2006). https://doi.org/10.1197/jamia.M1929
- Cohen, J. (1960). https://doi.org/10.1177/001316446002000104
- Culbert et al. (2025). https://doi.org/10.1007/s11192-025-05293-3
- Flemyng et al. (2025). https://doi.org/10.11124/JBIES-25-00480
- Gartlehner et al. (2020). https://doi.org/10.1016/j.jclinepi.2020.01.005
- Glass (1976). https://doi.org/10.3102/0013189X005010003
- Grames et al. (2019). https://doi.org/10.1111/2041-210X.13268
- Grootendorst (2022, preprint). https://arxiv.org/abs/2203.05794
- Gurevitch et al. (2018). https://doi.org/10.1038/nature25753
- Gusenbauer & Haddaway (2020). https://doi.org/10.1002/jrsm.1378
- Haddaway et al. (2018). https://doi.org/10.1186/s13750-018-0121-7
- Hoyle et al. (2021). https://arxiv.org/abs/2107.02173
- James et al. (2016). https://doi.org/10.1186/s13750-016-0059-6
- Kessler (1963). https://doi.org/10.1002/asi.5090140103
- Khraisha et al. (2024). https://doi.org/10.1002/jrsm.1715
- Lieberum et al. (2025). https://doi.org/10.1016/j.jclinepi.2025.111746
- Marshall & Wallace (2019). https://doi.org/10.1186/s13643-019-1074-9
- McGowan et al. (2016). https://doi.org/10.1016/j.jclinepi.2016.01.021
- McInnes et al. (2017). https://doi.org/10.21105/joss.00205
- Newman (2004). https://doi.org/10.1073/pnas.0307545100
- O'Mara-Eves et al. (2015). https://doi.org/10.1186/2046-4053-4-5
- Page et al. (2021). https://doi.org/10.1136/bmj.n71
- Priem et al. (2022, preprint). https://arxiv.org/abs/2205.01833
- Pullin & Stewart (2006). https://doi.org/10.1111/j.1523-1739.2006.00485.x
- Reimers & Gurevych (2019). https://doi.org/10.18653/v1/D19-1410
- Rethlefsen et al. (2021). https://doi.org/10.1186/s13643-020-01542-z
- Small (1973). https://doi.org/10.1002/asi.4630240406
- Traag et al. (2019). https://doi.org/10.1038/s41598-019-41695-z
- Tran et al. (2024). https://doi.org/10.7326/M23-3389
- Tricco et al. (2018). https://doi.org/10.7326/M18-0850
- Westgate (2019). https://doi.org/10.1002/jrsm.1374
- de Bruin et al. (2025). https://doi.org/10.1016/j.patter.2025.101318
- van Eck & Waltman (2010). https://doi.org/10.1007/s11192-009-0146-3
- van de Schoot et al. (2021). https://doi.org/10.1038/s42256-020-00287-7
- Snilstveit et al. (2019). https://doi.org/10.1002/cl2.1045
- Rico-Sánchez et al. (2021). https://doi.org/10.3897/neobiota.67.63846
- Angulo et al. (2021). https://doi.org/10.1016/j.scitotenv.2020.144441
- Nykvist et al. (2025). https://doi.org/10.1186/s13750-025-00360-x
- Dangles et al. (2016). https://doi.org/10.1371/journal.pone.0157441
- DeVincentis et al. (2021). https://doi.org/10.5194/hess-25-4631-2021
