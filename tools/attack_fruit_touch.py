"""I frutti che dicono cosa succede quando un colpo tocca (pagina 4 del pannello)."""
import types

from attack_fruit_core import *
from fruit_model import wedge_ball


def melagranata(m):
    # Una melagrana con la spoletta di una bomba a mano al posto del picciolo.
    wedge_ball(m, (.35, .34, .35), 62, "melagrana", "cream", 11, 8, .82, dip=.10, mottle=.24)
    rng = np.random.default_rng(12)
    for y, count in ((.20, 2), (.10, 3), (0, 3), (-.10, 3), (-.20, 2)):
        for k in range(count):
            a = np.radians((k - (count - 1) / 2) * 20 + rng.uniform(-4, 4))
            r = np.sqrt(max(.33 ** 2 - y * y, 0)) * .82
            orb(m, (np.sin(a) * r, y, np.cos(a) * r), .058, "chicco", 5, 4, tone=.16)
    for a in ring(6, 30):
        plate(m, out_of(a) * .070 + (0, .300, 0), out_of(a) * .75 + (0, 1, 0), out_of(a), .13, .055, "melagrana", flare=.45, tip=.3, thick=.006)
    put(m, "fuse", lathe([(.545, 0), (.545, .052), (.475, .056), (.465, .086), (.405, .086), (.395, .062), (.29, .062)], 8), "metal", hard=True)
    # La leva: parte da sopra e scende lungo il fianco.
    lever = curve([(.0, .555, 0), (-.12, .545, 0), (-.25, .43, 0), (-.375, .22, 0), (-.405, .02, 0)], 8)
    side = np.array([0, 0, .042])
    along = np.gradient(lever, axis=0)
    out = np.stack([along[:, 1], -along[:, 0], 0 * along[:, 0]], 1)
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    out *= np.sign((out * (-1, .6, 0)).sum(axis=1, keepdims=True))
    box = np.stack([lever - side, lever + side, lever + side + out * .020, lever - side + out * .020], 1)
    put(m, "lever", capped(box), "metal", hard=True)
    ring_of(m, "ring", (.150, .425, .02), .072, .013, "brass", rot(x=78, y=18), 10, 4)
    tube(m, "pin", [(-.09, .435, 0), (.0, .435, 0), (.10, .435, 0)], .012, "brass", 4)


def lamponembo(m):
    # Un lampone che in alto è un temporale: nuvole nere, e sotto la saetta.
    rng = np.random.default_rng(7)
    for y, count, r, size, paint in ((.245, 1, 0, .150, "nube"), (.185, 5, .185, .140, "nube"), (.055, 6, .235, .118, "nube"), (-.065, 6, .190, .100, "lampone"), (-.165, 5, .135, .092, "lampone"), (-.255, 3, .060, .078, "lampone")):
        for k, a in enumerate(ring(count, y * 420)):
            puff = size * (rng.uniform(.88, 1.12) if paint == "nube" else 1)
            orb(m, out_of(a) * r + (0, y + (rng.uniform(-.02, .02) if paint == "nube" else 0), 0), (puff, puff * .88, puff), paint, 6, 4, tone=(-.18 if paint == "nube" else 0) + rng.uniform(-.06, .06), mottle=.2, tip=-.42)
    orb(m, (0, -.03, 0), (.17, .22, .17), "lampone", 4, 4, tone=-.3)
    # La saetta: tre pezzi a zig zag, che esce da sotto.
    zig = np.array([(-.055, -.245), (.030, -.245), (.005, -.355), (.070, -.355), (-.045, -.545), (-.010, -.405), (-.070, -.405)])
    front = np.concatenate([zig, np.full((7, 1), .022)], 1)
    back = front * (1, 1, -1)
    centre = np.array([0, -.375, 0])
    put(m, "bolt", np.array([np.repeat([centre + (0, 0, .026)], 7, 0), front, back, np.repeat([centre - (0, 0, .026)], 7, 0)]), "bolt", hard=True)
    # Il cappuccio di foglioline del lampone, in cima alla nuvola.
    for a in ring(5, 12):
        petal(m, out_of(a) * .02 + (0, .365, 0), out_of(a) + (0, .12, 0), (0, 1, 0), .20, .055, "leaf", flare=-.42)
    stem(m, [(0, .36, 0), (.0, .42, 0), (.03, .48, 0)], .026, "leaf")


