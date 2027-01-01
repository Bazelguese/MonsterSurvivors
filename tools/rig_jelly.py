"""I movimenti di chi galleggia con una campana e dei tentacoli (medusa, stadi 2 e 3).

Ossa: body, bell (la campana), rim1..rim4 (i lembi: sinistra, sotto a sinistra, sotto a destra,
destra), horn1 e horn2 (le punte di sopra, chi le ha), eye, lid, e i tentacoli, tre ossa l'uno
(nome + a, b, c). Fermo, nuoto, frustata e colpito sono scritti osso per osso; gli altri dicono
solo poche cose (act): dove va il corpo, quanto si chiude la campana, dove vanno i tentacoli."""

import numpy as np

import rig_moods

from rig_core import RES, Part, creep
from rig_moves import MOODS, RATE, cycle, keys, wave

ROLES = {"stand": "fermo", "go": "nuota", "run": "nuota", "hit": "frusta", "leap": "avvolge", "cast": "sguardo", "place": "posa",
         "call": "chiama", "help": "sboccia", "hurt": "colpito", "dodge": "schiva", "hop": "balza", "fall": "cade", "rise": "si_rialza", **MOODS, "gallop": "guizza"}
HOVER = 16.0         # quanto sta sospesa da terra, in pixel del disegno


def clean_eye(src, globe, iris, dark=0.8):
    """Il buco dell'occhio e l'iride senza fili degli altri: lo scuro lungo l'orlo del buco e' della campana, e
    quello attaccato all'iride e' dell'iride. Se restasse al bianco, si vedrebbe appena l'occhio si muove o si chiude."""
    dim = globe & ~iris & (src[..., 2] < dark)
    edge = creep(~globe, dim, 10 * RES) & dim
    # Il filo chiaro appena fuori dal buco invece e' ancora occhio.
    pale = creep(globe & ~edge, (src[..., 2] > 0.86) & (src[..., 1] > 0.55) & (src[..., 1] < 0.8), 2 * RES)
    return (globe & ~edge) | pale, creep(iris, dim & ~edge, 4 * RES)


def lids(block, ink, shape, middle, line, droop, wide, upper, lower, edge, crease):
    """Le due palpebre: quella di sopra scende, quella di sotto sale, e si incontrano su una linea quasi dritta coi
    capi appena in giu'. Con una sola che scendeva, l'orlo tondo sembrava un sorriso.
    shape = l'occhio, middle = il suo centro, line = a che altezza si chiude, wide = meta' larghezza della linea."""
    cx, cy = middle
    at = lambda x: line + droop * np.clip((x - cx) / wide, -1.2, 1.2) ** 2
    small = [(cx + (x - cx) * 0.9, cy + (y - cy) * 0.88) for x, y in shape]
    above = lambda points, more=0.0: [(x, min(y, at(x) + more)) for x, y in points]
    under = lambda points, more=0.0: [(x, max(y, at(x) + more)) for x, y in points]
    low, top = Part("lid_low", ["lid_low"], block, ink), Part("lid", ["lid"], block, ink)
    low.fill(under(shape, -7.0), edge)
    low.fill(under(small, -7.0), lower)
    top.fill(above(shape), edge)
    top.fill(above(small), upper)
    # La piega della palpebra, larga e chiara: dice che li' sotto c'e' un occhio.
    top.stroke([(cx + u * wide * 0.62, cy - (line - cy) - (cy - min(y for _, y in shape)) * 0.42 + 7.0 * u * u) for u in np.linspace(-1, 1, 15)], 4.0, crease)
    top.stroke([(cx + u * wide, at(cx + u * wide) - 1.5) for u in np.linspace(-1, 1, 25)], 5.5, ink)
    return [low, top]


def pair(clips, head="bell"):
    """Quanto si chiude ognuna: quella di sopra per prima, quella di sotto la raggiunge alla fine."""
    for clip in clips.values():
        t = clip["tracks"]
        if "lid.lungo" not in t:
            continue
        shut = np.clip(np.asarray(t["lid.lungo"]), 0.0, 1.0)
        # Le palpebre si schiacciano con la testa che le porta, se no la riga scivola sotto l'orlo dell'occhio.
        flat = np.minimum(1.0 + np.asarray(t.get(f"{head}.lungo", 0.0)), 1.0)
        t["lid.lungo"], t["lid_low.lungo"] = flat * (1.0 - (1.0 - shut) ** 1.7), flat * shut ** 1.8
        if "lid.largo" in t:
            t["lid_low.largo"] = np.asarray(t["lid.largo"])
        if "lid.x" in t:
            t["lid_low.x"] = np.asarray(t["lid.x"])
    return clips


