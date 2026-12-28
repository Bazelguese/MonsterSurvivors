"""Corvo, Palombaro e Cervo a pezzi: i primi tre set di sempre, rifatti per stare sopra il corpo base.

Di ogni set resta quello che lo faceva riconoscere (cappello, penne e maschera da peste; elmo e collare d'ottone;
corna, pelliccia e radici). Sparisce il cappotto intero che stava sotto tutti: il viso, le braccia e le gambe del
domatore si vedono. Ogni pezzo è una cosa che qualcuno indosserebbe.
"""
from gear_core import *
from wardrobe_core import HEAD, Shoulders, hung, mixed, one, plate, puck, skirt_at, slab, snake

CROW = hexes("070708 101113 1a1c1f 2a2d30 45494b")
FEATHER = hexes("050607 0c0e11 151a1e 242c32 43525c")
ASH = hexes("11161a 253038 3d505c 607a88 8ba3ae")
OTTONE = hexes("0d0a07 241b0f 41331b 66522c 947b48")
VERDE = hexes("0a1210 172822 28433b 40604f 66836f")
OILSKIN = hexes("080b0a 111917 1c2825 2d3a34 48554b")
RUBBER = hexes("070808 141616 232626 383c3a 575b56")
LEAD = hexes("0c0e10 1e2326 353d41 545e62 7d888b")
BONE = hexes("18130c 3d3425 675a43 928365 b6a786")
MOSS = hexes("090b06 171d0e 283118 3f4a25 5c663a")
FUR = hexes("0b0806 1d1610 33271c 503f2d 75604a")
HIDE = hexes("0b0805 1c140d 302317 493624 68523b")
LEAF = hexes("100906 27170c 432815 623d20 84582f")
ROOT = hexes("0f0b07 2a1f14 493724 6d553a 917a58")


def front_back(points, side):
    return np.asarray(points, float) * ((1 if side == "L" else -1), 1, 1)


# --- Il Corvo --------------------------------------------------------------------------------------
def raven_head(m):
    """Il cappello a tesa larga con le penne nel nastro, e la mezza maschera da medico della peste: gli occhi si vedono."""
    n = 14
    a = np.arange(n) * 2 * np.pi / n + np.pi
    tilt = axis_rot((1, 0, 0), -3) @ axis_rot((0, 0, 1), -5)
    middle = tm.grown(np.array([(0, 1.706, -.020)]))[0]

    def turn(r, y, dent=0.0):
        return np.stack([r * np.sin(a), y + dent * np.cos(a * 2 + .6), r * 1.10 * np.cos(a)], 1) @ tilt.T + middle

    m.sheet("crown", [turn(.004, .098), turn(.092, .106), turn(.110, .092), turn(.118, 0)], lambda r, c: HEAD, True, paint="crowfelt", density=1.3)
    m.sheet("brim", [turn(.116, .006), turn(.180, .002, .006), turn(.252, -.006, .014)], lambda r, c: HEAD, True, paint="crowfelt", density=1.3)
    m.sheet("under", [turn(.252, -.006, .014), turn(.250, -.018, .014), turn(.178, -.012, .006), turn(.100, -.010)], lambda r, c: HEAD, True, density=.8, paint="dark", settled=True)
    m.sheet("band", [turn(.1185, .036), turn(.1245, .034), turn(.1255, .006), turn(.1195, .004)], lambda r, c: HEAD, True, paint="ash", density=1.4)
    for turned, up, length in ((140, 30, .30), (158, 46, .34), (178, 26, .25)):
        r = np.radians(turned)
        out = np.array((np.sin(r), 0, np.cos(r)))
        way = out * np.cos(np.radians(up)) + np.array((0, 1, 0)) * np.sin(np.radians(up))
        root = tilt @ np.array((.114 * np.sin(r), .020, .122 * np.cos(r))) + middle
        plate(m, "quill", root, way, np.cross(way, np.cross((0, 1, 0), way)), length, .030, lambda s: HEAD, "plume", lift=-.03, both=True, density=1.5)
    # La maschera: parte sotto gli occhi e finisce in punta, con due filtri di metallo ai lati e la cinghia dietro.
    way = np.array([(0, 1.560, .060), (0, 1.566, .118), (0, 1.560, .180), (0, 1.542, .245), (0, 1.512, .305), (0, 1.476, .350)])
    size = [(.080, .052), (.066, .046), (.047, .037), (.032, .027), (.018, .018), (.003, .004)]
    snake(m, "snout", way, size, 8, lambda k: HEAD, "snout", front=(0, 1, 0), density=1.9)
    for s in (1, -1):
        puck(m, "filter", (.052 * s, 1.548, .126), (.86 * s, -.18, .40), .027, .022, HEAD, "filter", 8, .62, density=2.0)
    p = np.array([on_head(1.566 + .034 * smooth(70, 150, abs(d)), d, .020) for d in np.linspace(38, 322, 15)])
    p = tm.grown(p)
    ribbon(m, p, (p - (0, 1.6, -.02)) * (1, 0, 1), .011, "blackstrap", .006, lambda q: HEAD)


MANTLET = Shoulders([(1.436, .094, .090, -.010), (1.404, .170, .114, -.010), (1.350, .240, .138, -.012), (1.270, .278, .158, -.016), (1.170, .292, .170, -.022)], .62)


def held(w, deg):
    """Dietro a sinistra, dove cade la sciarpa, quello che sta sulle spalle segue la schiena più del braccio che oscilla."""
    keep = 1 - .75 * float(smooth(88, 122, deg) * smooth(205, 182, deg))
    out = {b: v * keep if b.startswith("arm") else v for b, v in w.items()}
    out["chest"] = 1 - sum(v for b, v in out.items() if b != "chest")
    return out


def layers(m, shape, rows, seed, name, painter, weights=None, gap=17):
    """File di penne o di ciuffi su una forma attorno alle spalle: (quota, quanti, lungo, largo, sollevato, da, a in gradi).
    Dietro a sinistra, dove cade la sciarpa, stanno più bassi."""
    rng = np.random.default_rng(seed)
    for row, (y, n, length, wide, lift, start, stop) in enumerate(rows):
        for k in range(n):
            deg = start + (k + (.5 if row % 2 else .15)) * (stop - start) / n
            p, away = shape.at(y, deg, .004 + OVER[0])
            below, _ = shape.at(max(y - .09, shape.levels[-1, 0]), deg, .006 + OVER[0])
            down = below - p if y > shape.levels[-1, 0] + .07 else np.array((0, -1, 0)) + away * .10
            w = held(shape.weights(p), deg)
            plate(m, name, p, down, away, length * rng.uniform(.88, 1.12), wide * rng.uniform(.9, 1.1), lambda s, w=w: w, painter(rng), lift=lift * (1 - .65 * float(smooth(85, 125, deg) * smooth(235, 205, deg))), twist=rng.uniform(-8, 8), density=1.3)


def raven_shoulders(m):
    """Una mantellina di penne: corta a destra, lunga fino al gomito a sinistra. La chiude una catenella."""
    levels = MANTLET.levels[:4]
    ts = np.linspace(20, 340, 15)
    top = np.array([[MANTLET.at(y, t, OVER[0] * .9)[0] for t in ts] for y in levels[:, 0]])
    slab(m, "yoke", top, top * (.965, 1, .955), lambda r, c: held(MANTLET.weights(top[r, c]), ts[c]), "crowcloth", "dark", "ash", False, 1.1)
    layers(m, MANTLET, [(1.408, 13, .14, .040, .026, 20, 340), (1.345, 15, .17, .044, .030, 20, 340), (1.270, 16, .19, .047, .030, 20, 340)], 11, "feather", lambda r: "feather")
    # Il lato lungo, sul braccio sinistro.
    layers(m, MANTLET, [(1.190, 6, .26, .050, .026, 42, 140)], 12, "feather", lambda r: "feathertip")
    for s in (1, -1):
        p = MANTLET.at(1.372, 22 * s, .012 + OVER[0] * .9)[0]
        puck(m, "clasp", p, (s * .3, 0, 1), .021, .012, {"chest": 1}, "ash", 8, .6, density=1.8)
    a, b = (MANTLET.at(1.372, 22 * s, .022 + OVER[0] * .9)[0] for s in (1, -1))
    snake(m, "chain", [a, (a + b) / 2 - (0, .034, -.010), b], [.0055] * 3, 5, lambda k: {"chest": 1}, "ash", density=1.3)


