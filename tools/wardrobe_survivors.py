"""I tre superstiti (passo V3): Ferrovecchio (Metallo), Risanato (Corruzione), Apicoltore."""
from wardrobe_core import *

# --- Colori: dal più scuro al più chiaro ---------------------------------------------------------
STEEL = hexes("050607 0e1114 1b2023 2d3337 485054 788084")
RUST = hexes("0a0504 1d0e08 391b0e 5c2e14 86481f ad6d36")
RAG = hexes("050607 0d1013 181c20 262c31 394147 525c60")
BONE = hexes("0f0d0a 2c2820 565043 868069 b0a990 cfc9b2")
GAUZE = hexes("0c0a08 26211a 4a4336 756b57 9b907a b8ae97")
THREAD = hexes("040403 0b0a09 151311 211e1b 302b26")
STRAW = hexes("120c06 33240f 5e4520 8c6c35 b2925a")
SMOCK = hexes("0a0706 1e1710 3a2e21 5f4e38 857253 a99676")
HONEY = hexes("1a1004 442a08 7c520e bd8620 e9c25e")
WOOD = hexes("0b0704 21150c 3e2917 604227 84613c")
# Quello che brilla da solo.
GLINT = np.array([214, 206, 178], float)
HIVE = np.array([250, 196, 78], float)
tm.GLOWS += [GLINT, HIVE]


def limbs(m):
    """Gambe e maniche soltanto: il busto lo fa il vestito."""
    tm.legs(m, CLOSED_THIGH)
    for side in "LR":
        tm.sleeve(m, side, tm.SLEEVE + [(.38, .062, .066), (.440, .064, .068)])


# --- Il Ferrovecchio ------------------------------------------------------------------------------
def helm_ring(y, rx, rz, cz, keel=0.0, front=0.0, n=14):
    """Un giro d'elmo: keel = quanto è a punta davanti, front = quanto lì è più alto che ai lati."""
    a = np.arange(n) * 2 * np.pi / n + np.pi
    near = np.exp(-((a - 2 * np.pi) / .62) ** 2) + np.exp(-(a / .62) ** 2)
    return np.stack([rx * np.sin(a) * (1 - .10 * near), y + front * near, cz + rz * np.cos(a) * (1 + keel * near)], 1)


def head_scrap(m):
    """L'elmo da torneo a bocca di rana: il labbro di ferro sporge più in alto degli occhi e la fessura si
    vede solo da sopra. Dentro, un filo di luce. In cima, il moncone del cimiero."""
    cowl(m, "ragdark")
    skull = [(1.822, .004, .010, -.046, 0, 0), (1.816, .050, .078, -.042, 0, -.006), (1.788, .098, .124, -.034, .0, -.016), (1.748, .122, .142, -.026, .02, -.026), (1.700, .132, .146, -.022, .02, -.022), (1.620, .128, .142, -.020, .0, .020)]
    m.sheet("skull", [helm_ring(*r) for r in skull], lambda r, c: HEAD, True, density=1.15, paint="plate")
    jaw = [(1.630, .146, .174, .000, .52, .074), (1.565, .150, .176, .002, .40, .030), (1.500, .142, .164, .000, .20, 0), (1.448, .148, .160, -.004, .10, -.006), (1.436, .154, .166, -.004, .10, -.006)]
    inner = [(1.436, .138, .152, -.004, .10, -.006), (1.565, .136, .160, .002, .40, .030), (1.630, .133, .160, .000, .52, .074)]
    m.sheet("jaw", [helm_ring(*r) for r in jaw + inner + jaw[:1]], lambda r, c: HEAD, True, density=1.15, paint="jaw")
    # Il filo di luce nella fessura: da una parte sola.
    snake(m, "gleam", [(.016, 1.660, .160), (.044, 1.662, .156), (.070, 1.658, .142)], [(.004, .003), (.012, .009), (.004, .003)], 4, lambda k: HEAD, "glint", front=(0, 1, 0))
    # La costola che va dal labbro alla nuca, e il cimiero spezzato.
    spine = [(0, 1.672, .122), (0, 1.732, .124), (0, 1.784, .092), (0, 1.830, .010), (0, 1.824, -.090), (0, 1.766, -.164), (0, 1.650, -.172)]
    snake(m, "comb", spine, [(.008, .006), (.011, .012), (.012, .016), (.012, .018), (.012, .016), (.011, .012), (.008, .006)], 4, lambda k: HEAD, "plateedge", front=(0, 1, .4))
    m.sheet("stub", [ring((0, y, -.022 - k), r, r, 7) for y, r, k in ((1.820, .042, .016), (1.840, .040, .016), (1.846, .026, .016), (1.880, .023, .020))] + [[(p[0], 1.886 + h, p[2] - .022) for p, h in zip(ring((0, 0, -.022), .019, .019, 7), (.030, .004, .020, .000, .028, .008, .040))], [(0, 1.868, -.044)] * 7],
            lambda r, c: HEAD, True, density=1.2, paint="plateedge", settled=True)
    # Le cerniere, e due borchie che tengono il labbro alla calotta.
    for s in (1, -1):
        puck(m, "bolt", (.140 * s, 1.632, -.010), (s, .1, .1), .030, .022, HEAD, "plateedge", 7, .5, sunk=-.4)
        puck(m, "bolt", (.098 * s, 1.530, .150), (.62 * s, 0, .8), .013, .012, HEAD, "plateedge", 5, .5, sunk=0)
    # Uno squarcio rattoppato con una lastra di traverso.
    f = lambda a, y, out: (( .143 + out) * np.sin(np.radians(a)), y, -.002 + (.172 + out) * np.cos(np.radians(a)))
    patch = [[f(a, y + .010 * k, .012) for k, a in enumerate((-86, -64, -42))] for y in (1.590, 1.500)]
    slab(m, "patch", patch, [[f(a, y + .010 * k, .000) for k, a in enumerate((-86, -64, -42))] for y in (1.590, 1.500)], lambda r, c: HEAD, "rustplate", "ragdark", "plateedge")


def hands_scrap(m):
    """Guanti d'arme: la manopola a clessidra con la punta sul gomito, lame sul dorso e sulle dita."""
    for side in "LR":
        f = tm.sided(side)
        fore, w = {"fore" + side: 1}, {"hand" + side: 1}
        elbow = lambda d: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        tm.cuffed(m, "bracer", side, [(.330, .070, .074), (.322, .104, .110), (.330, .106, .112), (.420, .078, .082), (.470, .066, .070), (.530, .078, .084), (.536, .060, .064)], elbow, "plate", 1.2)
        # La gomitiera: una conchiglia a punta, in fuori.
        middle = tm.along(.285) - INWARD * .070
        turn = np.arange(7) * 2 * np.pi / 7
        across = np.array((0, 0, 1.0))
        rows = [[middle - INWARD * out + (ARM * np.cos(t) + across * np.sin(t)) * r for t in turn] for out, r in ((-.014, .074), (.006, .078), (.034, .046), (.100, .003))]
        m.sheet("couter", [[f(p) for p in r] for r in rows], lambda r, c: {"arm" + side: .4, "fore" + side: .6}, True, side == "L", density=1.2, paint="rustplate")
        tm.hand(m, side, 1.24, "maille")
        for d, wide, long, out in ((.000, .070, .070, .044), (.044, .074, .066, .048), (.086, .072, .060, .044)):
            plate(m, "lame", f(tm.along(UPPER + FORE + d) - INWARD * out), f(ARM + INWARD * .12), f(-INWARD), long, wide, lambda s: w, "plateedge", lift=.006, both=True, crease=.10)
        for k, z in enumerate((-.045, -.016, .014, .042)):
            root = tm.along(UPPER + FORE + .118 - .006 * abs(k - 1.5)) - INWARD * .022 + (0, 0, z)
            plate(m, "finger", f(root), f(ARM + INWARD * .75), f(-INWARD + ARM * .5), .086, .017, lambda s: w, "plateedge", both=True, crease=.22)


