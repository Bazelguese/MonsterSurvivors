"""I frutti dei tipi in 3D, low-poly: PROVA, fuori dal gioco (chiesti da Davide il 2026-12-26: "come
le MT"). Regola sua: forme di frutti VERI, "la stranezza è il colore e magari qualche altro
dettaglio". Quindi: frutta che si riconosce subito, del colore del tipo, col picciolo a ricciolo e
sulla buccia il disegno del suo tipo (fruit_core.design). Tre per ognuno degli 8 tipi.

    python3 tools/fruit_model.py                       sforna modello, tessuto e foto in art/fruits/
    python3 tools/fruit_model.py --only pineapple      uno solo (o --kind fire: i tre di un tipo)
    python3 tools/fruit_model.py --preview <cartella>  anche un foglio di foto per ognuno
    python3 tools/fruit_model.py --check               solo i controlli

Stesso forno dei cimeli (relic_model.py): sospesi, il centro è l'origine, il davanti è +Z."""
import os
import types

import numpy as np

import relic_model
from fruit_core import *
from model_core import rot
from relic_core import tilt

GOLDEN = np.pi * (3 - np.sqrt(5))


def around(count, top=1.0, low=-1.0):
    """Versi sparsi in modo uguale su una palla, dal punto più alto al più basso."""
    for k in range(count):
        y = top - (top - low) * (k + .5) / count
        r = np.sqrt(1 - y * y)
        yield k, np.array([np.cos(GOLDEN * k) * r, y, np.sin(GOLDEN * k) * r])


def wedge_ball(m, size, opening, paint, inside, n=10, rows=8, inner=.84, **more):
    """Una palla senza uno spicchio, davanti: buccia e le due facce del taglio."""
    lats = np.linspace(0, np.pi, rows)
    lons = np.radians(np.linspace(opening / 2, 360 - opening / 2, n))
    ball = np.array([[(np.sin(a) * np.sin(o), np.cos(a), np.sin(a) * np.cos(o)) for o in lons] for a in lats]) * size
    put(m, "skin", ball, paint, False, hard=False, **more)
    for col, flip in ((0, True), (-1, False)):
        rim = ball[:, col]
        put(m, "cut", np.stack([rim, rim * inner, rim * (0, inner, 0)], 1), inside, False, flip=flip, mark=0, tone=.16)
    return ball

# --- Fuoco -----------------------------------------------------------------------------------
def pineapple(m):
    p = round_([(.17, 0), (.14, .13), (.02, .215), (-.18, .235), (-.36, .175), (-.45, 0)], 9)
    rows = lathe(p, 12)
    put(m, "body", rows, "fire", mark=0, net=9, mottle=.2)
    for k, o in around(20, .72, -.80):
        y = -.14 + o[1] * .29
        flat = np.array([o[0], 0, o[2]]) / np.hypot(o[0], o[2])
        spike(m, flat * girth(p, y) * .98 + (0, y, 0), flat + (0, .7, 0), .055, .020, "husk", 3)
    for row, (count, lean, long) in enumerate(((6, .95, .22), (5, .50, .30), (4, .18, .36))):
        for a in ring(count, row * 40):
            o = out_of(a)
            plate(m, o * (.075 - row * .015) + (0, .13 + row * .02, 0), o * lean + (0, 1, 0), o, long, .048, "leaf", flare=.30, keel=.35, shape=((0, .9), (.5, .8), (1, .03)))
    curl(m, (0, .18, 0), .24, .055, .020, "leaf")


def bananas(m):
    # Un casco di tre: scendono dal gambo e la punta torna su.
    top = np.array([-.20, .36, 0])
    for turn, lift, size in ((-26, -24, .90), (0, 0, 1.0), (26, 22, .90)):
        way = curve([(0, .02, 0), (-.015, -.12, 0), (.035, -.36, 0), (.20, -.57, 0), (.43, -.64, 0), (.62, -.58, 0)], 10) * size
        way = way @ (rot(y=turn) @ rot(z=lift)).T + top
        put(m, "peel", pipe(way, np.array([.034, .040, .068, .088, .096, .096, .088, .070, .042, .022]) * size, 6, 30), "fire", hard=True, mottle=.18, mark=1.1, tone=.03)
        spike(m, way[-1], way[-1] - way[-2], .045, .024, "husk", 5)
    put(m, "crown", capped(lathe([(.05, .052), (.01, .078), (-.07, .066)], 6)) + top, "husk", hard=True)
    curl(m, top + (0, .03, 0), .10, .055, .034)


