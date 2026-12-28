"""Gli otto segni della Bardatura (docs/superpowers/specs/2026-12-28-bardatura-design.md): testa, criniera,
dorso e coda dicono quale mostro c'è dentro. Li sforna tools/bard_model.py.

Un segno è un modello a parte con le ossa del corpo; quello che sta sulle ossa SIGN_BONES cresce con lo
stadio. È legato alla linea del mostro, non all'elemento: una linea nuova vuole la sua funzione e la sua voce in
SIGNS. Le forme vengono dai disegni dei mostri (art/sprites/), non inventate.
"""
import numpy as np

import bard_body as bb
from bard_body import TAIL, V, base_of, chain, cloth_paint, curve, eyes_of, paint_soul, plate, shell, shield, tube, unit
from model_core import Model, axis_rot, hexes, noise, ramp

FUR = hexes("060507 0e0c10 19161b 28242a 3b363c")
PALE = hexes("3a3234 6a5c5a 9a8984 c4b5ac e6dcd2")
WHITE = hexes("4c4e58 8a8d98 bfc2ca e6e8ec fbfcfd")
STEEL = hexes("0a0d10 1b2126 333c44 55616b 8a98a3 cfdae2")
TEAL = hexes("0a3a3c 147a74 2fc0ac 8cf0dc e8fff8")
SPARK = hexes("6a4a04 c89a10 f8d828 fff490 ffffe8")

# linea: (nome del file del mostro, come si chiama il segno, la scala della luce dal buio al chiaro, occhi della testiera accesi)
SIGNS = dict(
    fire=("furetto_mascherato", "Fiamme", "4a0f04 a83208 ee6a12 ffb42c fff2a4", 1.0),
    water=("medusa_ciclope", "Cupola e tentacoli", "071433 113a86 2c74d6 7cc0ff e6fbff", 0.0),
    earth=("talpa_geode", "Cristalli", "2c1605 7a430c c97a1a f2b64a fff0c4", 1.0),
    nature=("lumaca_felce", "Felce", "07210c 17602a 3fa53a 92dd58 ecffb8", 1.0),
    air=("colibri_vortice", "Piume", "1c3c4e 4b86a4 93cbe4 d3f1fb ffffff", 1.0),
    lightning=("lemure", "Coda ad anelli", "3e2c04 a07a08 eec41c ffec6c ffffea", 1.0),
    metal=("tartaruga_cyborg", "Guscio e punte", "12161a 3d464e 7f8d98 c6d4de ffffff", 1.0),
    corruption=("tasso_occhi", "Strisce e occhi", "2e0619 860f45 e42a78 ff80b4 ffe2ee", 1.0),
)
# Quanto è grande il segno nei tre stadi.
GROWTH = (.62, .80, 1.0)
# Le parti che sono luce: il colore lo mette lo shader.
LIGHTS = {"soul", "flame", "gem", "leaf", "glow"}


def scale(name):
    return hexes(SIGNS[name][2])


MANE = ["mane0", "mane1", "mane2"]


def spot(name):
    return V(*next(b[2] for b in bb.bones() if b[0] == name))


# --- Le forme ------------------------------------------------------------------------------------
def tongue(m, at, way, long, wide, bone, lift=.3, bend=0.0, wave=0.0, sides=3, flat=.8, paint="flame", steps=5, shape=(.55, 1, .80, .42, 0), across=(1, 0, 0), density=1.0):
    """Una lingua di fuoco, un tentacolo, un ciuffo: parte da at, va lungo way, si piega in su (lift) e di lato (bend)."""
    w, at = unit(V(*way)), V(*at)
    path = [at + w * long * s + V(bend * s * s, lift * s * s * long + wave * np.sin(s * 7) * long, 0) for s in np.linspace(0, 1, steps)]
    radii = np.interp(np.linspace(0, 1, steps), np.linspace(0, 1, len(shape)), shape) * wide
    tube(m, paint, path, radii, bone, sides, flat, across, density=density, hard=sides < 5)


