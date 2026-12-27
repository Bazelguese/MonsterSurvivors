"""Chi si muove come chi: confronta i movimenti dei mostri con lo scheletro (data/rig/) e dice quanti dei 21 momenti di ognuno
sono, a meno della grandezza, gli stessi di un mostro di un'altra linea. Serve a trovare le animazioni prese in prestito
(Davide, 2026-12-27: "devono rispecchiare il mostro"). Guarda solo corpo e testa: zampe, code e ali possono essere sue lo
stesso, quindi il numero dice dove andare a guardare, non se un mostro e' bello o brutto.

    python3 -B tools/rig_twins.py            tutti
    python3 -B tools/rig_twins.py tasso      solo una linea"""

import glob
import os
import re
import sys

import numpy as np

SAME = 0.95      # quanto due curve devono assomigliarsi (1 = identiche)
WATCHED = ("body.y", "body.giro", "body.x", "head.giro")
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "rig")


def line(name):
    return re.sub(r"_\d$", "", name)


def read(path):
    """{momento: {traccia: valori}} di uno scheletro."""
    text = open(path, encoding="utf-8").read()
    at = text.index("roles = {")
    roles = dict(re.findall(r'"(\w+)": "(\w+)"', text[at:text.index("}", at)]))
    clips = {}
    for clip in re.finditer(r'"(\w+)": \{"seconds": [\d.]+, .*?"tracks": \{(.*?)\}\}', text[text.index("\nclips = {"):]):
        clips[clip[1]] = {track: np.array([float(v) for v in values.split(",")]) for track, values in re.findall(r'"([\w.]+)": PackedFloat32Array\(([^)]*)\)', clip[2]) if track in WATCHED}
    return {role: clips[clip] for role, clip in roles.items() if clip in clips}


def likeness(a, b):
    found = []
    even = np.linspace(0, 1, 60)
    for track in WATCHED:
        if track in a and track in b:
            x, y = (np.interp(even, np.linspace(0, 1, len(v)), v) for v in (a[track], b[track]))
            x, y = x - x.mean(), y - y.mean()
            if x.std() > 0.2 and y.std() > 0.2:
                found.append((x * y).mean() / x.std() / y.std())
    return float(np.mean(found)) if found else 0.0


def main():
    all_of = {os.path.basename(path)[:-5]: read(path) for path in sorted(glob.glob(os.path.join(ROOT, "*.tres")))}
    asked = sys.argv[1:]
    for name, moves in all_of.items():
        if asked and not any(name.startswith(word) for word in asked):
            continue
        twins = {}
        borrowed = 0
        for role, move in moves.items():
            like = [other for other, theirs in all_of.items() if line(other) != line(name) and role in theirs and likeness(move, theirs[role]) > SAME]
            borrowed += bool(like)
            for other in like:
                twins[other] = twins.get(other, 0) + 1
        nearest = sorted(twins.items(), key=lambda pair: -pair[1])[:3]
        print(f"{name:20s} in comune {borrowed:2d} su {len(moves)}   " + ", ".join(f"{other} ({many})" for other, many in nearest))


if __name__ == "__main__":
    main()
