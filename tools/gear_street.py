"""I pezzi della prima bozza: roba da strada, da officina e da palude. Vanno con quelli di ogni altro set."""
from gear_core import *


def spallaccio(m):
    """Una spalla sola, la destra: tre lastre grosse che si coprono, tenute da una cinghia di traverso."""
    mixed = {"chest": .42, "armR": .58}
    arm_plate(m, "R", [(.085, .083, .098), (.150, .090, .098), (.200, .092, .096)], 74, {"armR": 1}, peak=.004)
    arm_plate(m, "R", [(.020, .092, .110), (.080, .101, .114), (.132, .108, .114)], 80, {"armR": .9, "chest": .1}, peak=.008)
    arm_plate(m, "R", [(-.092, .046, .070), (-.070, .078, .098), (-.020, .102, .118), (.035, .114, .124), (.078, .122, .124)], 88, mixed, peak=.014, n=10)
    # Il bordo alzato verso il collo: ferma un colpo che scivola.
    f = sided("R")
    lip = np.array([[(.098 + .030 * k, 1.402 - .012 * abs(z) / .09 + .052 * (1 - k) * (1 - (z / .115) ** 2), z) for z in np.linspace(.092, -.092, 7)] for k in (0, 1)])
    g = np.array([[f(p) for p in r] for r in lip])
    lame(m, g, g + (-.010, -.004, 0), lambda r, c: mixed, "steel", True)
    strap(m, [(1.392, -28, .012), (1.345, -16, .008), (1.275, 4, .006), (1.200, 26, .006), (1.130, 54, .006), (1.090, 92, .008), (1.110, 128, .008), (1.180, 158, .008), (1.270, 184, .008), (1.350, 206, .010), (1.394, 216, .014)], .019, out=.004 + OVER[0])
    buckle(m, on(1.250, 11, .014 + OVER[0]), (.1, 0, 1), (-.4, 1, 0), .026, body(on(1.25, 11)))


def cerata(m):
    """Una cerata su una spalla sola: copre il braccio destro, dietro cade fin sotto la cintura."""
    levels = np.array(((1.436, .082, .084), (1.410, .134, .100), (1.374, .214, .118), (1.310, .278, .136), (1.220, .340, .152), (1.120, .398, .164), (1.020, .448, .172), (.900, .470, .184)))
    turns = np.linspace(42, -212, 17)
    hem = lambda d: .900 + .30 * smooth(-70, 42, d) + .05 * smooth(-150, -212, d) + .016 * np.sin(d * .21)
    rows, inn = [], []
    for y, _x, _z in levels:
        out, back = [], []
        for d in turns:
            yy = 1.436 - (1.436 - y) * (1.436 - hem(d)) / (1.436 - .900)
            wide, deep = (np.interp(-yy, -levels[:, 0], levels[:, k]) for k in (1, 2))
            a = np.radians(d)
            wave = 1 + .075 * np.sin(np.radians(d * 5.2)) * smooth(1.36, 1.05, yy)
            # Dalla parte del braccio nudo segue il busto, non il braccio.
            x = wide * np.sin(a) if d < 0 else np.interp(d, (0, 42), (0, .118))
            if d < -180:
                x = abs(np.sin(a)) * .24
            p = np.array((x * wave, yy, deep * wave * np.cos(a) - .006))
            out.append(p)
            back.append(p * (.965, 1, .955))
        rows.append(out)
        inn.append(back)
    rows, inn = np.array(rows), np.array(inn)

    def weigh(r, c):
        p = rows[r, c]
        pull = .86 * float(smooth(.09, .27, -p[0]))
        w = {k: v * (1 - pull) for k, v in blend(BODY, max(p[1], 1.02)).items()}
        w["armR"] = pull
        return w

    wc.slab(m, "wax", rows, inn, weigh, "wax", "waxin", "waxrim", True, 1.2)
    # La mantellina corta cucita sopra: due strati, l'acqua non passa.
    k = np.array([0, 1, 2, 3])
    top = np.array([[rows[r, c] + (rows[r, c] - (0, rows[r, c][1], 0)) * .07 + (0, .006, 0) for c in range(len(turns))] for r in k])
    wc.slab(m, "wax", top, top * (.975, 1, .97), lambda r, c: weigh(k[r], c), "yoke", "waxin", "waxrim", True, 1.2)
    # La cinghia che la chiude sul petto.
    strap(m, [(1.352, 26, .034), (1.340, 40, .022), (1.315, 60, .012), (1.285, 88, .010), (1.275, 118, .010), (1.290, 150, .014)], .021)
    buckle(m, on(1.350, 31, .040), (.4, 0, 1), (0, 1, 0), .025, {"chest": 1})


