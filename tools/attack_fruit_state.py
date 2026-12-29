"""I frutti che dicono cosa lasciano addosso, come fermano e cosa resta (pagine 5 e 6 del pannello)."""
import types

from attack_fruit_core import *
from fruit_model import GOLDEN


def pomodorosso(m):
    # Spaccato dal calore: dentro le crepe c'è la brace.
    p = round_([(.17, 0), (.245, .10), (.255, .22), (.12, .37), (-.08, .385), (-.25, .27), (-.31, .12), (-.29, 0)], 12)

    def lobes(q, k):
        a = np.arctan2(q[0], q[2])
        s = 1 + .055 * np.cos(a * 6) * smooth(-.30, .15, q[1])
        return q * (s, 1, s)
    put(m, "body", lathe(p, 18, lobes), "burst", mottle=.18, dip=.06, density=1.25)
    for a in ring(5, 12):
        o = out_of(a)
        plate(m, o * .02 + (0, .262, 0), o + (0, .20, 0), (0, 1, 0), .32, .058, "leaf", flare=-.30, keel=.25, shape=((0, .7), (.35, 1), (1, .03)), thick=.004)
    stem(m, [(0, .20, 0), (.01, .32, 0), (.06, .42, 0)], .036, "leaf")


def burst(t):
    out = peel("pomodoro")(t)
    # Le crepe si aprono sul davanti e sui fianchi, e attorno la buccia è bruciata.
    p = t["p"] @ rot(y=205)      # la spaccatura più bella davanti
    open_ = smooth(.40, .62, noise(p * 2.6, 861)) * smooth(.24, .10, p[:, 1])
    k = cracks(p, 3.3, 3.1, .26) * open_
    out = line((44, 12, 10), out, k > .04, .72)
    return np.where((k > .46)[:, None], ember({**t, "part": {"heat": .05}}), out)


def corazzucca(m):
    # Una zucca corazzata: ogni costola è una piastra di ferro coi rivetti.
    p = round_([(.20, 0), (.26, .13), (.22, .30), (.03, .415), (-.17, .37), (-.29, .21), (-.27, 0)], 9)
    n = 8

    def lobe(a):
        return 1 - .15 * np.abs(np.cos(a * n / 2)) ** 6
    rows = lathe(p, n * 3, lambda q, k: q * (lobe(np.arctan2(q[0], q[2])), 1, lobe(np.arctan2(q[0], q[2]))))
    put(m, "body", rows, "zucca", mottle=.2, dip=.12, tone=.04)
    ys = np.array([.262, .20, .06, -.09, -.22])
    for a in ring(n, 180 / n):
        half = np.radians(360 / n / 2 * .66)
        band = np.array([[out_of(a + x) * (girth(p, y) * (1 - abs(x) / half * .03) + .030) + (0, y, 0) for x in (-half, 0, half)] for y in ys])
        put(m, "armor", band, "riveted", False)
        # Lo spessore della piastra, ai due lati.
        for col, flip in ((0, True), (-1, False)):
            edge = band[:, col]
            put(m, "side", np.stack([edge, edge * (.90, 1, .90)], 1), "metal", False, flip=flip, settled=True)
        for row, flip in ((0, True), (-1, False)):
            edge = band[row]
            put(m, "lip", np.stack([edge, edge * (.90, .985, .90)]), "metal", False, flip=flip, settled=True)
    stem(m, [(0, .19, 0), (.01, .30, 0), (.07, .40, .02)], .062, "husk", 6)