def crystal(m, at, way, long, wide, bone, turn=0.0, paint="gem"):
    w, at = unit(V(*way)), V(*at)
    ref = axis_rot(w, turn) @ (np.cross(w, V(0, 0, 1)) if abs(w[2]) < .9 else V(1, 0, 0))
    tube(m, paint, [at - w * .04, at + w * long * .68, at + w * long], [wide * .8, wide, .0], bone, 5, 1.0, ref, density=1.3, hard=True)


def leaf(m, at, way, long, wide, bone, fall=.16, paint="leaf", up=(0, 1, .01)):
    """Una foglia o una penna: due facce, con la costa in mezzo."""
    w, at = unit(V(*way)), V(*at)
    o = unit(np.cross(w, V(*up)))
    n = np.cross(o, w)
    rows = [[at] * 3]
    for s, q in ((.30, .85), (.70, .90)):
        c = at + w * long * s - V(0, fall * long * s * s, 0)
        rows.append([c - o * wide * q, c + n * wide * .30, c + o * wide * q])
    rows.append([at + w * long - V(0, fall * long, 0)] * 3)
    who = (lambda r, c: {bone: 1.0}) if isinstance(bone, str) else (lambda r, c: bone(r / 3))
    for flip in (False, True):
        m.sheet(paint, rows, who, flip=flip, paint=paint, hard=True, density=1.1)


def bolt(m, at, way, long, wide, bone):
    w, at = unit(V(*way)), V(*at)
    o = unit(np.cross(w, V(.2, .3, 1)))
    tube(m, "spark", [at + w * long * s + o * wide * z for s, z in ((0, 0), (.34, 1.0), (.40, -.7), (.72, .8), (1, -.2))], np.array([.8, .7, .75, .45, .0]) * wide, bone, 3, hard=True)


def eye(m, at, out, r, bone, up=(0, 1, 0)):
    """Un occhio tondo appoggiato: lo disegna paint_eye."""
    at, out = V(*at), unit(V(*out))
    s = unit(np.cross(V(*up), out))
    u = np.cross(out, s)
    ring = lambda k, z: [at + out * z + (s * np.cos(q) + u * np.sin(q)) * r * k for q in 2 * np.pi * np.arange(8) / 8]
    m.sheet("eye", [ring(1.0, -.02), ring(1.0, .02), ring(.6, .045), [at + out * .055] * 8], lambda r_, c: {bone: 1.0}, closed=True, density=2.2)


def tail_way(points, at=0.0):
    """Le ossa della coda, una dopo l'altra, lungo una strada qualunque."""
    return chain(*[(at + (1 - at) * k / (len(TAIL) - 1), "tail%d" % k) for k in range(len(TAIL))])


# --- Gli otto ------------------------------------------------------------------------------------
def fire(m, r):
    # La mascherina: una lastra accesa sopra la testiera, coi fori degli occhi al loro posto.
    shell(m, "mask", bb.helm_rings(1, 4, .010), "head", (74, 88, 60), 7, .008, .030, paint="mask", density=2.4)
    for x, l in ((0, .46), (-.7, .36), (.7, .38)):
        tongue(m, spot("crown") + (x * .05, -.02, -.02), (x * .5, .75, -1), l, .085, "crown", .25, x * .06)
    for bone, l in zip(MANE, (.50, .47, .28)):
        for x in (-1, -.35, .35, 1):
            tongue(m, spot(bone) + (x * .09, -.05 * abs(x) - .02, r.uniform(-.04, .06)), (x * .55, .62 - .3 * abs(x) + r.uniform(-.1, .1), -1), l * r.uniform(.8, 1.2) * (1 - .2 * abs(x)), .085, bone, .22, x * .10, .02)
    way = tail_way(None)
    for x, h, l in ((0, .02, 1.10), (.8, .10, .85), (-.8, .06, .95), (.3, .34, .80), (-.35, -.20, .85)):
        tongue(m, V(*TAIL[0]) + (0, .02, .06), (x * .26, h - .12, -1), l, .125, way, .30, x * .12, .04, 4, steps=6, shape=(.45, 1, .95, .6, .28, 0))