TASSETS = (64, 80, 96, 112, 128)


def dress_scrap(m):
    """Piastre di tre armature diverse legate con la corda sopra un cappotto a brandelli; lo spallaccio
    grande a sinistra, e nella schiena le spade di chi l'ha colpito."""
    limbs(m)
    shell(m, "jack", [(1.405, .096, .088, -.004), (1.350, .180, .118, 0), (1.240, .184, .136, .002), (1.110, .162, .124, .002), (1.010, .160, .126, 0), (.930, .172, .134, 0), (.880, .164, .128, 0)], "maille")
    # Il pettorale: una carena davanti, tagliato alle ascelle.
    a = np.linspace(-66, 66, 9)
    rows = [(1.352, .150, .128, 0), (1.300, .190, .160, .010), (1.215, .200, .182, .026), (1.130, .186, .176, .024), (1.060, .164, .150, .008), (1.036, .178, .162, .006)]
    chest = lambda less: [[((rx - less) * np.sin(np.radians(d)), y + .018 * (abs(d) > 40) * (y > 1.34), (rz - less) * np.cos(np.radians(d)) + keel * np.exp(-(d / 14) ** 2)) for d in a] for y, rx, rz, keel in rows]
    slab(m, "breast", chest(0), chest(.014), lambda r, c: blend(BODY, rows[r][0]), "breast", "ragdark", "plateedge")
    # Lo schienale, di un'altra armatura: più corto e tutto ruggine.
    b = np.linspace(114, 246, 7)
    back = [(1.330, .176, .134), (1.230, .196, .156), (1.130, .180, .146), (1.060, .168, .136)]
    grid = lambda less: [[((rx - less) * np.sin(np.radians(d)), y, (rz - less) * np.cos(np.radians(d))) for d in b] for y, rx, rz in back]
    slab(m, "backplate", grid(0), grid(.014), lambda r, c: blend(BODY, back[r][0]), "rustplate", "ragdark", "plateedge", density=1.0)
    m.sheet("belt", [ring((0, y, .002), rx, rz, 12, 15) for y, rx, rz in ((1.012, .178, .144), (.956, .188, .152))], lambda r, c: {"hips": .6, "spine": .4}, True, paint="strap")
    # Il cappotto a brandelli.
    columns = (34, 54, 76, 99, 123, 148)
    torn = dict(L=(.00, .16, .04, .20, .02, .12), R=(.14, .02, .18, .05, .15, .00))
    skirt(m, "tatter", columns, (.985, .905, .800, .690, .580, .470, .350, .240), lambda y: .024 + .026 * smooth(.95, .30, y), lambda d, side: .230 + torn[side][columns.index(d)], "tatter", "ragdark", "tatterrim", .010)
    # Gli scarselloni ai fianchi: due lame per lato, appese alla stoffa.
    for side in "LR":
        for k, (top, low, fat) in enumerate(((.945, .800, .052), (.815, .640, .066))):
            ys = (top, (top + low) / 2, low)
            dent = np.array((.012, 0, -.018, 0, .012)) * (1 if side == "L" else .4)
            out, inn = ([[skirt_at(y + dent[c] * (r == 2), d, side, fat - less) for c, d in enumerate(TASSETS)] for r, y in enumerate(ys)] for less in (0, .010))
            slab(m, "tasset", out, inn, lambda r, c, ys=ys, q=side: hung(ys[r], TASSETS[c], q), "rustplate" if (side == "L") == (k == 0) else "plate", "ragdark", "plateedge", side == "R", density=1.0)
    # Schinieri e ginocchiere.
    for side in "LR":
        f = tm.sided(side)
        t = np.radians(np.linspace(-74, 74, 6))
        shin = [(.410, .106, .112, .004), (.330, .088, .100, 0), (.230, .082, .094, -.006), (.150, .080, .092, -.008)]
        grid = lambda less: [[f(np.array((.110 + (rx - less) * np.sin(q), y, cz + (rz - less) * np.cos(q) + .010 * (abs(q) < .3)))) for q in t] for y, rx, rz, cz in shin]
        slab(m, "greave", grid(0), grid(.010), lambda r, c: {"shin" + side: 1}, "plate" if side == "R" else "rustplate", "ragdark", "plateedge", side == "R", density=1.0)
        knee = {"shin" + side: .5, "thigh" + side: .5}
        turn = np.arange(7) * 2 * np.pi / 7
        at = np.array((.108, .490, .080))
        cop = [[at + np.array((r * np.sin(q), r * 1.05 * np.cos(q) + lift, z)) for q in turn] for r, z, lift in ((.078, -.030, 0), (.082, .010, 0), (.050, .040, .004), (.003, .070, .014))]
        m.sheet("poleyn", [[f(p) for p in r] for r in cop], lambda r, c: knee, True, side == "L", density=1.1, paint="rustplate" if side == "R" else "plate")
    # Lo spallaccio di sinistra: tre lame e la guardia alta che copre il collo.
    big = {"chest": .30, "armL": .70}
    for d, wide, deep, long in ((-.070, .140, .178, .120), (.018, .150, .176, .105), (.096, .138, .160, .092)):
        outside(m, "pauldron", "L", [(d, wide - .018, deep - .020), (d + long * .45, wide, deep), (d + long, wide - .004, deep - .004)], 84, big, "rustplate", "ragdark", "plateedge", 7)
    q = np.radians(np.linspace(28, 128, 6))
    guard = lambda less: [[((.250 - less + up * .40) * np.sin(a_) ** .8, 1.420 + up + .020 * np.sin(k * 1.9), (.158 - less) * np.cos(a_)) for k, a_ in enumerate(q)] for up in (.165, .065, -.035)]
    slab(m, "haute", guard(0), guard(.012), lambda r, c: {"chest": .6, "armL": .4}, "plate", "ragdark", "plateedge")
    # A destra solo una piastra tonda, legata.
    outside(m, "spaulder", "R", [(-.030, .086, .112), (.030, .100, .118), (.105, .094, .106)], 66, {"chest": .3, "armR": .7}, "plate", "ragdark", "plateedge", 6)
    loop(m, "cord", tm.sided("R")(tm.along(.070)), tm.sided("R")(INWARD * .108), (0, 0, .122), .009, lambda p: {"chest": .2, "armR": .8}, "ropelight", 10, 4)
    # Le corde che tengono insieme pettorale e schienale.
    for y, rx, rz in ((1.262, .206, .196), (1.090, .186, .180)):
        loop(m, "cord", (0, y, .006), (rx, .012, 0), (0, 0, rz), .010, lambda p, y=y: blend(BODY, y), "ropelight", 14, 4)
    # Le tre spade nella schiena, a destra: la sciarpa cade a sinistra.
    hold = {"chest": 1}
    for root, way, long, hilt in (((-.070, 1.250, -.120), (-.30, .74, -.60), .56, True), ((-.128, 1.190, -.105), (-.66, .42, -.62), .44, True), ((-.030, 1.140, -.120), (-.16, .30, -.94), .26, False)):
        root, way = np.array(root), np.array(way) / np.linalg.norm(way)
        flat = np.cross(way, (0, 1, 0))
        flat /= np.linalg.norm(flat)
        end = root + way * long
        if not hilt:
            snake(m, "blade", [root, root + way * long * .6, end, end + way * .05 + flat * .018], [(.026, .006), (.025, .006), (.024, .006), (.002, .002)], 4, lambda k: hold, "blade", front=np.cross(flat, way))
            continue
        snake(m, "blade", [root, root + way * long * .5, end], [(.026, .006), (.027, .007), (.029, .008)], 4, lambda k: hold, "blade", front=np.cross(flat, way))
        snake(m, "cross", [end - flat * .090 - way * .012, end - flat * .040, end + flat * .040, end + flat * .090 - way * .012], [.008, .013, .013, .008], 5, lambda k: hold, "plateedge", front=way)
        snake(m, "grip", [end, end + way * .055, end + way * .115], [.012, .014, .012], 5, lambda k: hold, "strap", front=flat)
        rock(m, "pommel", end + way * .130, np.array((.021, .021, .021)), hold, "plateedge", 71, .05)


