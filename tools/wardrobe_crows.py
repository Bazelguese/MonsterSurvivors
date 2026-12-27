"""Il tema dei corvi, coi set di P1: la Gazza e il Corvo d'ossa (il Corvo è in wardrobe_beasts.py).
Sono cose indossate: sotto si vedono il viso, i capelli, le mani e la camicia di sempre."""
from wardrobe_beasts import ASH, CROW
from wardrobe_core import *

WHITE = hexes("15181a 34393b 5d6464 8a908c b9bab0")
TIN = hexes("0c0d0e 212426 43494b 747b7a a9aca4")
MAGPIE = hexes("050607 090b0d 0f1317 161e24 22313a 45606c")
LINEN = hexes("0d0c0a 24211c 443f36 6b6455 90877a")
OLDBONE = hexes("0f0e0b 2b2822 554f43 877f6c b5ac95 d6cfba")


def feathers(m, form, rows, spans, seed):
    """Giri di penne attorno alle spalle, solo dove dicono gli archi: davanti resta aperto.
    rows = (quota, quante per arco, lunghezza, larghezza, quanto si staccano, disegno)."""
    rng = np.random.default_rng(seed)
    for row, (y, n, length, wide, lift, paint) in enumerate(rows):
        for a, b in spans:
            for k in range(n):
                deg = a + (k + (.25 if row % 2 else .65)) * (b - a) / n
                p, away = form.at(y, deg, .006)
                below, _ = form.at(y - .07, deg, .008)
                w = form.weights(p)
                plate(m, "feather", p, below - p, away, length * rng.uniform(.88, 1.14), wide, lambda s, w=w: w, paint, lift=lift, twist=rng.uniform(-9, 9), density=1.1)


# --- La Gazza ------------------------------------------------------------------------------------
def head_magpie(m):
    """La maschera della gazza, bianca e nera, tirata su sulla fronte: sotto c'è il viso di sempre."""
    own_head(m)
    middle = np.array((0, 1.640, -.006))
    up = axis_rot((1, 0, 0), -54)
    at = lambda p: up @ np.asarray(p, float) + middle

    def shell_at(high, side, fat=0.0):
        a, b = np.radians(side), np.radians(high)
        return at(((.124 + fat) * np.sin(a) * np.cos(b), (.142 + fat) * np.sin(b), (.156 + fat) * np.cos(a) * np.cos(b)))

    sides = np.linspace(-84, 84, 11)
    lows = -30 + 10 * np.abs(sides / 84) ** 2
    grid = lambda fat: [[shell_at(low + (36 - low) * k / 4, s, fat) for s, low in zip(sides, lows)] for k in range(4, -1, -1)]
    slab(m, "mask", grid(.010), grid(0), lambda r, c: HEAD, "magpiemask", "dark", "whitebone", density=2.0)
    beak = [(0, -.010, .140), (0, -.026, .192), (0, -.052, .246), (0, -.090, .290), (0, -.130, .312)]
    snake(m, "beak", [at(p) for p in beak], [(.046, .050), (.036, .040), (.026, .030), (.015, .017), (.003, .003)], 6, lambda k: HEAD, "magpiebeak", front=up @ (0, 1, 0), density=1.6)
    for s in (1, -1):
        puck(m, "hole", shell_at(6, 31 * s, .004), up @ (.62 * s, .05, 1), .030, .014, HEAD, "maskhole", 7, .74, sunk=.6, density=2.0)
    # Il laccio, dietro la testa.
    path = [shell_at(4, 82, .002)] + [np.array((.116 * np.sin(q), 1.688, -.012 + .134 * np.cos(q))) for q in np.radians((112, 145, 180, 215, 248))] + [shell_at(4, -82, .002)]
    snake(m, "lace", path, [(.012, .004)] * 7, 4, lambda k: HEAD, "strap", front=(0, 1, 0))
    # Tre penne lunghe della coda, da una parte sola.
    for k, (turned, lean, length) in enumerate(((222, 14, .36), (236, 26, .32), (250, 40, .25))):
        r = np.radians(turned)
        way = np.array((np.sin(r) * np.cos(np.radians(lean)), np.sin(np.radians(lean)), np.cos(r) * np.cos(np.radians(lean))))
        plate(m, "quill", (.116 * np.sin(r), 1.712, -.012 + .130 * np.cos(r)), way, np.cross(way, np.cross((0, 1, 0), way)), length, .034, lambda s: HEAD, ("magpieplume", "whiteplume", "magpieplume")[k], lift=-.03, both=True)


