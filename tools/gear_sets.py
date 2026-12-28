"""I set di sempre divisi in cinque pezzi: testa, spalle, busto, braccia, gambe.

Dove un set aveva solo buio (la cuffia nera dietro la maschera, il vetro dell'elmo, la camicia e i calzoni neri sotto il
cappotto) si vede il domatore: `BASE` dice quali parti nere si tolgono e quali del corpo base restano sotto.

Le forme e i disegni sono quelli del guardaroba (wardrobe_*.py), non si rifanno: un set si costruisce intero e qui
si dice a che posto va ogni sua parte. Indossati tutti e cinque i pezzi danno il set com'è sempre stato; da solo, un
pezzo porta con sé quello che gli serve per finire bene (`EXTRA`: l'orlo di una giacca, la fascia di una gonna)."""
import numpy as np

import tamer_model as tm
import tamer_wardrobe as tw
import wardrobe_beasts as wb
from gear_core import inner, on_head, ribbon
from model_core import axis_rot, smooth
from tamer_model import ring
from wardrobe_core import HEAD, Shoulders, dyed, on_coat, plate, puck, snake

SLOTS = ("head", "shoulders", "chest", "arms", "legs")
TITLES = dict(head="testa", shoulders="spalle", chest="busto", arms="braccia", legs="gambe")
# La vita: sopra è giacca, sotto è falda. La giacca scende fino ad HEM: quel pezzo è di tutti e due.
WAIST, HEM = .985, .825
# I pezzi che sono solo un guscio, aperto da qualche parte: hanno bisogno di un interno.
HOLLOW = ("bracer", "rubber", "wrap", "hand", "sleeve", "coat", "lapel", "suit", "corselet", "waist", "bootlead", "wide", "boot", "mantle", "feather", "tuft", "leaf", "moss", "socket", "lining", "rim", "quill")
LEGS = ("leg", "boot", "foot", "cap", "wide", "toecap", "belt", "coatback")
OVER = ("mantle", "corselet")                                      # quello che sta sulle spalle
LONG = ("coat", "lining", "rim", "suit")                                   # teli che vanno dal petto all'orlo


def places(area, name, p):
    """A quali posti può andare una parte (p = i suoi punti)."""
    if area != "dress":
        return {"arms" if area == "hands" else "head"}
    low, high = p[:, 1].min(), p[:, 1].max()
    if name.startswith(OVER):
        return {"shoulders"}
    if name.startswith(LEGS) or (name == "box" and high < 1.05) or name == "leaf":
        return {"legs"}
    if name.startswith(LONG):
        return {"chest", "legs"}
    if name in ("feather", "tuft"):
        return {"shoulders"} if high > 1.08 else {"chest", "legs"} if high > .86 else {"legs"}
    if name == "root":
        return {"legs"} if high < 1.10 else {"chest"}
    return {"chest"}


def place_of(name, y):
    """I posti di un triangolo di un telo lungo, dalla sua quota."""
    return {"chest"} if y > WAIST else {"chest", "legs"} if y > HEM else {"legs"}


def head_raven(m):
    """La maschera a becco è legata alla nuca: attorno si vedono i capelli e la pelle."""
    wb.head_raven(m)
    p = tm.grown(np.array([on_head(1.590 + .030 * smooth(70, 150, abs(d)), d, .018) for d in np.linspace(-150, 150, 15)] + [on_head(1.620, 180, .018)]))
    p = np.array(sorted(p, key=lambda q: np.arctan2(q[0], q[2])))
    p = np.concatenate([p, p[:1]])
    ribbon(m, p, (p - (0, 1.6, -.02)) * (1, 0, 1), .012, "strap", .006, lambda q: HEAD)