def water(m, r):
    # La cupola della medusa, calata sulla fronte come un elmo, col suo occhio.
    c = bb.H(0, 2.075, 1.21)
    up, ahead = unit(V(0, .80, .60)), unit(V(0, -.60, .80))
    rows = []
    for a, q in ((8, 1), (38, 1), (66, 1), (88, 1.02), (100, 1.16)):
        rows.append([c + up * (np.cos(np.radians(a)) * .150 - .02) + (V(1, 0, 0) * np.sin(b) * .190 + ahead * np.cos(b) * .175) * np.sin(np.radians(a)) * q * (1 + (.10 * (-1) ** k if a == 100 else 0)) for k, b in enumerate(2 * np.pi * np.arange(10) / 10)])
    m.sheet("bell", [[c + up * .13] * 10] + rows, lambda r_, k: {"brow": 1.0}, closed=True, paint="glow", density=1.6)
    eye(m, bb.H(0, 2.075, 1.345), (0, .66, .75), .112, "brow", (0, 1, -.8))
    for bone, l in zip(MANE, (.46, .54, .40)):
        for x in (-1, -.4, .4, 1):
            tongue(m, spot(bone) + (x * .13, -.03 - .10 * abs(x), 0), (x * .60, -.42, -.80), l * r.uniform(.85, 1.15), .046, bone, -.30, x * .05, .04, 5, 1, "glow", 5, (.8, 1, .95, .9, .55))
    way = tail_way(None)
    for x, l in ((-1, .95), (-.5, 1.1), (0, 1.2), (.5, 1.05), (1, .92)):
        tongue(m, V(*TAIL[0]) + (x * .05, 0, .05), (x * .30, -.10, -1), l, .055, way, -.10, x * .05, .05, 5, 1, "glow", 6, (.8, 1, .95, .9, .85, .5))


def earth(m, r):
    for bone, n, k in (("mane0", 3, .85), ("mane1", 3, 1.05), ("mane2", 3, 1.2), ("back", 5, 1.25)):
        for j in range(n):
            x = (j - (n - 1) / 2) / max((n - 1) / 2, 1)
            z = .13 * (-1) ** j if n == 5 else 0
            crystal(m, spot(bone) + (x * .11, -.05 - .04 * abs(x), z), (x * .60 + r.uniform(-.1, .1), 1, -.50 + r.uniform(-.1, .1)), (.40 - .13 * abs(x)) * k * r.uniform(.9, 1.15), .070 * k, bone, r.uniform(0, 90), "teal" if (bone, j) in (("back", 1), ("mane1", 0)) else "gem")
    for x in (-1, 1):
        crystal(m, spot("crown") + (x * .05, -.03, 0), (x * .35, .9, -.6), .24, .050, "crown", 20)
    # Coda di roccia, con la mazza di cristalli.
    way = tail_way(None)
    tube(m, "stone", curve([V(*TAIL[0]) + (0, 0, .06), TAIL[1], TAIL[2], V(*TAIL[3]) + (0, .04, 0)], 6), [.085, .080, .070, .065, .060, .070], way, 6, density=1.0, hard=True)
    for a in range(6):
        t = a * np.pi / 3
        crystal(m, V(*TAIL[3]) + (0, .04, 0), (np.sin(t) * .85, np.cos(t) * .85, -.75), .30, .060, "tail3", a * 25, "teal" if a == 2 else "gem")
    crystal(m, V(*TAIL[3]) + (0, .04, 0), (0, .05, -1), .38, .070, "tail3", 0)