def pear(m):
    p = round_([(.27, 0), (.28, .07), (.20, .135), (.05, .19), (-.12, .305), (-.30, .29), (-.42, .13), (-.40, 0)], 13)
    lean = lambda q, k: q + np.array([.07 * smooth(-.1, .3, q[1]), 0, 0])
    put(m, "body", lathe(p, 12, lean), "fire", mottle=.22, dip=.08)
    curl(m, (.07, .26, 0), .15, .060, .028)
    leaf(m, (.07, .36, 0), (-.9, .30, .3), .33, .13, -.40)


# --- Acqua -----------------------------------------------------------------------------------
def apple(m):
    p = round_([(.21, 0), (.30, .11), (.285, .24), (.10, .355), (-.14, .325), (-.33, .20), (-.375, .10), (-.32, 0)], 12)

    def five(q, k):
        s = 1 + .06 * np.cos(np.arctan2(q[0], q[2]) * 5) * smooth(.05, -.35, q[1])
        return q * (s, 1, s)
    put(m, "body", lathe(p, 15, five), "water", dip=.16, mottle=.22)
    curl(m, (0, .20, 0), .20, .060, .026)
    leaf(m, (0, .33, 0), (-.9, .35, .3), .34, .135, -.40)


def strawberry(m):
    p = round_([(.24, 0), (.245, .15), (.17, .29), (.02, .30), (-.17, .20), (-.33, .09), (-.41, 0)], 11)
    put(m, "body", lathe(p, 12), "water", mottle=.2, mark=.8)
    for row, (y, count) in enumerate(((.12, 8), (.0, 8), (-.12, 7), (-.24, 5))):   # i semi, stesi sulla buccia
        for a in ring(count, row * 22):
            o = out_of(a)
            slope = o * (girth(p, y - .03) - girth(p, y + .03)) + (0, -.06, 0)
            spike(m, o * (girth(p, y + .015) + .001) + (0, y + .015, 0), slope, .050, .015, "cream", 3)
    for a in ring(7, 10):
        o = out_of(a)
        plate(m, o * .03 + (0, .265, 0), o + (0, .10, 0), (0, 1, 0), .27, .070, "leaf", flare=-.42, keel=.25, shape=((0, .5), (.45, 1), (1, .03)))
    curl(m, (0, .25, 0), .13, .058, .024, "leaf")


def dragonfruit(m):
    p = round_([(.33, 0), (.27, .15), (.06, .285), (-.15, .27), (-.33, .13), (-.39, 0)], 10)
    put(m, "body", lathe(p, 11), "water", mottle=.22)
    # Le squame carnose della pitaya, con la punta verde.
    for row, (y, count, long, wide) in enumerate(((-.22, 5, .21, .115), (-.03, 5, .27, .135), (.15, 5, .29, .115))):
        for a in ring(count, row * 36):
            o = out_of(a)
            base, up = o * girth(p, y) * .97 + (0, y - .02, 0), o * (.62 - row * .14) + (0, 1, 0)
            plate(m, base, up, o, long, wide, "water", flare=.34, tone=.02, mark=0, edge=-.14, shape=((0, 1), (.45, .78), (.78, .36)))
            u = up / np.linalg.norm(up)
            out = o - u * (o @ u)
            out /= np.linalg.norm(out)
            spike(m, base + u * long * .74 + out * long * .34 * .56, u + out * .75, long * .34, wide * .30, "leaf", 4)
    curl(m, (0, .30, 0), .12, .060, .030, "leaf")


# --- Terra -----------------------------------------------------------------------------------
def grapes(m):
    rng = np.random.default_rng(4)
    for y, count, r in ((.15, 5, .20), (.01, 5, .205), (-.13, 4, .155), (-.27, 3, .095), (-.39, 1, 0)):
        for a in ring(count, y * 300):
            orb(m, out_of(a) * r + (0, y + rng.uniform(-.02, .02), 0), rng.uniform(.108, .128), "earth", 6, 5, tone=rng.uniform(-.06, .08), mottle=.1, mark=1.5)
    orb(m, (0, .20, 0), .12, "earth", 5, 3, tone=-.1, mark=0)
    curl(m, (0, .27, 0), .14, .060, .026)
    leaf(m, (0, .35, 0), (-.85, .12, .40), .33, .15, -.45)


