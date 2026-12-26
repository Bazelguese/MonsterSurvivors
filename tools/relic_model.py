"""I cimeli in 3D, low-poly: le ricette (docs/superpowers/specs/2026-12-26-cimeli-3d-altare-design.md).

    python3 tools/relic_model.py                       sforna modello, tessuto e foto in art/relics/
    python3 tools/relic_model.py --only bell           uno solo
    python3 tools/relic_model.py --preview <cartella>  anche un foglio di foto da guardare
    python3 tools/relic_model.py --check               solo i controlli

Sono della mano del domatore (Davide, 2026-12-26): oggetti vecchi e consumati, scuri, dipinti a
pixel, con un colore acceso solo. Attrezzi in tools/model_core.py. Ogni cimelio è sospeso: il suo
centro è l'origine, Y in alto, il davanti è +Z. Misure in unità del gioco.
"""
import argparse
import hashlib
import io
import os
import sys

import numpy as np
from PIL import Image

from model_core import Model, axis_rot, edged, hexes, noise, paint_model, rot, smooth, snapshot, write_glb
from tamer_model import BRASS, EDGE, LEATHER, leather, line, shade, wear

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "relics")
ATLAS = 384
DENSITY = 100.0
MAX_TRIANGLES = 800
REACH = 0.54          # girando sta tutto in un cerchio così: il riquadro del poster è poco più largo
PHOTO = 256

# --- Colori: dal più scuro al più chiaro. Niente viola né rosa. ------------------------------
BRONZE = hexes("0b0805 21170b 41301a 6b5128 96753a")
GOLD = hexes("3a2508 7d5313 c08a24 f0bd4c ffe08a")
GREEN_RUST = hexes("0c1614 1b322d 30554b 55806f")
IRON = hexes("08090b 15181b 282d31 454c51 6f777a")
SHELL = hexes("0a0705 1d140d 38281a 5a432b 82653f")
KERNEL = hexes("1c120a 46311b 7d5c34 ae8a55")
SPROUT = hexes("12240e 2c4f1b 55852c 8cc044 c6ec7c")
ROOT = hexes("2a2114 6b5a3c a8946a")
METEOR = hexes("050608 0e1114 1c2126 31383f 525b63")
ICE = [(38, 104, 178), (92, 178, 244), (206, 240, 255)]


# --- Forme -----------------------------------------------------------------------------------
ONE = lambda r, c: {"root": 1}


def lathe(profile, n, bend=None):
    """Una forma al tornio: profile = (quota, raggio) dall'alto in basso; bend(p, k) la rovina."""
    a = np.arange(n) * 2 * np.pi / n
    rows = np.array([[(r * np.sin(t), y, r * np.cos(t)) for t in a] for y, r in profile])
    return rows if bend is None else np.array([[bend(p, c) for c, p in enumerate(row)] for row in rows])


