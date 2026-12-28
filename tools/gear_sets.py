"""I set di sempre divisi in cinque pezzi: testa, spalle, busto, braccia, gambe.

Dove un set aveva solo buio (la cuffia nera dietro la maschera, il vetro dell'elmo, la camicia e i calzoni neri sotto il
cappotto) si vede il domatore: `BASE` dice quali parti nere si tolgono e quali del corpo base restano sotto.

Le forme e i disegni sono quelli del guardaroba (wardrobe_*.py), non si rifanno: un set si costruisce intero e qui
si dice a che posto va ogni sua parte. Indossati tutti e cinque i pezzi danno il set com'è sempre stato; da solo, un
pezzo porta con sé quello che gli serve per finire bene (`EXTRA`: l'orlo di una giacca, la fascia di una gonna)."""
import numpy as np

import tamer_base as tb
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
HOLLOW = ("bracer", "rubber", "wrap", "hand", "sleeve", "coat", "lapel", "suit", "corselet", "waist", "bootlead", "wide", "boot", "mantle", "feather", "tuft", "leaf", "moss", "socket", "lining", "rim", "quill", "gauntlet", "cuff")
LEGS = ("leg", "boot", "foot", "cap", "wide", "toecap", "belt", "coatback")
OVER = ("mantle", "corselet", "collar")                                      # quello che sta sulle spalle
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


def head_hood(m):
    """Il cappuccio di sempre: dentro è stoffa in ombra, non nero, e ci si vede il viso."""
    first = len(m.parts)
    tm.hood(m)
    for q in m.parts[first:]:
        if q["paint"] == "dark":
            q["paint"] = "shadow"


def head_hat(m):
    first = len(m.parts)
    tm.hat(m)
    for q in m.parts[first:]:
        if q["paint"] == "dark":
            q["paint"] = "shadow"


HEADS = dict(raven=head_raven, diver=head_diver, hood=head_hood, hat=head_hat)
# Sotto un cappuccio le ciocche lunghe dietro non ci stanno: restano quelle davanti.
TUCKED = ("hood",)


def under_hat(p):
    """Dentro la cupola del cappello i capelli stanno schiacciati (p = un punto, prima di `grown`)."""
    if p[1] < 1.640:
        return p
    rx, rz = (np.interp(p[1], (1.640, 1.668, 1.775, 1.800), r) for r in ((.110, .092, .066, .030), (.126, .108, .086, .030)))
    far = np.hypot(p[0] / rx, (p[2] + .012) / rz)
    return np.array((p[0], min(p[1], 1.788), p[2] + .012)) / (max(far, 1), 1, max(far, 1)) - (0, 0, .012)


def under_hood(p):
    """Anche sotto il cappuccio: arco per arco, dalla fronte alla nuca."""
    z = (-.182, -.145, -.075, .010, .096, .128)
    wide, high, mid = (np.interp(p[2], z, r) for r in ((.02, .050, .086, .096, .092, .080), (.03, .070, .108, .124, .128, .124), (1.585, 1.608, 1.616, 1.612, 1.608, 1.605)))
    x, y = p[0] / wide, max(p[1] - mid, 0) / high
    k = max(np.hypot(x, y), 1)
    return np.array((p[0] / k, mid + (p[1] - mid) / k if p[1] > mid else p[1], max(p[2], -.135)))


PRESSED = dict(hat=under_hat, hood=under_hood)


def pressed(m, first, name):
    """I capelli del corpo base stanno dentro quello che si mette in testa."""
    base = np.array((0, 1.452, -.005))
    for j, part in enumerate(m.part_of):
        if part >= first:
            p = (np.asarray(m.pos[j]) - base) / tm.HEAD_SCALE + base
            m.pos[j] = tm.grown(PRESSED[name](p))
# Per ogni set: i suoi pezzi neri che non servono più (nomi dei disegni) e, posto per posto, cosa del corpo base copre.
# L'avambraccio resta sempre: riempie la manica e il guanto, che se no sembrano vuoti.
HAND = ("palm", "finger", "thumb", "wrap")
COAT = dict(head=(), shoulders=(), chest=("sleeve", "roll"), arms=HAND, legs=("belt", "buckle", "boot", "shoe"))
BASE = dict(
    raven=(("crowskin", "shirt", "pants"), COAT),
    diver=(("pants",), dict(COAT, chest=("sleeve", "roll", "shirt", "band"), legs=("belt", "buckle", "boot", "shoe", "leg", "hips"))),
    stag=(("nape", "shirt", "pants"), COAT),
    # Il vestito di sempre: cappotto, guantone e stivali sono uno; cambiano la testa e le spalle delle classi.
    hat=(("hair", "shirt", "pants"), COAT),
    hood=(("shirt", "pants"), COAT))


