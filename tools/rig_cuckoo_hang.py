"""Quello che al cuculo pende: i filamenti del becco. Non hanno gesti scritti: ogni osso e' un piccolo pendolo appeso a quello prima, cosi'
seguono la testa in ritardo, uno dopo l'altro, e finiscono di oscillare dopo di lei. E le penne che, abbassandosi, non raschiano per terra."""

import numpy as np

from rig_moves import RATE


def place(t, bones, name, point, n):
    """Dove finisce un punto del disegno portato da un osso (pixel, y in giu'), e di quanto e' girato l'osso in tutto. Come fa il corpo nel
    gioco: lo spostamento di un osso vale rispetto allo schermo, non a chi lo porta."""
    get = lambda key: np.asarray(t[key], float) if key in t else np.zeros(n)
    wide = lambda bone: 1 - 0.4 * get(f"{bone}.lungo") + get(f"{bone}.largo")
    chain = [name]
    while bones[chain[0]][0] is not None:
        chain.insert(0, bones[chain[0]][0])
    x, y, whole = np.zeros(n), np.zeros(n), np.zeros(n)
    last, sx, sy = (0.0, 0.0), 1.0, 1.0
    for bone in chain + [None]:
        a = point if bone is None else bones[bone][1]
        dx, dy, g = (a[0] - last[0]) * sx, (a[1] - last[1]) * sy, np.radians(whole)
        x, y = x + dx * np.cos(g) + dy * np.sin(g), y - dx * np.sin(g) + dy * np.cos(g)
        if bone is not None:
            x, y, whole = x - get(f"{bone}.x"), y - get(f"{bone}.y"), whole + get(f"{bone}.giro")
            last, sx, sy = a, wide(bone), 1 + get(f"{bone}.lungo")
    return x, y, whole


def screened(clip, bones, names):
    """Gli spostamenti scritti rispetto a chi porta l'osso (la mandibola contro il becco, la pupilla nell'occhio) girati per lo schermo."""
    t = clip["tracks"]
    n = len(t["body.y"])
    at = table(bones)
    for name in names:
        if f"{name}.x" in t or f"{name}.y" in t:
            up = at[name][0]
            g = np.radians(place(t, at, up, at[up][1], n)[2])
            x, y = np.asarray(t.get(f"{name}.x", np.zeros(n)), float), np.asarray(t.get(f"{name}.y", np.zeros(n)), float)
            t[f"{name}.x"], t[f"{name}.y"] = x * np.cos(g) + y * np.sin(g), y * np.cos(g) - x * np.sin(g)


def table(bones):
    return {b[0]: (b[1], np.array(b[2], float), np.array(b[3], float)) for b in bones}