def pipe(way, radii, n, start=0.0):
    """Un tubo lungo una strada di punti, senza torcersi."""
    way = np.asarray(way, float)
    along = np.gradient(way, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    side = np.cross(along[0], (0, 0, 1) if abs(along[0][2]) < .8 else (1, 0, 0))
    rows = []
    for p, d, r in zip(way, along, np.broadcast_to(radii, len(way))):
        side = side - d * (side @ d)
        side /= np.linalg.norm(side)
        other = np.cross(d, side)
        a = np.radians(start) + np.arange(n) * 2 * np.pi / n
        rows.append([p + r * (np.cos(t) * side + np.sin(t) * other) for t in a])
    return np.array(rows)


def capped(rows):
    """Chiude un tubo coi suoi due tappi."""
    return np.concatenate([np.repeat(rows[:1].mean(axis=1, keepdims=True), rows.shape[1], 1), rows, np.repeat(rows[-1:].mean(axis=1, keepdims=True), rows.shape[1], 1)])


def hull(planes):
    """Il solido chiuso da questi piani, ognuno (verso di fuori, distanza dall'origine): le sue
    facce, come (numero del piano, punti in ordine)."""
    n = np.array([p[0] / np.linalg.norm(p[0]) for p in planes])
    d = np.array([p[1] for p in planes], float)
    found = [[] for _ in planes]
    for a in range(len(n)):
        for b in range(a + 1, len(n)):
            for c in range(b + 1, len(n)):
                m = n[[a, b, c]]
                if abs(np.linalg.det(m)) < 1e-4:
                    continue
                p = np.linalg.solve(m, d[[a, b, c]])
                if (n @ p <= d + 1e-7).all():
                    for k in (a, b, c):
                        if not any(np.linalg.norm(p - q) < 1e-4 for q in found[k]):
                            found[k].append(p)
    out = []
    for k, points in enumerate(found):
        if len(points) < 3:
            continue
        points = np.array(points)
        side = np.cross(n[k], (0, 1, 0) if abs(n[k][1]) < .9 else (1, 0, 0))
        q = points - points.mean(axis=0)
        out.append((k, points[np.argsort(np.arctan2(q @ np.cross(n[k], side), q @ side))]))
    return n, d, out


def stone(m, planes, paint, move=lambda p: p, hot=(), density=1.0):
    """Una pietra spaccata: facce piane. hot = i piani dove si è rotta."""
    n, d, faces = hull(planes)
    for k, points in faces:
        m.face("hot" if k in hot else "stone", move(points), {"root": 1}, "hot" if k in hot else paint, density, n=n, d=d, k=k, back=move)


def splinter(size, seed, count=9):
    """Piani a caso per una scheggia larga size (x, y, z)."""
    rng = np.random.default_rng(seed)
    out = []
    for k in range(count):
        y = 1 - 2 * (k + .5) / count
        a = k * 2.4 + rng.uniform(-.3, .3)
        v = np.array([np.cos(a) * np.sqrt(1 - y * y), y, np.sin(a) * np.sqrt(1 - y * y)])
        out.append((v / size, rng.uniform(.8, 1.0) / np.linalg.norm(v / size)))
    return out


def tilt(rows, turn, about=(0, 0, 0)):
    return (np.asarray(rows, float) - about) @ turn.T + about


# --- Campanella ------------------------------------------------------------------------------
BELL_TURN = rot(z=-13, x=6)
CHIP = 3               # lo spicchio dell'orlo dove manca un pezzo
BELL_SIDES = 14


def bell(m):
    def broken(p, c):
        # Un morso nell'orlo, largo tre spicchi, e il metallo un po' ammaccato.
        p = np.array(p, float)
        low = smooth(-.16, -.31, p[1])
        off = min(abs(c - CHIP), BELL_SIDES - abs(c - CHIP))
        p[1] += low * {0: .115, 1: .065}.get(off, 0)
        p[[0, 2]] *= 1 - .045 * noise(np.array([p * 5 + 3]), 5)[0] - low * {0: .10, 1: .03}.get(off, 0)
        return p
    t = lambda rows: tilt(rows, BELL_TURN)
    outer = lathe([(.300, .0), (.300, .075), (.275, .150), (.215, .195), (.09, .215), (-.05, .238), (-.15, .275), (-.235, .335), (-.285, .385), (-.315, .388)], BELL_SIDES, broken)
    inner = lathe([(-.315, .388), (-.318, .340), (-.20, .270), (-.02, .205), (.17, .165), (.23, .0)], BELL_SIDES, broken)
    m.sheet("outer", t(outer), ONE, True, paint="bell")
    # Il dentro guarda in dentro: il verso lo decide la ricetta.
    m.sheet("inner", t(inner), ONE, True, paint="hollow", settled=True, density=.7)
    a = np.radians(np.linspace(-20, 200, 8))
    m.sheet("loop", t(pipe(np.stack([.088 * np.cos(a), .335 + .088 * np.sin(a), 0 * a], 1), .029, 5)), ONE, True, paint="loop")
    # Il batacchio pende dritto: la campana è storta, lui no.
    top = BELL_TURN @ np.array([0, .20, 0])
    end = np.array([top[0] * .5 - .015, -.400, .03])
    m.sheet("rod", pipe([top, top * .4 + end * .6, end], .018, 4), ONE, True, paint="iron")
    m.sheet("clapper", lathe([(.075, 0), (.055, .055), (0, .078), (-.052, .058), (-.082, 0)], 7) + end, ONE, True, paint="clapper")
    # Una striscia di cuoio annodata all'anello, strappata in fondo.
    a = np.radians(np.arange(0, 361, 60))
    knot = np.array([-.072, .388, 0])
    m.sheet("knot", t(pipe(knot + np.stack([.044 * np.cos(a), .030 * np.cos(a), .048 * np.sin(a)], 1), .019, 4)), ONE, True, paint="strap")
    for way, wide in (([(-.105, .385, .010), (-.175, .335, .050), (-.225, .205, .080), (-.262, .065, .085), (-.325, -.030, .120)], (.026, .034, .036, .034, .010)),
                      ([(-.100, .370, -.020), (-.170, .320, -.060), (-.215, .235, -.085)], (.022, .028, .012))):
        way = t(way)
        wide = np.array(wide)[:, None] * np.array([.45, .25, 1.0])
        strip = np.stack([way - wide, way + wide], 1)
        m.sheet("strap", strip, ONE, paint="strap")
        m.sheet("strap", strip - (.004, 0, .004), ONE, flip=True, paint="strap")


def own(t, turn):
    """Il punto com'era prima di inclinare l'oggetto."""
    return t["p"] @ turn


def rusted(t, out, q, seed):
    """Il verde del bronzo: cola in giù dai rilievi e resta negli angoli, a chiazze sfumate."""
    streak = noise(np.stack([q[:, 0] * 15, q[:, 1] * 2.6, q[:, 2] * 15], 1), seed)
    grain = noise(q * 38, seed + 1)
    under = np.maximum(smooth(.05, .145, q[:, 1]) * (q[:, 1] < .150), smooth(-.23, -.120, q[:, 1]) * (q[:, 1] < -.118))
    where = streak * .72 + grain * .30 + under * .26 + (1 - t["dark"]) * .30
    # Il bordo delle chiazze si dirada a puntini, come il fango del cappotto.
    k = where > .70 + .16 * noise(t["p"] * 60, seed + 2)
    return np.where(k[:, None], shade(t, GREEN_RUST, .06 + t["lit"] * .62 + (streak - .5) * .7), out)


def paint_bell(t):
    q = own(t, BELL_TURN)
    y, a = q[:, 1], np.arctan2(q[:, 0], q[:, 2])
    v = .06 + t["lit"] * .74 + (noise(t["p"] * 19, 301) - .5) * .42 - wear(t) * .20
    out = shade(t, BRONZE, v)
    out = rusted(t, out, q, 303)
    # Due filetti in rilievo, e fra loro gli anelli intrecciati del legame, uno dopo l'altro.
    for at in (.165, -.105):
        out = line(BRONZE[0], out, np.abs(y - at + .014) < .008, .8)
        out = np.where((np.abs(y - at) < .009)[:, None], shade(t, GOLD, .10 + t["lit"] * .62 - wear(t) * .7), out)
    around = np.mod(a / (2 * np.pi) * 7, 1) - .5
    x = around * 2 * np.pi * .225 / 7
    for cx in (-.034, .034):
        on = np.abs(np.hypot(x - cx, y - .030) - .052) < .011
        out = np.where(on[:, None], shade(t, GOLD, .04 + t["lit"] * .58 - wear(t) * .70), out)
    # L'orlo consumato dalle mani: lì è ancora oro. E dove manca il pezzo il metallo è vivo.
    lip = (y < -.262 + .022 * noise(t["p"] * 30, 305)) | ((t["v"] > .955))
    worn = noise(t["p"] * 9, 309)
    out = np.where((lip & (worn > .30))[:, None], shade(t, GOLD, .02 + t["lit"] * .72 + (worn - .5) * .9 - wear(t) * .35), out)
    # La crepa che sale dal morso.
    chip = 2 * np.pi * CHIP / BELL_SIDES
    way = chip + (noise(np.stack([y * 16, y * 0, y * 0], 1), 307) - .5) * .42
    crack = (np.abs(np.angle(np.exp(1j * (a - way)))) < .035 + .05 * smooth(.0, -.22, y)) & (y < .09)
    return line((6, 5, 4), out, crack, .95)


def paint_hollow(t):
    q = own(t, BELL_TURN)
    out = shade(t, BRONZE, .05 + t["lit"] * .30 + noise(t["p"] * 15, 311) * .18)
    return np.where((q[:, 1] < -.292)[:, None], shade(t, GOLD, .20 + t["lit"] * .55), out)


def paint_loop(t):
    return shade(t, BRONZE, .22 + t["lit"] * .80 - wear(t) * .3)


def paint_iron(t):
    return shade(t, IRON, .14 + t["lit"] * .70 + (noise(t["p"] * 30, 321) - .5) * .4)


def paint_clapper(t):
    return shade(t, GOLD, .20 + t["lit"] * .85 - wear(t) * .4)


def paint_strap(t):
    return line(LEATHER[4], shade(t, LEATHER, leather(t, 331, .34)), (t["name"] == "strap") & (np.abs(t["u"] - .5) > .40), .45)


# --- Seme testardo ---------------------------------------------------------------------------
SEED_TURN = rot(z=9)
SEED_SIZE = np.array([.292, .335, .245])
SPLIT = {1: rot(z=-8), -1: rot(z=8)}      # le due metà si aprono in alto


def pit(lat, lon):
    """La superficie del nocciolo: a punta sotto, coi solchi."""
    p = np.array([np.sin(lat) * np.sin(lon), np.cos(lat), np.sin(lat) * np.cos(lon)])
    low = max(-p[1], 0)
    p[[0, 2]] *= 1 - .30 * low ** 1.5
    p[1] -= .22 * low ** 4
    groove = noise(np.array([p * (5.5, 2.2, 5.5) + 4]), 401)[0]
    return p * SEED_SIZE * (1.03 - .17 * groove)


def seed(m):
    skin = []
    lats = np.radians([0, 26, 52, 78, 104, 130, 155, 180])
    for side in (1, -1):
        # Mezza buccia: da davanti a dietro passando di fianco.
        lons = np.radians(np.linspace(0, 180, 7)) * side
        half = np.array([[pit(a, o) for o in lons] for a in lats])
        half[..., 0] += side * .012
        foot = np.array([0, -.36, 0])
        put = lambda rows: tilt(tilt(rows, SPLIT[side], foot), SEED_TURN)
        skin.append(tilt(half, SPLIT[side], foot).reshape(-1, 3))
        m.sheet("shell", put(half), ONE, flip=side < 0, paint="shell", hard=True)
        # La faccia spaccata: l'orlo, poi l'incavo.
        rim = np.concatenate([half[:, 0], half[::-1, -1][1:-1]])
        middle = rim.mean(axis=0)
        cut = np.array([rim, middle + (rim - middle) * .70, middle + (rim - middle) * .56 + (side * .055, 0, 0), np.repeat(middle[None] + (side * .085, 0, 0), len(rim), 0)])
        m.sheet("cut", put(cut), ONE, True, flip=side < 0, paint="cut", settled=True, density=.8)
    # Il fil di ferro: due giri storti e tesi (passano dove il nocciolo sporge di più), con le
    # punte attorcigliate.
    skin = np.concatenate(skin)

    def taut(o, at, lean):
        d = np.array([np.sin(o), 0, np.cos(o)])
        y = at + lean * np.sin(o + .6)
        return d * ((skin[np.abs(skin[:, 1] - y) < .085] @ d).max() + .008) + (0, y, 0)

    for at, lean in ((.085, .060), (-.120, -.070)):
        m.sheet("wire", tilt(pipe([taut(o, at, lean) for o in np.radians(np.arange(0, 361, 24))], .012, 3), SEED_TURN), ONE, True, paint="wire")
    knot = taut(.35, .085, .060)
    for turn in (0, np.pi):
        twist = [knot + (.016 * a, .010 * a + .013 * np.sin(a * 1.9 + turn), .018 * a + .013 * np.cos(a * 1.9 + turn)) for a in range(5)]
        twist.append(knot + (.095 + .03 * np.cos(turn), .070 + .025 * np.cos(turn), .085))
        m.sheet("wire", tilt(pipe(twist, .0095, 3), SEED_TURN), ONE, True, paint="wire")
    # Il germoglio: esce lo stesso, storto per scansare il filo.
    stem = np.array([(.0, -.08, .0), (.012, .12, .012), (-.012, .27, .03), (.035, .375, .015), (.030, .465, -.005)])
    m.sheet("stem", pipe(stem, [.046, .044, .036, .029, .020], 5), ONE, True, paint="stem")
    leaf(m, stem[-2], (.92, .44, .20), .300, .105, 1)
    leaf(m, stem[-1], (-.80, .50, .34), .205, .078, -1)
    m.sheet("bud", capped(pipe([stem[-1] - (0, .01, 0), stem[-1] + (.004, .035, 0), stem[-1] + (.016, .078, .004)], [.020, .030, .006], 5)), ONE, True, paint="bud")
    # Due radici che cercano la terra.
    for way in ([(.0, -.33, .02), (.025, -.41, .05), (-.010, -.47, .065), (.02, -.53, .06)], [(-.02, -.34, -.01), (-.075, -.41, -.02), (-.085, -.475, .01)]):
        m.sheet("root", tilt(pipe(way, np.linspace(.026, .005, len(way)), 4), SEED_TURN), ONE, True, paint="root")


def leaf(m, start, way, long, wide, side):
    """Una foglia piegata lungo la costa, che ricade; due facce, perché il gioco non disegna il retro."""
    way = np.array(way) / np.linalg.norm(way)
    across = np.cross(way, (0, 1, 0))
    across /= np.linalg.norm(across)
    up = np.cross(across, way)
    rows = []
    for t, w in ((0, .10), (.18, .62), (.42, 1.0), (.68, .80), (.88, .36), (1.0, .02)):
        spine = np.asarray(start) + way * long * t - np.array((0, 1, 0)) * long * .52 * t ** 2.4
        torn = .72 if abs(t - .68) < .01 else 1.0      # un morso su un lato
        rows.append([spine - across * wide * w + up * wide * w * .42, spine, spine + across * wide * w * torn + up * wide * w * .42])
    rows = np.array(rows)
    m.sheet("leaf", rows, ONE, flip=False, paint="leaf")
    m.sheet("leaf_back", rows - up * .004, ONE, flip=True, paint="leaf")


def paint_shell(t):
    p = own(t, SEED_TURN)
    groove = noise(p / SEED_SIZE * (5.5, 2.2, 5.5) + 4, 401)
    v = .16 + t["lit"] * .68 - (groove - .45) * 1.15 + (noise(p * 28, 411) - .5) * .36
    return shade(t, SHELL, v)


def paint_cut(t):
    # Legno chiaro sull'orlo, buio in fondo: il germoglio esce da lì.
    v = .92 - t["v"] * .95 + (noise(t["p"] * (30, 7, 30), 415) - .5) * .5
    return shade(t, KERNEL, v * (.55 + t["lit"] * .6))


def paint_wire(t):
    out = shade(t, IRON, .30 + t["lit"] * .75)
    return line((92, 50, 22), out, noise(t["p"] * 24, 421) > .66, .6)


def paint_stem(t):
    return shade(t, SPROUT, .26 + t["lit"] * .55 + smooth(-.05, .40, t["p"][:, 1]) * .22)


def paint_leaf(t):
    side = np.abs(t["u"] - .5) * 2
    v = .34 + t["lit"] * .52 + (noise(t["p"] * 22, 431) - .5) * .28 - .14 * side
    out = shade(t, SPROUT, v)
    out = np.where((side < .13)[:, None], shade(t, SPROUT, .82 + t["lit"] * .2), out)
    veins = np.abs(np.mod(t["v"] * 5.5 - side * .9, 1) - .5) < .10
    out = np.where((veins & (side > .13) & (side < .82))[:, None], shade(t, SPROUT, v + .20), out)
    # L'orlo secco: è vivo, ma non se la passa bene.
    dry = (side > .80) & (noise(t["p"] * 17, 433) > .50)
    return line((96, 74, 30), out, dry, .75)


def paint_bud(t):
    return shade(t, SPROUT, .74 + t["lit"] * .4)


def paint_root(t):
    return shade(t, ROOT, .25 + t["lit"] * .7 - t["v"] * .1)


# --- Coda di cometa --------------------------------------------------------------------------
FLY = np.array([.62, .74, .26]) / np.linalg.norm([.62, .74, .26])     # dove andava, prima di cadere
# La scheggia intera, col naso in alto (y = verso dove volava): sette fianchi che si stringono
# verso la coda, e il muso. Poi i tagli dove si è spaccata: (verso, a che quota).
FLANKS = [(4, .205), (57, .225), (106, .190), (158, .215), (212, .200), (262, .230), (310, .195)]
NOSE = [((.08, 1, -.10), .275), ((.75, .72, .25), .262), ((-.62, .80, .42), .255), ((.05, .70, -.78), .262)]
BREAKS = [((.34, 1, .16), .035), ((-.42, 1, -.22), -.190)]
HALVES = ((1, .22, .42), .010)
GAP = .021


def comet(m):
    side = np.cross(FLY, (0, 0, 1))
    side /= np.linalg.norm(side)
    frame = np.stack([side, FLY, np.cross(side, FLY)], 1)
    whole = [(np.array([np.cos(np.radians(a)), -.30, np.sin(np.radians(a))]), d) for a, d in FLANKS] + [(np.array(n, float), d) for n, d in NOSE]
    unit = lambda v: np.array(v, float) / np.linalg.norm(v)
    first, second, half = (unit(BREAKS[0][0]), BREAKS[0][1]), (unit(BREAKS[1][0]), BREAKS[1][1]), (unit(HALVES[0]), HALVES[1])
    above = lambda cut: (-cut[0], -cut[1] - GAP)
    below = lambda cut: (cut[0], cut[1] - GAP)
    pieces = [([above(first), above(half)], (.014, .012, .008), rot(z=-3)), ([above(first), below(half)], (-.020, -.004, .0), rot(z=5, x=3)),
              ([below(first), above(second)], (.0, .0, .0), np.eye(3)), ([below(second)], (.012, -.022, .010), rot(z=-7, x=4))]
    for cuts, push, turn in pieces:
        stone(m, whole + cuts, "crust", lambda p, push=push, turn=turn: (p @ turn.T + push) @ frame.T, range(len(whole), len(whole) + len(cuts)))
    # La coda: le schegge rimaste indietro, sempre più piccole.
    for k, (place, size) in enumerate((((.075, -.500, .03), (.066, .100, .060)), ((-.060, -.600, -.03), (.052, .080, .048)), ((.040, -.720, .01), (.038, .060, .036)))):
        stone(m, splinter(np.array(size), 31 + k, 8), "crust", lambda p, place=place, k=k: (p @ rot(y=50 * k, z=16 * (-1) ** k).T + place) @ frame.T, (0, 1, 2), 1.2)


def rim_of(t):
    """Quanto manca al primo spigolo della faccia, in unità."""
    part = t["part"]
    # Il punto com'era prima di spostare il pezzo: il pezzo si muove tutto insieme.
    base = part["back"](np.zeros((1, 3)))[0]
    turn = np.stack([part["back"](np.eye(3)[k][None])[0] - base for k in range(3)], 1)
    p = (t["p"] - base) @ turn
    n, d, k = part["n"], part["d"], part["k"]
    out = np.full(len(p), 9.0)
    for j in range(len(n)):
        lean = np.sqrt(max(1 - (n[j] @ n[k]) ** 2, 0))
        if j != k and lean > 1e-3:
            out = np.minimum(out, (d[j] - p @ n[j]) / lean)
    return out


def paint_hot(t):
    """Dove si è spaccata: la crosta sul bordo, poi azzurro, e in mezzo quasi bianco."""
    e = rim_of(t)
    p = t["p"]
    hot = e * (6.2 if t["w"] > .12 else 14.0) + noise(p * 15, 501) * .62 + noise(p * 40, 502) * .22 - .22
    out = np.array(ICE, float)[np.digitize(hot, (.42, .82))]
    veins = np.abs(noise(p * 11, 503) - .5) < .035
    out = np.where((veins & (hot > .42))[:, None], np.array(ICE[0], float), out)
    crust = e < (.013 + .012 * noise(p * 22, 505)) * (1.0 if t["w"] > .12 else .3)
    return np.where(crust[:, None], shade(t, METEOR, .10 + t["lit"] * .5), out)


def paint_crust(t):
    p = t["p"]
    e = rim_of(t)
    # Ogni faccia ha il suo tono; sopra, la pietra bruciata coi suoi buchi.
    own_tone = noise(t["n"][:1] * 7 + 3, 507)[0]
    v = .02 + t["lit"] * .62 + (own_tone - .5) * .34 + (noise(p * 14, 511) - .5) * .42
    pits = noise(p * 27, 513)
    v = np.where(pits > .72, v - .40, np.where(pits > .66, v + .12, v))
    # Gli spigoli sono consumati: prendono luce, a tratti.
    v = np.where((e < .011) & (noise(p * 13, 515) > .36), v + .38, v)
    return shade(t, METEOR, v)


PAINTERS = {"bell": paint_bell, "hollow": paint_hollow, "loop": paint_loop, "iron": paint_iron, "clapper": paint_clapper, "strap": paint_strap,
            "shell": paint_shell, "cut": paint_cut, "wire": paint_wire, "stem": paint_stem, "leaf": paint_leaf, "bud": paint_bud, "root": paint_root,
            "hot": paint_hot, "crust": paint_crust}

# Nome del file, ricetta, da che parte si fotografa (giro, inclinazione).
RELICS = {"bell": (bell, 22, 6), "seed": (seed, 14, 8), "comet": (comet, 8, 6)}


# --- Controlli e file ------------------------------------------------------------------------
def build(name):
    m = Model([("root", None, (0, 0, 0))], DENSITY, ATLAS)
    RELICS[name][0](m)
    points = np.array(m.pos)
    # Sospeso: l'asse su cui gira passa dove il cerchio che lo contiene è il più piccolo.
    m.shift = (points.max(axis=0) + points.min(axis=0)) / 2
    for k in range(1, 2000):
        away = points[:, [0, 2]] - m.shift[[0, 2]]
        m.shift[[0, 2]] += away[np.hypot(away[:, 0], away[:, 1]).argmax()] / (k + 1)
    m.finish()
    return m


def checks(name, m):
    bad = []
    say = lambda ok, text: (print(("[ok] " if ok else "[NO] ") + "%s: %s" % (name, text)), None if ok else bad.append(text))
    say(len(m.tris) <= MAX_TRIANGLES, "triangoli: %d (al massimo %d)" % (len(m.tris), MAX_TRIANGLES))
    inside = sorted({q["name"] for k, q in enumerate(m.parts) if q["closed"] and not q["settled"] and m.volume(k) < -1e-7})
    say(not inside, "le facce guardano in fuori %s" % ", ".join(inside))
    p = m.pos[m.tris]
    say(np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).min() > 1e-8, "nessun triangolo vuoto")
    say(m.uv.min() >= 0 and m.uv.max() <= 1, "tessuto dentro il foglio (usate %d righe su %d)" % (m.used, m.atlas))
    q = m.pos - m.shift
    say(np.hypot(q[:, 0], q[:, 2]).max() < REACH and np.abs(q[:, 1]).max() < REACH, "girando sta nel riquadro (largo %.2f, alto %.2f)" % (np.hypot(q[:, 0], q[:, 2]).max(), np.abs(q[:, 1]).max()))
    return bad


