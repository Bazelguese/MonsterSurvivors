"""I cimeli della famiglia Eserciti: Stendardo rubato, Parafulmine, Corno d'ambra."""
import numpy as np

from model_core import hexes, noise, rot, smooth
from relic_core import *

# --- Stendardo rubato ------------------------------------------------------------------------
CRIMSON = hexes("1c0409 4b0c1b 8d1b34 cc3a57 ee7c8c")
SIGN = hexes("060406 120a0e 24141a")
HEM = (.10, .30, .05, .22, .0, .16, .42, .24, .34)      # quanto manca in fondo, da sinistra a destra


def banner(m):
    turn = rot(z=-7)
    t = lambda rows: tilt(np.asarray(rows, float), turn)
    # L'asta: spezzata sotto; in cima il ferro della lancia.
    pole = curve([(-.285, -.500, 0), (-.278, -.200, .008), (-.288, .150, -.006), (-.280, .430, 0)], 6)
    m.sheet("pole", t(capped(pipe(pole, .024, 6))), ONE, True, paint="wood")
    for k, (x, long) in enumerate(((-.297, .062), (-.274, .040))):
        stone(m, splinter(np.array([.011, long, .011]), 61 + k, 6), "wood", lambda p, x=x: t(p + (x, -.520, .004)))
    m.sheet("point", t([[(-.280 + w * .046 * np.sin(a), y, w * .017 * np.cos(a)) for a in np.arange(4) * np.pi / 2] for y, w in ((.590, .02), (.490, 1), (.455, .62), (.415, .60))]), ONE, True, paint="rusty", hard=True)
    beam(m, turn @ (-.310, .385, .030), turn @ (.335, .400, .026), .018, .018, "wood", "bar", steps=4, lean=.016, seed=5)
    # La tela: appesa alla traversa, gonfia d'aria e strappata.
    rows = []
    for r in range(8):
        y = r / 7
        row = []
        for c in range(9):
            x = c / 8
            low = .82 - HEM[c]
            row.append((-.245 + .555 * x + .022 * np.sin(y * 5 + c), .378 - low * y - .014 * np.sin(x * np.pi) * (1 - y),
                        .050 + (.028 + .080 * y) * np.sin(x * 7.4 + y * 2.2)))
        rows.append(row)
    cloth(m, t(rows), "crimson", "flag", .007)
    # I lacci che la tengono alla traversa.
    for x in (-.215, -.030, .150, .290):
        ring = [(x + .006 * np.cos(a * 2), .390 + .034 * np.cos(a), .030 + .034 * np.sin(a)) for a in np.radians(np.arange(0, 361, 72))]
        m.sheet("lace", t(pipe(ring, .010, 3)), ONE, True, paint="leather")


def paint_crimson(t):
    u, v = t["u"], t["v"]
    p = t["p"]
    fold = np.sin(u * 7.4 + v * 2.2)
    weave = noise(np.stack([u * 60, v * 9, v * 0], 1), 741) * .5 + noise(np.stack([u * 9, v * 70, v * 0], 1), 742) * .5
    val = .26 + t["lit"] * .50 + fold * .17 + (weave - .5) * .55 - wear(t) * .40
    out = shade(t, CRIMSON, val)
    # Il segno dell'orda: una maschera nera coi due occhi, che lasciano vedere la tela.
    y = v * (.82 - np.interp(u, np.linspace(0, 1, 9), HEM))
    x = u * .555 - .262
    dy = y - .245
    mask = (x / .125) ** 2 + (dy / (.140 - .050 * (dy > 0) * (np.abs(x) / .125))) ** 2 < 1 - .22 * noise(p * 22, 743)
    horns = (np.abs(np.abs(x) - .105 - (dy + .075) * -.22) < .026 + (dy + .075) * .16) & (dy < -.075) & (dy > -.190)
    eyes = ((np.abs(x) - .052) / .030) ** 2 + ((dy + .012 - (np.abs(x) - .052) * .45) / .021) ** 2 < 1
    ink = (mask | horns) & ~eyes & (noise(p * 40, 744) > .24)
    out = np.where(ink[:, None], shade(t, SIGN, .15 + t["lit"] * .5 + fold * .18), out)
    out = np.where((eyes & mask)[:, None], shade(t, CRIMSON, .86), out)
    # Orlo sfilacciato e una fascia più scura in alto.
    out = np.where(((v > .945) & (noise(p * 44, 745) > .45))[:, None], shade(t, CRIMSON, val + .32), out)
    return line(CRIMSON[0], out, (v < .05) | (np.abs(v - .085) < .010), .7)