def nature(m, r):
    # Due germogli arricciati sulla fronte, come le antenne della lumaca.
    for x in (-1, 1):
        c = spot("crown") + (x * .10, .20, -.10)
        path = [spot("crown") + (x * .05, -.03, 0), spot("crown") + (x * .08, .10, .03)] + [c + V(0, np.sin(a), np.cos(a)) * q for a, q in zip(np.radians(np.linspace(20, 380, 7)), np.linspace(.085, .018, 7))]
        tube(m, "glow", path, np.linspace(.026, .014, len(path)), "crown", 4, density=1.2)
    for bone, l in zip(MANE, (.40, .46, .30)):
        for x in (-1, 0, 1):
            leaf(m, spot(bone) + (x * .07, -.02, 0), (x * .85, .62 - .2 * abs(x), -.8), l * r.uniform(.9, 1.1), .095, bone)
    for x in (-1, 1):
        for z in (.10, -.12):
            leaf(m, spot("back") + (x * .10, -.03, z), (x, .42, -.55), .40, .10, "back")
    # La grande felce arrotolata: gambo su, ricciolo in cima, foglioline ai lati sempre più piccole.
    c = V(0, 1.96, -1.52)
    path = [V(*TAIL[0]) + (0, .02, .06), (0, 1.50, -1.26), (0, 1.72, -1.52 - .30)] + [c + V(0, np.sin(a), np.cos(a)) * q for a, q in zip(np.radians(np.linspace(205, -330, 13)), np.linspace(.30, .035, 13))]
    path = np.array([V(*p) for p in path])
    way = tail_way(None)
    tube(m, "glow", path, np.linspace(.070, .024, len(path)), way, 5, density=1.0)
    for k in range(1, 11):
        s = k / (len(path) - 1)
        out = unit(np.cross(path[k + 1] - path[k - 1], V(1, 0, 0)))
        for x in (-1, 1):
            leaf(m, path[k], V(x, 0, 0) - out * .35, .30 * (1 - .62 * s), .060 * (1 - .4 * s), "tail%d" % min(int(s * 4.99), 4), .05, up=tuple(out))


def air(m, r):
    for x, l in ((0, .42), (-1, .32), (1, .32)):
        leaf(m, spot("crown") + (x * .03, -.03, 0), (x * .35, .80, -.75), l, .050, "crown", .05, "feather")
    for bone, l in zip(MANE, (.42, .48, .30)):
        for x in (-1, 0, 1):
            leaf(m, spot(bone) + (x * .07, -.03, 0), (x * .55, .52 - .15 * abs(x), -1), l * r.uniform(.95, 1.1), .080, bone, .10, "feather")
    # Le ali, chiuse lungo i fianchi: non si aprono mai.
    for x, bone in ((-1, "sideR"), (1, "sideL")):
        for f in range(5):
            leaf(m, spot(bone) + (x * (.02 + .010 * f), .08 - .065 * f, .06 - .02 * f), (x * .20, .16 - .13 * f, -1), 1.02 - .13 * f, .105, bone, .06, "feather" if f % 2 else "leaf", up=(x, .5, 0))
    # Coda a ventaglio e due penne lunghe che si arricciano, come quelle del colibrì.
    way = tail_way(None)
    for x in (-1, -.5, 0, .5, 1):
        leaf(m, V(*TAIL[0]) + (x * .03, 0, .05), (x * .42, .12, -1), .72 * (1 - .15 * abs(x)), .080, chain((0, "tail0"), (1, "tail2")), .10, "feather" if x in (-.5, .5) else "leaf")
    for x in (-1, 1):
        c = V(x * .20, 1.60, -1.98)
        path = [V(*TAIL[0]) + (x * .03, .02, .04), (x * .10, 1.42, -1.36), (x * .16, 1.44, -1.70)] + [c + V(0, -np.cos(t), -np.sin(t)) * q for t, q in zip(np.radians(np.linspace(0, 300, 6)), np.linspace(.15, .05, 6))]
        tube(m, "glow", curve(path, 13), np.linspace(.030, .014, 13), way, 4, .5, density=1.2)


def lightning(m, r):
    for x in (-1, 0, 1):
        bolt(m, spot("crown") + (x * .05, -.02, 0), (x * .55, 1, -.45), .32 - .06 * abs(x), .046, "crown")
    # Criniera bianca e irta, con le saette in mezzo.
    for bone, l in zip(MANE, (.30, .36, .34)):
        for x in (-1, 1):
            tongue(m, spot(bone) + (x * .08, -.05, 0), (x * .75, .62, -.75), l * r.uniform(.9, 1.15), .085, bone, .05, 0, 0, 4, .7, "white", 3, (1, .75, 0))
        bolt(m, spot(bone) + (0, -.02, 0), (r.uniform(-.25, .25), 1, -.45), l * 1.15, .050, bone)
    # La coda ad anelli bianchi e neri, alta, con la scintilla in cima.
    path = curve([V(*TAIL[0]) + (0, 0, .06), (0, 1.52, -1.36), (0, 1.92, -1.66), (0, 2.36, -1.64), (0, 2.66, -1.40)], 12)
    way = tail_way(None)
    for a in range(11):
        s = [a / 11, (a + .5) / 11, (a + 1.08) / 11]
        k = .085 + .035 * np.sin(np.pi * min(a / 9, 1))
        tube(m, "ring", [path[a], (path[a] + path[a + 1]) / 2, path[a + 1] + (path[a + 1] - path[a]) * .08], np.array([.80, 1.0, .80]) * k, lambda q, s=s: way(s[0] + (s[2] - s[0]) * q), 6, paint="dark" if a % 2 else "white", density=1.0)
    for a in range(6):
        t = a * np.pi / 3
        bolt(m, path[-1], (np.sin(t), np.cos(t) * .8 + .25, np.cos(t) * .5 + .3), .32, .046, "tail4")


