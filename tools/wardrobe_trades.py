"""I tre mestieri (passo V2): Fornaciaio (Fuoco), Minatore (Terra), Tempestaio (Fulmine)."""
from wardrobe_core import *

# --- Colori: dal più scuro al più chiaro ---------------------------------------------------------
IRON = hexes("050505 0f0f0f 1c1b1a 2c2a28 433e39 645b51")
SCORCH = hexes("060403 110a07 20140d 352217 503624 725039")
EMBERS = hexes("1c0903 4a1706 8c300b c2590f e08a2e")
CHAR = hexes("060505 0d0c0b 171513 23201d 322d28")
EARTH = hexes("0a0806 1a140d 2f2417 493923 6a5535 8f774d")
CANVAS = hexes("0b0a08 1b1813 302b21 4a4333 696049 8b8163")
OCHRE = hexes("1d1105 40260a 6e4412 9c671f c08d3c")
HEMP = hexes("15100a 33281a 57462f 7d684a a08b69")
STONE = hexes("0c0b0a 1e1c19 36322c 524c42 736b5c 978d7a")
TIN = hexes("0c0b09 1f1c17 37322a 544c3f 766c59 9c9078")
WAX = hexes("2a2115 5b4a30 8d7750 b9a272 d6c391")
SOOTSKIN = hexes("0c0908 221a15 3e3028 604c3f 85705d")
SLICKER = hexes("0a0804 1c1608 382b0e 5a4617 7d6424 a08537")
COPPER = hexes("120703 301509 5a2b13 8a4a22 b87c4a")
GUM = hexes("050606 0c0e0d 171918 252826 383c38")
CLAY = hexes("1b1712 40382c 6c6150 988b75 bfb298")
# Quello che brilla da solo.
COAL = np.array([255, 146, 52], float)
LANTERN = np.array([242, 208, 128], float)
SPARK = np.array([250, 236, 150], float)
tm.GLOWS += [COAL, LANTERN, SPARK]


# --- Il Fornaciaio --------------------------------------------------------------------------------
def head_smith(m):
    """La testa è una stufa: un barile di ferro coi chiodi, lo sportello con la fessura che arde e il
    comignolo storto."""
    cowl(m, "char")
    n = 12
    barrel = [(1.815, .004, 0), (1.808, .078, 0), (1.786, .120, 0), (1.770, .138, 0), (1.640, .142, .002), (1.530, .136, .004), (1.496, .148, .006), (1.490, .122, .006)]
    m.sheet("helmet", [ring((0, y, z - .004), r, r * 1.06, n, 15) for y, r, z in barrel], lambda r, c: HEAD, True, density=1.1, paint="stove")
    # Lo sportello: una lastra curva davanti, staccata, col bordo che si vede.
    degrees = np.linspace(-58, 58, 7)
    rows = []
    for y, out in ((1.762, .144), (1.700, .158), (1.640, .172), (1.590, .178), (1.500, .186), (1.470, .188)):
        rows.append([(out * np.sin(np.radians(d)), y - .016 * (abs(d) > 50) * (y < 1.5), .004 + (out * 1.08 + .012 * (1 - (d / 58) ** 2)) * np.cos(np.radians(d))) for d in degrees])
    rows = np.array(rows)
    m.sheet("door", rows, lambda r, c: HEAD, False, False, density=1.9, paint="stovedoor")
    edge = [(0, c) for c in range(7)] + [(r, 6) for r in range(1, 6)] + [(5, c) for c in range(5, -1, -1)] + [(r, 0) for r in range(4, 0, -1)]
    lip = np.array([rows[q] for q in edge])
    back = np.stack([lip[:, 0] * .90, lip[:, 1], (lip[:, 2] - .004) * .90 + .004], 1)
    m.sheet("doorlip", [np.append(lip, lip[:1], 0), np.append(back, back[:1], 0)], lambda r, c: HEAD, False, True, paint="ironedge")
    # La visiera sopra la fessura e i due cardini.
    brow = [(.162 * np.sin(np.radians(d)), 1.698 - .010 * (d / 50) ** 2, .018 + .170 * np.cos(np.radians(d))) for d in np.linspace(-50, 50, 6)]
    snake(m, "brow", brow, [(.010, .008)] + [(.012, .011)] * 4 + [(.010, .008)], 4, lambda k: HEAD, "ironedge", front=(0, 1, 0))
    for y in (1.725, 1.545):
        tm.box(m, (-.150, y, .078), (.020, .022, .020), HEAD, "ironedge", turn=-60)
    # Il comignolo: esce dalla nuca, fa un gomito all'indietro ed è spezzato di sbieco; dentro, un resto di brace.
    pipe = [(.034, 1.760, -.074), (.040, 1.850, -.092), (.060, 1.925, -.130), (.086, 1.990, -.176)]
    snake(m, "pipe", pipe, [.056, .050, .050, .053], 8, lambda k: HEAD, "pipe", density=1.1, closed_end=False)
    way = np.array((.026, .065, -.046)) / np.linalg.norm((.026, .065, -.046))
    side = np.cross(way, (0, 0, 1))
    side /= np.linalg.norm(side)
    ahead = np.cross(side, way)
    teeth = (.045, .012, .060, .020, .095, .050, .105, .030)
    root = np.array(pipe[-1])
    turn = [side * np.sin(a) + ahead * np.cos(a) for a in np.arange(8) * 2 * np.pi / 8]
    rows = [[root + q * .053 for q in turn], [root + q * .056 + way * t for q, t in zip(turn, teeth)], [root + q * .044 + way * (t - .004) for q, t in zip(turn, teeth)], [root + q * .040 for q in turn], [root] * 8]
    m.sheet("pipeend", rows, lambda r, c: HEAD, True, True, paint="pipeend", settled=True)
    for (x, y, z), r in (((.036, 1.800, -.080), .064), ((.074, 1.960, -.154), .061)):
        lean_ = axis_rot((1, 0, 0), -14 if y < 1.9 else -34)
        m.sheet("pipering", [(ring((0, up, 0), r - less, r - less, 8, 22.5)) @ lean_.T + (x, y, z) for up, less in ((.014, .012), (.012, 0), (-.012, 0), (-.014, .012))], lambda r, c: HEAD, True, paint="ironedge")