def gilet(m):
    """Un gilet imbottito da lavoro: spesso, corto, aperto davanti e chiuso da tre cinghie, tasche sul petto."""
    levels = ((1.408, .012), (1.386, .024), (1.345, .030), (1.280, .034), (1.200, .036), (1.110, .038), (1.040, .036), (1.000, .034), (.992, .014))
    turns = np.concatenate([[9], np.linspace(20, 340, 17), [351]])
    out = np.array([[on(y, d, o - (.010 if d in (9, 351) else 0)) for d in turns] for y, o in levels])
    m.sheet("vest", out, lambda r, c: body(out[r, c]), False, False, density=1.6, paint="quilt")
    for side in "LR":
        # Il giromanica bordato di cuoio.
        g = wc.tube(ARM, [(tm.along(d), a, b) for d, a, b in ((-.016, .058, .072), (-.024, .074, .090), (.000, .078, .092), (.012, .070, .084), (.008, .054, .068))], 12, 15)
        g = np.array([[sided(side)(p) for p in r] for r in g])
        m.sheet("hole", g, lambda r, c: {"arm" + side: .40, "chest": .60}, True, side == "R", density=1.3, paint="trim")
    for y in (1.300, 1.180, 1.060):
        strap(m, [(y, d, .034) for d in (-24, -12, 0, 12, 24)], .013, thick=.008)
        buckle(m, on(y, 0, .046), (0, 0, 1), (0, 1, 0), .019, body(on(y, 0)))
    # Una tasca grande a sinistra, a destra quattro fiale in fila.
    pouch(m, on(1.130, 44, .040), 44, (.046, .050, .021), body(on(1.13, 40)))
    pouch(m, on(1.265, 40, .038), 40, (.040, .030, .015), body(on(1.26, 40)))
    for k in range(4):
        d = -30 - k * 9.5
        p = on(1.262, d, .048)
        g = [ring(p + (0, h, 0), r, r, 6) for h, r in ((.050, .002), (.050, .0095), (.034, .0105), (.030, .0125), (-.044, .0125), (-.048, .004))]
        m.sheet("vial", g, lambda r, c, p=p: body(p), True, density=1.5, paint="vial")
    strap(m, [(1.250, d, .056) for d in (-24, -34, -44, -54, -64, -70)], .012, thick=.006)
    # Dietro: la maniglia per tirarlo su e due fettucce.
    for y in (1.27, 1.15):
        strap(m, [(y, d, .034) for d in np.linspace(120, 240, 9)], .011, thick=.006)


def corazza(m):
    """Mezza corazza da strada: il petto di ferro battuto, gonfio e con la costola in mezzo, e due lame sulla pancia."""
    low = lambda k, t: -.034 * (1 - t) ** 1.3 + .010 * t
    body_plate(m, [(1.090, .034, .022), (1.050, .046, .026), (1.000, .060, .026)], (-78, 78), "steel", n=11, curve=low)
    body_plate(m, [(1.150, .034, .026), (1.108, .046, .032), (1.062, .056, .032)], (-76, 76), "steel", n=11, curve=low)

    def chest(k, t):
        # Lo scollo scende in mezzo, le braccia hanno il loro giro, la pancia finisce a punta.
        top = np.interp(t, (0, .38, .62, 1), (-.052, -.006, .012, -.118))
        return (top, top * .55, top * .12, 0, low(k, t) * .7, low(k, t))[k]

    body_plate(m, [(1.390, .012, .002), (1.352, .034, .016), (1.292, .050, .046), (1.222, .054, .056), (1.160, .050, .046), (1.118, .060, .040)], (-74, 74), "steelbig", n=13, thick=.018, curve=chest)
    back = lambda k, t: (np.interp(t, (0, .5, 1), (-.02, .0, -.10)), 0, 0, low(k, t))[k]
    body_plate(m, [(1.386, .018, .002), (1.310, .034, .008), (1.200, .036, .012), (1.090, .046, .012)], (106, 254), "steelbig", n=11, curve=back)
    for s in (1, -1):
        strap(m, [(1.352, s * 40, .046), (1.392, s * 46, .030), (1.414, s * 60, .020), (1.416, s * 100, .018), (1.400, s * 134, .024), (1.360, s * 146, .038)], .021, thick=.010)
        buckle(m, on(1.362, s * 42, .056), (s * .5, .3, 1), (0, 1, 0), .024, {"chest": 1})
        for y in (1.205, 1.075):
            strap(m, [(y, s * d, .040 - .014 * (1 - abs(d - 92) / 36)) for d in (58, 74, 92, 110, 126)], .015, thick=.009)
            buckle(m, on(y, s * 92, .036), (s, 0, 0), (0, 1, 0), .018, body(on(y, s * 92)))


