"""Arma un cuaderno por bloque (R y Python) a partir de las fuentes con celdas (# %%).
Uso, desde la raíz del repositorio: python scripts/unir_bloques.py"""
import re, pathlib, nbformat
from nbformat.v4 import new_notebook, new_code_cell, new_markdown_cell
RAIZ = pathlib.Path(__file__).resolve().parent.parent

# bloque: (archivo, título, [(clave, fuente, título corto, minutos)])
BLOQUES = [
    ("bloque1_corpus", "Bloque 1 · Construir el corpus", [("1a", "api/1a_api", "Buscar con una API", 7), ("1", "1_construir", "Explorar el corpus", 8),
        # 1b (litsearchr) queda fuera por ahora; su fuente sigue en fuentes/r/1b_cadenas_litsearchr.R
        ("1c", "1c_comparar_cadenas", "¿Qué deja fuera la búsqueda?", 8)]),
    ("bloque2_depurar", "Bloque 2 · Depurar y documentar", [("2", "2_depurar", "Depurar y documentar", 18), ("2b", "2b_unir_dos_bases", "Unir OpenAlex y Scopus", 7)]),
    ("bloque3_cribar", "Bloque 3 · Cribar con ayuda de la máquina", [("3", "3_cribar", "Cribar en pareja y auditar a la máquina", 35)]),
    ("bloque4_bibliometria", "Bloque 4 · Bibliometría y redes", [("4", "4_bibliometria", "Contar y relacionar palabras", 10), ("5", "5_redes", "Autoría, documentos y citas", 12)]),
    ("bloque5_temas_mapa", "Bloque 5 · Temas y mapa de evidencia", [("6", "6_temas", "Descubrir temas", 8), ("7", "7_mapa", "Mapa de evidencia", 10)]),
]
# Tarjeta de cada práctica: (entra, tú decides, sale, datos, compara con la presentación, sigue)
TARJETAS = {
 "1a": ("La cadena del curso (inglés)", "Los términos de la búsqueda y si consultas Scopus (con tu clave)", "El conteo de hoy en OpenAlex y en Scopus, y los datos para tu bitácora",
        "🔴 **En vivo.** Las bases cambian cada día: tu número puede no coincidir con los del curso (OpenAlex 372, 2 de diciembre; Scopus 184, 7 de diciembre). Eso es normal y por eso se anota la fecha.",
        "«La misma cadena, dos bases, dos números»", "La práctica 1 parte de la descarga congelada, para que todos veamos los mismos números."),
 "1": ("424 registros (372 en inglés + 52 en español)", "Tres centinelas y un sinónimo que falte", "Una descripción del corpus crudo y una mejora a la cadena",
       "🧊 **Congelado** (descarga del 2 de diciembre de 2026). Así todo el grupo ve los mismos números; en vivo cambiarían de un día a otro.",
       "«Dos idiomas, dos búsquedas, 424 registros» y «Primera mirada: qué tipo de documentos llegaron»", "Ampliar la cadena y medir qué trae de nuevo (práctica 1c)."),
 "1c": ("175 registros nuevos que trae la cadena ampliada", "Sí, no o duda en 20 de ellos", "Una estimación de cuántos nuevos servirían",
        "🧊 **Congelado** (descarga del 7 de diciembre de 2026), por la misma razón que la práctica 1.",
        "«En nuestro caso: un estudio que la cadena dejaba fuera»", "El curso adoptó la cadena ampliada: de aquí salen los 797 registros del bloque 2."),
 "1b": ("Los 372 registros en inglés", "Qué términos aceptar y cuáles descartar", "Una cadena, un término nuevo y uno descartado con su razón",
        "🧊 **Congelado** (2 de diciembre de 2026).",
        "«Lo que propone litsearchr, y lo que decidimos»", "Con términos como los que propone litsearchr se amplía la cadena; la práctica 1c mide qué trae de nuevo."),
 "2": ("797 registros (687 en inglés + 110 en español, 7 de diciembre)", "Qué pares casi iguales son el mismo estudio", "754 registros limpios y una lista de excluidos con su motivo",
       "🧊 **Congelado**, para que todos partan del mismo insumo y lleguen al mismo 754.",
       "«De 797 registros a 754 para cribar»", "Los 754 son la entrada del cribado (bloque 3)."),
 "2b": ("Los 797 de OpenAlex (congelados) y los 375 de Scopus del 7 de diciembre (`scopus.csv`, que comparte el instructor) o los de hoy por API con tu clave",
        "Qué grupos dudosos son el mismo documento y si lo que solo trae Scopus sirve", "Un solo corpus de las dos bases, sin duplicados y más completo",
        "🧊 **Scopus congelado, pero no público:** sus registros tienen condiciones de uso, así que el archivo se comparte aparte, solo en el curso. El 7 de diciembre: 797 + 375 → 890 documentos, 118 solo en Scopus.",
        "«Al unir, cada base aporta algo distinto»", "Bloque 3. Ojo: el curso sigue con los 754 de OpenAlex, porque los registros de Scopus no se pueden compartir; en tu revisión, la unión es la que pasa a cribado."),
 "3": ("Los 754 de la práctica 2 (copia congelada, para que el bloque arranque solo) y el cribado de los 754 por un modelo de lenguaje",
       "20 decisiones de inclusión en pareja y el umbral de la lista ordenada", "El kappa de la pareja, los errores del modelo y una lista ordenada",
       "🧊 Las etiquetas del modelo están **congeladas** (`cribado_modelo.csv`, 7 de diciembre): no hace falta clave ni pago, y un modelo no responde igual dos veces. No están validadas: por eso las auditas.",
       "«El modelo cribó los 754 registros», «Con aprendizaje activo se lee menos, pero no tanto» y «Ordenar pone arriba más incluidos que el azar»",
       "El bloque 4 usa los 416 que incluyó el modelo."),
 "4": ("Los 754 y los 416 incluidos por el modelo", "El nombre de cada comunidad de palabras", "Una figura y los nombres de sus grupos",
       "🧊 Los 416 son el cribado **congelado** del modelo (`cribado_modelo.csv`), sin validación humana: un cribado humano completo toma días, no minutos.",
       "«Primero, contar: la literatura está muy dispersa», «Lo más citado no es lo más pertinente», «La red de palabras de los 416 incluidos: seis comunidades», «Las comunidades se leen y se nombran a mano» y «Las referencias compartidas señalan los pilares»",
       "La práctica 5 arma tres redes más."),
 "5": ("Los 754 (incluye literatura que no responde la pregunta)", "El nombre de un grupo y cuál habría que sacar", "Un grupo nombrado y uno fuera de tema",
       "🧊 **Congelado**: el mismo corpus de la práctica 2.",
       "«Coautoría: muchos grupos separados», «Acoplamiento: documentos que comparten base» y «Co-citación: la base intelectual del conjunto»", "Bloque 5: temas y mapa de evidencia."),
 "6": ("Los 754", "Cuántos temas (K) y su nombre", "Los temas que sí sostendrías en un artículo",
       "🧊 **Congelado**: el mismo corpus de la práctica 2.",
       "«Una trampa: un «tema» puede ser un idioma»", "La práctica 7 ordena los incluidos en un mapa."),
 "7": ("Los 416 incluidos por el modelo y su ficha de extracción", "Las categorías (listas de palabras) de cada eje", "Dos mapas (palabras y ficha) y una frase prudente",
       "🧊 Los mismos 416 **congelados** del bloque 4 y una ficha (`extraccion_modelo.csv`) que llenó el mismo modelo, sin validación humana.",
       "«Cómo se llenó cada celda», «Mapa A: sistema productivo × respuesta, por palabras» y «Mapa B: sistema productivo × respuesta, con la ficha»", "Fin del recorrido: de una pregunta a un mapa."),
}
# De dónde viene y qué entrega cada bloque
RELEVO = {
 "bloque1_corpus": ("la pregunta y el protocolo (PCC)", "un corpus crudo de OpenAlex (424 registros con la cadena del taller, 797 con la ampliada) y el conteo en Scopus"),
 "bloque2_depurar": ("los 797 registros de OpenAlex del bloque 1 y, en vivo, los de Scopus", "754 registros de OpenAlex sin duplicados, listos para cribar, y la unión OpenAlex + Scopus (890 documentos el 7 de diciembre)"),
 "bloque3_cribar": ("los 754 del bloque 2", "decisiones de inclusión y una lista ordenada (416 incluidos provisionales, cribados por un modelo)"),
 "bloque4_bibliometria": ("los 754 y los 416 incluidos provisionales", "redes de palabras, autores y citas"),
 "bloque5_temas_mapa": ("los 754, los 416 incluidos provisionales y su ficha de extracción", "temas y dos mapas de evidencia"),
}

