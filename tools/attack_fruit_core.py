"""Quello che i 45 frutti che cambiano l'attacco base hanno in comune: colori veri, materiali e pezzi.
Il contrario dei frutti delle MT (fruit_core.py): qui il colore è quello del frutto vero, e lo strano è
un dettaglio che racconta il nome. Niente ricciolo e niente disegno del tipo: quelli sono delle MT."""
import numpy as np

import fruit_core
from fruit_core import *
from model_core import hexes, noise, rot, smooth
from relic_core import iron, tilt
from tamer_model import BRASS, line, shade

# --- Colori veri, uno per buccia o polpa; la scala la fa scale_of --------------------------------
COLORS = {"banana": (226, 180, 62), "pompelmo": (226, 142, 74), "polpa_rosa": (224, 96, 90), "oliva": (112, 116, 44), "melagrana": (172, 48, 48),
          "chicco": (206, 34, 58), "pomodoro": (200, 50, 36), "zucca": (212, 112, 36), "susina": (80, 54, 108), "anguria": (70, 118, 62), "polpa_rossa": (216, 62, 66),
          "ananas": (204, 138, 46), "kumquat": (238, 132, 30), "ciliegia": (168, 22, 36), "mango": (230, 156, 54), "mango_rosso": (206, 78, 48), "cedro": (206, 192, 66),
          "mirtillo": (66, 82, 138), "dattero": (134, 70, 34), "mangostano": (98, 40, 58), "fragola": (214, 40, 44), "arancia": (236, 124, 28), "mandarino": (242, 106, 26),
          "pesca": (238, 160, 98), "pesca_rossa": (214, 78, 62), "carambola": (228, 200, 66), "avocado": (62, 76, 42), "pera": (178, 180, 72), "lampone": (204, 44, 84), "nube": (74, 80, 94),
          "cocco": (118, 80, 50), "uva": (104, 52, 92), "melone": (214, 186, 128), "polpa_melone": (240, 148, 76), "mora": (54, 38, 82), "nespola": (238, 164, 58), "tamarindo": (138, 90, 54),
          "pala": (104, 140, 74), "ficodindia": (206, 62, 58), "cacao": (172, 84, 38), "cacao_verde": (150, 146, 60), "albicocca": (240, 156, 66), "limone": (232, 206, 60), "mela": (186, 38, 38),
          "ribes": (226, 220, 186), "durian": (150, 142, 66), "fico": (88, 56, 92), "polpa_fico": (198, 70, 72), "fantasma": (196, 214, 208), "kiwi": (142, 172, 60), "germoglio": (132, 190, 70)}


def natural(name):
    """La scala di sei toni di un colore vero."""
    return scale_of(np.array(COLORS[name], float))


# La brace: l'unico colore acceso (brilla da sola).
EMBER = [(214, 62, 18), (255, 138, 34), (255, 226, 132)]
STRING = hexes("2a2015 5b4830 957d55 c9b186")
STEEL_DARK = hexes("08090b 15181c 2a2e34 454b53 6d757e 98a0a8")


def peel(name):
    """La buccia di un frutto vero: luce dipinta, macchie, qualche graffio."""
    scale = natural(name)

    def paint(t):
        t["part"]["mark"] = 0
        return fruit_core.skin(t, scale, None)
    return paint


def ember(t, share=(.40, .66)):
    """Brace: più chiara dove è più calda (part["heat"])."""
    v = noise(t["p"] * 14, 811) + t["part"].get("heat", 0)
    return np.array(EMBER, float)[np.digitize(v, share)]


def cracks(p, size, seed, wide):
    """Quanto un punto sta dentro una crepa: celle a caso nello spazio, spaccate dove si toccano."""
    q = p * size
    cell = np.floor(q)
    near = np.full((2, len(p)), 9.0)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for k in (-1, 0, 1):
                c = cell + (i, j, k)
                h = np.sin(c @ np.array([[12.9898, 39.346, 73.156], [78.233, 11.135, 52.235], [37.719, 83.155, 9.151]]) + seed) * 43758.5453
                d = np.linalg.norm(c + .15 + .7 * (h - np.floor(h)) - q, axis=1)
                near[1] = np.where(d < near[0], near[0], np.minimum(near[1], d))
                near[0] = np.minimum(near[0], d)
    return smooth(wide, wide * .35, near[1] - near[0])