def guantone(m):
    """Il guanto della presa, il sinistro solo: cuoio spesso fin sopra il gomito, tre lastre sull'avambraccio."""
    w = lambda d: blend([(.16, {"armL": .55, "foreL": .45}), (.25, {"armL": .2, "foreL": .8}), (.30, {"foreL": 1})], d)
    tm.cuffed(m, "glove", "L", [(.170, .060, .066), (.166, .096, .102), (.186, .102, .108), (.245, .092, .100), (.300, .080, .088), (.360, .076, .084), (.440, .062, .070), (.515, .050, .060), (.540, .038, .048)], w, "thick", 1.5, 12)
    for k, (a, b, wide) in enumerate(((.418, .520, .076), (.326, .446, .092), (.226, .356, .108))):
        arm_plate(m, "L", [(a, wide - .010, wide - .004), ((a + b) / 2, wide - .006, wide + .002), (b, wide + .010, wide + .014)], 66, w((a + b) / 2 + .06), peak=.008, n=8)
    for d, r in ((.212, .106), (.395, .083)):
        g = wc.tube(ARM, [(tm.along(d + e), r + q, r + .004 + q) for e, q in ((-.011, -.006), (-.011, .004), (.011, .004), (.011, -.006))], 12, 15)
        m.sheet("strap", g, lambda r_, c, d=d: w(d), True, density=1.3, paint="strap")
    tm.hand(m, "L", 1.18, "thickhand")
    # Le nocche ferrate.
    at = tb.UPPER + tb.FORE
    arm_plate(m, "L", [(at + .006, .050, .062), (at + .060, .056, .072), (at + .106, .052, .068)], 58, {"handL": 1}, peak=.004, n=7)


def cima(m):
    """Un bracciale destro con la cima avvolta e il rampino pronto."""
    w = {"foreR": 1}
    tm.cuffed(m, "bracer", "R", [(.285, .040, .044), (.280, .054, .058), (.296, .057, .061), (.440, .046, .050), (.452, .049, .053), (.456, .034, .038)], lambda d: w, "thick", 1.5, 10)
    f = sided("R")
    for k in range(6):
        d = .312 + k * .0215
        c = f(tm.along(d))
        tilt = (k % 2 - .5) * .010
        r = .064 - k * .0018
        wc.loop(m, "rope", c, np.array(f(-INWARD)) * r + np.array(f(ARM)) * tilt, np.array((0, 0, 1)) * (r + .005), .0118, lambda p: w, "rope", n=12, sides=5)
    # Il rampino: tre punte ripiegate sul dorso dell'avambraccio.
    root, tip = tm.along(.470) - INWARD * .066, tm.along(.330) - INWARD * .096
    wc.snake(m, "hook", [f(p) for p in (tip, tip * .5 + root * .5 - INWARD * .004, root)], [.0085, .0095, .0095], 6, lambda q: w, "steelrod", density=1.4)
    for z in (-1, 0, 1):
        side = np.array((0, 0, 1.0)) * z
        out = -INWARD * (1 if z == 0 else .35)
        path = [root, root + ARM * .030 + (side + out) * .022, root + ARM * .030 + (side + out) * .050, root + ARM * .002 + (side + out) * .064, root - ARM * .030 + (side + out) * .062]
        wc.snake(m, "hook", [f(p) for p in path], [.0090, .0090, .0080, .0062, .0012], 5, lambda q: w, "steelrod", density=1.4)