def hands_smith(m):
    """Guanti da forgia: il cuoio si apre a imbuto sul gomito, tre lame di ferro sul dorso."""
    for side in "LR":
        f = tm.sided(side)
        fore = {"fore" + side: 1}
        elbow = lambda d: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        tm.cuffed(m, "forge", side, [(.345, .072, .076), (.292, .114, .118), (.284, .124, .128), (.300, .126, .130), (.390, .096, .100), (.470, .080, .084), (.525, .066, .070)], elbow, "forge", 1.2)
        for d, wide, long in ((.330, .062, .120), (.410, .054, .110), (.485, .048, .100)):
            far = np.interp(d, (.30, .39, .47, .525), (.128, .100, .086, .072)) + .006
            plate(m, "lame", f(tm.along(d - .012) - INWARD * far), f(ARM + INWARD * .22), f(-INWARD), long, wide, lambda s, d=d: elbow(d + .1 * s), "ironlame", lift=.012, both=True, crease=.16)
        tm.hand(m, side, 1.36, "forgehand")
        plate(m, "lame", f(tm.along(UPPER + FORE + .015) - INWARD * .046), f(ARM + INWARD * .10), f(-INWARD), .115, .052, lambda s: {"hand" + side: 1}, "ironlame", lift=.010, both=True, crease=.16)


YOKE = Shoulders([(1.440, .108, .098, -.006), (1.405, .192, .118, -.004), (1.345, .250, .150, -.010), (1.225, .268, .206, -.018)], .72)
# Il grembiule strappato e bruciato: quanto manca all'orlo, colonna per colonna.
BURNT = dict(L=(.09, .02, .10, .03, .07, .01), R=(.02, .08, .00, .09, .02, .06))


def dress_smith(m):
    """Il grembiule spaccato dei maniscalchi: davanti due lastre di cuoio legate alle cosce, ai lati due
    falde lunghe e bruciate; giogo di cuoio sulle spalle, tenaglie e martello alla cintura."""
    underneath(m, CLOSED_THIGH)
    shell(m, "vest", [(1.400, .100, .090, -.004), (1.350, .176, .116, 0), (1.250, .182, .136, .004), (1.120, .160, .124, .004), (1.010, .158, .126, .002), (.930, .172, .134, .002), (.880, .164, .128, .002)], "scorch")
    # La pettorina sopra il giubbotto, che continua nel grembiule.
    degrees = np.linspace(-62, 62, 7)
    bib = [(1.330, .186, .134), (1.240, .194, .152), (1.120, .174, .142), (1.020, .172, .144), (.950, .186, .152)]
    m.sheet("bib", [[(rx * np.sign(d) * abs(np.sin(np.radians(d))) ** .9, y, rz * np.cos(np.radians(d)) ** .8 + .004) for d in degrees] for y, rx, rz in bib], lambda r, c: blend(BODY, bib[r][0]), False, False, density=1.1, paint="apron")
    for side in "LR":
        f = tm.sided(side)
        bend = [(.80, {"thigh" + side: 1}), (.93, {"hips": .55, "thigh" + side: .45}), (.98, {"hips": 1})]
        # Il centro della coscia, quanto sporge davanti, e da che verso a che verso la copre.
        rows = []
        for k, (y, x, r, z, low, high) in enumerate(((.79, .087, .070, .008, -50, 2), (.75, .089, .076, .006, -52, 8), (.69, .091, .086, .010, -54, 16), (.61, .094, .102, .016, -56, 24), (.50, .097, .116, .022, -56, 26), (.36, .099, .138, .030, -52, 26))):
            q = np.radians(np.linspace(low, high, 6))
            torn = np.array((.03, .00, .05, .015, .06, .02)) * (k == 5)
            rows.append(np.array([f(p) for p in np.stack([x + r * np.sin(q), y + torn, z + r * np.cos(q)], 1)]))
        rows = np.array(rows)
        w = lambda r, c, g=rows, b=bend: blend(b, g[r, c][1])
        m.sheet("split" + side, rows, w, False, side == "R", density=1.1, paint="apron")
        m.sheet("splitin" + side, rows[:, ::5] - (0, 0, .012), lambda r, c, g=rows, b=bend: blend(b, g[r, c * 5][1]), False, side == "L", density=.5, paint="char")
        for y in (.66, .50):
            loop(m, "cinch", f(np.array((.097, y, .016))), (.074, 0, 0), (0, 0, .102), .007, lambda p, s=side: {"thigh" + s: 1}, "strap", 10, 4)
    columns = (34, 54, 76, 99, 123, 148)
    hem = lambda d, side: .235 + .14 * smooth(86, 148, d) + BURNT[side][columns.index(d)]
    skirt(m, "apron", columns, (.985, .905, .800, .690, .580, .470, .350, .235), lambda y: .034 + .022 * smooth(.95, .30, y), hem, "apron", "char", "apronrim", .010)
    m.sheet("belt", [ring((0, y, .004), rx, rz, 12, 15) for y, rx, rz in ((1.012, .180, .150), (.952, .192, .158))], lambda r, c: {"hips": .6, "spine": .4}, True, paint="strap")
    tm.box(m, (0, .982, .160), (.040, .036, .014), {"hips": .6, "spine": .4}, "ironedge", density=1.4)
    YOKE.sheet(m, "mantle", 13, 26, "yoke", "char")
    # Tre falde di cuoio per spalla, una sull'altra: le schegge si fermano lì.
    for s in (1, -1):
        for k, (y, length, wide) in enumerate(((1.392, .145, .088), (1.330, .150, .096), (1.272, .105, .096))):
            for deg in (62, 96, 130):
                p, away = YOKE.at(y, deg, .006 + .004 * (2 - k))
                below, _ = YOKE.at(y - .08, deg, .010)
                flip = np.array((s, 1, 1))
                w = {"chest": .3, "arm" + "LR"[s < 0]: .7} if deg < 120 else YOKE.weights(p * flip)
                plate(m, "guard", p * flip, (below - p) * flip, away * flip, length, wide * .62, lambda t, w=w: w, "guard", lift=.010, crease=.06, density=1.0)
    # Le cinghie incrociate sulla schiena.
    for s in (1, -1):
        path = [(.120 * s, 1.300, -.146), (.055 * s, 1.200, -.152), (-.030 * s, 1.100, -.142), (-.105 * s, 1.005, -.138)]
        snake(m, "band", path, [(.020, .008)] * 4, 4, lambda k, p=path: blend(BODY, p[k][1]), "band_strap", front=(0, 0, -1))
    # Le tenaglie a destra, il martello a sinistra: seguono la stoffa del fianco.
    for bend in (1, -1):
        jaw = [skirt_at(y, 78 + d * bend, "R", .066 - .002 * k) for k, (y, d) in enumerate(((.990, 5), (.900, 3), (.800, 0), (.770, -2), (.735, -7), (.690, -8), (.655, -2)))]
        snake(m, "tongs", jaw, [.008, .009, .011, .012, .010, .008, .005], 4, lambda k: hung(.88, 78, "R"), "ironedge")
    haft = [skirt_at(y, 96, "L", .064) for y in (.700, .820, .940, 1.010)]
    snake(m, "haft", haft, [.012, .013, .012, .011], 5, lambda k: hung(.88, 96, "L"), "haft")
    tm.box(m, skirt_at(1.030, 96, "L", .068), (.034, .034, .068), hung(.95, 96, "L"), "ironedge", density=1.2)