def tarjeta(clave):
    e, d, s, dat, _, _ = TARJETAS[clave]
    return f"| | |\n|---|---|\n| **Entra** | {e} |\n| **Tú decides** | {d} |\n| **Sale** | {s} |\n\n{dat}"

def cierre(clave):
    _, _, _, _, comp, sig = TARJETAS[clave]
    return f"### Compara y sigue\n\n**En la presentación:** {comp}.\n\n**Sigue:** {sig}"

SOBRA = re.compile(r"^\*\*(Pregunta del curso|La pregunta del taller|Qué necesitas|En Colab|Cómo ejecutar en Colab|Dónde estamos|Dónde estás|Sigue|\d\. Buscar)")

def leer(ruta):
    celdas = []
    for b in re.split(r"(?m)^(?=# %%)", ruta.read_text(encoding="utf-8")):
        if not b.strip():
            continue
        cab, _, cuerpo = b.partition("\n")
        cuerpo = cuerpo.strip("\n")
        md = "[md]" in cab
        if md:
            cuerpo = "\n".join(re.sub(r"^# ?", "", l) for l in cuerpo.split("\n"))
        celdas.append((md, cuerpo))
    return celdas

def limpiar(texto):
    # quita secciones y párrafos que ya se dicen una sola vez al inicio del cuaderno
    if texto.startswith("## Cómo usar este cuaderno en Colab"):
        return ""
    parrafos = [p for p in texto.split("\n\n") if not SOBRA.match(p.strip())]
    texto = "\n\n".join(parrafos).strip()
    return re.sub(r"\b([Cc])uaderno (\d[abc]?)\b", lambda m: ("P" if m[1] == "C" else "p") + "ráctica " + m[2], texto).replace("el práctica", "la práctica").replace("del práctica", "de la práctica").replace("El práctica", "La práctica").replace("al práctica", "a la práctica").replace("este práctica", "esta práctica").replace("Este práctica", "Esta práctica")