def arms(order, a, b, c):
    """Le tracce dei tentacoli: tre funzioni (numero, posto da 0 a 1 da sinistra) -> valori."""
    t = {}
    for at, name in enumerate(order):
        place = at / (len(order) - 1)
        for bone, f in zip("abc", (a, b, c)):
            t[f"{name}{bone}.giro"] = f(at, place)
    return t


def pulse(p):
    """La spinta della campana: si chiude in fretta, si riapre piano."""
    return np.sin(np.pi * min(p / 0.36, 1.0)) if p < 0.36 else -0.45 * np.sin(np.pi * (p - 0.36) / 0.64)


def beat(s, amount, late=0.0, times=1, middle=0.0):
    return cycle(s, lambda p: middle + amount * pulse((p * times - late) % 1.0))


def idle(order):
    s = 3.2
    k = lambda *p: keys(s, p)
    c = lambda f: cycle(s, f)
    blink = k((0, 0), (1.98, 0), (2.06, 1), (2.12, 1), (2.26, 0), (2.9, 0), (2.97, 1), (3.0, 1), (3.1, 0), (s, 0))
    t = {
        "body.y": c(wave(2.5, 0.3, 2)), "body.giro": c(wave(1.6, 0.1, 1)),
        "bell.lungo": beat(s, 0.030, 0.0, 2), "bell.largo": beat(s, -0.030, 0.0, 2),
        "rim1.giro": beat(s, 7, 0.06, 2), "rim4.giro": beat(s, -7, 0.06, 2), "rim2.giro": beat(s, 6, 0.1, 2), "rim3.giro": beat(s, -6, 0.1, 2),
        # Guarda indietro, poi in su, poi torna davanti; e sbatte la palpebra.
        "eye.x": k((0, 0), (0.7, 0), (0.82, -23), (1.35, -23), (1.46, -12), (1.9, -12), (2.1, 4), (2.7, 4), (2.9, 0), (s, 0)),
        "eye.y": k((0, 0), (0.7, 0), (0.82, 2), (1.35, 2), (1.46, 9), (1.9, 9), (2.1, -2), (2.7, -2), (2.9, 0), (s, 0)),
        "lid.lungo": blink,
    }
    t.update(arms(order, lambda i, u: c(wave(3.5, u * 0.5, 1)), lambda i, u: c(wave(6.5, u * 0.5 + 0.14, 1)), lambda i, u: c(wave(10.0, u * 0.5 + 0.28, 1))))
    return {"seconds": s, "loop": True, "tracks": t}


def swim(order):
    """A ogni spinta la campana si stringe, il corpo sale in avanti e i tentacoli si stirano dietro."""
    s = 1.0
    t = {
        "body.y": beat(s, 9, 0.10, 1, 1.0), "body.x": beat(s, 5, 0.08), "body.giro": beat(s, 5, 0.05, 1, 13.0),
        "bell.lungo": beat(s, 0.11, 0.0), "bell.largo": beat(s, -0.10, 0.0),
        "rim1.giro": beat(s, 20, 0.05), "rim4.giro": beat(s, -20, 0.05), "rim2.giro": beat(s, 17, 0.09), "rim3.giro": beat(s, -17, 0.09),
        "eye.x": cycle(s, lambda p: 4.0), "eye.y": cycle(s, lambda p: -3.0),
    }
    t.update(arms(order, lambda i, u: beat(s, 9 - 13 * u, 0.12, 1, 14 - 10 * u), lambda i, u: beat(s, 13 - 15 * u, 0.22, 1, 12 - 9 * u), lambda i, u: beat(s, 17 - 14 * u, 0.33, 1, 8 - 5 * u)))
    return {"seconds": s, "loop": True, "stride": 62.0, "tracks": t}


def hunt(order):
    """Da elite, che va a 1,6 unita' al secondo grande 2,8 (146 pixel del disegno): una spinta sola, enorme, e poi scivola con la campana
    spalancata e l'occhio che non ti lascia; i tentacoli davanti si allungano a cercare, quelli dietro arrivano dopo."""
    s = 1.35
    t = {
        "body.y": beat(s, 15, 0.12, 1, 2.0), "body.x": beat(s, 9, 0.1), "body.giro": beat(s, 6, 0.06, 1, 6.0),
        "bell.lungo": beat(s, 0.15, 0.0), "bell.largo": beat(s, -0.13, 0.0),
        "rim1.giro": beat(s, 26, 0.05), "rim4.giro": beat(s, -26, 0.05), "rim2.giro": beat(s, 21, 0.09), "rim3.giro": beat(s, -21, 0.09),
        "eye.x": cycle(s, lambda p: -9.0), "eye.y": beat(s, -4.0, 0.12, 1, -3.0), "lid.lungo": cycle(s, lambda p: 0.2),
    }
    t.update(arms(order, lambda i, u: beat(s, 16 - 22 * u, 0.14, 1, -6 + 12 * u), lambda i, u: beat(s, 22 - 24 * u, 0.25, 1, -9 + 16 * u), lambda i, u: beat(s, 28 - 24 * u, 0.37, 1, -12 + 17 * u)))
    return {"seconds": s, "loop": True, "stride": 197.5, "tracks": t}


