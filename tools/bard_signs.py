"""I segni della Bardatura (docs/superpowers/specs/2026-12-28-bardatura-design.md): criniera, coda e quello che le
galleggia attorno. Li sforna tools/bard_model.py.

La bestia è uno spirito dentro finimenti vuoti. Il segno dice di che TIPO è la luce, mai quale mostro (deciso da
Davide il 2026-12-28: "qualcosa per colore, non per mostro", "tutti simili ma diversi e peculiari"): un mostro
nuovo non chiede niente, un elemento nuovo chiede una funzione qui e una voce in SIGNS. "neutral" è lei senza
nessuno: solo fiato e schegge. Quello che è comune a tutti sta in haunt().

Un segno è un modello a parte con le ossa del corpo; quello che sta sulle ossa SIGN_BONES cresce con lo stadio.
"""
import numpy as np

import bard_body as bb
from bard_body import TAIL, V, chain, cloth_paint, curve, plate, tube, unit
from model_core import Model, axis_rot, hexes, noise, ramp

STEEL = hexes("0a0d10 1b2126 333c44 55616b 8a98a3 cfdae2")
STONE = hexes("120d0a 2a2019 44352a 63503f 86705a")
BARK = hexes("0b0704 1c1209 332313 503a20 705531")

# nome: (come si chiama, l'elemento in data/types/ o niente, la luce dal buio al chiaro, quanto scorre in fretta, quante onde)
SIGNS = dict(
    neutral=("Neutra", "", "17130f 5b5044 a99d88 e0d8c4 fffcf0", .35, 2.0),
    fire=("Fuoco", "fire", "3e0803 a01c08 ec4212 ff8c34 ffe6a0", .95, 4.0),
    water=("Acqua", "water", "061234 0f3690 2668de 6cb4ff e2f8ff", .40, 3.0),
    earth=("Terra", "earth", "1e1006 58340f a06a22 d6a452 ffedc4", .18, 1.5),
    nature=("Natura", "nature", "06200c 145e26 34a236 86dc54 eaffb8", .28, 2.0),
    air=("Aria", "air", "123848 2f86a6 74cfe8 bdf2fc f8ffff", 1.10, 2.5),
    lightning=("Fulmine", "lightning", "3c2e02 a88404 f4cc10 fff056 ffffe0", 1.90, 5.0),
    metal=("Metallo", "metal", "0c1016 2c3642 647282 a4b4c6 eef6ff", .22, 1.5),
    corruption=("Corruzione", "corruption", "2c0418 8a0c44 e8247a ff78b0 ffe0ee", .50, 3.0),
)
# Quanto è grande il segno nei tre stadi del mostro.
GROWTH = (.62, .80, 1.0)
# Le parti che sono luce, e quelle che in punta si sfaldano a quadretti: il colore lo mette lo shader.
LIGHTS = {"soul", "gem", "leaf", "water", "bolt", "ember"}
VEILS = {"veil", "flame", "wind"}
MANE = ["mane0", "mane1", "mane2"]


def scale(name):
    return hexes(SIGNS[name][2])


def spot(name):
    return V(*next(b[2] for b in bb.bones() if b[0] == name))


WAY = chain(*[(k / (len(TAIL) - 1), "tail%d" % k) for k in range(len(TAIL))])
ROOT = V(*TAIL[0]) + (0, .02, .06)


# --- Le forme ------------------------------------------------------------------------------------
def breath(m, at, way, long, wide, bone, lift=.2, side=0.0, wave=.05, turn=0.0, steps=5, flat=.45, shape=(.50, 1, .92, .66, .34, 0), across=(1, 0, 0), paint="veil", sides=3, hard=True):
    """Un filo di fiato (o d'acqua, o di vento): parte da at, va lungo way, sale (lift), piega di lato e ondeggia."""
    w, at = unit(V(*way)), V(*at)
    out = unit(np.cross(w, V(0, 1, 0)) if abs(w[1]) < .95 else V(1, 0, 0))
    s = np.linspace(0, 1, steps)
    path = [at + w * long * k + V(0, 1, 0) * lift * long * k * k + out * (side * k * k + wave * np.sin(k * 6.5 + turn) * k) * long + V(0, 1, 0) * wave * .8 * np.cos(k * 5.5 + turn) * k * long for k in s]
    tube(m, paint, path, np.interp(s, np.linspace(0, 1, len(shape)), shape) * wide, bone, sides, flat, across, hard=hard)
    return path