# --- Il Risanato ----------------------------------------------------------------------------------
MASK = np.array([(1.905, .012, .036, .050), (1.872, .074, .096, .044), (1.806, .118, .130, .034), (1.730, .136, .146, .024), (1.655, .137, .150, .018),
                 (1.580, .121, .146, .018), (1.510, .090, .130, .022), (1.462, .050, .100, .034), (1.440, .010, .060, .056)])


def mask_at(y, degrees, out=0.0):
    ys = -MASK[:, 0]
    rx, rz, cz = (np.interp(-y, ys, MASK[:, k]) for k in (1, 2, 3))
    a = np.radians(degrees)
    nose = .014 * np.exp(-(degrees / 9) ** 2) * float(smooth(1.68, 1.60, y)) * float(smooth(1.545, 1.575, y))
    return np.array(((rx + out) * np.sin(a), y, cz + (rz + out) * np.cos(a) + nose))


def head_healed(m):
    """Una maschera liscia e bianca, esplosa in alto a destra: le schegge sono rimaste a mezz'aria, e dove
    manca la maschera non c'è un viso, c'è solo buio."""
    void = [(1.868, .006, .010, .016), (1.856, .058, .072, .014), (1.806, .098, .112, .008), (1.730, .116, .128, .002), (1.640, .116, .128, .000), (1.560, .100, .116, .000), (1.490, .082, .092, -.006), (1.405, .078, .082, -.012)]
    m.sheet("cap", [ring((0, y, z), rx, rz, 10, 180) for y, rx, rz, z in void], lambda r, c: HEAD if r < 6 else {"head": .4, "neck": .4, "chest": .2}, True, density=.8, paint="nothing")
    # Metà sinistra intera; la destra arriva fin sotto l'occhio. La crepa in mezzo è storta.
    crack = (2, 6, -3, 5, -4, 3, -2, 2, 0)
    ys = MASK[:, 0]
    left = lambda out: [[mask_at(y, d, out) for d in np.linspace(crack[r] + 1.6, 84, 6)] for r, y in enumerate(ys)]
    slab(m, "mask", left(.004), left(-.010), lambda r, c: HEAD, "mask", "nothing", "maskedge", density=2.0)
    low = (4, 5, 6, 7, 8)
    top = (1.640, 1.622, 1.668, 1.690, 1.676, 1.740)
    degrees = lambda r: np.linspace(-84, crack[r] - 1.6, 6)
    right = lambda out: [[mask_at(top[c] if r == 4 else ys[r], d, out) + (-.006, -.010, .004) for c, d in enumerate(degrees(r))] for r in low]
    slab(m, "mask", right(.004), right(-.010), lambda r, c: HEAD, "mask", "nothing", "maskedge", density=2.0)
    # Le schegge: i pezzi che mancano, spinti in fuori e in su, sempre di più salendo.
    rng = np.random.default_rng(77)
    cells = [((-86, 1.790, 1.700), (-50, 1.806, 1.716), .125), ((-46, 1.830, 1.740), (-10, 1.846, 1.764), .085), ((-80, 1.870, 1.812), (-40, 1.884, 1.824), .230),
             ((-36, 1.896, 1.836), (-2, 1.902, 1.850), .165), ((-60, 1.780, 1.742), (-34, 1.786, 1.750), .260)]
    for (d0, a1, a0), (d1, b1, b0), far in cells:
        corner = np.array([[mask_at(a1, d0), mask_at((a1 + b1) / 2 + .004, (d0 + d1) / 2), mask_at(b1, d1)], [mask_at(a0, d0), mask_at((a0 + b0) / 2 - .012, (d0 + d1) / 2), mask_at(b0, d1)]])
        middle = corner.mean(axis=(0, 1))
        away = middle - (.05, 1.66, -.02)
        away = away / np.linalg.norm(away) * (1.25, 1, .7) + (0, .20, 0)
        turn = axis_rot(rng.normal(size=3), 10 + far * 110)
        out = (corner - middle) * .92 @ turn.T + middle + away * far
        thick = (middle - (0, middle[1], 0)) / np.linalg.norm(middle - (0, middle[1], 0)) @ turn.T * .012
        slab(m, "shard", out, out - thick, lambda r, c: HEAD, "mask", "nothing", "maskedge", density=2.0)
    # I punti di ferro che tengono insieme la crepa, e le bende che tengono la maschera.
    for y, d, slant in ((1.630, 1, .010), (1.560, 0, -.008), (1.500, 0, .008)):
        a, b = mask_at(y + slant, d - 15, .008), mask_at(y - slant, d + 15, .008)
        snake(m, "staple", [mask_at(y + slant, d - 15, -.004), a, mask_at(y, d, .013), b, mask_at(y - slant, d + 15, -.004)], [.0055] * 5, 4, lambda k: HEAD, "thread", front=(0, 1, 0))
    for y, tilt, r in ((1.650, 8, .018), (1.565, -9, .012)):
        a = np.radians(np.linspace(74, 286, 10))
        path = [axis_rot((0, 0, 1), tilt * .4) @ np.array(((.112 + r) * np.sin(t), .026 * np.cos(t) * np.sign(tilt), (.128 + r) * np.cos(t) - .004)) + (0, y, 0) for t in a]
        snake(m, "band", path, [(.022, .007)] * 10, 4, lambda k: HEAD, "gauze", front=(0, 0, 1))
    # Due bende scavalcano la testa: senza, il buio sembra una calotta.
    for x0, x1, wide in ((.060, -.030, .024), (.085, .070, .017)):
        path = [(x0 + (x1 - x0) * k, y, z) for k, (y, z) in zip((0, .25, .5, .75, .9, 1), ((1.852, .110), (1.884, .046), (1.872, -.030), (1.812, -.096), (1.720, -.128), (1.620, -.132)))]
        snake(m, "band", path, [(wide, .006)] * 6, 4, lambda k: HEAD, "gauze", front=(0, 1, .3))
    for x, y, way, long in ((.030, 1.630, (.55, -.70, -.62), .250), (.046, 1.600, (.20, -.90, -.50), .190), (.010, 1.560, (-.45, -.80, -.55), .170)):
        plate(m, "tail", (x, y, -.136), way, (0, .3, -1), long, .021, lambda t: HEAD, "gauze", lift=.040, both=True, crease=.12)


def hands_healed(m):
    """Bende dal gomito alla punta di ogni dito; le dita sono troppo lunghe, e qualche benda si scioglie."""
    for side in "LR":
        f = tm.sided(side)
        fore, w = {"fore" + side: 1}, {"hand" + side: 1}
        elbow = lambda d: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        tm.cuffed(m, "wrap", side, [(.310, .070, .074), (.326, .079, .083), (.392, .074, .078), (.440, .072, .076), (.500, .056, .060), (.540, .048, .056)], elbow, "gauzewrap", 1.4)
        palm = [(UPPER + FORE - .01, .038, .050, 0), (UPPER + FORE + .040, .036, .058, 0), (UPPER + FORE + .092, .034, .060, .004), (UPPER + FORE + .118, .024, .054, .008), (UPPER + FORE + .120, .003, .004, .008)]
        g = tube(ARM, [(tm.along(d) + INWARD * b, x, y) for d, x, y, b in palm], 6, 30)
        m.sheet("hand" + side, [[f(p) for p in r] for r in g], lambda r, c: w, True, side == "R", density=1.4, paint="gauzewrap")
        for k, z in enumerate((-.044, -.015, .014, .042)):
            long = (.130, .152, .158, .138)[k]
            root = tm.along(UPPER + FORE + .104) + (0, 0, z)
            path = [root + ARM * long * t + INWARD * .070 * t * t + (0, 0, z * .35 * t) for t in (0, .36, .70, 1)]
            snake(m, "digit", [f(p) for p in path], [.0145, .0155, .0125, .005], 5, lambda q: w, "gauzewrap", density=1.4)
        way = ARM * .75 + np.array((0, 0, .60)) + INWARD * .35
        root = tm.along(UPPER + FORE + .020) + (0, 0, .040)
        snake(m, "thumb" + side, [f(root + way * t) for t in (0, .050, .100, .128)], [.017, .018, .014, .005], 5, lambda q: w, "gauzewrap", density=1.4)
        # I capi sciolti.
        for d, z, long, slant in ((.430, .040, .240, .30), (.470, -.050, .180, -.35)) if side == "L" else ((.380, -.040, .200, -.25), (.480, .046, .260, .35)):
            plate(m, "tail", f(tm.along(d) - INWARD * .070 + (0, 0, z)), f(np.array((.12, -1, slant * .5))), f(-INWARD), long, .021, lambda s: fore, "gauze", lift=.014, both=True, crease=.12)