def languria(m):
    # Una fetta d'anguria così stanca che si piega e cola.
    tall, wide, thick = .92, .34, .080

    def bend(x, y, z):
        """y da 0 (la buccia) a 1 (la punta): la punta si affloscia di lato e in avanti."""
        k = max(y - .30, 0) / .70
        a = k * 2.7
        r = .70 * tall / 2.7
        side = r * (1 - np.cos(a))
        up = min(y, .30) * tall + r * np.sin(a)
        return np.array([side + x * np.cos(a), up - x * np.sin(a) * 1.0 - .30, z + .10 * k * k])
    rows = 9
    ys = np.linspace(1, 0, rows)
    front, back, left, right = [], [], [], []
    for y in ys:
        w = wide * (1 - y) ** .92 + .012
        # Il bordo della buccia è tondo: in mezzo scende di più.
        line_ = [bend(x * w, y - .15 * (1 - y) * (1 - x * x), 0) for x in (-1, -.5, 0, .5, 1)]
        f = np.array(line_) + (0, 0, thick)
        b = np.array(line_) - (0, 0, thick)
        front.append(f), back.append(b[::-1]), left.append([b[0], f[0]]), right.append([f[-1], b[-1]])
    put(m, "front", np.array(front), "slice", False, settled=True)
    put(m, "back", np.array(back), "slice", False, settled=True)
    put(m, "left", np.array(left), "slice", False, settled=True)
    put(m, "right", np.array(right), "slice", False, settled=True)
    put(m, "nose", np.array([back[0][::-1], front[0]]), "slice", False, settled=True)
    under = np.array([front[-1], back[-1][::-1]])
    put(m, "rind", under, "anguria", False, settled=True, melon=7)
    # Le gocce: colano dalla punta, e da sotto la buccia.
    for x, y, z, long, fat in ((.415, .035, .10, .20, .036), (.33, .10, .16, .13, .030), (-.20, -.40, .06, .11, .030), (.02, -.45, .07, .16, .038), (.23, -.39, .05, .08, .026)):
        put(m, "drop", lathe([(0, .006), (-long * .55, fat * .35), (-long * .86, fat), (-long, 0)], 6) + (x, y, z), "polpa_rossa", tone=.22)


def slice_(t):
    """Una fetta: v = 1 alla buccia. Polpa coi semi, poi il bianco, poi il verde."""
    v, u, p = t["v"], t["u"], t["p"]
    out = shade(t, natural("polpa_rossa"), .66 + t["lit"] * .22 + (noise(p * 22, 851) - .5) * .30)
    if t["part"]["w"] > .3:
        a, b = u * 5.0, v * 8.0
        a = a + .5 * (np.floor(b) % 2)
        seed = np.hypot((np.mod(a, 1) - .5) * .9, (np.mod(b, 1) - .5) * .55) < .155
        out = np.where((seed & (v > .22) & (v < .80))[:, None], HUSK[0], out)
    out = np.where((v > .87)[:, None], shade(t, CREAM, .80 + t["lit"] * .15), out)
    return np.where((v > .935)[:, None], shade(t, natural("anguria"), .45 + t["lit"] * .3), out)


def scivolanana(m):
    # La buccia di banana, aperta e vuota: quattro lembi che si afflosciano dal picciolo.
    way = np.array([(.030, .30), (.075, .27), (.165, .13), (.255, -.06), (.345, -.19), (.450, -.235)])
    for k, (a, long, twist) in enumerate(((20, 1.0, 5), (112, .94, -8), (196, 1.03, 6), (290, .92, -5))):
        rows = []
        for j, (r, y) in enumerate(way):
            t = j / (len(way) - 1)
            o = out_of(np.radians(a + twist * t))
            side = np.array([o[2], 0, -o[0]])
            w = (.040, .068, .104, .108, .082, .012)[j]
            along = np.gradient(way, axis=0)[j]
            up = o * -along[1] + np.array([0, along[0], 0])
            up /= np.linalg.norm(up)
            at = o * r * long + (0, y + .03 * np.sin(k * 2.0) * t, 0)
            # Un lembo è una doccia: fuori gialla, dentro bianca, coi bordi che si arricciano in giù.
            rows.append([at - side * w - up * w * .34, at + up * .010, at + side * w - up * w * .34, at - up * .022])
        put(m, "strip", np.array(rows), "peeled", True, tone=.02)
        end = rows[-1][1]
        spike(m, end - (0, .008, 0), end - rows[-2][1], .045, .018, "husk", 4)
    # Il capo della buccia, col picciolo spezzato in cima.
    put(m, "neck", lathe([(.53, .036), (.45, .034), (.36, .046), (.275, .088), (.22, .095)], 8, lambda q, c: q + (.05 * smooth(.30, .53, q[1]), 0, 0)), "banana", hard=True, tone=-.02)
    put(m, "stump", lathe([(.555, 0), (.553, .034), (.50, .038)], 8) + (.050, 0, 0), "husk", hard=True)