def falda(m):
    """Mezza falda di cuoio pesante: lunga a sinistra e dietro, corta a destra, appesa a una cintura larga."""
    fat = lambda y: .020 + .035 * smooth(.95, .50, y)
    hem = lambda d, side: (.47 + .16 * smooth(100, 28, d) - .05 * smooth(110, 170, d) + .010 * np.sin(d * .3)) if side == "L" else .745 + .05 * smooth(120, 40, d) - .20 * smooth(120, 172, d)
    wc.skirt(m, "half", (30, 52, 76, 100, 124, 148, 168), (.975, .91, .82, .71, .59, .47), fat, hem, "hide", "waxin", "hiderim")
    rows = np.array([[on(y, d, o) for d in np.arange(14) * 360 / 14 + 12.86] for y, o in ((1.022, .012), (1.020, .026), (.985, .031), (.940, .034), (.936, .018))])
    m.sheet("wide", rows, lambda r, c: {"hips": .75, "spine": .25}, True, density=1.6, paint="wide")
    for d in (-16, 16):
        buckle(m, on(.980, d, .034), (np.sin(np.radians(d)), 0, 1), (0, 1, 0), .024, {"hips": .75, "spine": .25})


def lanterna(m):
    """Una lanterna da minatore al fianco destro, appesa a una cintura che pende storta, con due tasche."""
    strap(m, [(.955 - .040 * np.cos(np.radians(d - 250)), d, .012) for d in np.linspace(-180, 180, 21)], .017, thick=.009)
    c = np.array((-.232, .800, .030))
    w = {"hips": .75, "thighR": .25}
    part = lambda name, spots, paint, n=8: m.sheet(name, [ring(c + (0, h, 0), r, r, n, 22.5) for h, r in spots], lambda r, k: w, True, density=1.6, paint=paint)
    part("cap", ((.104, .006), (.100, .024), (.078, .034), (.066, .056), (.056, .056), (.054, .030)), "steel")
    part("glass", ((.056, .030), (.050, .038), (-.040, .038), (-.046, .030)), "glass")
    part("base", ((-.040, .030), (-.042, .054), (-.056, .058), (-.074, .052), (-.076, .010)), "steel")
    for k in range(4):
        a = np.radians(45 + 90 * k)
        o = np.array((np.sin(a), 0, np.cos(a))) * .049
        wc.snake(m, "bar", [c + o + (0, h, 0) for h in (.060, .006, -.048)], [.0052] * 3, 4, lambda q: w, "steelrod")
    wc.loop(m, "ring", c + (0, .126, 0), (0, .026, 0), (0, 0, .026), .0055, lambda p: w, "steelrod", n=8, sides=4)
    for d in (64, 104):
        pouch(m, on(.900, d, .034), d, (.043, .046, .024), body(on(.90, d)))


def gambale(m):
    """Una gamba sola, la sinistra: coscia, ginocchio con l'ala di fuori e stinco, in ferro pesante."""
    thigh, shin = {"thighL": 1}, {"shinL": 1}
    leg_plate(m, "L", [(.800, .088, .002, .086, .104), (.720, .096, .006, .088, .102), (.630, .103, .010, .082, .094), (.585, .105, .014, .082, .096)], 82, thigh)
    leg_plate(m, "L", [(.440, .109, .000, .080, .092), (.380, .110, -.004, .084, .096), (.280, .110, -.008, .078, .088), (.170, .110, -.012, .064, .078), (.120, .110, -.006, .066, .086)], 84, shin)
    leg_plate(m, "L", [(.590, .105, .016, .080, .098), (.545, .106, .016, .092, .118), (.500, .107, .014, .094, .122), (.455, .108, .004, .086, .108), (.420, .109, .000, .082, .098)], 88, {"thighL": .5, "shinL": .5}, "steelbig", .020)
    # L'ala: un ventaglio di ferro sul lato del ginocchio.
    fan = np.array([[(.196, .562, .040), (.206, .512, .050), (.196, .458, .036)], [(.214, .580, -.012), (.230, .510, -.022), (.214, .440, -.012)], [(.206, .570, -.056), (.216, .510, -.078), (.206, .452, -.052)]])
    lame(m, fan, fan - (.010, 0, 0), lambda r, c: {"thighL": .5, "shinL": .5}, "steel", True)
    for y, x, z, r, d, w in ((.760, .090, .002, .086, .098, thigh), (.655, .100, .008, .078, .088, thigh), (.350, .110, -.004, .083, .092, shin), (.215, .110, -.010, .068, .080, shin)):
        g = [ring((x, y + h, z), r + q, d + q, 12, 15) for h, q in ((.013, -.010), (.013, .003), (-.013, .003), (-.013, -.010))]
        m.sheet("strap", g, lambda r_, c, w=w: w, True, density=1.3, paint="strap")