def under_scarf(p, start=85):
    """Quanto un punto sta dietro a sinistra, dove cade la sciarpa (1 = in pieno)."""
    deg = np.degrees(np.arctan2(p[0], p[2])) % 360
    return float(smooth(start, start + 37, deg) * smooth(222, 190, deg) * smooth(.95, 1.10, p[1]))


# Una mantella e il braccio: quanto lo segue, da che distanza dal petto comincia a seguirlo e lo segue del tutto, da che
# grado (90 = di lato) la sciarpa la tiene ferma, quanto posto lascia attorno al braccio.
PULL, SIDE_A, SIDE_B, SCARF, ROOM = .9, .15, .24, 90, .080
ELBOW = .335                                                        # fin dove arrivano le penne che vanno col braccio


def over_arm(p, y, turn, out=0.0, scarf=SCARF):
    """Quanto un punto di una mantella va portato in fuori perché ci stia anche il braccio (turn = 1 di lato)."""
    far = (tm.SHOULDER[1] - y) / -tm.ARM[1]
    miss = tm.SHOULDER[0] + tm.ARM[0] * np.clip(far, 0, .30) + ROOM + out - abs(p[0])
    return max(miss, 0) * float(smooth(1.36, 1.26, y)) * float(smooth(.55, .90, turn)) * (1 - under_scarf(p, scarf))


def with_arm(p, scarf=SCARF):
    """Le spalle stanno sempre sopra il busto (Davide, 2026-12-28): il lato di una mantella va col braccio, se no
    correndo la manica la buca."""
    pull = PULL * float(smooth(SIDE_A, SIDE_B, abs(p[0]))) * float(smooth(1.42, 1.34, p[1])) * (1 - .75 * under_scarf(p, scarf))
    return {"chest": 1 - pull, "arm" + ("L" if p[0] > 0 else "R"): pull}


def usual_mantle(m):
    """La mantellina strappata di sempre (tm.mantle), con qualche giro in più: così avvolge le braccia e le segue senza che
    la manica la buchi fra un punto e l'altro."""
    n, held = 21, 118                                                  # held = da che grado la sciarpa la tiene ferma
    levels = [(1.430, .108, .102, -.008), (1.398, .196, .136, -.008), (1.362, .244, .158, -.009), (1.310, .272, .172, -.010), (1.255, .284, .182, -.012), (1.190, .292, .192, -.016), (1.110, .300, .204, -.020)]
    torn = (.03, .10, .0, .07, .02, .11, .03, .0, .08, .02, .10, .01, .06)
    drop = .62 * np.interp(np.arange(n) * 12 / (n - 1), range(13), torn)
    a = np.radians(np.linspace(20, 340, n))
    rows, tied = [], []
    for k, (y, rx, rz, cz) in enumerate(levels):
        wave = 1 + (.05 * np.cos(np.linspace(0, 12, n) * 2.4) if k >= 5 else 0)
        row = np.stack([rx * wave * np.sign(np.sin(a)) * np.abs(np.sin(a)) ** .8, y + (drop if k == len(levels) - 1 else 0 * a), cz + rz * wave * np.cos(a)], 1)
        for p, deg in zip(row, a):
            p[0] += np.sign(p[0]) * over_arm(p, p[1], min(1, abs(np.sin(deg)) * 1.18), 0, held)
        rows.append(row)
        tied.append([with_arm(p, held) for p in row])
    rows = np.array(rows)
    m.sheet("mantle", rows, lambda r, c: tied[r][c], False, False, paint="mantle")
    m.sheet("mantlein", rows[1:] * (.972, 1, .972), lambda r, c: tied[r + 1][c], False, True, density=.6, paint="lining")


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
            p[0] += side * over_arm(p, y, abs(np.sin(np.radians(degrees))), out)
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
            return with_arm(p)

        mantle = tm.mantle
        wb.plate, Shoulders.weights, Shoulders.at, tm.mantle = low, held, around, usual_mantle
        make(m)
        wb.plate, Shoulders.weights, Shoulders.at, tm.mantle = plate_, weights, at, mantle
    return go


# Una giacca senza i guanti del suo set ha la manica lunga fino al polso, con l'orlo ripiegato in dentro.
LONG_SLEEVE = [(.475, .058, .062), (.506, .052, .056), (.500, .036, .042)]


CUFFS = ("bracer", "rubber", "wrap", "gauntlet")


# Quanto è più grossa della mano nuda quella di ogni guanto.
GLOVES = dict(crowglove=.0015, rubberhand=.0075, bark=.0030)