def peeled(t):
    """La buccia aperta: il giallo da una parte, il bianco coi fili dall'altra (la metà di sotto del lembo)."""
    inside = t["u"] > .5
    thread = np.abs(np.mod(t["u"] * 16 + noise(t["p"] * 6, 981) * .8, 1) - .5) < .09
    pale = shade(t, CREAM, .74 + t["lit"] * .22 - thread * .22)
    old = noise(t["p"] * 12, 982) > .74
    out = np.where(old[:, None], shade(t, HUSK, .5 + t["lit"] * .3), peel("banana")(t))
    return np.where(inside[:, None], pale, out)


def fiacco_india(m):
    # Una pala di fico d'India floscia: si piega in avanti, coi frutti che pendono.
    n, rows = 12, []
    outline = [(-.44, .001), (-.40, .080), (-.26, .195), (-.06, .262), (.14, .270), (.30, .205), (.40, .100), (.43, .001)]

    def flop(x, y, z):
        """Da metà in su la pala si affloscia verso chi guarda."""
        k = max(y + .06, 0)
        a = k * 4.1
        r = 1 / 4.1
        return np.array([x, min(y, -.06) + r * np.sin(a) - z * np.sin(a) * .0, r * (1 - np.cos(a))]) + np.array([0, -np.sin(a), np.cos(a)]) * z
    for y, w in outline:
        rows.append([flop(np.sin(a) * w, y, np.cos(a) * min(.066, w * .5 + .001)) for a in ring(n)])
    put(m, "pad", np.array(rows), "cactus", mottle=.3)
    # I frutti sul bordo: pendono tutti, stanchi.
    p = [(.095, 0), (.080, .052), (-.02, .066), (-.085, .046), (-.095, 0)]
    for x, y, turn, tone in ((-.19, .28, -22, 0), (-.04, .40, -6, .06), (.13, .36, 10, -.06), (.24, .20, 26, .02)):
        root = flop(x, y, .0)
        down = np.array([np.sin(np.radians(turn)), -1, .35])
        down /= np.linalg.norm(down)
        turned(m, "pear", p, 8, root + down * .085, -down, "ficodindia", mottle=.24, dots=22, tone=tone)
        turned(m, "crown", [(-.090, .030), (-.105, .040), (-.095, 0)], 6, root + down * .085, -down, "husk", settled=True, flip=True)


def cactus(t):
    """La pala: verde, coi ciuffetti di spine a losanga."""
    out = peel("pala")(t)
    a, b = t["p"][:, 0] * 10.5, t["v"] * t["h"] * 9
    a = a + .5 * (np.floor(b) % 2)
    x, y = np.mod(a, 1) - .5, np.mod(b, 1) - .5
    out = np.where((np.hypot(x, y) < .16)[:, None], natural("pala")[1], out)
    return np.where((((np.abs(x + y) < .06) | (np.abs(x - y) < .06)) & (np.hypot(x, y) < .22))[:, None], CREAM[4], out)


