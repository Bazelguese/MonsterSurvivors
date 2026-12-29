"""I frutti che cambiano cos'è il colpo (pagina 7 del pannello)."""
import types

from attack_fruit_core import *
from attack_fruit_state import slice_


def susinferno(m):
    # Una susina che si apre davanti come la bocca di un forno, col fuoco dentro.
    size = np.array([.33, .37, .33])
    n = 16
    at = ring(n)

    def arch(a):
        """La bocca del forno: piatta sotto, ad arco sopra."""
        x, y = np.sin(a) * .56, np.cos(a) * .58
        return np.array([x * (1.0 if y < 0 else .96), max(y, -.40) + .0, 0])
    edge = np.array([arch(a) for a in at])
    edge[:, 2] = np.sqrt(np.maximum(1 - edge[:, 0] ** 2 - edge[:, 1] ** 2, 0))
    rows = [edge]
    for t in (.22, .45, .68, .88):
        lat = np.radians(38 + (180 - 38) * t)
        full = np.array([(np.sin(a) * np.sin(lat), np.cos(a) * np.sin(lat), np.cos(lat)) for a in at])
        k = smooth(0, .5, t)
        mix = edge * (1 - k) + full * k
        rows.append(mix / np.linalg.norm(mix, axis=1, keepdims=True))
    rows.append(np.repeat([[0, 0, -1.0]], n, 0))
    body = np.array(rows) * size
    body[..., 1] += .035 * smooth(.6, 1, body[..., 1] / size[1])
    put(m, "body", body, "susina", mottle=.30, tone=.03)
    rim = edge * size
    lip = rim * (1.10, 1.10, 1) + (0, 0, .040)
    put(m, "lip", np.array([rim * (1.16, 1.14, .92), lip, rim * (.90, .90, 1) + (0, 0, .036), rim * (.86, .86, .70)]), "iron", settled=True)
    put(m, "inside", np.array([rim * (.86, .86, .70), rim * (.80, .80, .10), rim * (.40, .40, -.45), rim * (.001, .001, -.45)]), "ember", settled=True, heat=.0)
    # Le lingue di fuoco escono e salgono.
    rng = np.random.default_rng(5)
    for x, z, long, wide, heat in ((-.095, .20, .23, .052, -.05), (.0, .25, .31, .066, .20), (.095, .20, .25, .054, .0), (-.045, .15, .33, .055, .05), (.055, .14, .30, .055, -.05)):
        way = curve([(x, -.155, z), (x * 1.1, -.155 + long * .4, z + .035), (x * .8 + rng.uniform(-.03, .03), -.155 + long * .75, z + .02), (x * 1.2, -.155 + long, z + .05)], 5)
        put(m, "flame", pipe(way, np.array([.6, 1, .8, .45, .02]) * wide, 5), "ember", heat=heat)
    stem(m, [(0, .36, -.03), (.0, .44, -.03), (.04, .50, -.02)], .030)
    leaf(m, (0, .42, -.03), (.9, .25, .05), .28, .085, -.45)


def melontano(m):
    # Un melone coi crateri, come una luna.
    craters = [((.10, .25, .95), .34), ((-.62, -.10, .75), .27), ((.55, -.35, .72), .24), ((-.15, -.60, .75), .22), ((-.20, .78, .55), .22), ((.92, .30, .1), .30), ((-.90, .30, -.2), .32), ((.35, -.25, -.90), .36), ((-.40, .35, -.85), .26), ((.70, .55, -.50), .22), ((-.55, -.60, -.55), .28)]
    craters = [(np.array(c) / np.linalg.norm(c), r) for c, r in craters]

    def moon(q, k):
        d = q / max(np.linalg.norm(q), 1e-9)
        s = 1.0
        for c, r in craters:
            away = np.arccos(np.clip(d @ c, -1, 1)) / r
            s += -.085 * smooth(.95, .45, away) + .030 * np.exp(-((away - 1.05) / .22) ** 2)
        return q * s
    ball = lathe([(np.cos(x) * .385, np.sin(x) * .40) for x in np.linspace(0, np.pi, 14)], 22, moon)
    put(m, "body", ball, "moon", craters=craters, density=1.15)
    # Il picciolo a T del melone.
    way = np.array([(0, .35, 0), (.0, .43, 0), (.01, .47, 0)])
    tube(m, "stem", way, (.040, .034, .044), "husk", 6)
    tube(m, "cross", [(-.10, .475, .01), (.01, .48, 0), (.12, .465, -.01)], (.022, .028, .020), "husk", 5)


