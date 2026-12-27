"""Il tema degli abissi, coi set di P1: il Pesce lanterna e il Naufragio (il Palombaro è in
wardrobe_beasts.py). Sono cose indossate: sotto si vedono il viso, i capelli, le mani e la camicia di sempre."""
from wardrobe_beasts import BRASS, VERDE, verdigris
from wardrobe_core import *

SCALE = hexes("040707 090f10 101919 18262a 2a3e3e 4c665f")
BELLY = hexes("100f0c 2a2a24 4c4d42 757664 a3a28a")
GUM = hexes("0a0606 1c1010 331c1b 4d2d2a")
FANG = hexes("14120d 3a3529 6e6752 a89f82 d6cdae")
CORAL = hexes("0f110f 2a302b 515a50 848b7a b6b8a2 d8d6c0")
WEED = hexes("060906 0e1610 182519 263a26 3c5637")
NAVY = hexes("060809 0c1012 14191b 1e2527 2f393b 525f5e")
IRON = hexes("080908 141714 252a27 3b433f 5c6660")
GLIMMER = np.array([150, 226, 190], float)
tm.GLOWS += [GLIMMER]


def barnacle(m, at, way, size, weights, name="barnacle"):
    """Un dente di cane: un cono mozzo col buco in cima."""
    at, way = np.asarray(at, float), np.asarray(way, float) / np.linalg.norm(way)
    g = tube(way, [(at - way * size * .2, size, size), (at + way * size * .9, size * .52, size * .52), (at + way * size * .5, size * .26, size * .26)], 5, 10, (.31, .5, .8))
    m.sheet(name, np.concatenate([g, np.repeat(g[-1].mean(axis=0)[None, None], 5, 1)]), lambda r, c: weights, True, density=1.6, paint="barnacle")


def coral(m, root, way, size, weights, rng, depth=2, thick=.013):
    """Un ramo di corallo che si divide in due, e ogni pezzo ancora in due."""
    way = np.asarray(way, float) / np.linalg.norm(way)
    bent = way + rng.normal(size=3) * .22
    bent /= np.linalg.norm(bent)
    mid, end = root + way * size * .5, root + way * size * .5 + bent * size * .5
    last = depth == 0
    snake(m, "coral", [root, mid, end], [thick, thick * .85, thick * (.35 if last else .72)], 5, lambda k: weights, "coral", front=(.3, .2, .9), density=1.3)
    if last:
        return
    side = np.cross(way, rng.normal(size=3))
    side /= np.linalg.norm(side)
    for s in (1, -1):
        coral(m, mid if s < 0 else end, way + side * s * .75 + (0, .25, 0), size * .68, weights, rng, depth - 1, thick * .74)