def key(m, at, way, long, weights, name="key"):
    """Una chiave appesa: l'anello, il gambo e due denti."""
    at, way = np.asarray(at, float), np.asarray(way, float) / np.linalg.norm(way)
    side = np.cross(way, (0, 0, 1))
    side /= np.linalg.norm(side)
    loop(m, name, at + way * .014, way * .015, side * .013, .0042, lambda p: weights, "tin", 7, 3, 1.5)
    snake(m, name, [at + way * d for d in (.026, long * .6, long)], [.0045, .0045, .004], 4, lambda k: weights, "tin", front=(0, 0, 1), density=1.5)
    for d in (.80, .98):
        snake(m, name, [at + way * long * d, at + way * long * d + side * .017], [(.004, .004), (.004, .004)], 4, lambda k: weights, "tin", front=(0, 0, 1), density=1.5)


def hands_magpie(m):
    """Mezzi guanti neri con le dita fuori, piene di anelli non suoi; un mazzo di chiavi al polso sinistro."""
    def rings(k, path, f, w):
        if k in ((2,) if side == "L" else (0, 3)):
            loop(m, "ring", f(path[1] - ARM * .008 * k), f(INWARD * .0145), (0, 0, .0145), .0050, lambda p: w, "tin", 6, 3)

    for side in "LR":
        f, fore = tm.sided(side), {"fore" + side: 1}
        elbow = lambda d, side=side, fore=fore: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        long = side == "L"
        tm.cuffed(m, "bracer", side, ([(.306, .071, .075), (.314, .080, .084)] if long else [(.386, .064, .068), (.394, .074, .078)]) + [(.420, .070, .074), (.505, .052, .056), (.540, .036, .050)], elbow, "magpieglove", 1.3)
        bare_hand(m, side, palm="magpieglove", jewel=rings)
        for k, d in enumerate((.438, .464) if not long else (.470,)):
            loop(m, "bangle", f(tm.along(d)), f(INWARD * (.070 - .004 * k)), (0, 0, .074 - .004 * k), .0065, lambda p: fore, "tin" if k != 1 else "whitebone", 9, 3)
        if long:
            hold = {"hand" + side: .5, "fore" + side: .5}
            for k, (z, turn, size) in enumerate(((.032, .22, .092), (.054, -.12, .104))):
                key(m, f(tm.along(.480) - INWARD * .050 + (0, 0, z)), f(np.array((0, -1, 0)) - INWARD * .25 + (0, 0, -turn)), size, hold)


BACKS = Shoulders([(1.440, .104, .098, -.006), (1.400, .192, .124, -.006), (1.330, .262, .152, -.010), (1.240, .288, .176, -.014), (1.130, .296, .190, -.018)], .62)


def dress_magpie(m):
    """Il cappotto nero di sempre con le penne bianche sulle spalle, una coda lunga da gazza, e addosso
    quello che ha rubato."""
    underneath(m, CLOSED_THIGH)
    tm.coat(m)
    feathers(m, BACKS, ((1.425, 5, .12, .040, .026, "magpieplumage"), (1.372, 6, .15, .042, .030, "whiteplumage"), (1.300, 6, .16, .044, .032, "whiteplumage"), (1.225, 6, .22, .046, .030, "magpieplumage")), ((44, 116), (214, 316)), 41)
    # La coda: penne lunghissime e strette, a gradini, dalla vita fin quasi a terra.
    for x, y, long, lean, paint in ((-.075, .930, .50, -.10, "whiteplumage"), (.075, .930, .50, .10, "whiteplumage"), (-.045, .940, .62, -.05, "magpieplumage"), (.045, .940, .62, .05, "magpieplumage"), (0, .955, .72, .0, "magpieplumage")):
        side = "L" if x >= 0 else "R"
        root = skirt_at(y, 180, side, .012) + (x, 0, .003 * (abs(x) > .06) + .004)
        plate(m, "feather", root, (lean, -1, -.20), (0, .2, -1), long, .050, lambda s, y=y, long=long, side=side: hung(max(y - long * s, .22), 178, side), paint, lift=.030, density=1.2, both=True)
    # La refurtiva: uno spago dalla spalla sinistra al fianco destro.
    path = np.array([(.150, 1.350, .118), (.092, 1.275, .152), (.030, 1.205, .160), (-.035, 1.135, .158), (-.100, 1.065, .146), (-.150, 1.000, .112)])
    w = lambda y: blend(BODY, y)
    snake(m, "string", path, [(.007, .005)] * 6, 4, lambda k: w(path[k][1]), "strap", front=(0, 0, 1))
    at = lambda t: np.array([np.interp(t, np.linspace(0, 1, 6), path[:, k]) for k in range(3)]) + (0, 0, .008)
    key(m, at(.14), (.05, -1, .06), .096, w(1.25))
    key(m, at(.80), (-.08, -1, .06), .084, w(1.05))
    p = at(.36)   # un orologio
    puck(m, "watch", p + (0, -.046, .006), (0, .05, 1), .030, .012, w(p[1]), "watch", 9, .80, sunk=.3, density=2.2)
    snake(m, "string", [p, p + (0, -.020, .006)], [.0035, .0035], 4, lambda k: w(p[1]), "tin")
    p = at(.58)   # un cucchiaio
    snake(m, "spoon", [p, p + (.002, -.050, .006), p + (.003, -.080, .008), p + (.004, -.100, .010), p + (.005, -.124, .008)], [(.004, .003), (.004, .003), (.013, .004), (.015, .005), (.004, .002)], 5, lambda k: w(p[1]), "tin", front=(0, 0, 1), density=1.6)


