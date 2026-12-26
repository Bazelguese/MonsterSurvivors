"""PROVA: ricetta di Ciclomeda, la medusa-ciclope (stadio 3). La campana che si stringe e si
allarga coi suoi quattro lembi, l'occhio che guarda in giro, dieci tentacoli a tre ossa che
arrivano sempre un po' dopo. Si sforna con python3 tools/rig_bake.py medusa."""

import numpy as np

from rig_core import RES, Part, creep, ellipse, grid, poly_mask, segment_distance, spread, step, wipe
from rig_moves import cycle, keys, wave

NAME = "medusa_ciclope_3"
PICTURE = "medusa_ciclope_3"
BLOCK = 2.0

INK = (0, 0, 0)
NAVY = (59, 73, 121)
DEEP = (24, 33, 62)
MID = (72, 95, 150)
LID_DARK = (46, 58, 100)
PALE = (140, 166, 242)
SCLERA = (148, 172, 248)

# Tentacoli, dal piu' lontano: linea di mezzo (attacco, due snodi, punta), mezza grossezza, colore.
TENTACLES = {
    "t5": ([(112, 140), (112, 168), (113, 198), (118, 224)], 7.0, MID),
    "t4": ([(101, 140), (101, 162), (101, 182), (102, 201)], 8.0, PALE),
    "t9": ([(178, 140), (186, 162), (194, 184), (202, 205)], 9.5, MID),
    "t7": ([(150, 150), (155, 176), (161, 196), (168, 213)], 8.5, MID),
    "t1": ([(46, 122), (43, 152), (32, 178), (14, 201)], 10.5, PALE),
    "t10": ([(186, 120), (192, 150), (214, 180), (240, 203)], 11.5, PALE),
    "t8": ([(168, 150), (176, 178), (186, 204), (198, 226)], 10.5, PALE),
    "t3": ([(88, 142), (87, 176), (86, 206), (79, 240)], 9.5, MID),
    "t2": ([(64, 148), (59, 180), (46, 208), (25, 234)], 13.0, PALE),
    "t6": ([(120, 142), (123, 176), (132, 210), (143, 243)], 14.0, PALE),
}
BONES = [
    ("body", None, (116, 118), (116, 60)),
    ("bell", "body", (116, 118), (116, 30)),
    ("rim1", "bell", (48, 100), (14, 122)),
    ("rim2", "bell", (68, 132), (60, 166)),
    ("rim3", "bell", (156, 130), (158, 166)),
    ("rim4", "bell", (182, 98), (226, 114)),
    ("eye", "bell", (101, 93), (101, 70)),
    ("lid", "bell", (108, 40), (108, 138)),
]
for _name, (_line, _, _) in TENTACLES.items():
    BONES += [(f"{_name}a", "body", _line[0], _line[1]), (f"{_name}b", f"{_name}a", _line[1], _line[2]), (f"{_name}c", f"{_name}b", _line[2], _line[3])]
ROLES = {"stand": "fermo", "go": "nuota", "hit": "frusta", "hurt": "colpito"}
FLOATS = True
LEGS = []
LOOSE = [(f"{t}{k}", much, spring, brake) for t in TENTACLES for k, much, spring, brake in (("a", 0.2, 80.0, 9.0), ("b", 0.5, 55.0, 7.0), ("c", 0.9, 38.0, 5.5))]

BELL = [(6, 127), (6, 108), (18, 94), (27, 78), (38, 62), (52, 42), (64, 32), (80, 21), (97, 14), (132, 14), (152, 22), (170, 34), (188, 50), (202, 70), (208, 86),
        (222, 90), (233, 104), (233, 116), (222, 133), (197, 133), (194, 128), (182, 129), (175.5, 138), (175.5, 160), (170, 170.5), (148, 170.5), (142, 167),
        (134, 157), (122, 149.5), (99, 149.5), (88, 156), (76, 167), (71, 170.5), (52, 170.5), (50, 166), (49.5, 138), (44, 133.5), (38, 137.5), (24, 137.5)]


