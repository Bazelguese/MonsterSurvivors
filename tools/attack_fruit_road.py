"""I frutti che dicono che strada fanno i colpi (pagina 3 del pannello)."""
import types

from attack_fruit_core import *


def trottoliva(m):
    # Un'oliva con la punta di ferro di una trottola, e lo spago avvolto in vita.
    p = round_([(.31, 0), (.29, .10), (.19, .215), (.02, .262), (-.14, .225), (-.26, .12), (-.29, 0)], 11)
    lean = rot(z=-14)
    put(m, "body", lathe(p, 12) @ lean.T, "oliva", mottle=.20, dip=.12, dots=11)
    put(m, "tip", lathe([(-.215, .150), (-.255, .150), (-.30, .085), (-.40, .030), (-.47, 0)], 8) @ lean.T, "metal", hard=True)
    for k, y in enumerate((.105, .055, .005, -.045)):
        ring_of(m, "turn", lean @ (0, y, 0), girth(p, y) + .012, .028, "twine", lean @ rot(z=4 * (-1) ** k), 11, 3)
    # Il capo libero: scende di lato e finisce con un nodo.
    end = curve([(.24, .10, .06), (.37, .07, .10), (.41, -.07, .10), (.35, -.20, .08), (.40, -.31, .06)], 9)
    tube(m, "loose", end, .017, "twine", 4)
    orb(m, end[-1], .036, "twine", 5, 4)
    stem(m, [lean @ (0, .28, 0), lean @ (0, .35, 0), lean @ (.01, .42, 0)], .034)
    leaf(m, lean @ (0, .36, 0), (-.9, .30, .3), .30, .075, -.35)


def boomerancia(m):
    # Un'arancia piegata ad angolo: un boomerang, coi due capi tagliati che mostrano gli spicchi.
    way = curve([(-.42, -.23, 0), (-.24, -.02, 0), (-.06, .175, 0), (.06, .175, 0), (.24, -.02, 0), (.42, -.23, 0)], 11)
    fat = np.array([.105, .128, .140, .146, .152, .156, .152, .146, .140, .128, .105])
    rows = pipe(way, fat, 10)
    put(m, "body", rows, "arancia", mottle=.2, dots=26)
    for end, inner in ((0, 1), (-1, -2)):
        out = way[end] - way[inner]
        out /= np.linalg.norm(out)
        rim = rows[end]
        put(m, "slice", np.array([rim, rim * .5 + way[end] * .5 + out * .010, np.repeat([way[end] + out * .014], len(rim), 0)]), "wedges", settled=True, flip=end != 0, centre=way[end], face=out, radius=fat[end])
    stem(m, [(0, .30, 0), (0, .35, 0), (.01, .39, 0)], .036)
    frond(m, (0, .35, 0), (-.85, .35, .3), .24, .078, -.4)


def wedges(t, name="arancia", count=9):
    """Un agrume tagliato: la buccia, il bianco, gli spicchi."""
    q = t["part"]
    d = t["p"] - q["centre"]
    z = q["face"]
    x = np.cross((0, 0, 1.0), z)
    x /= np.linalg.norm(x)
    a, b = d @ x, d @ np.cross(z, x)
    r, turn = np.hypot(a, b) / q["radius"], np.arctan2(b, a)
    side = np.abs(np.mod(turn * count / (2 * np.pi), 1) - .5) * r
    pulp = shade(t, natural(name), .74 + (noise(t["p"] * 40, 901) - .5) * .5)
    out = np.where(((side > .5 * r - .045) | (r > .80) | (r < .12))[:, None], shade(t, CREAM, .86), pulp)
    return np.where((r > .92)[:, None], shade(t, natural(name), .55), out)