# --- Il Corvo d'ossa -----------------------------------------------------------------------------
def head_bones(m):
    """Il cranio di un corvo troppo grande, portato come un elmo: il becco fa da visiera."""
    own_head(m)
    slope = axis_rot((1, 0, 0), -7)
    start = np.array((0, 1.738, -.020))
    at = lambda s, x=0.0, up=0.0: start + slope @ np.array((x, up, s))
    shape = [(-.150, .030, .026, 0), (-.128, .086, .060, 0), (-.070, .124, .086, 0), (.005, .138, .094, .002), (.075, .128, .086, .004), (.122, .096, .066, .002), (.160, .060, .048, 0), (.235, .045, .040, -.004), (.325, .033, .031, -.016), (.405, .020, .020, -.038), (.462, .004, .005, -.066)]
    n = 10
    rows = []
    for s, wide, high, up in shape:
        a = np.arange(n) * 2 * np.pi / n + np.pi / n
        under = .42 if s < .13 else .75
        rows.append([at(s, wide * np.sign(q) * abs(q) ** .85, up + high * (1.0 if v > 0 else under) * v) for q, v in zip(np.sin(a), np.cos(a))])
    rows = [np.repeat([at(-.155)], n, 0)] + rows
    m.sheet("birdskull", rows, lambda r, c: HEAD, True, density=1.8, paint="birdskull")
    for s in (1, -1):
        puck(m, "socket", at(.082, .112 * s, .022), slope @ np.array((s, .34, .30)), .044, .014, HEAD, "deadsocket", 8, .84, sunk=.3, density=2.2)
        # I lacci che lo tengono fermo sotto la mandibola.
        snake(m, "lace", [at(.030, .128 * s, -.030), (.114 * s, 1.655, .020), (.098 * s, 1.590, .048), (.080 * s, 1.530, .066)], [(.009, .004)] * 4, 4, lambda k: HEAD, "strap", front=(0, 0, 1))
    # Le penne rimaste attaccate alla nuca.
    for turned, lean, length in ((150, -28, .20), (172, -10, .26), (194, 8, .30), (214, 22, .27), (234, 4, .20)):
        r = np.radians(turned)
        way = np.array((np.sin(r) * np.cos(np.radians(lean)), np.sin(np.radians(lean)), np.cos(r) * np.cos(np.radians(lean))))
        plate(m, "quill", at(-.020 + .105 * np.cos(r), .105 * np.sin(r), .026), way, np.cross(way, np.cross((0, 1, 0), way)), length, .034, lambda s: HEAD, "plume", lift=-.05, both=True)


