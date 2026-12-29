"""I frutti che dicono quanti sono e come sono fatti i colpi (pagine 1 e 2 del pannello)."""
import types

from attack_fruit_core import *
from fruit_model import GOLDEN


def doppianana(m):
    # Due banane gemelle: stesso picciolo, una è lo specchio dell'altra.
    way = curve([(.030, .36, 0), (.085, .23, 0), (.235, .06, 0), (.330, -.15, 0), (.325, -.33, 0), (.245, -.47, 0)], 10)
    for side in (1, -1):
        put(m, "peel", pipe(way * (side, 1, 1), np.array([.030, .040, .074, .096, .104, .102, .092, .072, .044, .024]), 6, 30), "banana", hard=True, mottle=.16, tone=.02)
        end = way[-1] * (side, 1, 1)
        spike(m, end, end - way[-2] * (side, 1, 1), .045, .026, "husk", 5)
    put(m, "crown", capped(lathe([(.50, .052), (.44, .050), (.37, .066), (.30, .072)], 6)), "husk", hard=True)


def pompelmotore(m):
    # Mezzo pompelmo: gli spicchi sono le pale di una turbina, e dalla buccia escono i tubi di scarico.
    back = rot(x=90)       # la forma al tornio guarda in alto: la si gira verso +Z
    shell = lathe([(.10, .40), (.0, .405), (-.13, .36), (-.25, .24), (-.31, .10), (-.32, 0)], 14)
    put(m, "shell", shell @ back.T, "pompelmo", mottle=.22, dots=30)
    put(m, "rim", lathe([(.10, .325), (.10, .40)], 14) @ back.T, "pith", settled=True)
    put(m, "well", lathe([(-.06, .07), (-.06, .30), (.10, .325)], 14) @ back.T, "dark", settled=True)
    for k, a in enumerate(ring(9)):
        # Una pala: uno spicchio girato di taglio, più alto da una parte.
        r = np.array([np.cos(a), np.sin(a), 0])
        s = np.array([-np.sin(a), np.cos(a), 0])
        low, high = np.array([0, 0, -.025]), np.array([0, 0, .092])
        rows = []
        for t, w in ((.075, .022), (.17, .066), (.27, .100), (.318, .070)):
            rows.append([r * t - s * w + low, r * (t + .004) + (0, 0, .062), r * t + s * w + high])
        rows = np.array(rows)
        put(m, "blade", rows, "polpa_rosa", False, tone=.08, tip=.18, flip=False)
        put(m, "blade_back", rows - (0, 0, .016), "polpa_rosa", False, tone=-.12, flip=True)
    put(m, "hub", lathe([(.185, 0), (.165, .055), (.09, .088), (-.03, .088)], 8) @ back.T, "metal")
    for side in (1, -1):
        way = curve([(side * .20, .16, -.14), (side * .30, .27, -.24), (side * .35, .42, -.27)], 5)
        put(m, "pipe", pipe(way, (.050, .050, .052, .058, .070), 7), "metal")
        end = way[-1]
        up = (way[-1] - way[-2]) / np.linalg.norm(way[-1] - way[-2])
        put(m, "mouth", pipe([end - up * .062, end - up * .06, end], (.001, .045, .069), 7), "dark", settled=True)


def ananas(m, p, n=12, spikes=20, paint="ananas", low=-.80):
    """Il corpo di un ananas: la buccia a losanghe con le sue punte."""
    put(m, "body", lathe(p, n), paint, net=9, mottle=.2)
    top, bottom = p[0][0], p[-1][0]
    for k in range(spikes):
        y = .72 - (.72 - low) * (k + .5) / spikes
        a = GOLDEN * k
        flat, y = out_of(a), (top + bottom) / 2 + y * (top - bottom) / 2
        spike(m, flat * girth(p, y) * .98 + (0, y, 0), flat + (0, .7, 0), .055, .020, "husk", 3)


def ventananas(m):
    # Il ciuffo è un ventaglio aperto: piatto, a raggiera.
    p = round_([(.05, 0), (.02, .13), (-.09, .205), (-.25, .215), (-.40, .15), (-.46, 0)], 9)
    ananas(m, p, 11, 18)
    for k, a in enumerate(np.linspace(-84, 84, 11)):
        x = np.radians(a)
        way = np.array([np.sin(x), np.cos(x), 0])
        petal(m, way * .05 + (0, -.01, .012 * (-1) ** k), way, (0, 0, (-1) ** k), .46 if k % 2 == 0 else .43, .062, "leaf", flare=.03, keel=.40, shape=((0, .30), (.72, 1), (1, .10)), thick=.012)
    ring_of(m, "tie", (0, .012, 0), .075, .026, "twine", n=8, sides=4)