# --- Il Pesce lanterna ---------------------------------------------------------------------------
def head_angler(m):
    """Il muso di un pesce degli abissi portato come un cappuccio: i denti stanno sopra la fronte, e
    davanti pende la sua luce."""
    own_head(m)
    n = 18
    tilt = lambda g: (np.asarray(g) - (0, 1.70, 0)) @ axis_rot((1, 0, 0), -7).T + (0, 1.70, 0)
    dome = [(1.846, .004, .004, -.040), (1.841, .060, .080, -.034), (1.820, .116, .140, -.014), (1.786, .148, .186, .012), (1.746, .164, .214, .028), (1.716, .158, .212, .030)]
    lump = 1 + .035 * np.cos(np.arange(n) * 2 * np.pi / n * 6)
    rows = [tilt(ring((0, y, cz), rx, rz, n) * np.stack([lump if k > 1 else np.ones(n), np.ones(n), np.ones(n)], 1)) for k, (y, rx, rz, cz) in enumerate(dome)]
    m.sheet("fishhead", rows, lambda r, c: HEAD, True, paint="fishskin", density=1.3)
    m.sheet("palate", [rows[-1], tilt(ring((0, 1.722, .012), .112, .142, n)), tilt(ring((0, 1.752, -.004), .090, .110, n))], lambda r, c: HEAD, True, density=.9, paint="gum", settled=True)
    # La pelle che scende dietro, fino alla sciarpa: davanti è aperta.
    ts = np.radians(np.linspace(100, 260, 11))
    falls = [(1.722, .156, .206, .026), (1.640, .140, .164, -.012), (1.550, .136, .152, -.030), (1.470, .150, .160, -.040), (1.405, .172, .170, -.048)]

    def drape(k, out=0.0):
        y, rx, rz, cz = falls[k]
        wave = 1 + .05 * np.cos(np.arange(11) * np.pi) * smooth(1.64, 1.42, y)
        g = np.stack([(rx - out) * wave * np.sin(ts), np.full(11, y) + (.018 * np.cos(np.arange(11) * np.pi) if k == 4 else 0), cz + (rz - out) * wave * np.cos(ts)], 1)
        return tilt(g) if k == 0 else g

    weigh = lambda k, c: HEAD if k < 3 else {"head": .6, "neck": .4}
    m.sheet("fishnape", [drape(k) for k in range(5)], weigh, False, False, paint="fishskin", density=1.1)
    m.sheet("fishnapein", [drape(k, .012) for k in range(5)], weigh, False, True, density=.6, paint="gum")
    # I denti: lunghi e corti, storti, tutti attorno alla fronte.
    for k, deg in enumerate(np.linspace(-88, 88, 13)):
        a = np.radians(deg)
        long = (.098, .034, .074, .046)[k % 4] * (.55 if abs(deg) < 20 else 1)
        root = np.array((.150 * np.sin(a), 1.724, .028 + .202 * np.cos(a)))
        way = np.array((-.10 * np.sin(a) + .10 * np.sin(k * 2.1), -1, .16 * np.cos(a)))
        root, tip = tilt([root, root + way * long])
        snake(m, "fang", [root, (root + tip) / 2 + (0, 0, .004), tip], [.0095, .0065, .001], 3, lambda q: HEAD, "fang", front=(0, 0, 1), density=1.4)
    for s in (1, -1):
        puck(m, "fisheye", tilt([(.124 * s, 1.788, .084)])[0], (.80 * s, .50, .40), .032, .018, HEAD, "fisheye", 8, .78, sunk=.35, density=2.0)
    # La canna con l'esca: sale dalla fronte e torna giù davanti.
    rod = [(0, 1.826, .040), (.006, 1.940, .020), (.020, 2.050, .060), (.034, 2.110, .160), (.040, 2.100, .275), (.036, 2.030, .365), (.032, 1.965, .392)]
    snake(m, "rod", rod, [.017, .013, .011, .009, .008, .007, .007], 5, lambda k: HEAD, "fishskin")
    rock(m, "lure", np.array((.032, 1.930, .396)), np.array((.036, .042, .036)), HEAD, "lure", 5, .06, 2.0)
    for k, way in enumerate(((.5, -1, .3), (-.5, -1, -.1))):
        snake(m, "frill", [(.032, 1.905, .396), np.array((.032, 1.905, .396)) + np.array(way) * .05], [.006, .001], 4, lambda q: HEAD, "fishskin", front=(.3, .1, 1))
    # La cresta sul dorso.
    base = tilt([(0, 1.843, -.030), (0, 1.826, -.090), (0, 1.784, -.140), (0, 1.722, -.170)])
    tips = tilt([(0, 1.925, -.110), (0, 1.915, -.210), (0, 1.840, -.270), (0, 1.740, -.262)])
    fin(m, "fin", base, tips, lambda c: HEAD, "fin3")