def hands_bones(m):
    """Fasce di lino sugli avambracci e, legati sul dorso delle mani nude, gli artigli."""
    for side in "LR":
        f, fore, w = tm.sided(side), {"fore" + side: 1}, {"hand" + side: 1}
        elbow = lambda d, side=side, fore=fore: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        tm.cuffed(m, "wrapped", side, [(.316 if side == "L" else .372, .070, .074), (.330 if side == "L" else .384, .074, .078), (.420, .069, .073), (.500, .050, .054), (.545, .034, .050)], elbow, "linenwrap", 1.3)
        bare_hand(m, side)
        # La striscia di cuoio attorno al palmo.
        m.sheet("band", [[f(p) for p in r] for r in tube(ARM, [(tm.along(UPPER + FORE + d), .034, .058) for d in (.036, .074)], 8, 22)], lambda r, c: w, True, side == "R", density=1.4, paint="strap")
        for k, z in enumerate((-.034, 0, .034)):
            root = tm.along(UPPER + FORE + .030) - INWARD * .038 + (0, 0, z)
            long = (.185, .220, .195)[k] * (1 if side == "L" else .86)
            path = [root, root + ARM * long * .36 - INWARD * .016, root + ARM * long * .72 - INWARD * .006, root + ARM * long + INWARD * .034]
            snake(m, "talon", [f(p + (0, 0, z * .30 * t)) for t, p in enumerate(path)], [.012, .0125, .009, .0015], 5, lambda q: w, "bonetalon", density=1.4)
        # Un osso lungo l'avambraccio, da stecca.
        if side == "L":
            path = [tm.along(d) - INWARD * o for d, o in ((.330, .088), (.350, .088), (.440, .078), (.500, .068), (.516, .066))]
            snake(m, "splint", [f(p) for p in path], [.016, .011, .009, .011, .015], 5, lambda q: fore, "oldbone", density=1.3)


LEFTY = Shoulders([(1.440, .104, .098, -.006), (1.400, .194, .126, -.006), (1.330, .264, .154, -.010), (1.240, .288, .176, -.014)], .66)


def dress_bones(m):
    """Un gilè lungo sulla camicia di lino, una gabbia di costole legata al petto e, sulla spalla destra,
    un'ala chiusa di sole ossa e penne."""
    tm.legs(m)
    tm.trunk(m)
    for side in "LR":
        tm.sleeve(m, side, tm.SLEEVE + [(.38, .062, .066), (.440, .064, .068)], "linensleeve")
    tm.coat(m)
    # Le costole: sei per parte, e lo sterno.
    for k, (y, rx, rz, drop, to) in enumerate(((1.335, .206, .134, .030, 92), (1.275, .212, .148, .034, 96), (1.215, .208, .152, .036, 98), (1.158, .196, .148, .036, 94), (1.105, .182, .142, .034, 78))):
        for s in (1, -1):
            q = np.radians(np.linspace(7, to, 6))
            path = [np.array((s * rx * np.sin(t) ** .9, y + drop * np.sin(t * 1.4) - .018 * (t < .2), -.002 + rz * np.cos(t) + .010)) for t in q]
            snake(m, "rib", path, [(.013, .009), (.012, .008), (.011, .008), (.010, .007), (.009, .006), (.003, .003)], 5, lambda j, p=path: blend(BODY, p[j][1]), "oldbone", front=(0, 1, 0), density=1.2)
    snake(m, "sternum", [(0, 1.335, .146), (0, 1.300, .160), (0, 1.215, .166), (0, 1.130, .160), (0, 1.075, .150)], [(.012, .008), (.018, .010), (.013, .010), (.015, .010), (.004, .005)], 6, lambda k: blend(BODY, (1.335, 1.30, 1.215, 1.13, 1.075)[k]), "oldbone", front=(0, 0, 1), density=1.4)
    # L'ala: spalla, polso in alto, mano che ricade. È appesa alla schiena e non segue il braccio.
    hold = {"chest": .8, "spine": .2}
    bones_ = [(-.085, 1.350, -.150), (-.190, 1.440, -.185), (-.300, 1.580, -.200), (-.352, 1.640, -.200)]
    snake(m, "wingbone", bones_, [.022, .016, .015, .024], 6, lambda k: hold, "oldbone")
    hand = [(-.352, 1.640, -.200), (-.392, 1.580, -.215), (-.420, 1.450, -.235), (-.425, 1.320, -.250)]
    snake(m, "wingbone", hand, [.022, .015, .012, .005], 6, lambda k: hold, "oldbone")
    # Le penne: le più lunghe dal polso, poi sempre più corte verso la schiena; un secondo giro corto le copre.
    spine_ = np.array(hand[::-1] + bones_[-2::-1])
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(spine_, axis=0), axis=1))])
    spot = lambda t: np.array([np.interp(t * far[-1], far, spine_[:, k]) for k in range(3)])
    rng = np.random.default_rng(43)
    for count, low, high, wide, back, paint in ((13, .46, .86, .044, .012, "feather"), (10, .20, .30, .042, .026, "plume")):
        for k in range(count):
            t = (k + .5) / count
            size = (low + (high - low) * np.exp(-((t - .30) / .26) ** 2)) * rng.uniform(.93, 1.07) * (1 if t > .1 else .72)
            root = spot(t) + (0, 0, -back)
            # Verso la schiena si stringono: lì cade la sciarpa.
            plate(m, "wing", root, (.24 * (1 - t) - .10 * t, -1, .02), (-.25, .1, -1), size, wide, lambda s: hold, paint, lift=.022, twist=rng.uniform(-8, 8), both=True, density=1.1)
    feathers(m, LEFTY, ((1.415, 5, .12, .040, .028, "plume"), (1.345, 6, .16, .042, .032, "feather"), (1.275, 6, .20, .044, .034, "feather")), ((48, 142),), 47)