def hang(clip, bones, chain, start=None, target=None, end=True, speed=11.0, drive=0.5, long=60.0, most=95.0, floor=249.0):
    """I pendoli di un filamento. start = gli angoli da cui parte (chi si rialza); target = verso dove pende (0 = in giu', una riga gia'
    fatta); end = alla fine torna com'e' nel disegno. Torna gli angoli finali."""
    t, loop = clip["tracks"], clip["loop"]
    n = len(t["body.y"])
    at = table(bones)
    x, y, whole = place(t, at, at[chain[0]][0], at[chain[0]][1], n)
    goal = np.zeros(n) if target is None else target
    m = n - 1
    turns = 4 if loop else 1
    push = np.zeros(n)
    push[1:-1] = (x[2:] - 2 * x[1:-1] + x[:-2]) * RATE * RATE
    if loop:
        push[0] = push[-1] = (x[1] - 2 * x[0] + x[-2]) * RATE * RATE
    push = np.convolve(np.pad(push, 2, mode="edge"), np.array([1, 2, 3, 2, 1]) / 9.0, "valid")
    a = np.array(start if start is not None else np.zeros(len(chain)), float)
    v = np.zeros(len(chain))
    out = np.zeros((n, len(chain)))
    steps = 6
    dt = 1.0 / RATE / steps
    for turn in range(turns):
        for k in range(n if turn == turns - 1 else m):
            out[k] = a
            for _ in range(steps):
                before = 0.3 * whole[k]
                for i in range(len(chain)):
                    w = speed * (1 - 0.1 * i)
                    rest = goal[k] + (before if i == 0 else 0.62 * (before - goal[k]))
                    force = -w * w * (a[i] - rest) - 2 * 0.3 * w * v[i] - np.degrees(np.clip(drive * push[k] / long, -90, 90)) * (0.7 + 0.15 * i)
                    v[i] += force * dt
                    before = a[i]
                a += v * dt
                over = np.abs(a - goal[k]) > most
                a = np.where(over, goal[k] + np.sign(a - goal[k]) * most, a)
                v = np.where(over, 0.0, v)
    if not loop and end:
        fade = np.clip((n - 1 - np.arange(n)) / (0.22 * RATE), 0, 1)
        out *= (fade * fade * (3 - 2 * fade))[:, None]
    if loop:
        out[-1] = out[0]
    # Dove toccherebbe terra ci si appoggia: il pezzo che non ci sta si piega di lato e resta steso.
    px, py = x.copy(), y.copy()
    for i, name in enumerate(chain):
        way = at[name][2] - at[name][1]
        long_, base = np.hypot(*way), np.degrees(np.arctan2(way[0], way[1]))      # 0 = dritto in giu', piu' = verso destra
        lean = base + out[:, i]
        room = np.clip((floor - py) / long_, -0.2, 1.0)
        least = np.degrees(np.arccos(room))
        side = np.where(lean > 35, 1.0, -1.0)
        lean = np.where(np.abs(lean) < least, side * least, lean)
        out[:, i] = lean - base
        px, py = px + long_ * np.sin(np.radians(lean)), py + long_ * np.cos(np.radians(lean))
    wide = np.pad(out, ((3, 3), (0, 0)), mode="edge") if not loop else np.concatenate([out[-4:-1], out, out[1:4]])
    out = sum(wide[k:k + n] * share for k, share in enumerate((1, 2, 3, 4, 3, 2, 1))) / 16.0
    before = whole
    for i, name in enumerate(chain):
        t[f"{name}.giro"] = t.get(f"{name}.giro", 0.0) + out[:, i] - before
        before = out[:, i]
    return out[-1].copy()


def clear(clip, bones, tips, turner, way, floor=251.0, most=80.0):
    """Le punte (osso, punto) che finirebbero sotto terra: turner le alza quanto serve, un passo morbido."""
    t = clip["tracks"]
    n = len(t["body.y"])
    at = table(bones)
    base = np.asarray(t.get(f"{turner}.giro", np.zeros(n)), float)
    extra = np.zeros(n)
    for _ in range(14):
        t[f"{turner}.giro"] = base + way * extra
        low = np.max([place(t, at, name, p, n)[1] for name, p in tips], 0)
        extra = np.clip(extra + np.degrees(np.maximum(low - floor, 0) / 90.0), 0, most)
    pad = lambda v, k: np.pad(v, k, mode="wrap") if clip["loop"] else np.pad(v, k, mode="edge")
    wide = np.max(np.stack([np.roll(pad(extra, 3), k)[3:-3] for k in (-2, -1, 0, 1, 2)]), 0)
    t[f"{turner}.giro"] = base + way * np.convolve(pad(wide, 2), np.ones(5) / 5, "valid")


def tread(clip, bones, foot, corners, floor=252.0):
    """Un piede che si gira (dita in giu', gamba distesa indietro) si alza quanto basta perche' le dita non entrino nel terreno."""
    t = clip["tracks"]
    a = table(bones)[foot][1]
    g = np.radians(np.asarray(t.get(f"{foot[:-1]}.giro", 0.0), float))
    low = np.max([a[1] - (x - a[0]) * np.sin(g) + (y - a[1]) * np.cos(g) for x, y in corners], 0)
    t[f"{foot[:-1]}.y"] = np.maximum(t[f"{foot[:-1]}.y"], low - floor)
