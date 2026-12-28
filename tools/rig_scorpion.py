"""Attrezzi per chi ha chele o altro che pende: qui solo come si tengono fuori da terra. I gesti dei tre scorpioni stanno in
rig_scorpion_rock.py, rig_scorpion_magnet.py e rig_scorpion_machine.py."""

import numpy as np

from rig_core import RES, find_line, patches, spread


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


def slivers(parts, src, ink_max, most=90.0):
    """Le fettine di pelle rimaste oltre la riga nera, dove il taglio passa un pixel piu' in la': tornano al vicino di cui sono
    la pelle. most = quanto puo' essere grande una fettina."""
    whole = src[..., 3] > 0.5
    line = whole & find_line(src, whole, ink_max)
    owner = np.full(whole.shape, -1)
    for k, part in enumerate(parts):
        if part.real is not None:
            owner[part.real[..., 3] > 0.5] = k
    for k, part in enumerate(parts):
        if part.real is None:
            continue
        for bit in patches((owner == k) & ~line)[1:]:
            if bit.sum() > most * RES * RES:
                continue
            near = spread(bit, 2.0) & whole & ~line & (owner >= 0) & (owner != k)
            if near.sum() < 4:
                continue
            other = int(np.bincount(owner[near]).argmax())
            wide = spread(bit, 1.0) & (owner == k) & ~line
            owner[wide] = other
            part.real[..., 3] *= ~wide
            parts[other].take_mask(src, wide)
    return parts


def leash(made, roots, most, pivot=(128, 226)):
    """Le chele staccate restano vicine al corpo: quando lui si alza se le porta su, quando si posa per terra restano dove sono
    (li' coprono loro). roots = {zampa: dove e' attaccata}, most = quanti pixel puo' alzarsi senza di loro; di lato il doppio."""
    for clip in made.values():
        t = clip["tracks"]
        n = len(np.asarray(t["body.y"]))
        get = lambda name: np.asarray(t[name], float) if name in t and len(np.asarray(t[name])) == n else np.zeros(n)
        a = np.radians(get("body.giro"))
        tall, wide = 1 + get("body.lungo"), 1 + get("body.largo")
        for foot, (x, y) in roots.items():
            fore, up = (pivot[0] - x) * wide, (pivot[1] - y) * tall
            dx = fore * np.cos(a) + up * np.sin(a) - (pivot[0] - x) + get("body.x")
            dy = -fore * np.sin(a) + up * np.cos(a) - (pivot[1] - y) + get("body.y")
            fx, fy = get(f"{foot}.x"), get(f"{foot}.y")
            off, high = (dx - fx) * 0.5, np.maximum(dy - fy, 0.0)
            gap = np.hypot(off, high)
            pull = np.where(gap > most, 1 - most / np.maximum(gap, 1e-6), 0.0)
            t[f"{foot}.x"], t[f"{foot}.y"] = fx + (dx - fx) * pull, np.maximum(fy + high * pull, 0.0)
    return made