def hands_angler(m):
    """Bracciali di pelle di pesce con la pinna, e mezzi guanti con le dita fuori."""
    for side in "LR":
        f, fore = tm.sided(side), {"fore" + side: 1}
        elbow = lambda d, side=side, fore=fore: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        big = side == "L"
        tm.cuffed(m, "bracer", side, ([(.300, .072, .076), (.310, .084, .088)] if big else [(.366, .068, .072), (.376, .078, .082)]) + [(.420, .074, .078), (.500, .055, .059), (.545, .035, .050)], elbow, "fishglove", 1.3)
        bare_hand(m, side, palm="fishglove")
        starts = np.array([(d, o) for d, o in (((.312, .078), (.366, .074), (.420, .068), (.474, .056), (.506, .048)) if big else ((.380, .072), (.424, .068), (.470, .056), (.506, .048)))])
        reach = (.165, .185, .165, .125, .070) if big else (.120, .125, .098, .058)
        base = [f(tm.along(d) - INWARD * o - (0, 0, .012)) for d, o in starts]
        tips = [f(tm.along(d - .075) - INWARD * (o + long * .86) - (0, 0, .012 + long * .42)) for (d, o), long in zip(starts, reach)]
        fin(m, "fin", base, tips, lambda c: fore, "fin4" if big else "fin3")


def dress_angler(m):
    """Il cappotto di sempre, di pelle di pesce bagnata, coi risvolti chiari; pinne sulle spalle e lungo i
    fianchi, e uno spago d'ami sul petto."""
    underneath(m)
    tm.coat(m)
    tm.collar(m)
    for side in "LR":
        s = 1 if side == "L" else -1
        # Sulla spalla: una vela di spine all'indietro.
        base = np.array([(.110, 1.408, .052), (.160, 1.408, .010), (.196, 1.394, -.034), (.206, 1.372, -.078)]) * (s, 1, 1)
        # A sinistra resta più corta e più avanti: dietro cade la sciarpa.
        tips = np.array([(.185, 1.530, .000), (.285, 1.560, -.066), (.345, 1.500, -.128), (.322, 1.395, -.166)] if side == "R" else [(.180, 1.510, .030), (.262, 1.530, -.004), (.310, 1.480, -.040), (.292, 1.405, -.072)]) * (s, 1, 1)
        fin(m, "fin", base, tips, lambda c, side=side: {"chest": .62, "arm" + side: .38}, "fin3")
        # Lungo il fianco: dalla cintura quasi all'orlo.
        ys = (.900, .780, .650, .520, .400)
        spot = [on_coat(y, .50, side, .002) for y in ys]
        long = (.050, .115, .150, .150, .085)
        tips = [p + away * k + (0, -.075, -.020) for (p, away, _), k in zip(spot, long)]
        fin(m, "coatfin", [p for p, _, _ in spot], tips, lambda c, spot=spot: mixed(spot[int(c)][2], spot[min(int(c) + 1, 4)][2], c - int(c)), "fin4")
    # Gli ami, su uno spago dalla spalla destra al fianco sinistro.
    path = np.array([(-.150, 1.345, .118), (-.092, 1.272, .152), (-.030, 1.200, .160), (.035, 1.130, .158), (.100, 1.062, .146), (.150, 1.000, .112)])
    w = lambda y: blend(BODY, y)
    snake(m, "string", path, [(.008, .006)] * 6, 4, lambda k: w(path[k][1]), "strap", front=(0, 0, 1))
    for k, size in ((1, .040), (2, .052), (3, .044), (4, .050)):
        p = path[k] + (0, -.006, .010)
        hook = [p, p + (0, -size * .9, .004), p + (.012, -size * 1.35, .006), p + (.030, -size * 1.20, .006), p + (.032, -size * .85, .006)]
        snake(m, "hook", hook, [.0042, .0042, .0042, .0040, .0008], 4, lambda q, y=p[1]: w(y), "tarnished", front=(0, 0, 1), density=1.5)