def moon(t):
    """La buccia: il retato del melone, ma pallido, coi crateri orlati di chiaro."""
    p = t["p"]
    d = p / np.maximum(np.linalg.norm(p, axis=1, keepdims=True), 1e-9)
    scale = hexes("1b1914 45403a 7a7364 b0a78e d9cfb0 f1ead2")
    v = .34 + t["lit"] * .70 + (noise(p * 6, 1041) - .5) * .34 + (noise(p * 30, 1042) - .5) * .18
    web = np.minimum(np.abs(noise(p * 11, 1043) - .5), np.abs(noise(p * 11, 1044) - .5)) < .022
    v = np.where(web, v + .20, v)
    for c, r in t["part"]["craters"]:
        away = np.arccos(np.clip(d @ c, -1, 1)) / r
        v = np.where(away < .86, v - .30 + .12 * (away < .5), v)
        v = np.where((away >= .86) & (away < 1.08), v + .24, v)
    out = shade(t, scale, v)
    # I solchi degli spicchi restano: è pur sempre un melone.
    rib = np.abs(np.mod(t["u"] * 10, 1) - .5) < .035
    return np.where((rib & (noise(p * 8, 1045) > .36))[:, None], shade(t, natural("cacao_verde"), .18 + t["lit"] * .42), out)


def camamelonte(m):
    # Un melone a scaglie di colori diversi, col picciolo arrotolato come una coda di camaleonte.
    p = round_([(.33, 0), (.29, .17), (.10, .315), (-.10, .315), (-.29, .17), (-.33, 0)], 9)
    turn = rot(z=62)
    put(m, "body", lathe(p, 14) @ turn.T, "chameleon", density=1.15)
    # La cresta sul dorso.
    for k, x in enumerate(np.linspace(-.25, .20, 7)):
        y = np.sqrt(max(1 - (x / .37) ** 2, 0)) * .30
        spike(m, (x, y - .012, 0), (x * .8, 1, 0), .085, .030, "crest", 4)
    # La coda: esce dal capo del melone e si arrotola in piano.
    a = np.linspace(0, 2 * np.pi * 1.75, 19)
    r = .195 * (1 - .80 * a / a[-1])
    centre = np.array([.440, .065, .0])
    roll = np.stack([centre[0] - np.sin(a - .9) * -r, centre[1] - np.cos(a - .9) * r, .012 * a / a[-1] * 4], 1)
    way = np.concatenate([[(.20, -.13, 0), (.27, -.145, 0)], roll])
    put(m, "tail", capped(pipe(way, np.concatenate([[.070, .054], np.linspace(.044, .012, 19)]), 6)), "tailskin")
    # Una fogliolina dall'altra parte.
    stem(m, [(-.29, .14, 0), (-.335, .165, 0), (-.375, .20, 0)], .026)
    frond(m, (-.35, .18, 0), (-.5, .7, .4), .22, .085, -.35)


PATCHES = [(84, 126, 62), (54, 124, 114), (192, 152, 60), (178, 92, 50), (152, 58, 58), (112, 146, 62), (62, 98, 128)]


def scaly(t):
    """Scaglie a file sfalsate: ogni macchia di pelle ha preso un colore diverso."""
    p = t["p"]
    a, b = t["u"] * max(4, round(t["w"] * 11)), t["v"] * t["h"] * 12
    row = np.floor(b)
    a = a + .5 * (row % 2)
    cell = np.stack([np.floor(a), row, 0 * row], 1)
    # Il colore è della macchia, non della singola scaglia; ogni tanto una stona.
    mood = noise(p * 3.1, 1051) * 1.15 - .08 + (noise(cell * 7.3 + .5, 1052) - .5) * .26
    pick = np.clip((mood * len(PATCHES)).astype(int), 0, len(PATCHES) - 1)
    x, y = np.mod(a, 1) - .5, np.mod(b, 1)
    edge = (np.hypot(x * 1.9, y * 1.0) > .93) | (np.abs(x) > .455)
    v = .40 + t["lit"] * .66 + .22 * (.5 - y) + (noise(p * 34, 1053) - .5) * .18 - edge * .42
    out = np.zeros((len(p), 3))
    for k, c in enumerate(PATCHES):
        mine = pick == k
        if mine.any():
            out = np.where(mine[:, None], shade(t, scale_of(np.array(c, float)), v), out)
    return out


