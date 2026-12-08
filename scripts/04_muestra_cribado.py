"""Prepara, a partir de datos/corpus_limpio.csv, la muestra de 120 registros para practicar el cribado
y el archivo para ASReview. Uso: python scripts/04_muestra_cribado.py"""
import csv, pathlib, random

D = pathlib.Path(__file__).resolve().parent.parent / "datos"
filas = list(csv.DictReader(open(D / "corpus_limpio.csv", encoding="utf-8-sig")))
muestra = random.Random(2026).sample(sorted(filas, key=lambda f: f["id"]), 120)

with open(D / "muestra_ids.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f); w.writerow(["id"]); w.writerows([[i] for i in sorted(m["id"] for m in muestra)])
with open(D / "muestra_cribado.csv", "w", newline="", encoding="utf-8-sig") as f:
    w = csv.DictWriter(f, fieldnames=["id", "titulo", "anio", "resumen", "decision", "motivo"]); w.writeheader()
    w.writerows([{**{k: m[k] for k in ("id", "titulo", "anio", "resumen")}, "decision": "", "motivo": ""} for m in muestra])
with open(D / "para_asreview.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f); w.writerow(["title", "abstract", "doi", "id"])
    w.writerows([[m["titulo"], m["resumen"], m["doi"], m["id"]] for m in filas])
print(len(filas), "registros;", len(muestra), "en la muestra")
