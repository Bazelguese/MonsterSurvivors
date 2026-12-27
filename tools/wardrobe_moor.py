"""I tre della brughiera (passo V4): Spaventapasseri, Campanaro, Erede senza regno."""
from wardrobe_core import *

# --- Colori: dal più scuro al più chiaro ---------------------------------------------------------
STRAW = hexes("120c06 3a2a12 6e5426 a58444 cdb06a")
BURLAP = hexes("0f0b07 30251a 625036 92794f bba274")
FELT = hexes("060605 11100f 201e1b 34312c 4e4a42")
JACKET = hexes("070605 14110d 27221a 3e3629 5a4f3d 7c6f57")
IRON = hexes("080706 1c1612 382a20 58402f 7e604a")
CROW = hexes("040506 0b0e10 15191d 242b30 44515a")
BRONZE = hexes("0b0704 21150a 432d17 6d4c26 9a763f cda868")
CASSOCK = hexes("060606 0f0f0e 1b1a18 2a2825 3d3a35 565149")
ROPE = hexes("0f0a06 2f2415 594729 85704a ad986c")
WOOD = hexes("0a0604 1f140b 3a2817 5a4226 7c6040")
GOLD = hexes("110c04 38290e 6b521e a08236 ccaf60 eedb9a")
ROBE = hexes("060504 110d0a 1f1812 31271c 483a2a 63533e")
ERMINE = hexes("0d0b09 2b2721 564f44 877e6e aea48f")
BLACK = hexes("030303 080807 100f0e 1a1917 282622")
# Quello che brilla da solo.
STRAWEYE = np.array([240, 196, 92], float)
TOLL = np.array([246, 184, 98], float)
GEM = np.array([240, 214, 140], float)
tm.GLOWS += [STRAWEYE, TOLL, GEM]


# --- Attrezzi ------------------------------------------------------------------------------------
def straw(m, roots, ways, long, wide, weights, paint, bend=0.0, name="straw"):
    """Un ciuffo di paglia: una lama piatta per filo, che si vede dalle due parti. weights(quale filo)."""
    for k, (root, way) in enumerate(zip(roots, ways)):
        root, way = np.asarray(root, float), np.asarray(way, float)
        way = way / np.linalg.norm(way)
        side = np.cross(way, (root * (1, 0, 1)) + (.001, 0, .002))
        side /= np.linalg.norm(side)
        size = long[k % len(long)]
        tip = root + way * size + (0, -bend * size, 0)
        middle = root + way * size * .55
        w = weights(k)
        rows = [[root - side * wide * .5, root + side * wide * .5], [middle - side * wide * .5, middle + side * wide * .5], [tip, tip + side * .001]]
        for flip in (False, True):
            m.sheet(name, rows, lambda r, c, w=w: w, False, flip, density=1.3, paint=paint)


def bell(m, top, way, high, weights, n=5, name="bell", tongue=False):
    """Una campanella: top = dove è appesa, way = dove guarda la bocca."""
    top, way = np.asarray(top, float), np.asarray(way, float) / np.linalg.norm(way)
    front = (0, 0, 1) if abs(way[2]) < .9 else (0, 1, 0)
    r = high * .48
    spots = [(0, .02), (.06, .50), (.60, .66), (1.0, 1.06), (.94, .30)]
    m.sheet(name, tube(way, [(top + way * high * d, r * k, r * k) for d, k in spots], n, 0, front), lambda a, b: weights, True, density=1.7, paint="bell")
    if tongue:
        snake(m, name, [top + way * high * d for d in (.86, 1.04, 1.18)], [r * .16, r * .34, r * .16], 4, lambda k: weights, "iron", front=front)


def tilted(center, *turns):
    """Gira attorno a un punto: (asse, gradi)."""
    r = np.eye(3)
    for axis, degrees in turns:
        r = axis_rot(axis, degrees) @ r
    center = np.asarray(center, float)
    return lambda p: (np.asarray(p, float) - center) @ r.T + center


# --- Lo Spaventapasseri ---------------------------------------------------------------------------
SACK = np.array([(1.800, .060, .070, -.010), (1.765, .118, .126, -.008), (1.700, .142, .148, -.002), (1.630, .146, .152, .004), (1.560, .138, .148, .008), (1.500, .112, .124, .004), (1.468, .080, .086, -.004)])
nod = tilted((0, 1.48, 0), ((0, 0, 1), -7), ((1, 0, 0), 3))


def head_straw(m):
    """Un sacco di tela imbottito, legato al collo e cucito al posto del viso; dentro un occhio c'è ancora
    qualcosa. Il cappello nero è floscio e storto, e la paglia scappa da tutte le parti."""
    rng = np.random.default_rng(3)
    n = 14
    lumps = lambda r: np.array([(1 + .055 * np.sin(k * 2.3 + r * 1.7), 1, 1 + .045 * np.cos(k * 1.9 - r)) for k in range(n)])
    rows = [nod(ring((0, y, cz), rx, rz, n, 180) * lumps(r)) for r, (y, rx, rz, cz) in enumerate(SACK)]
    # Il collare del sacco, sotto la legatura.
    for y, r, wave in ((1.440, .118, .10), (1.405, .150, .14)):
        rows.append(np.array([(p[0] * (1 + wave * np.cos(k * 2.4)), p[1] + .012 * np.sin(k * 3.1), p[2] * (1 + wave * np.cos(k * 2.4))) for k, p in enumerate(ring((0, y, -.006), r, r, n, 180))]))
    m.sheet("sack", rows, lambda r, c: HEAD if r < 6 else {"head": .5, "neck": .5}, True, density=2.0, paint="sackface")
    for k in range(1):
        loop(m, "twine", nod((0, 1.462, -.004)), (.088, .006, 0), (0, .004, .094), .012, lambda p: HEAD, "twine", 10, 4)
    # La paglia dal collo e da sotto il cappello.
    for y, r, size, tilt, count in ((1.415, .120, (.10, .14, .08), .55, 11), (1.735, .136, (.13, .09, .16, .11), .75, 17)):
        a = [(k + rng.uniform(-.3, .3)) * 2 * np.pi / count for k in range(count)]
        a = [q for q in a if y < 1.6 or abs((q + np.pi) % (2 * np.pi) - np.pi) > .42]
        out = [np.array((np.sin(q), 0, np.cos(q))) for q in a]
        straw(m, [nod(np.array((0, y, 0)) + o * r) for o in out], [o * tilt + (rng.uniform(-.25, .25), -1, rng.uniform(-.25, .25)) for o in out], size, .017, lambda k: HEAD, "straw", .05)
    # Il cappello: un cilindro ammaccato, calcato all'indietro. Il coperchio è saltato e la paglia esplode.
    n = 14
    a = np.arange(n) * 2 * np.pi / n + np.pi
    set_ = tilted((0, 1.75, 0), ((0, 0, 1), 9), ((1, 0, 0), -12))

    def brim(r, y, droop):
        tear = np.where(np.isin(np.arange(n), (3, 4)), .82, 1.0) if r > .2 else 1
        p = np.stack([r * tear * np.sin(a), y - droop * (np.sin(a) ** 2 * 1.1 + .55 * (np.cos(a) < -.3)) + droop * .28 * np.sin(np.arange(n) * 2.7), r * tear * 1.05 * np.cos(a) - .006], 1)
        return set_(p)

    m.sheet("brim", [brim(.136, 1.768, 0), brim(.205, 1.764, .026), brim(.268, 1.746, .072)], lambda r, c: HEAD, True, paint="felt")
    m.sheet("under", [brim(.268, 1.746, .072), brim(.264, 1.734, .072), brim(.100, 1.752, 0)], lambda r, c: HEAD, True, density=.7, paint="felt", settled=True)
    # La canna: si piega a metà, come una fisarmonica.
    lean_ = lambda y, r, x, z, slant=0.0, rag=0.0: set_(np.array([(r * np.sin(q) + x, y + slant * np.sin(q) + rag * np.sin(k * 2.9), r * 1.04 * np.cos(q) + z) for k, q in enumerate(a)]))
    tall = [(1.750, .143, 0, -.006), (1.836, .136, .002, -.010), (1.872, .126, .010, -.014, .012), (1.888, .138, .016, -.018, .018), (1.950, .134, .032, -.030, .022), (2.008, .142, .046, -.044, .030, .016), (2.000, .128, .046, -.044, .030, .016), (1.950, .118, .034, -.032, .020)]
    m.sheet("crown", [lean_(*r) for r in tall], lambda r, c: HEAD, True, True, density=1.0, paint="felt", settled=True)
    # Il coperchio, attaccato per un pezzo solo, dietro: sta su come quello di una scatoletta.
    along_ = np.array((.30, .82, -.48))
    across_ = np.array((.94, -.34, .0))
    up_ = np.cross(across_, along_)
    disk = lambda r, y: set_([np.array((.070, 2.000, -.176)) + along_ * (.128 + r * np.cos(q)) + across_ * r * np.sin(q) + up_ * y for q in a[::2]])
    m.sheet("lid", [disk(.003, .010), disk(.134, .007), disk(.134, -.007), disk(.003, -.010)], lambda r, c: HEAD, True, density=.9, paint="felt")
    # La paglia che esce dal cappello.
    turn = [(k + rng.uniform(-.3, .3)) * 2 * np.pi / 15 for k in range(15)]
    out = [np.array((np.sin(q), 0, np.cos(q))) for q in turn]
    straw(m, [set_(np.array((.040, 1.965, -.036)) + o * .080 * (.5 + .5 * (k % 2))) for k, o in enumerate(out)], [set_(o * (.30 + .45 * (k % 2)) + (.10, 1, -.10)) - set_((0, 0, 0)) for k, o in enumerate(out)], (.20, .15, .24, .17), .020, lambda k: HEAD, "straw", .10)
    loop(m, "twine", set_((0, 1.786, -.008)), (.146, 0, 0), (0, 0, .150), .012, lambda p: HEAD, "twine", 12, 4)
    # Due spighe infilate nello spago.
    for deg, up, long in ((-58, 62, .24), (-80, 46, .20)):
        q, u = np.radians(deg), np.radians(up)
        d = np.array((np.sin(q) * np.cos(u), np.sin(u), np.cos(q) * np.cos(u)))
        root = np.array((.144 * np.sin(q), 1.780, .144 * np.cos(q)))
        snake(m, "ear", set_([root, root + d * long * .66, root + d * long * .84 + (0, -.006, 0), root + d * long + (0, -.020, 0)]), [.0045, .006, .016, .002], 4, lambda k: HEAD, "ear", density=1.6)


