"""Bozza (fuori dal gioco): l'equipaggiamento a pezzi sopra il corpo base del domatore.

    python3 docs/bozze/equipaggiamento_a_pezzi/pezzi.py <cartella> spallaccio,guantone ...

Ogni argomento è una combinazione di pezzi: ne esce un modello (.glb e .png) coi movimenti di sempre.
Sono volumi e materiali da giudicare: niente controlli di incastro, niente gioco.
"""
import io
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "tools"))
from PIL import Image

import tamer_base as tb
import tamer_model as tm
import wardrobe_core as wc
from model_core import Model, axis_rot, hexes, noise, smooth, write_glb
from tamer_model import BODY, INWARD, LEATHER, blend, line, ring, shade, sided
from tamer_moves import ARM, bones, learn_soles

STEEL = hexes("0a0c0e 1b2023 333a3e 586166 8f9899")
WAX = hexes("0a0b0a 181a18 292b28 403f39 5e5b50")
QUILT = hexes("0b0a0b 1a181b 2b292d 424046 605e63")
ROPE = hexes("1a140d 3a2e1e 65523a 927b59 b7a27c")
GLASS = hexes("4a2508 a4560f ec9a2c ffd27a")
RUST = hexes("120805 2c150c 4f2716 7a4024 a05c38")

# --- Dove sta il corpo -----------------------------------------------------------------------
TORSO = np.array(((1.424, .070, .050, .076, 1), (1.404, .104, .060, .084, 1), (1.380, .146, .070, .092, .95), (1.345, .164, .084, .099, .92), (1.280, .152, .098, .104, .9), (1.210, .145, .101, .101, .92),
                  (1.120, .140, .101, .097, .94), (1.050, .149, .109, .104, .95), (.990, .150, .110, .110, .94), (.945, .152, .109, .112, .92), (.880, .150, .104, .113, .9), (.825, .150, .098, .110, .9)))


def on(y, degrees, out=0.0):
    """Un punto sul busto: quota, da che parte (0 davanti, 90 a sinistra), staccato di out."""
    w, f, b, q = (np.interp(-y, -TORSO[:, 0], TORSO[:, k]) for k in (1, 2, 3, 4))
    a = np.radians(degrees)
    s, c = np.sin(a), np.cos(a)
    return np.array(((w + out) * np.sign(s) * abs(s) ** q, y, ((f if c > 0 else b) + out) * np.sign(c) * abs(c) ** q))


def body(p):
    """I pesi di un punto sul busto: la spalla segue un poco il braccio, il fianco un poco la coscia."""
    x, y = abs(p[0]), p[1]
    side = "L" if p[0] > 0 else "R"
    if y < .99:
        return blend([(.80, {"hips": .72, "thigh" + side: .28}), (.92, {"hips": 1}), (.99, {"hips": .5, "spine": .5})], y)
    w = dict(blend(BODY, y))
    pull = .38 * float(smooth(.08, .15, x)) * float(smooth(1.18, 1.30, y))
    w = {k: v * (1 - pull) for k, v in w.items()}
    w["arm" + side] = pull
    return w


OVER = [0.0]      # quanto staccare cinghie e spallacci se sotto c'è già un gilet o una corazza


def strap(m, spots, half, paint="strap", thick=.007, out=.004, weights=None):
    """Una cinghia che segue il corpo: spots = (quota, gradi, quanto in più è staccata)."""
    p = np.array([on(y, d, out + more) for y, d, more in spots])
    away = np.array([on(y, d, out + more + .02) - on(y, d, out + more) for y, d, more in spots])
    ribbon(m, p, away, half, paint, thick, weights or body)


def ribbon(m, p, away, half, paint, thick, weights):
    p, away = np.asarray(p, float), np.asarray(away, float)
    ways = np.gradient(p, axis=0)
    rows = []
    for q, o, w in zip(p, away, ways):
        o = o / np.linalg.norm(o)
        side = np.cross(w, o)
        side /= np.linalg.norm(side)
        rows.append([q - side * half, q - side * half + o * thick, q + side * half + o * thick, q + side * half])
    m.sheet("strap", rows, lambda r, c: weights(p[r]), True, density=1.5, paint=paint, hard=False)