def metal(t, scale=STEEL_DARK, base=.16):
    """Ferro battuto: spigoli consumati, graffi, un filo di ruggine."""
    u, v = t["u"], t["v"]
    side = np.minimum(np.minimum(u, 1 - u) * t["w"], np.minimum(v, 1 - v) * t["h"])
    k = base + t["lit"] * .80 + (noise(t["p"] * 26, 821) - .5) * .30 + (.24 * smooth(.020, .006, side) if not t["part"]["closed"] else 0)
    out = shade(t, scale, k)
    old = noise(t["p"] * 11, 822) * .7 + noise(t["p"] * 40, 823) * .3
    return np.where((old > .70)[:, None], shade(t, hexes("120804 2c150a 512a13 7c4520"), .2 + t["lit"] * .7), out)


def riveted(t):
    """Una piastra coi rivetti lungo i bordi."""
    out = metal(t)
    a, b = np.minimum(t["u"], 1 - t["u"]) * t["w"], t["v"] * t["h"]
    d = np.hypot(a - .034, np.mod(b, .105) - .052)
    out = line(STEEL_DARK[0], out, (d < .026) & (d >= .017), .9)
    return np.where((d < .017)[:, None], STEEL_DARK[5], out)


def twine(t):
    """Spago ritorto."""
    k = np.mod(t["v"] * t["h"] * 34 + t["u"], 1)
    return shade(t, STRING, .20 + t["lit"] * .62 + np.where(k < .30, -.30, .06))


def pith(t):
    return shade(t, CREAM, .62 + (noise(t["p"] * 24, 744) - .5) * .22 + t["lit"] * .2)


def dark(t):
    """Il fondo di un buco."""
    return shade(t, hexes("070506 120b0b 21140f 33201a"), .1 + t["lit"] * .5 + (noise(t["p"] * 20, 831) - .5) * .3)


def two(a, b, seed=871, size=3.0, up=0.0, wide=.10):
    """Una buccia di due colori veri che sfumano a macchie, come mango e pesca. up = quanto il secondo sta in alto."""
    one, other = peel(a), peel(b)

    def paint(t):
        k = noise(t["p"] * size, seed) + t["p"][:, 1] * up + (noise(t["p"] * 40, seed + 1) - .5) * wide * 2
        return np.where((k > .52)[:, None], other(t), one(t))
    return paint


# Le cifre e le lettere delle palle e dei tasti: cinque righe di tre quadretti.
FONT = {"1": "010110010010111", "2": "111001111100111", "3": "111001111001111", "5": "111100111001111", "7": "111001010010010", "8": "111101111101111",
        "A": "010101111101101", "S": "011100010001110", "D": "110101101101110", "F": "111100110100100", "J": "001001001101010", "K": "101110100110101", "L": "100100100100111", "E": "111100110100111"}


def marked(paint, white=None, wide=.52, ink=(20, 17, 18)):
    """Un bollo chiaro col suo segno: part["centre"] il centro della palla, part["face"] dove guarda, part["sign"] il segno."""
    white = CREAM if white is None else white

    def out(t):
        q = t["part"]
        d = t["p"] - q["centre"]
        d = d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
        z = np.asarray(q["face"], float) / np.linalg.norm(q["face"])
        x = np.cross((0, 1, 0), z)
        x /= np.linalg.norm(x)
        a, b, near = d @ x, d @ np.cross(z, x), d @ z > 0
        r = np.hypot(a, b)
        base = paint(t)
        base = np.where((near & (r < wide * 1.12))[:, None], ink, base)
        base = np.where((near & (r < wide))[:, None], shade(t, white, .62 + t["lit"] * .34), base)
        col, row = np.floor((a / wide + .42) / .28).astype(int), np.floor((.65 - b / wide) / .26).astype(int)
        good = near & (col >= 0) & (col < 3) & (row >= 0) & (row < 5)
        bits = np.array([int(c) for c in FONT[q["sign"]]]).reshape(5, 3)
        on = good & (bits[np.clip(row, 0, 4), np.clip(col, 0, 2)] == 1)
        return np.where(on[:, None], ink, base)
    return out