def flutter(order):
    """Il nuoto di chi ha appena imparato: una spinta forte e subito una piccola, e la stella che dondola."""
    s = 1.0

    def kick(p):
        if p < 0.28:
            return np.sin(np.pi * p / 0.28)
        if p < 0.46:
            return -0.5 * np.sin(np.pi * (p - 0.28) / 0.18)
        return 0.55 * np.sin(np.pi * (p - 0.46) / 0.2) if p < 0.66 else -0.35 * np.sin(np.pi * (p - 0.66) / 0.34)
    go = lambda much, after=0.0, middle=0.0: cycle(s, lambda p: middle + much * kick((p - after) % 1.0))
    t = {
        "body.y": go(9, 0.10, 1.0), "body.x": go(4, 0.08), "body.giro": cycle(s, lambda p: 9.0 + 5.0 * kick((p - 0.05) % 1.0) + 4.0 * np.sin(2 * np.pi * (p - 0.2))),
        "bell.lungo": go(0.10), "bell.largo": go(-0.10), "horn1.giro": go(-13, 0.04), "horn2.giro": go(13, 0.04),
        "rim1.giro": go(24, 0.04), "rim4.giro": go(-24, 0.04), "rim2.giro": go(20, 0.07), "rim3.giro": go(-20, 0.07),
        "eye.x": cycle(s, lambda p: 4.0), "eye.y": cycle(s, lambda p: -2.0 + 2.0 * np.sin(2 * np.pi * p)),
    }
    t.update(arms(order, lambda i, u: go(10 - 14 * u, 0.10, 14 - 10 * u), lambda i, u: go(14 - 16 * u, 0.17, 12 - 9 * u), lambda i, u: go(17 - 14 * u, 0.25, 8 - 5 * u)))
    return {"seconds": s, "loop": True, "stride": 62.0, "tracks": t}


def dart(order):
    """Il nuoto della partita: tutta inclinata, spinte corte e fitte, i tentacoli stirati dietro."""
    clip = swim(order)
    s, t = 0.6, clip["tracks"]
    n = int(round(s * RATE)) + 1
    for name, values in t.items():
        t[name] = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(values)), values)
    t["body.giro"] = t["body.giro"] * 0.8 + 17.0
    for name in t:
        if name[:-6] in [f"{arm}{bone}" for arm in order for bone in "abc"]:
            t[name] = t[name] * 0.75 + 9.0
    return {"seconds": s, "loop": True, "stride": 470.0, "tracks": t}


def lash(order):
    """Si tira su e indietro coi tentacoli arrotolati, l'occhio si stringe, poi frusta in avanti due volte."""
    s = 1.4
    k = lambda *p: keys(s, p)
    t = {
        "body.x": k((0, 0), (0.32, -15), (0.44, -17), (0.56, 12), (0.9, 8), (1.2, -2), (s, 0)),
        "body.y": k((0, 0), (0.32, 13), (0.44, 15), (0.56, -4), (0.72, 5), (0.82, -2), (1.2, 2), (s, 0)),
        "body.giro": k((0, 0), (0.34, -13), (0.44, -15), (0.56, 15), (0.7, 4), (0.8, 15), (1.2, -2), (s, 0)),
        "bell.lungo": k((0, 0), (0.4, -0.08), (0.52, 0.16), (0.62, -0.04), (0.8, 0.08), (1.1, 0), (s, 0)),
        "bell.largo": k((0, 0), (0.4, 0.08), (0.52, -0.12), (0.62, 0.04), (0.8, -0.06), (1.1, 0), (s, 0)),
        "rim1.giro": k((0, 0), (0.4, -16), (0.55, 18), (0.7, -4), (0.82, 14), (1.1, 0), (s, 0)), "rim4.giro": k((0, 0), (0.4, 12), (0.55, -22), (0.7, 4), (0.82, -14), (1.1, 0), (s, 0)),
        "rim2.giro": k((0, 0), (0.4, 10), (0.56, -18), (0.7, 2), (0.82, -14), (1.1, 0), (s, 0)), "rim3.giro": k((0, 0), (0.4, 10), (0.56, -20), (0.7, 2), (0.82, -14), (1.1, 0), (s, 0)),
        "eye.x": k((0, 0), (0.2, 5), (1.0, 5), (1.2, 0), (s, 0)), "eye.y": k((0, 0), (0.2, -4), (1.0, -4), (1.2, 0), (s, 0)),
        "lid.lungo": k((0, 0), (0.18, 0.36), (0.46, 0.38), (0.56, 0.1), (0.7, 0.3), (0.95, 0.25), (1.15, 0), (s, 0)),
    }

    def whip(back, front, late):
        def f(i, u):
            d = late + 0.012 * (i % 3)
            # Quelli dietro devono fare piu' strada per arrivare davanti.
            more = 1.0 + 0.55 * u
            return k((0, 0), (0.3 + d, back), (0.42 + d * 0.5, back * 1.1), (0.55 + d, -front * more), (0.69 + d, -front * more * 0.35), (0.81 + d, -front * more * 0.9), (1.14 + d, 5), (s, 0))
        return f
    t.update(arms(order, whip(16, 26, 0.0), whip(24, 24, 0.025), whip(30, 22, 0.05)))
    return {"seconds": s, "loop": False, "beats": (0.44, 0.56, 0.94, 1.28), "tracks": t}