def buckle(m, p, away, up, size, weights):
    p, away, up = (np.asarray(v, float) for v in (p, away, up))
    away = away / np.linalg.norm(away)
    up = up - away * (up @ away)
    up /= np.linalg.norm(up)
    side = np.cross(up, away)
    g = []
    for d, k in ((0, 1), (.010, 1), (.010, .55), (.004, .55)):
        g.append([p + away * d + (side * a + up * b) * size * k for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    m.sheet("buckle", g, lambda r, c: weights, True, density=1.4, paint="brass", hard=True)


def lame(m, grid, inside, weights, paint, flip=False, density=1.5):
    """Una lastra coi suoi due lati e lo spessore."""
    wc.slab(m, "lame", grid, inside, weights, paint, "dark", "edge", flip, density)


def body_plate(m, levels, span, paint, weights=body, thick=.014, n=9, density=1.5, curve=None):
    """Una lastra sul busto: levels = (quota, staccata, quanto sporge in mezzo)."""
    a = np.linspace(span[0], span[1], n)
    mid = (span[0] + span[1]) / 2
    ridge = lambda d: max(1 - abs(d - mid) / (span[1] - mid), 0) ** 1.4
    # curve(riga, quanto è in fuori da 0 a 1) = di quanto sale lì l'orlo: scollo, giro delle braccia, punta sulla pancia.
    ys = np.array([[y + (curve(k, abs(d - mid) / (span[1] - mid)) if curve else 0) for d in a] for k, (y, _o, _r) in enumerate(levels)])
    out = np.array([[on(ys[k, c], d, o + r * ridge(d)) for c, d in enumerate(a)] for k, (_y, o, r) in enumerate(levels)])
    inn = np.array([[on(ys[k, c], d, o + r * ridge(d) - thick) for c, d in enumerate(a)] for k, (_y, o, r) in enumerate(levels)])
    lame(m, out, inn, lambda r, c: weights(out[r, c]), paint, density=density)


def arm_plate(m, side, spots, half, weights, paint="steel", mid=90, n=8, thick=.012, peak=0.0):
    """Una lastra a tegola attorno al braccio: spots = (quanto lontano dalla spalla, largo, spesso)."""
    f = sided(side)
    a = np.radians(np.linspace(mid - half, mid + half, n))
    ridge = lambda t: peak * max(1 - abs(np.degrees(t) - mid) / half, 0) ** 1.2
    g = [np.array([[f(tm.along(d) - INWARD * (w - less + ridge(t)) * np.sin(t) + np.array((0, 0, 1)) * (z - less + ridge(t) * .5) * np.cos(t)) for t in a] for d, w, z in spots]) for less in (0, thick)]
    lame(m, g[0], g[1], (lambda r, c: weights(spots[r][0])) if callable(weights) else (lambda r, c: weights), paint, side == "R")


# --- I pezzi -----------------------------------------------------------------------------------
def spallaccio(m):
    """Una spalla sola, la destra: tre lastre grosse che si coprono, tenute da una cinghia di traverso."""
    mixed = {"chest": .42, "armR": .58}
    arm_plate(m, "R", [(.085, .083, .098), (.150, .090, .098), (.200, .092, .096)], 74, {"armR": 1}, peak=.004)
    arm_plate(m, "R", [(.020, .092, .110), (.080, .101, .114), (.132, .108, .114)], 80, {"armR": .9, "chest": .1}, peak=.008)
    arm_plate(m, "R", [(-.092, .046, .070), (-.070, .078, .098), (-.020, .102, .118), (.035, .114, .124), (.078, .122, .124)], 88, mixed, peak=.014, n=10)
    # Il bordo alzato verso il collo: ferma un colpo che scivola.
    f = sided("R")
    lip = np.array([[(.098 + .030 * k, 1.402 - .012 * abs(z) / .09 + .052 * (1 - k) * (1 - (z / .115) ** 2), z) for z in np.linspace(.092, -.092, 7)] for k in (0, 1)])
    g = np.array([[f(p) for p in r] for r in lip])
    lame(m, g, g + (-.010, -.004, 0), lambda r, c: mixed, "steel", True)
    strap(m, [(1.392, -28, .012), (1.345, -16, .008), (1.275, 4, .006), (1.200, 26, .006), (1.130, 54, .006), (1.090, 92, .008), (1.110, 128, .008), (1.180, 158, .008), (1.270, 184, .008), (1.350, 206, .010), (1.394, 216, .014)], .019, out=.004 + OVER[0])
    buckle(m, on(1.250, 11, .014 + OVER[0]), (.1, 0, 1), (-.4, 1, 0), .026, body(on(1.25, 11)))


def cerata(m):
    """Una cerata su una spalla sola: copre il braccio destro, dietro cade fin sotto la cintura."""
    levels = np.array(((1.436, .082, .084), (1.410, .134, .100), (1.374, .214, .118), (1.310, .278, .136), (1.220, .340, .152), (1.120, .398, .164), (1.020, .448, .172), (.900, .470, .184)))
    turns = np.linspace(42, -212, 17)
    hem = lambda d: .900 + .30 * smooth(-70, 42, d) + .05 * smooth(-150, -212, d) + .016 * np.sin(d * .21)
    rows, inn = [], []
    for y, _x, _z in levels:
        out, back = [], []
        for d in turns:
            yy = 1.436 - (1.436 - y) * (1.436 - hem(d)) / (1.436 - .900)
            wide, deep = (np.interp(-yy, -levels[:, 0], levels[:, k]) for k in (1, 2))
            a = np.radians(d)
            wave = 1 + .075 * np.sin(np.radians(d * 5.2)) * smooth(1.36, 1.05, yy)
            # Dalla parte del braccio nudo segue il busto, non il braccio.
            x = wide * np.sin(a) if d < 0 else np.interp(d, (0, 42), (0, .118))
            if d < -180:
                x = abs(np.sin(a)) * .24
            p = np.array((x * wave, yy, deep * wave * np.cos(a) - .006))
            out.append(p)
            back.append(p * (.965, 1, .955))
        rows.append(out)
        inn.append(back)
    rows, inn = np.array(rows), np.array(inn)

    def weigh(r, c):
        p = rows[r, c]
        pull = .86 * float(smooth(.09, .27, -p[0]))
        w = {k: v * (1 - pull) for k, v in blend(BODY, max(p[1], 1.02)).items()}
        w["armR"] = pull
        return w

    wc.slab(m, "wax", rows, inn, weigh, "wax", "waxin", "waxrim", True, 1.2)
    # La mantellina corta cucita sopra: due strati, l'acqua non passa.
    k = np.array([0, 1, 2, 3])
    top = np.array([[rows[r, c] + (rows[r, c] - (0, rows[r, c][1], 0)) * .07 + (0, .006, 0) for c in range(len(turns))] for r in k])
    wc.slab(m, "wax", top, top * (.975, 1, .97), lambda r, c: weigh(k[r], c), "yoke", "waxin", "waxrim", True, 1.2)
    # La cinghia che la chiude sul petto.
    strap(m, [(1.352, 26, .034), (1.340, 40, .022), (1.315, 60, .012), (1.285, 88, .010), (1.275, 118, .010), (1.290, 150, .014)], .021)
    buckle(m, on(1.350, 31, .040), (.4, 0, 1), (0, 1, 0), .025, {"chest": 1})


def gilet(m):
    """Un gilet imbottito da lavoro: spesso, corto, aperto davanti e chiuso da tre cinghie, tasche sul petto."""
    levels = ((1.408, .012), (1.386, .024), (1.345, .030), (1.280, .034), (1.200, .036), (1.110, .038), (1.040, .036), (1.000, .034), (.992, .014))
    turns = np.concatenate([[9], np.linspace(20, 340, 17), [351]])
    out = np.array([[on(y, d, o - (.010 if d in (9, 351) else 0)) for d in turns] for y, o in levels])
    m.sheet("vest", out, lambda r, c: body(out[r, c]), False, False, density=1.6, paint="quilt")
    for side in "LR":
        # Il giromanica bordato di cuoio.
        g = wc.tube(ARM, [(tm.along(d), a, b) for d, a, b in ((-.010, .060, .074), (-.016, .080, .094), (.010, .086, .098), (.026, .078, .090), (.022, .056, .070))], 12, 15)
        g = np.array([[sided(side)(p) for p in r] for r in g])
        m.sheet("hole", g, lambda r, c: {"arm" + side: .62, "chest": .38}, True, side == "R", density=1.3, paint="trim")
    for y in (1.300, 1.180, 1.060):
        strap(m, [(y, d, .034) for d in (-24, -12, 0, 12, 24)], .013, thick=.008)
        buckle(m, on(y, 0, .046), (0, 0, 1), (0, 1, 0), .019, body(on(y, 0)))
    # Una tasca grande a sinistra, a destra quattro fiale in fila.
    pouch(m, on(1.130, 44, .040), 44, (.046, .050, .021), body(on(1.13, 40)))
    pouch(m, on(1.265, 40, .038), 40, (.040, .030, .015), body(on(1.26, 40)))
    for k in range(4):
        d = -30 - k * 9.5
        p = on(1.262, d, .048)
        g = [ring(p + (0, h, 0), r, r, 6) for h, r in ((.050, .002), (.050, .0095), (.034, .0105), (.030, .0125), (-.044, .0125), (-.048, .004))]
        m.sheet("vial", g, lambda r, c, p=p: body(p), True, density=1.5, paint="vial")
    strap(m, [(1.250, d, .056) for d in (-24, -34, -44, -54, -64, -70)], .012, thick=.006)
    # Dietro: la maniglia per tirarlo su e due fettucce.
    for y in (1.27, 1.15):
        strap(m, [(y, d, .034) for d in np.linspace(120, 240, 9)], .011, thick=.006)


def pouch(m, p, degrees, half, weights, paint="pouch"):
    """Una tasca di cuoio con la patta: un sacchetto smussato, girato in fuori."""
    a = np.radians(degrees)
    out, side, up = np.array((np.sin(a), 0, np.cos(a))), np.array((np.cos(a), 0, -np.sin(a))), np.array((0, 1.0, 0))
    w, h, d = half
    rows = []
    for z, k in ((-d, .96), (d * .55, 1), (d, .84)):
        rows.append([p + out * z + side * w * x * k + up * h * y * k for x, y in ((-.8, -1), (.8, -1), (1, -.75), (1, 1), (-1, 1), (-1, -.75))])
    rows = np.array(rows)
    rows = np.concatenate([rows, np.repeat(rows[-1].mean(axis=0)[None, None], 6, 1)])
    m.sheet("pouch", rows, lambda r, c: weights, True, density=1.6, paint=paint)
    flap = np.array([[p + out * z + side * w * x * 1.08 + up * h * y for x in (-1, -.35, .35, 1)] for z, y in ((-d, 1.06), (d * .9, 1.08), (d * 1.22, .75), (d * 1.24, .10))])
    flap[-1, 1:3] -= up * h * .22
    m.sheet("flap", flap, lambda r, c: weights, False, False, density=1.6, paint="flap")
    m.sheet("flap", flap - out * .004, lambda r, c: weights, False, True, density=.6, paint="dark")


def corazza(m):
    """Mezza corazza da strada: il petto di ferro battuto, gonfio e con la costola in mezzo, e due lame sulla pancia."""
    low = lambda k, t: -.034 * (1 - t) ** 1.3 + .010 * t
    body_plate(m, [(1.090, .034, .022), (1.050, .046, .026), (1.000, .060, .026)], (-78, 78), "steel", n=11, curve=low)
    body_plate(m, [(1.150, .034, .026), (1.108, .046, .032), (1.062, .056, .032)], (-76, 76), "steel", n=11, curve=low)

    def chest(k, t):
        # Lo scollo scende in mezzo, le braccia hanno il loro giro, la pancia finisce a punta.
        top = np.interp(t, (0, .38, .62, 1), (-.052, -.006, .012, -.118))
        return (top, top * .55, top * .12, 0, low(k, t) * .7, low(k, t))[k]

    body_plate(m, [(1.390, .012, .002), (1.352, .034, .016), (1.292, .050, .046), (1.222, .054, .056), (1.160, .050, .046), (1.118, .060, .040)], (-74, 74), "steelbig", n=13, thick=.018, curve=chest)
    back = lambda k, t: (np.interp(t, (0, .5, 1), (-.02, .0, -.10)), 0, 0, low(k, t))[k]
    body_plate(m, [(1.386, .018, .002), (1.310, .034, .008), (1.200, .036, .012), (1.090, .046, .012)], (106, 254), "steelbig", n=11, curve=back)
    for s in (1, -1):
        strap(m, [(1.352, s * 40, .046), (1.392, s * 46, .030), (1.414, s * 60, .020), (1.416, s * 100, .018), (1.400, s * 134, .024), (1.360, s * 146, .038)], .021, thick=.010)
        buckle(m, on(1.362, s * 42, .056), (s * .5, .3, 1), (0, 1, 0), .024, {"chest": 1})
        for y in (1.205, 1.075):
            strap(m, [(y, s * d, .040 - .014 * (1 - abs(d - 92) / 36)) for d in (58, 74, 92, 110, 126)], .015, thick=.009)
            buckle(m, on(y, s * 92, .036), (s, 0, 0), (0, 1, 0), .018, body(on(y, s * 92)))


def guantone(m):
    """Il guanto della presa, il sinistro solo: cuoio spesso fin sopra il gomito, tre lastre sull'avambraccio."""
    w = lambda d: blend([(.16, {"armL": .55, "foreL": .45}), (.25, {"armL": .2, "foreL": .8}), (.30, {"foreL": 1})], d)
    tm.cuffed(m, "glove", "L", [(.170, .060, .066), (.166, .096, .102), (.186, .102, .108), (.245, .092, .100), (.300, .080, .088), (.360, .076, .084), (.440, .062, .070), (.515, .050, .060), (.540, .038, .048)], w, "thick", 1.5, 12)
    for k, (a, b, wide) in enumerate(((.418, .520, .076), (.326, .446, .092), (.226, .356, .108))):
        arm_plate(m, "L", [(a, wide - .010, wide - .004), ((a + b) / 2, wide - .006, wide + .002), (b, wide + .010, wide + .014)], 66, w((a + b) / 2 + .06), peak=.008, n=8)
    for d, r in ((.212, .106), (.395, .083)):
        g = wc.tube(ARM, [(tm.along(d + e), r + q, r + .004 + q) for e, q in ((-.011, -.006), (-.011, .004), (.011, .004), (.011, -.006))], 12, 15)
        m.sheet("strap", g, lambda r_, c, d=d: w(d), True, density=1.3, paint="strap")
    tm.hand(m, "L", 1.18, "thickhand")
    # Le nocche ferrate.
    at = tb.UPPER + tb.FORE
    arm_plate(m, "L", [(at + .006, .050, .062), (at + .060, .056, .072), (at + .106, .052, .068)], 58, {"handL": 1}, peak=.004, n=7)


def cima(m):
    """Un bracciale destro con la cima avvolta e il rampino pronto."""
    w = {"foreR": 1}
    tm.cuffed(m, "bracer", "R", [(.285, .040, .044), (.280, .054, .058), (.296, .057, .061), (.440, .046, .050), (.452, .049, .053), (.456, .034, .038)], lambda d: w, "thick", 1.5, 10)
    f = sided("R")
    for k in range(6):
        d = .312 + k * .0215
        c = f(tm.along(d))
        tilt = (k % 2 - .5) * .010
        r = .064 - k * .0018
        wc.loop(m, "rope", c, np.array(f(-INWARD)) * r + np.array(f(ARM)) * tilt, np.array((0, 0, 1)) * (r + .005), .0118, lambda p: w, "rope", n=12, sides=5)
    # Il rampino: tre punte ripiegate sul dorso dell'avambraccio.
    root, tip = tm.along(.470) - INWARD * .066, tm.along(.330) - INWARD * .096
    wc.snake(m, "hook", [f(p) for p in (tip, tip * .5 + root * .5 - INWARD * .004, root)], [.0085, .0095, .0095], 6, lambda q: w, "steelrod", density=1.4)
    for z in (-1, 0, 1):
        side = np.array((0, 0, 1.0)) * z
        out = -INWARD * (1 if z == 0 else .35)
        path = [root, root + ARM * .030 + (side + out) * .022, root + ARM * .030 + (side + out) * .050, root + ARM * .002 + (side + out) * .064, root - ARM * .030 + (side + out) * .062]
        wc.snake(m, "hook", [f(p) for p in path], [.0090, .0090, .0080, .0062, .0012], 5, lambda q: w, "steelrod", density=1.4)


def falda(m):
    """Mezza falda di cuoio pesante: lunga a sinistra e dietro, corta a destra, appesa a una cintura larga."""
    fat = lambda y: .020 + .035 * smooth(.95, .50, y)
    hem = lambda d, side: (.47 + .16 * smooth(100, 28, d) - .05 * smooth(110, 170, d) + .010 * np.sin(d * .3)) if side == "L" else .745 + .05 * smooth(120, 40, d) - .20 * smooth(120, 172, d)
    wc.skirt(m, "half", (30, 52, 76, 100, 124, 148, 168), (.975, .91, .82, .71, .59, .47), fat, hem, "hide", "waxin", "hiderim")
    rows = np.array([[on(y, d, o) for d in np.arange(14) * 360 / 14 + 12.86] for y, o in ((1.022, .012), (1.020, .026), (.985, .031), (.940, .034), (.936, .018))])
    m.sheet("wide", rows, lambda r, c: {"hips": .75, "spine": .25}, True, density=1.6, paint="wide")
    for d in (-16, 16):
        buckle(m, on(.980, d, .034), (np.sin(np.radians(d)), 0, 1), (0, 1, 0), .024, {"hips": .75, "spine": .25})


def lanterna(m):
    """Una lanterna da minatore al fianco destro, appesa a una cintura che pende storta, con due tasche."""
    strap(m, [(.955 - .040 * np.cos(np.radians(d - 250)), d, .012) for d in np.linspace(-180, 180, 21)], .017, thick=.009)
    c = np.array((-.232, .800, .030))
    w = {"hips": .75, "thighR": .25}
    part = lambda name, spots, paint, n=8: m.sheet(name, [ring(c + (0, h, 0), r, r, n, 22.5) for h, r in spots], lambda r, k: w, True, density=1.6, paint=paint)
    part("cap", ((.104, .006), (.100, .024), (.078, .034), (.066, .056), (.056, .056), (.054, .030)), "steel")
    part("glass", ((.056, .030), (.050, .038), (-.040, .038), (-.046, .030)), "glass")
    part("base", ((-.040, .030), (-.042, .054), (-.056, .058), (-.074, .052), (-.076, .010)), "steel")
    for k in range(4):
        a = np.radians(45 + 90 * k)
        o = np.array((np.sin(a), 0, np.cos(a))) * .049
        wc.snake(m, "bar", [c + o + (0, h, 0) for h in (.060, .006, -.048)], [.0052] * 3, 4, lambda q: w, "steelrod")
    wc.loop(m, "ring", c + (0, .126, 0), (0, .026, 0), (0, 0, .026), .0055, lambda p: w, "steelrod", n=8, sides=4)
    for d in (64, 104):
        pouch(m, on(.900, d, .034), d, (.043, .046, .024), body(on(.90, d)))


def leg_plate(m, side, spots, half, weights, paint="steel", peak=.010, thick=.012, n=7):
    """Una lastra davanti alla gamba: spots = (quota, centro x, centro z, largo, spesso)."""
    f = sided(side)
    a = np.radians(np.linspace(-half, half, n))
    ridge = lambda t: peak * max(1 - abs(np.degrees(t)) / half, 0) ** 1.2
    g = [np.array([[f(np.array((x + (w - less) * np.sin(t), y, z + (d - less + ridge(t)) * np.cos(t)))) for t in a] for y, x, z, w, d in spots]) for less in (0, thick)]
    lame(m, g[0], g[1], lambda r, c: weights(spots[r][0]) if callable(weights) else weights, paint, side == "R")


def gambale(m):
    """Una gamba sola, la sinistra: coscia, ginocchio con l'ala di fuori e stinco, in ferro pesante."""
    thigh, shin = {"thighL": 1}, {"shinL": 1}
    leg_plate(m, "L", [(.800, .088, .002, .086, .104), (.720, .096, .006, .088, .102), (.630, .103, .010, .082, .094), (.585, .105, .014, .082, .096)], 82, thigh)
    leg_plate(m, "L", [(.440, .109, .000, .080, .092), (.380, .110, -.004, .084, .096), (.280, .110, -.008, .078, .088), (.170, .110, -.012, .064, .078), (.120, .110, -.006, .066, .086)], 84, shin)
    leg_plate(m, "L", [(.590, .105, .016, .080, .098), (.545, .106, .016, .092, .118), (.500, .107, .014, .094, .122), (.455, .108, .004, .086, .108), (.420, .109, .000, .082, .098)], 88, {"thighL": .5, "shinL": .5}, "steelbig", .020)
    # L'ala: un ventaglio di ferro sul lato del ginocchio.
    fan = np.array([[(.196, .562, .040), (.206, .512, .050), (.196, .458, .036)], [(.214, .580, -.012), (.230, .510, -.022), (.214, .440, -.012)], [(.206, .570, -.056), (.216, .510, -.078), (.206, .452, -.052)]])
    lame(m, fan, fan - (.010, 0, 0), lambda r, c: {"thighL": .5, "shinL": .5}, "steel", True)
    for y, x, z, r, d, w in ((.760, .090, .002, .086, .098, thigh), (.655, .100, .008, .078, .088, thigh), (.350, .110, -.004, .083, .092, shin), (.215, .110, -.010, .068, .080, shin)):
        g = [ring((x, y + h, z), r + q, d + q, 12, 15) for h, q in ((.013, -.010), (.013, .003), (-.013, .003), (-.013, -.010))]
        m.sheet("strap", g, lambda r_, c, w=w: w, True, density=1.3, paint="strap")


def stivaloni(m):
    """Stivaloni da palude: tela cerata fino a mezza coscia, col risvolto largo e due tiranti appesi alla cintura."""
    for side in "LR":
        f, flip = sided(side), side == "R"
        spots = ((.700, .097, .004, .074, .084), (.722, .096, .004, .108, .116), (.716, .096, .004, .116, .124), (.628, .103, .010, .102, .110), (.634, .103, .010, .082, .092), (.545, .106, .018, .073, .084), (.500, .107, .012, .070, .080), (.440, .109, .000, .074, .084),
                 (.340, .110, -.004, .072, .080), (.230, .110, -.010, .062, .074), (.150, .111, -.010, .058, .070), (.105, .111, -.006, .062, .074))
        g = np.array([[f(p) for p in ring((x, y, z), wx, wz, 12, 15)] for y, x, z, wx, wz in spots])
        levels = [(.10, {"foot" + side: .5, "shin" + side: .5}), (.17, {"shin" + side: 1}), (.43, {"shin" + side: 1}), (.50, {"shin" + side: .5, "thigh" + side: .5}), (.57, {"thigh" + side: 1})]
        m.sheet("wader", g, lambda r, c, w=levels: blend(w, spots[r][0]), True, flip, density=1.4, paint="wader")
        for y, x, z, wx, wz in ((.470, .108, .006, .079, .089), (.185, .110, -.010, .065, .077)):
            b = np.array([[f(p) for p in ring((x, y + h, z), wx + q, wz + q, 12, 15)] for h, q in ((.012, -.008), (.012, .004), (-.012, .004), (-.012, -.008))])
            m.sheet("strap", b, lambda r_, c, y=y, w=levels: blend(w, y), True, flip, density=1.3, paint="strap")
        # Il tirante: dalla cintura al risvolto, sul fianco.
        s = 1 if side == "L" else -1
        path = np.array(((.150, .955, .030), (.158, .880, .034), (.174, .800, .034), (.202, .705, .030))) * (s, 1, 1)
        w = ({"hips": 1}, {"hips": .7, "thigh" + side: .3}, {"hips": .25, "thigh" + side: .75}, {"thigh" + side: 1})
        rows = [[p + (0, 0, -.014), p + (s * .007, 0, -.014), p + (s * .007, 0, .014), p + (0, 0, .014)] for p in path]
        m.sheet("strap", rows, lambda r, c, w=w: w[r], True, density=1.4, paint="strap")
        buckle(m, path[2] + (s * .007, 0, 0), (s, .2, 0), (0, 1, 0), .019, w[2])
        # La toppa sul ginocchio e il puntale di ferro.
        cap = [ring((.112, y, .100), wx, wz, 9, 20) for y, wx, wz in ((.112, .030, .030), (.088, .058, .084), (.048, .066, .108), (.004, .066, .112))]
        m.sheet("toe", np.array([[f(p) for p in q] for q in cap]), lambda r, c, w={"foot" + side: 1}: w, True, flip, density=1.3, paint="toecap")


def zaino(m):
    """Il telaio da strada: sacca, coperta arrotolata sotto, e la pertica col laccio da accalappiatore."""
    w = {"chest": .8, "spine": .2}
    rows = []
    for z, k, low, high in ((-.118, .90, 1.105, 1.372), (-.150, 1, 1.085, 1.384), (-.235, 1, 1.080, 1.372), (-.268, .84, 1.104, 1.340)):
        wide = .128 * k
        rows.append([(-wide * .8, low, z), (-wide, low + .03, z), (-wide, high - .04, z), (-wide * .7, high, z), (wide * .7, high, z), (wide, high - .04, z), (wide, low + .03, z), (wide * .8, low, z)])
    rows = np.array(rows)
    rows = np.concatenate([rows, np.repeat(rows[-1].mean(axis=0)[None, None], 8, 1)])
    m.sheet("pack", rows, lambda r, c: w, True, density=1.5, paint="pack")
    lid = np.array([[(x * .138, y, z) for x in (-1, -.4, .4, 1)] for y, z in ((1.386, -.112), (1.404, -.180), (1.394, -.250), (1.350, -.286), (1.270, -.290), (1.225, -.284))])
    m.sheet("lid", lid, lambda r, c: w, False, True, density=1.4, paint="lid")
    m.sheet("lid", lid - (0, .010, -.008), lambda r, c: w, False, False, density=.5, paint="dark")
    g = [[(x, 1.030 + r * np.cos(a), -.190 + r * np.sin(a)) for a in np.arange(9) * 2 * np.pi / 9] for x, r in ((-.200, .003), (-.200, .036), (-.196, .056), (-.10, .060), (.10, .060), (.196, .056), (.200, .036), (.200, .003))]
    m.sheet("roll", g, lambda r, c: {"spine": .6, "chest": .4}, True, density=1.4, paint="roll2")
    for x in (-.115, .115):
        g = [[(x + e, 1.030 + (r + q) * np.cos(a), -.190 + (r + q) * np.sin(a)) for a in np.arange(9) * 2 * np.pi / 9] for (e, q), r in zip(((-.012, -.004), (-.012, .007), (.012, .007), (.012, -.004)), (.060,) * 4)]
        m.sheet("strap", g, lambda r_, c: {"spine": .6, "chest": .4}, True, density=1.2, paint="strap")
        wc.snake(m, "post", [(x * 1.16, 1.02, -.128), (x * 1.16, 1.22, -.134), (x * 1.10, 1.415, -.128)], [.0095] * 3, 5, lambda q: w, "steelrod", density=1.2)
    # Gli spallacci davanti.
    for s in (1, -1):
        strap(m, [(1.090, s * 96, .012), (1.150, s * 76, .010), (1.230, s * 58, .008), (1.310, s * 44, .008), (1.370, s * 42, .010), (1.404, s * 58, .014), (1.408, s * 104, .016), (1.388, s * 140, .020)], .019, thick=.011, out=.004 + OVER[0])
        buckle(m, on(1.255, s * 53, .020 + OVER[0]), (s * .8, 0, 1), (0, 1, 0), .022, body(on(1.255, s * 53)))
    # La pertica: legno, puntale di ferro e il laccio in cima.
    low, high = np.array((-.196, .955, -.215)), np.array((-.150, 1.830, -.175))
    way = (high - low) / np.linalg.norm(high - low)
    wc.snake(m, "pole", [low + (high - low) * t for t in (0, .35, .7, 1)], [.0125, .0130, .0125, .0120], 6, lambda q: w, "wood", density=1.2)
    for a, b in ((0, .09), (.90, 1.0)):
        wc.snake(m, "ferrule", [low + (high - low) * t for t in (a, (a + b) / 2, b)], [.0165] * 3, 6, lambda q: w, "steelrod", density=1.3)
    top = high + way * .10
    wc.loop(m, "noose", top + (.03, .03, 0), way * .115 + np.array((.02, 0, 0)), np.array((.082, 0, .020)), .0075, lambda p: w, "rope", n=16, sides=5)
    wc.snake(m, "rope", [high - way * .02 + (.016, 0, .010), high - way * .30 + (.018, 0, .012), high - way * .52 + (.017, 0, .012)], [.0075] * 3, 5, lambda q: w, "rope", density=1.1)


def on_head(y, degrees, out):
    p, away = tb.on_skull(y, degrees)
    return p + away * out


def cappuccio(m):
    """Un cappuccio profondo di tela cerata, con la visiera rigida che fa ombra agli occhi e la punta che cade dietro."""
    # Quota, mezza larghezza, quanto va avanti, quanto indietro, da che grado comincia (0 = chiuso davanti).
    levels = ((1.800, .003, .004, .060, 0), (1.793, .024, .056, .096, 0), (1.768, .060, .100, .134, 0), (1.732, .093, .126, .164, 0), (1.698, .111, .124, .172, 34), (1.652, .122, .118, .152, 48), (1.600, .120, .112, .122, 54),
              (1.545, .116, .106, .110, 56), (1.490, .113, .100, .112, 54), (1.440, .122, .104, .122, 46))
    rows = []
    for y, rx, ahead, behind, start in levels:
        turn = np.radians(np.linspace(start, 360 - start, 19))
        s, c = np.sin(turn), np.cos(turn)
        rows.append(np.stack([rx * np.sign(s) * np.abs(s) ** .92, y - float(np.interp(y, (1.44, 1.60, 1.70, 1.79), (.012, .016, .030, .046))) * np.maximum(-c, 0) ** 1.5, np.where(c > 0, ahead, behind) * c - .012], 1))
    rows = np.array([tm.grown(r) for r in rows])
    weigh = lambda r, c: {"head": 1} if levels[r][0] > 1.52 else {"head": .55, "neck": .45}
    m.sheet("hood", rows, weigh, False, False, density=1.7, paint="hood2")
    m.sheet("hood", rows[1:] * (.955, 1, .955) + (0, -.004, -.004), lambda r, c: weigh(r + 1, c), False, True, density=.6, paint="dark")
    # Il bordo dell'apertura: in alto sporge e fa da visiera.
    edge = np.concatenate([rows[4:, 0][::-1], rows[3, :1], rows[4:, -1]])
    who = [len(levels) - 1 - k for k in range(len(levels) - 4)] + [3] + list(range(4, len(levels)))
    high = np.array([float(smooth(1.66, 1.75, levels[k][0])) for k in who])
    front, under = np.zeros_like(edge), np.zeros_like(edge)
    front[:, 2] = .016 + .050 * high
    front[:, 0] = np.sign(edge[:, 0]) * .006
    front[:, 1] = -.030 * high
    under[:, 2] = .004 + .044 * high
    under[:, 1] = -.016 - .028 * high
    grid = np.array([edge - (0, 0, .004), edge + front, edge + under])
    w = lambda r, c: weigh(who[c], 0)
    m.sheet("brim", grid, w, False, True, density=1.6, paint="trim", settled=True)
    m.sheet("brim", grid - (0, .003, .002), w, False, False, density=.6, paint="dark", settled=True)


def occhialoni(m):
    """Occhialoni da saldatore tirati su sulla fronte."""
    pts = [(1.688 - .016 * np.cos(np.radians(d)) * -1, d) for d in np.linspace(-180, 180, 19)]
    p = np.array([tm.grown(np.array([on_head(y, d, .019)]))[0] for y, d in pts])
    out = np.array([tm.grown(np.array([on_head(y, d, .050)]))[0] for y, d in pts]) - p
    ribbon(m, p, out, .014, "strap", .007, lambda q: {"head": 1})
    for s in (1, -1):
        c = tm.grown(np.array([(s * .042, 1.704, .112)]))[0]
        wc.puck(m, "cup", c - np.array((s * .28, .26, 1)) * .012, (s * .28, .26, 1), .040, .046, {"head": 1}, "lens", n=10, hole=.74, sunk=.28, density=2.0)
    wc.snake(m, "bridge", tm.grown(np.array([(-.018, 1.704, .142), (0, 1.710, .146), (.018, 1.704, .142)])), [.008] * 3, 5, lambda q: {"head": 1}, "steelrod", density=1.4)


PIECES = dict(spallaccio=spallaccio, cerata=cerata, gilet=gilet, corazza=corazza, guantone=guantone, cima=cima, falda=falda, lanterna=lanterna, gambale=gambale, stivaloni=stivaloni, zaino=zaino, cappuccio=cappuccio, occhialoni=occhialoni)


# --- I materiali: toni pieni, segni disegnati, mai macchie --------------------------------------
def near_edge(t):
    return np.minimum(np.minimum(t["u"], 1 - t["u"]) * t["w"], np.minimum(t["v"], 1 - t["v"]) * t["h"])


def scratches(t, seed, many=7, long=.10):
    """Graffi: pochi, lunghi, ognuno al suo posto."""
    rng = np.random.default_rng(seed + int(abs(t["p"][:, 1].mean()) * 1000))
    x, y = t["u"] * t["w"], t["v"] * t["h"]
    out = np.zeros(len(x))
    for _ in range(many):
        a = np.array((rng.uniform(0, t["w"]), rng.uniform(0, t["h"])))
        q = rng.uniform(-.9, .9)
        d = np.array((np.cos(q), np.sin(q)))
        s = (x - a[0]) * d[0] + (y - a[1]) * d[1]
        off = np.abs((x - a[0]) * d[1] - (y - a[1]) * d[0])
        out = np.where((off < .0034) & (s > 0) & (s < rng.uniform(.4, 1) * long), 1, out)
    return out


def paint_steel(big=False):
    def go(t):
        v = .22 + t["lit"] * .62 + (noise(t["p"] * 7, 301) - .5) * .20
        out = shade(t, STEEL, v, 0)
        out = line(STEEL[4], out, scratches(t, 7, 9 if big else 4) > 0, .45)
        e = near_edge(t)
        out = line(STEEL[0], out, (e > .010) & (e < .0155), .55)
        out = line(STEEL[4], out, e < .0062, .75)
        # La ruggine cola dai ribattini, uno per angolo.
        x, y = np.minimum(t["u"], 1 - t["u"]) * t["w"], np.minimum(t["v"], 1 - t["v"]) * t["h"]
        streak = (np.abs(x - .024) < .007) & (t["v"] * t["h"] > .024) & (t["v"] * t["h"] < .070)
        out = line(RUST[2], out, streak, .55)
        out = line(STEEL[0], out, np.hypot(x - .024, y - .024) < .0110)
        return line(STEEL[4], out, np.hypot(x - .024, y - .026) < .0070)
    return go


def paint_rod(t):
    return shade(t, STEEL, .30 + t["lit"] * .70 + (noise(t["p"] * 20, 303) - .5) * .25, 0)


def paint_edge(t):
    return shade(t, STEEL, .62 + t["lit"] * .35, 0)


def paint_dark(t):
    return shade(t, STEEL, .02 + t["lit"] * .12, 0)


def paint_strap(t):
    out = shade(t, LEATHER, .30 + t["lit"] * .62 + (noise(t["p"] * 18, 311) - .5) * .16, 0)
    k = np.mod(t["v"] * t["h"], .034)
    return line(LEATHER[0], out, (np.abs(k - .017) < .0045) & (np.abs(t["u"] - np.round(t["u"] * 2) / 2) < .02), .8)


def paint_brass(t):
    return shade(t, tm.BRASS, .42 + t["lit"] * .60, 0)


def paint_wax(t):
    """Tela cerata: larghe pieghe che cadono dalla spalla, una luce lungo ogni costa."""
    fold = np.sin(np.radians(t["u"] * 243 * 5.2 - 38 * 5.2))
    v = .26 + t["lit"] * .50 + fold * .16 * smooth(.10, .5, t["v"]) + (noise(t["p"] * 4, 321) - .5) * .16
    out = shade(t, WAX, v, 0)
    d = (1 - t["v"]) * t["h"]
    out = line(WAX[0], out, np.abs(d - .030) < .0045, .6)
    out = line(WAX[4], out, (np.abs(d - .021) < .003) & (np.mod(t["u"] * t["w"], .022) < .013), .5)
    # La cucitura sulla spalla.
    return line(WAX[0], out, np.abs(t["u"] - .53) < .004, .6)


def paint_yoke(t):
    out = shade(t, WAX, .34 + t["lit"] * .54, 0)
    d = (1 - t["v"]) * t["h"]
    out = line(WAX[0], out, np.abs(d - .020) < .0040, .7)
    return line(WAX[4], out, (np.abs(d - .012) < .003) & (np.mod(t["u"] * t["w"], .022) < .013), .5)


def paint_wader(t):
    """Gomma e tela: pieghe che si ammucchiano dietro il ginocchio e alla caviglia."""
    y, x = t["p"][:, 1], np.abs(t["p"][:, 0])
    around = t["u"] * .50
    lines = [((a, y0), (a + .10, y0 - .030), 1) for a, y0 in ((.02, .560), (.16, .520), (.30, .555), (.40, .505), (.05, .455), (.24, .440), (.04, .215), (.20, .235), (.34, .205), (.12, .160), (.30, .165))]
    v = .26 + t["lit"] * .54 + (noise(t["p"] * 6, 411) - .5) * .16 + tb.strokes(around, y, lines, .0075)
    out = shade(t, WAX, v, 0)
    fold = y > .630
    out = np.where(fold[:, None] & (t["v"] < .5)[:, None], shade(t, LEATHER, .34 + t["lit"] * .56, 0), out)
    return line(LEATHER[0], out, np.abs(y - .645) < .0045, .6)


def paint_toecap(t):
    out = shade(t, STEEL, .16 + t["lit"] * .34, 0)
    return line(STEEL[3], out, scratches(t, 31, 4, .05) > 0, .5)


def paint_waxin(t):
    return shade(t, tm.LINING, .20 + t["lit"] * .50, 0)


def paint_waxrim(t):
    return shade(t, WAX, .55 + t["lit"] * .3, 0)


def paint_hide(t):
    """Cuoio pesante: rigido, segnato di traverso, scurito all'orlo."""
    v = .24 + t["lit"] * .56 + (noise(t["p"] * (5, 3, 5), 331) - .5) * .20 - .22 * smooth(.72, 1, t["v"])
    out = shade(t, LEATHER, v, 0)
    out = line(LEATHER[4], out, scratches(t, 21, 8, .12) > 0, .40)
    e = np.minimum(t["u"], 1 - t["u"]) * t["w"]
    low = (1 - t["v"]) * t["h"]
    e = np.minimum(e, low)
    out = line(LEATHER[0], out, np.abs(e - .020) < .0045, .7)
    return line(ROPE[2], out, (np.abs(e - .013) < .0032) & (np.mod((t["u"] * t["w"] + t["v"] * t["h"]), .024) < .013), .55)


def paint_hiderim(t):
    return shade(t, LEATHER, .55 + t["lit"] * .35, 0)


def paint_quilt(t):
    """L'imbottitura: canne verticali, gonfie in mezzo e scure nella cucitura."""
    k = t["u"] * 26
    puff = np.abs(np.mod(k, 1) - .5) * 2
    v = .30 + t["lit"] * .52 + (.5 - puff) * .30 + (noise(t["p"] * 5, 341) - .5) * .14
    out = shade(t, QUILT, v, 0)
    out = line(QUILT[0], out, puff > .86, .75)
    d = t["v"] * t["h"]
    yoke = d < .115
    out = np.where(yoke[:, None], shade(t, LEATHER, .30 + t["lit"] * .56, 0), out)
    out = line(LEATHER[0], out, np.abs(d - .115) < .005, .8)
    low = (1 - t["v"]) * t["h"]
    out = np.where((low < .040)[:, None], shade(t, LEATHER, .30 + t["lit"] * .56, 0), out)
    return line(LEATHER[0], out, (np.abs(low - .040) < .004) | (np.minimum(t["u"], 1 - t["u"]) * t["w"] < .012), .8)


def paint_trim(t):
    return shade(t, LEATHER, .32 + t["lit"] * .60, 0)


def paint_pouch(t):
    return shade(t, LEATHER, .24 + t["lit"] * .60 + (noise(t["p"] * 15, 351) - .5) * .16, 0)


def paint_flap(t):
    out = shade(t, LEATHER, .38 + t["lit"] * .58, 0)
    e = np.minimum(t["u"], 1 - t["u"]) * t["w"]
    low = (1 - t["v"]) * t["h"]
    out = line(LEATHER[0], out, (np.abs(e - .009) < .003) | (np.abs(low - .009) < .003), .65)
    return line(tm.BRASS[3], out, np.hypot((t["u"] - .5) * t["w"], low - .022) < .0085)


def paint_vial(t):
    out = shade(t, hexes("0d1512 1d2f28 35564a 5b8573"), .30 + t["lit"] * .70, 0)
    return np.where((t["v"] < .28)[:, None], shade(t, ROPE, .35 + t["lit"] * .5, 0), out)


def paint_thick(t):
    v = .24 + t["lit"] * .60 + (noise(t["p"] * 11, 361) - .5) * .18
    out = shade(t, LEATHER, v, 0)
    d = t["v"] * t["h"]
    out = line(LEATHER[4], out, d < .024, .35)
    crease = np.abs(np.mod(d + np.sin(t["u"] * 12.6) * .006, .055) - .027) < .0034
    return line(LEATHER[0], out, crease & (np.abs(np.mod(t["u"] * 3, 1) - .5) < .30), .7)


def paint_thickhand(t):
    out = shade(t, LEATHER, .26 + t["lit"] * .62, 0)
    if t["name"].startswith("hand"):
        out = line(LEATHER[0], out, (t["v"] > .50) & (np.abs(np.mod(t["p"][:, 2] / .026 + .5, 1) - .5) < .13), .75)
    return out


def paint_rope(scale):
    def go(t):
        twist = np.mod(t["v"] * t["h"] / .020 + t["u"], 1)
        out = shade(t, scale, .34 + t["lit"] * .56, 0)
        return line(scale[0], out, twist < .24, .7)
    return go


def paint_wide(t):
    out = shade(t, LEATHER, .30 + t["lit"] * .60 + (noise(t["p"] * 12, 371) - .5) * .16, 0)
    y = t["p"][:, 1]
    out = line(LEATHER[0], out, np.abs(np.abs(y - .979) - .027) < .0036, .7)
    return line(tm.BRASS[3], out, (np.abs(np.mod(t["u"] * 22, 1) - .5) * t["w"] / 22 < .0062) & (np.abs(y - .979) < .0062) & (np.abs(t["p"][:, 0]) > .07))


def paint_glass(t):
    return GLASS[np.clip(np.round(3.2 - np.abs(t["v"] - .5) * 5), 0, 3).astype(int)]


def paint_lens(t):
    out = shade(t, STEEL, .30 + t["lit"] * .62, 0)
    inner = t["v"] > .80
    shine = np.sin(t["u"] * 2 * np.pi + .9) > .55
    return np.where(inner[:, None], np.where(shine[:, None], np.array((96, 108, 96.)), np.array((22, 30, 28.))), out)


def paint_pack(t):
    v = .28 + t["lit"] * .54 + (noise(t["p"] * 6, 381) - .5) * .18
    out = shade(t, WAX, v, 0)
    x, y = np.abs(t["p"][:, 0]), t["p"][:, 1]
    out = line(WAX[0], out, (np.abs(x - .070) < .0035) & (t["n"][:, 2] < -.4), .6)
    return line(WAX[0], out, np.abs(y - 1.150) < .0045, .6)


def paint_lid(t):
    out = shade(t, LEATHER, .32 + t["lit"] * .56 + (noise(t["p"] * 9, 383) - .5) * .16, 0)
    x = np.abs(t["p"][:, 0])
    out = line(LEATHER[0], out, (np.abs(x - .070) > .013) & (np.abs(x - .070) < .017), .7)
    e = np.minimum(np.minimum(t["u"], 1 - t["u"]) * t["w"], (1 - t["v"]) * t["h"])
    out = line(LEATHER[0], out, np.abs(e - .012) < .0035, .6)
    return line(tm.BRASS[3], out, (np.abs(x - .070) < .014) & (np.abs((1 - t["v"]) * t["h"] - .040) < .011))


def paint_roll2(t):
    """La coperta: righe lungo il rotolo, la chiocciola sui due capi."""
    out = shade(t, RUST, .26 + t["lit"] * .60, 0)
    side = np.abs(t["p"][:, 0]) > .1985
    r = np.hypot(t["p"][:, 1] - 1.03, t["p"][:, 2] + .19)
    out = line(RUST[0], out, side & (np.mod(r / .013 + t["u"], 1) < .3), .7)
    return line(ROPE[3], out, ~side & (np.abs(np.abs(t["p"][:, 0]) - .165) < .006), .45)


def paint_wood(t):
    return shade(t, hexes("120d09 2a1e14 463322 684e34 8a6b49"), .30 + t["lit"] * .55 + (noise(t["p"] * (60, 4, 60), 391) - .5) * .4, 0)


def paint_grip(t):
    out = shade(t, LEATHER, .30 + t["lit"] * .6, 0)
    return line(tm.BRASS[2], out, np.mod(t["v"] * 7 + t["u"], 1) < .25, .7)


def paint_hood2(t):
    p = t["p"]
    v = .26 + t["lit"] * .56 + (noise(p * (7, 5, 7), 401) - .5) * .22
    out = shade(t, WAX, v, 0)
    out = line(WAX[0], out, np.abs(np.abs(p[:, 0]) - .040) < .0036, .65)
    return line(WAX[4], out, (np.abs(np.abs(p[:, 0]) - .047) < .0026) & (np.mod(p[:, 1] + p[:, 2], .020) < .011), .5)


PAINTERS = dict(steel=paint_steel(), steelbig=paint_steel(True), steelrod=paint_rod, edge=paint_edge, dark=paint_dark, strap=paint_strap, brass=paint_brass, wax=paint_wax, waxin=paint_waxin, yoke=paint_yoke, wader=paint_wader, toecap=paint_toecap, waxrim=paint_waxrim,
                hide=paint_hide, hiderim=paint_hiderim, quilt=paint_quilt, trim=paint_trim, pouch=paint_pouch, flap=paint_flap, vial=paint_vial, thick=paint_thick, thickhand=paint_thickhand, rope=paint_rope(ROPE),
                whip=paint_rope(LEATHER), wide=paint_wide, glass=paint_glass, lens=paint_lens, pack=paint_pack, lid=paint_lid, roll2=paint_roll2, wood=paint_wood, grip=paint_grip, hood2=paint_hood2)


def build(names):
    tm.LOOK = "bare"
    m = Model(bones(), tm.DENSITY, 1024)
    tb.torso(m)
    tb.legs(m)
    bare = tb.hand
    if "guantone" in names:
        tb.hand = lambda m, side: None if side == "L" else bare(m, side)
    tb.arms(m)
    tb.hand = bare
    tb.neck(m)
    m.density *= 1.5
    tm.scarf(m)
    m.density /= 1.5
    tb.face(m)
    tb.ears(m)
    if "cappuccio" not in names:
        tb.hair(m)
    OVER[0] = .058 if "corazza" in names else .040 if "gilet" in names else 0.0
    for n in names:
        PIECES[n](m)
    m.finish()
    m.solid = None
    learn_soles(m)
    return m


def main():
    out, tm.PAINTERS = sys.argv[1], {**tm.PAINTERS, **tb.PAINTERS, **PAINTERS}
    os.makedirs(out, exist_ok=True)
    for arg in sys.argv[2:]:
        names = [n for n in arg.split(",") if n in PIECES]
        m = build(names)
        texture = tm.paint(m, 24)
        glow = np.zeros(texture.shape[:2], bool)
        for color in GLASS[1:]:
            glow |= (texture[:, :, :3] == np.round(color).astype(int)).all(axis=2)
        texture[glow, 3] = 128
        clips = tm.bake_clips(m)
        data = io.BytesIO()
        Image.fromarray(texture).save(data, "PNG")
        stem = os.path.join(out, "_".join(names) or "corpo")
        open(stem + ".png", "wb").write(data.getvalue())
        write_glb(stem + ".glb", m, data.getvalue(), clips, tm.FPS)
        print(arg, len(m.tris), "triangoli")


if __name__ == "__main__":
    main()