def brass(t):
    return shade(t, BRASS, .30 + t["lit"] * .70 + (noise(t["p"] * 30, 841) - .5) * .3)


def painters(**mine):
    """I pittori di tutti, più quelli del gruppo: una buccia per colore, col suo nome."""
    return {**{name: both_sides(peel(name)) for name in COLORS}, "leaf": both_sides(leafy), "husk": woody, "cream": flesh, "ember": ember, "metal": metal, "riveted": riveted,
            "twine": twine, "brass": brass, "pith": pith, "dark": dark, **mine}


# --- Pezzi -----------------------------------------------------------------------------------
def ring_of(m, name, at, radius, thick, paint, turn=np.eye(3), n=12, sides=4, **more):
    """Un anello (o un giro di spago) steso attorno a Y, poi girato con turn."""
    a = np.arange(n) * 2 * np.pi / n
    rows = [[(np.cos(x) * (radius + thick * np.cos(b)), thick * np.sin(b), np.sin(x) * (radius + thick * np.cos(b))) for x in a] for b in np.linspace(0, 2 * np.pi, sides + 1)]
    put(m, name, np.array(rows) @ np.asarray(turn).T + at, paint, True, settled=True, **more)


def aim(way):
    """La rotazione che porta l'asse del tornio (Y) verso way."""
    y = np.asarray(way, float) / np.linalg.norm(way)
    x = np.cross(y, (0, 0, 1) if abs(y[2]) < .9 else (1, 0, 0))
    x /= np.linalg.norm(x)
    return np.stack([x, y, np.cross(x, y)], 1)


def petal(m, base, way, out, long, wide, paint, flare=.3, keel=.22, shape=((0, .75), (.5, 1), (1, .04)), thick=.012, **more):
    """Come plate (squama, petalo, foglia), ma chiusa anche sui bordi: di taglio non ci si vede attraverso."""
    way = np.asarray(way, float) / np.linalg.norm(way)
    out = np.asarray(out, float) - way * (np.asarray(out, float) @ way)
    out /= np.linalg.norm(out)
    across = np.cross(out, way)
    rows = []
    for t, w in shape:
        spine = np.asarray(base) + way * long * t + out * long * flare * t * t
        middle = spine + out * wide * keel * w
        rows.append([spine - across * wide * w, middle + out * thick * .5, spine + across * wide * w, middle - out * thick])
    if shape[-1][1] > .1:  # una punta larga si chiude
        rows.append([rows[-1][1] - out * thick * .75] * 4)
    put(m, "petal", np.array(rows), paint, both=True, **more)


def frond(m, base, way, long, wide, droop=-.45, paint="leaf", **more):
    petal(m, base, way, (0, 1, 0) if abs(way[1]) < .9 else (0, 0, 1), long, wide, paint, flare=droop, keel=-.32, shape=BROAD, thick=.010, **more)


def both_sides(paint):
    """Il pittore di un pezzo piatto, usato anche per i petali chiusi: davanti e dietro hanno lo stesso disegno."""
    return lambda t: paint({**t, "u": 1 - np.abs(2 * t["u"] - 1), "w": t["w"] / 2} if t["part"].get("both") else t)


def turned(m, name, profile, n, at, way, paint, **more):
    """Una forma al tornio posata in at, col suo asse verso way."""
    put(m, name, lathe(profile, n) @ aim(way).T + at, paint, **more)


def tube(m, name, way, thick, paint, n=5, **more):
    put(m, name, capped(pipe(way, thick, n)), paint, **more)
