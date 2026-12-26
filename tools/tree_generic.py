"""Gli alberi generici (PROVA, chiesti da Davide il 2026-12-26: "più alberi generici, ognuno che
magari può produrre alcuni tipi di frutto e altri no, aperti alla casualità"). Colori naturali,
nessun segno del tipo e nessun frutto nel modello: i frutti sono quelli di fruit_model.py, e si
appendono ai punti (spots) che la ricetta lascia. Quali tipi può dare ognuno sta in GENERIC e
finisce nel suo file in data/trees/. Si sfornano con tools/tree_model.py."""
import numpy as np

from fruit_core import curl, out_of, ring
from model_core import hexes
from tree_core import bough, clump, frond, roots, trunk

SHADES = {
    "round": hexes("0a0f09 17230f 2b3d1b 46592a 677c3e 8fa35c"),
    "umbrella": hexes("100e07 282410 48421e 665e30 877e46 a89d62"),
    "willow": hexes("0c120d 1e2b20 354836 50664b 6f8763 93a883"),
    "gnarled": hexes("120b07 2e1a0e 52301a 7a4a28 a26a3e c79566"),
    "tall": hexes("080e0e 13221f 233a33 3a574a 577a66 84a48c"),
    "bushy": hexes("0c0f07 202a10 3b491c 5c6b2c 82924a acb977"),
}
ROOM = .72               # fra un frutto e l'altro
FRUIT = .27              # quanto scende il centro di un frutto dal suo punto


def crowns(m, k, plan, seed, **more):
    for j, (at, size) in enumerate(plan):
        clump(m, at, size, k, seed + j, **more)
        m.clumps.append((np.array(at, float), np.array(size, float)))


def in_sight(m, spot, tilt=45.0):
    """Il frutto appeso qui si vede dalla telecamera del gioco, quando guarda da questo lato?"""
    c = spot - (0, FRUIT, 0)
    out = np.array([c[0], 0, c[2]]) / max(np.hypot(c[0], c[2]), 1e-6)
    way = out * np.cos(np.radians(tilt)) + (0, np.sin(np.radians(tilt)), 0)
    road = c + np.linspace(0, 3.5, 60)[:, None] * way
    return all((((road - at) / size) ** 2).sum(1).min() > 1 for at, size in m.clumps)


def spots_around(m, count):
    """I punti sui fianchi della chioma dove un frutto pende libero e in vista, sparsi attorno."""
    points = []
    for at, size in m.clumps:
        for h in np.linspace(-.45, .45, 7):
            for a in ring(24):
                p = at + size * (np.array([np.sin(a), 0, np.cos(a)]) * np.sqrt(1 - h * h) + (0, h, 0))
                p = p + np.array([np.sin(a), 0, np.cos(a)]) * .10 + (0, .10, 0)
                c = p - (0, FRUIT, 0)
                if all((((c - q) / (r + .10)) ** 2).sum() > 1 for q, r in m.clumps) and in_sight(m, p):
                    points.append(p)
    points = np.array(points)
    # Il primo più in fuori; poi ogni volta il più lontano da quelli già presi: tutto attorno.
    picks = [np.hypot(points[:, 0], points[:, 2]).argmax()]
    while len(picks) < count:
        away = np.min([np.linalg.norm(points - points[k], axis=1) for k in picks], axis=0)
        if away.max() < ROOM:
            break
        picks.append(away.argmax())
    m.spots += list(points[picks])


def round_tree(m):
    k = "round"
    way = trunk(m, [(0, -.15, 0), (-.06, .5, .02), (.05, 1.0, 0), (-.02, 1.6, 0)], [.40, .27, .24, .22], k, 8, 8)
    roots(m, k, 6, .74, .14, 10, 21)
    fork = way[-1] - (0, .15, 0)
    plan = (((-.98, 2.45, .30), (.82, .64, .76)), ((.96, 2.40, .22), (.84, .62, .78)), ((.05, 2.36, .98), (.76, .56, .64)), ((-.12, 2.52, -.92), (.86, .64, .74)), ((-.30, 3.12, .05), (.84, .66, .80)), ((.52, 3.16, -.16), (.74, .60, .70)))
    for at, _size in plan[:4]:
        bough(m, [fork - (0, .1, 0), fork * .5 + np.array(at) * .5 + (0, -.10, 0), at], .15, .06, k)
    crowns(m, k, plan, 201, leaves=9)
    spots_around(m, 10)
    curl(m, way[3] + (.18, 0, .10), .15, .16, .050)