# --- Il Minatore ----------------------------------------------------------------------------------
def head_miner(m):
    """L'elmetto ammaccato con la tesa che scende sulla nuca, la lampada accesa, due mozziconi di candela;
    il viso nero di fuliggine dietro il fazzoletto."""
    tm.face(m)
    m.parts[-1]["paint"] = "sootface"
    # Il fazzoletto: copre naso e bocca, annodato dietro.
    rows = []
    for front, back, rx, rz, cz in ((1.606, 1.575, .098, .119, .010), (1.560, 1.545, .099, .124, .012), (1.510, 1.505, .094, .116, .008), (1.440, 1.450, .080, .098, .000)):
        r = ring((0, 0, cz), rx, rz, 10, 180)
        r[:, 1] = back + (front - back) * (.5 + .5 * np.cos(np.arange(10) * 2 * np.pi / 10 + np.pi))
        rows.append(r)
    m.sheet("kerchief", rows, lambda r, c: HEAD if r < 2 else {"head": .7, "neck": .3}, True, density=1.4, paint="kerchief")
    for s in (1, -1):
        plate(m, "knot", (.006 * s, 1.562, -.108), (.55 * s, -.8, -.35), (0, .2, -1), .105, .026, lambda t: HEAD, "kerchief", both=True)
    n = 14
    a = np.arange(n) * 2 * np.pi / n + np.pi
    tilt = axis_rot((1, 0, 0), 3) @ axis_rot((0, 0, 1), 3)
    middle = np.array((0, 1.678, -.010))

    def turn(r, y, dent=0.0, droop=0.0, tail=0.0):
        s, c = np.sin(a), np.cos(a)
        far = r * (1 + tail * smooth(.2, -1, c))
        p = np.stack([far * s, np.full(n, y) - dent * np.exp(-((s - .75) / .45) ** 2 - ((c - .3) / .6) ** 2) - droop * smooth(.1, -1, c), far * 1.10 * c], 1)
        return p @ tilt.T + middle

    m.sheet("crown", [turn(.003, .142), turn(.064, .136, .022), turn(.104, .106, .040), turn(.126, .056, .018), turn(.131, 0)], lambda r, c: HEAD, True, density=1.15, paint="helmettin")
    m.sheet("brim", [turn(.128, .008), turn(.165, -.008, 0, .010, .15), turn(.192, -.020, 0, .034, .38)], lambda r, c: HEAD, True, paint="helmettin")
    m.sheet("under", [turn(.192, -.020, 0, .034, .38), turn(.190, -.030, 0, .034, .38), turn(.160, -.018, 0, .010, .15), turn(.118, -.004)], lambda r, c: HEAD, True, density=.7, paint="dark", settled=True)
    # La cresta di latta, dalla fronte alla nuca.
    comb = [tilt @ np.array((0, y, z)) + middle for y, z in ((.040, .150), (.110, .112), (.146, .040), (.150, -.040), (.112, -.112), (.036, -.150))]
    snake(m, "comb", comb, [(.010, .010), (.012, .018), (.013, .022), (.013, .022), (.012, .018), (.010, .010)], 4, lambda k: HEAD, "helmettin", front=(0, 1, 1))
    # La lampada: staffa, corpo, vetro acceso.
    at = tilt @ np.array((0, .052, .134)) + middle
    tm.box(m, at + (0, -.010, .004), (.030, .050, .016), HEAD, "lampbody")
    puck(m, "lamp", at + (0, .004, .014), (0, .06, 1), .052, .062, HEAD, "lamp", 9, .78, sunk=.30, density=2.0)
    snake(m, "lamptop", [at + (0, .050, .040), at + (0, .078, .038), at + (0, .092, .038)], [.022, .016, .020], 6, lambda k: HEAD, "lampbody")
    for x, z, high, r in ((-.074, .030, .070, .017), (-.092, -.022, .044, .019), (-.056, -.018, .088, .014)):
        root = tilt @ np.array((x, .100 - .55 * (abs(x) - .056), z)) + middle
        snake(m, "candle", [root, root + (.002, high * .5, 0), root + (0, high, .002)], [r * 1.35, r, r * .92], 6, lambda k: HEAD, "candle")


def hands_miner(m):
    """Braccia fasciate di tela e pietre vere legate sulle nocche."""
    rng = np.random.default_rng(31)
    for side in "LR":
        f = tm.sided(side)
        fore, w = {"fore" + side: 1}, {"hand" + side: 1}
        elbow = lambda d: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        tm.cuffed(m, "wrapping", side, [(.320, .070, .074), (.335, .080, .084), (.372, .076, .080), (.420, .080, .084), (.468, .068, .072), (.525, .060, .064)], elbow, "wrapping", 1.2)
        tm.hand(m, side, 1.22, "canvashand")
        for k, z in enumerate((-.046, -.002, .044)):
            spot = tm.along(UPPER + FORE + .104 + .012 * (k == 1)) - INWARD * .034 + (0, 0, z)
            rock(m, "stone", f(spot), np.array((.040, .046, .034)) * rng.uniform(.88, 1.18), w, "stone", 40 + k + 7 * (side == "R"))
        rock(m, "stone", f(tm.along(UPPER + FORE + .040) - INWARD * .036), np.array((.050, .046, .054)), w, "stone", 47 + 5 * (side == "R"))
        # La corda che le tiene: due giri sul palmo, uno al polso.
        for d, high, deep in ((.066, .058, .072), (.122, .056, .074), (.000, .046, .058)):
            loop(m, "cord", f(tm.along(UPPER + FORE + d) - INWARD * .010), f(INWARD * high), f(np.array((0, 0, deep))), .0085, lambda p: w, "ropelight", 9, 4)


PADS = Shoulders([(1.444, .110, .098, -.006), (1.412, .194, .122, -.004), (1.360, .244, .136, -.004)], .45)


