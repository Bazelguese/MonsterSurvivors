"""Attrezzi per chi ha chele o altro che pende: qui solo come si tengono fuori da terra. I gesti dei tre scorpioni stanno in
rig_scorpion_rock.py, rig_scorpion_magnet.py e rig_scorpion_machine.py."""

import numpy as np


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