def crystal(m, at, way, long, wide, bone, turn=0.0, paint="gem", back=.04):
    w, at = unit(V(*way)), V(*at)
    ref = axis_rot(w, turn) @ (np.cross(w, V(0, 0, 1)) if abs(w[2]) < .9 else V(1, 0, 0))
    tube(m, paint, [at - w * back, at + w * long * .68, at + w * long], [wide * .8, wide, .0], bone, 5, 1.0, ref, density=1.3, hard=True)


def rock(m, at, r, bone, seed, squash=.75):
    """Un sasso che galleggia, a facce."""
    q = np.random.default_rng(seed)
    at = V(*at)
    rows = [[at + V(0, r * squash, 0)] * 5]
    for y, w in ((.35, .95), (-.40, .85)):
        rows.append([at + V(np.sin(a) * w, y * squash, np.cos(a) * w) * r * q.uniform(.8, 1.15) for a in 2 * np.pi * (np.arange(5) + .5 * (y > 0)) / 5])
    rows.append([at - V(0, r * squash, 0)] * 5)
    m.sheet("stone", rows, lambda _r, _c: {bone: 1.0}, closed=True, hard=True, density=1.2)


def drop(m, at, r, bone):
    at = V(*at)
    ring = [at + V(np.sin(a), 0, np.cos(a)) * r for a in 2 * np.pi * np.arange(4) / 4]
    m.sheet("water", [[at + V(0, r * 1.7, 0)] * 4, ring, [at - V(0, r, 0)] * 4], lambda _r, _c: {bone: 1.0}, closed=True, hard=True, density=1.4)


def leaf(m, at, way, long, wide, bone, fall=.16, up=(0, 1, .01)):
    """Una foglia: due facce, con la costa in mezzo."""
    w, at = unit(V(*way)), V(*at)
    o = unit(np.cross(w, V(*up)))
    n = np.cross(o, w)
    c = at + w * long * .42 - V(0, fall * long * .18, 0)
    rows = [[at] * 3, [c - o * wide, c + n * wide * .30, c + o * wide], [at + w * long - V(0, fall * long, 0)] * 3]
    for flip in (False, True):
        m.sheet("leaf", rows, lambda _r, _c: {bone: 1.0}, flip=flip, hard=True, density=1.1)


def bolt(m, at, way, long, wide, bone, seed=0):
    """Una saetta: spezzata, larga alla radice."""
    q = np.random.default_rng(seed)
    w, at = unit(V(*way)), V(*at)
    o = unit(np.cross(w, V(.2, .3, 1)) + V(*q.uniform(-.4, .4, 3)))
    path = [at + w * long * s + o * wide * z for s, z in ((0, 0), (.30, 1.5), (.38, -.9), (.68, 1.1), (.76, -.6), (1, .3))]
    tube(m, "bolt", path, np.array([.8, .75, .8, .5, .5, .0]) * wide, bone, 3, hard=True)
    return path


def blade(m, at, way, out, long, wide, bone):
    """Una lama di ferro: due facce col filo."""
    w, at = unit(V(*way)), V(*at)
    side = unit(np.cross(w, V(*out)))
    f = unit(np.cross(side, w))
    rows = []
    for s, b in ((-.12, .7), (.25, 1.0), (.72, .62), (1.0, .0)):
        c = at + w * long * s
        rows.append([c + f * wide * b, c + side * wide * .22 * b, c - f * wide * b, c - side * wide * .22 * b])
    m.sheet("blade", rows, lambda _r, _c: {bone: 1.0}, closed=True, hard=True, density=1.2)