def head_diver(m):
    """Lo stesso elmo, ma cavo: dietro la grata dell'oblò c'è il viso. La luce accesa passa agli oblò di lato."""
    n, base = 16, np.array((0, 1.655, .004))

    def around(deg, r, more=0.0):
        """Un giro attorno allo sguardo: 0 = davanti, 180 = la nuca."""
        a, q = np.arange(n) * 2 * np.pi / n + np.pi, np.radians(deg)
        return base + np.stack([np.sin(a) * r * np.sin(q), np.cos(a) * r * np.sin(q), np.full(n, r * np.cos(q) * 1.02 + more)], 1)

    turns = (31, 46, 64, 86, 108, 130, 152, 172)
    m.sheet("helmet", np.array([around(d, .198) for d in turns] + [np.repeat(base[None] - (0, 0, .202), n, 0)]), lambda r, c: HEAD, True, paint="helmet", density=1.1)
    inner(m, "helmetin", np.array([around(d, .186) for d in (31, 60, 90, 125, 158)] + [np.repeat(base[None] - (0, 0, .188), n, 0)]), lambda r, c: HEAD, paint="hollow")
    m.sheet("windowrim", np.array([around(31, .184), around(28, .200, .010), around(28, .200, .040), around(37, .200, .048), around(39, .202, .004)]), lambda r, c: HEAD, True, density=1.5, paint="boltring")
    for x in (-.062, .062):
        snake(m, "bar", [base + (x, .072, .208), base + (x * 1.05, 0, .222), base + (x, -.072, .208)], [.007] * 3, 5, lambda k: HEAD, "brass", density=1.3)
    snake(m, "bar", [base + (-.088, .040, .206), base + (0, .046, .224), base + (.088, .040, .206)], [.007] * 3, 5, lambda k: HEAD, "brass", front=(0, 1, 0), density=1.3)
    m.sheet("helmetring", [ring((0, y, .002), rx, rx * 1.02, 14, 180) for y, rx in ((1.542, .136), (1.540, .166), (1.512, .170), (1.496, .160), (1.496, .120))], lambda r, c: HEAD, True, paint="boltring")
    for s in (1, -1):
        puck(m, "window", (.178 * s, 1.665, .010), (1 * s, .05, .02), .066, .040, HEAD, "window", 10, .72, sunk=.3, density=2.0)
    puck(m, "valve", (0, 1.828, -.030), (0, 1, -.15), .034, .040, HEAD, "brass", 8, .4)
    path = [(-.050, 1.700, -.165), (-.070, 1.735, -.225), (-.115, 1.715, -.275), (-.155, 1.620, -.285), (-.172, 1.500, -.268), (-.176, 1.380, -.250), (-.170, 1.285, -.262)]
    hang = lambda k: {b: v for b, v in {"head": 1 - max(k - 2, 0) / 5, "chest": max(k - 2, 0) / 5}.items() if v > 0}
    snake(m, "hose", path, [.024, .024, .023, .023, .023, .023, .026], 7, hang, "hose")


HEADS = dict(raven=head_raven, diver=head_diver)
# Per ogni set: i suoi pezzi neri che non servono più (nomi dei disegni) e, posto per posto, cosa del corpo base copre.
# L'avambraccio resta sempre: riempie la manica e il guanto, che se no sembrano vuoti.
HAND = ("palm", "finger", "wrap")
COAT = dict(head=(), shoulders=(), chest=("sleeve", "roll"), arms=HAND, legs=("belt", "buckle", "boot", "shoe"))
BASE = dict(
    raven=(("crowskin", "shirt", "pants"), COAT),
    diver=(("pants",), dict(COAT, chest=("sleeve", "roll", "shirt", "band"), legs=("belt", "buckle", "boot", "shoe", "leg", "hips"))),
    stag=(("nape", "shirt", "pants"), COAT))


def under_scarf(p, start=85):
    """Quanto un punto sta dietro a sinistra, dove cade la sciarpa (1 = in pieno)."""
    deg = np.degrees(np.arctan2(p[0], p[2])) % 360
    return float(smooth(start, start + 37, deg) * smooth(222, 190, deg) * smooth(.95, 1.10, p[1]))


# Una mantella e il braccio: quanto lo segue, da che distanza dal petto comincia a seguirlo e lo segue del tutto, da che
# grado (90 = di lato) la sciarpa la tiene ferma, quanto posto lascia attorno al braccio.
PULL, SIDE_A, SIDE_B, SCARF, ROOM = .9, .15, .24, 90, .080
ELBOW = .335                                                        # fin dove arrivano le penne che vanno col braccio


def flat_there(make):
    """Una mantella le cui penne, sotto la sciarpa, stanno basse e seguono la schiena, non il braccio che oscilla."""
    def go(m):
        plate_, weights, at = wb.plate, Shoulders.weights, Shoulders.at

        def around(self, y, degrees, out=0.0):
            """Sui fianchi la mantella avvolge anche il braccio: come era disegnata, al gomito la manica le stava fuori."""
            p, away = at(self, y, degrees, out)
            if self.pull < .4:
                return p, away
            side = 1 if p[0] > 0 else -1
            far = (tm.SHOULDER[1] - y) / -tm.ARM[1]
            miss = tm.SHOULDER[0] + tm.ARM[0] * np.clip(far, 0, .30) + ROOM + out - abs(p[0])
            p[0] += side * max(miss, 0) * float(smooth(1.36, 1.26, y)) * float(smooth(.55, .90, abs(np.sin(np.radians(degrees))))) * (1 - under_scarf(p, SCARF))
            return p, away

        def low(m, name, root, down, out, length, wide, w, paint, lift=0.0, **more):
            # Quello che va col braccio cade lungo il braccio.
            arm = sum(v for b, v in w(0).items() if b.startswith("arm"))
            down = np.asarray(down, float) / np.linalg.norm(down)
            along = tm.ARM * (1 if root[0] > 0 else -1, 1, 1)
            down = down * (1 - arm) + along * arm
            if arm > .4:                                            # si ferma sotto il gomito: i bracciali si devono vedere
                gone = (np.asarray(root, float) - tm.SHOULDER * (np.sign(root[0]), 1, 1)) @ along
                length = min(length, max(ELBOW - gone, .09))
            return plate_(m, name, root, down, out, length, wide, w, paint, lift=lift * (1 - .75 * under_scarf(np.asarray(root, float))), **more)

        def held(self, p):
            if self.pull < .4:                                       # l'ottone è rigido: sta sul petto
                return weights(self, p)
            # Le spalle stanno sempre sopra il busto (Davide, 2026-12-28): il lato di una mantella va col braccio, se
            # no correndo la manica la buca.
            pull = PULL * float(smooth(SIDE_A, SIDE_B, abs(p[0]))) * float(smooth(1.42, 1.34, p[1])) * (1 - .75 * under_scarf(p, SCARF))
            return {"chest": 1 - pull, "arm" + ("L" if p[0] > 0 else "R"): pull}

        wb.plate, Shoulders.weights, Shoulders.at = low, held, around
        make(m)
        wb.plate, Shoulders.weights, Shoulders.at = plate_, weights, at
    return go