def build_parts(src):
    wipe(src, [(74, 179), (78, 179), (78, 188), (74, 188)])
    parts = []
    x, y = grid()
    spots = np.stack([x.ravel(), y.ravel()], 1)
    names = list(TENTACLES)
    # Ogni pixel sotto la campana va al tentacolo a cui e' piu' vicino, contando quanto e' grosso.
    far = np.stack([np.min([segment_distance(spots, line[k], line[k + 1]) for k in range(3)], 0) / wide for line, wide, _ in TENTACLES.values()])
    owner = far.argmin(0).reshape(x.shape)
    below = poly_mask(BELL) <= 0.5
    for k, name in enumerate(names):
        line, wide, color = TENTACLES[name]
        part = Part(name, [f"{name}{b}" for b in "abc"], BLOCK, INK)
        # Sotto: il tentacolo intero, scuro all'attacco e chiaro in punta come gli altri.
        part.stroke(line, wide * 2)
        part.stroke(line, wide * 2 - 7.0, DEEP)
        part.stroke(line[1:], wide * 2 - 7.0, NAVY if color == PALE else DEEP)
        part.stroke(line[2:], wide * 2 - 7.0, color)
        part.take_mask(src, (owner == k) & below)
        parts.append(part)
    # L'occhio sta dietro la campana, che ha un buco: iride e palpebra non escono mai dal bordo.
    hole = eye_hole(src)
    white = Part("white", ["bell"], BLOCK, INK).reach(outlined=False, grow=2.5, keeps=True)
    white.fill(ellipse(109, 91, 65, 51), SCLERA)
    white.take_mask(src, hole & (poly_mask(EYE) <= 0.5))
    parts.append(white)
    eye = Part("eye", ["eye"], BLOCK, INK).reach(outlined=False, grow=2.5, keeps=True)
    eye.take(src, EYE)
    parts.append(eye)
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill(ellipse(108, 90, 65, 50), LID_DARK)
    lid.fill(ellipse(108, 80, 63, 44), NAVY)
    lid.fill(ellipse(110, 62, 34, 9), MID)
    lid.stroke(ellipse(108, 90, 63, 48, 30, 0.02 * np.pi, 0.98 * np.pi), 5.0, DEEP)
    parts.append(lid)
    bell = Part("bell", ["bell", "rim1", "rim2", "rim3", "rim4"], BLOCK, INK).reach(outlined=False, grow=2.5)
    bell.take_mask(src, (poly_mask(BELL) > 0.5) & ~hole)
    parts.append(bell)
    return parts


def eye_hole(src):
    """Dove si vede l'occhio: l'azzurro chiaro attorno all'iride, iride compresa."""
    room = poly_mask(ellipse(110, 91, 62, 48)) > 0.5
    light = room & (src[..., 2] > 0.80) & (src[..., 1] > 0.5)
    start = poly_mask(ellipse(101, 93, 30, 28)) > 0.5
    # Un pixel piu' largo: il filo chiaro del bordo resta dietro, col bianco.
    return spread(creep(start, light, 60 * RES) | start | (poly_mask(EYE) > 0.5), RES)


EYE = [(70, 86), (74, 77), (80, 68), (88, 64), (111, 64), (120, 70), (129, 80), (132.5, 86), (132.5, 100), (127, 111), (118, 118.5), (111, 122), (94, 122), (84, 117), (74, 108), (70, 100)]


EYE = [(101.5 + (px - 101.5) * 1.05, 93 + (py - 93) * 1.05) for px, py in EYE]  # compreso tutto il bordo nero


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "bell":
        rims = {"rim1": step(56, 24, x) * step(84, 108, y), "rim4": step(176, 208, x) * step(82, 104, y),
                "rim2": step(128, 158, y) * step(98, 80, x) * step(40, 54, x), "rim3": step(128, 158, y) * step(130, 146, x) * step(186, 176, x)}
        total = sum(rims.values())
        for name, value in rims.items():
            w.put(name, value * 0.9)
        w.put("bell", 1 - total * 0.9)
    else:
        w.chain(part.bones, 3.0)


def arms(a, b, c, shift=0.0):
    """Le tracce dei tentacoli: tre funzioni (nome, posto da 0 a 1 da sinistra) -> valori."""
    order = sorted(TENTACLES, key=lambda t: TENTACLES[t][0][3][0])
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


def idle():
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
    t.update(arms(lambda i, u: c(wave(3.5, u * 0.5, 1)), lambda i, u: c(wave(6.5, u * 0.5 + 0.14, 1)), lambda i, u: c(wave(10.0, u * 0.5 + 0.28, 1))))
    return {"seconds": s, "loop": True, "tracks": t}


def swim():
    """A ogni spinta la campana si stringe, il corpo sale in avanti e i tentacoli si stirano dietro."""
    s = 1.0
    t = {
        "body.y": beat(s, 9, 0.10, 1, 1.0), "body.x": beat(s, 5, 0.08), "body.giro": beat(s, 5, 0.05, 1, 13.0),
        "bell.lungo": beat(s, 0.11, 0.0), "bell.largo": beat(s, -0.10, 0.0),
        "rim1.giro": beat(s, 20, 0.05), "rim4.giro": beat(s, -20, 0.05), "rim2.giro": beat(s, 17, 0.09), "rim3.giro": beat(s, -17, 0.09),
        "eye.x": cycle(s, lambda p: 4.0), "eye.y": cycle(s, lambda p: -3.0),
    }
    t.update(arms(lambda i, u: beat(s, 9 - 13 * u, 0.12, 1, 14 - 10 * u), lambda i, u: beat(s, 13 - 15 * u, 0.22, 1, 12 - 9 * u), lambda i, u: beat(s, 17 - 14 * u, 0.33, 1, 8 - 5 * u)))
    return {"seconds": s, "loop": True, "stride": 62.0, "tracks": t}


def lash():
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
    t.update(arms(whip(16, 26, 0.0), whip(24, 24, 0.025), whip(30, 22, 0.05)))
    return {"seconds": s, "loop": False, "beats": (0.44, 0.56, 0.94, 1.28, 0.10, 0.10), "tracks": t}


def hurt():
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
    t.update(arms(flare(20, 0.0), flare(24, 0.02), flare(26, 0.045)))
    return {"seconds": s, "loop": False, "tracks": t}


def clips():
    return {"fermo": idle(), "nuota": swim(), "frusta": lash(), "colpito": hurt()}