def cacaos(m):
    # Una cabossa storta: le costole non vanno d'accordo, e le fave sono ovunque.
    rng = np.random.default_rng(23)
    n = 16
    p = round_([(.36, 0), (.33, .06), (.22, .16), (.02, .225), (-.20, .175), (-.36, .065), (-.45, 0)], 11)
    shift = np.cumsum(rng.choice([-1, 0, 1, 1], len(p)))

    def torn(q, k):
        row = int(np.argmin(np.abs(p[:, 0] - q[1])))
        s = 1.10 if (k + shift[row]) % 2 == 0 else .84
        y = q[1]
        return q * (s, 1, s) + (.10 * np.sin(y * 6.5), 0, .05 * np.sin(y * 9 + 1))
    put(m, "pod", lathe(p, n, torn), "chaos", mottle=.34, dip=.08)
    stem(m, [(.075, .34, 0), (.09, .40, 0), (.05, .45, .02)], .036)
    bean = [(.056, 0), (.030, .030), (-.030, .032), (-.054, 0)]
    for k in range(13):
        y = .30 - .66 * k / 12
        a = k * GOLDEN + rng.uniform(-.4, .4)
        o = out_of(a)
        r = girth(p, y) + rng.uniform(.0, .02) if k % 3 else girth(p, y) + rng.uniform(.10, .16)
        turned(m, "bean", bean, 6, o * r + (.10 * np.sin(y * 6.5), y, .05 * np.sin(y * 9 + 1)), rng.normal(size=3), "bean", tone=rng.uniform(-.05, .10))


def chaos(t):
    """Le costole della cabossa: a fasce, e ogni fascia riparte per conto suo."""
    out = two("cacao", "cacao_verde", 1031, 3.2, .3)(t)
    v = t["v"] + .03 * np.sin(t["u"] * 2 * np.pi * 3)
    band = np.floor(v * 6)
    k = np.abs(np.mod(t["u"] * (7 + band % 3) + band * .37, 1) - .5) * 2
    fade = smooth(.02, .14, t["v"]) * smooth(.98, .86, t["v"])
    dark_ = shade(t, hexes("1c0a05 3a170b 5a2812"), .2 + t["lit"] * .6)
    return np.where(((k < .20) & (fade > .5) | (np.abs(np.mod(v * 6, 1) - .5) > .475))[:, None], dark_, out)


def bean(t):
    crease = np.abs(np.mod(t["u"] * 2, 1) - .5) < .06
    return shade(t, hexes("180a06 3a1c10 6b3820 9a5a34 c78a58"), .28 + t["lit"] * .72 - crease * .3 + t["part"].get("tone", 0))


def albiscossa(m):
    # Un'albicocca coi due poli di rame, e la scintilla in mezzo.
    p = round_([(.17, 0), (.235, .09), (.20, .225), (.02, .305), (-.17, .265), (-.29, .13), (-.32, 0)], 10)
    cleft = np.radians(20)

    def split(q, k):
        s = 1 - .18 * np.exp(-((np.arctan2(q[0], q[2]) - cleft) / .17) ** 2) * smooth(-.36, -.16, q[1])
        return q * (s, 1, s)
    put(m, "body", lathe(p, 15, split) - (0, .06, 0), "apricot", mottle=.3, dip=.06)
    tips = []
    for s in (-1, 1):
        base = np.array([s * .140, .120, 0])
        put(m, "plug", lathe([(.045, 0), (.045, .040), (.030, .052), (-.03, .056)], 7) @ rot(z=-14 * s).T + base, "metal", hard=True)
        pole = curve([base, base + (s * .070, .14, 0), base + (s * .075, .27, 0), base + (-s * .010, .345, 0)], 5)
        tube(m, "pole", pole, .021, "copper", 6)
        # Il filo di rame avvolto alla base.
        for k in range(2):
            ring_of(m, "coil", pole[0] + (pole[2] - pole[0]) * (.45 + .32 * k), .030, .014, "copper", rot(z=-16 * s), 6, 3)
        orb(m, pole[-1], .034, "copper", 6, 4)
        tips.append(pole[-1])
    # La scintilla: un filo spezzato, con le punte che scappano.
    a, b = tips
    zig = np.array([a, a + (0, .055, .02), a + (0, -.050, -.01), a + (0, .060, .02), a + (0, -.045, .0), b])
    zig[:, 0] = np.linspace(a[0], b[0], 6)
    tube(m, "spark", zig, (.014, .024, .027, .027, .024, .014), "spark", 4, heat=.25)
    for at, way, long in ((zig[1], (-.3, 1, .3), .12), (zig[3], (.3, 1, -.3), .14), (zig[2], (0, -1, .5), .11)):
        spike(m, at, way, long, .018, "spark", 3)