def stivaloni(m):
    """Stivaloni da palude: tela cerata fino a mezza coscia, col risvolto largo e due tiranti appesi alla cintura."""
    for side in "LR":
        f, flip = sided(side), side == "R"
        spots = ((.700, .097, .004, .074, .084), (.722, .096, .004, .108, .116), (.716, .096, .004, .116, .124), (.628, .103, .010, .102, .110), (.634, .103, .010, .082, .092), (.545, .106, .018, .073, .084), (.500, .107, .012, .070, .080), (.440, .109, .000, .074, .084),
                 (.340, .110, -.004, .072, .080), (.230, .110, -.010, .062, .074), (.150, .111, -.010, .058, .070), (.105, .111, -.006, .062, .074))
        g = np.array([[f(p) for p in ring((x, y, z), wx, wz, 12, 15)] for y, x, z, wx, wz in spots])
        levels = [(.10, {"foot" + side: .5, "shin" + side: .5}), (.17, {"shin" + side: 1}), (.43, {"shin" + side: 1}), (.50, {"shin" + side: .5, "thigh" + side: .5}), (.57, {"thigh" + side: 1})]
        m.sheet("wader", g, lambda r, c, w=levels: blend(w, spots[r][0]), True, flip, density=1.4, paint="wader")
        for y, x, z, wx, wz in ((.470, .108, .006, .079, .089), (.185, .110, -.010, .065, .077)):
            b = np.array([[f(p) for p in ring((x, y + h, z), wx + q, wz + q, 12, 15)] for h, q in ((.012, -.008), (.012, .004), (-.012, .004), (-.012, -.008))])
            m.sheet("strap", b, lambda r_, c, y=y, w=levels: blend(w, y), True, flip, density=1.3, paint="strap")
        # Il tirante: dalla cintura al risvolto, sul fianco.
        s = 1 if side == "L" else -1
        path = np.array(((.150, .955, .030), (.158, .880, .034), (.174, .800, .034), (.202, .705, .030))) * (s, 1, 1)
        w = ({"hips": 1}, {"hips": .7, "thigh" + side: .3}, {"hips": .25, "thigh" + side: .75}, {"thigh" + side: 1})
        rows = [[p + (0, 0, -.014), p + (s * .007, 0, -.014), p + (s * .007, 0, .014), p + (0, 0, .014)] for p in path]
        m.sheet("strap", rows, lambda r, c, w=w: w[r], True, density=1.4, paint="strap")
        buckle(m, path[2] + (s * .007, 0, 0), (s, .2, 0), (0, 1, 0), .019, w[2])
        # La toppa sul ginocchio e il puntale di ferro.
        cap = [ring((.112, y, .100), wx, wz, 9, 20) for y, wx, wz in ((.112, .030, .030), (.088, .058, .084), (.048, .066, .108), (.004, .066, .112))]
        m.sheet("toe", np.array([[f(p) for p in q] for q in cap]), lambda r, c, w={"foot" + side: 1}: w, True, flip, density=1.3, paint="toecap")