def orbitangerino(m):
    # Un mandarino, e i suoi spicchi che gli girano attorno come un anello.
    p = round_([(.20, 0), (.215, .10), (.11, .240), (-.06, .262), (-.19, .15), (-.21, 0)], 9)
    put(m, "body", lathe(p, 12), "mandarino", mottle=.2, dots=30, dip=.06)
    stem(m, [(0, .195, 0), (0, .23, 0), (.01, .265, 0)], .034, "leaf")
    turn = rot(z=17) @ rot(x=14)
    for k, a in enumerate(ring(8, 12)):
        # Uno spicchio: una mezzaluna coricata sull'anello, col dorso in fuori.
        o, along = out_of(a), np.array([np.cos(a), 0, -np.sin(a)])
        rows = []
        for t, w in ((-1, .02), (-.62, .62), (0, 1), (.62, .62), (1, .02)):
            mid = o * (.440 - .060 * t * t) + along * .150 * t
            rows.append([mid + o * .062 * w, mid + (0, .072 * w, 0), mid - o * .082 * w, mid - (0, .072 * w, 0)])
        put(m, "wedge", np.array(rows) @ turn.T, "segment", tone=.04)


def segment(t):
    """Uno spicchio pelato: arancione, coi fili bianchi."""
    out = shade(t, natural("mandarino"), .48 + t["lit"] * .55 + (noise(t["p"] * 30, 903) - .5) * .25)
    return np.where(((np.abs(noise(t["p"] * 13, 904) - .5) < .035))[:, None], shade(t, CREAM, .72), out)


def pesca_grossa(m):
    # Una pesca col picciolo ad amo, e la lenza girata attorno.
    p = round_([(.17, 0), (.24, .09), (.20, .235), (.02, .325), (-.17, .29), (-.33, .14), (-.39, 0)], 10)
    cleft = np.radians(-28)

    def split(q, k):
        s = 1 - .20 * np.exp(-((np.arctan2(q[0], q[2]) - cleft) / .17) ** 2) * smooth(-.40, -.20, q[1])
        return q * (s, 1, s)
    put(m, "body", lathe(p, 16, split), "peach", mottle=.3, dip=.08)
    # L'amo: sale, gira e torna su con la punta e il suo dente.
    hook = curve([(0, .15, 0), (0, .33, 0), (.02, .47, 0), (.12, .555, 0), (.235, .49, 0), (.245, .385, 0), (.21, .31, 0)], 10)
    put(m, "hook", capped(pipe(hook, np.array([.028] * 8 + [.022, .003]), 5)), "metal")
    spike(m, hook[-2] - (.004, .012, 0), (-.80, .62, 0), .105, .026, "metal", 4)
    for k, y in enumerate((.075, .030, -.015)):
        ring_of(m, "line", (0, y, 0), girth(p, y) * .985 + .008, .013, "line", rot(z=5 * (-1) ** k, x=3 * k), 13, 3)
    ring_of(m, "tie", (0, .225, 0), .030, .015, "line", n=7, sides=3)
    tube(m, "loose", curve([(.0, .225, .035), (-.10, .245, .14), (-.20, .16, .235), (-.255, .05, .215)], 6), .010, "line", 3)
    tube(m, "loose", curve([(.24, -.02, .235), (.32, -.13, .20), (.36, -.26, .16), (.33, -.37, .15), (.37, -.45, .16)], 7), .010, "line", 3)
    frond(m, (0, .25, 0), (-.9, .42, -.25), .30, .095, -.38)


def fishing(t):
    """La lenza: chiara, ritorta fine."""
    return shade(t, STRING, .62 + t["lit"] * .5 - (np.mod(t["v"] * t["h"] * 40 + t["u"], 1) < .3) * .22)


def carambolata(m):
    # Una carambola tonda come una palla da biliardo, col bollo e il numero.
    n = 20

    def star(q, k):
        s = 1 - .20 * np.abs(np.sin(np.arctan2(q[0], q[2]) * 2.5)) ** 3 * smooth(1.0, .80, abs(q[1]) / .37)
        return q * (s, 1, s)
    rows = lathe([(np.cos(x) * .37, np.sin(x) * .40) for x in np.linspace(0, np.pi, 10)], n, star)
    turn = rot(z=-10)
    put(m, "body", rows @ turn.T, "cue", centre=np.zeros(3), face=(0, .10, 1), sign="5", density=1.15)
    stem(m, [turn @ (0, .35, 0), turn @ (0, .40, 0), turn @ (.01, .45, 0)], .030)
    frond(m, turn @ np.array([0, .39, 0]), (.8, .3, .25), .22, .070, -.4)