# --- Il Naufragio --------------------------------------------------------------------------------
def head_wreck(m):
    """Il tricorno di chi comandava una nave che non c'è più: da una parte ci è cresciuto il corallo."""
    own_head(m)
    n = 18
    a = np.arange(n) * 2 * np.pi / n + np.pi
    turn = axis_rot((1, 0, 0), -7) @ axis_rot((0, 0, 1), 5)
    middle = np.array((0, 1.722, -.014))
    corner = (.5 + .5 * np.cos(3 * a)) ** 1.4
    put = lambda r, y, k=1.12: np.stack([r * np.sin(a), y + np.zeros(n), r * k * np.cos(a)], 1) @ turn.T + middle
    m.sheet("crown", [put(.004, .108), put(.070, .104), put(.100, .086), put(.113, .0)], lambda r, c: HEAD, True, paint="oldfelt")
    # La tesa: giù e lunga sulle tre punte, rialzata contro la cupola fra una e l'altra.
    far, high = .150 + .118 * corner, .118 * (1 - corner) + .006
    near = .128 + .040 * corner
    outer = [put(.112, .004), put(near, .010 + .25 * high), put(far, high)]
    inner = [put(far - .002, high - .004), put(near + .003, .25 * high - .006), put(.104, -.010)]
    m.sheet("brim", outer, lambda r, c: HEAD, True, paint="oldfelt", density=1.2, settled=True)
    m.sheet("brimedge", [outer[2], put(far + .006, high - .001), inner[0]], lambda r, c: HEAD, True, density=1.5, paint="braid", settled=True)
    m.sheet("under", inner, lambda r, c: HEAD, True, density=.9, paint="oldfelt", settled=True)
    rng = np.random.default_rng(12)
    side = lambda deg, r, y: turn @ np.array((r * np.sin(np.radians(deg)), y, r * 1.12 * np.cos(np.radians(deg)))) + middle
    for deg, y, way, size, deep in ((62, .090, (.42, .90, .10), .150, 2), (88, .080, (.85, .65, -.10), .120, 1), (112, .040, (.60, .75, -.40), .110, 1), (40, .070, (.25, .90, .35), .080, 0)):
        coral(m, side(deg, .150, y), way, size, HEAD, rng, deep, .015)
    for deg, r, y, size in ((52, .165, .092, .021), (74, .168, .070, .025), (96, .172, .062, .020), (30, .180, .050, .018), (118, .220, .010, .019), (8, .230, .012, .017), (-40, .150, .110, .016), (-66, .152, .118, .020)):
        p = side(deg, r, y)
        barnacle(m, p, (p - middle) * (1, .4, 1) + (0, .05, 0), size, HEAD)
    # Le alghe che pendono da una punta, dietro a destra.
    for deg, long, wide in ((226, .30, .020), (238, .38, .024), (250, .26, .018)):
        p = side(deg, .225, .008)
        plate(m, "weed", p, (0, -1, .02), p - middle, long, wide, lambda s: HEAD, "weed", lift=.012, both=True)


def hands_wreck(m):
    """A sinistra il guantone da capitano, mangiato dai denti di cane; a destra una cima girata attorno al
    braccio, e la mano nuda."""
    f, fore = tm.sided("L"), {"foreL": 1}
    elbow = lambda d: blend([(.27, {"armL": .3, "foreL": .7}), (.34, fore)], d)
    tm.cuffed(m, "gauntlet", "L", [(.322, .070, .074), (.300, .112, .116), (.310, .118, .122), (.372, .100, .104), (.430, .080, .084), (.436, .086, .090), (.452, .084, .088), (.458, .070, .074), (.540, .044, .056)], elbow, "sealeather", 1.3, 10)
    tm.hand(m, "L", 1.10, "sealeather")
    rng = np.random.default_rng(21)
    for d, deg, size in ((.316, 20, .020), (.330, 62, .025), (.322, 110, .021), (.352, 88, .023), (.366, 40, .019), (.384, 70, .021), (.400, 100, .016), (.414, 56, .016)):
        q = np.radians(deg)
        thick = np.interp(d, (.310, .372, .430), (.116, .100, .080))
        away = -INWARD * np.sin(q) + np.array((0, 0, 1)) * np.cos(q)
        barnacle(m, f(tm.along(d) + away * thick), f(away + rng.normal(size=3) * .15), size, fore)
    f, fore, w = tm.sided("R"), {"foreR": 1}, {"handR": 1}
    tm.cuffed(m, "wrist", "R", [(.396, .060, .064), (.450, .048, .054), (.535, .031, .046)], lambda d: fore, "bareskin", 1.2)
    bare_hand(m, "R")
    # La cima: un'elica di sei giri, e il capo che pende.
    ts = np.linspace(0, 6 * 2 * np.pi, 43)
    path = [f(tm.along(.384 + .100 * t / ts[-1]) + INWARD * np.sin(t) * (.072 - .016 * t / ts[-1]) + np.array((0, 0, 1)) * np.cos(t) * (.076 - .016 * t / ts[-1])) for t in ts]
    snake(m, "rope", path, [.0098] * len(path), 4, lambda k: fore, "bellrope", front=ARM * (-1, 1, 1))
    root = path[-1]
    snake(m, "rope", [root, root + (0, -.050, .012), root + (-.004, -.110, .010), root + (0, -.150, .014)], [.0095, .009, .009, .013], 5, lambda k: {"foreR": .6, "handR": .4}, "bellrope")