def hands_straw(m):
    """A sinistra un guanto da lavoro imbottito, legato con lo spago; a destra la mano non c'è più: ci hanno
    legato un rastrello. La paglia scoppia dai polsi."""
    rng = np.random.default_rng(9)
    for side in "LR":
        f = tm.sided(side)
        fore, w = {"fore" + side: 1}, {"hand" + side: 1}
        elbow = lambda d: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        tm.cuffed(m, "ragcuff", side, [(.306, .070, .074), (.318, .084, .088), (.380, .080, .084), (.408, .064, .068), (.440, .078, .082), (.452, .064, .068), (.452, .040, .044)], elbow, "burlap", 1.2)
        # Il polso, sotto la paglia: se no con la manica di un altro set resta un vuoto.
        tm.cuffed(m, "wrist", side, [(.436, .058, .062), (.500, .044, .054), (.538, .034, .048)], lambda d: fore, "burlap")
        loop(m, "twine", f(tm.along(.408)), f(INWARD * .068), (0, 0, .072), .012, lambda p: fore, "twine", 8, 4)
        # La paglia: verso la mano e qualche filo all'indietro.
        across = INWARD
        for d, count, size, flare, wide in ((.436, 8, (.13, .10, .16, .09), .42, .019), (.322, 7, (.09, .12, .07), -.9, .018)):
            a = [(k + rng.uniform(-.3, .3)) * 2 * np.pi / count for k in range(count)]
            out = [across * np.cos(q) + np.array((0, 0, 1)) * np.sin(q) for q in a]
            straw(m, [f(tm.along(d) + o * .056 * (1.3 if flare < 0 else 1)) for o in out], [f(ARM * np.sign(flare) + o * abs(flare) + rng.uniform(-.14, .14, 3)) for o in out], size, wide, lambda k: fore, "straw", .04)
        if side == "L":
            tm.hand(m, side, 1.34, "workglove")
            loop(m, "twine", f(tm.along(UPPER + FORE + .012)), f(INWARD * .046), (0, 0, .062), .008, lambda p: w, "twine", 8, 4)
            straw(m, [f(tm.along(UPPER + FORE + .168) + INWARD * .056 + (0, 0, z)) for z in (-.030, -.004, .026)], [f(ARM + INWARD * (.5 + k * .2) + (0, 0, (k - 1) * .4)) for k in range(3)], (.07, .10, .06), .014, lambda k: w, "straw")
            continue
        # Il rastrello: il manico nella paglia, la traversa e quattro denti curvi.
        base = tm.along(UPPER + FORE - .05)
        neck = tm.along(UPPER + FORE + .055)
        snake(m, "haft", [f(base), f(tm.along(UPPER + FORE)), f(neck)], [.024, .022, .020], 6, lambda k: w if k else fore, "handle")
        bar = [neck + (0, 0, z) for z in (-.078, -.030, .030, .078)]
        snake(m, "bar", [f(p) for p in bar], [.013, .016, .016, .013], 5, lambda k: w, "iron", front=f(ARM))
        for k, z in enumerate((-.070, -.024, .024, .070)):
            root = neck + (0, 0, z)
            long = (.150, .165, .118, .155)[k]
            path = [root, root + ARM * long * .5 + (0, 0, z * .30) - INWARD * .012, root + ARM * long * .88 + (0, 0, z * .55) + INWARD * .012, root + ARM * long + (0, 0, z * .5) + INWARD * .060]
            snake(m, "tine", [f(p) for p in path], [.011, .010, .008, .0015], 4, lambda q: w, "iron", density=1.3)
        for d in (-.008, .024):
            loop(m, "twine", f(tm.along(UPPER + FORE + d)), f(INWARD * .030), (0, 0, .032), .012, lambda p: w, "twine", 6, 4)


def crow(m, at, turn, weights):
    """Un corvo posato, che guarda dove guarda lui: corpo, testa, becco, ali chiuse, coda, zampe."""
    r = axis_rot((0, 1, 0), turn)
    at = np.asarray(at, float)
    f = lambda p: at + r @ np.asarray(p, float)
    w = lambda k: weights
    snake(m, "crow", [f(p) for p in ((0, .040, -.120), (0, .062, -.070), (0, .086, -.010), (0, .118, .040), (0, .150, .058))], [(.018, .014), (.040, .034), (.052, .046), (.044, .042), (.028, .028)], 7, w, "crowbody", front=(0, 1, 0), density=1.6)
    snake(m, "crow", [f(p) for p in ((0, .142, .046), (0, .164, .060), (0, .174, .084), (0, .170, .108))], [.024, .034, .033, .018], 6, w, "crowhead", front=(0, 1, 0), density=2.0)
    snake(m, "crow", [f(p) for p in ((0, .168, .104), (0, .164, .140), (0, .150, .172))], [(.015, .015), (.010, .012), (.002, .002)], 5, w, "crowbeak", front=(0, 1, 0), density=1.6)
    for s in (1, -1):
        plate(m, "wing", f((.040 * s, .122, .030)), r @ np.array((.10 * s, -.42, -1)), r @ np.array((s, .5, 0)), .205, .040, w(0) and (lambda t: weights), "crowwing", lift=.004, both=True, crease=.16)
        snake(m, "leg", [f((.020 * s, .050, .000)), f((.022 * s, .006, .006)), f((.024 * s, -.002, .038))], [.007, .005, .003], 4, w, "crowbeak")
    plate(m, "wing", f((0, .062, -.085)), r @ np.array((0, -.34, -1)), r @ np.array((0, 1, 0)), .125, .030, lambda t: weights, "crowwing", both=True)


RAGS = (34, 52, 72, 94, 118, 144)
COLLAR = Shoulders([(1.440, .112, .100, -.006), (1.408, .196, .126, -.006), (1.352, .246, .146, -.008), (1.285, .252, .162, -.012)], .55)