# Una giacca senza i guanti del suo set ha la manica lunga fino al polso, con l'orlo ripiegato in dentro.
LONG_SLEEVE = [(.475, .058, .062), (.506, .052, .056), (.500, .036, .042)]


CUFFS = ("bracer", "rubber", "wrap")


def closed_glove(cuffed, hand):
    """I guanti dei set hanno un bracciale e una mano staccati: qui il bracciale si richiude in fondo, e un polso della
    stessa pelle della mano li unisce e si piega con lei. Se no fra i due si vedono la pelle nuda e il vuoto."""
    def cuff(m, part, side, spots, *rest, **more):
        d = spots[-1][0]
        return cuffed(m, part, side, spots + [(d - .008, .036, .044)] if part in CUFFS else spots, *rest, **more)

    def whole_hand(m, side, k=1.0, paint=None):
        hand(m, side, k, paint)
        reach = tm.UPPER + tm.FORE
        bend = [(reach - .035, {"fore" + side: 1}), (reach + .030, {"hand" + side: 1})]
        spots = [(reach - .080, .038, .046), (reach - .035, .036, .045), (reach - .010, .036, .046), (reach + .015, .0355 * k ** .6, .051 * k ** .8), (reach + .042, .034 * k, .0545 * k)]
        cuffed(m, "handwrist" + side, side, spots, lambda d: tm.blend(bend, d), paint, 1.3)
    return cuff, whole_hand


# Quanto può essere grossa una manica sotto quello che sta sulle spalle: (distanza dalla spalla, raggio).
UNDER = dict(mantle=((-.03, .034), (.015, .052), (.08, .060), (.25, .064), (.30, .100)), corselet=((-.03, .034), (.015, .056), (.08, .070), (.13, .100)))


def over_of(name):
    """Che cosa mette sulle spalle un set: una mantella o un collare rigido."""
    return "corselet" if name in WIDE else "mantle"


def whole(m, name, long_sleeves=False, over=None):
    """Il set intero nel modello; restituisce le parti nuove con la zona da cui vengono."""
    _title, head, hands, dress, _own = tw.SETS[name]
    made, cuffed, hand = {}, tm.cuffed, tm.hand

    def sleeve(m, part, side, spots, *rest, **more):
        if part.startswith("sleeve"):
            spots = spots + LONG_SLEEVE if long_sleeves else spots
            if over:
                most = lambda d: float(np.interp(d, *zip(*UNDER[over])))
                spots = [(d, min(a, most(d)), min(b, most(d) * 1.06)) for d, a, b in spots]
        return cuffed(m, part, side, spots, *rest, **more)

    tm.cuffed = sleeve
    for area, make in (("head", HEADS.get(name, head)), ("hands", hands), ("dress", flat_there(dress))):
        first, kept = len(m.parts), tm.cuffed
        if area == "hands":
            tm.cuffed, tm.hand = closed_glove(cuffed, hand)
        make(m)
        tm.cuffed, tm.hand = kept, hand
        for k in range(first, len(m.parts)):
            made[k] = area
            if area == "dress" and m.parts[k]["paint"] in tw.WORN and name in tw.DYES:
                m.parts[k]["paint"] += "_" + name
    tm.cuffed = cuffed
    return made


# --- Quello che un pezzo mostra solo quando il set non è intero -----------------------------------
COLLAR = Shoulders([(1.434, .102, .098, -.008), (1.398, .182, .116, -.008), (1.350, .226, .126, -.008), (1.270, .222, .142, -.010)], .52)