def vest(m, levels, turns, paint, trim, hem=None, holes=True, density=1.6):
    """Un corpetto sul busto: levels = (quota, quanto è staccato). turns = le colonne, dal bordo davanti a quello opposto."""
    out = np.array([[on(y + (hem(d) if hem and r >= len(levels) - 2 else 0), d, o) for d in turns] for r, (y, o) in enumerate(levels)])
    m.sheet("vest", out, lambda r, c: body(out[r, c]), False, False, density=density, paint=paint)
    if holes:
        for side in "LR":
            f = sided(side)
            g = wc.tube(ARM, [(tm.along(d), a, b) for d, a, b in ((-.016, .056, .070), (-.022, .066, .082), (-.004, .068, .082), (.006, .054, .068))], 12, 15)
            m.sheet("hole", np.array([[f(p) for p in r] for r in g]), lambda r, c, side=side: {"arm" + side: .40, "chest": .60}, True, side == "R", density=1.3, paint=trim)
    return out


def raven_chest(m):
    """Un corpetto nero di cuoio, stretto e lungo, chiuso di traverso da cinque ganci; una fascia di boccette sul petto."""
    levels = ((1.410, .008), (1.386, .016), (1.340, .020), (1.270, .021), (1.190, .021), (1.110, .021), (1.040, .022), (.975, .026), (.955, .012))
    turns = np.concatenate([np.linspace(-34, 296, 19)])
    skew = lambda y: 58 * smooth(1.02, 1.40, y) - 28
    out = np.array([[on(y - (.040 * smooth(60, 0, abs(d + 20)) if y < 1.0 else 0), d + skew(y) * (1 - k / 18), o) for k, d in enumerate(turns)] for y, o in levels])
    # Il lembo che passa sopra: comincia storto, dalla spalla sinistra al fianco destro.
    lap = np.array([[on(y - (.040 if y < 1.0 else 0), skew(y) - 34 + e, o + .006) for e in (0, 10, 24, 40)] for y, o in levels])
    m.sheet("vest", out, lambda r, c: body(out[r, c]), False, False, density=1.6, paint="crowhide")
    m.sheet("lap", lap, lambda r, c: body(lap[r, c]), False, False, density=1.7, paint="crowlap")
    m.sheet("vestback", [[on(y, d, o) for d in (290, 300, 318, 336)] for y, o in levels], lambda r, c: body(on(levels[r][0], 300)), False, False, density=1.5, paint="crowhide")
    for side in "LR":
        f = sided(side)
        g = wc.tube(ARM, [(tm.along(d), a, b) for d, a, b in ((-.016, .056, .070), (-.022, .065, .081), (-.006, .067, .081), (.004, .054, .068))], 12, 15)
        m.sheet("hole", np.array([[f(p) for p in r] for r in g]), lambda r, c, side=side: {"arm" + side: .40, "chest": .60}, True, side == "R", density=1.3, paint="blackstrap")
    for y in (1.350, 1.268, 1.186, 1.104, 1.026):
        d = skew(y) - 34
        strap(m, [(y, d + e, .024) for e in (-9, 0, 9)], .0085, "ash", thick=.007)
        buckle(m, on(y, d + 11, .034), on(y, d + 11, 1) - on(y, d + 11), (0, 1, 0), .014, body(on(y, d)))
    # Il collo dritto, spaccato davanti.
    ts = np.linspace(26, 334, 13)
    collar = np.array([[np.array(((.090 + o) * np.sin(np.radians(t)), y + .014 * np.cos(np.radians(t)) * -1, -.012 + (.080 + o) * np.cos(np.radians(t)))) for t in ts] for y, o in ((1.446, .024), (1.402, .016))])
    slab(m, "collar", collar, collar * (.93, 1, .92), lambda r, c: {"chest": 1}, "crowhide", "dark", "ash", False, 1.3)


def raven_arms(m):
    """Guanti neri con gli artigli di ferro, e sull'avambraccio sinistro un'ala chiusa di penne."""
    for side in "LR":
        f = sided(side)
        fore = {"fore" + side: 1}
        w = lambda d, side=side: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, {"fore" + side: 1})], d)
        tm.cuffed(m, "bracer", side, [(.300, .044, .048), (.292, .062, .066), (.306, .068, .072), (.390, .060, .064), (.470, .049, .054), (.530, .042, .050)], w, "crowbracer", 1.6, 10)
        tm.hand(m, side, 1.04, "crowglove")
        h = {"hand" + side: 1}
        for k, z in enumerate((-.034, -.011, .012, .034)):
            root = tm.along(tb.UPPER + tb.FORE + .112 - .008 * abs(k - 1.5)) + INWARD * .016 + (0, 0, z)
            way = ARM + INWARD * .28 + np.array((0, 0, z * 3.0))
            way /= np.linalg.norm(way)
            long = (.075, .092, .090, .070)[k]
            snake(m, "talon", [f(p) for p in (root, root + way * long * .5 + INWARD * .003, root + way * long + INWARD * .020)], [.0125, .0085, .0012], 5, lambda k: h, "talon", density=1.6)
        for d in (.330, .400, .470):
            r = np.interp(d, (.306, .390, .530), (.072, .064, .048))
            c = tm.along(d) - INWARD * r
            buckle(m, f(c), np.array(f(-INWARD)) - f(np.zeros(3)), (0, 0, 1), .013, fore)
        if side == "L":
            for k in range(7):
                d = .505 - .028 * k
                root = tm.along(d) + np.array((0, 0, -.034)) - INWARD * .040
                way = np.array((0, 0, -.62 - .05 * k)) - INWARD * (.26 + .03 * k) - ARM * (1.05 - .10 * k)
                plate(m, "wing", f(root), f(way), f(-INWARD + (0, 0, .15)), .15 + .024 * k, .033, lambda s: fore, "plume", both=True, density=1.4)