def shard(m, at, out, along, long, wide, bone):
    """Una scheggia di ferro staccata, tenuta in aria dallo spirito."""
    out, at = unit(V(*out)), V(*at)
    up = unit(V(*along) - out * (V(*along) @ out))
    side = np.cross(up, out)
    face = np.array([[at + up * long * a + side * wide * x + out * z for x, z in ((-b, 0), (c, .03), (b, 0))] for a, b, c in ((-.5, .25, .05), (-.1, 1.0, -.1), (.5, .12, .0))])
    plate(m, "shard", face, face - out * .022, bone, "iron", 1.3)


def eye(m, at, out, r, bone, up=(0, 1, 0)):
    at, out = V(*at), unit(V(*out))
    s = unit(np.cross(V(*up), out))
    u = np.cross(out, s)
    ring = lambda k, z: [at + out * z + (s * np.cos(q) + u * np.sin(q)) * r * k for q in 2 * np.pi * np.arange(7) / 7]
    m.sheet("eye", [ring(1.0, -.02), ring(1.0, .010), [at + out * .022] * 7], lambda r_, c: {bone: 1.0}, closed=True, density=2.2)


# --- Quello che hanno tutti ------------------------------------------------------------------------
def haunt(m):
    """Due scie dagli occhi della testiera, e fili di fiato dai nodi delle zampe."""
    for x in (-1, 1):
        breath(m, bb.H(x * .108, 2.055, 1.285), (x * .34, .28, -1), .54, .040, "brow", .10, x * .06, .07, x, 5, .5, (.7, 1, .8, .55, .30, 0), (0, 1, 0))
        side = "L" if x > 0 else "R"
        for leg, k, l in (("F", 1, .30), ("F", 2, .24), ("B", 2, .36)):
            p = bb.LEGS[leg + "L"][k]
            breath(m, (p[0] * x, p[1], p[2] - .03), (x * .16, -.10, -1), l * .9, .050, "%s%s%s" % (leg, side, "bc"[k - 1]), .08, x * .04, .06, k + x, 4, .5)


# --- La neutra e gli otto ----------------------------------------------------------------------------
def neutral(m, r):
    """Solo spirito: fiato pallido, e pezzi di finimento che si porta dietro senza toccarli."""
    for x, l in ((-.6, .42), (.6, .44)):
        breath(m, spot("crown") + (x * .06, -.04, -.02), (x * .45, .40, -1), l, .080, "crown", .16, x * .10, .06, x * 2)
    for bone, l in zip(MANE, (.56, .46, .24)):
        for x in (-1, 0, 1):
            breath(m, spot(bone) + (x * .10, -.06 * abs(x) - .02, 0), (x * .72, .46 - .40 * abs(x), -1), l * r.uniform(.9, 1.12), .100, bone, .14, x * .16, .06, r.uniform(0, 6))
    for x, h, l, w in ((0, .05, 1.25, .135), (.62, .00, 1.10, .120), (-.62, .03, 1.16, .120), (1.1, -.12, .84, .095), (-1.1, -.10, .90, .095), (.28, .24, .95, .105), (-.30, .27, .88, .100)):
        breath(m, ROOT + (x * .03, 0, 0), (x * .30, h - .05, -1), l, w, WAY, .16, x * .06, .055, x * 3 + h * 9, 7, .42, (.45, .9, 1, .92, .74, .50, .26, 0))
    for at, out, along, l, w, bone in (((.20, 1.80, -.86), (.6, .8, -.2), (.3, .3, -1), .32, .090, "back"), ((-.23, 1.76, -.68), (-.7, .7, 0), (-.2, .5, -1), .26, .080, "back"),
                                         ((.19, 1.68, -1.42), (.5, .8, 0), (.1, .1, -1), .26, .075, "tail2"), ((-.22, 1.58, -1.60), (-.6, .7, 0), (-.4, .3, -1), .20, .060, "tail3"), ((.33, 2.02, .70), (.8, .5, 0), (.2, .5, -1), .21, .060, "mane1")):
        shard(m, at, out, along, l, w, bone)