def dress_straw(m):
    """La giacca di qualcuno più grosso, rattoppata, legata in vita con la corda; la paglia esce da ogni
    strappo. Sulla schiena ha ancora il braccio del palo, col corvo che ci si è posato."""
    rng = np.random.default_rng(17)
    tm.legs(m, CLOSED_THIGH)
    for side in "LR":
        tm.sleeve(m, side, [(-.030, .046, .064), (.012, .082, .092), (.080, .088, .094), (.170, .078, .084), (.240, .074, .080), (.268, .080, .084), (.30, .068, .070), (.38, .064, .066), (.440, .064, .066)], "jackarm")
        # La paglia dallo strappo del gomito e dalla cucitura della spalla.
        f = tm.sided(side)
        for d, count, size, w in ((.262, 6, (.10, .13, .08), {"arm" + side: .5, "fore" + side: .5}), (.010, 8, (.10, .14, .12, .08), {"arm" + side: .7, "chest": .3})):
            turn = [np.radians(-70 + 140 * (k + .5) / count + rng.uniform(-10, 10)) for k in range(count)]
            out = [-INWARD * np.cos(q) + np.array((0, 0, 1)) * np.sin(q) for q in turn]
            straw(m, [f(tm.along(d) + o * .076) for o in out], [f(o + ARM * rng.uniform(-.1, .8) + (0, rng.uniform(-.2, .3), 0)) for o in out], size, .016, lambda k, w=w: w, "straw", .12)
    shell(m, "jack", [(1.415, .090, .084, -.004), (1.360, .178, .120, 0), (1.260, .194, .146, .002), (1.150, .190, .148, .010), (1.060, .180, .140, .008), (1.005, .158, .124, .002), (.930, .176, .138, 0), (.880, .168, .132, 0)], "jack")
    torn = dict(L=(.02, .14, .00, .19, .05, .11), R=(.16, .03, .12, .00, .17, .04))
    skirt(m, "jack", RAGS, (.990, .905, .805, .700, .590, .480, .370), lambda y: .026 + .034 * smooth(.95, .35, y), lambda d, side: .345 + torn[side][RAGS.index(d)], "jackskirt", "blackcloth", "jackrim", .012)
    COLLAR.sheet(m, "mantle", 11, 30, "burlapyoke", "blackcloth")
    # La paglia: dal collo della giacca, dal petto, dall'orlo.
    spots = [(COLLAR.at(1.288, d, -.012), COLLAR.weights(COLLAR.at(1.288, d)[0])) for d in (36, 48, 60, 74, 88, 104, 256, 272, 286, 300, 312, 324)]
    straw(m, [p for (p, _), _ in spots], [np.array((away[0] * .35, -1, away[2] * .35)) + (rng.uniform(-.2, .2), 0, 0) for (_, away), _ in spots], (.12, .16, .09, .14), .018, lambda k: spots[k][1], "straw")
    straw(m, [(-.030 + .012 * k, 1.215 - .010 * k, .150) for k in range(6)], [(-.5 + .22 * k, -.5 + .18 * (k % 3), 1) for k in range(6)], (.10, .13, .08), .016, lambda k: {"chest": 1}, "straw", .25)
    for side in "LR":
        for d in (62, 80, 98, 118, 136):
            y = .500 + .05 * np.sin(d)
            p = skirt_at(y, d + (4 if side == "L" else -3), side, .036)
            away = (p * (1, 0, 1)) / np.linalg.norm(p * (1, 0, 1))
            w = hung(y, d, side)
            straw(m, [p, p + away * .004], [np.array((0, -1, 0)) + away * .16 + (rng.uniform(-.2, .2), 0, rng.uniform(-.1, .1)) for _ in range(2)], (.19, .14), .018, lambda k, w=w: w, "straw")
        # E dagli stivali.
        f = tm.sided(side)
        out = [np.array((np.sin(q), 0, np.cos(q))) for q in np.radians((20, 75, 130, 185, 240, 300))]
        straw(m, [f(np.array((.110, .350, -.002)) + o * .074) for o in out], [f(o * .55 + (0, 1, 0)) for o in out], (.09, .12, .07), .016, lambda k: {"shin" + side: 1}, "straw")
    # La corda in vita, col nodo e i capi.
    for y in (1.006, .978):
        loop(m, "cord", (0, y, .002), (.182, .006, 0), (0, 0, .150), .015, lambda p: {"hips": .6, "spine": .4}, "twine", 14, 4)
    # Il falcetto arrugginito, a sinistra.
    c = [skirt_at(.90, 100, "L", .118) * (1, 0, 1) + (0, y, z) for y, z in ((.985, .020), (.900, .012), (.815, .000))]
    w = hung(.86, 100, "L")
    snake(m, "haft", c, [.016, .018, .016], 6, lambda k: w, "handle")
    a = np.radians(np.linspace(-100, 118, 8))
    blade = [c[-1] + (0, -.105, 0) + np.array((.006, .112 * -np.sin(q), -.112 * np.cos(q) + .006)) * (1, 1, 1) for q in a[::1]]
    blade = [c[-1] + (.004, -.006, 0)] + [c[-1] + np.array((.004, -.110 + .110 * np.cos(q), -.115 * np.sin(q))) for q in np.radians((40, 85, 130, 175, 215, 250))]
    snake(m, "sickle", blade, [(.010, .012), (.004, .020), (.004, .024), (.004, .025), (.004, .022), (.003, .014), (.001, .002)], 4, lambda k: w, "iron", front=(0, 1, .1), density=1.4)
    # Il braccio del palo: spezzato dietro la schiena, sale verso destra, legato con la corda.
    hold = {"chest": 1}
    root, end = np.array((-.030, 1.318, -.196)), np.array((-.660, 1.452, -.236))
    way = (end - root) / np.linalg.norm(end - root)
    snake(m, "pole", [root - way * .035 + (0, .020, 0), root, root + way * .24, root + way * .46, end - way * .02, end], [(.006, .010), (.034, .034), (.037, .035), (.033, .034), (.034, .032), (.026, .026)], 6, lambda k: hold, "polewood", front=(0, 1, 0), density=1.1)
    for d in (.155, .185):
        loop(m, "cord", root + way * d + (0, 0, .010), np.cross(way, (0, 0, 1)) * .046, (0, 0, .050), .014, lambda p: hold, "twine", 8, 4)
    # La corda che lo lega alla spalla destra, passando sotto l'ascella.
    loop(m, "cord", (-.170, 1.300, -.040), (.030, .118, 0), (0, .010, .175), .011, lambda p: {"chest": .8, "armR": .2}, "twine", 12, 4)
    # Uno straccio e la paglia legati in cima.
    tip = root + way * .575
    out = [np.array((rng.uniform(-.5, .2), -1, rng.uniform(-.6, .6))) for _ in range(9)]
    straw(m, [tip + o * .020 for o in out], out, (.15, .20, .12, .17), .018, lambda k: hold, "straw")
    loop(m, "cord", tip, np.cross(way, (0, 0, 1)) * .042, (0, 0, .042), .011, lambda p: hold, "twine", 8, 4)
    for x, long, z in ((.0, .24, -.030), (.045, .17, .026)):
        plate(m, "strip", tip + way * -x + (0, -.02, z), (.10, -1, z * 3), (0, 0, np.sign(z)), long, .036, lambda t: hold, "burlap", lift=.03, both=True)
    crow(m, root + way * .400 + (0, .034, 0), 24, hold)


# --- Il Campanaro ---------------------------------------------------------------------------------
BELL = [(1.930, .003), (1.928, .070), (1.912, .110), (1.882, .130), (1.872, .139), (1.858, .139), (1.850, .132), (1.750, .144), (1.655, .158), (1.640, .166), (1.626, .166), (1.614, .163), (1.560, .184), (1.522, .214), (1.500, .222), (1.490, .214), (1.500, .190), (1.560, .150), (1.660, .130)]
ring_out = tilted((0, 1.60, 0), ((0, 0, 1), 5), ((1, 0, 0), 5))


def head_bell(m):
    """Al posto della testa una campana crepata, col suo ceppo di legno e mezza ruota. Dalla crepa si vede
    che dentro qualcuno c'è."""
    cowl(m, "blackcloth", 1.44)
    n = 16
    rows = [ring_out(ring((0, y, .002), r, r, n, 180)) for y, r in BELL]
    m.sheet("bigbell", rows[:16], lambda r, c: HEAD, True, density=1.6, paint="bigbell")
    m.sheet("under", rows[15:], lambda r, c: HEAD, True, True, density=.6, paint="blackcloth", settled=True)
    # La corona della campana: quattro manici.
    for deg in (0, 90):
        q = np.radians(deg + 45)
        d = np.array((np.sin(q), 0, np.cos(q)))
        loop(m, "canon", ring_out((0, 1.937, .002)), ring_out(np.array((0, 1.6, 0)) + d * .062) - ring_out((0, 1.6, 0)), ring_out((0, 1.652, 0)) - ring_out((0, 1.6, 0)), .014, lambda p: HEAD, "bell", 10, 5)
    # Il ceppo: una trave storta con le staffe di ferro.
    beam = [(-.250, 1.990, .006), (-.238, 2.000, .006), (-.080, 2.016, .002), (.080, 2.016, .002), (.232, 1.998, .000), (.246, 1.990, .000)]
    snake(m, "stock", ring_out(beam), [(.030, .036), (.044, .046), (.046, .066), (.046, .066), (.044, .046), (.030, .036)], 4, lambda k: HEAD, "beam", front=(0, 1, 0), density=1.3)
    for x in (-.078, .078):
        g = [[(x + dx, 2.008 + y * 1.16, .002 + z) for y, z in ((.060, -.056), (.060, .056), (-.062, .056), (-.062, -.056))] for dx in (-.014, .014)]
        m.sheet("strap", [ring_out(np.array(r)) for r in g], lambda r, c: HEAD, True, density=1.4, paint="iron")
    for s in (1, -1):
        snake(m, "axle", ring_out([(s * .236, 1.994, .003), (s * .300, 1.992, .003), (s * .306, 1.992, .003)]), [.016, .015, .008], 6, lambda k: HEAD, "iron", front=(0, 1, 0))
    # Mezza ruota, spezzata: tre raggi e il cerchio dove scorreva la corda.
    hub = np.array((.278, 1.992, .003))
    at = lambda deg, r: hub + (0, r * np.cos(np.radians(deg)), r * np.sin(np.radians(deg)))
    arc = [at(d, .168) for d in np.linspace(-150, 46, 11)]
    snake(m, "wheel", ring_out(arc), [(.016, .010)] + [(.020, .016)] * 9 + [(.014, .008)], 4, lambda k: HEAD, "beam", front=(1, 0, 0), density=1.2)
    for d, r in ((-128, .165), (-66, .165), (-6, .165), (64, .090)):
        snake(m, "spoke", ring_out([at(d, .010), at(d, r * .6), at(d, r)]), [(.010, .012), (.009, .011), (.008, .010)], 4, lambda k: HEAD, "beam", front=(1, 0, 0))
    # Quello che resta della corda.
    rope = [at(-150, .170), at(-150, .170) + (0, -.080, -.004), at(-150, .170) + (.006, -.190, .004), at(-150, .170) + (.002, -.260, -.002)]
    snake(m, "ropeend", ring_out(rope), [.011, .012, .011, .012], 5, lambda k: HEAD, "bellrope")
    p = ring_out(rope[-1])
    snake(m, "ropeend", [p + (0, .016, 0), p, p - (0, .018, 0), p - (.006, .070, 0)], [.012, .022, .014, .024], 5, lambda k: HEAD, "bellrope")


def hands_bell(m):
    """La corda delle campane avvolta fino al gomito, e un bracciale di campanelle al polso."""
    for side in "LR":
        f = tm.sided(side)
        fore, w = {"fore" + side: 1}, {"hand" + side: 1}
        elbow = lambda d: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        rows = [(.300, .068, .072)]
        for k in range(4):
            d, r = .306 + .040 * k, .092 - .004 * k
            rows += [(d, r - .016, r - .012), (d + .020, r, r + .004)]
        rows += [(.470, .064, .068)]
        tm.cuffed(m, "coil", side, rows, elbow, "coils", 1.2)
        tm.cuffed(m, "bracer", side, [(.462, .066, .070), (.466, .076, .080), (.500, .072, .076), (.504, .060, .064), (.536, .050, .056)], elbow, "bronzeband", 1.4)
        tm.hand(m, side, 1.16, "blackglove")
        for k in range(4):
            q = np.radians(-105 + 70 * k)
            out = -INWARD * np.cos(q) + np.array((0, 0, 1)) * np.sin(q)
            big = .072 if k in (1, 2) else .058
            bell(m, f(tm.along(.480) + out * .072), f(ARM * .80 + out * .62), big, fore)
        # Il capo della corda che pende dal gomito.
        p = tm.along(.312) - INWARD * .084
        snake(m, "ropeend", [f(p), f(p + (.020, -.040, -.020)), f(p + (.022, -.130, -.034)), f(p + (.018, -.150, -.034)), f(p + (.020, -.200, -.040))], [.011, .012, .011, .019, .013], 5, lambda k: fore, "bellrope")