def metal(m, r):
    spike = lambda at, way, long, wide, bone: tube(m, "steel", [V(*at) - unit(V(*way)) * .05, V(*at) + unit(V(*way)) * long * .45 + (0, 0, .02), V(*at) + unit(V(*way)) * long], [wide, wide * .66, 0], bone, 5, .75, density=1.1, hard=True)
    spike(spot("crown") + (0, -.03, .02), (0, .8, -.75), .30, .070, "crown")
    for bone, l in zip(MANE, (.32, .38, .40)):
        spike(spot(bone) + (0, -.03, 0), (0, 1, -.55), l, .095, bone)
        for x in (-1, 1):
            spike(spot(bone) + (x * .15, -.12, 0), (x, .55, -.55), l * .62, .070, bone)
    # Il guscio: una cupola di piastre sulla groppa, con le sue punte.
    c = V(0, 1.44, -.76)
    ring = lambda a, w, h, l: [c + V(np.sin(b) * w * np.sin(a), h * np.cos(a), np.cos(b) * l * np.sin(a)) for b in 2 * np.pi * (np.arange(8) + .5) / 8]
    m.sheet("dome", [[c + (0, .325, 0)] * 8, ring(np.radians(38), .33, .325, .44), ring(np.radians(66), .33, .30, .44), ring(np.radians(84), .345, .28, .46), ring(np.radians(92), .31, .28, .42)], lambda r_, k: {"back": 1.0}, closed=True, paint="steelshell", hard=True, density=1.3)
    for x, z, l in ((0, .16, .30), (0, -.12, .36), (-.19, .04, .24), (.19, .04, .24), (-.17, -.24, .24), (.17, -.24, .24)):
        spike(c + (x, .29 - abs(x) * .35, z), (x * 2.4, 1, -.35), l, .070, "back")
    # Coda a segmenti che si stringono, come il disegno.
    way = tail_way(None)
    path = curve([V(*TAIL[0]) + (0, .0, .06), TAIL[1], TAIL[2], V(*TAIL[3]) + (0, .06, 0), V(*TAIL[4]) + (0, .20, -.05)], 7)
    for a in range(6):
        s, w = a / 6, .130 - .017 * a
        tube(m, "seg", [path[a], path[a] + (path[a + 1] - path[a]) * .35, path[a + 1] + (path[a + 1] - path[a]) * .12], [w * .85, w, w * .66], "tail%d" % min(int(s * 5), 4), 6, paint="steel", density=1.0, hard=True)
        if a < 5:
            spike(path[a] + (0, w * .7, -.04), (0, 1, -.8), .17 - .015 * a, .042, "tail%d" % min(int(s * 5), 4))


