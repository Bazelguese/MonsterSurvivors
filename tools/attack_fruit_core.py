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
          "chicco": (206, 34, 58), "pomodoro": (200, 50, 36), "zucca": (212, 112, 36), "susina": (80, 54, 108), "anguria": (70, 118, 62), "polpa_rossa": (216, 62, 66)}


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


def painters(**mine):
    """I pittori di tutti, più quelli del gruppo: una buccia per colore, col suo nome."""
    return {**{name: peel(name) for name in COLORS}, "leaf": leafy, "husk": woody, "cream": flesh, "ember": ember, "metal": metal, "riveted": riveted,
            "twine": twine, "pith": pith, "dark": dark, **mine}


# --- Pezzi -----------------------------------------------------------------------------------
def ring_of(m, name, at, radius, thick, paint, turn=np.eye(3), n=12, sides=4, **more):
    """Un anello (o un giro di spago) steso attorno a Y, poi girato con turn."""
    a = np.arange(n) * 2 * np.pi / n
    rows = [[(np.cos(x) * (radius + thick * np.cos(b)), thick * np.sin(b), np.sin(x) * (radius + thick * np.cos(b))) for x in a] for b in np.linspace(0, 2 * np.pi, sides + 1)]
    put(m, name, np.array(rows) @ np.asarray(turn).T + at, paint, True, settled=True, **more)


def tube(m, name, way, thick, paint, n=5, **more):
    put(m, name, capped(pipe(way, thick, n)), paint, **more)