CAPE = Shoulders([(1.446, .112, .102, -.006), (1.414, .206, .134, -.008), (1.345, .272, .178, -.012), (1.235, .304, .212, -.018), (1.135, .330, .236, -.022)], .46)
TOLLS = (34, 50, 68, 88, 110, 134, 157, 180)


def dress_bell(m):
    """Mantella e tonaca allargate a campana, col bordo di bronzo; campane all'orlo e il batacchio al fianco."""
    tm.legs(m, CLOSED_THIGH)
    for side in "LR":
        tm.sleeve(m, side, tm.SLEEVE + [(.38, .062, .066), (.440, .064, .068)], "cassock")
    shell(m, "cassock", [(1.415, .090, .084, -.004), (1.350, .176, .116, 0), (1.240, .184, .136, .002), (1.110, .164, .128, .004), (1.010, .158, .126, .002), (.930, .178, .140, 0), (.880, .178, .138, 0)], "cassock")
    dips = dict(L=(.03, .00, .02, .00, .03, .01, .00, .02), R=(.00, .02, .00, .03, .00, .02, .01, .02))
    skirt(m, "cassock", TOLLS, (.990, .905, .800, .690, .580, .470, .370, .285), lambda y: .022 + .058 * smooth(.95, .30, y), lambda d, side: .275 + dips[side][TOLLS.index(d)], "cassockskirt", "blackcloth", "bronzerim")
    CAPE.sheet(m, "mantle", 15, 22, "cape", "blackcloth")
    # Il bordo di bronzo della mantella e le campanelle appese.
    ts = np.linspace(22, 338, 15)
    edge = [[CAPE.at(y, t, out)[0] for t in ts] for y, out in ((1.160, .004), (1.152, .012), (1.126, .012), (1.120, -.006))]
    m.sheet("capeband", edge, lambda r, c: CAPE.weights(edge[r][c]), False, False, density=1.3, paint="bronzeband")
    for deg in (40, 62, 86, 112, 136):
        for s in (1, -1):
            if deg == 136 and s == 1:
                continue
            flip = np.array((s, 1, 1))
            p, away = CAPE.at(1.130, deg, .002)
            bell(m, p * flip, (np.array((0, -1, 0)) + away * .14) * flip, .070, CAPE.weights(p * flip))
    # Il collare: una fascia di bronzo battuto che poggia sulle spalle.
    rows = [[CAPE.at(y, t, out)[0] for t in np.linspace(40, 320, 11)] for y, out in ((1.436, .004), (1.428, .016), (1.386, .016), (1.376, .002))]
    m.sheet("gorget", rows, lambda r, c: CAPE.weights(rows[r][c]), False, False, density=1.3, paint="bronzeplate")
    # Le campane dell'orlo: più grandi dietro.
    for side in "LR":
        for deg, high in ((70, .092), (92, .100), (114, .108), (138, .100)):
            y = .300
            p = skirt_at(y, deg, side, .076)
            bell(m, p, (0, -1, 0), high, hung(y, deg, side), 6, "rimbell", True)
    # La cintura di corda, e il batacchio.
    for y in (1.010, .986):
        loop(m, "cord", (0, y, .002), (.180, 0, 0), (0, 0, .148), .013, lambda p: {"hips": .6, "spine": .4}, "bellrope", 14, 4)
    w = hung(.84, 94, "R")
    x = skirt_at(.80, 94, "R", .086)
    rod = [x * (1, 0, 1) + (0, y, 0) for y in (.985, .900, .760, .640, .600, .556, .510, .470, .430)]
    snake(m, "clapper", rod, [.012, .015, .018, .024, .044, .056, .050, .026, .016], 7, lambda k: w, "iron", density=1.3)
    loop(m, "clapper", x * (1, 0, 1) + (0, 1.004, 0), (.004, .030, 0), (0, 0, .026), .009, lambda p: w, "iron", 9, 4)


# --- Il Erede senza regno ----------------------------------------------------------------------------
slip = tilted((0, 1.70, 0), ((0, 0, 1), -9), ((1, 0, 0), -3))
slip_back = tilted((0, 1.70, 0), ((1, 0, 0), 3), ((0, 0, 1), 9))


def head_heir(m):
    """Il viso di sempre, chiunque sia: la corona è rotta e gli sta storta sulla fronte. Sotto, un velo da lutto
    che scende sulle spalle. A destra le punte sono spezzate, e resta una pietra sola."""
    tm.face(m)
    # Il velo: esce da sotto la corona, incornicia il viso e cade dietro in pieghe larghe.
    n = 17
    ts = np.radians(np.linspace(46, 314, n))
    levels = [(1.735, .094, .108, -.008), (1.660, .112, .126, -.014), (1.560, .124, .142, -.024), (1.470, .164, .166, -.030), (1.390, .200, .188, -.038), (1.315, .212, .200, -.044)]
    torn = np.array((.03, 0, .01, .05, .01, 0, .02, .00, .07, .01, 0, .03, 0, .01, .06, .01, .02))

    def drape(k, out=0.0):
        y, rx, rz, cz = levels[k]
        wave = 1 + .055 * np.cos(np.arange(n) * np.pi * .5) * smooth(1.68, 1.42, y)
        return np.stack([(rx - out) * wave * np.sin(ts), y + torn * (k == 5), cz + (rz - out) * wave * np.cos(ts)], 1)

    weigh = lambda k, c: HEAD if k < 4 else {"head": .7, "neck": .3}
    m.sheet("veil", [drape(k) for k in range(6)], weigh, False, False, density=1.4, paint="mourning")
    m.sheet("veilin", [drape(k, .012) for k in range(6)], weigh, False, True, density=.6, paint="blackcloth")
    m.sheet("cap", [ring((0, y, -.010), rx, rx * 1.12, 10, 180) for y, rx in ((1.786, .004), (1.778, .052), (1.752, .088), (1.700, .104), (1.672, .106))], lambda r, c: HEAD, True, density=1.0, paint="mourning")
    # La corona: una fascia, larga in cima, con un pezzo che manca dietro a destra.
    a = np.linspace(-118, 222, 17)
    band = [(1.662, .121, .137), (1.716, .128, .144), (1.762, .139, .155)]
    spot = lambda y, rx, rz, d: np.array((rx * np.sin(np.radians(d)), y, -.006 + rz * np.cos(np.radians(d))))
    broke = np.where(np.arange(17) == 0, .028, np.where(np.arange(17) == 16, -.020, 0))
    out = [slip([spot(y - broke[c] * (r > 1), rx, rz, d) for c, d in enumerate(a)]) for r, (y, rx, rz) in enumerate(band)]
    inn = [slip([spot(y - broke[c] * (r > 1), rx - .013, rz - .013, d) for c, d in enumerate(a)]) for r, (y, rx, rz) in enumerate(band)]
    slab(m, "crown", out, inn, lambda r, c: HEAD, "crownband", "golddark", "goldrim", density=2.0)
    # Le punte: alte davanti e a sinistra, mozze a destra.
    for d, high, bent in ((0, .240, 0), (36, .165, 0), (72, .225, 0), (108, .150, 4), (144, .210, 0), (180, .140, 0), (212, .095, 0), (-36, .150, 0), (-70, .062, 0), (-104, .120, -58)):
        whole = high > .1
        base = spot(1.756, .138, .154, d)
        away = np.array((np.sin(np.radians(d)), 0, np.cos(np.radians(d))))
        side = np.array((away[2], 0, -away[0]))
        turn = axis_rot(side, bent) if bent else np.eye(3)
        up = turn @ (np.array((0, 1, 0)) + away * .16)
        up /= np.linalg.norm(up)
        flat = turn @ away
        shape = [(0, .024), (.22, .017), (.42, .013), (.60, .030), (.74, .016), (1, .002)] if whole and high > .13 else [(0, .024), (.5, .014), (.9, .010), (1, .003)]
        grid = lambda o: [slip([base + up * high * s - side * w, base + up * high * s * (1.0 if whole or s < .9 else 1.25) + flat * (.010 * o), base + up * high * s + side * w]) for s, w in shape]
        front, back = np.array(grid(1)), np.array(grid(-1))
        m.sheet("spike", front, lambda r, c: HEAD, False, True, density=1.8, paint="gold")
        m.sheet("spike", back, lambda r, c: HEAD, False, False, density=1.4, paint="golddark" if not whole else "gold")
        if high > .2:
            rock(m, "pearl", slip(base + up * high * 1.04), np.array((.015, .015, .015)), HEAD, "gold", 3, .04)
    # La pietra davanti è ancora accesa; le altre sono buchi (dipinti).
    p, way = spot(1.712, .128, .144, 0), np.array((0, .05, 1))
    puck(m, "gem", slip(p), slip(p + way) - slip(p), .031, .016, HEAD, "crowngem", 6, .74, sunk=-.45, density=2.4)