def star_skin(t):
    """La buccia della carambola: gialla, più verde in fondo ai solchi e sul filo delle cinque coste."""
    p = t["p"]
    out = peel("carambola")(t)
    deep = np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 2.5))
    out = np.where((deep > .93)[:, None], shade(t, natural("cacao_verde"), .28 + t["lit"] * .5), out)
    return np.where(((deep < .085) & (noise(p * 9, 905) > .30))[:, None], shade(t, natural("cacao_verde"), .40 + t["lit"] * .5), out)


def ananascosto(m):
    # Nascosto nelle sue foglie, che gli si chiudono davanti: dallo spiraglio si vede l'oro.
    p = round_([(.27, 0), (.24, .12), (.08, .205), (-.12, .215), (-.30, .15), (-.38, 0)], 8)
    put(m, "body", lathe(p, 11), "ananas", net=9, mottle=.10, tone=-.04)
    for k in range(6):
        y, a = .17 - .09 * k, np.radians((-1) ** k * 13)
        spike(m, out_of(a) * girth(p, y) * .98 + (0, y, 0), out_of(a) + (0, .7, 0), .050, .020, "husk", 3)
    ys = np.array([-.42, -.27, -.05, .17, .33, .45])

    def wrap(angle, top, wide, off, twist=0.0):
        """Una foglia che sale stesa sul frutto e in cima si piega in dentro."""
        rows = []
        for k, y in enumerate(ys):
            t = k / (len(ys) - 1)
            y = -.42 + (y + .42) * top
            o = out_of(np.radians(angle + twist * t))
            side = np.array([o[2], 0, -o[0]])
            r = np.interp(y, [-.42, -.27, -.05, .17, .33, .45], [.05, .175, .238, .215, .130, .055]) + off
            w = wide * (.42, .85, 1.0, .82, .46, .02)[k]
            at = np.array([0, y, 0])
            rows.append([at + o * (r - w * .38) - side * w, at + o * (r + .016), at + o * (r - w * .38) + side * w, at + o * (r - .018)])
        put(m, "wrap", np.array(rows), "leaf", both=True)
    # Il ciuffo spunta comunque: è quello che lo tradisce.
    for row, (count, lean, long) in enumerate(((5, .75, .22), (4, .22, .29))):
        for a in ring(count, row * 40):
            petal(m, out_of(a) * .03 + (0, .27 + row * .02, 0), out_of(a) * lean + (0, 1, 0), out_of(a), long, .046, "tuft", flare=.30, keel=.35, shape=((0, .9), (1, .03)))
    for angle, twist in ((70, -30), (-70, 30), (126, 0), (180, 0), (234, 0)):
        wrap(angle, .84, .130, .034, twist)
    for angle, twist in ((46, -6), (-46, 6), (92, 0), (152, 0), (208, 0), (268, 0)):
        wrap(angle, .54, .120, .066, twist)
    orb(m, (0, -.375, 0), (.165, .085, .165), "leaf", 8, 4)


def avvocado(m):
    # Mezzo avocado col colletto bianco e le facciole da avvocato.
    side = curve([(0, .42), (.075, .395), (.125, .27), (.155, .12), (.245, -.06), (.270, -.21), (.19, -.36), (0, -.43)], 11)
    outline = np.concatenate([side, side[-2:0:-1] * (-1, 1)])
    n = len(outline)
    flat = np.concatenate([outline, np.zeros((n, 1))], 1)
    mid = np.array([0, -.13, 0])
    shell = [flat + (0, 0, .03)]
    for a in (25, 52, 76):
        c, s = np.cos(np.radians(a)), np.sin(np.radians(a))
        deep = np.interp(flat[:, 1], [-.43, -.2, .1, .42], [.20, .27, .19, .10])
        shell.append((flat - mid) * (c, c * .6 + .4 * c * c, 0) + mid - np.stack([0 * deep, 0 * deep, deep * s], 1))
    shell.append(np.repeat([mid - (0, 0, .265)], n, 0))
    put(m, "skin", np.array(shell), "avocado", mottle=.5, dots=22, tone=-.06)
    face = flat - mid
    put(m, "face", np.array([face * k + mid + (0, 0, .03) for k in (1, .8, .55, .001)]), "avocado_half", settled=True)
    orb(m, (0, -.215, .035), (.115, .125, .105), "husk", 10, 7, tone=.1)
    # Il colletto: una fascia attorno al collo, con le due punte rivoltate davanti.
    a = np.linspace(0, 2 * np.pi, 12, endpoint=False)
    band = np.array([[(np.sin(x) * w, y, np.cos(x) * d - .025) for x in a] for y, w, d in ((.200, .07, .05), (.215, .140, .098), (.205, .165, .122), (.115, .186, .136), (.115, .10, .07))]) - (0, 0, .022)
    put(m, "collar", capped(band), "linen", settled=True)
    for s in (-1, 1):
        petal(m, (s * .040, .205, .078), (s * .50, -1, .16), (0, .2, 1), .150, .080, "linen", flare=.0, keel=.10, shape=((0, .80), (.55, 1), (1, .12)), thick=.014)
        # Le facciole: due strisce che scendono dal nodo, più larghe in fondo.
        petal(m, (s * .036, .130, .098), (s * .20, -1, .10), (0, .1, 1), .300, .052, "linen", flare=.0, keel=.12, shape=((0, .55), (.6, .85), (1, 1.05)), thick=.016)
    orb(m, (0, .140, .104), (.044, .036, .028), "linen", 7, 5)
    stem(m, [(0, .40, -.02), (0, .45, -.02), (.02, .50, -.02)], .034)


