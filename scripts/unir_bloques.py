"""Arma un cuaderno por bloque (R y Python) a partir de las fuentes con celdas (# %%).
Uso, desde la raíz del repositorio: python scripts/unir_bloques.py"""
import re, pathlib, nbformat
from nbformat.v4 import new_notebook, new_code_cell, new_markdown_cell
RAIZ = pathlib.Path(__file__).resolve().parent.parent

# bloque: (archivo, título, [(clave, fuente, título corto, minutos)])
BLOQUES = [
    ("bloque1_corpus", "Bloque 1 · Construir el corpus", [("1a", "api/1a_api", "Buscar con una API", 7), ("1", "1_construir", "Explorar el corpus", 8),
        ("1c", "1c_comparar_cadenas", "¿Qué deja fuera la búsqueda?", 8), ("1b", "1b_cadenas_litsearchr", "Armar la cadena con litsearchr", 10)]),
    ("bloque2_depurar", "Bloque 2 · Depurar y documentar", [("2", "2_depurar", "Depurar y documentar", 18), ("2b", "2b_unir_dos_bases", "Unir dos bases", 7)]),
    ("bloque3_cribar", "Bloque 3 · Cribar con ayuda de la máquina", [("3", "3_cribar", "Cribar en pareja y auditar a la máquina", 35)]),
    ("bloque4_bibliometria", "Bloque 4 · Bibliometría y redes", [("4", "4_bibliometria", "Contar y relacionar palabras", 10), ("5", "5_redes", "Autoría, documentos y citas", 12)]),
    ("bloque5_temas_mapa", "Bloque 5 · Temas y mapa de evidencia", [("6", "6_temas", "Descubrir temas", 8), ("7", "7_mapa", "Mapa de evidencia", 10)]),
]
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
        portada = (f"# {titulo}\n\n**Pregunta del curso:** ¿qué se sabe sobre la adaptación al cambio climático de la agricultura, la pesca y los sistemas alimentarios en México?\n\n"
                   f"## En este cuaderno\n\n| Práctica | Qué se hace | Tiempo |\n|---|---|---|\n{tabla}\n\n"
                   "## Antes de empezar\n\n1. *Archivo → Guardar una copia en Drive*.\n"
                   f"2. *Entorno de ejecución → Cambiar tipo de entorno*: debe decir **{nombre.split()[0]}**.\n"
                   "3. Ejecuta **en orden, de arriba abajo**, con **Shift+Enter**.\n"
                   "4. El índice (ícono de lista, a la izquierda) lleva a cada práctica.\n\n"
                   "Los datos del curso se bajan solos desde GitHub.")
        celdas = [new_markdown_cell(portada)]
        for clave, f, corto, minutos in hay:
            celdas.append(new_markdown_cell(f"---\n\n# Práctica {clave} · {corto} ({minutos} min)"))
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
        nb = new_notebook(cells=celdas, metadata={"kernelspec": {"name": kernel, "display_name": nombre, "language": leng}, "language_info": {"name": leng}})
        nbformat.write(nb, dest / (archivo + ".ipynb"))
        print(leng, archivo, [c for c, *_ in hay], len(celdas))