STOLE = Shoulders([(1.440, .106, .098, -.006), (1.405, .190, .124, -.006), (1.345, .248, .150, -.010), (1.225, .268, .212, -.020)], .72)
GOWN_COLUMNS = (34, 50, 68, 88, 110, 134, 157, 180)


def dress_healed(m):
    """La tonaca: teli chiari di vecchiaie diverse cuciti col filo nero, allacciata sulla schiena, l'orlo a
    strisce; fasce di traverso sul petto."""
    limbs(m)
    shell(m, "gown", [(1.405, .092, .086, -.004), (1.350, .178, .116, 0), (1.240, .182, .134, .002), (1.110, .158, .124, .002), (1.010, .156, .126, 0), (.930, .176, .138, 0), (.880, .176, .136, 0)], "gown")
    hems = dict(L=(.10, .00, .15, .02, .11, .00, .09, .02), R=(.01, .13, .03, .17, .00, .12, .01, .02))
    skirt(m, "gown", GOWN_COLUMNS, (.990, .905, .800, .690, .580, .470, .350, .225), lambda y: .020 + .030 * smooth(.95, .30, y), lambda d, side: .215 + hems[side][GOWN_COLUMNS.index(d)], "gown", "nothing", "gownrim")
    # Lo scapolare strappato.
    STOLE.sheet(m, "mantle", 13, 24, "stole", "nothing")
    for deg, long, side in ((44, .15, 1), (72, .22, 1), (104, .12, 1), (50, .22, -1), (84, .14, -1), (112, .15, -1)):
        flip = np.array((side, 1, 1))
        p, away = STOLE.at(1.240, deg, -.004)
        w = STOLE.weights(p * flip)
        plate(m, "strip", p * flip, np.array((.10 * np.sin(np.radians(deg)), -1, .06 * np.cos(np.radians(deg)))) * flip, away * flip, long, .036, lambda t, w=w: w, "stole", lift=.010, both=True, crease=.05)
    # Le fasce di traverso, e la cintura di benda coi capi che pendono ai fianchi.
    body = lambda p: blend(BODY, p[1])
    for low, high, out in (((.182, 1.030), (-.190, 1.330), .010), ((-.180, 1.080), (.186, 1.300), .004)):
        a = np.arange(15) * 2 * np.pi / 14
        mid, half = (np.array(low) + high) / 2, (np.array(low) - high) / 2
        path = np.array([(mid[0] + half[0] * np.cos(t) * 1.03, mid[1] + half[1] * np.cos(t), .004 + (.146 + out) * np.sin(t)) for t in a])
        snake(m, "band", path, [(.026, .007)] * 15, 4, lambda k, q=path: body(q[k]), "gauze", front=(0, 0, 1), closed_end=False)
    m.sheet("belt", [ring((0, y, 0), rx, rz, 12, 15) for y, rx, rz in ((1.010, .176, .142), (.985, .184, .150), (.955, .186, .152), (.940, .180, .146))], lambda r, c: {"hips": .6, "spine": .4}, True, paint="gauze")
    for side, deg, long in (("L", 66, .46), ("L", 82, .30), ("R", 74, .52), ("R", 128, .36), ("L", 140, .44)):
        ys = [.960 - long * k / 5 for k in range(6)]
        path = [skirt_at(y, deg + 4 * (k % 2), side, .030 + .034 * smooth(.95, .30, y)) for k, y in enumerate(ys)]
        s = 1 if side == "L" else -1
        snake(m, "ribbon", path, [(.022, .005)] * 5 + [(.012, .004)], 4, lambda k, y=ys, d=deg, q=side: hung(y[k], d, q), "gauze", front=(s * np.sin(np.radians(deg)), 0, np.cos(np.radians(deg))))
    # L'allacciatura sulla schiena: il filo nero, grosso, a croci dal collo alla vita.
    for k in range(5):
        y0, y1 = 1.235 - .048 * k, 1.200 - .048 * k
        for s in (1, -1):
            path = [(-.052 * s, y0, -.150 + .012 * (y0 < 1.12)), (0, (y0 + y1) / 2, -.158 + .012 * (y0 < 1.12)), (.052 * s, y1, -.150 + .012 * (y0 < 1.12))]
            snake(m, "lace", path, [.006] * 3, 4, lambda q, p=path: body(p[q]), "thread", front=(0, 0, -1))


# --- L'Apicoltore ---------------------------------------------------------------------------------
def bee(m, at, way, weights):
    """Un'ape ferma: corpo a strisce e due ali."""
    at, way = np.asarray(at, float), np.asarray(way, float) / np.linalg.norm(way)
    up = np.array((0, 1, 0.01)) if abs(way[1]) < .8 else np.array((0, .01, 1))
    snake(m, "bee", [at - way * .019, at + way * .002, at + way * .017], [.009, .014, .008], 4, lambda k: weights, "bee", front=up, density=2.4)
    side = np.cross(way, up)
    for s in (1, -1):
        plate(m, "wing", at + up * .008, side * s - way * .5, up, .036, .011, lambda t: weights, "beewing", lift=.010)