def raven_legs(m):
    """Una coda di penne appesa alla cintura, solo dietro, e le ghette nere abbottonate sugli stivali."""
    rows = np.array([[on(y, d, o) for d in np.arange(14) * 360 / 14 + 12.86] for y, o in ((1.002, .010), (1.000, .022), (.950, .026), (.946, .012))])
    m.sheet("belt", rows, lambda r, c: {"hips": .75, "spine": .25}, True, density=1.6, paint="blackstrap")
    buckle(m, on(.975, 0, .026), (0, 0, 1), (0, 1, 0), .026, {"hips": .75, "spine": .25})
    rng = np.random.default_rng(31)
    fat = lambda y: .022 + .018 * smooth(.95, .50, y)
    # Sotto le penne una falda di tela, così da dietro non si vede attraverso.
    wc.skirt(m, "tail", (96, 118, 140, 160, 174), (.965, .88, .76, .64, .54), fat, lambda d, side: .56 - .10 * smooth(120, 174, d), "crowcloth", "dark", "crowcloth")
    for row, (y, n, length) in enumerate(((.955, 5, .22), (.850, 5, .24), (.735, 5, .26), (.620, 5, .34))):
        for side in "LR":
            for k in range(n):
                d = 92 + (k + (.25 if row % 2 else .6)) * 86 / n
                far = .14 * smooth(110, 178, d) * (row == 3)
                p = skirt_at(y, d, side, fat(y) + .010)
                end = skirt_at(max(y - length, .30), d, side, fat(y - length) + .016)
                away = p * (1, 0, 1) - (0, 0, .02)
                w, low = hung(y, d, side), hung(max(y - length, .30), d, side)
                plate(m, "feather", p, end - p, away, length * rng.uniform(.9, 1.1) + far, .046, lambda s, w=w, low=low: mixed(w, low, s), "feathertip" if row == 3 else "feather", lift=.016, twist=rng.uniform(-9, 9), density=1.2)
    for side in "LR":
        f, flip = sided(side), side == "R"
        spots = ((.470, .066, .074, .002), (.476, .078, .087, .002), (.420, .083, .090, -.002), (.330, .078, .084, -.004), (.220, .066, .078, -.010), (.120, .060, .076, -.006), (.082, .068, .112, .022), (.066, .062, .106, .022))
        g = np.array([[f(p) for p in ring((.110, y, z), wx, wz, 12, 15)] for y, wx, wz, z in spots])
        w = [(.08, {"foot" + side: .8, "shin" + side: .2}), (.16, {"shin" + side: 1}), (.43, {"shin" + side: 1}), (.49, {"shin" + side: .6, "thigh" + side: .4})]
        m.sheet("spat", g, lambda r, c, w=w: blend(w, spots[r][0]), True, flip, density=1.5, paint="spat")


# --- Il Palombaro ----------------------------------------------------------------------------------
BALL = np.array((0, 1.672, -.004))


def diver_head(m):
    """L'elmo d'ottone con lo sportello dell'oblò aperto: dentro c'è il viso, i lati hanno i loro vetri."""
    n = 16

    def around(deg, r, more=0.0):
        """Un giro attorno alla linea dello sguardo: 0 = davanti, 180 = la nuca."""
        a = np.arange(n) * 2 * np.pi / n + np.pi
        q = np.radians(deg)
        return BALL + np.stack([np.sin(a) * r * np.sin(q), np.cos(a) * r * np.sin(q) * 1.03, np.full(n, r * np.cos(q) + more)], 1)

    turns = (35, 50, 68, 88, 108, 130, 152, 172)
    out = np.array([around(d, .204) for d in turns] + [np.repeat(BALL[None] - (0, 0, .204), n, 0)])
    m.sheet("helmet", out, lambda r, c: HEAD, True, paint="helmet", density=1.3)
    inner(m, "helmetin", np.array([around(d, .192) for d in (35, 60, 90, 125, 158)] + [np.repeat(BALL[None] - (0, 0, .190), n, 0)]), lambda r, c: HEAD)
    # Il bordo dell'oblò, grosso, coi suoi bulloni.
    rim = np.array([around(35, .190), around(32, .206, .010), around(32, .206, .034), around(41, .206, .040), around(43, .206, .006)])
    m.sheet("rim", rim, lambda r, c: HEAD, True, density=1.8, paint="boltring")
    # Lo sportello: girato di lato sul suo cardine, col vetro e la grata.
    hinge = BALL + (.140, .010, .150)
    away = np.array((.52, .06, .85))
    away /= np.linalg.norm(away)
    puck(m, "door", hinge + (.100, .004, -.026), np.array((.80, .05, -.60)) * -1, .104, .024, HEAD, "porthole", 12, .74, sunk=.4, density=1.9)
    puck(m, "door", hinge + (.100, .004, -.026), (.80, .05, -.60), .104, .012, HEAD, "porthole", 12, .74, sunk=.4, density=1.9)
    for y in (-.036, .036):
        snake(m, "hinge", [hinge + (-.012, y, -.004), hinge + (.034, y, .002)], [.011, .011], 6, lambda k: HEAD, "ottone", density=1.6)
    for s in (1, -1):
        puck(m, "porthole", BALL + (.186 * s, .006, -.030), (s, .05, -.05), .064, .036, HEAD, "porthole", 10, .72, sunk=.35, density=1.8)
    puck(m, "valve", BALL + (0, .196, -.050), (0, 1, -.20), .034, .042, HEAD, "ottone", 8, .45, density=1.6)
    # Il collo dell'elmo, e il moncone del tubo con la sua ghiera.
    m.sheet("helmetring", [ring((0, y, .000), rx, rx * 1.02, n, 180) for y, rx in ((1.556, .150), (1.546, .176), (1.516, .182), (1.500, .174), (1.500, .124))], lambda r, c: HEAD, True, paint="boltring", density=1.5)
    path = [BALL + p for p in ((-.070, .080, -.164), (-.094, .112, -.206), (-.134, .112, -.236), (-.166, .060, -.240), (-.176, -.020, -.226))]
    snake(m, "hose", path, [.027, .025, .025, .025, .028], 8, lambda k: HEAD, "hose", density=1.3)
    snake(m, "nut", [path[0] + (.008, -.010, .012), path[0] + (-.012, .016, -.020)], [.037, .037], 6, lambda k: HEAD, "ottone", density=1.5)


GORGET = Shoulders([(1.436, .094, .092, -.004), (1.412, .160, .120, -.004), (1.362, .232, .140, -.004), (1.306, .264, .152, -.004), (1.296, .262, .150, -.004)], .30)


def diver_shoulders(m):
    """Il collare d'ottone: la piastra che regge l'elmo, imbullonata, con la fibbia che tira giù sul petto."""
    n = 16
    ts = np.arange(n) * 360 / n
    extra = OVER[0] * .9
    out = np.array([[GORGET.at(y - .030 * np.cos(np.radians(t)) ** 2 * (r > 1), t, extra * (r > 0))[0] for t in ts] for r, y in enumerate(GORGET.levels[:, 0])])
    m.sheet("gorget", out, lambda r, c: GORGET.weights(out[r, c]), True, paint="gorget", density=1.5)
    inn = out * (.955, 1, .94) - (0, .004, 0)
    inner(m, "gorgetin", inn[1:], lambda r, c: GORGET.weights(out[r + 1, c]))
    m.sheet("gorgetrim", [out[-1], inn[-1]], lambda r, c: GORGET.weights(out[-1, c]), True, paint="ottone", density=1.4)
    # Quattro prigionieri col dado a farfalla.
    for d in (38, 142, 218, 322):
        p, away = GORGET.at(1.372, d, extra)
        puck(m, "stud", p, away, .024, .022, GORGET.weights(p), "ottone", 6, .5, density=1.8)
    strap(m, [(1.285, 0, .040 + extra), (1.245, 0, .024 + extra), (1.190, 0, .014 + extra), (1.110, 0, .010 + extra), (1.030, 0, .008 + extra)], .021, "strap", thick=.010)
    buckle(m, on(1.205, 0, .032 + extra), (0, 0, 1), (0, 1, 0), .027, {"chest": 1})