# --- Il tessuto: Gazza ---------------------------------------------------------------------------
def paint_magpiemask(t):
    """Nera davanti e in cima, bianca sulle guance: la gazza si riconosce da lì. Il bianco è scrostato."""
    p = t["p"]
    side = np.abs(p[:, 0])
    black = shade(t, CROW, .12 + t["lit"] * .60 + (noise(p * 30, 1101) - .5) * .22)
    white = shade(t, WHITE, .24 + t["lit"] * .62 + (noise(p * 24, 1102) - .5) * .34)
    k = side + .014 * np.sin(t["v"] * 9) + .020 * (noise(p * 38, 1103) - .5)
    out = np.where((k > .056)[:, None], white, black)
    out = line(MAGPIE[0], out, np.abs(k - .056) < .0035, .7)
    # Le crepe della cartapesta.
    crack = np.abs(noise(p * 13, 1104) - .5) < .012
    return line(MAGPIE[1], out, crack & (noise(p * 9, 1105) > .42), .75)


def paint_magpiebeak(t):
    p, v = t["p"], t["v"]
    out = shade(t, CROW, .10 + t["lit"] * .70 + .22 * (np.abs(p[:, 0]) < .008) * (t["n"][:, 1] > 0))
    return line(MAGPIE[0], out, (np.abs(t["n"][:, 1] + .30) < .13) & (v > .10), .85)


def paint_plumage(scale, tip):
    """Una penna: la costa più chiara, le barbe, e la punta di un altro tono."""
    def go(t):
        u, v = t["u"], t["v"]
        side = np.abs(u - .5) * 2
        barbs = np.abs(np.mod(v * t["h"] / .034 + side * .8, 1) - .5) * 2
        out = shade(t, scale, .16 + t["lit"] * .54 + .15 * (barbs - .5) + .22 * (one(t, 1111) - .5) + .16 * smooth(.45, 1, v) * side)
        out = np.where((side < .14)[:, None], shade(t, scale, .06 + t["lit"] * .4), out)
        return np.where((v > .86)[:, None], shade(t, tip, .30 + t["lit"] * .45), out)
    return go


def paint_tin(t):
    p = t["p"]
    out = shade(t, TIN, .16 + t["lit"] * .80 + (noise(p * 60, 1121) - .5) * .28)
    return np.where((noise(p * 44, 1122) > .68)[:, None], shade(t, TIN, .06 + t["lit"] * .3), out)


def paint_watch(t):
    p, v = t["p"], t["v"]
    q = p - p.mean(axis=0)
    out = shade(t, TIN, .24 + t["lit"] * .70)
    glass = v > .60
    out = np.where(glass[:, None], shade(t, WHITE, .50 + t["lit"] * .4), out)
    r = np.hypot(q[:, 0], q[:, 1])
    hands = (np.abs(q[:, 0]) < .0022) & (q[:, 1] > 0) & (r < .017) | (np.abs(q[:, 1] + q[:, 0] * .5) < .0022) & (q[:, 0] > 0) & (r < .013)
    return line(TIN[0], out, glass & (hands | (np.abs(r - .0205) < .0016)))


def paint_maskhole(t):
    out = shade(t, WHITE, .20 + t["lit"] * .5)
    return np.where((t["v"] > .48)[:, None], np.tile(MAGPIE[0], (len(t["v"]), 1)), out)


# Il Corvo d'ossa.
def paint_oldbone(t):
    p = t["p"]
    out = shade(t, OLDBONE, .22 + t["lit"] * .74 + (noise(p * 36, 1131) - .5) * .36)
    return line(OLDBONE[1], out, noise(p * (70, 18, 70), 1132) > .73, .5)