def head_bees(m):
    """Il cappello è un alveare di paglia, col miele che cola dalla porta; dalla tesa scende il velo fitto,
    e dietro non si vede chi c'è."""
    cowl(m, "nothing", 1.44)
    n = 12
    around = lambda y, r, z=-.004, deep=1.04, dy=0: ring((0, y, z), r, r * deep, n, 180 / n) + np.array([(0, dy * np.cos(k * 2.6), 0) for k in range(n)])
    # Sette cordoni di paglia, uno sull'altro.
    profile = [(1.700, .150), (1.744, .160), (1.788, .161), (1.832, .152), (1.876, .132), (1.918, .102), (1.952, .064), (1.976, .026)]
    rows = [around(1.985, .003)]
    for (y0, r0), (y1, r1) in reversed(list(zip(profile, profile[1:]))):
        rows += [around(y1 - .004, r1 + .010 * (r1 > .03)), around((y0 + y1) / 2 - .004, (r0 + r1) / 2 + .015), around(y0 + .003, r0 + .004)]
    m.sheet("skep", rows, lambda r, c: HEAD, True, density=1.0, paint="skep")
    m.sheet("brim", [around(1.708, .150), around(1.700, .205), around(1.672, .262, dy=.008)], lambda r, c: HEAD, True, paint="strawbrim")
    m.sheet("under", [around(1.672, .262, dy=.008), around(1.660, .256, dy=.008), around(1.684, .200), around(1.690, .120)], lambda r, c: HEAD, True, density=.7, paint="nothing", settled=True)
    # Il velo: cade dalla tesa e si raccoglie nella sciarpa.
    wave = lambda y, r, k: np.array([(p[0] * (1 + k * np.cos(j * 2.2)), p[1], p[2] * (1 + k * np.cos(j * 2.2))) for j, p in enumerate(around(y, r))])
    m.sheet("veil", [wave(1.690, .232, 0), wave(1.630, .238, .02), wave(1.560, .236, .05), wave(1.505, .206, .07), wave(1.476, .140, .03), wave(1.450, .118, 0)], lambda r, c: HEAD if r < 4 else {"head": .6, "neck": .4}, True, density=1.3, paint="veil")
    # La porta dell'alveare: un tondo buio con la luce del miele in fondo, e il miele che cola.
    puck(m, "door", (0, 1.782, .158), (0, .05, 1), .060, .034, HEAD, "hivedoor", 9, .76, sunk=.40, density=2.2)
    for x, top, low, r in ((-.020, 1.748, 1.690, .012), (.018, 1.744, 1.716, .010)):
        snake(m, "honey", [(x, top, .190), (x, (top + low) / 2, .194), (x, low, .204)], [r * .8, r * .8, r * 1.25], 4, lambda k: HEAD, "honey", front=(0, 0, 1), density=2.0)
    for deg, long, r in ((-26, .090, .012), (12, .140, .014), (-74, .080, .012), (100, .110, .013), (196, .100, .013)):
        a = np.radians(deg)
        p = np.array((.258 * np.sin(a), 1.676, .268 * np.cos(a) - .004))
        inn = p * (.80, 1, .80) + (0, .026, 0)
        snake(m, "honey", [inn, p + (0, .006, 0), p - (0, long * .5, 0), p - (0, long * .88, 0)], [r * .9, r, r * .5, r * 1.2], 4, lambda k: HEAD, "honey", front=(np.sin(a), .3, np.cos(a)), density=1.8)
    for at, way in (((.060, 1.800, .164), (.6, .7, 0)), ((-.070, 1.846, .140), (-.4, .8, -.2)), ((.150, 1.850, .040), (0, 1, .3)), ((-.150, 1.698, .196), (1, 0, .3)), ((.136, 1.590, .204), (.2, 1, 0)), ((-.244, 1.600, .030), (0, 1, .3)),
                    ((.215, 1.860, .130), (1, .2, -.4)), ((-.190, 1.925, .060), (-.4, .1, 1)), ((.060, 2.020, -.050), (1, 0, .4))):
        bee(m, at, way, HEAD)


def hands_bees(m):
    """Guanti di tela lunghi, legati sopra il gomito, le dita sporche di miele; sull'avambraccio sinistro un
    favo intero, tenuto con lo spago."""
    for side in "LR":
        f = tm.sided(side)
        fore, w = {"fore" + side: 1}, {"hand" + side: 1}
        elbow = lambda d: blend([(.25, {"arm" + side: .5, "fore" + side: .5}), (.34, fore)], d)
        tm.cuffed(m, "longglove", side, [(.268, .078, .084), (.262, .098, .104), (.290, .094, .100), (.306, .078, .082), (.350, .098, .102), (.420, .096, .100), (.470, .082, .086), (.500, .062, .066), (.532, .070, .074), (.540, .052, .056)], elbow, "smockglove", 1.2)
        for d, r in ((.306, .083), (.502, .067)):
            loop(m, "cord", f(tm.along(d)), f(INWARD * r), (0, 0, r + .004), .008, lambda p, d=d: elbow(d), "ropelight", 8, 3)
        tm.hand(m, side, 1.26, "honeyhand")
        for z, long in ((-.034, .050), (.012, .072), (.038, .036)):
            p = tm.along(UPPER + FORE + .176) + INWARD * .046 + (0, 0, z)
            snake(m, "honey", [f(p + (0, .016, 0)), f(p - (0, long * .5, 0)), f(p - (0, long * .9, 0))], [.012, .006, .011], 4, lambda k: w, "honey", density=1.8)
    # Il favo: esagoni di cera, storto, più grande del braccio.
    spot = lambda d, z, out: tm.along(d) - INWARD * (.098 + out) + np.array((0, 0, z))
    edge = np.array([(-.02, .0, .02, .0), (.0, .012, -.01, .014)])
    grid = lambda out: [[spot(d + edge[r % 2][c], z, out - 3.0 * z * z) for c, z in enumerate((.092, .034, -.034, -.092))] for r, d in enumerate((.325, .390, .455, .505))]
    slab(m, "comb", grid(.030), grid(.004), lambda r, c: {"foreL": 1}, "comb", "honey", "honey", density=1.8)
    for d in (.360, .460):
        loop(m, "cord", tm.along(d) - INWARD * .018, INWARD * .116, (0, 0, .110), .006, lambda p: {"foreL": 1}, "ropelight", 8, 3)
    bee(m, spot(.385, .030, .038), ARM, {"foreL": 1})
    bee(m, spot(.450, -.040, .034), (0, .2, 1), {"foreL": 1})


HIVE_COLUMNS = (36, 55, 74, 95, 116, 137, 158, 180)


def dress_bees(m):
    """Il camicione largo, stretto in vita dallo spago e gonfio sopra e sotto; l'affumicatore a sinistra,
    un telaio di favo a destra."""
    tm.legs(m, CLOSED_THIGH)
    for side in "LR":
        # La manica è a sbuffo fino al gomito; poi stretta, come vuole ogni guanto.
        tm.sleeve(m, side, [(-.040, .050, .070), (.010, .090, .098), (.075, .104, .110), (.160, .100, .106), (.225, .086, .092), (.262, .070, .074), (.30, .066, .070), (.38, .064, .066), (.440, .064, .066)], "smock")
    shell(m, "smock", [(1.420, .092, .086, -.004), (1.375, .182, .124, 0), (1.270, .206, .156, .004), (1.140, .210, .164, .008), (1.060, .200, .158, .006), (1.012, .166, .132, .002), (.930, .180, .142, 0), (.880, .176, .136, 0)], "smock")
    hems = dict(L=(.00, .02, .01, .03, .00, .02, .00, .01), R=(.02, .00, .03, .00, .02, .00, .02, .01))
    skirt(m, "smock", HIVE_COLUMNS, (.995, .925, .840, .740, .640, .540, .440), lambda y: .030 + .050 * smooth(.99, .55, y), lambda d, side: .435 + hems[side][HIVE_COLUMNS.index(d)], "smock", "nothing", "smockrim")
    for y, r in ((1.004, 0), (.986, .004)):
        loop(m, "cord", (0, y, .002), (.180 + r, 0, 0), (0, 0, .146 + r), .010, lambda p: {"hips": .6, "spine": .4}, "ropelight", 14, 4)
    # La toppa di cuoio sulle spalle, dove poggia il giogo dei secchi.
    PADS.sheet(m, "mantle", 11, 34, "beeyoke", "nothing")
    # Il miele che cola dalle spalle sul camicione.
    for deg, y0, long, s in ((40, 1.350, .150, 1), (62, 1.355, .100, 1), (48, 1.352, .110, -1), (150, 1.352, .140, -1)):
        flip = np.array((s, 1, 1))
        path = [PADS.at(y0 + .030, deg, .004)[0] * flip] + [np.array(((.216 + .012) * np.sin(np.radians(deg)) * s, y0 - long * k, .004 + (.166 + .012) * np.cos(np.radians(deg)))) for k in (.1, .55, .9, 1)]
        snake(m, "honey", path, [.012, .011, .006, .013, .004], 5, lambda k: {"chest": 1}, "honey", front=(np.sin(np.radians(deg)) * s, 0, np.cos(np.radians(deg))), density=1.8)
    # L'affumicatore: il barattolo di latta, il beccuccio, il mantice di cuoio.
    c = skirt_at(.840, 92, "L", .118)
    w = hung(.86, 92, "L")
    m.sheet("smoker", [ring(c + (0, y, 0), r, r, 9) for y, r in ((-.092, .004), (-.090, .056), (.030, .056), (.034, .061), (.046, .061), (.050, .052), (.092, .026), (.094, .022))], lambda r, k: w, True, True, density=1.3, paint="smoker", settled=True)
    snake(m, "spout", [c + (0, .080, .004), c + (.010, .116, .026), c + (.020, .134, .066)], [.026, .022, .018], 7, lambda k: w, "smoker")
    bell = [c + (0, -.024, z) for z in (-.058, -.070, -.084, -.098, -.112, -.124)]
    snake(m, "bellows", bell, [(.038, .062), (.046, .070), (.038, .060), (.046, .070), (.038, .060), (.042, .066)], 4, lambda k: w, "bellows", front=(0, 1, 0))
    loop(m, "cord", c + (-.030, .064, -.010), (.034, .010, 0), (0, .066, 0), .007, lambda p: w, "ropelight", 8, 4)
    # Il telaio di legno col favo dentro, a destra.
    ys = (.950, .860, .770)
    deg = (74, 96, 118)
    flat = np.array([[skirt_at(.880, d, "R", .096) * (1, 0, 1) + (0, y, 0) for d in deg] for y in ys])
    inn = flat - np.array([(-np.sin(np.radians(d)), 0, np.cos(np.radians(d))) for d in deg]) * .020
    slab(m, "frame", flat, inn, lambda r, c_: hung(.86, 96, "R"), "frame", "woodplain", "woodplain", True, density=1.8)
    for y in (.958,):
        ends = [skirt_at(.880, d, "R", .088) * (1, 0, 1) + (0, y, 0) for d in (62, 96, 130)]
        snake(m, "bar", ends, [(.013, .015)] * 3, 4, lambda k: hung(.86, 96, "R"), "woodplain", front=(0, 1, 0))
    bee(m, skirt_at(.880, 90, "R", .104) * (1, 0, 1) + (0, .860, 0), (0, 1, .4), hung(.86, 96, "R"))
    for at, way in (((.110, 1.250, .160), (.3, 1, 0)), ((-.060, 1.150, .178), (1, .4, 0)), ((-.080, 1.260, -.160), (.3, 1, 0))):
        bee(m, at, way, {"chest": 1})


