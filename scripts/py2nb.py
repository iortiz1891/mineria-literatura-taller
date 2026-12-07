"""Convierte las fuentes con celdas (# %%) en cuadernos .ipynb y, con --ejecutar, los corre.
Con --lengua=r|python y --solo=PREFIJO procesa solo esos (p. ej. --solo=6_ para BERTopic, que pide sus propios paquetes)."""
import sys, re, pathlib, nbformat
from nbformat.v4 import new_notebook, new_code_cell, new_markdown_cell
RAIZ = pathlib.Path(__file__).resolve().parent.parent
solo = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--solo=")), "")
for leng, ext, kernel, nombre in [("python", "py", "python3", "Python 3"), ("r", "R", "ir", "R")]:
    if leng != next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--lengua=")), leng): continue
    dest = RAIZ / "cuadernos" / leng; dest.mkdir(parents=True, exist_ok=True)
    for f in sorted((RAIZ / "fuentes" / leng).glob("*." + ext)):
        if not f.stem.startswith(solo): continue
        celdas = []
        for bloque in re.split(r"(?m)^(?=# %%)", f.read_text(encoding="utf-8")):
            if not bloque.strip(): continue
            cab, _, cuerpo = bloque.partition("\n"); cuerpo = cuerpo.strip("\n")
            if "[md]" in cab:
                celdas.append(new_markdown_cell("\n".join(re.sub(r"^# ?", "", l) for l in cuerpo.split("\n"))))
            else:
                celdas.append(new_code_cell(cuerpo))
        nb = new_notebook(cells=celdas, metadata={"kernelspec": {"name": kernel, "display_name": nombre, "language": leng}, "language_info": {"name": leng}})
        if "--ejecutar" in sys.argv:
            from nbclient import NotebookClient
            NotebookClient(nb, timeout=600, kernel_name=kernel, resources={"metadata": {"path": str(RAIZ)}}).execute()
            print("OK", leng, f.stem)
        nbformat.write(nb, dest / (f.stem + ".ipynb"))