def kumquattro(m):
    # Quattro kumquat su un rametto a croce: uno per lato.
    p = round_([(.17, 0), (.145, .085), (.0, .128), (-.145, .085), (-.17, 0)], 8)
    for k in range(4):
        a = k * np.pi / 2 + .12
        way = np.array([np.sin(a), np.cos(a), 0])
        turned(m, "kumquat", p, 10, way * .335, -way, "kumquat", mottle=.18, dots=30, tone=.02)
        tube(m, "twig", [way * -.01, way * .10, way * .185], (.026, .020, .026), "husk", 5)
        b = a + np.pi / 4
        frond(m, np.array([np.sin(b), np.cos(b), .1]) * .03, (np.sin(b), np.cos(b), .22), .27, .070, -.12)
    orb(m, (0, 0, .01), .045, "husk", 6, 4)


def ciliegemelle(m):
    # Due ciliegie uguali tenute da un filo teso.
    p = round_([(.12, 0), (.175, .06), (.14, .155), (-.02, .215), (-.15, .14), (-.20, 0)], 9)
    tops = []
    for side in (-1, 1):
        turn = rot(z=16 * side)
        at = np.array([.285 * side, -.12, 0])
        put(m, "cherry", lathe(p, 12) @ turn.T + at, "ciliegia", mottle=.16, dip=.10, tone=.05)
        tip = at + turn @ np.array([0, .40, 0])
        tube(m, "stem", [at + turn @ np.array([0, .11, 0]), at + turn @ np.array([.012 * side, .27, 0]), tip], (.020, .015, .026), "husk", 5)
        ring_of(m, "knot", at + turn @ np.array([.006 * side, .335, 0]), .026, .017, "twine", turn, 7, 3)
        tops.append(at + turn @ np.array([.006 * side, .335, 0]))
        frond(m, tip - (0, .02, 0), (.55 * side, .55, .35), .24, .075, -.35)
    tube(m, "thread", tops, .013, "twine", 4)


def mango_shape():
    p = round_([(.32, 0), (.30, .10), (.16, .235), (-.04, .275), (-.22, .20), (-.33, .07), (-.35, 0)], 10)
    return lathe(p, 12, lambda q, k: q * (1, 1, .82) + (.10 * np.sin(q[1] * 4.2) - .02, 0, 0))


def fantasmango(m):
    # Un mango, e dietro la sua copia pallida che ne esce.
    turn = rot(z=-18)
    put(m, "mango", mango_shape() @ turn.T + (-.10, -.09, .10), "mango", mottle=.2, tone=.03)
    stem(m, [np.array(q) @ turn.T + (-.10, -.09, .10) for q in ((.08, .30, 0), (.085, .36, 0), (.11, .42, 0))], .028)
    ghost = mango_shape() * .98
    # La coda del fantasma si assottiglia e resta dentro il frutto.
    k = smooth(.0, -.34, ghost[..., 1])[..., None]
    ghost = ghost * (1 - k * (.62, 0, .62)) + k * np.array([-.13, -.05, .02])
    turn = rot(z=-24)
    put(m, "ghost", ghost @ turn.T + (.11, .17, -.12), "ghost")
    stem(m, [np.array(q) @ turn.T + (.11, .17, -.12) for q in ((.08, .29, 0), (.085, .35, 0), (.11, .41, 0))], .028, "ghost")


def ghostly(t):
    """La copia: lo stesso mango, ma pallido, e sempre più velato dove esce dal frutto."""
    p = t["p"]
    fade = smooth(.22, -.16, p[:, 1])
    veil = noise(p * (9, 3, 9), 881)
    return shade(t, natural("fantasma"), .50 + t["lit"] * .48 - fade * .20 - np.where(veil < .15 + fade * .42, .22, 0))