def slap(order):
    """La stella si chiude a pugno, si butta avanti e si spalanca in faccia al bersaglio con tutte le punte; poi un altro schiaffo piu' piccolo."""
    return act(order, 1.4, (0.44, 0.56, 0.94, 1.28),
               x=[(0, 0), (0.3, -14), (0.44, -17), (0.56, 15), (0.68, 6), (0.81, 14), (0.98, 6), (1.24, -1), (1.4, 0)],
               y=[(0, 0), (0.3, 7), (0.44, 9), (0.5, 12), (0.57, 1), (0.69, 8), (0.82, 0), (1.0, 5), (1.24, 0), (1.4, 0)],
               turn=[(0, 0), (0.3, -20), (0.44, -25), (0.56, 20), (0.69, 2), (0.81, 17), (1.0, 5), (1.22, -3), (1.4, 0)],
               close=[(0, 0), (0.12, -0.4), (0.32, 1.15), (0.46, 1.35), (0.56, -1.5), (0.7, 0.75), (0.81, -1.1), (1.0, 0.35), (1.2, -0.15), (1.4, 0)],
               sweep=[(0, 0), (0.32, -22), (0.46, -28), (0.6, 34), (0.72, 4), (0.85, 26), (1.08, -8), (1.4, 0)],
               flare=[(0, 0), (0.32, -22), (0.46, -26), (0.6, 44), (0.73, -8), (0.85, 32), (1.08, -6), (1.4, 0)],
               lid=[(0, 0), (0.18, 0.4), (0.44, 0.45), (0.54, 0), (0.64, 0.25), (0.9, 0.2), (1.12, 0), (1.4, 0)],
               eye_x=[(0, 0), (0.2, 5), (1.0, 5), (1.2, 0), (1.4, 0)], eye_y=[(0, 0), (0.2, -3), (1.0, -3), (1.2, 0), (1.4, 0)])


def hurt(order):
    s = 0.7
    k = lambda *p: keys(s, p)
    t = {
        "body.x": k((0, 0), (0.07, -12), (0.25, -8), (0.5, 1), (s, 0)), "body.y": k((0, 0), (0.08, -7), (0.24, 5), (0.45, -1), (s, 0)),
        "body.giro": k((0, 0), (0.07, -12), (0.25, 4), (0.45, -2), (s, 0)),
        "bell.lungo": k((0, 0), (0.06, -0.17), (0.17, 0.13), (0.3, -0.06), (0.44, 0.03), (s, 0)), "bell.largo": k((0, 0), (0.06, 0.13), (0.17, -0.10), (0.3, 0.05), (0.44, -0.02), (s, 0)),
        "rim1.giro": k((0, 0), (0.06, -24), (0.2, 14), (0.36, -6), (s, 0)), "rim4.giro": k((0, 0), (0.06, 24), (0.2, -14), (0.36, 6), (s, 0)),
        "rim2.giro": k((0, 0), (0.07, -16), (0.22, 12), (0.4, -4), (s, 0)), "rim3.giro": k((0, 0), (0.07, 16), (0.22, -12), (0.4, 4), (s, 0)),
        "eye.x": k((0, 0), (0.05, -10), (0.12, 5), (0.2, -6), (0.3, 0), (s, 0)), "lid.lungo": k((0, 0), (0.05, 0.95), (0.3, 0.95), (0.44, 0), (s, 0)),
    }
    flare = lambda much, late: lambda i, u: k((0, 0), (0.07 + late, much * (2 * u - 1) * 1.3 - 4), (0.24 + late, -much * (2 * u - 1) * 0.6), (0.42 + late, 3), (s, 0))
    t.update(arms(order, flare(20, 0.0), flare(24, 0.02), flare(26, 0.045)))
    return {"seconds": s, "loop": False, "tracks": t}