def on_tips(snake_, tips, short):
    """Artigli e radici dei set nascevano dalla punta di una muffola: qui da ogni dito, nel verso in cui guarda."""
    def go(m, name, path, radii, n, weights, *rest, **more):
        if not tips or not any(b.startswith("hand") for b in weights(0)):
            return snake_(m, name, path, radii, n, weights, *rest, **more)
        path, (tip, way) = np.asarray(path, float), tips.pop(0)
        old = (path[-1] - path[0]) / np.linalg.norm(path[-1] - path[0])
        axis = np.cross(old, way)
        turn = axis_rot(axis / max(np.linalg.norm(axis), 1e-6), np.degrees(np.arccos(np.clip(old @ way, -1, 1))))
        return snake_(m, name, tip - way * .016 + (path - path[0]) @ turn.T * short, [q * .98 for q in radii], n, weights, *rest, **more)
    return go


def closed_glove(cuffed, tips):
    """I guanti dei set hanno un bracciale e una mano staccati: qui il bracciale si richiude in fondo, e un polso della
    stessa pelle della mano li unisce e si piega con lei. Se no fra i due si vedono la pelle nuda e il vuoto."""
    def cuff(m, part, side, spots, *rest, **more):
        if part == "wrist":                                         # il polso che unisce bracciale e mano è quello di whole_hand
            return None
        d = spots[-1][0]
        return cuffed(m, part, side, spots + [(d - .008, .036, .044)] if part in CUFFS else spots, *rest, **more)

    def whole_hand(m, side, k=1.0, paint=None):
        """Ogni guanto è la mano del corpo base, più grossa: le muffole di prima sembravano palette (Davide, 2026-12-28)."""
        fat = GLOVES[paint] if paint else .0035 + .003 * (k > 1)
        skin = "grip_" + (paint or "glove" + side)
        tips[:] = tb.hand(m, side, fat, (skin,) * 3)
        tips[:] = tips[3::-1] + tips[4:]                              # gli artigli dei set vanno dal mignolo all'indice
        reach = tm.UPPER + tm.FORE
        bend = [(reach - .045, {"fore" + side: 1}), (reach + .004, {"hand" + side: 1})]
        spots = [(reach - .090, .036, .044), (reach - .045, .0275 + fat, .0355 + fat), (reach - .016, .0240 + fat, .0320 + fat), (reach + .012, .014 + fat, .023 + fat)]
        cuffed(m, "handwrist" + side, side, spots, lambda d: tm.blend(bend, d), skin, 1.6)
    return cuff, whole_hand


# Quanto può essere grossa una manica sotto quello che sta sulle spalle: (distanza dalla spalla, raggio).
UNDER = dict(mantle=((-.03, .034), (.015, .052), (.08, .060), (.25, .064), (.30, .100)), corselet=((-.03, .034), (.015, .056), (.08, .070), (.13, .100)))


def over_of(name):
    """Che cosa mette sulle spalle un set: una mantella, un collare rigido, o solo un bavero (niente sulla manica)."""
    return None if name == "hat" else "corselet" if name in WIDE else "mantle"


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
            tips, snake_ = [], wb.snake
            tm.cuffed, tm.hand = closed_glove(cuffed, tips)
            wb.snake = on_tips(snake_, tips, .60)
            make(m)
            wb.snake = snake_
        else:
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


def grip(scale, base, seed):
    """La pelle di un guanto: toni pieni a macchie grandi (le dita sono larghe pochi pixel) e le nocche consumate."""
    def go(t):
        d, z, back = tb.hand_axes(t)
        out = tm.shade(t, scale, base + t["lit"] * .42 + (tm.noise(t["p"] * 24, seed) - .5) * .22, 0)
        for x, far, *_ in tb.FINGERS:
            out = tm.line(scale[min(4, len(scale) - 1)], out, (back > .4) & (np.hypot((z - x) / 1.3, d - far - .002) < .0052), .45)
        return out
    return go


tm.PAINTERS.update(grip_gloveL=grip(tm.LEATHER, .20, 91), grip_gloveR=grip(tm.COAT, .14, 92), grip_crowglove=grip(wb.CROW, .16, 93), grip_rubberhand=grip(wb.RUBBER, .16, 94), grip_bark=tm.PAINTERS["bark"])
# Dentro il cappuccio e sotto la tesa: la stessa stoffa, in ombra.
tm.PAINTERS["shaded_face"] = lambda t: shaded_face(t)


def shaded_face(t):
    """Sotto il cappuccio il viso si vede, ma in ombra: gli occhi ambra restano la cosa più accesa."""
    out = np.asarray(tb.PAINTERS["face"](t), float)
    iris = (out[:, 0] - out[:, 2] > 70) & (out[:, 0] > 120)
    out[~iris] *= np.array((.50, .50, .56))
    out[iris] = tm.EMBER
    return out


tm.PAINTERS["shadow"] = lambda t: tm.shade(t, tm.COAT, .22 + t["lit"] * .34)