def fire(m, r):
    """Brucia: lingue dritte verso l'alto, e braci che salgono."""
    up = dict(flat=.8, shape=(.55, 1, .80, .42, 0), paint="flame")
    for x, l in ((-.7, .34), (.7, .36)):
        breath(m, spot("crown") + (x * .05, -.03, -.02), (x * .5, .70, -1), l, .080, "crown", .25, x * .06, .02, x, 4, **up)
    for bone, l in zip(MANE, (.52, .50, .30)):
        for x in (-1, -.35, .35, 1):
            breath(m, spot(bone) + (x * .09, -.05 * abs(x) - .02, r.uniform(-.04, .06)), (x * .55, .72 - .3 * abs(x) + r.uniform(-.1, .1), -1), l * r.uniform(.8, 1.2) * (1 - .2 * abs(x)), .088, bone, .24, x * .10, .02, x, 5, **up)
    for x, h, l in ((0, .02, 1.12), (.8, .10, .86), (-.8, .06, .96), (.3, .36, .82), (-.35, -.20, .86)):
        breath(m, ROOT, (x * .26, h - .10, -1), l, .125, WAY, .32, x * .12, .04, x * 3, 6, .8, (.45, 1, .95, .6, .28, 0), paint="flame")
    for at, q, bone in (((.16, 1.86, -.80), .030, "back"), ((-.20, 1.78, -.98), .024, "back"), ((-.10, 2.02, -1.14), .020, "back"), ((.24, 1.74, -1.60), .026, "tail3"), ((-.16, 1.90, -1.72), .020, "tail3")):
        crystal(m, at, (.2, 1, -.4), q * 1.7, q * .85, bone, 0, "ember", q)


def water(m, r):
    """Scorre: criniera che cade come una cascata dai due lati, coda che è un'onda, gocce ferme in aria."""
    flow = dict(paint="water", sides=4, flat=.40, hard=False)
    for bone, l in zip(MANE, (.56, .62, .44)):
        for x in (-1, 1):
            for z in (-.05, .07):
                breath(m, spot(bone) + (x * .03, .0, z), (x * .95, .30, -.50), l * r.uniform(.85, 1.1), .075, bone, -1.05, 0, .03, z * 40, 5, shape=(.7, 1, 1, .9, .55), **flow)
    for x, l in ((-1, .98), (-.34, 1.18), (.34, 1.22), (1, 1.0)):
        path = [ROOT + (x * .04, 0, 0), ROOT + (x * .13, .10, -.24 * l), ROOT + (x * .20, .02, -.56 * l), ROOT + (x * .26, -.10, -.82 * l), ROOT + (x * .30, .02, -1.06 * l), ROOT + (x * .28, .20, -1.12 * l), ROOT + (x * .25, .26, -.98 * l)]
        tube(m, "water", path, [.055, .090, .100, .095, .080, .050, .012], WAY, 4, .5)
    for at, q, bone in (((.20, 1.84, -.76), .036, "back"), ((-.17, 1.92, -.94), .028, "back"), ((-.26, 1.74, -.70), .024, "back"), ((.10, 1.80, -1.56), .034, "tail2"), ((-.20, 1.70, -1.72), .026, "tail3"), ((.36, 1.92, .60), .026, "mane1"), ((-.34, 2.00, .72), .030, "mane1")):
        drop(m, at, q, bone)