def diver_chest(m):
    """L'imbragatura coi piombi: due pesi sul petto, uno sulla schiena, cinghie grosse. Sotto si vede la maglia."""
    for s in (1, -1):
        strap(m, [(1.060, s * 34, .008), (1.140, s * 31, .010), (1.240, s * 30, .010), (1.330, s * 33, .010), (1.388, s * 42, .010), (1.410, s * 60, .010), (1.412, s * 104, .010), (1.392, s * 136, .012), (1.320, s * 150, .010), (1.220, s * 152, .008), (1.100, s * 146, .006)], .024, "blackstrap", thick=.010)
        weight(m, on(1.226, s * 31, .030), on(1.226, s * 31, 1) - on(1.226, s * 31), (.056, .066, .020), body(on(1.226, s * 31)))
        buckle(m, on(1.345, s * 34, .024), on(1.345, s * 34, 1) - on(1.345, s * 34), (0, 1, 0), .027, {"chest": 1})
    strap(m, [(1.075, d, .010) for d in np.linspace(-180, 180, 21)], .026, "blackstrap", thick=.012)
    buckle(m, on(1.075, 0, .024), (0, 0, 1), (0, 1, 0), .030, body(on(1.075, 0)))
    weight(m, on(1.230, 180, .026), (0, 0, -1), (.078, .070, .022), {"chest": 1})
    # Il coltello da sub, a sinistra.
    p = on(1.055, 74, .026)
    w = body(on(1.055, 74))
    snake(m, "sheath", [p + (.004, .010, 0), p + (.010, -.090, .004), p + (.012, -.170, .006)], [(.020, .012), (.018, .011), (.008, .006)], 6, lambda k: w, "ottone", density=1.4)
    snake(m, "grip", [p + (.004, .012, 0), p + (0, .060, 0), p + (-.002, .098, 0)], [.012, .013, .016], 6, lambda k: w, "blackstrap", density=1.4)


def weight(m, p, away, half, weights):
    """Un piombo: un lingotto smussato."""
    away = np.asarray(away, float) / np.linalg.norm(away)
    side = np.cross((0, 1, 0), away)
    side /= np.linalg.norm(side)
    up = np.cross(away, side)
    w, h, d = half
    rows = [[p + away * z + side * w * k * x + up * h * k * y for x, y in ((-1, -.72), (-.78, -1), (.78, -1), (1, -.72), (1, .72), (.78, 1), (-.78, 1), (-1, .72))] for z, k in ((-d, 1), (d * .5, 1), (d, .84))]
    rows.append([np.mean(rows[-1], axis=0)] * 8)
    m.sheet("weight", rows, lambda r, c: weights, True, density=1.8, paint="lead")


def diver_arms(m):
    """Guantoni di gomma lunghi fino al gomito, coi tre anelli che tengono fuori l'acqua."""
    for side in "LR":
        w = lambda d, side=side: blend([(.20, {"arm" + side: .5, "fore" + side: .5}), (.28, {"arm" + side: .2, "fore" + side: .8}), (.34, {"fore" + side: 1})], d)
        rings = [(.262, .050, .054), (.248, .080, .086), (.262, .088, .094), (.296, .080, .086)]
        for d in (.330, .392, .454):
            k = np.interp(d, (.330, .454), (1, .86))
            rings += [(d, .070 * k, .075 * k), (d + .008, .087 * k, .092 * k), (d + .028, .087 * k, .092 * k), (d + .036, .068 * k, .073 * k)]
        rings += [(.522, .050, .058)]
        tm.cuffed(m, "rubber", side, rings, w, "rubber", 1.4, 11)
        tm.hand(m, side, 1.26, "rubberhand")


def diver_legs(m):
    """Calzoni cerati larghi con le bretelle, la cintura di piombi e le scarpe pesanti con la punta di piombo."""
    rows = np.array([[on(y, d, o) for d in np.arange(14) * 360 / 14 + 12.86] for y, o in ((1.020, .008), (1.018, .022), (.930, .026), (.850, .022), (.800, .004))])
    m.sheet("waist", rows, lambda r, c: body(rows[r, c]), True, density=1.5, paint="oilskin")
    belt = np.array([[on(y, d, o) for d in np.arange(14) * 360 / 14 + 12.86] for y, o in ((.990, .022), (.988, .034), (.945, .036), (.943, .022))])
    hips = {"hips": .85, "spine": .15}
    m.sheet("belt", belt, lambda r, c: hips, True, density=1.6, paint="blackstrap")
    for d in (34, 74, 118, 158, 202, 242, 286, 326):
        weight(m, on(.965, d, .048), on(.965, d, 1) - on(.965, d), (.031, .037, .016), hips)
    buckle(m, on(.965, 0, .040), (0, 0, 1), (0, 1, 0), .028, hips)
    for side in "LR":
        f, flip = sided(side), side == "R"
        leg = ((.915, .072, .078, .104, -.004), (.835, .084, .088, .104, -.002), (.740, .094, .086, .100, .004), (.630, .102, .082, .096, .010), (.540, .107, .086, .100, .018), (.480, .109, .092, .104, .008), (.420, .110, .098, .108, .000), (.375, .110, .092, .102, -.002), (.366, .110, .070, .080, -.002))
        g = np.array([[f(p) for p in ring((x, y, z), wx, wz, 11, 16)] for y, x, wx, wz, z in leg])
        bend = [(.42, {"shin" + side: 1}), (.49, {"shin" + side: .55, "thigh" + side: .45}), (.56, {"thigh" + side: 1}), (.80, {"thigh" + side: 1}), (.93, {"hips": .6, "thigh" + side: .4})]
        m.sheet("wide", g, lambda r, c, bend=bend: blend(bend, leg[r][0]), True, flip, density=1.5, paint="oilskin")
        boot = ((.372, .074, .084, -.002), (.368, .088, .098, -.002), (.336, .090, .100, -.004), (.328, .076, .086, -.006), (.240, .072, .082, -.010), (.160, .066, .078, -.012), (.104, .068, .082, -.008))
        g = np.array([[f(p) for p in ring((.110, y, z), wx, wz, 11, 16)] for y, wx, wz, z in boot])
        low = [(.09, {"foot" + side: .6, "shin" + side: .4}), (.16, {"shin" + side: 1})]
        m.sheet("leadboot", g, lambda r, c, low=low: blend(low, boot[r][0]), True, flip, density=1.5, paint="rubber")
        for y, wx, wz, z in ((.285, .078, .088, -.008), (.190, .072, .084, -.012)):
            b = np.array([[f(p) for p in ring((.110, y + h, z), wx + q, wz + q, 11, 16)] for h, q in ((.013, -.008), (.013, .004), (-.013, .004), (-.013, -.008))])
            m.sheet("strap", b, lambda r, c, side=side: {"shin" + side: 1}, True, flip, density=1.3, paint="blackstrap")
            buckle(m, f(np.array((.110 + wx + .004, y, z))), f(np.array((1, 0, 0))), (0, 1, 0), .017, {"shin" + side: 1})
        # La scarpa: attorno al piede di sempre, con la punta di metallo e la suola di piombo.
        shell, foot = [], {"foot" + side: 1}
        for z, wide, high in ((-.118, .046, .100), (-.066, .062, .130), (.020, .062, .132), (.078, .070, .108)):
            shell.append([f(np.array((.112 + wide * x, .003 + high * y, z))) for x, y in ((0, 1.10), (-.72, .90), (-1, .32), (-1, 0), (1, 0), (1, .32), (.72, .90))])
        m.sheet("shoe", [np.repeat(np.mean(shell[0], axis=0)[None], 7, 0)] + shell, lambda r, c, foot=foot: foot, True, flip, density=1.4, paint="rubber")
        cap = []
        for z, wide, high in ((.070, .072, .112), (.084, .078, .116), (.140, .074, .098), (.190, .050, .070), (.204, .026, .044)):
            cap.append([f(np.array((.112 + wide * x, .003 + high * y, z))) for x, y in ((0, 1), (-.75, .86), (-1, .30), (-1, 0), (1, 0), (1, .30), (.75, .86))])
        cap.append(np.repeat(np.mean(cap[-1], axis=0)[None], 7, 0))
        m.sheet("toe", cap, lambda r, c, foot=foot: foot, True, flip, density=1.6, paint="lead")