def concedro(m):
    # Un cedro grosso e uno piccolo che si tengono coi viticci.
    def cedro(at, size, lean, seed):
        p = round_([(.37, 0), (.35, .055), (.25, .165), (.03, .265), (-.18, .215), (-.30, .10), (-.35, .045), (-.36, 0)], 11)
        turn = rot(z=lean)
        bump = lambda q, k: q * (1 + .10 * (noise(np.array([q]) * 9, seed)[0] - .5), 1, 1 + .10 * (noise(np.array([q]) * 9, seed)[0] - .5))
        put(m, "cedro", (lathe(p, 11, bump) * size) @ turn.T + at, "cedro", mottle=.34, dots=16)
        return at + turn @ np.array([0, .35 * size, 0])
    big, small = cedro(np.array([-.155, .03, 0]), 1.12, 14, 5), cedro(np.array([.31, -.18, .06]), .58, -20, 6)
    stem(m, [big, big + (-.01, .05, 0), big + (.01, .10, 0)], .032)
    frond(m, big + (0, .04, 0), (-.8, .35, .3), .26, .09, -.4)
    stem(m, [small, small + (.0, .04, 0), small + (.015, .08, 0)], .024)
    # I viticci: uno parte dal grosso e gira attorno al piccolo, l'altro fa il contrario.
    a = np.linspace(0, 2 * np.pi * 1.35, 13)
    around_ = np.stack([.31 + .150 * np.sin(a), -.20 + .10 * a / a[-1] + .02 * np.cos(a), .06 + .150 * np.cos(a)], 1)
    tube(m, "tendril", np.concatenate([[big + (.01, .06, .02), (.10, .33, .16), (.28, .02, .21)], around_[1:]]), np.linspace(.019, .010, 15), "vine", 4)
    a = np.linspace(-.6, 2.5, 7)
    hug = np.stack([-.155 + .312 * np.sin(a), -.03 + .05 * a, .312 * np.cos(a)], 1)
    tube(m, "tendril", np.concatenate([hug, [(.12, .14, -.16), (.27, .02, -.06), small + (0, .03, 0)]]), np.linspace(.010, .018, 10), "vine", 4)


def mirtilotto(m):
    # Tre mirtilli col bollo e il numero, come le palline del lotto.
    for at, r, sign, face, tip in (((-.20, -.16, .05), .215, "7", (-.18, .06, 1), (-.35, 1, -.45)), ((.215, -.17, .04), .205, "3", (.18, .06, 1), (.40, 1, -.40)), ((.0, .185, .0), .215, "1", (.02, .05, 1), (.05, 1, -.25))):
        at, tip = np.array(at), np.array(tip) / np.linalg.norm(tip)
        put(m, "berry", lathe([(np.cos(x) * r, np.sin(x) * r) for x in np.linspace(0, np.pi, 9)], 13) + at, "lotto", centre=at, face=face, sign=sign, density=1.35, mottle=.2)
        # La coroncina del mirtillo.
        turn = aim(tip)
        for a in ring(5):
            o = turn @ out_of(a)
            petal(m, at + tip * r * .93 + o * .035, o * .8 + tip, o, .078, .036, "mirtillo", flare=.3, tone=-.10, tip=.4, shape=((0, 1), (1, .1)), thick=.006)
    frond(m, (0, .03, -.02), (-1, .55, -.2), .34, .11, -.35)
    frond(m, (0, .03, -.02), (1, .55, -.2), .34, .11, -.35)


def cocomerone(m):
    # Così grosso che si schiaccia, e la cinghia non lo tiene.
    p = round_([(.27, 0), (.255, .20), (.13, .435), (.035, .455), (-.03, .435), (-.10, .475), (-.21, .40), (-.29, .22), (-.295, 0)], 14)
    put(m, "body", lathe(p, 18), "anguria", melon=11, dip=.12, mottle=.2)
    band = [(.055, .458), (.045, .474), (-.045, .474), (-.055, .450)]
    put(m, "belt", lathe(band, 18), "leather", settled=True)
    # La fibbia, tirata, e la punta della cinghia che avanza appena.
    for x, y, w, h in ((-.075, 0, .016, .075), (.075, 0, .016, .075), (0, .062, .090, .015), (0, -.062, .090, .015)):
        z = .487
        box = np.array([[(x - w, y - h, z), (x + w, y - h, z), (x + w, y + h, z), (x - w, y + h, z)], [(x - w, y - h, z + .026), (x + w, y - h, z + .026), (x + w, y + h, z + .026), (x - w, y + h, z + .026)]])
        put(m, "buckle", capped(box), "brass", hard=True)
    tube(m, "pin", [(-.072, 0, .505), (.0, .004, .512), (.080, 0, .508)], .011, "brass", 4)
    stem(m, [(0, .24, 0), (.02, .32, 0), (.09, .37, .02)], .034, "leaf")
    tube(m, "tendril", curve([(.02, .29, 0), (-.10, .36, .03), (-.17, .31, .06), (-.13, .28, .09), (-.10, .32, .07)], 7), np.linspace(.013, .007, 7), "vine", 3)