def linen(t):
    """Tela bianca stirata, con le pieghe."""
    v = .56 + t["lit"] * .46 + (noise(t["p"] * 30, 906) - .5) * .16
    return shade(t, hexes("3b3a3c 77767a a9a8a8 d6d3cc f4f1e6"), v)


def trapera(m):
    # Una pera che finisce a punta di trapano.
    p = round_([(.42, 0), (.41, .065), (.32, .120), (.18, .175), (.02, .275), (-.12, .270), (-.17, .225)], 10)
    p[-1, 1] = .225
    lean = lambda q, k: q + np.array([.05 * smooth(.15, .45, q[1]), 0, 0])
    put(m, "body", lathe(p, 13, lean), "pera", mottle=.26, dots=14, tone=.02)
    put(m, "chuck", lathe([(-.13, .235), (-.15, .252), (-.215, .235), (-.228, .19), (-.228, .12)], 13), "metal", settled=True)
    # Il trapano: un cono col solco che gira.
    rows, n = [], 12
    for t in np.linspace(0, 1, 11):
        r = .212 * (1 - t) ** .85 + .002
        rows.append([out_of(k * 2 * np.pi / n) * r * (1 + .24 * smooth(-.02, .16, t) * np.sin(2 * k * 2 * np.pi / n + t * 9.5)) + (0, -.215 - .46 * t, 0) for k in range(n)])
    put(m, "drill", np.array(rows), "bit", hard=False)
    stem(m, [(.05, .40, 0), (.055, .46, 0), (.09, .52, 0)], .030)
    frond(m, (.055, .45, 0), (-.9, .30, .3), .27, .10, -.40)


def bit(t):
    """L'acciaio della punta: lucido sul filo, scuro nel solco."""
    a = np.arctan2(t["p"][:, 0], t["p"][:, 2])
    turn = np.sin(2 * a + (-.215 - t["p"][:, 1]) / .46 * 9.5)
    return shade(t, STEEL_DARK, .30 + t["lit"] * .50 + turn * .34 + (noise(t["p"] * 30, 907) - .5) * .22)


FAMILY = types.SimpleNamespace(PAINTERS=painters(wedges=wedges, segment=segment, peach=two("pesca", "pesca_rossa", 911, 2.2, .35), line=fishing, cue=marked(star_skin, wide=.50), linen=linen, bit=bit, tuft=both_sides(lambda t: leafy(t, hexes("10160b 27361a 47602c 6f8c42 9bb465"))),
                                                 avocado_half=lambda t: halved(t, natural("kiwi"))))
FRUITS = {"boomerancia": (boomerancia, 0, 4, ()), "orbitangerino": (orbitangerino, 0, 34, ()), "pesca_grossa": (pesca_grossa, 0, 6, ()), "trottoliva": (trottoliva, 0, 6, ()),
          "carambolata": (carambolata, 0, 8, ()), "ananascosto": (ananascosto, 0, 8, ()), "avvocado": (avvocado, 14, 4, ()), "trapera": (trapera, 0, 6, ())}