SPARK = [(70, 160, 232), (150, 216, 255), (240, 252, 255)]


def spark(t):
    return np.array(SPARK, float)[np.digitize(noise(t["p"] * 20, 991) + t["part"].get("heat", 0), (.34, .60))]


def copper(t):
    v = .24 + t["lit"] * .78 + (noise(t["p"] * 26, 992) - .5) * .3
    out = shade(t, hexes("1d0c06 4a1f0f 8a4322 c47142 eea878"), v)
    return np.where((noise(t["p"] * 13, 993) > .74)[:, None], shade(t, hexes("0c1614 1b322d 30554b 55806f"), v), out)


def limalimone(m):
    # Un limone di ferro con la buccia da lima; il giallo resta sulle due punte.
    p = round_([(.39, 0), (.375, .055), (.29, .135), (.10, .265), (-.09, .265), (-.27, .135), (-.36, .062), (-.42, .035), (-.43, 0)], 14)
    turn = rot(z=-24)
    put(m, "body", lathe(p, 13) @ turn.T, "rasp", turn=turn, density=1.1)
    # Il codolo della lima, al posto del picciolo.
    tang = [turn @ np.array([0, y, 0]) for y in (.36, .46, .60)]
    put(m, "tang", pipe(tang, (.040, .034, .003), 4, 45), "metal", hard=True)
    put(m, "collar", lathe([(.425, .036), (.420, .062), (.385, .070), (.36, .05)], 8) @ turn.T, "brass", settled=True)
    frond(m, turn @ np.array([.02, .37, 0]), (.95, .10, .25), .28, .105, -.5)


def rasp(t):
    """Acciaio zigrinato a croce; verso le punte la zigrinatura finisce e torna la buccia gialla."""
    q = t["part"]
    y = (t["p"] @ q["turn"])[:, 1]
    x, v = t["u"] * t["w"], t["v"] * t["h"]
    a, b = np.mod((x + v) * 15, 1), np.mod((x - v) * 15, 1)
    tooth = np.minimum(a, b)
    steel = shade(t, STEEL_DARK, .40 + t["lit"] * .60 + np.where(tooth < .24, -.42, .20 * (tooth > .52)) + (noise(t["p"] * 12, 994) - .5) * .25)
    edge = np.abs(y - .0) + (noise(t["p"] * 9, 995) - .5) * .12
    return np.where((edge > .235)[:, None], peel("limone")(t), steel)


def melamarcia(m):
    # Mezza sana e mezza marcia: nera, viola, sfondata, e col buco.
    p = round_([(.21, 0), (.30, .11), (.285, .24), (.10, .355), (-.14, .325), (-.33, .20), (-.375, .10), (-.32, 0)], 11)

    def rot_in(q, k):
        s = 1 + .06 * np.cos(np.arctan2(q[0], q[2]) * 5) * smooth(.05, -.35, q[1])
        bad = smooth(-.02, .28, q[0] * .80 + q[2] * .45 + q[1] * .20)
        sunk = 1 - bad * (.10 + .16 * (noise(np.array([q]) * 7, 31)[0] - .3))
        return q * (s * sunk, 1 - .06 * bad, s * sunk)
    put(m, "body", lathe(p, 16, rot_in), "rotten", dip=.10, mottle=.22, density=1.1)
    # Il buco del verme: un orlo e il fondo scuro.
    way = np.array([.30, .12, .95])
    turn = aim(way)
    at = way / np.linalg.norm(way) * .292
    put(m, "hole", lathe([(-.04, .100), (.040, .094), (.054, .072), (.030, .060), (.026, 0)], 9) @ turn.T + at, "wormy", settled=True, flip=True)
    stem(m, [(0, .20, 0), (-.01, .31, 0), (.05, .40, 0)], .030)
    # La foglia secca, accartocciata.
    frond(m, (0, .32, 0), (-.8, .45, .35), .27, .10, -.75, "dry")