def corruption(m, r):
    # La maschera del tasso: tre strisce rosa sul muso, e gli occhi in più.
    shell(m, "stripe", bb.helm_rings(0, 4, .008), "head", (52, 66, 60, 44), 7, .006, .030, paint="stripe", density=2.2)
    eye(m, bb.H(0, 2.125, 1.305), (0, .72, .70), .046, "brow")
    # Il mantello di pelo chiaro, con la riga rosa in mezzo.
    for bone, l in zip(MANE, (.46, .52, .32)):
        for x in (-1, 0, 1):
            tongue(m, spot(bone) + (x * .10, -.05 * abs(x) - .02, 0), (x * .55, .22 - .1 * abs(x), -1), l * r.uniform(.9, 1.1), .100, bone, -.10, x * .06, 0, 4, .5, "glow" if x == 0 else "pale", 4, (.8, 1, .7, 0))
    for x in (-1, 0, 1):
        tongue(m, spot("back") + (x * .12, -.03, .22), (x * .30, .06, -1), .62, .115, "back", -.16, x * .05, 0, 4, .4, "glow" if x == 0 else "pale", 4, (.7, 1, .8, 0))
    # Occhi su spalle e cosce: stanno fermi sul ferro.
    for s, side in ((1, "L"), (-1, "R")):
        for at, bone, q in (((.352, 1.42, .32), "F%sa" % side, .078), ((.345, 1.22, .28), "F%sa" % side, .052), ((.318, 1.36, -.66), "B%sa" % side, .072), ((.322, 1.18, -.58), "B%sa" % side, .046), ((.300, 1.24, -.80), "B%sa" % side, .040)):
            eye(m, V(at[0] * s, at[1], at[2]), (s, .10, .08), q, bone)
    way = tail_way(None)
    for x, l in ((-.8, .85), (0, 1.0), (.8, .85)):
        tongue(m, V(*TAIL[0]) + (x * .05, 0, .05), (x * .24, -.10, -1), l, .110, way, -.10, x * .04, .02, 4, .7, "glow" if x == 0 else "pale", 5, (.6, 1, .9, .55, 0))


# --- Il tessuto ----------------------------------------------------------------------------------
def encoded(x, flow, chance):
    return np.stack([np.clip(x, 0, 1) * 255, np.clip(flow, 0, 1) * 255, np.clip(chance, 0, 1) * 255], 1)


def paint_flame(t):
    """Bianca alla radice, scura in punta, a lingue nette."""
    p, v = t["p"], t["v"]
    lick = noise(p * (16, 16, 7), 31) - .5
    return encoded(1.02 - .86 * v + .55 * lick, v, noise(p * 9, 32))


def paint_gem(t):
    """Facce nette: ognuna prende luce secondo dove guarda; un filo chiaro sugli spigoli."""
    x = .10 + .34 * t["ao"] + .42 * np.clip(t["n"][:, 1] * .6 + t["n"][:, 0] * .35 + .2, -.2, 1) + .22 * t["v"]
    edge = np.minimum(t["u"] * 5 % 1, 1 - t["u"] * 5 % 1) < .10
    return encoded(x + .22 * edge, t["v"], t["p"][:, 1] * 0 + .5)


def paint_leaf(t):
    u = np.abs(t["u"] - .5) * 2
    vein = (u < .10) | (np.abs((t["v"] * 7 + u * 1.6) % 1 - .5) < .10)
    x = .30 + .26 * t["ao"] + .20 * t["n"][:, 1] - .18 * t["v"] + .16 * vein - .18 * (u > .86)
    return encoded(x, t["v"], noise(t["p"] * 9, 33))


def paint_glow(t):
    """Carne di luce: più chiara dove guarda in su, con le vene."""
    p = t["p"]
    vein = np.clip(1 - np.abs(noise(p * (14, 14, 6), 34) - .5) * 10, 0, 1)
    return encoded(.34 + .22 * t["ao"] + .22 * t["n"][:, 1] + .20 * vein - .10 * t["v"], t["v"], noise(p * 7, 35))


def paint_scale(colors, base=.22, much=.75):
    def paint(t):
        x = base + much * (.52 * t["ao"] + .30 * t["n"][:, 1]) + .10 * (noise(t["p"] * (22, 10, 22), 36) - .5)
        return ramp(colors, x, t["rows"], t["cols"], .6)
    return paint


def paint_feather(t):
    u = np.abs(t["u"] - .5) * 2
    x = .34 + .34 * t["ao"] + .18 * t["n"][:, 1] - .30 * (u < .10) - .26 * (np.abs((t["v"] * 9 + u * 2) % 1 - .5) < .07) - .20 * (t["v"] > .82)
    return ramp(WHITE, x, t["rows"], t["cols"], .6)