def earth(m, r):
    """Pesa: cristalli dalle fessure del ferro, e una coda di sassi che nessuno tiene insieme."""
    for bone, n, k in (("mane0", 2, .85), ("mane1", 3, 1.05), ("mane2", 3, 1.15), ("back", 4, 1.2)):
        for j in range(n):
            x = (j - (n - 1) / 2) / max((n - 1) / 2, 1)
            z = .12 * (-1) ** j if bone == "back" else 0
            crystal(m, spot(bone) + (x * .13, -.05 - .04 * abs(x), z), (x * .60 + r.uniform(-.1, .1), 1, -.50 + r.uniform(-.1, .1)), (.40 - .13 * abs(x)) * k * r.uniform(.9, 1.15), .074 * k, bone, r.uniform(0, 90))
    path = curve([ROOT + (0, 0, -.06), V(*TAIL[1]) + (0, .06, 0), V(*TAIL[2]) + (0, .12, 0), V(*TAIL[3]) + (0, .24, 0), V(*TAIL[4]) + (0, .42, .02)], 6)
    for k, (p, q) in enumerate(zip(path, (.125, .150, .135, .115, .095, .070))):
        rock(m, p + (.03 * (-1) ** k, 0, 0), q, "tail%d" % min(k, 4), 20 + k)
        if k in (1, 2, 3):
            crystal(m, p, (.5 * (-1) ** k, 1, -.4), q * 2.1, q * .42, "tail%d" % k, 30 * k)
    for at, q, bone in (((.30, 1.78, -.62), .060, "back"), ((-.31, 1.70, -.86), .070, "back"), ((.34, 1.98, .62), .050, "mane1"), ((-.32, 2.06, .78), .042, "mane1")):
        rock(m, at, q, bone, int(q * 1000))


def nature(m, r):
    """Cresce: rovi che escono dal ferro, si arricciano in punta e sono pieni di foglie."""
    def vine(path, wide, bone, leaves, big, seed):
        path = np.array(path)
        tube(m, "bark", path, np.linspace(wide, wide * .35, len(path)), bone, 3, hard=True, density=1.0)
        for k in range(leaves):
            i = 1 + k * (len(path) - 2) // leaves
            s = i / (len(path) - 1)
            x = (-1) ** (k + seed)
            leaf(m, path[i], V(x * .95, .45, 0) + unit(path[i + 1] - path[i - 1]) * .55, big * (1.15 - .5 * s), big * .27, bone if isinstance(bone, str) else "tail%d" % min(int(s * 4.99), 4), .16)

    def curl(at, r0, start, turn, n):
        return [V(*at) + V(0, np.sin(a), np.cos(a)) * q for a, q in zip(np.radians(np.linspace(start, start + turn, n)), np.linspace(r0, r0 * .3, n))]
    for bone, l in zip(MANE, (.36, .42, .32)):
        for x in (-1, 0, 1):
            leaf(m, spot(bone) + (x * .07, -.02, .02), (x * .85, .66 - .2 * abs(x), -.8), l * r.uniform(.9, 1.1), .092, bone)
    for x in (-1, 1):
        vine([spot("mane1") + (x * .05, -.02, .05), spot("mane1") + (x * .22, .08, -.05), spot("mane1") + (x * .33, -.10, -.14), spot("mane1") + (x * .34, -.28, -.10), spot("mane1") + (x * .33, -.38, -.18)], .024, "mane1", 3, .17, x > 0)
        for z in (.12, -.10):
            leaf(m, spot("back") + (x * .10, -.03, z), (x, .42, -.55), .34, .090, "back")
    for x, y, q, seed in ((0, 1.86, .20, 0), (.24, 1.60, .15, 1), (-.26, 1.66, .16, 0)):
        end = V(x * 1.35, y, -1.74 if x else -1.64)
        vine([ROOT + (x * .15, 0, 0), ROOT + (x * .5, .02 + (.06 if not x else 0), -.30), end + (0, -q * 1.15, -.02)] + curl(end, q, -60, -300, 6), .046, WAY, 5, .31, seed)