def photo(name, m, texture):
    """La foto per fasce e mappa: grande, poi rimpicciolita, col filo chiaro del ritratto."""
    big, empty = 4, (255, 0, 255)
    img = snapshot(m, texture, {}, RELICS[name][1], RELICS[name][2], PHOTO * big, PHOTO * big, REACH * 2.1, 0, back=empty, glow=True)
    return Image.fromarray(edged(img, np.any(img != np.array(empty, np.uint8), 2), PHOTO, EDGE), "RGBA")


def make(name, args):
    m = build(name)
    bad = checks(name, m)
    if args.check:
        return not bad
    texture = paint_model(m, PAINTERS, ICE)
    m.pos = m.pos - m.shift
    shot = photo(name, m, texture)
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
        tiles = [snapshot(m, texture, {}, turn, 12, 420, 420, 1.2, 0, glow=True) for turn in (20, 80, 140, 200, 260, 320)]
        tiles += [snapshot(m, texture, {}, 20, 50, 420, 420, 1.2, 0, glow=True), snapshot(m, texture, {}, 20, -30, 420, 420, 1.2, 0, glow=True)]
        Image.fromarray(np.concatenate([np.concatenate(tiles[:4], 1), np.concatenate(tiles[4:], 1)], 0)).save(os.path.join(args.preview, name + ".png"))
        shot.save(os.path.join(args.preview, name + "_photo.png"))
    if bad:
        return False
    os.makedirs(OUT, exist_ok=True)
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    with open(os.path.join(OUT, name + "_cloth.png"), "wb") as f:
        f.write(data.getvalue())
    shot.save(os.path.join(OUT, name + "_photo.png"))
    path = os.path.join(OUT, name + ".glb")
    write_glb(path, m, data.getvalue(), {}, 1, name.capitalize())
    print("Scritti art/relics/%s, impronta %s" % (name, hashlib.sha256(open(path, "rb").read()).hexdigest()[:12]))
    return True


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--only", choices=list(RELICS))
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    good = [make(name, args) for name in ([args.only] if args.only else RELICS)]
    if not all(good):
        sys.exit("Un controllo non passa: quel cimelio non è stato scritto.")


if __name__ == "__main__":
    main()