BOARDS = Shoulders([(1.446, .118, .100, -.006), (1.420, .200, .124, -.006), (1.372, .256, .142, -.006), (1.330, .268, .148, -.008)], .56)


def dress_wreck(m):
    """Il cappotto da capitano, aperto sulla camicia: spalline di denti di cane, bottoni verdi, alghe
    all'orlo; e sulla schiena un'ancora, col ferro sopra la spalla destra."""
    underneath(m)
    tm.coat(m)
    tm.collar(m)
    rng = np.random.default_rng(5)
    # Le spalline: una lastra e, sotto, la frangia diventata alga.
    for a, b in ((52, 128), (232, 308)):
        degs = np.linspace(a, b, 6)
        out = [[BOARDS.at(y, d, .012)[0] for d in degs] for y in (1.440, 1.410, 1.372, 1.342)]
        inn = [[BOARDS.at(y, d, -.004)[0] for d in degs] for y in (1.440, 1.410, 1.372, 1.342)]
        slab(m, "board", out, inn, lambda r, c, out=out: BOARDS.weights(out[r][c]), "braidboard", "strap", "braid", density=1.4)
        for k in range(6):
            p, away = BOARDS.at(1.345, a + 4 + (b - a - 8) * k / 5, .010)
            w = BOARDS.weights(p)
            plate(m, "weed", p, np.array((0, -1, 0)) + away * .12, away, rng.uniform(.09, .15), .017, lambda s, w=w: w, "weed", lift=.012, both=True)
        for k in range(3):
            p, away = BOARDS.at(rng.uniform(1.362, 1.425), a + 10 + rng.uniform(0, b - a - 20), .012)
            barnacle(m, p, away, rng.uniform(.018, .027), BOARDS.weights(p))
    # Il corallo ha preso anche la spalla sinistra.
    for deg, way, size in ((84, (.60, .85, .05), .110),):
        p, _ = BOARDS.at(1.405, deg, .010)
        coral(m, p, way, size, BOARDS.weights(p), rng, 1, .013)
    # I bottoni: due file, due mancano.
    for s in (1, -1):
        for k, (x, y, z) in enumerate(((.136, 1.300, .122), (.132, 1.225, .132), (.112, 1.155, .138), (.100, 1.085, .124))):
            if (s, k) in ((1, 2), (-1, 0)):
                continue
            tm.box(m, (x * s, y, z + .006), (.015, .016, .010), blend(BODY, y), "tarnished", turn=24 * s, density=1.8)
    # L'ancora.
    hold = {"chest": .7, "spine": .3}
    low, top = np.array((-.070, .960, -.200)), np.array((-.265, 1.640, -.220))
    up = (top - low) / np.linalg.norm(top - low)
    across = np.cross(up, (0, 0, -1))
    across /= np.linalg.norm(across)
    snake(m, "anchor", [low, low + up * .10, low + up * .40, top], [.015, .016, .018, .024], 5, lambda k: hold, "seairon")
    loop(m, "anchor", low - up * .034, up * .034, across * .034, .0085, lambda p: hold, "seairon", 8, 3)
    bar = low + up * .090
    snake(m, "stock", [bar - across * .105, bar - across * .05, bar + across * .05, bar + across * .105], [.012, .016, .016, .012], 5, lambda k: hold, "drift", front=up)
    for s in (1, -1):
        arm = [top + up * .010, top + across * s * .085 - up * .006, top + across * s * .160 - up * .058, top + across * s * .198 - up * .130]
        snake(m, "anchor", arm, [.024, .021, .017, .011], 5, lambda k: hold, "seairon", front=(0, 0, 1))
        tip = arm[-1]
        flat = across * s * .55 + up * .85
        for z in (.014, -.014):
            m.sheet("fluke", [[tip + up * .035 + (0, 0, z * .4)] * 3, [tip - across * s * .050 - up * .010 + (0, 0, z * .3), tip + (0, 0, z), tip + across * s * .052 + up * .014 + (0, 0, z * .3)], [tip - up * .078 - across * s * .010] * 3],
                    lambda r, c: hold, False, (z > 0) == (s > 0), density=1.4, paint="seairon")
    for d, k in ((.52, 1),):
        barnacle(m, low + up * d + (0, 0, -.018), (.3 * k, .1, -1), .021, hold)
    # La catena che la regge, di traverso sul petto.
    path = np.array([(-.160, 1.352, .112), (-.100, 1.280, .152), (-.036, 1.206, .162), (.030, 1.134, .160), (.096, 1.064, .148), (.150, 1.004, .114)])
    fine = np.array([[np.interp(t, np.linspace(0, 1, 6), path[:, k]) for k in range(3)] for t in np.linspace(0, 1, 9)])
    for k, (p, q) in enumerate(zip(fine, fine[1:])):
        along = (q - p) * .66
        wide = np.cross(along / np.linalg.norm(along), (0, 0, 1)) * .016 if k % 2 else np.array((0, 0, .014))
        loop(m, "link", (p + q) / 2 + (0, 0, .008), along, wide, .0058, lambda _p, y=(p + q)[1] / 2: blend(BODY, y), "seairon", 6, 3, 1.4)
    # Alghe e denti di cane sulle falde.
    for side in "LR":
        for t, y, long in ((.18, .54, .24), (.42, .48, .26), (.62, .60, .30), (.86, .50, .28)):
            p, away, w = on_coat(y, t, side, .012)
            end, _, lo = on_coat(max(y - long, .22), t, side, .018)
            plate(m, "weed", p, end - p, away, long, .022, lambda s, w=w, lo=lo: mixed(w, lo, s), "weed", lift=.014, twist=rng.uniform(-12, 12))
        for k in range(2):
            p, away, w = on_coat(rng.uniform(.30, .50), rng.uniform(.10, .95), side, .002)
            barnacle(m, p, away, rng.uniform(.016, .026), w)