BOLT = [(236, 168, 30), (255, 222, 82), (255, 248, 206)]


def bolt(t):
    return np.array(BOLT, float)[np.digitize(noise(t["p"] * 16, 921) + .25 * (t["lit"] - .5), (.34, .62))]


def coccolpo(m):
    # Un cocco ammaccato, fasciato come il pugno di un pugile.
    def dent(q, k):
        away = np.linalg.norm(q - (.12, .17, .32)) / .20
        return q * (1 - .20 * np.exp(-away ** 2))
    p = round_([(.37, 0), (.33, .16), (.12, .345), (-.10, .355), (-.29, .20), (-.36, 0)], 10)
    put(m, "nut", lathe(p, 14, dent), "crash", mottle=.45, tone=-.04)
    # Le bende: giri storti attorno alla parte bassa, uno che sale di traverso.
    for y, tip, lean, over in ((-.045, 7, 3, .018), (-.115, -5, 5, .022), (-.185, 6, -4, .018), (-.245, -4, 2, .015)):
        wrap = []
        for dy, dr in ((.050, -.050), (.045, over), (-.045, over), (-.050, -.050)):
            wrap.append([(np.sin(a) * (girth(p, y + dy) + dr), y + dy, np.cos(a) * (girth(p, y + dy) + dr)) for a in ring(14)])
        put(m, "wrap", np.array(wrap) @ rot(z=tip, x=lean).T, "gauze", settled=True)
    a = np.linspace(.2, 2.6, 8)
    band = []
    for k, x in enumerate(a):
        y = -.06 + .34 * np.sin((x - .2) / 2.4 * np.pi) ** .9
        o = np.array([np.sin(x), 0, np.cos(x)])
        r = girth(p, y)
        slope = np.array([0, .048, 0]) - o * .048 * np.interp(y, [-.1, .1, .3], [0, .25, 1.0])
        band.append([o * (r - .060) + (0, y, 0) - slope, o * (r + .022) + (0, y, 0) - slope, o * (r + .022) + (0, y, 0) + slope, o * (r - .060) + (0, y, 0) + slope])
    put(m, "band", capped(np.array(band)), "gauze", True, length=1)
    # Il capo che penzola.
    end = np.array([(.30, -.13, .17), (.36, -.22, .19), (.335, -.33, .22), (.37, -.42, .20)])
    side = np.array([.015, .012, -.045])
    put(m, "loose", capped(np.array([[q - side, q + (.014, 0, .008), q + side, q - (.014, 0, .008)] for q in end])), "gauze", True, length=1)


def crash(t):
    """Il guscio del cocco, coi peli e la botta: una crepa a stella."""
    p = t["p"]
    out = peel("cocco")(t)
    hair = noise(p * (60, 7, 60), 931)
    out = np.where((hair < .22)[:, None], natural("cocco")[1], out)
    d = p - np.array([.12, .17, .32]) * .92
    x, y = d @ np.array([.93, 0, -.35]), d @ np.array([-.15, .90, -.40])
    r, a = np.hypot(x, y), np.arctan2(y, x)
    near = (p[:, 2] > 0) & (r < .26)
    ray = np.abs(np.mod(a * 7 / (2 * np.pi) + .12 * np.sin(r * 40), 1) - .5) * r
    out = np.where((near & (ray < .0125 * (1 - r / .27) + .003))[:, None], CREAM[4], out)
    return np.where((near & (r < .034))[:, None], CREAM[3], out)


def gauze(t):
    """Garza: chiara, a trama, sporca sui bordi."""
    side, along = (t["u"], t["v"] * t["h"]) if t["part"].get("length") else (t["v"], t["u"] * t["w"])
    weave = (np.mod(along * 46, 1) < .24)
    v = .58 + t["lit"] * .42 - weave * .13 + (noise(t["p"] * 16, 941) - .5) * .30
    out = shade(t, hexes("2f2418 6e5b41 a8926d d6c5a0 efe5cb"), v)
    dirty = noise(t["p"] * 8, 942) > .70
    return np.where(dirty[:, None], shade(t, hexes("2f2418 5a462e 846a48 ab9067"), v), out)