PADS = Shoulders([(1.446, .110, .098, -.006), (1.414, .200, .128, -.004), (1.366, .250, .146, -.002)], .50)


# --- Il tessuto: Ferrovecchio --------------------------------------------------------------------
def paint_metal(rusty):
    """Ferro battuto: rusty = quanta ruggine. Spigoli lucidi, graffi, colature."""
    def go(t):
        p = t["p"]
        out = shade(t, STEEL, .10 + t["lit"] * .80 + (noise(p * 12, 701) - .5) * .26)
        scratch = np.abs(noise(p * (60, 9, 60), 703) - .5) < .007
        out = np.where(scratch[:, None], shade(t, STEEL, .55 + t["lit"] * .5), out)
        k = noise(p * (6, 4, 6), 705) * .78 + noise(p * 24, 706) * .22 + (1 - t["dark"]) * .45 + rusty
        out = np.where((k > .56)[:, None], shade(t, RUST, .12 + t["lit"] * .74 + (noise(p * 18, 707) - .5) * .34 + (k - .56) * .6), out)
        pit = noise(p * 40, 709) > .84
        return line(RUST[0], out, pit & (k > .52), .7)
    return go


def edges(t, near=.010):
    d = np.minimum(np.minimum(t["u"], 1 - t["u"]) * t["w"], np.minimum(t["v"], 1 - t["v"]) * t["h"])
    return d < near, d


def paint_plate(rusty):
    metal = paint_metal(rusty)

    def go(t):
        out = metal(t)
        edge, d = edges(t)
        if t["name"] in ("skull", "bracer", "couter", "poleyn"):
            return out
        out = np.where((edge & (noise(t["p"] * 30, 711) > .35))[:, None], shade(t, STEEL, .52 + t["lit"] * .5), out)
        out = line(RUST[0], out, (d > .012) & (d < .018), .5)
        nail = (np.abs(d - .030) < .008) & (np.abs(np.mod((t["u"] * t["w"] + t["v"] * t["h"]) / .062, 1) - .5) < .13)
        return np.where(nail[:, None], shade(t, STEEL, .60 + t["lit"] * .5), out)
    return go


def paint_jaw(t):
    p = t["p"]
    out = paint_metal(-.06)(t)
    a = np.degrees(np.arctan2(p[:, 0], p[:, 2]))
    # Il labbro lucido, consumato dai colpi; sotto, i fori per respirare da una parte sola.
    lip = 1.630 + .074 * np.exp(-(np.radians(a) / .62) ** 2)
    out = np.where((np.abs(p[:, 1] - lip) < .013)[:, None], shade(t, STEEL, .56 + t["lit"] * .5), out)
    hole = (np.abs(np.mod(a / 9, 1) - .5) < .17) & (np.abs(np.mod(p[:, 1] / .026, 1) - .5) < .19) & (a > 14) & (a < 50) & (p[:, 1] > 1.505) & (p[:, 1] < 1.592)
    out = line(RAG[0], out, hole)
    # Tre colpi di spada che non l'hanno aperto.
    for y0, k in ((1.600, .0016), (1.560, .0022), (1.535, .0012)):
        cut = (np.abs(p[:, 1] - y0 - (a + 30) * k) < .0036) & (a < -4) & (a > -40)
        out = np.where(cut[:, None], shade(t, STEEL, .85 + t["lit"] * .3), out)
    return out


def paint_breast(t):
    p = t["p"]
    out = paint_plate(-.10)(t)
    x, y = p[:, 0], p[:, 1]
    out = np.where(((np.abs(x) < .007) & (y > 1.07))[:, None], shade(t, STEEL, .62 + t["lit"] * .5), out)
    # Lo squarcio al fianco, ricucito con le graffe.
    away = y - 1.200 - (x - .085) * 1.3
    cut = (np.abs(away) < .009) & (x > .035) & (x < .135)
    staple = (np.abs(away) < .024) & (x > .035) & (x < .135) & (np.abs(np.mod(x / .024, 1) - .5) < .16)
    out = line(RAG[0], out, cut)
    out = np.where(staple[:, None], shade(t, STEEL, .72 + t["lit"] * .4), out)
    # Un sole graffiato via: resta il segno di chi serviva.
    r, q = np.hypot(x + .070, y - 1.225), np.arctan2(y - 1.225, x + .070)
    sun = ((np.abs(r - .026) < .0045) | ((r > .034) & (r < .052) & (np.abs(np.mod(q / (np.pi / 4), 1) - .5) < .16))) & (noise(p * 40, 713) > .36)
    return line(RUST[0], out, sun, .8)


def paint_maille(t):
    """Maglia di ferro: file di anelli."""
    p = t["p"]
    a = np.arctan2(p[:, 0], p[:, 2]) * .16 if not t["name"].startswith(("hand", "thumb")) else p[:, 2]
    row = np.floor(p[:, 1] / .0125)
    x = np.abs(np.mod(a / .0145 + .5 * np.mod(row, 2), 1) - .5) * 2
    y = np.abs(np.mod(p[:, 1] / .0125, 1) - .5) * 2
    link = np.hypot(x, y)
    out = shade(t, STEEL, .06 + t["lit"] * .46 + .26 * (np.abs(link - .72) < .25))
    return np.where((noise(p * 12, 715) > .60)[:, None], shade(t, RUST, .14 + t["lit"] * .42 + .22 * (np.abs(link - .72) < .25)), out)


def paint_blade(t):
    p = t["p"]
    out = shade(t, STEEL, .34 + t["lit"] * .66 + (noise(p * 30, 717) - .5) * .3)
    return np.where((noise(p * 15, 719) > .52)[:, None], shade(t, RUST, .30 + t["lit"] * .55), out)