def hands_heir(m):
    """A sinistra il guanto dell'incoronazione, oro e velluto nero; a destra la mano nuda, il pizzo a brandelli
    e l'ultimo anello."""
    f, fore, w = tm.sided("L"), {"foreL": 1}, {"handL": 1}
    elbow = lambda d, side="L": blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, {"fore" + side: 1})], d)
    tm.cuffed(m, "bracer", "L", [(.322, .070, .074), (.296, .118, .124), (.304, .124, .130), (.322, .116, .122), (.400, .084, .088), (.470, .068, .072), (.476, .074, .078), (.496, .074, .078), (.502, .062, .066), (.536, .054, .060)], elbow, "kingglove", 1.7, 10)
    tm.hand(m, "L", 1.20, "velvet")
    for d, wide, long in ((.000, .058, .062), (.046, .062, .060), (.088, .058, .052)):
        plate(m, "lame", tm.along(UPPER + FORE + d) - INWARD * .042, ARM + INWARD * .14, -INWARD, long, wide, lambda s: w, "gold", lift=.006, both=True, crease=.12)
    for k, z in enumerate((-.042, -.014, .014, .040)):
        root = tm.along(UPPER + FORE + .122) - INWARD * .016 + (0, 0, z)
        plate(m, "finger", root, ARM + INWARD * .85, -INWARD + ARM * .5, .078, .014, lambda s: w, "gold", both=True, crease=.22)
    f, fore, w = tm.sided("R"), {"foreR": 1}, {"handR": 1}
    # Il polsino di pizzo, strappato.
    low = .020 * np.array((0, 1.6, -.4, 1.2, .1, 2.0, -.6, .9, .2, 1.4))
    base = [(.392, .060, .064), (.402, .076, .080), (.450, .080, .084)]
    rows = [f(r) for r in tube(ARM, [(tm.along(d), a_, b) for d, a_, b in base], 10, 18)]
    last = tube(ARM, [(tm.along(.500), .094, .098)], 10, 18)[0] + np.outer(low, ARM)
    m.sheet("lace", np.array(rows + [f(last)]), lambda r, c: fore, True, True, density=1.6, paint="lace")
    m.sheet("lacein", np.array([rows[1] * 1.0, rows[2], f(last)]) - np.array([f(-INWARD * 0)]), lambda r, c: fore, True, False, density=.6, paint="ermineshade", settled=True)
    tm.cuffed(m, "wrist", "R", [(.400, .044, .050), (.470, .036, .046), (.535, .031, .046)], lambda d: fore, "kingskin")
    # La mano nuda: ogni dito per conto suo.
    palm = [(UPPER + FORE - .01, .028, .042, 0), (UPPER + FORE + .040, .028, .050, 0), (UPPER + FORE + .088, .026, .052, .004), (UPPER + FORE + .106, .018, .046, .008), (UPPER + FORE + .108, .003, .004, .008)]
    g = tube(ARM, [(tm.along(d) + INWARD * b, x, y) for d, x, y, b in palm], 6, 30)
    m.sheet("handR", [[f(p) for p in r] for r in g], lambda r, c: w, True, True, density=1.6, paint="kingskin")
    for k, z in enumerate((-.037, -.012, .013, .036)):
        long = (.080, .098, .102, .086)[k]
        root = tm.along(UPPER + FORE + .098) + (0, 0, z)
        path = [root + ARM * long * t + INWARD * .050 * t * t for t in (0, .40, .75, 1)]
        snake(m, "digit", [f(p) for p in path], [.0120, .0125, .0105, .005], 5, lambda q: w, "kingskin", density=1.5)
        if k == 2:
            loop(m, "ring", f(path[1]), f(INWARD * .0145), (0, 0, .0145), .0055, lambda p: w, "gold", 7, 4)
            rock(m, "stone", f(path[1] - INWARD * .020), np.array((.012, .012, .012)), w, "gold", 8, .1)
    way = ARM * .75 + np.array((0, 0, .60)) + INWARD * .35
    root = tm.along(UPPER + FORE + .016) + (0, 0, .034)
    snake(m, "thumbR", [f(root + way * t) for t in (0, .042, .080, .100)], [.015, .015, .012, .005], 5, lambda q: w, "kingskin", density=1.5)


FURS = Shoulders([(1.452, .124, .118, -.010), (1.424, .218, .126, -.008), (1.372, .290, .146, -.010), (1.300, .316, .170, -.014), (1.236, .308, .230, -.028)], .72)
TRAIN = (34, 50, 66, 85, 108, 133, 157, 180)


def dress_heir(m):
    """Il manto dell'incoronazione, consumato fino alla trama, col collo di pelliccia; la catena senza
    medaglia, il fodero vuoto, e sulla schiena lo stendardo che non segue più nessuno."""
    rng = np.random.default_rng(29)
    tm.legs(m, CLOSED_THIGH)
    for side in "LR":
        tm.sleeve(m, side, [(-.030, .046, .064), (.012, .084, .092), (.075, .096, .102), (.150, .090, .096), (.215, .074, .078), (.240, .066, .070), (.30, .064, .068), (.38, .062, .066), (.440, .062, .066)], "doublet")
    shell(m, "doublet", [(1.415, .090, .084, -.004), (1.350, .176, .116, 0), (1.240, .182, .136, .002), (1.110, .160, .126, .004), (1.010, .156, .124, .002), (.930, .174, .136, 0), (.880, .174, .134, 0)], "doublet")
    dips = dict(L=(.02, .00, .07, .00, .10, .02, .05, .00), R=(.00, .09, .01, .06, .00, .12, .02, .00))
    grids = skirt(m, "train", TRAIN, (.990, .905, .800, .690, .580, .470, .350, .225), lambda y: .026 + .044 * smooth(.95, .30, y), lambda d, side: .222 + dips[side][TRAIN.index(d)], "royal", "robelining", "goldtrim")
    # La pelliccia lungo i bordi davanti del manto.
    for side in "LR":
        ys = np.linspace(.985, .300, 8)
        path = [skirt_at(y, 52, side, .044 + .044 * smooth(.95, .30, y)) for y in ys]
        fat = [(.027 + .007 * (k % 2), .008) for k in range(8)]
        s = 1 if side == "L" else -1
        snake(m, "rimfur", path, fat[:-1] + [(.014, .008)], 5, lambda k, y=ys, q=side: hung(y[k], 52, q), "ermine", front=(s * .6, 0, .8), density=1.2)
    FURS.sheet(m, "mantle", 15, 20, "ermine", "ermineshade")
    # Il pelo: due giri di ciuffi larghi, a scaletta.
    for y, count, long, wide, lift in ((1.330, 16, .120, .040, .030), (1.250, 18, .130, .042, .016)):
        for k in range(count):
            deg = 22 + (k + rng.uniform(.25, .75)) * 316 / count
            if y < 1.3 and 150 < deg < 205:
                continue   # lì cade la sciarpa
            p, away = FURS.at(y, deg, .006)
            below, _ = FURS.at(y - .05, deg, .010)
            w = FURS.weights(p)
            plate(m, "tuft", p, below - p if y > 1.3 else np.array((0, -1, 0)) + away * .10, away, long * rng.uniform(.8, 1.2) * (.85 if 140 < deg < 220 else 1), wide, lambda s, w=w: w, "erminetuft", lift=lift * (.2 if 140 < deg < 220 else 1), twist=rng.uniform(-14, 14), density=1.0)
    # La catena: maglie grosse da spalla a spalla, e in fondo l'anello vuoto.
    path = np.array([(.205 * np.sin(q), 1.318 - .150 * np.cos(q) ** 2 * (np.cos(q) > 0), .176 + .022 * np.cos(q)) for q in np.linspace(-1.5, 1.5, 12)])
    for k, (p, q) in enumerate(zip(path, path[1:])):
        along = (q - p) * .62
        across = np.cross(along / np.linalg.norm(along), (0, 0, 1)) * .017 if k % 2 else np.array((0, 0, .015))
        loop(m, "link", (p + q) / 2 + (0, 0, .012), along, across, .0062, lambda _p: {"chest": 1}, "gold", 7, 3, 1.4)
    loop(m, "link", (0, 1.120, .206), (.040, 0, 0), (0, .044, 0), .010, lambda p: {"chest": .7, "spine": .3}, "gold", 12, 4, 1.4)
    # La cintura e il fodero vuoto, a sinistra.
    m.sheet("belt", [ring((0, y, .002), rx, rz, 12, 15) for y, rx, rz in ((1.012, .176, .142), (.962, .186, .150))], lambda r, c: {"hips": .6, "spine": .4}, True, paint="kingbelt", density=1.4)
    w = hung(.84, 104, "L")
    x = skirt_at(.80, 104, "L", .112) * (1, 0, 1)
    sheath = [x + (0, y, z) for y, z in ((1.000, .070), (.985, .062), (.940, .040), (.780, -.040), (.620, -.120), (.560, -.150), (.545, -.157))]
    snake(m, "sheath", sheath, [(.012, .030), (.018, .040), (.014, .032), (.013, .029), (.011, .025), (.014, .026), (.004, .010)], 6, lambda k: w, "sheath", front=(0, .45, .9), density=1.4)
    # Lo stendardo: l'asta dietro la spalla destra, il ferro in cima e quello che resta della stoffa.
    hold = {"chest": .55, "spine": .45}
    foot, top = np.array((-.150, .960, -.200)), np.array((-.330, 2.240, -.330))
    up = (top - foot) / np.linalg.norm(top - foot)
    snake(m, "staff", [foot, foot + up * .40, foot + up * .85, top], [.016, .016, .015, .013], 6, lambda k: hold, "staff")
    snake(m, "finial", [top - up * .012, top, top + up * .030, top + up * .070, top + up * .150], [(.014, .014), (.022, .022), (.010, .010), (.034, .008), (.002, .002)], 6, lambda k: hold, "gold", front=(0, 0, 1), density=1.6)
    for d in (.340, .52):
        loop(m, "cord", foot + up * d, np.cross(up, (0, 0, 1)) * .024, (0, 0, .026), .008, lambda p: hold, "gold", 8, 4)
    drop = np.array((0, .030, .090, .150, .235, .300))
    away = np.array((0, .055, .120, .170, .215, .235))
    fold = np.array((0, .034, -.026, .036, -.020, .020))
    ends = np.array((0, .10, -.04, .13, .02, .20))
    cloth = []
    for k, t in enumerate((0, .25, .5, .75, 1)):
        p0 = top - up * (.030 + .470 * t)
        cloth.append([p0 + np.array((-away[c] * (1 - .30 * t), -drop[c] * (1 - .35 * t) + ends[c] * (k == 4), -.030 * (c > 0) + fold[c] * (.7 + .5 * t) - away[c] * .25)) for c in range(6)])
    for flip in (False, True):
        m.sheet("flag", np.array(cloth), lambda r, c: hold, False, flip, density=1.3, paint="flag")