# --- Il tessuto: Pesce lanterna ------------------------------------------------------------------
def paint_fishskin(t):
    """Scura e lucida, con le verruche e qualche macchia chiara; più chiara verso il bordo della bocca."""
    p = t["p"]
    v = .16 + t["lit"] * .66 + folds(p, np.array((12, 12, 12)), 1201) * .42
    out = shade(t, SCALE, v)
    wart = noise(p * 62, 1202)
    out = np.where((wart > .74)[:, None], shade(t, SCALE, .48 + t["lit"] * .5), out)
    pale = noise(p * 15, 1203) + smooth(1.76, 1.71, p[:, 1]) * .22 * (t["name"] == "fishhead")
    return np.where((pale > .80)[:, None], shade(t, BELLY, .10 + t["lit"] * .50), out)


def fishcoat(t, out):
    """Sopra il cappotto: squame larghe che si perdono."""
    p = t["p"]
    around = np.arctan2(p[:, 0], p[:, 2]) * 7.5
    high = p[:, 1] / .040
    row = np.floor(high)
    x, y = np.mod(around + row * .5, 1) - .5, high - row
    edge = np.abs(np.hypot(x * 1.15, y - .95) - .62) < .10
    there = (noise(p * 7, 1211) > .46) & (y < .75)
    return line(SCALE[0], out, edge & there, .55)