# --- Il Cervo --------------------------------------------------------------------------------------
def stag_head(m):
    """Un elmo da caccia: calotta di cuoio, il teschio spezzato che fa da visiera, un corno intero e uno rotto."""
    cap = tm.grown(np.array([[tb.on_skull(y, d)[0] + tb.on_skull(y, d)[1] * o for d in np.arange(12) * 30 + 180] for y, o in ((1.757, .020), (1.746, .030), (1.716, .032), (1.680, .030), (1.650, .030))]))
    cap[0] = cap[0].mean(axis=0) + (0, .012, 0)
    m.sheet("cap", cap, lambda r, c: HEAD, True, density=1.6, paint="hidecap")
    band = tm.grown(np.array([[tb.on_skull(y, d)[0] + tb.on_skull(y, d)[1] * o for d in np.arange(12) * 30 + 180] for y, o in ((1.672, .028), (1.670, .039), (1.644, .039), (1.642, .026))]))
    m.sheet("band", band, lambda r, c: HEAD, True, density=1.7, paint="steelrod")
    # Il teschio appoggiato sulla calotta: il muso è rotto a metà e resta come una visiera.
    slope = axis_rot((1, 0, 0), 14)
    start = tm.grown(np.array([(0, 1.752, -.030)]))[0]
    at = lambda s, x=0.0, up=0.0: start + slope @ np.array((x, up, s))
    n = 10
    a = np.arange(n) * 2 * np.pi / n + np.pi / n
    rows = [np.repeat([at(-.060, 0, .014)], n, 0)]
    for s, wide, high, up, jag in ((-.045, .050, .034, .006, 0), (0, .092, .056, .006, 0), (.070, .108, .058, .004, 0), (.130, .100, .048, .000, 0), (.175, .074, .040, -.004, 0), (.235, .054, .033, -.008, .018)):
        rows.append([at(s + jag * np.sin(q * 3.3), wide * np.sign(np.sin(q)) * abs(np.sin(q)) ** .85, up + high * (1.0 if np.cos(q) > 0 else .42) * np.cos(q)) for q in a])
    rows.append([at(.205, 0, -.006)] * n)
    m.sheet("skull", rows, lambda r, c: HEAD, True, density=2.0, paint="skull")
    for s in (1, -1):
        puck(m, "socket", at(.122, .084 * s, .026), slope @ np.array((s, .75, .40)), .036, .010, HEAD, "socket", 7, .88, sunk=.10, density=2.2)
    root = at(-.004, .058, .040)
    move = root - np.array((.050, 1.755, -.020))
    beam = np.array([(.050, 1.755, -.020), (.095, 1.825, -.066), (.168, 1.900, -.106), (.250, 1.980, -.110), (.312, 2.070, -.072), (.336, 2.160, -.010)]) + move
    snake(m, "antler", beam, [.034, .030, .027, .024, .019, .003], 7, lambda k: HEAD, "antler", density=1.4)
    for p, q, r, thick in ((1, (.022, .020, .078), (.014, .080, .140), .019), (2, (.030, .048, .076), (.022, .124, .118), .018), (3, (.054, .038, -.062), (.076, .108, -.100), .016)):
        snake(m, "antler", [beam[p], beam[p] + q, beam[p] + r], [thick, thick * .8, .002], 6, lambda k: HEAD, "antler", density=1.4)
    flip = np.array((-1, 1, 1))
    stump = beam[:3] * flip
    snake(m, "antler", np.vstack([stump, stump[2:] + (-.020, .034, -.006), stump[2:] + (-.034, .046, -.002)]), [.034, .031, .028, .018, .003], 7, lambda k: HEAD, "antler", density=1.4)
    snake(m, "antler", [stump[1], stump[1] + (-.020, .020, .070), stump[1] + (-.014, .074, .120)], [.019, .015, .002], 6, lambda k: HEAD, "antler", density=1.4)
    # Il sottogola.
    for s in (1, -1):
        p = tm.grown(np.array([on_head(y, s * d, o) for y, d, o in ((1.650, 84, .040), (1.600, 80, .024), (1.545, 74, .020))]))
        ribbon(m, p, np.array([(s, 0, .1)] * 3), .010, "hidestrap", .006, lambda q: HEAD)


PELT = Shoulders([(1.440, .098, .096, -.012), (1.410, .180, .130, -.014), (1.356, .258, .158, -.018), (1.280, .296, .178, -.022), (1.200, .304, .186, -.026)], .60)


def stag_shoulders(m):
    """Una pelliccia sulle spalle, più folta a destra, con il muschio cresciuto sopra; la tengono una corda e un osso."""
    ts = np.linspace(24, 336, 15)
    top = np.array([[PELT.at(y, t, OVER[0] * .9)[0] for t in ts] for y in PELT.levels[:4, 0]])
    slab(m, "pelt", top, top * (.965, 1, .95), lambda r, c: held(PELT.weights(top[r, c]), ts[c]), "fur", "dark", "fur", False, 1.1)
    moss = lambda y: (lambda r: "tuftmoss" if r.random() < y * .8 else "tuft")
    layers(m, PELT, [(1.416, 17, .13, .023, .044, 24, 336)], 41, "tuft", moss(.55))
    layers(m, PELT, [(1.362, 23, .16, .025, .052, 24, 336)], 42, "tuft", moss(.30))
    layers(m, PELT, [(1.290, 25, .18, .026, .046, 24, 336)], 43, "tuft", moss(.10))
    layers(m, PELT, [(1.215, 13, .22, .027, .036, 186, 322)], 44, "tuft", moss(0))
    a, b = (PELT.at(1.368, 25 * s, .016 + OVER[0] * .9)[0] for s in (1, -1))
    snake(m, "cord", [a, (a + b) / 2 - (0, .020, -.012), b], [.009] * 3, 6, lambda k: {"chest": 1}, "rope", density=1.3)
    mid = (a + b) / 2 - (0, .020, -.026)
    snake(m, "toggle", [mid + (-.050, .014, 0), mid + (-.030, .008, 0), mid + (.030, -.008, 0), mid + (.050, -.014, 0)], [.016, .0095, .0095, .016], 6, lambda k: {"chest": 1}, "antler", density=1.6)


def stag_chest(m):
    """Una giubba di pelle grezza, coi lembi storti, chiusa da tre alamari d'osso; in vita radici intrecciate."""
    levels = ((1.408, .010), (1.386, .020), (1.340, .025), (1.270, .026), (1.190, .026), (1.110, .026), (1.040, .026), (.960, .028), (.915, .026))
    turns = np.concatenate([[7], np.linspace(20, 340, 17), [353]])
    hem = lambda d: .035 * np.sin(np.radians(d * 5.0)) + .030 * np.cos(np.radians(d)) - .010
    out = vest(m, levels, turns, "hidevest", "hidestrap", hem)
    for y in (1.282, 1.196, 1.110):
        for s in (1, -1):
            snake(m, "cord", [on(y, s * 24, .030), on(y, s * 10, .036), on(y, s * 1, .040)], [.0062] * 3, 5, lambda k, y=y: body(on(y, 0)), "rope", density=1.3)
        p = on(y, 0, .046)
        snake(m, "toggle", [p + (-.032, .006, 0), p + (-.016, .003, 0), p + (.016, -.003, 0), p + (.032, -.006, 0)], [.0125, .0085, .0085, .0125], 6, lambda k, y=y: body(on(y, 0)), "antler", density=1.8)
    # Le radici in vita: due che si incrociano.
    for phase, r in ((0, .0125), (1.7, .0105)):
        path = [on(1.000 + .014 * np.sin(np.radians(d * 4) + phase), d, .034 + .006 * np.cos(np.radians(d * 4) + phase)) for d in np.linspace(0, 360, 25)]
        snake(m, "root", path, [r] * 25, 5, lambda k: {"hips": .5, "spine": .5}, "root", front=(0, 1, 0), density=1.1)
    snake(m, "root", [on(1.0, -12, .040), on(.940, -14, .046), on(.880, -11, .050), on(.830, -15, .050)], [.012, .011, .008, .002], 5, lambda k: {"hips": .8, "thighR": .2}, "root")
    # Un corno da caccia sul fianco destro.
    c = on(1.02, -78, .055)
    horn = [c + p for p in ((.012, .070, .060), (-.010, .030, .064), (-.026, -.030, .044), (-.028, -.080, .004), (-.016, -.100, -.044), (.002, -.092, -.084))]
    snake(m, "horn", horn, [.010, .014, .020, .026, .033, .042], 8, lambda k: {"hips": .7, "spine": .3}, "antler", density=1.5)