def paint_tatter(t):
    p, y = t["p"], t["p"][:, 1]
    out = shade(t, RAG, .16 + t["lit"] * .66 + folds(p, np.array((8, 1.3, 8)), 721) * .62 - wear(t) * .30)
    # La ruggine cola dalle piastre sulla stoffa.
    drip = (noise(p * (24, 1.5, 24), 723) > .62) & (y > .40 + .30 * noise(p * (9, 0, 9), 724))
    out = np.where(drip[:, None], shade(t, RUST, .16 + t["lit"] * .42), out)
    mud = smooth(.52, .26, y) + (noise(p * 13, 725) - .5) * .8 > .55
    return np.where(mud[:, None], shade(t, RAG, .10 + t["lit"] * .38), out)


# --- Il tessuto: Risanato ------------------------------------------------------------------------
def paint_mask(t):
    """Smalto bianco crepato, con un occhio solo scavato e niente bocca."""
    p = t["p"]
    out = shade(t, BONE, .26 + t["lit"] * .66 + (noise(p * 20, 731) - .5) * .20 - .30 * smooth(1.53, 1.46, p[:, 1]))
    craze = np.abs(noise(p * 26, 733) - .5) < .016
    out = line(BONE[1], out, craze & (noise(p * 9, 734) > .45), .7)
    stain = noise(p * (13, 6, 13), 735) > .68
    out = np.where(stain[:, None], shade(t, GAUZE, .30 + t["lit"] * .50), out)
    if t["name"] == "mask":
        x, y = p[:, 0], p[:, 1]
        # L'orbita: una goccia nera che cola.
        eye = np.hypot((x - .056) / .031, (y - 1.690 + (x - .056) * .25) / .019) < 1
        around = np.hypot((x - .056) / .043, (y - 1.690 + (x - .056) * .25) / .031) < 1
        out = line(BONE[1], out, around, .55)
        out = line(THREAD[0], out, eye)
        tear = (np.abs(x - .060 - .004 * np.sin(y * 90)) < .0065 * smooth(1.50, 1.65, y) + .001) & (y < 1.690) & (y > 1.520)
        out = line(THREAD[0], out, tear)
        # Il punto dove c'era la bocca, cucita.
        mouth = np.abs(x) < .040
        out = line(BONE[1], out, mouth & (np.abs(y - 1.522 - x * x * 3) < .0035), .8)
    return out


def paint_nothing(t):
    return shade(t, THREAD, .02 + t["lit"] * .20)


def paint_gauze(t):
    """Garza: trama grossa, bordi sfilacciati, ingiallita."""
    p = t["p"]
    out = shade(t, GAUZE, .20 + t["lit"] * .62 + (noise(p * 60, 741) - .5) * .28 - wear(t) * .35)
    return np.where((noise(p * 11, 743) > .66)[:, None], shade(t, GAUZE, .06 + t["lit"] * .36), out)


def paint_gauzewrap(t):
    """Giri di benda storti, uno sull'altro."""
    pitch = .017 if t["name"].startswith(("digit", "thumb")) else .027
    d = t["v"] * t["h"] + np.abs(t["u"] - .5) * pitch * 1.6
    k = np.mod(d / pitch, 1)
    out = shade(t, GAUZE, .20 + t["lit"] * .56 + .26 * k + (noise(t["p"] * 48, 745) - .5) * .26 - wear(t) * .25)
    out = line(GAUZE[0], out, k < .15, .75)
    tip = t["name"].startswith("digit") & (t["v"] > .80)
    out = np.where(np.broadcast_to(tip, len(k))[:, None], shade(t, THREAD, .30 + t["lit"] * .4), out)
    return np.where((noise(t["p"] * 14, 747) > .68)[:, None], shade(t, GAUZE, .06 + t["lit"] * .34), out)


def sewn(t, out, seed, scale=(5, 3.2, 5)):
    """Le cuciture: righe storte che dividono la stoffa in toppe, col filo nero che le scavalca."""
    p = t["p"]
    f = noise(p * scale, seed) - .5
    wide = np.abs(f)
    out = line(THREAD[1], out, wide < .010, .9)
    beat = np.mod((p[:, 1] + p[:, 0] * .8 + p[:, 2] * .6) / .026, 1)
    return line(THREAD[0], out, (wide < .050) & (np.abs(beat - .5) < .12), .92)


def paint_gown(t):
    p, y = t["p"], t["p"][:, 1]
    fall = folds(p, np.array((8, 1.3, 8)) if y.mean() < 1 else np.array((7, 5, 7)), 751)
    light = .27 + t["lit"] * .64 + fall * .58 - wear(t) * .26
    out = shade(t, BONE, light)
    # Le toppe di un'altra stoffa, dall'altra parte delle cuciture.
    other = noise(p * (5, 3.2, 5), 753) > .5
    out = np.where(other[:, None], shade(t, GAUZE, light - .06), out)
    out = sewn(t, out, 753)
    # Il buio sale dall'orlo.
    dirt = smooth(.68, .26, y) * 1.05 + (noise(p * (11, 6, 11), 755) - .5) * .60
    out = np.where((dirt > .40)[:, None], shade(t, GAUZE, .10 + t["lit"] * .34 + fall * .3), out)
    return np.where((dirt > .74)[:, None], shade(t, THREAD, .24 + t["lit"] * .5), out)


def paint_stole(t):
    p = t["p"]
    out = shade(t, GAUZE, .16 + t["lit"] * .62 + folds(p, np.array((8, 3, 8)), 757) * .58 - wear(t) * .34)
    out = sewn(t, out, 759, (7, 7, 7))
    end = (t["v"] > .62) if t["name"] == "strip" else (t["v"] < -1)
    return np.where((end & (noise(p * 24, 761) > .35))[:, None], shade(t, THREAD, .26 + t["lit"] * .5), out)


# --- Il tessuto: Apicoltore ----------------------------------------------------------------------
def paint_skep(t):
    """Cordoni di paglia legati: i fili girano, ogni tanto una legatura."""
    p = t["p"]
    a = np.degrees(np.arctan2(p[:, 0], p[:, 2]))
    straw = noise(np.stack([a * .05, p[:, 1] * 130, np.zeros(len(a))], 1), 771)
    out = shade(t, STRAW, .10 + t["lit"] * .58 + (straw - .5) * .62 - wear(t) * .25)
    row = np.floor((p[:, 1] - 1.700) / .0435)
    tie = np.abs(np.mod(a / 15 + .5 * np.mod(row, 2), 1) - .5) < .10
    out = line(STRAW[0], out, tie, .62)
    deep = np.abs(np.mod((p[:, 1] - 1.7005) / .0435, 1) - .5) > .40
    out = line(STRAW[0], out, deep & (p[:, 1] < 1.90), .7)
    # Il miele che trasuda.
    wet = noise(p * (16, 3, 16), 773) > .80
    return np.where(wet[:, None], shade(t, HONEY, .20 + t["lit"] * .62), out)


def paint_strawbrim(t):
    p = t["p"]
    a = np.arctan2(p[:, 0], p[:, 2])
    straw = noise(np.stack([a * 34, np.hypot(p[:, 0], p[:, 2]) * 7, np.zeros(len(a))], 1), 775)
    out = shade(t, STRAW, .02 + t["lit"] * .50 + (straw - .5) * .70)
    return np.where((t["v"] > .90)[:, None], shade(t, STRAW, .44 + t["lit"] * .5), out)


def paint_veil(t):
    """Rete fitta: si vedono le pieghe, i fili, e il buio dietro."""
    p = t["p"]
    a = np.arctan2(p[:, 0], p[:, 2])
    fold = np.cos(a * 11 + np.sin(p[:, 1] * 16) * .8)
    v = .40 + t["lit"] * .50 + fold * .20
    x, y = a * .22 / .0085, p[:, 1] / .0085
    hole = (np.abs(np.mod(x + y, 1) - .5) < .33) & (np.abs(np.mod(x - y, 1) - .5) < .33)
    out = shade(t, SMOCK, v)
    out = np.where(hole[:, None], shade(t, SMOCK, .08 + t["lit"] * .22 + fold * .10), out)
    return np.where((p[:, 1] < 1.506)[:, None], shade(t, SMOCK, .20 + t["lit"] * .42 + fold * .22), out)


