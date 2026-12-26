"""I cimeli della famiglia Reazioni: Mortaio d'ossidiana, Vetro di fulmine, Seme testardo."""
import numpy as np

from model_core import hexes, noise, rot, smooth
from relic_core import *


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


# --- Mortaio d'ossidiana ---------------------------------------------------------------------
OBSIDIAN = hexes("030506 0a1012 162023 2b3b3e 7f9a98")
BOTTLE = hexes("06231a 0f4a35 1f7a56 45b583")
PASTE = [(76, 206, 146), (168, 244, 200)]
MORTAR_TURN = rot(z=5, x=13)


def mortar(m):
    rng = np.random.default_rng(91)
    chips = rng.uniform(-.040, .020, 9)
    chips[2] = -.105
    nick = rng.uniform(-.016, .016, (12, 9))

    def broken(p, c, row=[0, 0]):
        p = np.array(p, float)
        flat = max(np.hypot(p[0], p[2]), 1e-6)
        k = int(abs(p[1]) * 23) % 12
        p[[0, 2]] *= 1 + nick[k, c] / max(flat, .1)
        p[1] += chips[c] * smooth(.02, .14, p[1])
        return p
    t = lambda rows: tilt(rows, MORTAR_TURN) - (0, .11, 0)
    outer = lathe([(.170, .315), (.060, .325), (-.070, .270), (-.165, .160), (-.215, .125), (-.265, .190), (-.310, .205), (-.312, 0)], 9, broken)
    inner = lathe([(.170, .315), (.172, .262), (.040, .240), (-.045, .165), (-.050, 0)], 9, broken)
    m.sheet("bowl", t(outer), ONE, True, paint="obsidian", hard=True)
    m.sheet("inside", t(inner), ONE, True, True, paint="inside", hard=True, settled=True)
    # Il pestello: un osso lungo, appoggiato al bordo.
    way = curve([(-.050, -.060, .020), (.065, .150, -.030), (.170, .345, -.075), (.225, .440, -.095)], 7)
    m.sheet("pestle", capped(pipe(way, [.060, .052, .040, .037, .040, .052, .044], 7)), ONE, True, paint="bone")
    for x, z in ((-.048, .014), (.050, -.016)):
        m.sheet("knuckle", lathe([(.050, 0), (.030, .038), (-.008, .048), (-.045, .030), (-.055, 0)], 6) + way[-1] + (x, .022, z), ONE, True, paint="bone")


def paint_obsidian(t):
    # Vetro nero: ogni scheggiatura ha il suo tono, con onde da conchiglia e lampi secchi.
    p, n = t["p"], t["n"]
    glint = noise(np.round(n * 9) * 1.7 + 3, 671)
    waves = np.mod(np.linalg.norm(p - (.35, .42, .30), axis=1) * 21 + noise(p * 6, 672) * 1.2, 1)
    v = .04 + t["lit"] * .52 + (glint - .5) * .70 + .18 * (waves < .20)
    v = np.where((glint > .54) & (t["lit"] > .40) & (noise(p * 7, 673) > .52), v + .42, v)
    out = shade(t, OBSIDIAN, v)
    # Dove è sottile, sul bordo, la luce ci passa: verde bottiglia.
    thin = smooth(-.13, .055, p[:, 1]) * (.55 + .75 * noise(p * 10, 674))
    return np.where((thin > .62)[:, None], shade(t, BOTTLE, .02 + t["lit"] * .60 + (glint - .5) * .55 + (thin - .62) * .8), out)


def paint_inside(t):
    p = t["p"]
    out = shade(t, BOTTLE, .08 + t["lit"] * .42 + (noise(p * 11, 675) - .5) * .5)
    low = p[:, 1] < -.105 + .050 * noise(p * 16, 676)
    return np.where(low[:, None], np.array(PASTE, float)[(noise(p * 26, 677) > .56).astype(int)], out)


# --- Vetro di fulmine ------------------------------------------------------------------------
CRUST = hexes("17120c 3b3023 6b5a42 9c8763 c7b48c")
BOLT = [(46, 158, 172), (118, 232, 236), (220, 255, 252)]


def glass(m):
    # La strada del fulmine nella sabbia: a scatti, grossa in alto e sempre più sottile.
    main = [(.130, .500, .0), (.030, .330, .020), (-.110, .150, .010), (-.030, .105, -.005), (.105, .090, .0), (.030, -.060, .020), (-.085, -.215, .010), (-.015, -.245, .0), (.075, -.265, .0), (.030, -.380, .010), (-.040, -.520, .0)]
    limb(m, main, [.098, .092, .084, .082, .080, .074, .066, .062, .058, .042, .008], 7, 95)
    limb(m, [(-.085, .160, .0), (-.205, .085, .040), (-.200, .000, .055), (-.300, -.080, .070)], [.044, .036, .028, .006], 5, 96)
    limb(m, [(.085, .085, .0), (.205, .020, -.045), (.205, -.075, -.060), (.300, -.165, -.075)], [.044, .036, .028, .006], 5, 97)
    limb(m, [(-.070, -.205, .0), (-.155, -.285, -.035), (-.150, -.360, -.050)], [.032, .024, .005], 5, 98)
    limb(m, [(.205, -.055, -.058), (.165, -.140, -.095), (.185, -.200, -.105)], [.022, .017, .005], 4, 99)


def limb(m, way, radii, n, seed):
    rows = pipe(way, radii, n)
    middle = rows.mean(axis=1, keepdims=True)
    rough = np.random.default_rng(seed).uniform(.76, 1.24, rows.shape[:2])[..., None]
    m.sheet("limb", capped(middle + (rows - middle) * rough), ONE, True, paint="limb", hard=True)


def paint_limb(t):
    p = t["p"]
    grain = noise(p * 48, 681)
    out = shade(t, CRUST, .10 + t["lit"] * .70 + (grain - .5) * .55 + (noise(p * 12, 682) - .5) * .4)
    # Dove la crosta è saltata si vede il vetro fuso (la punta rotta in alto è tutta vetro):
    # segue due spaccature che corrono lungo tutto il ramo, una per lato, larghe dove capita.
    way = .42 + .12 * t["v"] + .22 * (noise(np.stack([t["v"] * t["h"] * 7, t["v"] * 0, t["v"] * 0], 1), 683) - .5)
    k = np.abs(np.angle(np.exp(4j * np.pi * (t["u"] - way)))) / (4 * np.pi) - .030 * noise(p * 9, 685)
    open_ = k < .052
    top = t["v"] * t["h"] < .086
    top &= t["w"] > .5
    out = np.where((k < .082)[:, None], shade(t, CRUST, .02 + t["lit"] * .18), out)
    hot = noise(p * 15, 684)
    glow = np.array(BOLT, float)[np.digitize(hot + .22 * (k < .018), (.42, .66))]
    return np.where((open_ | (top & (hot > .30)))[:, None], glow, out)


PAINTERS = {"shell": paint_shell, "cut": paint_cut, "wire": paint_wire, "stem": paint_stem, "leaf": paint_leaf, "bud": paint_bud, "root": paint_root,
            "obsidian": paint_obsidian, "inside": paint_inside, "limb": paint_limb}

# Nome del file: ricetta, da che parte si fotografa (giro, inclinazione), colori che brillano.
RELICS = {"mortar": (mortar, 12, 24, PASTE), "glass": (glass, 6, 6, BOLT), "seed": (seed, 14, 8, [])}