def late(values, seconds):
    """La stessa curva, un po' dopo."""
    at = np.arange(len(values)) / RATE
    return np.interp(at - seconds, at, values)


def act(order, s, beats, x, y, turn, close, sweep, flare, lid, eye_x=None, eye_y=None, stare=None, shiver=0.0, lie=None):
    """Un movimento detto in grande. close = la campana (1 stretta, -1 spalancata), sweep = i tentacoli
    in avanti (gradi), flare = i tentacoli in fuori (gradi), stare = l'occhio che si ingrandisce,
    lie = quanto i tentacoli sono stesi a terra: quelli in mezzo vengono verso chi guarda, quindi piu' corti."""
    k = lambda points: keys(s, points)
    c, go, out = k(close), k(sweep), k(flare)
    t = {"body.x": k(x), "body.y": k(y), "body.giro": k(turn), "bell.lungo": 0.11 * c, "bell.largo": -0.10 * c, "lid.lungo": k(lid)}
    for name, much, after in (("rim1", 19, 0.03), ("rim2", 15, 0.05), ("rim3", -15, 0.05), ("rim4", -19, 0.03), ("horn1", -10, 0.02), ("horn2", 10, 0.02)):
        t[f"{name}.giro"] = much * late(c, after)
    for name in ("horn1", "horn2"):
        t[f"{name}.lungo"] = -0.14 * late(c, 0.02)
    for name, points in (("eye.x", eye_x), ("eye.y", eye_y)):
        if points is not None:
            t[name] = k(points)
    if stare is not None:
        t["eye.lungo"] = k(stare)
        t["eye.largo"] = 1.4 * t["eye.lungo"]
    at = np.arange(len(c)) / RATE
    seg = lambda share, spread, after: lambda i, u: (-share * late(go, after + 0.01 * (i % 3)) + spread * (2 * u - 1) * late(out, after)
                                                     + shiver * share * np.sin(2 * np.pi * (at * 7.0 + i * 0.37 - after * 6)) * np.minimum(np.abs(late(out, after)) / 20.0, 1.0))
    t.update(arms(order, seg(0.5, 0.6, 0.02), seg(0.6, 0.35, 0.06), seg(0.7, 0.3, 0.10)))
    if lie:
        flat = k(lie)
        for i, name in enumerate(order):
            u = 2 * i / (len(order) - 1) - 1
            side = 1 if u >= 0 else -1
            for bone, turn_, short in (("a", 34, 0.62), ("b", 26, 0.5), ("c", 10, 0.3)):
                t[f"{name}{bone}.giro"] = t[f"{name}{bone}.giro"] + side * turn_ * (1 - 0.45 * abs(u)) * flat
                t[f"{name}{bone}.lungo"] = -short * (1 - 0.35 * abs(u)) * flat
    return {"seconds": s, "loop": False, "beats": beats, "tracks": t}


def engulf(order):
    """Le arriva sopra coi tentacoli dietro, li spalanca, glieli chiude addosso e stringe."""
    return act(order, 1.4, (0.3, 0.68, 0.88, 1.18),
               x=[(0, 0), (0.28, -9), (0.45, 4), (0.68, 10), (0.88, 8), (1.15, 0), (1.4, 0)],
               y=[(0, 0), (0.26, -12), (0.3, -12), (0.42, 10), (0.6, 8), (0.7, -6), (0.78, -2), (0.88, -5), (1.05, 8), (1.4, 0)],
               turn=[(0, 0), (0.28, -6), (0.42, 14), (0.58, 4), (0.68, 20), (0.88, 16), (1.1, -5), (1.4, 0)],
               close=[(0, 0), (0.26, -0.9), (0.3, -0.9), (0.4, 1.2), (0.52, 0.5), (0.63, -1.1), (0.72, 1.0), (0.79, 0.4), (0.86, 1.0), (1.02, -0.6), (1.2, 0.3), (1.4, 0)],
               sweep=[(0, 0), (0.28, 8), (0.44, -34), (0.56, -10), (0.66, 40), (0.74, 30), (0.88, 30), (1.05, -14), (1.4, 0)],
               flare=[(0, 0), (0.28, 18), (0.42, -26), (0.52, 0), (0.63, 62), (0.73, -34), (0.79, -20), (0.86, -34), (1.02, 18), (1.4, 0)],
               lid=[(0, 0), (0.24, 0.35), (0.55, 0.1), (0.64, 0), (0.74, 0.5), (0.88, 0.4), (1.05, 0), (1.4, 0)],
               eye_x=[(0, 0), (0.25, 6), (0.9, 6), (1.15, 0), (1.4, 0)], eye_y=[(0, 0), (0.25, 2), (0.5, -6), (0.9, -6), (1.15, 0), (1.4, 0)])