def air(m, r):
    """Gira: nastri di vento che si avvitano; la coda è un piccolo vortice."""
    wind = dict(paint="wind", flat=.22)
    for x, l in ((-1, .46), (1, .46)):
        breath(m, spot("crown") + (x * .05, -.04, 0), (x * .40, .34, -1), l, .060, "crown", .10, x * .20, .12, x * 2, 5, **wind)
    for bone, l in zip(MANE, (.58, .40, .22)):
        for x in (-1, 0, 1):
            breath(m, spot(bone) + (x * .10, -.05 * abs(x) - .02, 0), (x * .85, .46 - .36 * abs(x), -1), l * r.uniform(.95, 1.1), .078, bone, .06, x * .24, .13, r.uniform(0, 6), 6, **wind)
    # Tre nastri attorno allo stesso asse, sempre più larghi: un vortice coricato.
    for k in range(3):
        path = []
        for s in np.linspace(0, 1, 12):
            a = s * 2 * np.pi * 1.35 + k * 2 * np.pi / 3
            q = .05 + .30 * s ** 1.1
            path.append(ROOT + V(np.sin(a) * q, np.cos(a) * q + .16 * s * s, -1.20 * s))
        tube(m, "wind", path, np.interp(np.linspace(0, 1, 12), (0, .2, .7, 1), (.04, .085, .075, 0)), WAY, 3, .22, (0, 0, 1), hard=True)
    # Due anelli di vento attorno ai fianchi.
    for x, bone in ((-1, "sideR"), (1, "sideL")):
        c = spot(bone) + (x * .06, .00, -.24)
        path = [c + V(x * .05 * np.sin(a), np.sin(a) * .15, -np.cos(a) * .30 - .12 * a / 5) for a in np.linspace(.4, 5.4, 8)]
        tube(m, "wind", path, np.interp(np.linspace(0, 1, 8), (0, .4, 1), (.02, .080, 0)), bone, 3, .3, (1, 0, 0), hard=True)


def lightning(m, r):
    """Scatta: la criniera è una fila di saette, la coda si dirama, le scintille le saltano addosso."""
    for bone, l in zip(MANE, (.44, .48, .32)):
        for x in (-1, 0, 1):
            bolt(m, spot(bone) + (x * .08, -.04, r.uniform(-.04, .04)), (x * .80 + r.uniform(-.1, .1), .95 - .25 * abs(x), -.75), l * (1.12 - .22 * abs(x)), .050, bone, int(x * 3) + len(bone) + int(l * 100))
    path = bolt(m, ROOT, (0, .14, -1), 1.30, .078, WAY, 3)
    for x, h, l in ((.62, .30, .95), (-.66, .22, 1.0)):
        bolt(m, ROOT, (x * .62, h, -1), l, .062, WAY, 9 + int(x * 5))
    for k, x, h in ((1, -.8, .9), (2, .9, .6), (3, -.9, .5), (3, .5, 1.0), (4, .8, -.2)):
        bolt(m, path[k], (x, h, -.6), .32, .034, "tail%d" % k, 30 + k + int(x * 9))
    for x in (-1, 1):
        bolt(m, spot("back") + (x * .16, -.02, .16), (x * .42, .55, -1), .44, .036, "back", 50 + x)
        bolt(m, spot("sideL" if x > 0 else "sideR") + (x * .0, -.06, -.10), (x * .30, .10, -1), .50, .032, "sideL" if x > 0 else "sideR", 60 + x)