def pomegranate(m):
    # Spaccata: si vedono i chicchi.
    wedge_ball(m, (.36, .345, .36), 88, "earth", "cream", dip=.10, mark=1.35)
    rng = np.random.default_rng(12)
    for y, count in ((.20, 2), (.10, 4), (-.01, 4), (-.12, 4), (-.22, 2)):
        for k in range(count):
            a = np.radians((k - (count - 1) / 2) * 20 + rng.uniform(-4, 4))
            r = np.sqrt(max(.33 ** 2 - y * y, 0)) * .80
            orb(m, (np.sin(a) * r, y, np.cos(a) * r), .055, "earth_glow", 5, 4)
    put(m, "neck", capped(lathe([(.43, .085), (.37, .070), (.31, .10)], 6)), "earth", tone=-.1, mark=0)
    for a in ring(6):
        plate(m, out_of(a) * .062 + (0, .40, 0), out_of(a) * .45 + (0, 1, 0), out_of(a), .12, .048, "earth", flare=.35, tip=.3, mark=0)
    curl(m, (0, .38, 0), .12, .042, .020)


def fig(m):
    p = round_([(.40, 0), (.375, .050), (.25, .085), (.10, .21), (-.10, .32), (-.28, .27), (-.38, .12), (-.385, 0)], 13)
    put(m, "body", lathe(p, 12), "earth", ribs=12, mottle=.24, dip=.1, mark=1.35)
    put(m, "eye", capped(lathe([(-.36, .05), (-.405, .062), (-.40, .03)], 7)), "husk", hard=True)
    curl(m, (0, .37, 0), .09, .055, .032)
    leaf(m, (0, .39, 0), (-.85, .15, .45), .36, .16, -.50)


# --- Natura ----------------------------------------------------------------------------------
def cherries(m):
    p = round_([(.115, 0), (.165, .06), (.13, .145), (-.02, .20), (-.14, .13), (-.19, 0)], 9)
    knot = np.array([.02, .40, 0])
    for at, tip in (((-.215, -.17, .05), -10), ((.215, -.25, -.03), 12)):
        put(m, "cherry", lathe(p, 11) @ rot(z=tip).T + at, "nature", mottle=.16, dip=.10, mark=1.15)
        start = np.asarray(at) + rot(z=tip) @ np.array([0, .115, 0])
        put(m, "stem", pipe(curve([start, start + (.02 * np.sign(-tip), .17, 0), knot], 6), [.020, .014, .013, .013, .015, .020], 4), "husk")
    orb(m, knot, (.034, .028, .034), "husk", 5, 4)
    curl(m, knot, .07, .050, .022)
    leaf(m, knot, (-.9, .10, .35), .36, .135, -.45)