def uvalanga(m):
    # Il grappolo rotola giù: acini minuscoli in cima, enormi in fondo.
    rng = np.random.default_rng(14)
    rows = ((.40, 1, 0, .034), (.345, 3, .036, .040), (.275, 4, .056, .052), (.185, 4, .080, .070), (.065, 5, .125, .092), (-.095, 5, .180, .122), (-.29, 4, .185, .165))
    for y, count, r, size in rows:
        for k, a in enumerate(ring(count, y * 700)):
            lean = .10 * smooth(.1, .4, y)
            orb(m, out_of(a) * r + (lean - .02, y, 0), size * rng.uniform(.94, 1.06), "uva", 7 if size > .15 else 6 if size > .06 else 5 if size > .045 else 4, 5 if size > .1 else 4, tone=rng.uniform(-.16, -.02), mottle=.14, tip=-.30)
    stem(m, [(.075, .42, 0), (.09, .47, 0), (.14, .52, 0)], .020)
    frond(m, (.08, .44, 0), (-.9, .15, .35), .25, .11, -.45)


def semelone(m):
    # Mezzo melone, coi semi già germogliati che si sparano fuori.
    turn = rot(x=46)
    n = 12
    lats = np.radians([72, 90, 112, 136, 160, 180])
    rows = np.array([[(np.sin(a) * np.sin(o), np.cos(a), np.sin(a) * np.cos(o)) for o in np.arange(n) * 2 * np.pi / n] for a in lats]) * .40
    put(m, "skin", rows @ turn.T, "netted", mottle=.2)
    rim = rows[0]
    put(m, "flesh", np.array([rim, rim * (.93, 1, .93), rim * (.62, .98, .62), rim * (.50, .3, .50) - (0, .04, 0), rim * (.001, .3, .001) - (0, .06, 0)]) @ turn.T, "melon_flesh", settled=True, flip=True)
    rng = np.random.default_rng(21)
    seed = [(.075, 0), (.030, .030), (-.030, .032), (-.055, 0)]
    for k, (x, z, high, fan) in enumerate(((0, 0, .46, .1), (-.11, .05, .38, .75), (.12, .02, .40, .75), (.04, .14, .28, .85), (-.05, -.12, .36, .7), (.09, -.13, .30, .9), (-.16, -.06, .26, 1.0))):
        way = np.array([x, 0, z]) * fan * 6 + (0, 1, 0)
        way /= np.linalg.norm(way)
        at = np.array([x, .02, z]) + way * high
        turned(m, "seed", seed, 5, turn @ at, turn @ way, "seed", tone=.05)
        # Il germoglio: resta indietro come una scia, con le due foglioline.
        tail = [turn @ (at - way * .03), turn @ (at - way * .11 + (.015, 0, .01)), turn @ (at - way * .20)]
        tube(m, "sprout", tail, (.013, .011, .004), "sprout", 4)
        side = np.cross(way, (0, 0, 1.0))
        side /= np.linalg.norm(side)
        for s in (-1, 1):
            petal(m, turn @ (at + way * .055), turn @ (way + side * s * .9), turn @ way, .085, .026, "sprout", flare=.1, tone=.2)


def netted(t):
    """La buccia del melone retato, a spicchi."""
    out = peel("melone")(t)
    p = t["p"]
    web = np.minimum(np.abs(noise(p * 12, 951) - .5), np.abs(noise(p * 12, 952) - .5)) < .028
    out = np.where(web[:, None], shade(t, CREAM, .62 + t["lit"] * .35), out)
    rib = np.abs(np.mod(t["u"] * 9, 1) - .5) < .045
    return np.where(rib[:, None], shade(t, natural("cacao_verde"), .24 + t["lit"] * .4), out)


def melon_flesh(t):
    v = t["v"]
    out = shade(t, natural("polpa_melone"), .66 + (noise(t["p"] * 22, 953) - .5) * .34 + t["lit"] * .16 - .30 * smooth(.45, .8, v))
    return np.where((v < .10)[:, None], shade(t, natural("germoglio"), .60), out)


