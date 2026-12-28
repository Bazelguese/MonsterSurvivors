"""Cerca gli scatti: fra un fotogramma e l'altro nessun punto deve saltare."""
import sys, json, numpy as np
n = sys.argv[1]; J = json.load(open("out/%s.json" % n)); prev = None; out = []
for k in sorted(J, key=int):
    a = np.fromfile("out/%s_%05d.bin" % (n, int(k)), "<f4").reshape(-1, 3)[:J[k]["n"]]
    if prev is not None and len(a) == len(prev): d = np.linalg.norm(a - prev, axis=1); out.append((float(d.max()), float(np.median(d)), int(k)))
    prev = a
    if not np.isfinite(a).all() : print("NON FINITO", k)
print(n, "salto massimo:", [(round(d, 2), round(k / 24, 2)) for d, m, k in sorted(out)[-14:]], "sotto terra:", round(min(float(np.fromfile("out/%s_%05d.bin" % (n, int(k)), "<f4").reshape(-1, 3)[:J[k]["n"], 1].min()) for k in list(J)[::12]), 2))