def collar_of(m, rows, seed, name, painter, start=26):
    """Un colletto di penne o di pelo sulle spalle di una giacca: quello che spunta da sotto la mantella del set."""
    rng = np.random.default_rng(seed)
    for row, (y, n, length, wide, lift) in enumerate(rows):
        for k in range(n):
            deg = start + (k + (.5 if row % 2 else .2)) * (360 - 2 * start) / n
            p, away = COLLAR.at(y, deg, .006)
            below, _ = COLLAR.at(y - .08, deg, .010)
            w = COLLAR.weights(p)
            plate(m, name, p, below - p, away, length * rng.uniform(.82, 1.2), wide * rng.uniform(.9, 1.1), lambda s, w=w: w, painter(rng), lift=lift, twist=rng.uniform(-12, 12), density=1.1)


def raven_collar(m, worn):
    collar_of(m, ((1.424, 13, .13, .038, .026), (1.380, 17, .15, .042, .028)), 31, "feather", lambda rng: "feather")


def stag_collar(m, worn):
    """Il collo di pelo, e tre ossa che chiudono la giacca davanti."""
    collar_of(m, ((1.424, 15, .12, .028, .040), (1.385, 21, .15, .030, .044)), 37, "tuft", lambda rng: "tuftmoss" if rng.random() < .30 else "tuft")
    for y, x, z in ((1.235, .104, .148), (1.150, .098, .150), (1.065, .092, .146)):
        w = tm.blend(tm.BODY, y)
        snake(m, "toggle", [(-x, y + .008, z), (-x * .5, y + .003, z + .008), (x * .5, y - .003, z + .008), (x, y - .008, z)], [.013, .0085, .0085, .013], 6, lambda k, w=w: w, "antler", front=(0, 1, 0), density=1.8)


def stag_hem(m, worn):
    """Foglie morte anche all'orlo della giacca."""
    rng = np.random.default_rng(41)
    for side in "LR":
        for k in range(7):
            p, away, w = on_coat(.875 + rng.uniform(-.02, .02), .10 + .86 * (k + rng.uniform(.2, .8)) / 7, side, .014)
            plate(m, "leaf", p, axis_rot(away, rng.uniform(-35, 35)) @ np.array((0, -1, 0)), away, rng.uniform(.085, .12), rng.uniform(.032, .044), lambda s, w=w: w, "leafmoss" if rng.random() < .25 else "leaf", lift=.020, density=1.1)


def diver_waist(m, worn):
    """Calzoni cerati a vita alta: l'orlo di sopra, che con la sua tuta non si vede."""
    m.sheet("waist", [ring((0, y, cz), rx, rz, 12, 15) for y, rx, rz, cz in ((.985, .184, .149, .003), (1.034, .182, .144, .004), (1.040, .168, .130, .004), (1.022, .140, .104, .002))],
            lambda r, c: {"spine": .7, "hips": .3}, True, paint="oilskin")


# {set: {posto: ((quando, vicino, ricetta), ...)}}: "mio" = se il vicino non è dello stesso set, "vuoto" = se lì non c'è niente.
EXTRA = dict(
    raven=dict(chest=(("vuoto", "shoulders", raven_collar),)),
    diver=dict(legs=(("mio", "chest", diver_waist),)),
    stag=dict(chest=(("vuoto", "shoulders", stag_collar), ("mio", "legs", stag_hem))))
# Le tute larghe: la cintura dei calzoni di un altro set ci sparisce sotto.
WIDE = ("diver",)
BELTS = ("belt", "buckle", "pouch", "strap")
# Lo stemma del domatore sulla schiena è del cappotto di sempre: sotto la mantella non si vedeva, su una giacca sola sì.
for _set in ("raven", "stag"):
    for _side in "LR":
        tm.PAINTERS["coat%s_%s" % (_side, _set)] = dyed("coat" + _side, EMBLEM=False, **tw.DYES[_set])
# La giacca del Corvo senza la sua mantella è nera come le penne: grigia, da sola, non sembra più sua.
ALONE = dict(raven=dict(tw.DYES["raven"], COAT=np.vstack([wb.FEATHER[:5], wb.FEATHER[4:5]])))
# Le maniche nere anche col set intero: correndo spuntano fra le penne della mantella.
tm.PAINTERS["sleeve_raven"] = dyed("sleeve", **dict(ALONE["raven"], COAT=np.vstack([wb.FEATHER[:4], wb.FEATHER[2:4]])))
for _set, _scales in ALONE.items():
    for _paint in tw.WORN:
        tm.PAINTERS["%s_%s_alone" % (_paint, _set)] = dyed(_paint, EMBLEM=False, **_scales)


def paint_hollow(t):
    """Dentro l'elmo: ottone in ombra, non nero."""
    return tm.shade(t, wb.BRASS, .16 + t["lit"] * .30)


tm.PAINTERS["hollow"] = paint_hollow