def paint_hivedoor(t):
    v = t["v"]
    p = t["p"]
    out = shade(t, STRAW, .30 + t["lit"] * .6 + (noise(p * 60, 777) - .5) * .4)
    inside = v > .46
    middle = p[v > .95].mean(axis=0) if (v > .95).any() else p.mean(axis=0)
    r = np.linalg.norm((p - middle)[:, :2], axis=1)
    out = np.where(inside[:, None], shade(t, HONEY, .60 - r * 12), out)
    return line(HIVE, out, inside & (r < .029))


def paint_honey(t):
    """Lucido: scuro ai lati, un riflesso chiaro."""
    out = shade(t, HONEY, .30 + t["lit"] * .62 + (noise(t["p"] * 30, 779) - .5) * .2)
    return np.where((np.abs(t["u"] - .55) < .07)[:, None], shade(t, HONEY, .95 + t["lit"] * .3), out)


def paint_bee(t):
    band = np.mod(t["v"] * 5, 1) < .5
    return np.where(band[:, None], shade(t, HONEY, .62 + t["lit"] * .5), shade(t, THREAD, .10 + t["lit"] * .4))


def comb_of(t, size=.0135):
    """Le celle: 0 in mezzo, 1 sulla parete; e un numero per cella."""
    x, y = t["u"] * t["w"] / size, t["v"] * t["h"] / size
    best, who = np.full(len(x), 9.0), np.zeros(len(x))
    second = np.full(len(x), 9.0)
    row = np.floor(y / .866)
    for dr in (-1, 0, 1, 2):
        r = row + dr
        shift = .5 * np.mod(r, 2)
        near = np.round(x - shift)
        for dc in (-1, 0, 1):
            d = np.hypot(x - near - dc - shift, y - r * .866)
            second = np.where(d < best, best, np.minimum(second, d))
            who = np.where(d < best, np.mod((near + dc) * 12.9898 + r * 78.233, 7.13) / 7.13, who)
            best = np.minimum(best, d)
    return 1 - np.clip((second - best) * 2.2, 0, 1), who


def paint_comb(t):
    wall, who = comb_of(t)
    full = who > .34
    out = np.where(full[:, None], shade(t, HONEY, .42 + t["lit"] * .52 + (who - .6) * .3), shade(t, HONEY, .05 + t["lit"] * .2))
    return np.where((wall > .56)[:, None], shade(t, STRAW, .42 + t["lit"] * .55), out)


def paint_frame(t):
    out = paint_comb(t)
    edge, _ = edges(t, .016)
    return np.where(edge[:, None], paint_wood(t), out)


def paint_wood(t):
    grain = noise(np.stack([t["u"] * 9, t["v"] * 3, t["p"][:, 0] * 4], 1), 781)
    return shade(t, WOOD, .22 + t["lit"] * .62 + (grain - .5) * .5)


def paint_smock(t):
    """Tela cruda, gonfia: pieghe corte dove è stretta, miele e fumo addosso."""
    p, y = t["p"], t["p"][:, 1]
    low = y.mean() < .98
    f = folds(p, np.array((9, 1.8, 9)) if low else np.array((8, 6, 8)), 783)
    out = shade(t, SMOCK, .18 + t["lit"] * .66 + f * .60 - wear(t) * .26)
    if t["name"] == "smock":
        out = line(SMOCK[0], out, (p[:, 2] > 0) & (np.abs(p[:, 0]) < .006), .8)
        for k in range(4):
            out = line(WOOD[4], out, (p[:, 2] > 0) & (np.hypot(p[:, 0] - .020, y - 1.340 + k * .078) < .010))
    wet = noise(p * (15, 2.0, 15), 785) > .80
    out = np.where(wet[:, None], shade(t, HONEY, .10 + t["lit"] * .46 + (noise(p * 30, 786) - .5) * .2), out)
    smoke = smooth(.70, .42, y) + (noise(p * 12, 787) - .5) * .8 > .62
    return np.where(smoke[:, None], shade(t, SMOCK, .02 + t["lit"] * .32), out)


def paint_honeyhand(t):
    out = tm.paint_glove(SMOCK[:5], .14)(t)
    if not t["name"].startswith("hand"):
        return out
    dip = t["v"] + (noise(t["p"] * 26, 791) - .5) * .35 > .72
    return np.where(dip[:, None], shade(t, HONEY, .26 + t["lit"] * .66), out)


def paint_smoker(t):
    p = t["p"]
    out = shade(t, SMOCK, .16 + t["lit"] * .80 + (noise(p * 30, 793) - .5) * .34)
    out = np.where((noise(p * 16, 795) > .56)[:, None], shade(t, WOOD, .24 + t["lit"] * .55), out)
    return line(THREAD[0], out, p[:, 1] > p[:, 1].max() - .020, .6)


tm.PAINTERS.update(
    plate=paint_plate(-.10), rustplate=paint_plate(.12), jaw=paint_jaw, breast=paint_breast, maille=paint_maille, blade=paint_blade, tatter=paint_tatter,
    plateedge=lambda t: np.where((noise(t["p"] * 20, 727) > .60)[:, None], shade(t, RUST, .34 + t["lit"] * .6), shade(t, STEEL, .30 + t["lit"] * .70)), glint=lambda t: line(GLINT, shade(t, STEEL, .9 + t["lit"]), t["v"] > -1),
    tatterrim=lambda t: shade(t, RAG, .44 + t["lit"] * .5), ragdark=paint_plain(RAG, .02, 729, light=.34),
    mask=paint_mask, maskedge=lambda t: shade(t, BONE, .52 + t["lit"] * .45), nothing=paint_nothing, gauze=paint_gauze, gauzewrap=paint_gauzewrap, gown=paint_gown, stole=paint_stole,
    gownrim=lambda t: shade(t, GAUZE, .24 + t["lit"] * .5), thread=lambda t: shade(t, THREAD, .30 + t["lit"] * .7),
    skep=paint_skep, strawbrim=paint_strawbrim, veil=paint_veil, hivedoor=paint_hivedoor, honey=paint_honey, bee=paint_bee, beewing=lambda t: shade(t, GAUZE, .50 + t["lit"] * .5), comb=paint_comb, frame=paint_frame, woodplain=paint_wood,
    smock=paint_smock, smockglove=paint_smock, smockrim=lambda t: shade(t, SMOCK, .52 + t["lit"] * .5), honeyhand=paint_honeyhand, smoker=paint_smoker, bellows=paint_strap, beeyoke=lambda t: shade(t, LEATHER, leather(t, 797, .14)))

# Il cappotto, i calzoni e gli stivali di sempre, tinti per il set.
DYES = dict(
    scrap=dict(COAT=RAG, PANTS=RAG[:5], SHIRT=RAG[:4], LINING=RAG[:4], LEATHER=hexes("070504 150e0a 281a12 402b1d 5e4430"), MUD=RAG[:5]),
    healed=dict(COAT=BONE, PANTS=hexes("0a0907 1d1914 383227 5a5242 7c7260"), SHIRT=GAUZE[:4], LINING=THREAD[:4], LEATHER=THREAD, MUD=THREAD),
    bees=dict(COAT=SMOCK, PANTS=SMOCK[:5], SHIRT=SMOCK[:4], LINING=SMOCK[:4], LEATHER=hexes("090604 19100a 30200f 4e361c 70522f"), MUD=SMOCK[:5]))

SETS = dict(
    scrap=("Ferrovecchio", head_scrap, hands_scrap, dress_scrap),
    healed=("Risanato", head_healed, hands_healed, dress_healed),
    bees=("Apicoltore", head_bees, hands_bees, dress_bees))
# I vestiti senza lo spacco dietro.
CLOSED_BACK = ("healed", "bees")