def zaino(m):
    """Il telaio da strada: sacca, coperta arrotolata sotto, e la pertica col laccio da accalappiatore."""
    w = {"chest": .8, "spine": .2}
    rows = []
    for z, k, low, high in ((-.118, .90, 1.105, 1.372), (-.150, 1, 1.085, 1.384), (-.235, 1, 1.080, 1.372), (-.268, .84, 1.104, 1.340)):
        wide = .128 * k
        rows.append([(-wide * .8, low, z), (-wide, low + .03, z), (-wide, high - .04, z), (-wide * .7, high, z), (wide * .7, high, z), (wide, high - .04, z), (wide, low + .03, z), (wide * .8, low, z)])
    rows = np.array(rows)
    rows = np.concatenate([rows, np.repeat(rows[-1].mean(axis=0)[None, None], 8, 1)])
    m.sheet("pack", rows, lambda r, c: w, True, density=1.5, paint="pack")
    lid = np.array([[(x * .138, y, z) for x in (-1, -.4, .4, 1)] for y, z in ((1.386, -.112), (1.404, -.180), (1.394, -.250), (1.350, -.286), (1.270, -.290), (1.225, -.284))])
    m.sheet("lid", lid, lambda r, c: w, False, True, density=1.4, paint="lid")
    m.sheet("lid", lid - (0, .010, -.008), lambda r, c: w, False, False, density=.5, paint="dark")
    g = [[(x, 1.030 + r * np.cos(a), -.190 + r * np.sin(a)) for a in np.arange(9) * 2 * np.pi / 9] for x, r in ((-.200, .003), (-.200, .036), (-.196, .056), (-.10, .060), (.10, .060), (.196, .056), (.200, .036), (.200, .003))]
    m.sheet("roll", g, lambda r, c: {"spine": .6, "chest": .4}, True, density=1.4, paint="roll2")
    for x in (-.115, .115):
        g = [[(x + e, 1.030 + (r + q) * np.cos(a), -.190 + (r + q) * np.sin(a)) for a in np.arange(9) * 2 * np.pi / 9] for (e, q), r in zip(((-.012, -.004), (-.012, .007), (.012, .007), (.012, -.004)), (.060,) * 4)]
        m.sheet("strap", g, lambda r_, c: {"spine": .6, "chest": .4}, True, density=1.2, paint="strap")
        wc.snake(m, "post", [(x * 1.16, 1.02, -.128), (x * 1.16, 1.22, -.134), (x * 1.10, 1.415, -.128)], [.0095] * 3, 5, lambda q: w, "steelrod", density=1.2)
    # Gli spallacci davanti.
    for s in (1, -1):
        strap(m, [(1.090, s * 96, .012), (1.150, s * 76, .010), (1.230, s * 58, .008), (1.310, s * 44, .008), (1.370, s * 42, .010), (1.404, s * 58, .014), (1.408, s * 104, .016), (1.388, s * 140, .020)], .019, thick=.011, out=.004 + OVER[0])
        buckle(m, on(1.255, s * 53, .020 + OVER[0]), (s * .8, 0, 1), (0, 1, 0), .022, body(on(1.255, s * 53)))
    # La pertica: legno, puntale di ferro e il laccio in cima.
    low, high = np.array((-.196, .955, -.215)), np.array((-.150, 1.830, -.175))
    way = (high - low) / np.linalg.norm(high - low)
    wc.snake(m, "pole", [low + (high - low) * t for t in (0, .35, .7, 1)], [.0125, .0130, .0125, .0120], 6, lambda q: w, "wood", density=1.2)
    for a, b in ((0, .09), (.90, 1.0)):
        wc.snake(m, "ferrule", [low + (high - low) * t for t in (a, (a + b) / 2, b)], [.0165] * 3, 6, lambda q: w, "steelrod", density=1.3)
    top = high + way * .10
    wc.loop(m, "noose", top + (.03, .03, 0), way * .115 + np.array((.02, 0, 0)), np.array((.082, 0, .020)), .0075, lambda p: w, "rope", n=16, sides=5)
    wc.snake(m, "rope", [high - way * .02 + (.016, 0, .010), high - way * .30 + (.018, 0, .012), high - way * .52 + (.017, 0, .012)], [.0075] * 3, 5, lambda q: w, "rope", density=1.1)