def pumpkin(m):
    rng = np.random.default_rng(8)
    n = 24
    p = round_([(.12, 0), (.195, .13), (.16, .31), (-.04, .425), (-.23, .33), (-.295, .13), (-.24, 0)], 11)
    bulge = np.tile([.86, 1.0, 1.03], n // 3) * np.repeat(rng.uniform(.95, 1.04, n // 3), 3)
    rows = lathe(p, n)
    rows[..., [0, 2]] *= bulge[None, :, None]
    put(m, "body", rows, "nature", ribs=8, dip=.16)
    put(m, "stem", capped(lathe([(.25, .050), (.17, .062), (.10, .10)], 6)), "husk", hard=True)
    curl(m, (0, .22, 0), .12, .075, .046)
    leaf(m, (0, .20, 0), (-.8, .22, .45), .34, .16, -.42)


def blackberry(m):
    rng = np.random.default_rng(5)
    for y, count, r in ((.14, 5, .165), (.02, 6, .205), (-.11, 6, .19), (-.23, 5, .135), (-.34, 3, .065)):
        for a in ring(count, y * 420):
            orb(m, out_of(a) * r + (0, y, 0), .102, "nature_glow" if rng.random() < .04 else "nature", 6, 4, tone=rng.uniform(-.12, .10), mottle=.12, mark=0, tip=-.3)
    for a in ring(5, 30):
        plate(m, out_of(a) * .02 + (0, .235, 0), out_of(a) + (0, .10, 0), (0, 1, 0), .25, .068, "leaf", flare=-.40)
    curl(m, (0, .22, 0), .14, .058, .026, "leaf")


# --- Aria ------------------------------------------------------------------------------------
def starfruit(m):
    # La carambola, tagliata in cima e inclinata: così si vede la stella.
    turn = rot(x=50) @ rot(y=36)
    p = [(.17, .43), (-.04, .42), (-.24, .27), (-.38, .06)]
    star = lambda r, y, n=10: np.array([out_of(k * np.pi / 5) * r * (1 if k % 2 == 0 else .50) + (0, y, 0) for k in range(n)])
    put(m, "star", capped(np.array([star(r, y) for y, r in p])) @ turn.T, "air", hard=True, mottle=.2, mark=.9)
    put(m, "face", np.array([star(1e-3, .175), star(.20, .175), star(.40, .173)]) @ turn.T, "air", hard=True, settled=True, tone=.26, mottle=.12, mark=0)
    put(m, "rim", np.array([star(.40, .173), star(.432, .171)]) @ turn.T, "air", settled=True, tone=-.05, mark=0)
    for k in range(5):
        o = out_of(k * 2 * np.pi / 5)
        orb(m, turn @ (o * .125 + (0, .178, 0)), np.array([.022, .032, .016]), "husk", 5, 4)
        put(m, "vein", pipe(np.array([o * .05 + (0, .176, 0), o * .19 + (0, .178, 0), o * .37 + (0, .174, 0)]) @ turn.T, [.004, .011, .003], 3), "air_glow")
    curl(m, turn @ np.array([0, -.36, 0]), -.10, .05, .030, "husk")


def physalis(m):
    # L'alchechengi: la bacca, e la carta che la chiudeva aperta all'indietro.
    p = round_([(.10, 0), (.05, .14), (-.10, .225), (-.26, .14), (-.33, 0)], 9)
    put(m, "berry", lathe(p, 12), "air", mottle=.12, mark=1.15, tone=.06)
    for a in ring(5, 0):
        o = out_of(a)
        plate(m, o * .045 + (0, .11, 0), o * .62 + (0, .60, 0), o, .46, .150, "air_leaf", flare=.42, keel=-.30, shape=((0, .30), (.25, .85), (.55, 1.0), (.82, .52), (1, .02)))
    put(m, "neck", capped(lathe([(.20, .030), (.15, .062), (.085, .09)], 6)), "air", mark=0, tone=-.1)
    curl(m, (0, .18, 0), .16, .062, .024)


def watermelon(m):
    wedge_ball(m, (.41, .35, .37), 86, "air", "air_cut", 14, 9, .5, melon=9, mark=0, dip=.10)
    curl(m, (0, .33, 0), .10, .066, .030, "leaf")
    leaf(m, (0, .36, 0), (-.85, .25, -.2), .26, .11, -.4)


# --- Fulmine ---------------------------------------------------------------------------------
def rambutan(m):
    p = round_([(.25, 0), (.20, .15), (.0, .245), (-.20, .16), (-.26, 0)], 8)
    put(m, "body", lathe(p, 9), "lightning", tone=-.10, mottle=.3)
    for k, o in around(32, .90):
        side = np.cross((0, 1, 0), o)
        root = o * .225
        put(m, "hair", pipe([root, root + o * .10 + side * .03, root + o * .17 + side * .10 - (0, .02, 0), root + o * .19 + side * .19 - (0, .06, 0)], [.026, .019, .012, .002], 3), "lightning", mark=0, tip=.62, mottle=.1)
    curl(m, (0, .24, 0), .20, .060, .028)


def cherimoya(m):
    # L'annona: un cuore a scaglie tonde.
    p = round_([(.24, 0), (.29, .12), (.22, .27), (.04, .335), (-.17, .25), (-.33, .11), (-.40, 0)], 10)
    put(m, "body", lathe(p, 11), "lightning", tone=-.22, mark=0)
    for row, (y, count, long) in enumerate(((.265, 5, .19), (.17, 7, .20), (.04, 7, .21), (-.10, 6, .21), (-.23, 5, .19))):
        for a in ring(count, row * 23):
            o = out_of(a)
            down = np.array([0, -1.0, 0]) + o * (.55 - row * .34)
            plate(m, o * girth(p, y + .05) * .94 + (0, y + .06, 0), down, o, long, .125, "lightning", flare=.10, keel=.42, mark=0, tip=.30, edge=-.16, shape=((0, .70), (.55, 1), (1.0, .42)))
    curl(m, (0, .22, 0), .18, .060, .032)
    leaf(m, (0, .32, 0), (-.9, .30, .2), .30, .12, -.4)


def cacao(m):
    n = 20
    p = round_([(.36, 0), (.33, .055), (.22, .155), (.0, .215), (-.22, .165), (-.38, .06), (-.47, 0)], 11)
    rib = lambda q, k: q * ((1.05, 1, 1.05) if k % 2 == 0 else (.87, 1, .87))
    put(m, "pod", lathe(p, n, rib) @ rot(z=-9).T, "lightning", mottle=.34, mark=.95, dip=.10)
    curl(m, (.05, .34, 0), .11, .058, .036)
    leaf(m, (.05, .38, 0), (-.9, .0, .35), .38, .11, -.55)


# --- Metallo ---------------------------------------------------------------------------------
def durian(m):
    p = round_([(.31, 0), (.24, .18), (.0, .265), (-.24, .19), (-.35, 0)], 8)
    put(m, "body", lathe(p, 9), "metal", tone=-.22, mottle=.3, mark=0)
    for k, o in around(62, .93):
        at = o * (.245, .31, .245) - (0, .02, 0)
        put(m, "thorn", pipe([at - o * .02, at + o * .115], [.062, .004], 4, 45), "metal", hard=True, mark=0, tip=.62, tone=-.05, density=.7)
    put(m, "stalk", capped(pipe([(0, .27, 0), (0, .37, 0)], [.055, .050], 6)), "steel", hard=True)
    curl(m, (0, .34, 0), .10, .062, .042, "steel")


def coconut(m):
    # Aperta: guscio peloso fuori, polpa bianca dentro, acqua accesa sul fondo.
    turn = rot(x=38)
    rng = np.random.default_rng(6)
    lats = np.radians([62, 74, 92, 112, 134, 158, 180])
    n = 13
    rows = np.array([[(np.sin(a) * np.sin(o), np.cos(a), np.sin(a) * np.cos(o)) for o in np.arange(n) * 2 * np.pi / n] for a in lats]) * (.40, .39, .40)
    rows[0, :, 1] += rng.uniform(-.035, .045, n)
    put(m, "shell", rows @ turn.T, "metal", mottle=.5, tone=-.05, mark=.95)
    lip = np.array([rows[0], rows[0] * (.93, 1, .93), rows[0] * (.76, .98, .76)])
    put(m, "lip", lip[:2] @ turn.T, "steel", settled=True, flip=True)
    put(m, "meat", lip[1:] @ turn.T, "ivory", settled=True, flip=True)
    inner = np.array([rows[0] * (.76, .98, .76), rows[2] * (.72, 1, .72) + (0, .02, 0)])
    put(m, "hollow", inner @ turn.T, "ivory", settled=True, flip=True)
    pool = np.array([inner[1], inner[1] * (.5, 1, .5), inner[1] * (.001, 1, .001)])
    put(m, "milk", pool @ turn.T, "metal_glow", settled=True, flip=True)
    curl(m, turn @ np.array([0, -.02, -.385]), .16, .062, .032, "steel")


def lemon(m):
    p = round_([(.37, 0), (.355, .055), (.27, .13), (.09, .265), (-.10, .265), (-.27, .13), (-.355, .062), (-.41, .035), (-.42, 0)], 14)
    turn = rot(z=-24)
    put(m, "body", lathe(p, 12) @ turn.T, "metal", mottle=.34)
    curl(m, turn @ np.array([0, .35, 0]), .11, .056, .028, "steel")
    leaf(m, turn @ np.array([0, .36, 0]), (.95, .10, .25), .32, .12, -.5, "steel")


# --- Corruzione ------------------------------------------------------------------------------
def avocado(m):
    # Mezzo avocado, col nocciolo che guarda.
    side = curve([(0, .42), (.075, .395), (.125, .27), (.155, .12), (.245, -.06), (.270, -.21), (.19, -.36), (0, -.43)], 11)
    outline = np.concatenate([side, side[-2:0:-1] * (-1, 1)])
    n = len(outline)
    flat = np.concatenate([outline, np.zeros((n, 1))], 1)
    mid = np.array([0, -.13, 0])
    shell = [flat + (0, 0, .03)]
    for a in (25, 52, 76):
        c, s = np.cos(np.radians(a)), np.sin(np.radians(a))
        deep = np.interp(flat[:, 1], [-.43, -.2, .1, .42], [.20, .27, .19, .10])
        shell.append((flat - mid) * (c, c * .6 + .4 * c * c, 0) + mid - np.stack([0 * deep, 0 * deep, deep * s], 1))
    shell.append(np.repeat([mid - (0, 0, .265)], n, 0))
    put(m, "skin", np.array(shell), "corruption", mottle=.4, mark=.8)
    face = flat - mid
    put(m, "face", np.array([face * k + mid + (0, 0, .03) for k in (1, .8, .55, .001)]), "corruption_half", settled=True)
    orb(m, (0, -.16, .035), (.128, .138, .115), "husk", 10, 7)
    # Il nocciolo ha una fessura accesa.
    slit = np.array([[(s * w, y, .155 - .55 * (y + .16) ** 2 * 5 - abs(s) * .004) for s in (-1, 0, 1)] for y, w in ((-.075, .002), (-.115, .020), (-.16, .028), (-.205, .020), (-.245, .002))])
    put(m, "slit", slit, "corruption_glow", False, settled=True)
    curl(m, (0, .40, -.02), .09, .055, .030)


def mangosteen(m):
    # Mezza buccia tolta: gli spicchi bianchi dentro, il cappello di foglie sopra.
    wedge_ball(m, (.35, .32, .35), 128, "corruption", "corruption", 11, 9, .80, dip=.06)
    for k in range(6):
        a = np.radians(k * 60)
        orb(m, (np.sin(a) * .125, -.01, np.cos(a) * .125), (.112, .215, .112), "ivory", 7, 6)
    for a in ring(4, 45):
        o = out_of(a)
        plate(m, o * .02 + (0, .325, 0), o + (0, .10, 0), (0, 1, 0), .255, .145, "leaf", flare=-.32, keel=.22, shape=((0, .45), (.4, 1), (.8, .8), (1, .25)), thick=.03)
    curl(m, (0, .32, 0), .13, .064, .042)


def peach(m):
    p = round_([(.24, 0), (.31, .10), (.26, .25), (.06, .355), (-.16, .315), (-.33, .15), (-.40, 0)], 12)
    cleft = np.radians(24)

    def split(q, k):
        a = np.arctan2(q[0], q[2]) - cleft
        s = 1 - .20 * np.exp(-(a / .17) ** 2) * smooth(-.40, -.20, q[1])
        return q * (s, 1, s)
    put(m, "body", lathe(p, 22, split), "corruption", mottle=.34, dip=.10)
    curl(m, (0, .24, 0), .17, .058, .030)
    leaf(m, (0, .33, 0), (.9, .25, .25), .36, .11, -.45)
    leaf(m, (0, .33, 0), (-.8, .20, .5), .30, .10, -.5)


FAMILY = types.SimpleNamespace(PAINTERS=painters())
# Nome del file: tipo, che frutto è, ricetta, giro e inclinazione della foto.
FRUITS = {
    "pineapple": ("fire", "Ananas", pineapple, 10, 8), "bananas": ("fire", "Banane", bananas, 24, 6), "pear": ("fire", "Pera", pear, 0, 8),
    "apple": ("water", "Mela", apple, 0, 12), "strawberry": ("water", "Fragola", strawberry, 10, 10), "dragonfruit": ("water", "Pitaya", dragonfruit, 10, 6),
    "grapes": ("earth", "Uva", grapes, 10, 6), "pomegranate": ("earth", "Melagrana", pomegranate, 12, 12), "fig": ("earth", "Fico", fig, 8, 6),
    "cherries": ("nature", "Ciliegie", cherries, 0, 10), "pumpkin": ("nature", "Zucca", pumpkin, 14, 18), "blackberry": ("nature", "Mora", blackberry, 0, 10),
    "starfruit": ("air", "Carambola", starfruit, 12, 14), "physalis": ("air", "Alchechengi", physalis, 18, 4), "watermelon": ("air", "Anguria", watermelon, 22, 14),
    "rambutan": ("lightning", "Rambutan", rambutan, 0, 8), "cherimoya": ("lightning", "Annona", cherimoya, 10, 8), "cacao": ("lightning", "Cacao", cacao, 10, 6),
    "durian": ("metal", "Durian", durian, 10, 8), "coconut": ("metal", "Cocco", coconut, 0, 10), "lemon": ("metal", "Limone", lemon, 0, 8),
    "avocado": ("corruption", "Avocado", avocado, 16, 6), "mangosteen": ("corruption", "Mangostano", mangosteen, 8, 12), "peach": ("corruption", "Pesca", peach, 0, 10),
}

if __name__ == "__main__":
    relic_model.main({name: (FAMILY, recipe, turn, tip, GLOW[kind]) for name, (kind, _, recipe, turn, tip) in FRUITS.items()},
                     "fruits", 512, {kind: [n for n, f in FRUITS.items() if f[0] == kind] for kind in TYPES})