def stag_arms(m):
    """Bracciali di corteccia stretti dalle radici: le dita restano nude. Al gomito sinistro due spine."""
    across = np.cross(ARM, (0, 0, 1))
    for side in "LR":
        f = sided(side)
        fore = {"fore" + side: 1}
        elbow = lambda d, side=side: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, {"fore" + side: 1})], d)
        tm.cuffed(m, "bark", side, [(.306, .040, .044), (.296, .058, .062), (.312, .064, .068), (.420, .054, .060), (.505, .045, .052), (.512, .032, .040)], elbow, "bark", 1.6, 9)
        for phase, turns, far in ((0, 1.6, .0115), (2.6, -1.25, .0100), (4.4, 1.0, .0125)):
            path, spots = [], []
            for k in range(9):
                d = .292 + .235 * k / 8
                a = phase + turns * 2 * np.pi * k / 8
                r = np.interp(d, (.30, .42, .52), (.066, .057, .047)) + .005
                path.append(f(tm.along(d) + across * np.cos(a) * r + np.array((0, 0, 1.08 * np.sin(a) * r))))
                spots.append(d)
            snake(m, "root", path, [far * (.4 if k in (0, 8) else 1.0) for k in range(9)], 5, lambda k, s=spots: elbow(s[k]), "root", density=1.3)
        if side == "L":
            for d, up in ((.330, .8), (.392, 1.0)):
                root = tm.along(d) - INWARD * .056
                snake(m, "thorn", [f(p) for p in (root, root - INWARD * .050 * up - ARM * .024 + (0, 0, -.014), root - INWARD * .078 * up - ARM * .074 + (0, 0, -.026))], [.0145, .0105, .0012], 6, lambda k: fore, "root", density=1.4)


def stag_legs(m):
    """Un mezzo gonnellino di pelle con le foglie all'orlo, solo sui fianchi e dietro, e gli stivali fasciati di pelo."""
    rng = np.random.default_rng(23)
    fat = lambda y: .026 + .030 * smooth(.95, .55, y)
    hem = lambda d, side: .640 + .030 * np.sin(d * .20 + (0 if side == "L" else 1.6)) + .10 * smooth(95, 50, d)
    wc.skirt(m, "kilt", (52, 78, 104, 130, 154, 172), (.965, .90, .80, .70, .62), fat, hem, "hidekilt", "dark", "hidestrap")
    strap(m, [(.962, d, .016) for d in np.linspace(-180, 180, 21)], .017, "hidestrap", thick=.009)
    for y, n, lift in ((.735, 6, .02), (.665, 7, .02)):
        for side in "LR":
            for k in range(n):
                d = 56 + (k + rng.uniform(.2, .8)) * 116 / n
                yy = y + rng.uniform(-.02, .02) + .08 * smooth(95, 50, d)
                p = skirt_at(yy, d, side, fat(yy) + .008)
                w = hung(yy, d, side)
                away = p * (1, 0, 1)
                down = axis_rot(away / np.linalg.norm(away), rng.uniform(-32, 32)) @ np.array((0, -1.0, 0))
                plate(m, "leaf", p, down, away, rng.uniform(.11, .15), rng.uniform(.038, .050), lambda s, w=w: w, "leafmoss" if rng.random() < .25 else "leaf", lift=lift, twist=rng.uniform(-14, 14), density=1.4)
    for side in "LR":
        f, flip = sided(side), side == "R"
        spots = ((.440, .064, .072, .000), (.446, .094, .102, .000), (.410, .100, .108, -.002), (.340, .090, .098, -.004), (.230, .078, .090, -.010), (.135, .070, .084, -.010), (.118, .054, .066, -.008))
        g = np.array([[f(p) for p in ring((.110, y, z), wx, wz, 12, 15)] for y, wx, wz, z in spots])
        shin = {"shin" + side: 1}
        m.sheet("furboot", g, lambda r, c, shin=shin: shin, True, flip, density=1.4, paint="furwrap")
        # Le cinghie incrociate.
        for a0, sense in ((0, 1), (np.pi, 1), (np.pi / 2, -1), (-np.pi / 2, -1)):
            path = []
            for k in range(7):
                y = .400 - .265 * k / 6
                a = a0 + sense * np.pi * 1.0 * k / 6
                wx, wz, z = (np.interp(-y, [-s[0] for s in spots[2:6]], [s[j] for s in spots[2:6]]) for j in (1, 2, 3))
                path.append(f(np.array((.110 + (wx + .003) * np.sin(a), y, z + (wz + .003) * np.cos(a)))))
            snake(m, "lace", path, [.0068] * 7, 4, lambda k, shin=shin: shin, "hidestrap", density=1.1)
        for k in range(8):
            a = np.radians(k * 45 + 20)
            p = f(np.array((.110 + .094 * np.sin(a), .438, .102 * np.cos(a))))
            plate(m, "tuft", p, (0, -1, 0) + np.array(f(np.array((np.sin(a), 0, np.cos(a))))) * .35, f(np.array((np.sin(a), 0, np.cos(a)))), .085, .034, lambda s, shin=shin: shin, "tuft", lift=.012, density=1.2)


# --- I materiali: gli stessi colori di prima, a toni pieni -----------------------------------------
def plain(scale, base=.28, light=.60, seed=501, rough=.16, size=7):
    return lambda t: shade(t, scale, base + t["lit"] * light + (noise(t["p"] * size, seed) - .5) * rough, 0)


def paint_feather(tip):
    def go(t):
        side = np.abs(t["u"] - .5) * 2
        v = t["v"]
        out = shade(t, FEATHER, .24 + t["lit"] * .50 + .30 * (one(t, 301) - .5) + .10 * (v > .55), 0)
        # Due tagli nelle barbe, la costa chiara, la punta più chiara nelle penne grandi.
        cut = np.abs(np.mod(v * t["h"] / .075 + side * .55, 1) - .5) < .045
        out = line(FEATHER[0], out, cut & (side > .25), .75)
        out = line(ASH[2 if tip else 1], out, side < .15, .85)
        if tip:
            out = np.where((v > .80)[:, None], shade(t, ASH, .20 + t["lit"] * .45, 0), out)
        return out
    return go


def paint_felt(t):
    v = .26 + t["lit"] * .62 + (noise(t["p"] * 6, 321) - .5) * .18
    out = shade(t, CROW, v, 0)
    if t["name"].startswith("brim"):
        edge = (1 - t["v"]) * t["h"]
        out = line(CROW[0], out, np.abs(edge - .016) < .004, .7)
        out = line(CROW[4], out, edge < .007, .6)
    return out


