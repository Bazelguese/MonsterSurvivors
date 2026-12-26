"""I cimeli della famiglia Focus: Clessidra crepata, Coda di cometa, Tre corde."""
import numpy as np

from model_core import hexes, noise, rot, smooth
from relic_core import *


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


# --- Clessidra crepata -----------------------------------------------------------------------
GLASS_TURN = rot(z=-11, x=4)
SAND = hexes("6a430f b57c22 f0b544 ffe08c")
SAND_GLOW = [(255, 196, 78), (255, 232, 150)]
PANE = hexes("0c1213 1a2628 2e4143 527072 a9c6c2")
LEAK = np.array([.086, -.168, .121])       # dove il vetro è rotto


def hourglass(m):
    t = lambda rows: tilt(rows, GLASS_TURN)
    for up in (1, -1):
        plate = [(.455, 0), (.455, .245), (.435, .275), (.395, .275), (.375, .245), (.375, 0)]
        rows = lathe([(y * up, r) for y, r in plate], 8, lambda p, c: np.array(p) * (1, 1, 1) - (0, .012 * (c % 3 == 1) * up, 0))
        m.sheet("plate", t(rows), ONE, True, paint="plate", hard=True)
        m.sheet("band", t(lathe([(.432 * up, .284), (.400 * up, .284)], 8)), ONE, True, paint="band")
    for k, a in enumerate(np.radians((62, 180, 298))):
        x, z = .222 * np.sin(a), .222 * np.cos(a)
        rows = lathe([(.385, .026), (.300, .026), (.270, .038), (.235, .024), (.0, .020), (-.235, .024), (-.270, .038), (-.300, .026), (-.385, .026)], 4) + (x, 0, z)
        m.sheet("post", t(rows), ONE, True, paint="post")
    bulb = [(.372, .150), (.330, .176), (.250, .182), (.150, .138), (.060, .055), (.0, .026), (-.060, .055), (-.150, .138), (-.250, .182), (-.330, .176), (-.372, .150)]
    m.sheet("pane", t(lathe(bulb, 10)), ONE, True, paint="pane")
    # La sabbia esce dalla crepa, fa un mucchietto sulla base e cade giù dal bordo.
    out = np.array([np.sin(.62), 0, np.cos(.62)])
    at = lambda far, y: out * far + (0, y, 0)
    spill = lambda way, size: m.sheet("sand", capped(pipe(t(way), size, 5)), ONE, True, paint="sand")
    spill([at(.115, -.160), at(.178, -.172), at(.212, -.225), at(.222, -.360)], [.030, .028, .020, .026])
    m.sheet("sand", t(lathe([(-.318, 0), (-.345, .036), (-.378, .072)], 7) + at(.225, 0)), ONE, True, paint="sand")
    edge = GLASS_TURN @ at(.285, -.380)
    m.sheet("sand", capped(pipe([edge + (-.012, .008, -.010), edge + (.012, -.010, .012), edge + (.020, -.085, .018), edge + (.021, -.140, .018)], [.022, .021, .013, .004], 5)), ONE, True, paint="sand")
    for k, (x, y, z) in enumerate(((.010, -.165, .024), (.032, -.190, .010))):
        stone(m, splinter(np.array([.013, .016, .013]) * (1 - .15 * k), 71 + k, 6), "sand", lambda p, o=edge + (x, y, z): p + o)


def paint_plate(t):
    q = own(t, GLASS_TURN)
    rings = np.mod(np.hypot(q[:, 0] - .05, q[:, 2] + .03) * 26 + noise(q * 7, 641) * 1.6, 1)
    out = shade(t, WOOD, .10 + t["lit"] * .66 + (noise(q * (30, 8, 9), 642) - .5) * .6)
    return line(WOOD[0], out, (rings < .16) & (np.abs(q[:, 1]) > .44), .7)


def paint_band(t):
    out = iron(t, .16, 645)
    return line(BRASS[2], out, np.abs(np.mod(t["u"] * 8, 1) - .5) < .08, .9)


def paint_pane(t):
    q = own(t, GLASS_TURN)
    y, a = q[:, 1], np.arctan2(q[:, 0], q[:, 2])
    far = np.hypot(q[:, 0], q[:, 2])
    # Vetro vecchio: buio dentro, una striscia di luce, fumo sugli orli.
    v = .16 + t["lit"] * .24 + smooth(.15, .185, far) * .14 + (noise(q * 12, 651) - .5) * .22
    v = v + .55 * (np.abs(np.angle(np.exp(1j * (a + .62 + y * .7)))) < .11) * (np.abs(y) > .08)
    out = shade(t, PANE, v / np.maximum(t["dark"], .5))
    # Sotto, il mucchio che pende verso la crepa; sopra, quel che resta.
    heap = -.185 + .055 * np.cos(a - .62) + .016 * noise(q * 30, 653)
    top = .150 + .020 * np.sin(a * 2) + .012 * noise(q * 30, 654)
    sand = ((y < heap) & (y > -.365)) | ((y > .0) & (y < top)) | (np.abs(y) < .055)
    grain = noise(q * 46, 655)
    out = np.where(sand[:, None], shade(t, SAND, .34 + t["lit"] * .55 + (grain - .5) * .5), out)
    # La crepa: un buco da cui escono le righe, chiare di taglio e scure sotto.
    d = q - LEAK
    way = np.arctan2(d[:, 1], d[:, 0] * .8 - d[:, 2] * .6)
    r = np.linalg.norm(d, axis=1)
    star = np.abs(np.mod(way * 7 / (2 * np.pi) + .9 * noise(np.stack([r * 14, r * 0, r * 0], 1), 657), 1) - .5) < .022 + .018 / np.maximum(r * 9, .3)
    near = r < .15 + .13 * noise(np.stack([np.round(way * 1.2), way * 0, way * 0], 1), 658)
    out = np.where((star & near)[:, None], np.where(sand[:, None], PANE[0], PANE[4]), out)
    return np.where((r < .036)[:, None], np.array(SAND_GLOW[0], float), out)