def gaze(order):
    """L'occhio si stringe, poi si spalanca di colpo: il tiro parte da li'."""
    shake = [(0.36 + 0.05 * i, 2.0 if i % 2 else -2.0) for i in range(6)]
    return act(order, 1.15, (0.24, 0.34, 0.5, 0.95),
               x=[(0, 0), (0.22, -9), (0.34, 7), (0.62, 3), (0.95, 0), (1.15, 0)], y=[(0, 0), (0.22, -5), (0.34, 6), (0.62, 4), (0.95, 0), (1.15, 0)],
               turn=[(0, 0), (0.22, -9), (0.34, 6), *[(at, 4 + v) for at, v in shake], (0.95, -1), (1.15, 0)],
               close=[(0, 0), (0.22, 1.0), (0.27, 1.0), (0.35, -1.0), (0.6, -0.7), (0.8, 0.4), (1.0, -0.1), (1.15, 0)],
               sweep=[(0, 0), (0.22, 16), (0.36, -34), (0.6, -24), (0.85, 8), (1.15, 0)], flare=[(0, 0), (0.22, -22), (0.37, 30), (0.6, 22), (0.85, -4), (1.15, 0)],
               lid=[(0, 0), (0.12, 0.62), (0.26, 0.68), (0.33, 0), (0.7, 0), (0.78, 0.9), (0.84, 0.9), (0.95, 0), (1.15, 0)],
               eye_x=[(0, 0), (0.2, 7), (0.7, 7), (0.95, 0), (1.15, 0)], stare=[(0, 0), (0.24, -0.12), (0.34, 0.13), (0.62, 0.10), (0.85, 0), (1.15, 0)], shiver=5.0)


def lay(order):
    """Si china in avanti e coi tentacoli davanti posa qualcosa a terra."""
    return act(order, 1.15, (0.24, 0.34, 0.5, 0.95),
               x=[(0, 0), (0.22, -5), (0.34, 9), (0.64, 8), (0.95, 0), (1.15, 0)], y=[(0, 0), (0.22, 10), (0.35, -6), (0.64, -4), (0.95, 1), (1.15, 0)],
               turn=[(0, 0), (0.22, -10), (0.35, 14), (0.64, 12), (0.95, -2), (1.15, 0)], close=[(0, 0), (0.22, -0.7), (0.36, 0.9), (0.5, 0.4), (0.62, 0.8), (0.9, -0.2), (1.15, 0)],
               sweep=[(0, 0), (0.22, -16), (0.36, 30), (0.45, 18), (0.54, 32), (0.63, 20), (0.95, -5), (1.15, 0)], flare=[(0, 0), (0.22, 12), (0.36, -16), (0.62, -12), (0.95, 3), (1.15, 0)],
               lid=[(0, 0), (0.22, 0), (0.36, 0.45), (0.64, 0.4), (0.9, 0), (1.15, 0)], eye_x=[(0, 0), (0.25, 7), (0.7, 7), (0.95, 0), (1.15, 0)], eye_y=[(0, 0), (0.25, -8), (0.7, -8), (0.95, 0), (1.15, 0)])


def call(order):
    """Guarda il cielo coi tentacoli aperti che tremano."""
    return act(order, 1.3, (0.28, 0.86, 1.1),
               x=[(0, 0), (0.12, 2), (0.27, -5), (0.86, -4), (1.1, 0), (1.3, 0)], y=[(0, 0), (0.12, -7), (0.28, 14), (0.57, 10), (0.86, 13), (1.1, -2), (1.3, 0)],
               turn=[(0, 0), (0.12, 4), (0.28, -21), (0.86, -18), (1.1, 2), (1.3, 0)], close=[(0, 0), (0.12, 0.9), (0.28, -0.8), (0.42, -0.4), (0.57, -0.9), (0.72, -0.4), (0.86, -0.8), (1.02, 0.6), (1.3, 0)],
               sweep=[(0, 0), (0.12, 6), (0.3, -8), (0.86, -6), (1.1, 4), (1.3, 0)], flare=[(0, 0), (0.12, -20), (0.3, 46), (0.86, 40), (1.08, -8), (1.3, 0)],
               lid=[(0, 0), (0.12, 0.4), (0.26, 0), (0.9, 0), (1.0, 0.8), (1.12, 0), (1.3, 0)], eye_x=[(0, 0), (0.28, 4), (0.86, 4), (1.1, 0), (1.3, 0)], eye_y=[(0, 0), (0.12, -3), (0.28, 9), (0.86, 9), (1.1, 0), (1.3, 0)],
               stare=[(0, 0), (0.14, 0), (0.3, 0.08), (0.86, 0.06), (1.05, 0), (1.3, 0)], shiver=7.0)