# --- Il tessuto: Spaventapasseri -----------------------------------------------------------------
def weave(p, size=.010):
    """La trama grossa della tela di sacco."""
    a = np.arctan2(p[:, 0], p[:, 2]) * .13 / size
    y = p[:, 1] / size
    return .5 * (np.abs(np.mod(a, 1) - .5) < .26) + .5 * (np.abs(np.mod(y, 1) - .5) < .26)


def paint_sackface(t):
    p = t["p"]
    q = tilted((0, 1.48, 0), ((1, 0, 0), -3), ((0, 0, 1), 7))(p)
    x, y, z = q[:, 0], q[:, 1], q[:, 2]
    out = shade(t, BURLAP, .34 + t["lit"] * .60 + (weave(p) - .5) * .20 + folds(p, np.array((9, 5, 9)), 801) * .40)
    dirt = noise(p * (8, 5, 8), 803) + .30 * smooth(1.56, 1.44, y) > .70
    out = np.where(dirt[:, None], shade(t, BURLAP, .18 + t["lit"] * .50 + (weave(p) - .5) * .14), out)
    front = z > 0
    # La cucitura in mezzo alla fronte.
    seam = front & (np.abs(x + .030) < .0035) & (y > 1.672)
    tick = front & (np.abs(x + .030) < .015) & (y > 1.672) & (np.abs(np.mod(y / .022, 1) - .5) < .14)
    out = line(BLACK[0], out, seam | tick, .9)
    # A destra una croce di filo; a sinistra un buco strappato, con una luce in fondo.
    for s in (1, -1):
        cross = front & (np.abs((x + .056) * s - (y - 1.662)) < .0065) & (np.abs(x + .056) < .030)
        out = line(BLACK[0], out, cross)
    r = np.hypot((x - .056) / .036, (y - 1.660) / .029) + (noise(p * 70, 805) - .5) * .5
    out = line(BURLAP[4], out, front & (r < 1.16), .5)
    out = line(BLACK[0], out, front & (r < .98))
    out = line(STRAWEYE, out, front & (np.hypot(x - .054, y - 1.658) < .0095))
    # La bocca: un taglio largo e storto, tenuto chiuso da punti grossi.
    curve = 1.578 + 2.6 * (x - .010) ** 2 + .10 * x
    mouth = front & (np.abs(x - .004) < .092)
    out = line(BLACK[0], out, mouth & (np.abs(y - curve) < .0075))
    out = line(BLACK[1], out, mouth & (np.abs(y - curve) < .023) & (np.abs(np.mod(x / .024, 1) - .5) < .15), .95)
    return out


def paint_straw(t):
    return shade(t, STRAW, .36 + t["lit"] * .52 + .46 * (one(t, 811) - .5) + .22 * t["v"])


def paint_ear(t):
    grain = np.abs(np.mod(t["v"] * 22 + np.abs(t["u"] - .5) * 3, 1) - .5) < .22
    return shade(t, STRAW, .30 + t["lit"] * .55 + .25 * grain)


def paint_felt(t):
    p = t["p"]
    v = .20 + t["lit"] * .62 + folds(p, np.array((9, 7, 9)), 813) * .50 - wear(t) * .30
    out = shade(t, FELT, v)
    # Scolorito dalla pioggia, e la polvere di paglia che ci resta attaccata.
    out = np.where((noise(p * (7, 7, 7), 815) > .64)[:, None], shade(t, JACKET, v + .02), out)
    dust = noise(p * 60, 817) > .92
    out = np.where(dust[:, None], shade(t, STRAW, .24 + t["lit"] * .4), out)
    if t["name"] == "brim":
        out = np.where((t["v"] > .93)[:, None], shade(t, JACKET, .46 + t["lit"] * .5), out)
    return out


def paint_burlap(t):
    p = t["p"]
    side = np.mod((t["u"] * t["w"]) / .011, 1), np.mod((t["v"] * t["h"]) / .011, 1)
    grid = .5 * (np.abs(side[0] - .5) < .26) + .5 * (np.abs(side[1] - .5) < .26)
    out = shade(t, BURLAP, .12 + t["lit"] * .56 + (grid - .5) * .22 + folds(p, np.array((8, 6, 8)), 821) * .45 - wear(t) * .2)
    return np.where((noise(p * 12, 823) > .66)[:, None], shade(t, BURLAP, .04 + t["lit"] * .36), out)


def paint_jack(t):
    """La giacca: toppe di sacco e di panno cucite a punti lunghi, macchie di pioggia."""
    p, y = t["p"], t["p"][:, 1]
    low = y.mean() < .95
    f = folds(p, np.array((8, 1.5, 8)) if low else np.array((7, 5, 7)), 831)
    v = .20 + t["lit"] * .64 + f * .60 - wear(t) * .26
    out = shade(t, JACKET, v)
    side = noise(p * (6.5, 4.5, 6.5), 833)
    patch = side > .635
    edge = np.abs(side - .635) < .016
    other = noise(p * (2.3, 1.7, 2.3), 835) > .5
    out = np.where((patch & other)[:, None], shade(t, BURLAP, v - .06 + (weave(p) - .5) * .16), out)
    out = np.where((patch & ~other)[:, None], shade(t, FELT, v + .06), out)
    beat = np.mod((p[:, 0] + p[:, 1] * 1.3 + p[:, 2]) / .030, 1)
    out = line(BLACK[0], out, edge, .75)
    out = np.where(((np.abs(side - .635) < .045) & (np.abs(beat - .5) < .13))[:, None], shade(t, STRAW, .34 + t["lit"] * .4), out)
    if t["name"] == "jack":
        out = line(BLACK[0], out, (p[:, 2] > 0) & (np.abs(p[:, 0] - .012) < .005), .8)
        for k in range(3):
            out = line(WOOD[4], out, (p[:, 2] > 0) & (np.hypot(p[:, 0] - .034, y - 1.310 + k * .088) < .013) & (k != 1))
    mud = smooth(.62, .34, y) + (noise(p * 12, 837) - .5) * .9 > .66
    return np.where(mud[:, None], shade(t, JACKET, .06 + t["lit"] * .36), out)


def paint_iron(t):
    p = t["p"]
    out = shade(t, IRON, .16 + t["lit"] * .74 + (noise(p * 26, 841) - .5) * .34)
    return np.where((noise(p * 14, 843) > .60)[:, None], shade(t, IRON, .04 + t["lit"] * .46), out)


def paint_wooden(scale, seed):
    def go(t):
        grain = noise(np.stack([t["u"] * 9, t["v"] * t["h"] * 7, t["p"][:, 0] * 3], 1), seed)
        out = shade(t, scale, .16 + t["lit"] * .62 + (grain - .5) * .62)
        crack = np.abs(noise(np.stack([t["u"] * 5, t["v"] * t["h"] * 2.2, np.zeros(len(grain))], 1), seed + 1) - .5) < .022
        return line(scale[0], out, crack, .8)
    return go


def paint_twist(scale, pitch=.022):
    """Corda ritorta."""
    def go(t):
        k = np.mod(t["v"] * t["h"] / pitch + t["u"] * 1.0, 1)
        if t["w"] > t["h"]:
            k = np.mod(t["u"] * t["w"] / pitch + t["v"], 1)
        return line(scale[0], shade(t, scale, .18 + t["lit"] * .50 + .34 * k), k < .16, .6)
    return go


def paint_crowbody(t):
    sheen = noise(t["p"] * 46, 851)
    return shade(t, CROW, .14 + t["lit"] * .56 + (sheen - .5) * .5)


def paint_crowhead(t):
    out = paint_crowbody(t)
    eye = (np.abs(t["v"] - .60) < .05) & ((np.abs(t["u"] - .25) < .035) | (np.abs(t["u"] - .75) < .035))
    return line(ERMINE[4], out, eye)


def paint_crowwing(t):
    bars = np.mod(t["v"] * 4 + np.abs(t["u"] - .5) * 1.2, 1)
    return line(CROW[0], shade(t, CROW, .20 + t["lit"] * .55 + .2 * bars), bars < .14, .7)


# --- Il tessuto: Campanaro -----------------------------------------------------------------------
def paint_bronze(t):
    """Bronzo vecchio: quasi nero negli incavi, lucido dove lo toccano."""
    p = t["p"]
    out = shade(t, BRONZE, .11 + t["lit"] * .76 + (noise(p * 22, 861) - .5) * .20 - wear(t) * .26)
    black = noise(p * (9, 5, 9), 863) + (1 - t["dark"]) * .5 > .66
    return np.where(black[:, None], shade(t, BRONZE, .04 + t["lit"] * .36), out)


def paint_bell_small(t):
    out = paint_bronze(t)
    v = t["v"]
    out = line(BRONZE[0], out, np.abs(v - .34) < .03, .7)
    out = np.where(((v > .60) & (v < .72))[:, None], shade(t, BRONZE, .58 + t["lit"] * .5), out)
    return np.where((v > .76)[:, None], shade(t, BLACK, .1 + t["lit"] * .2), out)