def paint_steel(t):
    x = .05 + .50 * t["ao"] + .26 * t["n"][:, 1] + .16 * t["v"] + .12 * (noise(t["p"] * 12, 37) - .5)
    return ramp(STEEL, x, t["rows"], t["cols"], .55)


def paint_steelshell(t):
    """Scudi esagonali, coi solchi scuri."""
    p = t["p"]
    a, b = p[:, 0] / .16, (p[:, 2] + .76) / .18
    row = np.floor(b + .5)
    d = np.minimum(np.abs((a + row * .5) % 1 - .5), np.abs((b + .5) % 1 - .5) * 1.2)
    x = .08 + .46 * t["ao"] + .26 * t["n"][:, 1] - .30 * (d < .07) + .14 * ((d >= .07) & (d < .14))
    return ramp(STEEL, x, t["rows"], t["cols"], .55)


def paint_eye(colors, white):
    """Tondo: orlo scuro, iride a cerchi, pupilla. Dal centro (v = 1) all'orlo (v = 0)."""
    def paint(t):
        q = 1 - (t["v"] - .28) / .72
        out = ramp(colors, .55 + .35 * t["n"][:, 1], t["rows"], t["cols"], .5)
        for at, c in ((.80, hexes("0b0a0f")[0]),):
            out[q > at] = c
        out[(q > .55) & (q <= .80)] = white
        out[q < .34] = hexes("07060b")[0]
        return out
    return paint


def painters(name):
    colors = scale(name)

    def paint_mask(t):
        """La mascherina di fuoco: arancio, con l'orlo chiaro e i fori degli occhi della testiera."""
        p = t["p"]
        x = .46 + .20 * t["ao"] + .24 * (noise(p * (18, 9, 18), 38) - .5) + .16 * t["n"][:, 1] + .22 * (bb.edge_of(t) < .014)
        out = ramp(colors, x, t["rows"], t["cols"], .6)
        along, over = bb.eye_place(p)
        hole = (np.abs(along) / .070) ** 1.4 + (np.abs(over) / .030) ** 1.4
        side = np.abs(p[:, 0]) > .05
        out[side & (hole < 1.6)] = hexes("0c0604")[0]
        out[eyes_of(t)] = colors[-1]
        return out

    def paint_stripe(t):
        """Pelo nero con tre strisce rosa dal naso alla nuca; gli occhi restano quelli della testiera."""
        p = t["p"]
        x = np.abs(p[:, 0])
        wave = .012 * np.sin(p[:, 2] * 42)
        band = (x < .026 + wave * .5) | (np.abs(x - .108 - wave) < .024)
        out = np.where(band[:, None], ramp(colors, .52 + .22 * t["ao"] + .1 * t["n"][:, 1], t["rows"], t["cols"], .5), ramp(FUR, .15 + .5 * t["ao"] + .2 * (noise(p * (60, 20, 20), 39) - .5), t["rows"], t["cols"], .6))
        along, over = bb.eye_place(p)
        hole = (np.abs(along) / .070) ** 1.4 + (np.abs(over) / .030) ** 1.4
        out[(x > .05) & (hole < 1.6)] = hexes("08060a")[0]
        out[eyes_of(t)] = colors[-1]
        return out

    return dict(soul=paint_soul, flame=paint_flame, gem=paint_gem, leaf=paint_leaf, glow=paint_glow, mask=paint_mask, stripe=paint_stripe, feather=paint_feather, steel=paint_steel, steelshell=paint_steelshell,
                teal=paint_scale(TEAL, .12), spark=paint_scale(SPARK, .45, .6), white=paint_scale(WHITE, .20), dark=paint_scale(FUR, .05), pale=paint_scale(PALE, .05), stone=bb.cloth_paint(hexes("120d0a 2a2019 44352a 63503f 86705a"), .10, 40, (12, 12, 12), .3),
                rim=cloth_paint(bb.IRON, .05, 41, (16, 16, 16), .2), lining=cloth_paint(bb.LINING, -.10, 42, (14, 14, 14), .2), eye=paint_eye(colors[1:], colors[-1] if name != "corruption" else colors[2]))


def build(name):
    m = Model(bb.bones(), 100.0, 512)
    m.reach = 2.1
    globals()[name](m, np.random.default_rng(7))
    m.finish()
    return m