def rotten(t):
    p = t["p"]
    good = peel("mela")(t)
    k = p[:, 0] * .80 + p[:, 2] * .45 + p[:, 1] * .20 + (noise(p * 5, 996) - .5) * .30
    bad = shade(t, hexes("060407 140d1a 2a1a36 4a2f5c 7a5a86"), .22 + t["lit"] * .60 + (noise(p * 9, 997) - .5) * .5)
    spot = noise(p * 17, 998) > .72
    bad = np.where(spot[:, None], shade(t, hexes("0e140c 26301c 48562f 78864e"), .3 + t["lit"] * .6), bad)
    out = np.where((k > -.01)[:, None], shade(t, hexes("160a08 34160e 5c2a18 86462a"), .3 + t["lit"] * .7), good)
    return np.where((k > .045)[:, None], bad, out)


def wormy(t):
    return np.where((t["v"] > .56)[:, None], shade(t, hexes("030203 0a060a 150c14"), .3), shade(t, hexes("0e070c 2a1622 4c2c3a 7c5058"), .45 + t["lit"] * .5))


def dry(t):
    return leafy(t, hexes("120a06 2e1b0f 553519 83582c ad8348"))


def ribrezzo(m):
    # Ribes bianco: chicchi trasparenti col seme scuro dentro, tutti voltati verso di te.
    stalk = curve([(.02, .50, 0), (.0, .30, 0), (-.02, .05, 0), (.02, -.20, 0), (.01, -.36, 0)], 8)
    tube(m, "stalk", stalk, np.linspace(.018, .009, 8), "leaf", 4)
    rng = np.random.default_rng(29)
    for k in range(13):
        t = k / 12
        y = .30 - .72 * t
        a = k * GOLDEN
        r = (.165 - .10 * t) * (1 if k < 12 else 0)
        size = .108 - .034 * t
        x = np.interp(y, stalk[::-1, 1], stalk[::-1, 0])
        at = np.array([x + np.sin(a) * r, y, np.cos(a) * r])
        # Il seme guarda sempre avanti, un po' storto.
        orb(m, at, size, "currant", 6 if size < .09 else 7, 5, centre=at, face=(rng.uniform(-.22, .22), rng.uniform(-.16, .20), 1))
    frond(m, (.02, .44, 0), (-.85, .25, .35), .24, .13, -.35)
    frond(m, (.02, .44, 0), (.85, .15, .25), .22, .12, -.40)


def currant(t):
    """Un chicco: chiaro sull'orlo, più scuro in mezzo dove la polpa è spessa, col seme che si vede."""
    q = t["part"]
    d = t["p"] - q["centre"]
    d = d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
    f = np.asarray(q["face"], float) / np.linalg.norm(q["face"])
    k = d @ f
    vein = np.abs(np.mod(np.arctan2(d[:, 0], d[:, 2]) * 8 / (2 * np.pi), 1) - .5) < .06
    out = shade(t, natural("ribes"), .52 + t["lit"] * .44 - vein * .14 - .18 * smooth(.35, .8, k))
    # Il seme: una goccia storta e bruna, coi contorni sfumati dalla polpa (non una pupilla).
    x = np.cross((0, 1, 0), f)
    a, b = d @ x, d @ np.cross(f, x)
    a, b = a * .82 + b * .57, b * .82 - a * .57
    drop = np.hypot(a / (.20 - .16 * b), b / .44) + (noise(t["p"] * 40, 999) - .5) * .30
    near = k > 0
    out = np.where((near & (drop < 1.55))[:, None], shade(t, hexes("54431f 95804a c4ad72"), .60 + t["lit"] * .4), out)
    return np.where((near & (drop < 1))[:, None], shade(t, hexes("1f0f08 3f2212 6a4020"), .25 + t["lit"] * .55), out)