# --- Parafulmine -----------------------------------------------------------------------------
GLAZE = hexes("0f151b 24303c 465a6d 7892a8 c2d6ea")
SPARK = [(150, 192, 255), (226, 240, 255)]
ROD_WAY = curve([(-.020, -.090, .0), (-.012, .080, .008), (.030, .220, -.006), (.010, .345, .012), (.095, .490, .0), (.118, .565, .0)], 12)


def rod(m):
    # L'isolatore: tre campane di ceramica una sull'altra, con un pezzo che manca.
    def broken(p, c):
        p = np.array(p, float)
        if c in (2, 3) and np.hypot(p[0], p[2]) > .15 and p[1] < -.24:
            p[[0, 2]] *= .74
            p[1] += .022
        return p
    profile = [(-.050, 0), (-.055, .058), (-.085, .078), (-.105, .150), (-.135, .165), (-.155, .150), (-.160, .090), (-.190, .088), (-.215, .178), (-.248, .195), (-.268, .178), (-.272, .098), (-.300, .096), (-.330, .120), (-.350, .0)]
    m.sheet("glaze", lathe(profile, 11, broken), ONE, True, paint="glaze")
    # Il gambo di ferro sotto, strappato dal tetto, con la sua piastra storta.
    m.sheet("stem", capped(pipe([(0, -.335, 0), (.006, -.430, .004), (.024, -.500, .0)], [.042, .036, .034], 6)), ONE, True, paint="rusty")
    beam(m, (-.140, -.485, .0), (.185, -.515, .010), .075, .014, "rusty", "plate", turn=90)
    # La punta: storta, e bruciata dove è caduto il fulmine.
    m.sheet("rod", capped(pipe(ROD_WAY, np.interp(np.linspace(0, 1, 12), (0, .2, .6, 1), (.040, .034, .028, .007)), 6)), ONE, True, paint="burnt")
    m.sheet("collar", pipe([(-.020, -.070, 0), (-.018, -.035, .001), (-.016, .0, .002)], [.048, .055, .046], 7), ONE, True, paint="rusty")
    # Il filo di rame che scendeva a terra: un giro e mezzo, poi strappato.
    a = np.radians(np.arange(0, 560, 40))
    coil = np.stack([.062 * np.sin(a) - .010, .070 - a * .009, .062 * np.cos(a)], 1)
    tail = [coil[-1] + (-.090, -.030, .030), coil[-1] + (-.180, -.120, .040), coil[-1] + (-.195, -.215, .020)]
    m.sheet("wire", pipe(np.concatenate([coil, tail]), .011, 3), ONE, True, paint="wirecopper")


def paint_glaze(t):
    p = t["p"]
    v = .10 + t["lit"] * .82 + (noise(p * 10, 751) - .5) * .22
    a = np.arctan2(p[:, 0], p[:, 2])
    v = v + .32 * (np.abs(np.angle(np.exp(1j * (a + .65)))) < .16) * (t["lit"] > .42)
    out = shade(t, GLAZE, v)
    # Fuliggine che cola e la ceramica cruda dove è rotta.
    soot = noise(np.stack([np.sin(a) * 2.4, np.cos(a) * 2.4, p[:, 1] * 3], 1), 752) + smooth(-.15, -.05, p[:, 1]) * .26
    out = np.where((soot > .78 + .10 * noise(p * 44, 753))[:, None], shade(t, METEOR, .20 + t["lit"] * .5), out)
    crack = np.abs(noise(p * 9, 754) - .5) < .013
    out = line(GLAZE[0], out, crack, .8)
    raw = (np.hypot(p[:, 0], p[:, 2]) < .152) & (p[:, 1] < -.215) & (p[:, 1] > -.262) & (np.abs(np.angle(np.exp(1j * (a - 1.43)))) < .34)
    return np.where(raw[:, None], shade(t, BONE, .45 + t["lit"] * .4), out)


def paint_burnt(t):
    p = t["p"]
    up = smooth(.10, .52, p[:, 1])
    out = iron(t, .16, 755, .62 + .3 * up)
    out = np.where((noise(p * 16, 756) < up * .95)[:, None], shade(t, METEOR, .10 + t["lit"] * .62), out)
    # Il fulmine c'è ancora dentro: vene che si accendono verso la punta.
    vein = np.abs(noise(p * (16, 7, 16), 757) - .5) < .10 * smooth(.16, .50, p[:, 1])
    hot = p[:, 1] > .515
    glow = np.array(SPARK, float)[((noise(p * 24, 758) > .5) | hot).astype(int)]
    return np.where((vein | hot)[:, None], glow, out)