def dress_miner(m):
    """Giacca corta di tela, calzoni larghi con le ginocchiere, la corda a tracolla, i picchetti alla cintura
    e il piccone sulla schiena."""
    tm.legs(m, CLOSED_THIGH)
    for side in "LR":
        f = tm.sided(side)
        tm.sleeve(m, side, [(-.030, .046, .064), (.015, .080, .090), (.08, .086, .092), (.17, .078, .084), (.25, .074, .080), (.30, .070, .072), (.38, .064, .066), (.440, .064, .066)], "jacketsleeve")
        leg = [(.78, .088, .046, .052, .000), (.735, .092, .060, .066, .004), (.66, .098, .074, .080, .008), (.55, .105, .090, .096, .016), (.47, .110, .096, .102, .012), (.41, .110, .102, .108, .004), (.385, .110, .086, .090, .002)]
        bend = [(0.40, {"shin" + side: 1}), (0.475, {"shin" + side: .5, "thigh" + side: .5}), (0.55, {"thigh" + side: 1}), (0.80, {"thigh" + side: 1}), (0.93, {"hips": .7, "thigh" + side: .3})]
        m.sheet("wide" + side, np.array([f(ring((x, y, z), rx, rz, 8, 22.5)) for y, x, rx, rz, z in leg]), lambda r, c, g=leg, w=bend: blend(w, g[r][0]), True, side == "R", paint="canvas")
        puck(m, "kneepad", f(np.array((.108, .520, .096))), (0, .10, 1), .058, .030, {"shin" + side: .5, "thigh" + side: .5}, "kneepad", 6, .74, sunk=-.35, density=1.5)
        loop(m, "cord", f(np.array((.107, .505, .012))), (.102, 0, 0), (0, 0, .110), .008, lambda p: {"shin" + side: .5, "thigh" + side: .5}, "ropelight", 10, 4)
    shell(m, "jacket", [(1.415, .088, .084, -.004), (1.365, .176, .120, 0), (1.270, .196, .148, .002), (1.140, .188, .142, .008), (1.030, .176, .138, .006), (.960, .184, .146, .002)], "jacket")
    ragged = dict(L=(0, .02, .00, .03, .01, .02, .00), R=(.02, .00, .03, .00, .02, .01, .03))
    columns = (44, 62, 83, 106, 129, 153, 178)
    skirt(m, "jacket", columns, (.985, .905, .830, .755), lambda y: .040 + .028 * smooth(.98, .76, y), lambda d, side: .755 + ragged[side][columns.index(d)], "jacket", "char", "jacketrim", .010)
    m.sheet("belt", [ring((0, y, .002), rx, rz, 12, 15) for y, rx, rz in ((1.014, .190, .154), (.950, .200, .162))], lambda r, c: {"hips": .6, "spine": .4}, True, paint="strap")
    tm.box(m, (0, .982, .162), (.036, .034, .012), {"hips": .6, "spine": .4}, "tin", density=1.4)
    PADS.sheet(m, "mantle", 11, 30, "yokemine", "char")
    # La corda: tre giri dalla spalla destra al fianco sinistro.
    body = lambda p: blend(BODY, p[1])
    for k in range(3):
        off = (k - 1) * .036
        low, high = np.array((.196, 1.010, 0)), np.array((-.196, 1.385, -.006))
        way = np.array((high - low)[[1, 0, 2]] * (1, -1, 0)) / np.linalg.norm(high - low)
        loop(m, "coil", (low + high) / 2 + way * off + (0, 0, .014), (high - low) / 2 * (1.0 - .03 * abs(k - 1)), (0, 0, .164 + .006 * (k == 1)), .020, body, "rope", 16, 5)
    # I picchetti di ferro, in fila sul fianco destro, col loro anello.
    for deg in (64, 78, 92):
        p = [skirt_at(y, deg, "R", .066 + .006 * (k == 0)) for k, y in enumerate((1.000, .985, .905, .815))]
        snake(m, "peg", p, [.018, .013, .012, .002], 4, lambda k, d=deg: hung(.90, d, "R"), "tin")
    # Il sacco coi sassi, dietro a sinistra.
    c = skirt_at(.90, 128, "L", .085)
    w = hung(.88, 128, "L")
    m.sheet("sack", [ring(c + (0, y, 0), r, r * .82, 7, 10) for y, r in ((.110, .030), (.092, .036), (.078, .026), (.050, .052), (-.010, .076), (-.070, .072), (-.112, .038), (-.118, .003))], lambda r, c_: w, True, paint="sack")
    # Il piccone: il manico sul lato destro della schiena, la testa di traverso dietro la spalla.
    spine = {"chest": .55, "spine": .45}
    foot, head = np.array((-.075, .900, -.205)), np.array((-.255, 1.560, -.238))
    way = (head - foot) / np.linalg.norm(head - foot)
    snake(m, "haft", [foot, foot + way * .22, foot + way * .46, head + way * .050], [.017, .015, .016, .021], 6, lambda k: spine, "haft")
    across = np.cross(way, (0, 0, 1))
    across /= np.linalg.norm(across)
    pick = [head + across * s * .30 - way * .105 * s * s * 1.0 for s in (-1.0, -.66, -.30, 0, .30, .62, .86)]
    snake(m, "pick", pick, [(.003, .003), (.013, .014), (.021, .020), (.026, .025), (.021, .020), (.016, .026), (.004, .036)], 5, lambda k: spine, "pick", front=(0, 0, 1))
    tm.box(m, head, (.032, .034, .030), spine, "tin")


# --- Il Tempestaio --------------------------------------------------------------------------------
def lean(p):
    """Il parafulmine non è dritto: pende un po' indietro e di lato."""
    base = np.array((0, 1.80, -.055))
    return (np.asarray(p, float) - base) @ (axis_rot((0, 0, 1), 6) @ axis_rot((1, 0, 0), -7)).T + base


def head_storm(m):
    """Cappuccio di cerata a punta, una gabbia di rame davanti al buio e il parafulmine con la sua sfera."""
    cowl(m, "void")
    first = len(m.pos)
    before = len(m.parts)
    tm.hood(m)
    # Il cappuccio di sempre, tirato a punta e con la visiera.
    for k in range(first, len(m.pos)):
        x, y, z = m.pos[k]
        up = float(smooth(1.66, 1.78, y))
        m.pos[k] = np.array((x * (1 - .20 * up), y + .085 * up * np.exp(-((z + .035) / .085) ** 2), z + .040 * up * (z > .08)))
    for part in m.parts[before:]:
        part["paint"] = {"hood": "slickhood", "hoodrim": "copperrim"}.get(part["paint"], "void")
    # La gabbia: fili di rame dal bordo di sopra a quello di sotto, e uno di traverso.
    for x in (-.066, -.024, .022, .064):
        top = 1.728 - 6.5 * x * x
        snake(m, "wire", [(x * .92, top, .184), (x * 1.06, 1.650, .172), (x * 1.04, 1.570, .160), (x * .9, 1.500, .142)], [.0055] * 4, 4, lambda k: HEAD, "copper")
    snake(m, "wire", [(-.100, 1.622, .132), (-.050, 1.618, .166), (0, 1.622, .176), (.050, 1.616, .166), (.100, 1.620, .132)], [.0055] * 5, 4, lambda k: HEAD, "copper", front=(0, 1, 0))
    # Tre isolatori di terracotta, l'asta, la sfera di due anelli, la punta.
    stack = [(1.838, .020), (1.846, .046), (1.858, .046), (1.866, .022), (1.876, .022), (1.884, .040), (1.896, .040), (1.904, .020), (1.914, .020), (1.921, .033), (1.932, .033), (1.940, .014)]
    m.sheet("insulator", [lean(ring((0, y, -.055), r, r, 8, 22.5)) for y, r in stack], lambda r, c: HEAD, True, density=1.2, paint="clay")
    snake(m, "rod", [lean((0, y, -.055)) for y in (1.930, 2.040, 2.150, 2.260, 2.360)], [.011, .010, .010, .009, .001], 5, lambda k: HEAD, "copper")
    middle = np.array((0, 2.120, -.055))
    for u, v in (((.082, 0, 0), (0, .082, 0)), ((0, .020, .080), (.080, -.018, 0))):
        u, v = (lean(middle + q) - lean(middle) for q in (np.array(u), np.array(v)))
        loop(m, "halo", lean(middle), u, v, .0075, lambda p: HEAD, "copper", 12, 4)
    m.sheet("bulb", [lean(ring(middle + (0, y, 0), r, r, 6)) for y, r in ((.030, .003), (.020, .022), (0, .030), (-.020, .022), (-.030, .003))], lambda r, c: HEAD, True, density=2.0, paint="spark")
    # Il filo che scende dalla base lungo la nuca.
    snake(m, "wire", [(.012, 1.838, -.080), (.030, 1.800, -.150), (.030, 1.700, -.186), (.020, 1.600, -.204), (.024, 1.500, -.196)], [.007] * 5, 4, lambda k: HEAD if k < 3 else {"head": .7, "neck": .3}, "copper", front=(0, 0, -1))