def nocciolo_duro(m):
    # Una pesca mangiata tutt'attorno: in mezzo il nocciolo è una palla di ferro.
    n = 16
    rng = np.random.default_rng(31)
    top = [(.24, 0), (.31, .10), (.275, .235), (.20, .305), (.155, .300), (.120, .205), (.115, .10)]
    low = [(-.115, .10), (-.125, .200), (-.165, .285), (-.215, .280), (-.315, .165), (-.385, .06), (-.365, 0)]
    for part, inner in ((top, slice(4, 7)), (low, slice(0, 3))):
        rows = lathe(part, n)
        bite = 1 + .16 * np.abs(np.sin(np.arange(n) * np.pi / n * 5)) - .10
        rows[inner, :, 0] *= bite
        rows[inner, :, 2] *= bite
        rows[inner, :, 1] += rng.uniform(-.016, .016, n)
        cut = 4 if part is top else 2
        put(m, "peel", rows[:cut + 1] if part is top else rows[cut:], "peach", mottle=.3, settled=True, flip=False)
        put(m, "bitten", rows[cut:] if part is top else rows[:cut + 1], "bitten", settled=True, flip=False)
    ball = np.array([(np.cos(x) * .205, np.sin(x) * .205) for x in np.linspace(0, np.pi, 9)])
    put(m, "stone", lathe(ball, 14), "ironball")
    stem(m, [(0, .23, 0), (.01, .33, 0), (.05, .41, 0)], .030)
    frond(m, (0, .32, 0), (.9, .25, .25), .28, .09, -.45)


def bitten(t):
    out = shade(t, natural("pesca"), .80 + (noise(t["p"] * 22, 1001) - .5) * .4 + t["lit"] * .2)
    return np.where((noise(t["p"] * (9, 26, 9), 1002) < .24)[:, None], shade(t, natural("pesca_rossa"), .62), out)


def ironball(t):
    """La palla da cannone: ferro scuro coi solchi del nocciolo."""
    p = t["p"]
    groove = np.abs(noise(p * (11, 7, 11), 1003) - .5) < .040
    return np.where(groove[:, None], STEEL_DARK[0], metal(t, base=.10))


def nail(m, at, way, long, thick, head, paint="metal", n=4):
    """Un chiodo piantato in at, con la testa in fuori."""
    way = np.asarray(way, float) / np.linalg.norm(way)
    turn = aim(way)
    put(m, "shank", lathe([(long, thick), (-.02, thick)], 3) @ turn.T + at, paint, hard=True)
    put(m, "head", lathe([(long + .022, 0), (long + .012, head), (long - .010, head * .5)], n) @ turn.T + at, paint, hard=True, settled=True)


def inchiodurian(m):
    # Un durian con chiodi veri al posto delle spine.
    p = round_([(.30, 0), (.24, .17), (.0, .245), (-.24, .18), (-.34, 0)], 8)
    put(m, "body", lathe(p, 11), "thorny", tone=-.05, mottle=.3)
    for k in range(30):
        y = .90 - 1.84 * (k + .5) / 30
        r = np.sqrt(1 - y * y)
        o = np.array([np.sin(GOLDEN * k) * r, y, np.cos(GOLDEN * k) * r])
        at = o * (.235, .31, .235) - (0, .02, 0)
        nail(m, at, o + (0, .05, 0), (.105, .150, .070)[k % 3], .015, .042, "nail", 5)
    put(m, "stalk", capped(pipe([(0, .24, 0), (.01, .36, 0), (.03, .45, 0)], [.052, .042, .056], 6)), "husk", hard=True)


def thorny(t):
    """La buccia del durian: verde oliva, a piccole piramidi."""
    out = peel("durian")(t)
    a, b = t["u"] * t["w"] * 11, t["v"] * t["h"] * 11
    k = np.maximum(np.abs(np.mod(a + b, 1) - .5), np.abs(np.mod(a - b, 1) - .5))
    return np.where((k > .44)[:, None], natural("durian")[1], out)