def seed(t):
    return shade(t, hexes("4a3418 94713a d2b478 f2e2b4"), .36 + t["lit"] * .6)


def sprout(t):
    return shade(t, natural("germoglio"), .46 + t["lit"] * .5 + t["part"].get("tone", 0))


def succhiamora(m):
    # Una mora: i granelli sono tondi come sempre, ma sei si sono allungati e finiscono a ventosa.
    p = [(.20, .12), (.10, .20), (-.02, .235), (-.15, .185), (-.27, .09)]
    rng = np.random.default_rng(33)
    suckers = {(0, 1): 1.0, (1, 0): 1.25, (1, 3): 1.0, (2, 1): .95, (2, 4): 1.2, (3, 0): 1.05}
    orb(m, (0, -.04, 0), (.205, .28, .205), "mora", 6, 6, tone=-.25)
    for row, (y, count) in enumerate(((.13, 5), (.0, 6), (-.135, 6), (-.26, 4))):
        for k, a in enumerate(ring(count, row * 31 + 8)):
            o = out_of(a)
            r = girth(p, y)
            at = o * r * .92 + (0, y, 0)
            if (row, k) not in suckers:
                orb(m, at, .096 - .010 * (row == 3), "mora", 5, 4, tone=rng.uniform(-.04, .12), tip=-.3)
                continue
            long = suckers[row, k]
            way = o + (0, (y + .02) * 1.6, 0)
            way /= np.linalg.norm(way)
            cup = [(-.02, .070), (.13 * long, .052), (.21 * long, .112), (.195 * long, .080), (.15 * long, 0)]
            rows = lathe(cup, 7) @ aim(way).T + at
            put(m, "stalk", rows[:3], "mora", settled=True, flip=True, tone=.10, tip=.20)
            put(m, "cup", rows[2:], "sucker", settled=True, flip=True)
    for a in ring(5, 20):
        petal(m, out_of(a) * .02 + (0, .235, 0), out_of(a) + (0, .16, 0), (0, 1, 0), .25, .066, "leaf", flare=-.40)
    stem(m, [(0, .22, 0), (.01, .33, 0), (.05, .40, 0)], .030, "leaf")


def sucker(t):
    """La ventosa: il bordo carnoso, dentro più scura, a raggi."""
    v = t["v"]
    ray = np.mod(t["u"] * 6, 1) < .22
    return shade(t, hexes("1a0a14 4a1c34 8c4a5c c98c88 ecc8b4"), .98 - .95 * smooth(.22, .92, v) + (noise(t["p"] * 30, 961) - .5) * .2 - ray * .14 * (v > .3))


def dominespola(m):
    # Tre nespole piatte in fila che cadono una sull'altra, coi puntini del domino.
    p = round_([(.30, 0), (.27, .13), (.10, .235), (-.10, .235), (-.27, .13), (-.31, 0)], 8)
    for k, (x, lean, up, low) in enumerate(((-.29, -4, 5, 6), (-.02, -25, 3, 4), (.24, -47, 2, 1))):
        # Piatta: schiacciata lungo X, che è il lato da cui cade; poi si inclina sul suo piede.
        flat = lathe(p, 12, lambda q, c: np.array([np.sign(q[0]) * min(abs(q[0]) * .62, .080), q[1], q[2]]))
        turn = rot(z=lean)
        foot = np.array([x, -.30, 0])
        put(m, "domino", (flat + (0, .30, 0)) @ turn.T + foot, "domino", hard=False, mottle=.18, foot=foot, turn=turn, up=up, low=low, tone=.03)
        top = foot + turn @ np.array([0, .60, 0])
        stem(m, [top, top + turn @ np.array([0, .04, 0]), top + turn @ np.array([.01, .08, 0])], .026)
        frond(m, top + turn @ np.array([0, .03, 0]), turn @ np.array([.2, .45, -.9]), .20, .065, -.35)


PIPS = {1: [(0, 0)], 2: [(-1, 1), (1, -1)], 3: [(-1, 1), (0, 0), (1, -1)], 4: [(-1, 1), (1, 1), (-1, -1), (1, -1)], 5: [(-1, 1), (1, 1), (0, 0), (-1, -1), (1, -1)], 6: [(-1, 1), (1, 1), (-1, 0), (1, 0), (-1, -1), (1, -1)]}