def umbrella(m):
    k = "umbrella"
    # La chioma piatta e larga delle terre secche, su due tronchi che si aprono.
    trunk(m, [(0, -.15, 0), (.02, .5, .02), (-.30, 1.2, .05), (-.80, 2.1, .10)], [.32, .22, .16, .10], k, 7, 9)
    way = trunk(m, [(.04, -.12, -.02), (.10, .5, 0), (.40, 1.25, -.05), (.78, 2.2, -.12)], [.28, .20, .15, .10], k, 7, 9)
    roots(m, k, 5, .60, .11, 40, 23)
    plan = (((-1.10, 2.42, .16), (.98, .32, .86)), ((1.12, 2.55, -.10), (.98, .32, .86)), ((.02, 2.62, .78), (.92, .30, .72)), ((.0, 2.68, -.86), (.96, .32, .76)), ((.04, 2.92, .0), (.92, .30, .82)))
    for start, at in (((-.55, 1.62, .08), (-1.30, 2.35, .55)), ((-.55, 1.62, .08), (-.20, 2.55, .70)), ((.55, 1.62, -.08), (1.45, 2.45, .25)), ((.55, 1.62, -.08), (.15, 2.6, -.75))):
        bough(m, [start, np.array(start) * .5 + np.array(at) * .5 + (0, -.08, 0), at], .085, .04, k, 4, 4)
    crowns(m, k, plan, 221, leaves=8, long=.24, leaf=.14)
    spots_around(m, 10)
    curl(m, way[4] + (.14, -.05, .08), .15, .15, .044)


def willow(m):
    k = "willow"
    way = trunk(m, [(-.10, -.15, 0), (.10, .5, .03), (.16, 1.2, 0), (-.05, 2.0, 0), (-.05, 2.7, 0)], [.42, .27, .22, .18, .10], k, 8, 10)
    roots(m, k, 6, .70, .13, 25, 25)
    plan = (((-.05, 3.10, .0), (.80, .52, .76)), ((-.82, 2.78, .20), (.66, .46, .60)), ((.76, 2.82, -.12), (.66, .46, .60)), ((.02, 2.74, .74), (.64, .44, .56)), ((-.10, 2.78, -.76), (.66, .44, .56)))
    crowns(m, k, plan, 241, leaves=5, leaf=.17, slim=.27)
    # Le fruste: lunghe, sottili, a gruppi; fra un gruppo e l'altro si vede il tronco.
    rng = np.random.default_rng(6)
    for j, a in enumerate(ring(20, 8)):
        o = out_of(a + rng.uniform(-.12, .12))
        r, low = rng.uniform(1.18, 1.50), rng.uniform(.45, 1.15) + (.55 if j % 3 == 0 else 0)
        frond(m, [o * .55 + (0, 3.02, 0), o * r * .80 + (0, 3.12, 0), o * r + (0, 2.45, 0), o * r * 1.02 + (0, low, 0)], .17, k, 7, .30, .25, up=o + (0, .35, 0), swell=.45, tip=.05)
    spots_around(m, 9)
    curl(m, way[3] + (.20, 0, .10), .16, .17, .050)