def bloom(order):
    """Si chiude tutta, poi sboccia: campana e tentacoli si aprono verso i compagni."""
    return act(order, 1.5, (0.2, 0.55),
               x=[(0, 0), (0.55, 0), (1.5, 0)], y=[(0, 0), (0.2, -9), (0.55, -10), (0.7, 14), (0.95, 8), (1.2, 2), (1.5, 0)],
               turn=[(0, 0), (0.2, 3), (0.55, 4), (0.7, -8), (1.0, -4), (1.5, 0)], close=[(0, 0), (0.18, 1.0), (0.3, 0.8), (0.42, 1.1), (0.55, 1.0), (0.68, -1.1), (0.82, -0.4), (0.96, -0.9), (1.2, 0.3), (1.5, 0)],
               sweep=[(0, 0), (0.2, 10), (0.55, 10), (0.7, -8), (1.0, 0), (1.5, 0)], flare=[(0, 0), (0.2, -26), (0.55, -30), (0.72, 48), (0.86, 28), (0.98, 40), (1.25, -4), (1.5, 0)],
               lid=[(0, 0), (0.16, 0.95), (0.56, 0.95), (0.66, 0), (1.5, 0)], stare=[(0, 0), (0.55, 0), (0.7, 0.07), (1.0, 0.04), (1.3, 0), (1.5, 0)])


def dodge(order):
    return act(order, 0.55, (0.13, 0.36),
               x=[(0, 0), (0.12, -6), (0.3, 0), (0.55, 0)], y=[(0, 0), (0.05, -4), (0.14, 9), (0.3, -3), (0.55, 0)], turn=[(0, 0), (0.12, -17), (0.3, 5), (0.55, 0)],
               close=[(0, 0), (0.05, -0.5), (0.13, 1.2), (0.28, -0.6), (0.42, 0.2), (0.55, 0)], sweep=[(0, 0), (0.14, 36), (0.32, -10), (0.55, 0)], flare=[(0, 0), (0.14, -20), (0.32, 16), (0.55, 0)],
               lid=[(0, 0), (0.06, 0.5), (0.24, 0.35), (0.36, 0), (0.55, 0)], eye_x=[(0, 0), (0.1, 7), (0.36, 4), (0.55, 0)])


def hop(order):
    """Una spinta sola, allegra. Momento: e' tornata giu'."""
    return act(order, 0.7, (0.42,),
               x=[(0, 0), (0.7, 0)], y=[(0, -6), (0.1, 8), (0.26, 6), (0.42, -8), (0.56, 3), (0.7, 0)], turn=[(0, 0), (0.1, -7), (0.28, 4), (0.42, 5), (0.7, 0)],
               close=[(0, -0.6), (0.1, 1.2), (0.28, 0.2), (0.42, -1.0), (0.56, 0.4), (0.7, 0)], sweep=[(0, 0), (0.7, 0)], flare=[(0, 16), (0.12, -28), (0.3, 6), (0.44, 36), (0.58, -6), (0.7, 0)],
               lid=[(0, 0), (0.08, 0), (0.16, 0.9), (0.34, 0.9), (0.46, 0), (0.7, 0)])


def fall(order, down, splay):
    """Si affloscia: la campana si allarga a terra sopra i tentacoli stesi. L'ultima posa resta."""
    return act(order, 1.0, (0.35,),
               x=[(0, 0), (0.08, -8), (0.35, -4), (1.0, -3)], y=[(0, 0), (0.08, 6), (0.36, -down - 3), (0.47, -down + 6), (0.6, -down), (1.0, -down)],
               turn=[(0, 0), (0.08, -13), (0.3, 6), (0.5, 9), (0.7, 7), (1.0, 7)], close=[(0, 0), (0.07, 1.0), (0.2, 0.3), (0.38, -1.7), (0.5, -1.0), (0.64, -1.5), (1.0, -1.5)],
               sweep=[(0, 0), (0.1, 24), (0.3, 0), (1.0, 0)], flare=[(0, 0), (0.1, 18), (0.36, splay * 1.04), (0.48, splay * 0.94), (0.62, splay), (1.0, splay)],
               lie=[(0, 0), (0.12, 0), (0.36, 1.0), (1.0, 1.0)],
               lid=[(0, 0), (0.05, 0.9), (0.2, 0.4), (0.42, 0.55), (0.66, 1.0), (1.0, 1.0)], eye_x=[(0, 0), (0.06, -9), (0.2, 4), (0.5, 0), (1.0, 0)])