def dattilografo(m):
    # Datteri in fila su due rametti, ognuno col suo tasto di macchina da scrivere.
    p = [(.16, 0), (.12, .050), (.02, .083), (-.10, .066), (-.13, 0)]
    for y, z, letters, start in ((.10, -.07, "ASDF", -.345), (-.14, .06, "JKL", -.165)):
        wide = (len(letters) - 1) / 3
        way = np.array([(start - .06, y + .13, z - .06), (start + .20 * wide, y + .175, z - .07), (start + .44 * wide, y + .17, z - .07), (start + .66 * wide, y + .12, z - .06)])
        tube(m, "twig", curve(way, 6), .018, "husk", 4)
        for k, letter in enumerate(letters):
            at = np.array([start + k * .205, y, z])
            down = np.array([0, -.62, .78])
            turned(m, "date", p, 6, at, -down, "dattero", mottle=.34, tone=.02)
            tube(m, "stalk", [at - down * .13, at - down * .15 + (0, .06, -.02)], .012, "husk", 3)
            tip = at + down * .135
            turned(m, "rim", [(.050, .072), (.010, .080), (.0, 0)], 8, tip - (0, 0, .02), (0, .10, 1), "metal")
            turned(m, "cap", [(.050, 0), (.050, .072)], 8, tip - (0, 0, .02), (0, .10, 1), "key", settled=True, centre=tip - (0, 0, .13), face=(0, .10, 1), sign=letter, density=1.7)


def mangostanco(m):
    # Sgonfio: la buccia si è seduta, gli spicchi bianchi gli escono davanti e il cappello gli è calato sopra.
    p = round_([(.20, 0), (.20, .14), (.11, .285), (-.06, .375), (-.21, .385), (-.30, .27), (-.32, 0)], 8)
    n, opening = 14, 84
    lons = np.radians(np.linspace(opening / 2, 360 - opening / 2, n))
    rows = np.array([[(np.sin(o) * r * (1 + .05 * np.cos(o * 7)), y, np.cos(o) * r * (1 + .05 * np.cos(o * 7))) for o in lons] for y, r in p])
    put(m, "skin", rows, "mangostano", False, mottle=.3, tone=.03)
    inner = rows * (.80, .88, .80)
    put(m, "inside", inner, "rind", False, flip=True, settled=True)
    for col, flip in ((0, True), (-1, False)):
        put(m, "lip", np.stack([rows[:, col], inner[:, col]], 1), "rind", False, flip=flip, settled=True)
    for x, y, z, s, lean in ((-.150, -.120, .150, .165, 24), (.030, -.135, .215, .185, -6), (.190, -.150, .120, .135, -34)):
        ball = lathe([(np.cos(k) * s * 1.12, np.sin(k) * s * .80) for k in np.linspace(0, np.pi, 6)], 7) @ rot(z=lean, x=-12).T
        put(m, "pulp", ball + (x, y, z), "white", tone=.0)
    turn = rot(x=24)
    top = np.array([0, .215, .060])
    for a in ring(4, 45):
        o = turn @ out_of(a)
        petal(m, top + o * .01, o, turn @ np.array([0, 1, 0]), .31, .175, "leaf", flare=-.36, keel=.10, shape=((0, .45), (.4, 1), (.8, .85), (1, .28)), thick=.030)
    stem(m, [top, top + turn @ np.array([0, .09, 0]), top + turn @ np.array([.05, .15, .0])], .050, "husk", 6)