def paint_gum(t):
    out = shade(t, GUM, .18 + t["lit"] * .62 + (noise(t["p"] * 30, 1221) - .5) * .4)
    ridge = np.abs(np.mod(t["u"] * 26, 1) - .5) < .10
    return line(GUM[0], out, ridge & (t["name"] == "palate"), .5)


def paint_fang(t):
    return shade(t, FANG, .10 + t["lit"] * .60 + .40 * t["v"])


def paint_fisheye(t):
    """Un occhio morto da un pezzo: velato, senza pupilla."""
    p, v = t["p"], t["v"]
    r = np.linalg.norm(p - p.mean(axis=0), axis=1)
    out = shade(t, SCALE, .20 + t["lit"] * .6)
    ball = v > .55
    return np.where(ball[:, None], shade(t, BELLY, .52 - r * 15 + t["lit"] * .35 + (noise(p * 70, 1229) - .5) * .3), out)


def paint_lure(t):
    """L'unica luce del set, più chiara in basso."""
    k = noise(t["p"] * 55, 1231)
    out = shade(t, BELLY, .55 + t["lit"] * .5)
    return line(GLIMMER, out, k > .34)


def paint_fin(gaps):
    """Il telo fra le spine (gaps = quanti teli): le spine sono chiare, la pelle scura."""
    def go(t):
        u, v = t["u"], t["v"]
        x = np.mod(u * gaps + .5, 1) - .5
        spine = np.abs(x) < .055 + .035 * (1 - v)
        out = shade(t, SCALE, .20 + t["lit"] * .40 + .34 * v + (noise(t["p"] * 34, 1241) - .5) * .34)
        veins = np.abs(np.mod(v * 5 + np.abs(x) * 2.4, 1) - .5) < .08
        out = line(SCALE[0], out, veins, .5)
        return np.where(spine[:, None], shade(t, BELLY, .16 + t["lit"] * .55 + .2 * v), out)
    return go


def paint_fishglove(t):
    p = t["p"]
    out = shade(t, SCALE, .14 + t["lit"] * .66 + folds(p, np.array((14, 14, 14)), 1251) * .4)
    return np.where((noise(p * 58, 1252) > .73)[:, None], shade(t, SCALE, .44 + t["lit"] * .5), out)


# Il Naufragio.
def paint_barnacle(t):
    v = t["v"]
    ribs = np.abs(np.mod(t["u"] * 10, 1) - .5) * 2
    out = shade(t, CORAL, .20 + t["lit"] * .58 + .22 * ribs + .18 * (one(t, 1261) - .5))
    return np.where((v > .62)[:, None], shade(t, CORAL, .12 + t["lit"] * .2), out)


def paint_coral(t):
    p = t["p"]
    out = shade(t, CORAL, .20 + t["lit"] * .68 + (noise(p * 60, 1271) - .5) * .34)
    return line(CORAL[1], out, noise(p * 95, 1272) > .74, .7)


def paint_weed(t):
    u, v = t["u"], t["v"]
    side = np.abs(u - .5) * 2
    out = shade(t, WEED, .20 + t["lit"] * .56 + .24 * (one(t, 1281) - .5) + .20 * side)
    return np.where((side < .16)[:, None], shade(t, WEED, .08 + t["lit"] * .3), out)