def paint_bigbell(t):
    p = tilted((0, 1.60, 0), ((1, 0, 0), -5), ((0, 0, 1), -5))(t["p"])
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    a = np.degrees(np.arctan2(x, z))
    out = paint_bronze(t)
    # Colature scure sotto i cordoni, e l'orlo consumato dal batacchio.
    drip = (noise(np.stack([a * .16, y * 2.2, np.zeros(len(a))], 1), 865) > .60) & (y < 1.842)
    out = np.where(drip[:, None], shade(t, BRONZE, .06 + t["lit"] * .44), out)
    out = np.where(((y < 1.524) & (y > 1.480) & (noise(p * 26, 866) > .34))[:, None], shade(t, BRONZE, .58 + t["lit"] * .5), out)
    # La scritta che gira attorno: lettere di nessuna lingua, in rilievo.
    cell = np.floor(a / 9.5)
    u, v = np.mod(a / 9.5, 1), (y - 1.800) / .040
    pick = lambda k: np.mod(np.abs(np.sin(cell * 12.9 + k * 78.2) * 43758.5), 1) > .42
    stem = ((np.abs(u - .30) < .11) & pick(1)) | ((np.abs(u - .70) < .11) & pick(2)) | ((np.abs(v - .82) < .16) & (u > .2) & (u < .8) & pick(3)) | ((np.abs(v - .18) < .16) & (u > .2) & (u < .8) & pick(4)) | ((np.abs(v - .5) < .14) & (u > .2) & (u < .8))
    text = stem & (v > 0) & (v < 1) & (np.abs(a) > 13)
    out = np.where(text[:, None], shade(t, BRONZE, .56 + t["lit"] * .5), out)
    for at in (1.865, 1.633):
        out = np.where((np.abs(y - at) < .006)[:, None], shade(t, BRONZE, .50 + t["lit"] * .5), out)
    # La crepa: dall'orlo in su, storta; all'altezza degli occhi si apre, e dentro c'è una luce.
    mid = .016 * np.sin(y * 46) + .010 * np.sin(y * 113 + 1) - .004
    wide = .0045 + .017 * np.exp(-((y - 1.690) / .034) ** 2) + .010 * smooth(1.57, 1.50, y)
    wide = wide * smooth(1.835, 1.775, y)
    crack = (z > 0) & (np.abs(x - mid) < wide)
    out = np.where(((z > 0) & (np.abs(x - mid) < wide + .006) & (wide > .001))[:, None], shade(t, BRONZE, .74 + t["lit"] * .4), out)
    out = line(BLACK[0], out, crack)
    branch = (z > 0) & (np.abs(y - 1.735 - (x - mid) * .8) < .0032) & (x > mid) & (x < mid + .070)
    out = line(BLACK[0], out, branch)
    glow = np.hypot((x - mid) / .0105, (y - 1.688) / .0085) < 1
    return line(TOLL, out, (z > 0) & glow)


def paint_coils(t):
    d = t["v"] * t["h"]
    k = np.mod(t["u"] * t["w"] / .026 + d / .05, 1)
    out = shade(t, ROPE, .16 + t["lit"] * .54 + .30 * k + (noise(t["p"] * 50, 871) - .5) * .2)
    out = line(ROPE[0], out, k < .15, .6)
    return np.where((noise(t["p"] * 13, 873) > .64)[:, None], shade(t, ROPE, .04 + t["lit"] * .36), out)


def paint_bronzeband(t):
    """Una fascia di bronzo con una greca di campanelle incise."""
    out = paint_bronze(t)
    v = t["v"]
    x = np.mod(t["u"] * t["w"] / .036, 1) - .5
    y = (v - .5) / .30
    shape = (np.abs(x) < .12 + .16 * np.clip(.5 - y * .5, 0, 1)) & (np.abs(y) < .9)
    out = line(BRONZE[0], out, shape & (v > .2) & (v < .8), .8)
    return np.where(((np.abs(v - .10) < .05) | (np.abs(v - .90) < .05))[:, None], shade(t, BRONZE, .62 + t["lit"] * .5), out)


def paint_cassock(t):
    p, y = t["p"], t["p"][:, 1]
    low = y.mean() < .95 and t["name"] != "sleeve"
    f = folds(p, np.array((9, 1.1, 9)) if low else np.array((8, 4, 8)), 881)
    out = shade(t, CASSOCK, .20 + t["lit"] * .64 + f * .64 - wear(t) * .28)
    if t["name"] == "cassock":
        out = line(BLACK[0], out, (p[:, 2] > 0) & (np.abs(p[:, 0]) < .005), .8)
        dot = (p[:, 2] > 0) & (np.hypot(p[:, 0], np.mod(y, .040) - .020) < .0085)
        out = np.where(dot[:, None], shade(t, BRONZE, .60 + t["lit"] * .5), out)
    if t["paint"] == "cassockskirt" if "paint" in t else low:
        # In fondo due righe di bronzo cucite, mangiate dal tempo.
        v = t["v"]
        for at, wide in ((.900, .012), (.945, .020)):
            out = np.where(((np.abs(v - at) < wide) & (noise(p * 22, 883) > .30))[:, None], shade(t, BRONZE, .34 + t["lit"] * .5), out)
    mud = smooth(.46, .26, y) + (noise(p * 12, 885) - .5) * .8 > .80
    return np.where(mud[:, None], shade(t, CASSOCK, .04 + t["lit"] * .36), out)


def paint_cape(t):
    p = t["p"]
    f = folds(p, np.array((8, 2.4, 8)), 887)
    out = shade(t, CASSOCK, .26 + t["lit"] * .66 + f * .56 - wear(t) * .32)
    # Le gocce di cera e di bronzo colato.
    spot = noise(p * (17, 8, 17), 889) > .80
    return np.where(spot[:, None], shade(t, BRONZE, .16 + t["lit"] * .46), out)


# --- Il tessuto: Erede senza regno ------------------------------------------------------------------
def paint_gold(t):
    p = t["p"]
    out = shade(t, GOLD, .12 + t["lit"] * .78 + (noise(p * 28, 901) - .5) * .24 - wear(t) * .20)
    black = noise(p * 13, 903) + (1 - t["dark"]) * .5 > .70
    return np.where(black[:, None], shade(t, GOLD, .04 + t["lit"] * .40), out)


def paint_crownband(t):
    out = paint_gold(t)
    v, x = t["v"], t["u"] * t["w"]
    out = np.where(((np.abs(v - .16) < .04) | (np.abs(v - .86) < .04))[:, None], shade(t, GOLD, .66 + t["lit"] * .5), out)
    # I castoni vuoti, e fra uno e l'altro una foglia sbalzata.
    p = slip_back(t["p"])
    a = np.degrees(np.arctan2(p[:, 0], p[:, 2] + .006))
    q, y = (np.mod(a / 36 + .5, 1) - .5) * .086, p[:, 1] - 1.712
    leaf = np.abs(np.abs(np.abs(q) - .043) - .012 * np.cos(y * 55)) < .003
    out = np.where((leaf & (np.abs(y) < .026))[:, None], shade(t, GOLD, .70 + t["lit"] * .5), out)
    r = np.maximum(np.abs(y), np.abs(y) * .5 + np.abs(q) * .87)
    out = np.where((r < .023)[:, None], shade(t, GOLD, .62 + t["lit"] * .5), out)
    out = line(BLACK[0], out, r < .0155)
    # Il sangue secco dove gli preme sulla fronte: scuro, quasi nero.
    drip = (noise(np.stack([x * 60, v * 1.5, np.zeros(len(x))], 1), 905) > .66) & (v > .74)
    return line(GOLD[0], out, drip, .7)


def paint_crowngem(t):
    v = t["v"]
    p = t["p"] - t["p"].mean(axis=0)
    out = paint_gold(t)
    out = np.where((v > .46)[:, None], shade(t, GOLD, .40 + t["lit"] * .7), out)
    return line(GEM, out, (v > .60) & (np.linalg.norm(p[:, :2] - (-.002, .003), axis=1) < .0125))


def paint_mourning(t):
    """Velo nero e pesante: pieghe lunghe, l'orlo d'oro quasi cancellato."""
    p, v = t["p"], t["v"]
    f = folds(p, np.array((11, 1.6, 11)), 921)
    out = shade(t, ROBE, .10 + t["lit"] * .56 + f * .62 - wear(t) * .20)
    if t["name"] == "veil":
        edge = ((v > .93) | (t["u"] < .022) | (t["u"] > .978)) & (noise(p * 24, 923) > .24)
        out = np.where(edge[:, None], shade(t, GOLD, .26 + t["lit"] * .50 + f * .25), out)
    return out


def paint_ermine(t):
    """Pelliccia bianca diventata grigia, con le code nere."""
    p = t["p"]
    hair = noise(p * (52, 15, 52), 931)
    out = shade(t, ERMINE, .16 + t["lit"] * .56 + (hair - .5) * .56 - wear(t) * .30)
    dirt = noise(p * 5, 933) > .62
    return np.where(dirt[:, None], shade(t, ERMINE, .10 + t["lit"] * .50 + (hair - .5) * .5), out)


def paint_erminetuft(t):
    hair = noise(np.stack([t["u"] * 7, t["v"] * 1.3, np.full(len(t["u"]), one(t, 935) * 9)], 1), 936)
    out = shade(t, ERMINE, .12 + t["lit"] * .54 + (hair - .5) * .52 + .16 * t["v"] + .20 * (one(t, 935) - .5))
    tail = (one(t, 937) > .60) and (np.abs(t["u"] - .5) < .20) & (t["v"] > .34) & (t["v"] < .86)
    return line(BLACK[1], out, np.broadcast_to(tail, len(t["u"])), .92)