def metal(m, r):
    """Taglia: ferro vivo che le è cresciuto addosso; lame per criniera, e una coda di vertebre d'acciaio."""
    for bone, l in zip(MANE, (.36, .44, .44)):
        blade(m, spot(bone) + (0, -.03, 0), (0, 1, -.62), (0, .5, 1), l, .105, bone)
        for x in (-1, 1):
            blade(m, spot(bone) + (x * .15, -.10, 0), (x * .85, .62, -.72), (0, .5, 1), l * .74, .080, bone)
    for x, z, l in ((-1, .10, .32), (1, .10, .32), (0, -.08, .40), (-1, -.20, .26), (1, -.20, .26)):
        blade(m, spot("back") + (x * .15, -.04 - abs(x) * .03, z), (x * .62, .8, -.80), (0, .6, 1), l, .085, "back")
    path = curve([ROOT, V(*TAIL[1]) + (0, .03, 0), V(*TAIL[2]) + (0, .08, 0), V(*TAIL[3]) + (0, .20, 0), V(*TAIL[4]) + (0, .42, 0)], 8)
    for a in range(7):
        s, w = a / 7, .115 - .011 * a
        bone = "tail%d" % min(int(s * 5), 4)
        d = path[a + 1] - path[a]
        tube(m, "blade", [path[a] + d * .08, path[a] + d * .42, path[a] + d * .92], [w * .72, w, w * .50], bone, 5, density=1.0, hard=True)
        if a % 2 == 0:
            blade(m, path[a] + d * .4 + (0, w * .6, 0), (0, 1, -.9), (0, .6, 1), .20 - .012 * a, .048, bone)
    blade(m, path[7] - (path[7] - path[6]) * .1, path[7] - path[6], (0, 1, 0), .46, .115, "tail4")


def corruption(m, r):
    """Infesta: tentacoli che gocciolano dal ferro, e occhi che si aprono dove non dovrebbero."""
    limb = dict(paint="water", sides=4, flat=.85, hard=False)
    for bone, l in zip(MANE, (.50, .56, .40)):
        for x in (-1, -.3, .45, 1):
            breath(m, spot(bone) + (x * .09, -.05 * abs(x) - .02, r.uniform(-.04, .04)), (x * .80, .52 - .20 * abs(x), -.85), l * r.uniform(.8, 1.15), .050, bone, -.42, x * .10, .10, r.uniform(0, 6), 5, shape=(1, .95, .75, .5, .05), **limb)
    for x, h, l, w in ((-1, .10, 1.0, .068), (-.3, .34, 1.20, .080), (.4, .02, 1.30, .080), (1, .22, .92, .066)):
        breath(m, ROOT + (x * .03, 0, 0), (x * .34, h - .05, -1), l, w, WAY, -.06, x * .12, .12, x * 4, 8, shape=(1, 1, .85, .66, .46, .28, .04), **limb)
    eye(m, bb.H(0, 2.125, 1.305), (0, .72, .70), .065, "brow", (0, 1, -.8))
    for x in (-1, 1):
        eye(m, spot("back") + (x * .17, .000, .06), (x * .75, .8, .1), .095, "back")
    for x, z, q in ((.05, -.14, .115), (-.13, -.27, .070), (.17, -.30, .060)):
        eye(m, spot("back") + (x, .02 - abs(z) * .16, z), (x * 1.6, 1, -.35), q, "back", (0, 0, 1))


# --- Il tessuto ----------------------------------------------------------------------------------
def encoded(x, flow, chance):
    return np.stack([np.clip(x, .02, 1) * 255, np.clip(flow, 0, 1) * 255, np.clip(chance, 0, 1) * 255], 1)


def paint_veil(t):
    """Fiato: chiaro alla radice, a filamenti; dove si sfalda lo decide lo shader (verde = quanto è lontano dalla radice)."""
    p, v = t["p"], t["v"]
    return encoded(.86 - .62 * v + .60 * (noise(p * (22, 22, 5), 31) - .5), v, noise(p * 9, 32))


def paint_flame(t):
    """Bianca alla radice, scura in punta, a lingue nette."""
    p, v = t["p"], t["v"]
    return encoded(1.0 - .84 * v + .55 * (noise(p * (16, 16, 7), 31) - .5), v * .92, noise(p * 9, 32))


def paint_wind(t):
    """Righe sottili lungo il nastro."""
    p, v = t["p"], t["v"]
    line = np.abs((t["u"] * 6 + noise(p * 5, 45) * .8) % 1 - .5) < .22
    return encoded(.52 + .30 * line - .22 * v, v * .95, noise(p * 9, 46))