for leng, ext, kernel, nombre in [("r", "R", "ir", "R"), ("python", "py", "python3", "Python 3")]:
    dest = RAIZ / "cuadernos" / "bloques" / leng
    dest.mkdir(parents=True, exist_ok=True)
    for archivo, titulo, partes in BLOQUES:
        hay = []
        for clave, fuente, corto, minutos in partes:
            f = RAIZ / "fuentes" / (fuente + "." + ext if fuente.startswith("api/") else f"{leng}/{fuente}.{ext}")
            if f.exists():
                hay.append((clave, f, corto, minutos))
        tabla = "\n".join(f"| {c} | {t} | {m} min |" for c, _, t, m in hay)
        encabezado = ('<p align="center"><b>CURSO-TALLER · MINERÍA DE LITERATURA PARA SÍNTESIS DE EVIDENCIA</b><br>'
                      'Una aproximación desde la ciencia de datos y la IA<br>'
                      'IIES, UNAM · 8 de diciembre de 2026 · '
                      '<a href="https://github.com/iortiz1891/mineria-literatura-taller">repositorio del curso</a></p>\n\n---\n\n') if leng == "r" else ""
        portada = (encabezado + f"# {titulo}\n\n**Pregunta del curso:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México?\n\n"
                   f"**Viene de:** {RELEVO[archivo][0]}. **Entrega:** {RELEVO[archivo][1]}.\n\n"
                   "Cada práctica abre con una tarjeta: qué **entra**, qué **decides** tú, qué **sale** y si los datos están 🧊 **congelados** (y por qué) o 🔴 **en vivo**. Cierra con la diapositiva con la que comparar.\n\n"
                   f"## En este cuaderno\n\n| Práctica | Qué se hace | Tiempo |\n|---|---|---|\n{tabla}\n\n"
                   "## Antes de empezar\n\n1. *Archivo → Guardar una copia en Drive*.\n"
                   f"2. *Entorno de ejecución → Cambiar tipo de entorno*: debe decir **{nombre.split()[0]}**.\n"
                   "3. Ejecuta **en orden, de arriba abajo**, con **Shift+Enter**.\n"
                   "4. El índice (ícono de lista, a la izquierda) lleva a cada práctica.\n\n"
                   "Los datos del curso se bajan solos desde GitHub.")
        celdas = [new_markdown_cell(portada)]
        for clave, f, corto, minutos in hay:
            celdas.append(new_markdown_cell(f"---\n\n# Práctica {clave} · {corto} ({minutos} min)"))
            celdas.append(new_markdown_cell(tarjeta(clave)))
            for md, cuerpo in leer(f):
                if not md:
                    celdas.append(new_code_cell(cuerpo))
                    continue
                if cuerpo.startswith("# "):      # el título original ya está en el separador
                    cuerpo = cuerpo.partition("\n")[2].strip()
                else:
                    cuerpo = re.sub(r"(?m)^(##+) ", r"\1 ", cuerpo)
                cuerpo = limpiar(cuerpo)
                if cuerpo:
                    celdas.append(new_markdown_cell(cuerpo))
            celdas.append(new_markdown_cell(cierre(clave)))
        nb = new_notebook(cells=celdas, metadata={"kernelspec": {"name": kernel, "display_name": nombre, "language": leng}, "language_info": {"name": leng}})
        nbformat.write(nb, dest / (archivo + ".ipynb"))
        print(leng, archivo, [c for c, *_ in hay], len(celdas))