def paint_birdskull(t):
    p = t["p"]
    q = (p - (0, 1.738, -.020)) @ axis_rot((1, 0, 0), -7)
    x, up, s = np.abs(q[:, 0]), q[:, 1], q[:, 2]
    out = shade(t, OLDBONE, .26 + t["lit"] * .76 + (noise(p * 36, 1141) - .5) * .30 - .45 * (up < -.01))
    # La giuntura del becco, le narici, la bocca, le cuciture, una crepa.
    out = line(OLDBONE[1], out, np.abs(s - .150 + .06 * (up - .02)) < .0045, .8)
    out = line(OLDBONE[0], out, (np.abs(s - .205) < .024) & (np.abs(up - .014) < .0085) & (x > .012), .95)
    out = line(OLDBONE[0], out, (np.abs(up + .008 + .10 * np.maximum(s - .20, 0)) < .0038) & (s > .13), .85)
    out = line(OLDBONE[1], out, (x < .0040 + .0025 * np.sin(s * 200)) & (up > 0) & (s < .12), .7)
    crack = np.abs(q[:, 0] - .040 - .018 * np.sin(s * 55) - s * .25) < .0034
    out = line(OLDBONE[0], out, crack & (up > 0) & (s > -.09) & (s < .10), .85)
    # La punta è scura, come tinta.
    return np.where((s > .335 + .03 * noise(p * 60, 1142))[:, None], shade(t, CROW, .20 + t["lit"] * .7), out)


def paint_deadsocket(t):
    out = shade(t, OLDBONE, .30 + t["lit"] * .60)
    return np.where((t["v"] > .42)[:, None], np.tile(OLDBONE[0] * .5, (len(t["v"]), 1)), out)


def paint_bonetalon(t):
    out = shade(t, OLDBONE, .20 + t["lit"] * .70 + (noise(t["p"] * 50, 1151) - .5) * .2)
    return np.where((t["v"] > .58)[:, None], shade(t, CROW, .20 + t["lit"] * .75), out)


def paint_linenwrap(t):
    """Fasce girate storte, una sull'altra."""
    turn = np.mod(t["v"] * t["h"] / .030 + t["u"] * 1.0 + .12 * np.sin(t["u"] * 12.6), 1)
    out = shade(t, LINEN, .16 + t["lit"] * .62 + .26 * turn + (noise(t["p"] * 40, 1161) - .5) * .30)
    return line(LINEN[0], out, turn < .13, .75)


def paint_linensleeve(t):
    p = t["p"]
    v = .14 + t["lit"] * .60 + folds(p, np.array((9, 5, 9)), 1171) * .62 - wear(t) * .30
    return shade(t, LINEN, v)


DYES = dict(
    magpie=dict(COAT=MAGPIE, LINING=hexes("101416 23292b 3f4748 626a68"), PANTS=CROW, SHIRT=WHITE[:4], LEATHER=hexes("060505 0e0c0b 1b1815 2c2722 443c33"), MUD=hexes("070707 0f0f0e 191816 26241f 38342c")),
    bones=dict(COAT=np.vstack([CROW, CROW[-1:]]), LINING=CROW[:4], PANTS=CROW, SHIRT=LINEN[:4], LEATHER=hexes("090706 17120f 2a221c 43372d 63533f"), MUD=hexes("070707 0f0f0e 191816 26241f 38342c")))

tm.PAINTERS.update(magpiemask=paint_magpiemask, magpiebeak=paint_magpiebeak, whitebone=lambda t: shade(t, WHITE, .30 + t["lit"] * .6), maskhole=paint_maskhole, magpieplume=paint_plumage(MAGPIE, ASH), whiteplume=paint_plumage(WHITE, MAGPIE),
                   magpieplumage=paint_plumage(MAGPIE, ASH), whiteplumage=paint_plumage(WHITE, MAGPIE), tin=paint_tin, watch=paint_watch, magpieglove=lambda t: shade(t, CROW, leather(t, 1125, .24)),
                   birdskull=paint_birdskull, oldbone=paint_oldbone, deadsocket=paint_deadsocket, bonetalon=paint_bonetalon, linenwrap=paint_linenwrap, linensleeve=paint_linensleeve)

SETS = dict(magpie=("Gazza", head_magpie, hands_magpie, dress_magpie), bones=("Corvo d'ossa", head_bones, hands_bones, dress_bones))
# La coda della Gazza chiude lo spacco.
CLOSED_BACK = ("magpie",)
# Dove il viso si vede.
OPEN_FACE = ("magpie", "bones")