def paint_wirecopper(t):
    return shade(t, hexes("241007 5e2d14 9c5a30 c98a58"), .18 + t["lit"] * .75 + (noise(t["p"] * 30, 759) - .5) * .4)


# --- Corno d'ambra ---------------------------------------------------------------------------
HORN = hexes("070606 171310 2e2620 4d4136 7d6d5b")
AMBER = [(206, 112, 22), (255, 172, 58), (255, 224, 142)]
HORN_WAY = curve([(-.330, .430, .02), (-.375, .230, .03), (-.330, .010, .02), (-.195, -.170, .0), (.010, -.235, -.02), (.190, -.165, -.02), (.300, -.030, .0)], 16)


def horn(m):
    k = np.linspace(0, 1, 16)
    size = .024 + .118 * k ** 1.35
    # Il corno: anelli di crescita appena accennati.
    m.sheet("horn", pipe(HORN_WAY, size * (1 + .035 * np.sin(k * 60)), 9), ONE, True, paint="horn")
    mouth = pipe(HORN_WAY[::-1][:4], size[::-1][:4] * (.99, .84, .72, .60), 9)
    mouth = np.concatenate([mouth, np.repeat(mouth[-1:].mean(axis=1, keepdims=True), 9, 1)])
    m.sheet("throat", mouth, ONE, True, paint="throat", settled=True)
    m.sheet("tip", capped(pipe([HORN_WAY[0] - (.004, .020, 0), HORN_WAY[0] + (.012, .040, 0), HORN_WAY[0] + (.022, .066, 0)], [.036, .034, .026], 6)), ONE, True, paint="bone")
    # La ghiera di ferro alla bocca, e l'anello d'ambra a facce.
    m.sheet("rim", pipe(HORN_WAY[-3:], size[-3:] * (1.03, 1.10, 1.12), 9), ONE, True, paint="rusty")
    a = 10
    m.sheet("amber", pipe([HORN_WAY[a - 1], HORN_WAY[a] * .7 + HORN_WAY[a - 1] * .3, HORN_WAY[a] * .4 + HORN_WAY[a + 1] * .6, HORN_WAY[a + 1]], size[a] * np.array((1.02, 1.42, 1.44, 1.16)), 7), ONE, True, paint="amber", hard=True)
    # La tracolla di cuoio, dalla punta alla bocca.
    ends = []
    for at, r in ((1, 1.25), (13, 1.16)):
        around = pipe(HORN_WAY[at - 1:at + 2], size[at] * r, 7)[1]
        ends.append(around[around[:, 1].argmax()] if at > 1 else around[around[:, 0].argmax()])
        m.sheet("strap", pipe(np.concatenate([around, around[:1]]), .013, 4), ONE, True, paint="leather")
    m.sheet("strap", pipe(curve([ends[0], (-.130, .420, .05), (.090, .330, .03), (.190, .140, .01), ends[1]], 10), .015, 4), ONE, True, paint="leather")


def paint_horn(t):
    p = t["p"]
    d = t["v"] * t["h"]
    streak = noise(np.stack([np.sin(t["u"] * 2 * np.pi) * 5, np.cos(t["u"] * 2 * np.pi) * 5, d * 2.2], 1), 761)
    v = .08 + t["lit"] * .70 + (streak - .5) * .62 + .16 * smooth(.35, .0, d)
    out = shade(t, HORN, v)
    rings = np.abs(np.mod(d * 15 + noise(p * 6, 762) * .7, 1) - .5) < .07
    return line(HORN[0], out, rings & (d < .72), .6)


def paint_throat(t):
    return shade(t, HORN, .42 - t["v"] * .5 + t["lit"] * .3)


def paint_amber(t):
    p = t["p"]
    # Resina con la luce dentro: chiara in mezzo, bruna sugli spigoli, con qualche bolla.
    k = noise(p * 14, 765) * .8 + .24 * t["n"][:, 1] + .12 * (np.abs(t["v"] - .45) < .22)
    k = np.where(noise(p * 34, 766) > .74, k - .3, k)
    return np.array(AMBER, float)[np.digitize(k, (.32, .58))]


PAINTERS = {"crimson": paint_crimson, "glaze": paint_glaze, "burnt": paint_burnt, "wirecopper": paint_wirecopper, "horn": paint_horn, "throat": paint_throat, "amber": paint_amber}

# Nome del file: ricetta, da che parte si fotografa (giro, inclinazione), colori che brillano.
RELICS = {"banner": (banner, 10, 6, []), "rod": (rod, 14, 8, SPARK), "horn": (horn, 6, 8, AMBER)}