def hands_storm(m):
    """Guanti di gomma con una bobina di rame sull'avambraccio e le punte delle dita di rame."""
    for side in "LR":
        f = tm.sided(side)
        fore, w = {"fore" + side: 1}, {"hand" + side: 1}
        elbow = lambda d: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        for d in (.312, .478):
            tm.cuffed(m, "flange", side, [(d, .070, .074), (d + .003, .102, .106), (d + .017, .102, .106), (d + .020, .070, .074)], elbow, "gumflange", 1.0)
        turns = []
        for k in range(6):
            d = .334 + .024 * k
            turns += [(d, .076, .080), (d + .012, .090, .094)]
        tm.cuffed(m, "winding", side, turns + [(.480, .076, .080)], elbow, "winding", 1.2)
        tm.cuffed(m, "wrist", side, [(.490, .066, .070), (.535, .056, .060)], elbow, "gumhand")
        tm.hand(m, side, 1.16, "gumhand")
        for k, z in enumerate((-.040, -.014, .013, .038)):
            root = tm.along(UPPER + FORE + .128 - .008 * abs(k - 1.5)) + INWARD * (.026 + .006 * k * 0) + (0, 0, z)
            way = ARM + INWARD * .55
            way /= np.linalg.norm(way)
            snake(m, "thimble", [f(p) for p in (root, root + way * .034, root + way * .058)], [.0135, .012, .004], 4, lambda k: w, "copper", density=1.2)
        # Il morsetto sul dorso, con la sua vite di terracotta.
        spot = tm.along(.395) - INWARD * .094
        snake(m, "knob", [f(spot), f(spot - INWARD * .020), f(spot - INWARD * .036)], [.022, .026, .016], 6, lambda k: fore, "clay")
        snake(m, "wire", [f(p) for p in (spot - INWARD * .020, tm.along(.470) - INWARD * .122, tm.along(.535) - INWARD * .086, tm.along(.600) - INWARD * .050)], [.006] * 4, 4, lambda k: fore if k < 2 else w, "copper", front=(0, 0, 1))


CAPE = Shoulders([(1.442, .112, .108, -.008), (1.405, .206, .150, -.008), (1.335, .282, .182, -.012), (1.225, .320, .212, -.018), (1.120, .340, .232, -.022)], .50)
STORM_COLUMNS = (34, 50, 68, 88, 110, 134, 157, 180)


def dress_storm(m):
    """L'impermeabile da cavallo, giallo sporco e largo, coi fili di rame cuciti addosso che finiscono in
    punte di messa a terra."""
    underneath(m, CLOSED_THIGH)
    shell(m, "coatbody", [(1.400, .100, .092, -.004), (1.350, .196, .124, -.002), (1.230, .200, .146, 0), (1.110, .184, .140, 0), (1.010, .176, .138, 0), (.930, .192, .148, 0), (.880, .190, .146, 0)], "slicker")
    hems = dict(L=(.01, .03, .00, .02, .00, .03, .01, .00), R=(.02, .00, .03, .01, .02, .00, .02, .00))
    skirt(m, "slicker", STORM_COLUMNS, (.990, .905, .800, .690, .580, .470, .360, .270), lambda y: .026 + .036 * smooth(.95, .30, y), lambda d, side: .270 + hems[side][STORM_COLUMNS.index(d)], "slicker", "void", "slickrim")
    m.sheet("belt", [ring((0, y, 0), rx, rz, 12, 15) for y, rx, rz in ((1.004, .194, .154), (.962, .202, .162))], lambda r, c: {"hips": .6, "spine": .4}, True, paint="gumbelt")
    # La mantellina corta, liscia, chiusa davanti da due alamari di rame.
    CAPE.sheet(m, "mantle", 15, 7, "slickcape", "void")
    for y in (1.330, 1.215):
        p, _ = CAPE.at(y, 0, .012)
        snake(m, "toggle", [p + (-.046, .004, -.010), p, p + (.046, -.004, -.010)], [.006, .011, .006], 5, lambda k: {"chest": 1}, "copper", front=(0, 1, 0))
    # I fili: dal collo all'orlo della mantellina, poi giù lungo l'impermeabile fino alle punte.
    for deg, side in ((42, "L"), (80, "L"), (118, "L"), (156, "L"), (42, "R"), (80, "R"), (118, "R"), (156, "R")):
        s = 1 if side == "L" else -1
        path = [CAPE.at(y, deg, .006)[0] * (s, 1, 1) for y in (1.415, 1.370, 1.300, 1.210, 1.112)]
        snake(m, "wire", path, [.0075] * 5, 4, lambda k, q=path: CAPE.weights(q[k]), "copper", front=(s, 0, 1), density=.9)
        ys = (.940, .800, .660, .520, .390, .300)
        path = [skirt_at(y, deg + (3 if k % 2 else -3), side, .034 + .036 * smooth(.95, .30, y)) for k, y in enumerate(ys)]
        snake(m, "wire", path, [.0075] * 6, 4, lambda k, d=deg, q=side: hung(ys[k], d, q), "copper", front=(s, 0, 1), density=.9)
        tip = [skirt_at(y, deg, side, .076) for y in (.330, .270, .165)]
        snake(m, "spike", tip, [.012, .013, .001], 5, lambda k, d=deg, q=side: hung(.300, d, q), "copper", front=(s, 0, 1))