def fragolosa(m):
    # Gonfia, aperta davanti come un marsupio, piena di fragoline.
    p = round_([(.27, 0), (.275, .16), (.18, .335), (.0, .365), (-.18, .28), (-.34, .13), (-.42, 0)], 8)
    n, opening = 13, 96
    lons = np.radians(np.linspace(opening / 2, 360 - opening / 2, n))
    skin_ = np.array([[(r * np.sin(o), y, r * np.cos(o)) for o in lons] for y, r in p])
    put(m, "skin", skin_, "strawberry", False, mottle=.2)
    # Dentro: la polpa chiara, un guscio più piccolo rivolto a chi guarda.
    inner = skin_ * (.86, .92, .86)
    put(m, "inside", inner, "flesh_red", False, flip=True, settled=True)
    for col, flip in ((0, True), (-1, False)):
        put(m, "lip", np.stack([skin_[:, col], inner[:, col]], 1), "cream", False, flip=flip, settled=True)
    rng = np.random.default_rng(9)
    small = [(.062, 0), (.050, .054), (-.01, .060), (-.075, 0)]
    for x, y, z in ((-.13, .13, .15), (.02, .15, .20), (.15, .11, .13), (-.09, .0, .23), (.075, .01, .25), (-.01, -.12, .22), (.13, -.10, .14), (-.13, -.12, .12)):
        way = np.array([rng.uniform(-.5, .5), 1, rng.uniform(-.1, .5)])
        turned(m, "baby", small, 6, (x, y, z), way, "strawberry", tone=.10, small=1)
        up = way / np.linalg.norm(way)
        turned(m, "hat", [(.082, 0), (.056, .048)], 5, (x, y, z), way, "leaf", settled=True)
    for a in ring(7, 10):
        o = out_of(a)
        petal(m, o * .03 + (0, .285, 0), o + (0, .14, 0), (0, 1, 0), .29, .078, "leaf", flare=-.42, keel=.25, shape=((0, .5), (.45, 1), (1, .03)))
    stem(m, [(0, .27, 0), (.01, .37, 0), (.05, .44, 0)], .030, "leaf")


def strawberry(t):
    """La buccia della fragola: rossa, coi semi chiari in fila."""
    out = peel("fragola")(t)
    k = 24 if t["part"].get("small") else 11
    a, b = t["u"] * max(2, round(t["w"] * k)), t["v"] * t["h"] * k * .8
    a = a + .5 * (np.floor(b) % 2)
    x, y = (np.mod(a, 1) - .5) * .95, np.mod(b, 1) - .5
    d = np.hypot(x * 1.5, y)
    out = np.where((d < .30)[:, None], natural("fragola")[1], out)
    return np.where((np.hypot(x * 1.7, y + .04) < .20)[:, None], shade(t, CREAM, .52 + t["lit"] * .4), out)


def flesh_red(t):
    return shade(t, natural("fragola"), .60 + (noise(t["p"] * 20, 891) - .5) * .5 + t["lit"] * .2)


def vine(t):
    return shade(t, LEAF, .42 + t["lit"] * .6)


def key(t):
    """La faccia di un tasto: la lettera su un disco d'avorio (p sul piano: il bollo è tutto il disco)."""
    return marked(lambda s: shade(s, CREAM, .60 + s["lit"] * .3), wide=.42)(t)


FAMILY = types.SimpleNamespace(PAINTERS=painters(mango=two("mango", "mango_rosso", 873, 2.4, .7), ghost=ghostly, vine=vine, lotto=marked(peel("mirtillo")), key=key, strawberry=strawberry, flesh_red=flesh_red,
                                                 rind=lambda t: shade(t, natural("mangostano"), .96 + (noise(t["p"] * 22, 893) - .5) * .4), white=lambda t: shade(t, IVORY, .54 + t["lit"] * .5 - (np.abs(np.mod(t["u"] * 5, 1) - .5) < .07) * .14)))
# Nome del file di data/fruits/: ricetta, giro e inclinazione della foto, colori che brillano.
FRUITS = {"doppianana": (doppianana, 0, 6, ()), "ventananas": (ventananas, 0, 4, ()), "kumquattro": (kumquattro, 0, 4, ()), "ciliegemelle": (ciliegemelle, 0, 6, ()),
          "fantasmango": (fantasmango, 0, 6, ()), "concedro": (concedro, -6, 8, ()), "mirtilotto": (mirtilotto, 0, 4, ()), "cocomerone": (cocomerone, 12, 10, ()),
          "dattilografo": (dattilografo, 0, 4, ()), "mangostanco": (mangostanco, 10, 12, ()), "pompelmotore": (pompelmotore, 24, 12, ()), "fragolosa": (fragolosa, 6, 8, ())}