def paint_oldfelt(t):
    """Il feltro inzuppato: aloni di sale, verderame dove tocca il metallo."""
    p = t["p"]
    out = shade(t, NAVY, .20 + t["lit"] * .66 + folds(p, np.array((9, 9, 9)), 1291) * .42 - wear(t) * .2)
    salt = noise(p * 17, 1292) * .7 + noise(p * 52, 1293) * .3
    return np.where((salt > .64)[:, None], shade(t, CORAL, .08 + t["lit"] * .42), out)


def paint_braid(t):
    """Il gallone, che era d'oro."""
    twist = np.abs(np.mod(t["u"] * 60 + t["v"] * 1.0, 1) - .5) < .16
    return verdigris(t, line(BRASS[0], shade(t, BRASS, .24 + t["lit"] * .70), twist, .6), .05, 1301)


def paint_braidboard(t):
    p, u, v = t["p"], t["u"], t["v"]
    out = shade(t, NAVY, .22 + t["lit"] * .62)
    band = (v < .16) | (v > .80) | (np.abs(u - .5) > .42) | (np.abs(np.mod(u * 4 + v * 2, 1) - .5) < .09)
    return np.where(band[:, None], verdigris(t, shade(t, BRASS, .22 + t["lit"] * .70), .04, 1311), out)


def paint_sealeather(t):
    d = t["v"] * t["h"]
    out = shade(t, NAVY, leather(t, 1321, .22))
    if t["name"] == "gauntlet":
        out = np.where(((d > .046) & (d < .060))[:, None], verdigris(t, shade(t, BRASS, .24 + t["lit"] * .66), .04, 1322), out)
    salt = noise(t["p"] * 24, 1323)
    return np.where((salt > .70)[:, None], shade(t, CORAL, .10 + t["lit"] * .42), out)


def paint_seairon(t):
    p = t["p"]
    out = shade(t, IRON, .16 + t["lit"] * .74 + (noise(p * 28, 1331) - .5) * .42)
    return verdigris(t, out, -.03, 1332)


DYES = dict(
    angler=dict(COAT=SCALE, LINING=GUM, PANTS=hexes("060808 0d1213 161e1f 212c2c 344342"), SHIRT=BELLY[:4], LEATHER=hexes("070808 111514 1e2423 303936 4b5650"), MUD=hexes("080a08 141815 242a24 383f36 525a4c")),
    wreck=dict(COAT=NAVY, LINING=hexes("0a0a08 1c1b16 332f26 4c4638"), PANTS=hexes("0a0a09 191813 2b2921 403d31 5b5646"), SHIRT=hexes("12110e 302d26 57523f 7f7862"), LEATHER=hexes("080706 14110e 241e18 3a3128 57493b"), MUD=hexes("080a08 151a16 262d27 3b443b 565f52")))

tm.PAINTERS.update(fishskin=paint_fishskin, gum=paint_gum, fang=paint_fang, fisheye=paint_fisheye, lure=paint_lure, fin3=paint_fin(3), fin4=paint_fin(4), fishglove=paint_fishglove, tarnished=lambda t: verdigris(t, shade(t, BRASS, .20 + t["lit"] * .78), .02, 1255),
                   barnacle=paint_barnacle, coral=paint_coral, weed=paint_weed, oldfelt=paint_oldfelt, braid=paint_braid, braidboard=paint_braidboard, sealeather=paint_sealeather, seairon=paint_seairon,
                   drift=paint_plain(hexes("0c0b09 25211b 453e33 6b6152 938873"), .16, 1341, (30, 6, 30), .6))

# Quello che si dipinge sopra le parti di sempre: disegno(tessuto, com'è adesso).
OVER = dict(angler=dict(coatL=fishcoat, coatR=fishcoat))
SETS = dict(angler=("Pesce lanterna", head_angler, hands_angler, dress_angler), wreck=("Naufragio", head_wreck, hands_wreck, dress_wreck))
CLOSED_BACK = ()
# Dove il viso si vede.
OPEN_FACE = ("angler", "wreck")