# --- Il tessuto: Fornaciaio ----------------------------------------------------------------------
def scale_rust(t, out, seed, much=0.0):
    """Ruggine e croste di calore, dove l'aria non arriva."""
    p = t["p"]
    k = noise(p * 15, seed) * .6 + noise(p * 44, seed + 1) * .4 + (1 - t["dark"]) * .3 + much
    return np.where((k > .62)[:, None], shade(t, SCORCH, .30 + t["lit"] * .6 + (k - .6)), out)


def rivets(t, out, scale, across, high, count, size=.26):
    a = np.abs(np.mod(across * count, 1) - .5) * 2
    out = line(scale[0], out, (a < size * 1.6) & (np.abs(high) < 1), .6)
    return np.where(((a < size) & (np.abs(high) < .6))[:, None], shade(t, scale, .62 + t["lit"] * .45), out)


def paint_iron(t):
    p = t["p"]
    return scale_rust(t, shade(t, IRON, .16 + t["lit"] * .80 + (noise(p * 30, 501) - .5) * .30 - wear(t) * .25), 503, -.06)


def paint_stove(t):
    y = t["p"][:, 1]
    out = paint_iron(t)
    for at in (1.752, 1.540):
        out = line(IRON[0], out, np.abs(y - at) < .015, .55)
        out = rivets(t, out, IRON, t["u"], (y - at) / .012, 14)
    # Fuliggine in alto, dove esce il fumo.
    return line(IRON[0], out, (y > 1.76) & (noise(t["p"] * 20, 505) > .45), .6)


def paint_stovedoor(t):
    p = t["p"]
    x, y = p[:, 0], p[:, 1]
    out = paint_iron(t)
    ax = np.abs(x)
    # La fessura: il fuoco dentro, tagliato dalla grata.
    slit = (np.abs(y - 1.652 + ax * .05) < .0165 - .005 * (ax / .1) ** 2) & (ax < .100)
    out = line(EMBERS[1], out, (np.abs(y - 1.652 + ax * .05) < .027) & (ax < .114), .55)
    out = line(COAL, out, slit)
    out = line(IRON[0], out, slit & (np.abs(np.mod(x / .040 + .5, 1) - .5) < .13))
    # Sotto, le feritoie: brace che si vede appena.
    slots = (y > 1.505) & (y < 1.590) & (ax < .088) & (np.abs(np.mod(x / .030, 1) - .5) < .20)
    heat = np.clip(.30 + (1.60 - y) * -1.6 + noise(p * 40, 507) * .55, 0, 1)
    out = np.where(slots[:, None], shade(t, EMBERS, heat * 1.1), out)
    side = (np.abs(ax - .132) < .012) & (np.abs(np.mod(y / .044, 1) - .5) < .26)
    return np.where(side[:, None], shade(t, IRON, .70 + t["lit"] * .4), out)


def paint_pipe(t):
    p = t["p"]
    seam = np.abs(t["u"] - .5) < .02
    out = scale_rust(t, shade(t, IRON, .10 + t["lit"] * .66 + (noise(p * 26, 511) - .5) * .4), 513, .06)
    return line(IRON[0], out, seam | (t["v"] > .93), .8)


def paint_pipeend(t):
    """L'orlo spezzato del comignolo: fuori ferro, dentro fuliggine e un resto di brace."""
    v = t["v"]
    out = np.where((v < .52)[:, None], paint_pipe(t), shade(t, CHAR, .06 + t["lit"] * .3))
    return np.where((v > .78)[:, None], shade(t, EMBERS, .15 + .9 * noise(t["p"] * 60, 515)), out)


def paint_scorch(t):
    """Cuoio indurito dal calore: crepato, nero verso il basso."""
    p, y = t["p"], t["p"][:, 1]
    out = shade(t, SCORCH, leather(t, 521, .10) + folds(p, np.array((8, 4, 8)), 523) * .40 + .10 * smooth(.7, 1.3, y))
    return out


def paint_apron(t):
    p, y = t["p"], t["p"][:, 1]
    out = shade(t, SCORCH, leather(t, 525, .20) + folds(p, np.array((7, 1.6, 7)), 527) * .55 - wear(t) * .25)
    # Schizzi di fusione, poi il bruciato che sale dall'orlo, con le crepe di brace.
    out = line(SCORCH[0], out, noise(p * 30, 529) > .78, .7)
    low = .14 if t["name"].startswith("split") else 0
    burn = smooth(.62 + low, .30 + low, y) + (noise(p * 9, 531) - .5) * .9
    black = burn > .42
    out = np.where(black[:, None], shade(t, CHAR, .10 + t["lit"] * .5 + (noise(p * 34, 533) - .5) * .4), out)
    crack = np.abs(noise(p * (17, 12, 17), 535) - .5)
    out = np.where((black & (crack < .020))[:, None], shade(t, EMBERS, .42 + .75 * np.clip(burn - .35, 0, 1)), out)
    # La toppa sul petto e le cuciture.
    if t["name"] == "bib":
        ax = np.abs(p[:, 0])
        stitch = ((np.abs(ax - .105) < .004) | (np.abs(y - 1.300) < .005)) & (np.mod(y * 30 + ax * 30, 1) < .55)
        out = line(SCORCH[5], out, stitch, .7)
        for s in (1, -1):
            out = np.where((np.hypot(p[:, 0] - .118 * s, y - 1.300) < .015)[:, None], shade(t, IRON, .60 + t["lit"] * .5), out)
    return out


def paint_guard(t):
    side = np.abs(t["u"] - .5) * 2
    out = shade(t, SCORCH, leather(t, 541, .16) + .16 * (one(t, 543) - .5))
    edge = (t["v"] > .80) | (side > .86)
    out = np.where(edge[:, None], shade(t, SCORCH, .52 + t["lit"] * .4), out)
    out = line(CHAR[0], out, (t["v"] > .66) & (t["v"] < .72), .6)
    return np.where(((side < .22) & (np.abs(t["v"] - .20) < .07))[:, None], shade(t, IRON, .66 + t["lit"] * .4), out)


def paint_forge(t):
    d = t["v"] * t["h"]
    out = shade(t, SCORCH, leather(t, 545, .20))
    for at in (.030, .120):
        out = line(SCORCH[0], out, np.abs(d - at) < .010, .75)
        out = line(SCORCH[5], out, (np.abs(d - at - .014) < .004) & (np.mod(t["u"] * t["w"], .030) < .018), .7)
    burnt = d + (noise(t["p"] * 20, 547) - .5) * .12 > .215
    return np.where(burnt[:, None], shade(t, CHAR, .16 + t["lit"] * .6), out)


def paint_ironlame(t):
    side = np.abs(t["u"] - .5) * 2
    out = shade(t, IRON, .14 + t["lit"] * .62 + (noise(t["p"] * 40, 549) - .5) * .3)
    return np.where(((side > .80) | (side < .10) | (t["v"] > .88))[:, None], shade(t, IRON, .58 + t["lit"] * .45), out)