def cappuccio(m):
    """Un cappuccio profondo di tela cerata, con la visiera rigida che fa ombra agli occhi e la punta che cade dietro."""
    # Quota, mezza larghezza, quanto va avanti, quanto indietro, da che grado comincia (0 = chiuso davanti).
    levels = ((1.800, .003, .004, .060, 0), (1.793, .024, .056, .096, 0), (1.768, .060, .100, .134, 0), (1.732, .093, .126, .164, 0), (1.698, .111, .124, .172, 34), (1.652, .122, .118, .152, 48), (1.600, .120, .112, .122, 54),
              (1.545, .116, .106, .110, 56), (1.490, .113, .100, .112, 54), (1.440, .122, .104, .122, 46))
    rows = []
    for y, rx, ahead, behind, start in levels:
        turn = np.radians(np.linspace(start, 360 - start, 19))
        s, c = np.sin(turn), np.cos(turn)
        rows.append(np.stack([rx * np.sign(s) * np.abs(s) ** .92, y - float(np.interp(y, (1.44, 1.60, 1.70, 1.79), (.012, .016, .030, .046))) * np.maximum(-c, 0) ** 1.5, np.where(c > 0, ahead, behind) * c - .012], 1))
    rows = np.array([tm.grown(r) for r in rows])
    weigh = lambda r, c: {"head": 1} if levels[r][0] > 1.52 else {"head": .55, "neck": .45}
    m.sheet("hood", rows, weigh, False, False, density=1.7, paint="hood2")
    m.sheet("hood", rows[1:] * (.955, 1, .955) + (0, -.004, -.004), lambda r, c: weigh(r + 1, c), False, True, density=.6, paint="dark")
    # Il bordo dell'apertura: in alto sporge e fa da visiera.
    edge = np.concatenate([rows[4:, 0][::-1], rows[3, :1], rows[4:, -1]])
    who = [len(levels) - 1 - k for k in range(len(levels) - 4)] + [3] + list(range(4, len(levels)))
    high = np.array([float(smooth(1.66, 1.75, levels[k][0])) for k in who])
    front, under = np.zeros_like(edge), np.zeros_like(edge)
    front[:, 2] = .016 + .050 * high
    front[:, 0] = np.sign(edge[:, 0]) * .006
    front[:, 1] = -.030 * high
    under[:, 2] = .004 + .044 * high
    under[:, 1] = -.016 - .028 * high
    grid = np.array([edge - (0, 0, .004), edge + front, edge + under])
    w = lambda r, c: weigh(who[c], 0)
    m.sheet("brim", grid, w, False, True, density=1.6, paint="trim", settled=True)
    m.sheet("brim", grid - (0, .003, .002), w, False, False, density=.6, paint="dark", settled=True)


def occhialoni(m):
    """Occhialoni da saldatore tirati su sulla fronte."""
    pts = [(1.688 - .016 * np.cos(np.radians(d)) * -1, d) for d in np.linspace(-180, 180, 19)]
    p = np.array([tm.grown(np.array([on_head(y, d, .019)]))[0] for y, d in pts])
    out = np.array([tm.grown(np.array([on_head(y, d, .050)]))[0] for y, d in pts]) - p
    ribbon(m, p, out, .014, "strap", .007, lambda q: {"head": 1})
    for s in (1, -1):
        c = tm.grown(np.array([(s * .042, 1.704, .112)]))[0]
        wc.puck(m, "cup", c - np.array((s * .28, .26, 1)) * .012, (s * .28, .26, 1), .040, .046, {"head": 1}, "lens", n=10, hole=.74, sunk=.28, density=2.0)
    wc.snake(m, "bridge", tm.grown(np.array([(-.018, 1.704, .142), (0, 1.710, .146), (.018, 1.704, .142)])), [.008] * 3, 5, lambda q: {"head": 1}, "steelrod", density=1.4)


# nome: (titolo, posto, ricetta)
PIECES = dict(cappuccio=("Cappuccio cerato", "head", cappuccio), occhialoni=("Occhialoni", "head", occhialoni), spallaccio=("Spallaccio", "shoulders", spallaccio), cerata=("Mezza cerata", "shoulders", cerata),
              gilet=("Gilet imbottito", "chest", gilet), corazza=("Mezza corazza", "chest", corazza), guantone=("Guanto della presa", "arms", guantone), cima=("Cima e rampino", "arms", cima),
              falda=("Mezza falda", "legs", falda), lanterna=("Cintura con lanterna", "legs", lanterna), gambale=("Gambale", "legs", gambale), stivaloni=("Stivaloni da palude", "legs", stivaloni),
              zaino=("Zaino e laccio", "back", zaino))
# Chi porta già la sua mano sinistra, o copre i capelli.
OWN_HANDS = dict(guantone="L")
NO_HAIR = ("cappuccio",)
PAINTERS = {}