def paint_water(t):
    """Carne di luce liscia: più chiara dove guarda in su, con un filo di schiuma verso la punta."""
    p = t["p"]
    vein = np.clip(1 - np.abs(noise(p * (12, 12, 6), 34) - .5) * 9, 0, 1)
    return encoded(.30 + .22 * t["ao"] + .24 * t["n"][:, 1] + .22 * vein + .22 * (t["v"] > .84), t["v"], noise(p * 7, 35))


def paint_gem(t):
    """Facce nette: ognuna prende luce secondo dove guarda; un filo chiaro sugli spigoli."""
    x = .10 + .34 * t["ao"] + .42 * np.clip(t["n"][:, 1] * .6 + t["n"][:, 0] * .35 + .2, -.2, 1) + .22 * t["v"]
    edge = np.minimum(t["u"] * 5 % 1, 1 - t["u"] * 5 % 1) < .10
    return encoded(x + .22 * edge, t["v"], t["v"] * 0 + .5)


def paint_leaf(t):
    u = np.abs(t["u"] - .5) * 2
    vein = (u < .10) | (np.abs((t["v"] * 7 + u * 1.6) % 1 - .5) < .10)
    return encoded(.30 + .26 * t["ao"] + .20 * t["n"][:, 1] - .18 * t["v"] + .16 * vein - .18 * (u > .86), t["v"], noise(t["p"] * 9, 33))


def paint_bolt(t):
    return encoded(.92 - .30 * t["v"] + .16 * t["n"][:, 1], t["v"], noise(t["p"] * 14, 47))


def paint_ember(t):
    return encoded(.70 + .25 * t["n"][:, 1], t["v"] * 0 + .5, t["v"] * 0)


def blade_edge(t):
    """Il filo delle lame: lì è luce (lo accende il forno)."""
    return np.minimum((t["u"] * 2) % 1, 1 - (t["u"] * 2) % 1) < .13


def paint_blade(t):
    """Acciaio."""
    x = .04 + .46 * t["ao"] + .26 * t["n"][:, 1] + .20 * t["v"] + .12 * (noise(t["p"] * 12, 37) - .5)
    return ramp(STEEL, x, t["rows"], t["cols"], .55)


def painters(name):
    colors = scale(name)

    def paint_stone(t):
        """Sasso scuro con le vene accese: quelle le mette bake (stone_veins)."""
        x = .06 + .62 * t["ao"] + .30 * t["n"][:, 1] + .24 * (noise(t["p"] * 10, 40) - .5)
        return ramp(STONE, x, t["rows"], t["cols"], .6)

    def paint_eye(t):
        """Uno squarcio a mandorla nel buio, con la pupilla a fessura. v = 1 è il centro, u gira attorno."""
        q, a = np.clip(1 - (t["v"] - .22) / .78, 0, 1.2), t["u"] * 2 * np.pi
        x, y = np.abs(q * np.sin(a)), np.abs(q * np.cos(a))
        lid = (x / .98) ** 1.3 + (y / .52) ** 1.3
        out = np.tile(hexes("08060a")[0], (len(q), 1)).astype(float)
        out[lid < 1] = colors[2]
        out[lid < .62] = colors[3]
        out[lid < .34] = colors[4]
        out[(x < .11) & (y < .42)] = hexes("08060a")[0]
        return out

    return dict(veil=paint_veil, flame=paint_flame, wind=paint_wind, water=paint_water, gem=paint_gem, leaf=paint_leaf, bolt=paint_bolt, ember=paint_ember, blade=paint_blade, stone=paint_stone, eye=paint_eye,
                bark=cloth_paint(BARK, .08, 43, (20, 20, 20), .3), iron=bb.paint_iron, rim=cloth_paint(bb.IRON, .10, 41, (16, 16, 16), .2), lining=cloth_paint(bb.LINING, -.10, 42, (14, 14, 14), .2))


def build(name):
    m = Model(bb.bones(), 100.0, 512)
    m.reach = 2.1
    haunt(m)
    globals()[name](m, np.random.default_rng(7))
    m.finish()
    return m