def paint_snout(t):
    v = t["v"]
    out = shade(t, CROW, .34 + t["lit"] * .66 + (noise(t["p"] * 16, 315) - .5) * .14, 0)
    p = t["p"]
    # La cucitura in mezzo, il taglio della bocca, due fasce e la punta di ferro.
    out = line(CROW[0], out, (np.abs(p[:, 0]) < .0045) & (t["n"][:, 1] > .2), .85)
    out = line(ROPE[3], out, (np.abs(np.abs(p[:, 0]) - .0095) < .0028) & (t["n"][:, 1] > .2) & (np.mod(p[:, 2], .020) < .010), .5)
    for at in (.30, .52):
        out = np.where((np.abs(v - at) < .024)[:, None], shade(t, ASH, .30 + t["lit"] * .55, 0), out)
    return np.where((v > .76)[:, None], shade(t, ASH, .26 + t["lit"] * .55, 0), out)


def paint_filter(t):
    out = shade(t, ASH, .30 + t["lit"] * .55, 0)
    return np.where((t["v"] > .60)[:, None], shade(t, CROW, .12, 0), out)


def paint_blackstrap(t):
    out = shade(t, CROW, .34 + t["lit"] * .58 + (noise(t["p"] * 18, 311) - .5) * .14, 0)
    return line(CROW[0], out, (np.abs(np.mod(t["v"] * t["h"], .034) - .017) < .0042) & (np.abs(t["u"] - np.round(t["u"] * 2) / 2) < .02), .8)


def paint_crowhide(t):
    p, y = t["p"], t["p"][:, 1]
    around = np.arctan2(p[:, 0], p[:, 2])
    v = .30 + t["lit"] * .58 + (noise(p * (5, 3, 5), 331) - .5) * .16
    out = shade(t, CROW, v, 0)
    # Le cuciture dei pannelli: quattro, dritte, col filo chiaro accanto.
    for a in (1.15, 2.35, -1.15, -2.35):
        k = np.abs(around - a) * .13
        out = line(CROW[0], out, k < .0045, .85)
        out = line(CROW[4], out, (np.abs(around - a - .075) * .13 < .0028) & (np.mod(y, .022) < .012), .6)
    return line(CROW[0], out, np.abs((1 - t["v"]) * t["h"] - .016) < .004, .6)


def paint_crowlap(t):
    out = paint_crowhide(t)
    e = t["u"] * t["w"]
    out = line(CROW[0], out, np.abs(e - .016) < .0040, .8)
    return line(ASH[3], out, e < .0065, .6)


def paint_crowbracer(t):
    d = t["v"] * t["h"]
    out = shade(t, CROW, .28 + t["lit"] * .62 + (noise(t["p"] * 14, 333) - .5) * .14, 0)
    for at in (.055, .125, .195):
        out = line(CROW[0], out, np.abs(d - at) < .012, .6)
        out = np.where((np.abs(d - at) < .008)[:, None], shade(t, LEATHER, .40 + t["lit"] * .5, 0), out)
    return out


def paint_spat(t):
    p = t["p"]
    out = shade(t, CROW, .30 + t["lit"] * .60 + (noise(p * 9, 337) - .5) * .14, 0)
    x = np.abs(p[:, 0]) - .110
    outer = (x > .02) & (np.abs(p[:, 2] - .012) < .014)
    out = line(CROW[0], out, (x > .02) & (np.abs(p[:, 2] + .006) < .0035), .8)
    out = line(ASH[3], out, outer & (np.hypot(p[:, 2] - .012, np.mod(p[:, 1], .042) - .021) < .0085))
    d = t["v"] * t["h"]
    return line(CROW[4], out, np.abs(d - .024) < .004, .5)


def paint_talon(t):
    return shade(t, STEEL, .30 + t["lit"] * .55 + .30 * t["v"], 0)


# Il Palombaro.
def green(t, out, much=0.0):
    """Il verderame: poche chiazze grandi, dove l'acqua si ferma, e le colature sotto."""
    p = t["p"]
    k = noise(p * 8.5, 341) + much - .10 * t["n"][:, 1]
    out = np.where((k > .70)[:, None], shade(t, VERDE, .34 + t["lit"] * .52, 0), out)
    return line(VERDE[0], out, np.abs(k - .70) < .010, .45)


def paint_ottone(t):
    out = green(t, shade(t, OTTONE, .24 + t["lit"] * .70, 0))
    return out


def bolts(t, out, around, high, count, size):
    """Bulloni in fila: un tondo chiaro nel suo tondo scuro. high = distanza dalla fila, in unità."""
    x = (np.abs(np.mod(around * count, 1) - .5)) * t["w"] / count
    r = np.hypot(x, high)
    out = line(OTTONE[0], out, r < size * 1.55, .8)
    return line(OTTONE[4], out, r < size)


def paint_boltring(t):
    out = paint_ottone(t)
    h = t["v"] * t["h"]
    return bolts(t, out, t["u"], h - t["h"] * .50, 12, .0085)


def paint_helmet(t):
    p = t["p"] - BALL
    out = paint_ottone(t)
    a = np.degrees(np.arctan2(p[:, 0], p[:, 1]))
    # Le lastre: una costola in mezzo e due ai lati, con le saldature.
    for x in (0, .092, -.092):
        out = line(OTTONE[0], out, (np.abs(p[:, 0] - x) < .0045) & (p[:, 1] > -.05), .8)
        out = line(OTTONE[4], out, (np.abs(p[:, 0] - x - .0085) < .0030) & (p[:, 1] > -.05), .5)
    dent = np.linalg.norm(p - (-.120, .110, .110), axis=1)
    out = line(OTTONE[1], out, dent < .032, .8)
    return line(OTTONE[4], out, (dent > .030) & (dent < .037) & (p[:, 1] < .105), .7)


def paint_porthole(t):
    v = t["v"]
    out = paint_ottone(t)
    out = bolts(t, out, t["u"], v * t["h"] - .47 * t["h"], 8, .0070)
    p = t["p"] - t["p"].mean(axis=0)
    glass = v > .66
    out = np.where(glass[:, None], shade(t, VERDE, .10 + .16 * (p[:, 1] > .008), 0), out)
    # La grata sul vetro.
    q = p[:, 2] if t["n"][:, 0].__abs__().mean() > .6 else p[:, 0]
    return line(OTTONE[2], out, glass & ((np.abs(np.abs(q) - .022) < .0045) | (np.abs(p[:, 1]) < .0045)))


def paint_gorget(t):
    out = paint_ottone(t)
    low = (1 - t["v"]) * t["h"]
    out = bolts(t, out, t["u"], low - .040, 16, .0100)
    out = line(OTTONE[0], out, np.abs(low - .070) < .0045, .75)
    return line(OTTONE[4], out, low < .010, .55)


def paint_hose(t):
    rings = np.mod(t["v"] * t["h"] / .030, 1)
    return shade(t, RUBBER, .20 + t["lit"] * .55 + .30 * (rings > .55), 0)


def paint_rubber(t):
    out = shade(t, RUBBER, .30 + t["lit"] * .62 + (noise(t["p"] * 9, 361) - .5) * .12, 0)
    if t["name"].startswith("hand"):
        out = line(RUBBER[0], out, (t["v"] > .50) & (np.abs(np.mod(t["p"][:, 2] / .030 + .5, 1) - .5) < .11), .75)
    return out


def paint_oilskin(t):
    """La cerata bagnata: pieghe disegnate, una riga di luce sulla coscia, il sale in basso."""
    p, y = t["p"], t["p"][:, 1]
    around = t["u"] * .55
    lines = [((a, y0), (a + .11, y0 + slope), 1) for a, y0, slope in ((.03, .800, -.05), (.20, .770, .04), (.38, .800, -.05), (.10, .640, -.03), (.30, .610, .03), (.44, .660, -.04), (.04, .520, -.03), (.18, .500, .02), (.34, .520, -.03), (.46, .470, .02), (.10, .430, -.02), (.28, .420, .02))]
    v = .30 + t["lit"] * .54 + (noise(p * 5, 365) - .5) * .14 + tb.strokes(around, y, lines, .0085)
    out = shade(t, OILSKIN, v, 0)
    out = line(OILSKIN[4], out, (np.abs(t["u"] - .13) < .012) & (np.mod(y, .19) < .11) & (y < .86), .6)
    return line(VERDE[4], out, (np.abs(y - .455 - .010 * np.sin(t["u"] * 31)) < .0038) & (y < .5), .45)