def paint_royal(t):
    """Velluto quasi nero ricamato d'oro: in alto si è cancellato, in fondo si legge ancora."""
    p, y = t["p"], t["p"][:, 1]
    f = folds(p, np.array((8, 1.2, 8)), 941)
    v = .18 + t["lit"] * .62 + f * .62 - wear(t) * .30
    out = shade(t, ROBE, v)
    # Il motivo: una losanga con un punto, a scacchiera.
    a = t["u"] * t["w"] / .105
    b = t["v"] * t["h"] / .120
    row = np.floor(b)
    x, z = np.abs(np.mod(a + .5 * np.mod(row, 2), 1) - .5), np.abs(np.mod(b, 1) - .5)
    motif = (np.abs(x + z * .8 - .30) < .035) | (np.hypot(x, z) < .085) | ((x < .030) & (z < .24))
    alive = noise(p * 15, 943) < .30 + .30 * smooth(.95, .35, y)
    out = np.where((motif & alive)[:, None], shade(t, GOLD, .16 + t["lit"] * .48 + f * .3), out)
    # Il bordo alto, d'oro, e la trama nuda dove il velluto se n'è andato.
    border = (t["v"] > .88) & (noise(p * 18, 945) > .28)
    out = np.where(border[:, None], shade(t, GOLD, .22 + t["lit"] * .46 + f * .3), out)
    out = line(ROBE[0], out, (np.abs(t["v"] - .905) < .008) | (np.abs(t["v"] - .965) < .008), .7)
    bare = noise(p * (7, 3.5, 7), 947) > .70
    out = np.where(bare[:, None], shade(t, ROBE, v + .16 + .12 * (np.abs(np.mod(y / .009, 1) - .5) < .25)), out)
    mud = smooth(.44, .22, y) + (noise(p * 12, 949) - .5) * .8 > .72
    return np.where(mud[:, None], shade(t, ROBE, .06 + t["lit"] * .34), out)


def paint_doublet(t):
    p, y = t["p"], t["p"][:, 1]
    f = folds(p, np.array((9, 5, 9)), 951)
    out = shade(t, BLACK, .30 + t["lit"] * .72 + f * .60)
    if t["name"] == "doublet":
        x = p[:, 0]
        # Trapunta a rombi, bottoni d'oro (uno manca).
        rib = np.minimum(np.abs(np.mod((x + y) / .056, 1) - .5), np.abs(np.mod((x - y) / .056, 1) - .5)) < .045
        out = line(BLACK[0], out, rib, .7)
        out = line(BLACK[0], out, (p[:, 2] > 0) & (np.abs(x) < .005), .9)
        for k in range(6):
            if k != 3:
                out = np.where(((p[:, 2] > 0) & (np.hypot(x - .014, y - 1.090 + k * .034) < .0095))[:, None], shade(t, GOLD, .62 + t["lit"] * .5), out)
    else:
        slash = (np.abs(np.mod(t["u"] * 8, 1) - .5) < .11) & (t["v"] > .10) & (t["v"] < .40)
        out = np.where(slash[:, None], shade(t, ERMINE, .10 + t["lit"] * .5), out)
    return out


def paint_kingglove(t):
    """Il guanto: velluto nero, bordi e raggi d'oro sbalzato."""
    out = shade(t, BLACK, leather(t, 961, .34))
    v = t["v"]
    ray = np.abs(np.mod(t["u"] * 10, 1) - .5)
    gold = (v < .30) | (np.abs(v - .80) < .055) | ((ray < .16 * (1 - (v - .3) / .5)) & (v < .78))
    out = np.where(gold[:, None], paint_gold(t), out)
    return line(GOLD[0], out, np.abs(v - .30) < .012, .8)


def paint_lace(t):
    """Pizzo ingiallito: occhielli in file."""
    x, y = t["u"] * t["w"] / .019, t["v"] * t["h"] / .019
    row = np.floor(y)
    hole = np.hypot(np.mod(x + .5 * np.mod(row, 2), 1) - .5, np.mod(y, 1) - .5) < .27
    out = shade(t, ERMINE, .24 + t["lit"] * .62 + (noise(t["p"] * 30, 963) - .5) * .3)
    return line(ERMINE[0], out, hole & (t["v"] > .38), .8)


def paint_kingskin(t):
    out = shade(t, tm.SKIN, .22 + t["lit"] * .66 + (noise(t["p"] * 50, 965) - .5) * .22)
    if t["name"] == "digit":
        out = line(tm.SKIN[0], out, (np.abs(t["v"] - .42) < .03) | (np.abs(t["v"] - .70) < .03), .5)
        out = np.where((t["v"] > .90)[:, None], shade(t, tm.SKIN, .10 + t["lit"] * .3), out)
    return out


def paint_flag(t):
    """Lo stendardo: nero, un bordo d'oro, e una corona scolorita; strappi e buchi."""
    u, v, p = t["u"], t["v"], t["p"]
    f = folds(np.stack([u * 4.0, v * 1.4, np.zeros(len(u))], 1), np.ones(3), 971)
    base = .26 + t["lit"] * .60 + f * .55 - wear(t) * .25
    out = shade(t, ROBE, base)
    fade = noise(p * 20, 973) > .34
    x, y = (u - .52) / .30, (v - .46) / .24
    teeth = -.15 - .75 * np.abs(np.mod(x * 1.5 + .5, 1) - .5) * 2
    emblem = (np.abs(x) < 1) & (y < .75) & (y > teeth) & ~((y > .25) & (y < .38))
    edge = (v < .07) | (u > .93) | (v > .92)
    out = np.where(((emblem | edge) & fade)[:, None], shade(t, GOLD, .26 + t["lit"] * .46 + f * .4), out)
    hole = noise(p * (13, 9, 13), 975) > .84
    return line(BLACK[0], out, hole)


def paint_kingbelt(t):
    out = paint_strap(t)
    stud = np.hypot((np.mod(t["u"] * t["w"] / .052, 1) - .5) * .052, (t["v"] - .5) * t["h"]) < .0125
    return np.where(stud[:, None], shade(t, GOLD, .50 + t["lit"] * .55), out)


def paint_sheath(t):
    out = shade(t, BLACK, leather(t, 981, .40))
    band = (t["v"] < .16) | (np.abs(t["v"] - .42) < .025) | (t["v"] > .84)
    return np.where(band[:, None], paint_gold(t), out)


tm.PAINTERS.update(
    sackface=paint_sackface, straw=paint_straw, ear=paint_ear, felt=paint_felt, burlap=paint_burlap, burlapyoke=paint_burlap, workglove=tm.paint_glove(BURLAP, .12), twine=paint_twist(ROPE, .018),
    jack=paint_jack, jackskirt=paint_jack, jackarm=paint_jack, jackrim=lambda t: shade(t, JACKET, .40 + t["lit"] * .5), blackcloth=lambda t: shade(t, BLACK, .10 + t["lit"] * .36), iron=paint_iron,
    handle=paint_wooden(WOOD, 845), polewood=paint_wooden(hexes("0a0806 211a12 40352a 625445 857664"), 847), crowbody=paint_crowbody, crowhead=paint_crowhead, crowwing=paint_crowwing, crowbeak=lambda t: shade(t, CROW, .12 + t["lit"] * .5),
    bell=paint_bell_small, bigbell=paint_bigbell, bronzeband=paint_bronzeband, bronzeplate=paint_bronze, bronzerim=lambda t: shade(t, BRONZE, .30 + t["lit"] * .55), beam=paint_wooden(WOOD, 849), bellrope=paint_twist(ROPE), coils=paint_coils,
    blackglove=tm.paint_glove(CASSOCK[:5], .16), cassock=paint_cassock, cassockskirt=paint_cassock, cape=paint_cape,
    gold=paint_gold, goldrim=lambda t: shade(t, GOLD, .56 + t["lit"] * .5), goldtrim=lambda t: shade(t, GOLD, .22 + t["lit"] * .46), golddark=lambda t: shade(t, GOLD, .02 + t["lit"] * .26), crownband=paint_crownband, crowngem=paint_crowngem,
    mourning=paint_mourning, ermine=paint_ermine, erminetuft=paint_erminetuft, ermineshade=lambda t: shade(t, ERMINE, .02 + t["lit"] * .26),
    royal=paint_royal, robelining=lambda t: shade(t, BLACK, .16 + t["lit"] * .4), doublet=paint_doublet, kingglove=paint_kingglove, velvet=tm.paint_glove(BLACK, .30), lace=paint_lace, kingskin=paint_kingskin, flag=paint_flag, staff=paint_wooden(WOOD, 853),
    kingbelt=paint_kingbelt, sheath=paint_sheath)

# Il cappotto, i calzoni e gli stivali di sempre, tinti per il set.
DYES = dict(
    straw=dict(COAT=JACKET, PANTS=JACKET[:5], SHIRT=JACKET[:4], LINING=BLACK[:4], LEATHER=hexes("080604 17100a 2b1f14 463422 665036"), MUD=JACKET[:5]),
    bell=dict(COAT=CASSOCK, PANTS=CASSOCK[:5], SHIRT=CASSOCK[:4], LINING=BLACK[:4], LEATHER=hexes("070504 130e0a 251b13 3b2d20 57442f"), MUD=CASSOCK[:5]),
    heir=dict(COAT=ROBE, PANTS=ROBE[:5], SHIRT=BLACK[:4], LINING=BLACK[:4], LEATHER=hexes("080605 18110b 2d2015 483521 6a5233"), MUD=ROBE[:5]))

SETS = dict(
    straw=("Spaventapasseri", head_straw, hands_straw, dress_straw),
    bell=("Campanaro", head_bell, hands_bell, dress_bell),
    heir=("Erede senza regno", head_heir, hands_heir, dress_heir))
# I vestiti senza lo spacco dietro.
CLOSED_BACK = ("bell", "heir")