def paint_sand(t):
    return np.array(SAND_GLOW, float)[(noise(t["p"] * 42, 659) > .52).astype(int)]


# --- Tre corde -------------------------------------------------------------------------------
STRING_GLOW = [(255, 222, 136), (255, 246, 208)]
CHAR = hexes("090807 1c1814 3a332a 655a49 a29479")


def strings(m):
    # Una cassa piccola in basso, e un braccio solo che sale e si piega sopra: l'altro è rotto.
    body = np.array([-.015, -.300, 0])
    rows = lathe([(.120, 0), (.112, .120), (.050, .205), (-.040, .215), (-.115, .150), (-.150, .055), (-.155, 0)], 9)
    rows = rows * (1.06, 1, .52)
    m.sheet("shell", rows + body, ONE, True, paint="charred")
    arm = curve([(-.150, -.260, 0), (-.265, -.110, .01), (-.285, .110, .0), (-.205, .300, -.01), (-.030, .400, .0), (.150, .395, .01), (.265, .310, .02)], 13)
    size = np.interp(np.linspace(0, 1, 13), (0, .15, .5, .85, 1), (.062, .054, .045, .036, .016))
    m.sheet("arm", capped(pipe(arm, size, 6)), ONE, True, paint="charred")
    stump = curve([(.130, -.255, 0), (.225, -.150, .005), (.262, -.040, .0)], 5)
    m.sheet("stump", capped(pipe(stump, [.060, .054, .048, .050, .040], 6)), ONE, True, paint="charred", hard=True)
    stone(m, splinter(np.array([.020, .070, .018]), 81, 7), "charred", lambda p: (p @ rot(z=-14).T) + stump[-1] + (.012, .035, .0))
    # Le corde: dall'arco alla cassa, tese, coi loro nodi.
    for k, x in enumerate((-.120, -.010, .100)):
        top = arm[np.abs(arm[:, 0] - x + 20 * (arm[:, 1] < .2)).argmin()]
        low = np.array([x * .72 - .012, -.300, .112])
        m.sheet("string", pipe([top + (0, 0, .040), (top + low) / 2 + (0, 0, .018), low], .0115, 4), ONE, True, paint="string")
        m.sheet("knot", pipe(tilt([(.056 * np.cos(a), 0, .056 * np.sin(a)) for a in np.radians(np.arange(0, 361, 60))], rot(z=[62, 22, -12][k])) + top, .013, 3), ONE, True, paint="leather")
    beam(m, (-.120, -.300, .112), (.095, -.300, .112), .020, .016, "bone", "bridge")
    # Una fascia di cuoio dove il braccio entra nella cassa.
    m.sheet("wrap", pipe(curve([(-.165, -.245, 0), (-.215, -.180, .004), (-.255, -.115, .008)], 4), [.066, .068, .064, .058], 7), ONE, True, paint="wrap")


def paint_charred(t):
    p = t["p"]
    v = .10 + t["lit"] * .72 + (noise(p * 8, 661) - .5) * .55
    out = shade(t, CHAR, v)
    # Bruciato: crepe a quadretti, come il carbone.
    burnt = noise(p * 5, 662) > .46
    crack = (np.abs(noise(p * 17, 663) - .5) < .035) | (np.abs(noise(p * 17 + 9, 664) - .5) < .025)
    return line(CHAR[0], out, burnt & crack, .85)


def paint_string(t):
    return np.array(STRING_GLOW, float)[(noise(t["p"] * (4, 16, 4), 667) > .50).astype(int)]


def paint_wrap(t):
    out = shade(t, LEATHER, leather(t, 335, .34))
    return line(LEATHER[0], out, np.abs(np.mod(t["v"] * 4.5 + t["u"] * 1.0, 1) - .5) < .10, .85)


PAINTERS = {"hot": paint_hot, "crust": paint_crust, "plate": paint_plate, "band": paint_band, "post": lambda t: iron(t, .14, 647), "pane": paint_pane, "sand": paint_sand,
            "charred": paint_charred, "string": paint_string, "wrap": paint_wrap}

# Nome del file: ricetta, da che parte si fotografa (giro, inclinazione), colori che brillano.
RELICS = {"hourglass": (hourglass, 16, 8, SAND_GLOW), "comet": (comet, 8, 6, ICE), "strings": (strings, 14, 6, STRING_GLOW)}