def paint_lead(t):
    out = shade(t, LEAD, .30 + t["lit"] * .58, 0)
    out = line(LEAD[4], out, scratches(t, 71, 3, .05) > 0, .5)
    return line(LEAD[0], out, np.abs(t["v"] - .60) < .02, .5)


# Il Cervo.
def paint_skull(t):
    v = t["v"]
    p = t["p"]
    out = shade(t, BONE, .36 + t["lit"] * .62 + (noise(p * 12, 381) - .5) * .12, 0)
    top = t["n"][:, 1] > .1
    out = line(BONE[1], out, top & (np.abs(p[:, 0] - .006 * np.sin(p[:, 2] * 190)) < .0038), .8)
    crack = np.abs(p[:, 0] + .044 - .012 * np.sin(p[:, 2] * 90) - (p[:, 2] - .02) * .30) < .0036
    out = line(BONE[0], out, top & crack & (p[:, 2] < .17), .85)
    out = np.where((v > .87)[:, None], shade(t, BONE, .08 + t["lit"] * .2, 0), out)       # la rottura, scura
    # Il muschio dietro.
    return np.where((p[:, 2] < -.020 + .024 * np.sin(p[:, 0] * 60))[:, None], shade(t, MOSS, .30 + t["lit"] * .55, 0), out)


def paint_socket(t):
    out = shade(t, BONE, .34 + t["lit"] * .5, 0)
    return np.where((t["v"] > .48)[:, None], np.tile(BONE[0] * .5, (len(out), 1)), out)


def paint_antler(t):
    v = t["v"]
    out = shade(t, BONE, .22 + t["lit"] * .46 + .30 * v ** 2, 0)
    groove = np.abs(np.mod(t["u"] * 4 + v * .6, 1) - .5) < .10
    return line(BONE[0], out, groove & (v < .75), .5)


def paint_tuft(scale):
    def go(t):
        side = t["u"]
        hair = np.abs(np.mod(side * 4 + t["v"] * .5, 1) - .5) * 2
        return shade(t, scale, .22 + t["lit"] * .50 + (hair - .5) * .22 + .24 * t["v"] + .22 * (one(t, 398) - .5), 0)
    return go


def paint_leaf(scale):
    def go(t):
        side = np.abs(t["u"] - .5) * 2
        vein = np.abs(np.mod(t["v"] * 3.2 - side * .6, 1) - .5) < .08
        out = shade(t, scale, .26 + t["lit"] * .50 + .40 * (one(t, 401) - .5), 0)
        return line(scale[0], out, (side < .12) | vein, .6)
    return go


def paint_root(t):
    grain = np.abs(np.mod(t["u"] * 3 + t["v"] * 2.0, 1) - .5) < .12
    return line(ROOT[0], shade(t, ROOT, .28 + t["lit"] * .60, 0), grain, .5)


def paint_bark(t):
    crack = np.abs(np.mod(t["u"] * 9 + .18 * np.sin(t["v"] * t["h"] * 60), 1) - .5) < .09
    out = shade(t, ROOT, .16 + t["lit"] * .50 + (noise(t["p"] * 12, 411) - .5) * .18, 0)
    return line(ROOT[0], out, crack, .75)


def paint_hidevest(t):
    """La pelle grezza: larghe chiazze di pelo, cuciture grosse a zigzag, il bordo scuro."""
    p, y = t["p"], t["p"][:, 1]
    around = np.arctan2(p[:, 0], p[:, 2])
    v = .30 + t["lit"] * .54 + .20 * (noise(p * (4, 3, 4), 421) > .58)
    out = shade(t, HIDE, v, 0)
    for a in (1.45, -1.45):
        k = (around - a) * .14
        out = line(HIDE[0], out, np.abs(k) < .0045, .85)
        out = line(ROPE[3], out, (np.abs(k - .014 * (np.abs(np.mod(y / .034, 1) - .5) * 4 - 1)) < .0038), .75)
    e = np.minimum(np.minimum(t["u"], 1 - t["u"]) * t["w"], (1 - t["v"]) * t["h"])
    return line(HIDE[0], out, e < .010, .6)


def paint_hidekilt(t):
    v = .28 + t["lit"] * .54 + .18 * (noise(t["p"] * (4, 3, 4), 423) > .58) - .22 * smooth(.7, 1, t["v"])
    out = shade(t, HIDE, v, 0)
    return line(HIDE[0], out, np.abs(np.mod(t["u"] * 3, 1) - .5) * t["w"] / 3 < .0045, .7)


def paint_furwrap(t):
    hair = np.abs(np.mod(t["u"] * 26 + .35 * np.sin(t["v"] * 16), 1) - .5) * 2
    return shade(t, FUR, .26 + t["lit"] * .54 + (hair - .5) * .26, 0)


PAINTERS = dict(crowfelt=paint_felt, plume=paint_feather(True), feather=paint_feather(False), feathertip=paint_feather(True), ash=plain(ASH, .26, .58), snout=paint_snout, filter=paint_filter, blackstrap=paint_blackstrap,
                crowcloth=plain(CROW, .16, .46), crowhide=paint_crowhide, crowlap=paint_crowlap, crowbracer=paint_crowbracer, crowglove=plain(CROW, .30, .62), talon=paint_talon, spat=paint_spat,
                ottone=paint_ottone, boltring=paint_boltring, helmet=paint_helmet, porthole=paint_porthole, gorget=paint_gorget, hose=paint_hose, rubber=paint_rubber, rubberhand=paint_rubber, oilskin=paint_oilskin, lead=paint_lead,
                hidecap=plain(HIDE, .26, .60), skull=paint_skull, socket=paint_socket, antler=paint_antler, fur=plain(FUR, .16, .46), tuft=paint_tuft(FUR), tuftmoss=paint_tuft(MOSS), leaf=paint_leaf(LEAF), leafmoss=paint_leaf(MOSS),
                root=paint_root, bark=paint_bark, hidevest=paint_hidevest, hidekilt=paint_hidekilt, hidestrap=plain(HIDE, .34, .60), furwrap=paint_furwrap)

PIECES = dict(raven_head=("Cappello e mezza maschera", "head", raven_head), raven_shoulders=("Mantellina di penne", "shoulders", raven_shoulders), raven_chest=("Corpetto nero", "chest", raven_chest),
              raven_arms=("Guanti con gli artigli", "arms", raven_arms), raven_legs=("Coda di penne e ghette", "legs", raven_legs),
              diver_head=("Elmo con l'oblò aperto", "head", diver_head), diver_shoulders=("Collare d'ottone", "shoulders", diver_shoulders), diver_chest=("Imbragatura coi piombi", "chest", diver_chest),
              diver_arms=("Guantoni di gomma", "arms", diver_arms), diver_legs=("Calzoni cerati e scarpe di piombo", "legs", diver_legs),
              stag_head=("Elmo da caccia con le corna", "head", stag_head), stag_shoulders=("Pelliccia col muschio", "shoulders", stag_shoulders), stag_chest=("Giubba di pelle", "chest", stag_chest),
              stag_arms=("Bracciali di radici", "arms", stag_arms), stag_legs=("Gonnellino di foglie e stivali di pelo", "legs", stag_legs))
OWN_HANDS = dict(raven_arms="LR", diver_arms="LR")
NO_HAIR = ()