def macedonia(m):
    # Mezza buccia d'arancia piena di pezzi di tutti gli altri.
    n = 14
    lats = np.radians([90, 106, 126, 150, 180])
    rows = np.array([[(np.sin(a) * np.sin(o), np.cos(a), np.sin(a) * np.cos(o)) for o in np.arange(n) * 2 * np.pi / n] for a in lats]) * (.44, .36, .44)
    put(m, "skin", rows, "arancia", mottle=.2, dots=26)
    rim = rows[0]
    put(m, "rim", np.array([rim, rim * (.90, 1, .90), rim * (.86, 1, .86) - (0, .07, 0), rim * (.001, 1, .001) - (0, .07, 0)]), "cream", settled=True, flip=True)
    # Una fetta di anguria piantata dritta.
    lean = rot(y=-24, z=14)
    for z, flip in ((.030, False), (-.030, True)):
        row = np.array([[(-.004, .36, z), (.004, .36, z)], [(-.085, .18, z), (.085, .18, z)], [(-.17, 0, z), (.17, 0, z)]])
        put(m, "slice", row @ lean.T + (-.13, .02, -.14), "slice", False, settled=True, flip=flip)
    for s in (-1, 1):
        edge = np.array([[(s * .004, .36, .030 * s), (s * .004, .36, -.030 * s)], [(s * .17, 0, .030 * s), (s * .17, 0, -.030 * s)]])
        put(m, "slice", edge @ lean.T + (-.13, .02, -.14), "slice", False, settled=True)
    # Mezza banana che spunta, e tre rondelle.
    way = curve([(.12, -.05, -.17), (.19, .12, -.20), (.215, .25, -.16), (.18, .35, -.10)], 6)
    put(m, "banana", capped(pipe(way, (.070, .074, .070, .060, .042, .018), 6, 30)), "banana", hard=True)
    for at, way in (((.03, .055, .27), (.2, 1, .55)), ((-.255, .06, .13), (-.5, 1, .3)), ((.31, .06, .06), (.6, 1, .1))):
        turned(m, "coin", [(.024, 0), (.024, .078), (-.024, .078)], 8, at, way, "coin", hard=True, settled=True)
    # Una ciliegia, un acino, mirtilli, un kumquat.
    orb(m, (-.05, .095, .10), .098, "ciliegia", 8, 6, tone=.06)
    tube(m, "stalk", curve([(-.05, .18, .10), (-.03, .28, .12), (-.09, .37, .15)], 4), (.014, .010, .010, .016), "husk", 4)
    for at, size, paint in (((.145, .075, .16), .080, "uva"), ((-.17, .065, .235), .058, "mirtillo"), ((.245, .055, -.06), .056, "mirtillo"), ((-.30, .05, -.03), .060, "mirtillo")):
        orb(m, at, size, paint, 6, 5)
    # Cubetti di melone, kiwi e mango.
    for at, size, paint, turn in (((.075, .085, -.03), .068, "polpa_melone", rot(20, 35, 10)), ((-.15, .075, .02), .060, "kiwi", rot(35, 10, 30)), ((.215, .070, .275), .052, "mango", rot(15, 60, 25)), ((-.05, .055, .325), .048, "polpa_rosa", rot(40, 20, 5))):
        box = np.array([[(x * size, y * size, z * size) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (-1, 1)])
        put(m, "cube", capped(box) @ turn.T + at, paint, hard=True, mottle=.3, tone=.08)
    frond(m, (.02, .10, -.10), (.1, .9, .5), .23, .085, -.30)


def coin(t):
    """Una rondella di banana: la polpa coi semini in cerchio, e il giallo sull'orlo."""
    v, u = t["v"], t["u"]
    out = shade(t, CREAM, .72 + t["lit"] * .22)
    dots = (np.abs(np.mod(u * 5, 1) - .5) < .12) & (v > .20) & (v < .32)
    out = np.where(dots[:, None], HUSK[1], out)
    return np.where((v > .60)[:, None], shade(t, natural("banana"), .5 + t["lit"] * .4), out)


def cast_iron(t):
    return metal(t, hexes("060607 111214 1f2125 34373d 545960"), .12)


FAMILY = types.SimpleNamespace(PAINTERS=painters(iron=cast_iron, moon=moon, chameleon=scaly, tailskin=scaly, crest=lambda t: shade(t, scale_of(np.array(PATCHES[3], float)), .4 + t["lit"] * .6 + .3 * t["v"]), slice=slice_, coin=coin))
FRUITS = {"susinferno": (susinferno, 14, 6, EMBER), "melontano": (melontano, 6, 10, ()), "camamelonte": (camamelonte, 0, 8, ()), "macedonia": (macedonia, 0, 26, ())}