def spread_out(lying, bones, ground, since=0.12, until=0.36):
    """I tentacoli di chi e' a terra, uno per uno: ground dice per dove passano (i tre punti dopo l'attacco, nel
    disegno). Giri e lunghezze si trovano da soli, contando dove e quanto e' girato il corpo alla fine."""
    t = lying["tracks"]
    s = lying["seconds"]
    root = {name: np.array(at, float) for name, _, at, _ in bones}
    tip = {name: np.array(to, float) for name, _, _, to in bones}
    last = lambda track: float(np.asarray(t.get(track, [0.0]))[-1])
    lean = last("body.giro")
    turn = lambda v, deg: np.array([v[0] * np.cos(np.radians(deg)) + v[1] * np.sin(np.radians(deg)), v[1] * np.cos(np.radians(deg)) - v[0] * np.sin(np.radians(deg))])
    heading = lambda v: np.degrees(np.arctan2(-v[1], v[0]))
    much = keys(s, [(0, 0), (since, 0), (until, 1.04), (until + 0.12, 0.96), (until + 0.26, 1.0), (s, 1.0)])
    for name, points in ground.items():
        at = root["body"] + np.array([-last("body.x"), -last("body.y")]) + turn(root[name + "a"] - root["body"], lean)
        held = lean
        for bone, to in zip("abc", points):
            rest, want = tip[name + bone] - root[name + bone], np.array(to, float) - at
            # Un osso si accorcia per il lungo del disegno: si cerca quanto, poi si gira.
            tries = np.linspace(-0.72, 0.35, 215)
            sized = np.stack([rest[0] * (1 - 0.4 * tries), rest[1] * (1 + tries)], 1)
            short = tries[np.abs(np.hypot(*sized.T) - np.hypot(*want)).argmin()]
            now = np.array([rest[0] * (1 - 0.4 * short), rest[1] * (1 + short)])
            bend = (heading(want) - heading(now) - held + 180.0) % 360.0 - 180.0
            for what, value in (("giro", bend), ("lungo", short)):
                track = f"{name}{bone}.{what}"
                t[track] = np.asarray(t.get(track, np.zeros(len(much)))) * (1 - much) + value * much
            held += bend
            at = at + turn(now, held)
    return lying


def rise(lying):
    """Si gonfia, si stacca da terra con una spinta e si scrolla."""
    s = 1.1
    end = {name: float(values[-1]) for name, values in lying["tracks"].items()}
    ease = lambda v: keys(s, [(0, v), (0.12, v), (0.44, v * 0.1), (0.56, -0.12 * v), (0.72, 0.05 * v), (0.9, 0), (s, 0)])
    t = {name: (keys(s, [(0, v), (0.16, v), (0.34, v * 0.3), (0.46, 0), (s, 0)]) if name.startswith("lid") else ease(v)) for name, v in end.items() if v}
    t["body.giro"] = t["body.giro"] + keys(s, [(0, 0), (0.55, 0), (0.63, 7), (0.71, -7), (0.79, 5), (0.88, -2), (s, 0)])
    return {"seconds": s, "loop": False, "beats": (), "tracks": t}


def clips(order, down, splay=36.0, hover=HOVER, young=False, ground=None, bones=None, hunts=False):
    """ground = dove si stendono i tentacoli quando cade (spread_out). young = la stella piccola: nuota e colpisce a modo suo, con le punte invece che coi tentacoli."""
    lying = fall(order, down, splay)
    if ground:
        spread_out(lying, bones, ground)
    made = {"fermo": idle(order), "nuota": flutter(order) if young else swim(order), "guizza": dart(order), "frusta": slap(order) if young else lash(order), "colpito": hurt(order), "avvolge": engulf(order), "sguardo": gaze(order), "posa": lay(order),
            "chiama": call(order), "sboccia": bloom(order), "schiva": dodge(order), "balza": hop(order), "cade": lying, "si_rialza": rise(lying), **rig_moods.jellies(act, order)}
    if hunts:
        made["incede"] = hunt(order)
    for clip in made.values():
        t = clip["tracks"]
        # La palpebra si stringe e si allarga con la campana, se no sporge.
        # Alzata sta dove la campana e' piu' stretta: li' si stringe anche lei.
        up = 1.0 - np.clip(np.asarray(t.get("lid.lungo", 0.0)), 0, 1)
        t["lid.largo"] = np.asarray(t["bell.largo"]) - 0.4 * np.asarray(t["bell.lungo"]) - 0.24 * up
        if young and "lid.lungo" in t:
            # A mezz'asta il suo bordo passa dove la stella rientra: si tira un po' indietro.
            t["lid.x"] = np.asarray(t.get("lid.x", 0.0)) - 3.5 * np.sin(np.pi * up)
    # Sta sempre sospesa; a terra solo quando cade.
    for title, clip in made.items():
        y = clip["tracks"]["body.y"]
        part = np.linspace(0, 1, len(y))
        share = {"cade": 1 - np.clip(part / 0.36, 0, 1), "si_rialza": np.clip(part / 0.45, 0, 1)}.get(title, np.ones(len(y)))
        clip["tracks"]["body.y"] = y + hover * share
    return pair(made)