# --- Il tessuto: Minatore ------------------------------------------------------------------------
def paint_tin(t):
    p = t["p"]
    out = shade(t, TIN, .16 + t["lit"] * .78 + (noise(p * 28, 551) - .5) * .34 - wear(t) * .3)
    return np.where((noise(p * 17, 553) + (1 - t["dark"]) * .4 > .74)[:, None], shade(t, SCORCH, .35 + t["lit"] * .55), out)


def paint_helmettin(t):
    p = t["p"]
    out = paint_tin(t)
    if t["name"] == "crown":
        # Quel che resta della vernice ocra, scrostata.
        coat = noise(p * 11, 555) * .7 + noise(p * 37, 556) * .3 < .56
        out = np.where(coat[:, None], shade(t, OCHRE, .08 + t["lit"] * .66 - wear(t) * .4), out)
        out = line(TIN[0], out, np.abs(t["v"] - .97) < .03, .6)
    if t["name"] == "brim":
        edge = (1 - t["v"]) * t["h"] < .010
        out = np.where(edge[:, None], shade(t, TIN, .55 + t["lit"] * .4), out * .86)
    return out


def paint_lamp(t):
    v = t["v"]
    p = t["p"]
    out = shade(t, TIN, .20 + t["lit"] * .75)
    out = line(TIN[0], out, np.abs(v - .30) < .04, .6)
    glass = v > .60
    r = np.linalg.norm(p - p[v > .95].mean(axis=0), axis=1) if (v > .95).any() else np.ones(len(v))
    out = np.where(glass[:, None], shade(t, OCHRE, .95 - r * 9), out)
    out = line(LANTERN, out, glass & (r < .030))
    # La gabbietta davanti al vetro.
    x = p[:, 0] - p[:, 0].mean()
    return line(TIN[0], out, glass & (np.abs(x) < .0042), .9)


def paint_candle(t):
    out = shade(t, WAX, .10 + t["lit"] * .55 - .25 * (t["v"] < .2) + (noise(t["p"] * 50, 561) - .5) * .35)
    return line(CHAR[0], out, t["v"] > .93)


def paint_kerchief(t):
    p = t["p"]
    a = np.arctan2(p[:, 0], p[:, 2])
    f = folds(np.stack([np.sin(a) * 2.2, p[:, 1] * 16 + np.abs(a) * 1.4, np.cos(a) * 1.2], 1), np.ones(3), 563)
    out = shade(t, CANVAS, .02 + t["lit"] * .52 + f * .62)
    return line(CHAR[0], out, (np.abs(a) < .55) & (noise(p * 24, 565) > .60) & (p[:, 1] > 1.50), .45)


def paint_canvas(scale, seed, light=.62):
    """Tela grossa: trama, pieghe corte, toppe cucite e terra."""
    def go(t):
        p, y = t["p"], t["p"][:, 1]
        out = shade(t, scale, .12 + t["lit"] * light + folds(p, np.array((8, 5, 8)), seed) * .62 - wear(t) * .30)
        x = t["u"] * t["w"]
        d = t["v"] * t["h"]
        for u0, v0, wide, high in ((.18, .55, .07, .07), (.66, .30, .06, .08), (.80, .74, .08, .05)):
            dx, dy = np.abs(x - u0 * t["w"]), np.abs(d - v0 * t["h"])
            inside = (dx < wide / 2) & (dy < high / 2)
            out = np.where(inside[:, None], shade(t, EARTH, .16 + t["lit"] * light + (noise(p * 30, seed + 3) - .5) * .3), out)
            border = inside & ((dx > wide / 2 - .007) | (dy > high / 2 - .007))
            out = line(scale[5], out, border & (np.mod((x + d) * 60, 1) < .5), .7)
        dust = smooth(.75, .40, y) * (noise(p * 14, seed + 5) > .50)
        return np.where((dust > .4)[:, None], shade(t, EARTH, .22 + t["lit"] * .5), out)
    return go


def paint_jacket(t):
    p, y = t["p"], t["p"][:, 1]
    out = paint_canvas(EARTH, 571, .58)(t)
    front = p[:, 2] > 0
    out = line(EARTH[0], out, front & (np.abs(p[:, 0]) < .006) & (y > .86), .8)
    for k in range(4):
        out = line(TIN[4], out, front & (np.hypot(p[:, 0] - .022, y - 1.320 + k * .082) < .011))
    pocket = front & (np.abs(np.abs(p[:, 0]) - .095) < .042) & (np.abs(y - 1.205) < .038)
    edge = pocket & ((np.abs(np.abs(np.abs(p[:, 0]) - .095) - .040) < .006) | (np.abs(y - 1.238) < .010))
    return line(EARTH[0], out, edge, .75)


def paint_wrapping(t):
    """Fasce: giri storti, uno sull'altro."""
    d = t["v"] * t["h"] + t["u"] * .030
    k = np.mod(d / .030, 1)
    out = shade(t, CANVAS, .16 + t["lit"] * .60 + .26 * k + (noise(t["p"] * 36, 575) - .5) * .3)
    out = line(CANVAS[0], out, k < .16, .7)
    return np.where((noise(t["p"] * 16, 577) > .66)[:, None], shade(t, EARTH, .20 + t["lit"] * .5), out)


def paint_rope(scale):
    def go(t):
        k = np.mod(t["v"] * t["h"] / .030 + t["u"] * 2, 1)
        out = shade(t, scale, .22 + t["lit"] * .60 + .30 * (np.abs(k - .5) * 2 - .5))
        return line(scale[0], out, k < .16, .7)
    return go


def paint_stone(t):
    p = t["p"]
    grain = noise(p * 34, 581) * .6 + noise(p * 90, 582) * .4
    out = shade(t, STONE, .14 + t["lit"] * .80 + (grain - .5) * .42 + .14 * (one(t, 583) - .5))
    edge = np.minimum(np.minimum(t["u"], 1 - t["u"]), np.minimum(t["v"], 1 - t["v"])) < .10
    out = np.where((edge & (grain > .5))[:, None], shade(t, STONE, .52 + t["lit"] * .5), out)
    return line(OCHRE[2], out, np.abs(noise(p * 13, 585) - .5) < .022, .7)


def paint_kneepad(t):
    out = shade(t, LEATHER, leather(t, 587, .30))
    out = line(LEATHER[0], out, np.abs(t["v"] - .48) < .05, .8)
    return np.where((t["v"] > .80)[:, None], shade(t, LEATHER, .52 + t["lit"] * .5), out)


def paint_haft(t):
    grain = noise(np.stack([t["u"] * 5, t["v"] * 2.5, t["p"][:, 0] * 4], 1), 591)
    out = shade(t, EARTH, .24 + t["lit"] * .60 + (grain - .5) * .5)
    return np.where(((t["v"] > .18) & (t["v"] < .34))[:, None], shade(t, CANVAS, .14 + t["lit"] * .5 + .3 * (np.mod(t["v"] * 60, 1) > .5)), out)