def domino(t):
    """La buccia della nespola con i puntini, sulle due facce larghe: sopra e sotto la riga."""
    q = t["part"]
    out = peel("nespola")(t)
    d = (t["p"] - q["foot"]) @ q["turn"] - (0, .30, 0)
    face = np.abs(d[:, 0]) > .050
    ink = np.zeros(len(d), bool)
    for pips, middle in ((PIPS[q["up"]], .125), (PIPS[q["low"]], -.125)):
        for a, b in pips:
            ink |= np.hypot(d[:, 2] - a * .080, d[:, 1] - middle - b * .070) < .024
    ink |= (np.abs(d[:, 1]) < .008) & (np.abs(d[:, 2]) < .17)
    return np.where((ink & face)[:, None], natural("nespola")[0], out)


def tamarapido(m):
    # Un baccello di tamarindo lanciato di corsa: curvo in avanti, coi filamenti che restano indietro.
    way = curve([(.26, .34, 0), (.11, .30, 0), (-.03, .18, 0), (-.09, .0, 0), (-.05, -.19, 0), (.08, -.35, 0)], 17)
    fat = np.array([.036, .076, .112, .078, .112, .130, .088, .128, .138, .092, .134, .128, .086, .110, .096, .060, .014])
    put(m, "pod", capped(pipe(way, fat, 9)), "podshell", mottle=.30, tone=-.06)
    knot = way[0]
    stem(m, [way[1], knot + (.04, .02, 0), knot + (.09, .07, 0)], .038)
    # Le foglioline del tamarindo, a coppie sul rametto.
    twig = curve([knot + (.05, .03, 0), knot + (-.05, .14, .03), knot + (-.20, .17, .05)], 4)
    tube(m, "twig", twig, .012, "leaf", 4)
    for k, q in enumerate((.45, .75, 1.0)):
        at = twig[0] + (twig[-1] - twig[0]) * q + (0, .030 * (1 - q), 0)
        for s in (-1, 1):
            petal(m, at, (-.45, .20, s * .9), (0, 1, 0), .115, .034, "leaf", flare=-.25)
    # La scia: cinque filamenti lunghi e paralleli, tirati indietro dal vento.
    for k, (j, long, z, up) in enumerate(((4, .30, .04, .75), (6, .42, -.04, .35), (8, .50, .05, .1), (10, .46, -.04, -.1), (12, .50, .03, -.2), (14, .40, -.02, -.3))):
        at = way[j] + (-fat[j] * .72, fat[j] * up, z)
        bow = .018 * (-1) ** k
        tube(m, "thread", [at, at + (-long * .4, bow, 0), at + (-long * .75, -bow + .008, 0), at + (-long, .018, 0)], (.015, .012, .008, .002), "fibre", 3)


def podshell(t):
    """Il guscio: bruno e polveroso, con le strozzature fra un seme e l'altro più scure."""
    out = peel("tamarindo")(t)
    cut_ = np.minimum.reduce([np.abs(t["v"] - k) for k in (.17, .365, .56, .755)])
    return np.where((cut_ < .012)[:, None], natural("tamarindo")[1], out)


def fibre(t):
    return shade(t, STRING, .40 + t["lit"] * .55 + .2 * t["v"])


FAMILY = types.SimpleNamespace(PAINTERS=painters(bolt=bolt, crash=crash, gauze=gauze, netted=netted, melon_flesh=melon_flesh, seed=seed, sprout=both_sides(sprout), sucker=sucker, domino=domino, fibre=fibre, podshell=podshell))
FRUITS = {"melagranata": (melagranata, -14, 8, ()), "lamponembo": (lamponembo, 0, 4, BOLT), "coccolpo": (coccolpo, 8, 8, ()), "uvalanga": (uvalanga, 0, 6, ()),
          "semelone": (semelone, 0, 6, ()), "succhiamora": (succhiamora, 0, 6, ()), "dominespola": (dominespola, 38, 10, ()), "tamarapido": (tamarapido, 0, 4, ())}