def nails(t):
    """Chiodi di ferro, con la testa consumata e un po' di ruggine."""
    v = .34 + t["lit"] * .74 + (noise(t["p"] * 40, 1011) - .5) * .25
    return np.where((noise(t["p"] * 9, 1012) > .62)[:, None], shade(t, hexes("1c0c06 4a2210 84401c b8683a"), v), shade(t, hexes("0c0d10 2b2f35 565c64 8d959d c9d0d6"), v))


def fichiodi(m):
    # Un fico aperto, pieno di chiodi invece che di semi.
    side = curve([(0, .43), (.045, .40), (.075, .29), (.165, .14), (.285, -.06), (.290, -.23), (.17, -.35), (0, -.375)], 9)
    outline = np.concatenate([side, side[-2:0:-1] * (-1, 1)])
    n = len(outline)
    flat = np.concatenate([outline, np.zeros((n, 1))], 1)
    mid = np.array([0, -.10, 0])
    shell = [flat + (0, 0, .04)]
    for a in (30, 58, 80):
        c, s = np.cos(np.radians(a)), np.sin(np.radians(a))
        deep = np.interp(flat[:, 1], [-.37, -.15, .1, .43], [.22, .29, .20, .08])
        shell.append((flat - mid) * (c, c, 0) + mid - np.stack([0 * deep, 0 * deep, deep * s], 1))
    shell.append(np.repeat([mid - (0, 0, .28)], n, 0))
    put(m, "skin", np.array(shell), "fico", ribs=14, mottle=.3)
    face = flat - mid
    put(m, "face", np.array([face + mid + (0, 0, .04), face * .86 + mid + (0, 0, .045), face * .62 + mid + (0, 0, -.02), face * .001 + mid + (0, 0, -.05)]), "figflesh", settled=True)
    rng = np.random.default_rng(37)
    for x, y in ((0, .10), (-.075, .0), (.080, .02), (-.150, -.10), (0, -.075), (.155, -.11), (-.075, -.185), (.085, -.18), (-.155, -.235), (0, -.275), (.150, -.245)):
        way = np.array([x * 1.6 + rng.uniform(-.25, .25), (y + .1) * 1.2 + rng.uniform(-.25, .25), 1.0])
        nail(m, np.array([x, y, .0]), way, rng.uniform(.13, .20), .013, .036, "nail", 6)
    stem(m, [(0, .40, .0), (.005, .46, 0), (.035, .52, 0)], .032, "leaf")


def figflesh(t):
    v = t["v"]
    pulp = shade(t, natural("polpa_fico"), .62 + (noise(t["p"] * (30, 30, 12), 1021) - .5) * .7 + t["lit"] * .15)
    return np.where((v < .27)[:, None], shade(t, CREAM, .84 + (noise(t["p"] * 24, 1022) - .5) * .2), pulp)


FAMILY = types.SimpleNamespace(PAINTERS=painters(burst=burst, slice=slice_, peeled=peeled, cactus=cactus, chaos=chaos, bean=bean, apricot=two("albicocca", "pesca_rossa", 1032, 2.8, .75), spark=spark, copper=copper,
                                                 rasp=rasp, rotten=rotten, wormy=wormy, dry=both_sides(dry), currant=currant, peach=two("pesca", "pesca_rossa", 1033, 2.4, .2), bitten=bitten, ironball=ironball, thorny=thorny, nail=nails, figflesh=figflesh))
FRUITS = {"pomodorosso": (pomodorosso, 0, 14, EMBER), "languria": (languria, -8, 4, ()), "scivolanana": (scivolanana, 0, 14, ()), "fiacco_india": (fiacco_india, 16, 6, ()), "cacaos": (cacaos, 0, 6, ()),
          "albiscossa": (albiscossa, 0, 6, SPARK), "limalimone": (limalimone, 0, 6, ()), "melamarcia": (melamarcia, 8, 8, ()), "ribrezzo": (ribrezzo, 0, 2, ()), "nocciolo_duro": (nocciolo_duro, 0, 4, ()),
          "inchiodurian": (inchiodurian, 10, 8, ()), "fichiodi": (fichiodi, 14, 4, ()), "corazzucca": (corazzucca, 12, 14, ())}