def paint_pick(t):
    tip = np.abs(t["v"] - .5) * 2
    out = paint_tin(t)
    return np.where((tip > .62)[:, None], shade(t, TIN, .34 + t["lit"] * .60 + .20 * tip), out)


# --- Il tessuto: Tempestaio ----------------------------------------------------------------------
def paint_slicker(t):
    """Cerata gialla e sporca: pieghe larghe e lucide, colature di pioggia, fango in basso."""
    p, y = t["p"], t["p"][:, 1]
    f = folds(p, np.array((7, 1.4, 7)) if y.mean() < 1.0 else np.array((6, 4, 6)), 601)
    out = shade(t, SLICKER, .16 + t["lit"] * .64 + f * .60 + .20 * (f > .24) - wear(t) * .30)
    drip = noise(p * (34, 1.6, 34), 603) > .70
    out = np.where(drip[:, None], shade(t, SLICKER, .10 + t["lit"] * .42), out)
    mud = smooth(.56, .30, y) + (noise(p * 13, 605) - .5) * .9
    out = np.where((mud > .52)[:, None], shade(t, GUM, .22 + t["lit"] * .55 + (noise(p * 30, 606) - .5) * .3), out)
    # Le cuciture nastrate, nere.
    if t["name"].startswith("coatslicker"):
        seam = np.min([np.abs(t["u"] * 7 - k) for k in (2.5, 5.5)], axis=0) < .06
        out = line(SLICKER[0], out, seam, .7)
        out = line(SLICKER[0], out, (np.abs(p[:, 0]) < .007) & (p[:, 2] > 0), .8)
    # Le bruciature dei fulmini: rami neri con l'orlo di rame.
    burn = np.abs(noise(p * (9, 5, 9), 607) - .5)
    hit = (noise(p * 3.2, 609) > .56) & (y < 1.35)
    out = line(COPPER[1], out, hit & (burn < .030), .8)
    return line(GUM[0], out, hit & (burn < .014), .9)


def paint_copper(t):
    p = t["p"]
    out = shade(t, COPPER, .22 + t["lit"] * .80 + (noise(p * 60, 611) - .5) * .3)
    k = noise(p * 24, 613) + (1 - t["dark"]) * .3
    return np.where((k > .76)[:, None], shade(t, SLICKER, .34 + t["lit"] * .5), out)


def paint_winding(t):
    k = np.mod(t["v"] * 6.1, 1)
    out = shade(t, COPPER, .12 + t["lit"] * .62 + .34 * np.sin(k * np.pi))
    return line(COPPER[0], out, (k < .14) | (k > .90), .8)


def paint_clay(t):
    out = shade(t, CLAY, .10 + t["lit"] * .80 + (noise(t["p"] * 40, 615) - .5) * .25)
    return line(CLAY[0], out, noise(t["p"] * 26, 617) > .72, .5)


def paint_gum(t):
    p = t["p"]
    out = shade(t, GUM, .18 + t["lit"] * .70 + folds(p, np.array((14, 14, 14)), 621) * .40)
    if t["name"].startswith("hand"):
        fingers = (t["v"] > .50) & (np.abs(np.mod(p[:, 2] / .026 + .5, 1) - .5) < .13)
        out = line(GUM[0], out, fingers, .7)
    return out


def paint_slickhood(t):
    out = paint_slicker(t)
    return np.where((t["v"] * t["h"] < .016)[:, None], shade(t, SLICKER, .55 + t["lit"] * .4), out)


tm.PAINTERS.update(
    char=paint_plain(CHAR, .04, 541, light=.5), stove=paint_stove, stovedoor=paint_stovedoor, ironedge=lambda t: shade(t, IRON, .26 + t["lit"] * .78 + (noise(t["p"] * 36, 509) - .5) * .3), pipe=paint_pipe, pipeend=paint_pipeend,
    scorch=paint_scorch, yoke=paint_scorch, apron=paint_apron, apronrim=lambda t: shade(t, EMBERS, .06 + t["lit"] * .25 + .75 * (noise(t["p"] * 22, 537) - .35)), guard=paint_guard, forge=paint_forge,
    forgehand=tm.paint_glove(SCORCH, .10), ironlame=paint_ironlame, band_strap=paint_strap,
    sootface=dyed("face", SKIN=SOOTSKIN, EMBER=np.array([120, 104, 74], float)), tin=paint_tin, helmettin=paint_helmettin, lamp=paint_lamp, lampbody=paint_tin, candle=paint_candle, kerchief=paint_kerchief,
    canvas=paint_canvas(CANVAS, 567, .50), jacket=paint_jacket, jacketsleeve=paint_canvas(EARTH, 573, .58), jacketrim=lambda t: shade(t, EARTH, .50 + t["lit"] * .5), yokemine=lambda t: shade(t, LEATHER, leather(t, 579, .14)),
    wrapping=paint_wrapping, canvashand=tm.paint_glove(CANVAS[:5], .12), stone=paint_stone, rope=paint_rope(HEMP), ropelight=paint_rope(CANVAS), kneepad=paint_kneepad, sack=paint_canvas(CANVAS, 589, .55), haft=paint_haft, pick=paint_pick,
    void=paint_plain(GUM, .02, 623, light=.30), slicker=paint_slicker, slickcape=paint_slicker, slickrim=lambda t: shade(t, SLICKER, .55 + t["lit"] * .5), slickhood=paint_slickhood, copper=paint_copper, copperrim=paint_copper,
    clay=paint_clay, spark=lambda t: line(SPARK, shade(t, COPPER, .9 + t["lit"]), t["v"] > -1), winding=paint_winding, gumhand=paint_gum, gumflange=paint_gum, gumbelt=paint_gum)

# Il cappotto, i calzoni e gli stivali di sempre, tinti per il set.
DYES = dict(
    smith=dict(COAT=np.vstack([CHAR, CHAR[-1:]]), PANTS=CHAR, SHIRT=CHAR[:4], LEATHER=SCORCH[:5], MUD=CHAR),
    miner=dict(COAT=EARTH, PANTS=CANVAS[:5], SHIRT=CANVAS[:4], LEATHER=hexes("080604 17100a 2c2014 47341f 6a5133"), MUD=EARTH[:5]),
    storm=dict(COAT=SLICKER, LINING=GUM[:4], PANTS=GUM, SHIRT=GUM[:4], LEATHER=GUM, MUD=GUM))

SETS = dict(
    smith=("Fornaciaio", head_smith, hands_smith, dress_smith),
    miner=("Minatore", head_miner, hands_miner, dress_miner),
    storm=("Tempestaio", head_storm, hands_storm, dress_storm))
# I vestiti senza lo spacco dietro.
CLOSED_BACK = ("miner", "storm")
