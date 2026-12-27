"""La coda e le chele degli scorpioni. Il corpo e le zampe sono quelli di chi ne ha sei (rig_bug); qui si aggiunge quello che
fa uno scorpione: la coda si tira indietro, resta un attimo e scatta in avanti sopra la testa, e le chele la accompagnano.

Una tabella sola per tutti e due: per ogni movimento, da -1 (caricato all'indietro) a 1 (il colpo). Quanto valgono i due
estremi lo dice la ricetta, osso per osso."""

import numpy as np

from rig_moves import RATE

STING = {
    "morde": [(0, 0), (0.24, -1), (0.33, -1.1), (0.41, 1), (0.47, 0.82), (0.55, 0.95), (0.72, 0.3), (0.9, -0.1), (1, 0)],
    "piomba": [(0, 0), (0.24, -0.8), (0.42, -1.05), (0.5, 1), (0.6, 0.8), (0.68, 0.9), (0.86, -0.1), (1, 0)],
    "soffia": [(0, 0), (0.2, -1), (0.31, 0.62), (0.4, 0.5), (0.55, 0.6), (0.85, 0), (1, 0)],
    "posa": [(0, 0), (0.18, -0.6), (0.32, 0.85), (0.4, 0.7), (0.55, 0.8), (0.86, 0), (1, 0)],
    "chiama": [(0, 0), (0.1, 0.3), (0.22, -1), (0.31, -0.6), (0.4, -1), (0.49, -0.6), (0.58, -1), (0.67, -0.7), (0.86, 0.12), (1, 0)],
    "incita": [(0, 0), (0.15, 0.35), (0.36, 0.4), (0.46, -0.9), (0.56, -0.3), (0.66, -0.8), (0.86, 0), (1, 0)],
    "colpito": [(0, 0), (0.1, -1), (0.3, 0.4), (0.55, -0.15), (1, 0)],
    "schiva": [(0, 0), (0.2, 0.5), (0.5, -0.3), (1, 0)],
    "balza": [(0, 0.2), (0.15, -0.6), (0.5, 0.4), (0.7, -0.2), (1, 0)],
    "esulta": [(0, 0), (0.15, 0.3), (0.4, -0.9), (0.65, 0.3), (1, 0)],
    "trionfa": [(0, 0), (0.1, 0.3), (0.25, -0.9), (0.42, 0.3), (0.62, -1), (0.8, 0.25), (1, 0)],
    "sussulta": [(0, 0), (0.12, -0.9), (0.4, -0.5), (1, 0)],
}
# Quelli che girano in tondo: (attorno a dove, quanto ondeggia in gradi, quante volte).
ROUND = {"fermo": (0.0, 2.6, 1), "cammina": (0.0, 2.6, 1), "corre": (-0.25, 3.4, 1), "galoppa": (-0.45, 3.4, 1), "stanco": (0.0, 1.4, 1), "teme": (0.42, 0.9, 7), "pronto": (-0.6, 2.4, 1)}
DROOP = {"cade": [(0, 0), (0.12, 0), (0.4, 1.12), (0.54, 0.88), (0.68, 1), (1, 1)], "si_rialza": [(0, 1), (0.16, 1), (0.52, 0.1), (0.7, -0.08), (0.85, 0), (1, 0)], "stanco": [(0, 0.34), (0.5, 0.4), (1, 0.34)]}


def whip(made, bones, sway=1.0, lag=0.014):
    """bones = [(osso, gradi caricato, gradi al colpo, gradi quando cade)], dalla radice alla punta: ogni pezzo parte
    un attimo dopo quello prima."""
    for title, clip in made.items():
        t, n = clip["tracks"], int(round(clip["seconds"] * RATE)) + 1
        u = np.linspace(0, 1, n)
        for i, (bone, cock, strike, fell) in enumerate(bones):
            late = u - lag * i
            if title in ROUND:
                middle, much, times = ROUND[title]
                value = np.full(n, middle * (strike if middle > 0 else -cock)) + sway * much * (1 + 0.25 * i) * np.sin(2 * np.pi * (times * u - 0.13 * i))
            elif title in STING:
                v = np.interp(late, *zip(*STING[title]))
                value = np.where(v > 0, v * strike, -v * cock)
            else:
                value = np.zeros(n)
            if title in DROOP:
                value = value + fell * np.interp(u if clip["loop"] else late, *zip(*DROOP[title]))
            old = np.atleast_1d(np.asarray(t.get(f"{bone}.giro", 0.0), float))
            t[f"{bone}.giro"] = value + np.interp(u, np.linspace(0, 1, len(old)), old)
    return made


def stamp(made, feet, high=10.0, far=7.0, turn=16.0):
    """Le chele che stanno posate a terra (stadio 1): si alzano mentre la coda si carica e battono col colpo."""
    for title in STING:
        clip = made[title]
        t, n = clip["tracks"], int(round(clip["seconds"] * RATE)) + 1
        for foot, share in feet.items():
            v = np.interp(np.linspace(0, 1, n), *zip(*STING[title]))
            for what, value in (("y", high * np.maximum(-v, 0)), ("x", far * v), ("giro", -turn * np.maximum(-v, 0))):
                old = np.atleast_1d(np.asarray(t.get(f"{foot}.{what}", 0.0), float))
                t[f"{foot}.{what}"] = share * value + np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(old)), old)
    return made


def above(made, path, points, arm, low=4.0):
    """La chela che pende non deve finire sotto terra quando il corpo si abbassa: la si alza di quanto serve.
    path = [(osso, perno)] dal corpo alla chela, points = le sue punte piu' basse, arm = gli ossi che la alzano."""
    for clip in made.values():
        t = clip["tracks"]
        n = max(len(np.atleast_1d(np.asarray(t.get(f"{bone}.giro", 0.0)))) for bone, _ in path)
        get = lambda name: np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(v)), v) if (v := np.atleast_1d(np.asarray(t.get(name, 0.0), float))) is not None else 0
        turns = {bone: get(f"{bone}.giro") for bone, _ in path}
        moves = {bone: (get(f"{bone}.x"), get(f"{bone}.y")) for bone, _ in path}

        def lowest(extra):
            deep = np.full(n, 1e9)
            for x, y in points:
                px, py = np.full(n, -float(x)), np.full(n, -float(y))
                for bone, (cx, cy) in reversed(path):
                    a = np.radians(turns[bone] - (extra if bone in arm else 0.0))
                    fore, up = px + cx, py + cy
                    px, py = -cx + fore * np.cos(a) + up * np.sin(a) + moves[bone][0], -cy - fore * np.sin(a) + up * np.cos(a) + moves[bone][1]
                deep = np.minimum(deep, py + 254.0)
            return deep

        small, big = np.zeros(n), np.full(n, 40.0)
        fine = lowest(small) >= -low
        for _ in range(12):
            half = (small + big) / 2
            ok = lowest(half) >= -low
            small, big = np.where(ok, small, half), np.where(ok, half, big)
        lift = np.where(fine, 0.0, big)
        for bone in arm:
            t[f"{bone}.giro"] = turns[bone] - lift
    return made