def gnarled(m):
    k = "gnarled"
    # Mezzo secco: rami nudi che si contorcono, tre ciuffi rimasti. I frutti pendono dalle punte.
    way = trunk(m, [(0, -.15, 0), (.20, .4, .02), (-.16, .95, .06), (.14, 1.55, 0), (.02, 1.95, 0)], [.42, .29, .25, .20, .15], k, 8, 10)
    roots(m, k, 7, .84, .14, 5, 27)
    top = way[-1]
    arms = (((-.60, 2.25, .10), (-1.10, 2.10, .30), (-1.45, 2.55, .42)), ((.55, 2.30, .16), (.95, 2.75, .10), (1.45, 2.55, .22)), ((.0, 2.45, -.40), (-.30, 2.95, -.70), (.10, 3.25, -1.05)), ((.10, 2.30, .50), (-.10, 2.35, .95), (.25, 2.75, 1.30)), ((-.15, 2.60, .05), (.15, 3.10, .0), (-.10, 3.55, .10)))
    tips, twigs = [], []
    for a, b, c in arms:
        a, b, c = (np.array(p) for p in (a, b, c))
        bough(m, [top - (0, .22, 0), a, b, c], .13, .035, k, 5, 7)
        tips.append(c)
        for turn in (.70, -.70):
            twig = b + np.cross(c - a, (0, 1, 0)) * turn + (0, .10, 0)
            bough(m, [b, b * .5 + twig * .5 + (0, .12, 0), twig], .05, .020, k, 4, 4)
            twigs.append(twig)
    crowns(m, k, (((-.98, 2.62, .24), (.50, .30, .42)), ((.02, 3.16, -.66), (.52, .32, .44)), ((.98, 2.92, .10), (.52, .30, .42))), 261, leaves=9, long=.26, hang=.6, leaf=.17)
    for p in tips + twigs:
        if in_sight(m, p) and all(np.linalg.norm(p - s) > ROOM + .05 for s in m.spots):
            m.spots.append(p + (0, -.02, 0))
    curl(m, way[4] + (-.18, 0, .12), .17, .18, .054, "husk", -1)


def tall(m):
    k = "tall"
    way = trunk(m, [(0, -.15, 0), (.04, .8, 0), (-.03, 2.0, 0), (0, 3.4, 0)], [.32, .21, .16, .08], k, 7, 9)
    roots(m, k, 5, .56, .11, 60, 29)
    # A piani sempre più stretti, come un pioppo.
    plan = [((.50 * np.sin(a), 1.75, .50 * np.cos(a)), (.62, .70, .62)) for a in ring(3, 20)] + [((.34 * np.sin(a), 2.55, .34 * np.cos(a)), (.56, .78, .56)) for a in ring(3, 80)] + [((.04, 3.25, .0), (.56, .86, .54)), ((-.02, 3.85, .02), (.34, .76, .32))]
    crowns(m, k, plan, 281, leaves=7, long=.26, hang=-.2, leaf=.16)
    spots_around(m, 10)
    curl(m, way[2] + (.14, 0, .08), .15, .15, .046)


def bushy(m):
    k = "bushy"
    # Un arbusto grande: più fusti dalla stessa ceppaia, basso, coi frutti a portata di mano.
    ends = ((-.75, 1.25, .28), (.78, 1.18, .30), (.08, 1.30, -.80), (-.10, 1.70, .05))
    for j, end in enumerate(ends):
        end = np.array(end)
        way = trunk(m, [end * (.10, 0, .10) + (0, -.12, 0), end * (.35, .38, .35) + (.05, 0, 0), end * (.75, .72, .75), end], [.19, .13, .11, .07], k, 6, 6)
    roots(m, k, 6, .52, .10, 15, 31)
    crowns(m, k, (((-.86, 1.48, .34), (.66, .46, .60)), ((.90, 1.42, .32), (.68, .46, .62)), ((.10, 1.50, -.90), (.70, .46, .58)), ((.0, 1.44, .92), (.62, .42, .50)), ((-.06, 1.98, .02), (.80, .52, .74))), 301, leaves=10, long=.30, leaf=.19)
    spots_around(m, 9)
    curl(m, (.22, .28, .30), .12, .14, .044)


# Nome del file: (nome, ricetta, giro della foto, quanto è alto, tipi di frutto, frutti insieme).
GENERIC = {
    "round": ("Albero tondo", round_tree, 20, (2.8, 4.2), ("fire", "water", "earth", "nature"), (4, 7)),
    "umbrella": ("Albero a ombrello", umbrella, 15, (2.6, 4.2), ("fire", "earth", "air", "lightning"), (4, 7)),
    "willow": ("Albero piangente", willow, 20, (2.8, 4.2), ("water", "nature", "air", "corruption"), (3, 6)),
    "gnarled": ("Albero contorto", gnarled, 20, (2.8, 4.2), ("fire", "lightning", "metal", "corruption"), (2, 5)),
    "tall": ("Albero alto", tall, 20, (2.8, 4.8), ("nature", "air", "lightning", "metal"), (4, 7)),
    "bushy": ("Arbusto", bushy, 20, (1.9, 3.0), ("water", "earth", "metal", "corruption"), (2, 5)),
}
