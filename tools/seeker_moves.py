"""I movimenti del Cercatore prima di metà vita, con la testa nella pancia (passo R2). Ogni movimento è una fila di pose (Act) con
l'istante in cui ci arriva e come ci arriva; le parti del corpo ci arrivano un po' una dopo l'altra. I passi sono a parte: un
piede sta fermo finché non fa un passo. Quelli di dopo metà vita sono in seeker_found.py. Misure: seeker_rig.py."""
import copy

import numpy as np

import seeker_body as body
from padrone_rig import key, turn
from seeker_rig import FPS, Act, Cord, Foot, Hand, Neck, Prey, Wave, blend
from sculpt_core import V

BREATH = 3.2        # quanto dura un respiro
SIDES = ("L", "R")
FEET = {"L": V(1.14, .20, .20), "R": V(-1.12, .20, .50)}      # dove poggiano da fermo (le caviglie)


def wave(t, phase=0., times=1, long=BREATH): return np.sin(2 * np.pi * (t * times / long + phase))


def shiver(t, seed=0.):
    """Un tremito che non si ripete."""
    return (np.sin(t * 41 + seed) + np.sin(t * 67 + seed * 2.3)) / 2


def pulse(t, at, wide):
    """Sale e torna, una volta."""
    return np.cos(min(abs(t - at) / wide, 1) * np.pi / 2) ** 2


EASES = dict(soft=lambda x: x * x * (3 - 2 * x),        # parte e arriva piano
             fall=lambda x: x ** 2.4,                   # parte piano e arriva di botto: un colpo, un peso che cade
             whip=lambda x: x ** 1.8,                   # come fall, per chi ha tanta strada: la testa in cima al collo
             stop=lambda x: 1 - (1 - x) ** 2.6,         # parte di scatto e si smorza
             even=lambda x: x)
# Chi arriva dopo: il collo segue il busto, la pancia segue il collo.
LATE = dict(trunk=0., neck=.05, L=.02, R=.03, gut=.04, rest=.04)
NODES = (0., .25, .5, .75, 1.)      # i punti del collo che partono uno dopo l'altro


def through(t, keys, late=None):
    """keys: [(istante, posa, come ci arriva)]. late: di quanto ritarda una parte; lead: di quanto la base del collo parte prima della
    testa, che arriva quando è scritto."""
    late = {**LATE, **(late or {})}
    lead = late.pop("lead", 0.)
    out = Act()

    def at(part, before=0.):
        x = t - late[part] + before
        i = 1
        while i < len(keys) - 1 and x > keys[i][0]:
            i += 1
        (t0, a, _e), (t1, b, ease) = keys[i - 1], keys[i]
        return a, b, EASES[ease](float(np.clip((x - t0) / max(t1 - t0, 1e-6), 0, 1)))

    lerp = lambda a, b, k: np.asarray(a, float) * (1 - k) + np.asarray(b, float) * k
    a, b, k = at("trunk")
    for name in ("move", "hips", "waist", "chest", "upper"):
        setattr(out, name, lerp(getattr(a, name), getattr(b, name), k))
    a, b, k = at("neck")
    out.neck, out.roll, out.jaw, out.hers = blend(a.neck, b.neck, k), lerp(a.roll, b.roll, k), lerp(a.jaw, b.jaw, k), blend(a.hers, b.hers, k)
    if lead:
        out.neck = Wave([(s, blend(*(lambda a, b, k: (a.neck, b.neck, k))(*at("neck", lead * (1 - s))))) for s in NODES])
    for q in SIDES:
        a, b, k = at(q)
        out.hands[q] = blend(a.hands[q], b.hands[q], k)
    a, b, k = at("gut")
    out.open, out.swell = lerp(a.open, b.open, k), lerp(a.swell, b.swell, k)
    out.claws = {n: lerp(a.claws.get(n, a.open), b.claws.get(n, b.open), k) for n in {*a.claws, *b.claws}}
    a, b, k = at("R")
    out.leash = blend(a.leash, b.leash, k)
    a, b, k = at("rest")
    out.beasts = {n: lerp(a.beasts.get(n, (0, 0)), b.beasts.get(n, (0, 0)), k) for n in {*a.beasts, *b.beasts}}
    a, b, k = at("trunk")
    out.prey = blend(a.prey, b.prey, k)
    out.feet = {q: copy.copy(a.feet[q]) for q in SIDES}
    for q in SIDES:
        f, g = a.feet[q], b.feet[q]
        at_ = lambda one: FEET[q] if one.at is None else V(*one.at)
        pole = lambda one: REST_KNEE[q] if one.knee is None else V(*one.knee)
        # fra in ginocchio e in piedi la gamba passa di fuori, col ginocchio in alto
        swing = np.sin(np.pi * k) * (f.knee is not g.knee)
        s = 1 if q == "L" else -1
        out.feet[q] = Foot(at_(f) * (1 - k) + at_(g) * k + V(s * .85, 0, 0) * swing, lerp(f.yaw, g.yaw, k), lerp(f.pitch, g.pitch, k), lerp(f.grip, g.grip, k), None if f.knee is None and g.knee is None else pole(f) * (1 - k) + pole(g) * k + V(s * 3.4, 3.0, 0) * swing)
    return out


REST_KNEE = {"L": V(0.4501, 0.8645, 0.2239), "R": V(-0.3641, 0.8954, 0.2564)}      # da che parte piega il ginocchio com'è scolpito


TOES = .80          # dalla caviglia alla punta delle dita


def steps(a, t, plan):
    """plan: [(piede, da quando, a quando, dove arriva, quanto lo alza)]. Fra un passo e l'altro il piede non si muove."""
    for q in SIDES:
        at, pitch = V(*FEET[q]), 0.
        for who, t0, t1, to, lift in plan:
            if who != q or t <= t0:
                continue
            x = min((t - t0) / (t1 - t0), 1)
            k = x * x * (3 - 2 * x)
            pitch = 20 * lift / .3 * np.sin(np.pi * x) * (1 - x * .6)
            # la punta guarda in giù: la caviglia sale anche per lei, se no le dita strisciano
            at = at + (V(*to) - at) * k + V(0, lift * np.sin(np.pi * x) ** .8 + TOES * np.sin(np.radians(pitch)), 0)
        a.feet[q].at, a.feet[q].pitch = at, a.feet[q].pitch + pitch
    return a


def change(a, **what):
    """Una posa uguale a un'altra tranne che in qualcosa."""
    b = copy.copy(a)
    b.hands, b.claws, b.beasts, b.feet = dict(a.hands), dict(a.claws), dict(a.beasts), dict(a.feet)
    for name, value in what.items():
        if name in SIDES:
            b.hands[name] = value
        else:
            setattr(b, name, value)
    return b


def glances(a, t, far, long=BREATH):
    """I musi non guardano tutti insieme: ognuno si volta quando gli va."""
    for k in range(1, len(body.BEASTS) + 1):
        a.beasts[k] = far * .5 * wave(t, k * .37, 1, long), far * wave(t, k * .61, 1 + k % 2, long)
    return a


# --- le pose di base ---------------------------------------------------------------------------
# Il collo entra nella pancia: la prima metà segue le spalle, l'ultima la pancia.
ROAD = [(-.04, 3.27, .50), (.24, 3.18, .90), (.66, 2.80, 1.08), (.84, 2.30, 1.02), (.72, 1.94, .78), (.45, 1.77, .42), (.22, 1.77, .02), (.12, 1.83, -.42), (.02, 1.85, -.95)]
RIDE = [0, .1, .3, .6, .85, 1, 1, 1, 1]
# Lo stesso collo tenuto di lato e stretto al petto, per quando si piega tanto: davanti toccherebbe terra.
ASIDE = [(.10, 3.28, .36), (.52, 3.20, .56), (.96, 2.86, .60), (1.06, 2.36, .56), (.86, 1.96, .48), (.52, 1.78, .30), (.24, 1.77, .0), (.12, 1.83, -.42), (.02, 1.85, -.95)]
PUSH = [(0, 0, 0), (.01, .02, .01), (.02, .035, 0), (.01, .03, -.02), (-.03, 0, -.035), (-.03, 0, -.045), (-.02, 0, -.05), (0, .01, -.05), (0, 0, -.05)]


def swallowed(push=0., road=ROAD, head=None):
    return Neck([V(*p) + V(*q) * push for p, q in zip(road, PUSH)], RIDE, head=head)


def grip(push=0.):
    """La sinistra sul collo: la presa è stata cercata per tentativi, perché le dita lo tocchino senza entrarci."""
    g = .6 * push
    return Hand(V(1.094, 2.001, 1.117) + V(-.03, .01, -.035) * push, (-.996, .08, -.041), (-.10, .146, .983), (.86, -.02, .11), [(9, 65 + g), (19, 38 + g), (18, 36 + g), (15, 44 + g)], 1.43, (.84, -.47, .23), 20.6).tied(.8)


def edge(breath=0.):
    """La destra tiene aperto il bordo della pancia."""
    return Hand((-.92 - .012 * breath, 1.815, .02), (.86, -.02, -.34), (-.20, .16, 1), (-.94, -.23, .50), [(4, 34), (6, 34), (8, 36), (6, 32)], .60, (.85, -.05, .50)).tied(1.)


INSIDE = [(-.66, 1.66, .16), (-.42, 1.50, .16), (-.20, 1.60, -.10), (-.10, 1.78, -.60)]
HELD = {"claw6L": .25, "claw3L": .37, "claw3R": .43, "claw6R": .50}      # di quanto una costola resta più aperta delle altre


def pose(push=0., breath=0., open_=.05):
    """Com'è fermo: una mano tiene aperta la pancia, l'altra si spinge il collo dentro."""
    a = Act()
    a.waist, a.chest, a.upper = (.8 * breath, 0, .5 * push), (-1.2 * breath, 0, 0), (.8 * breath, 0, -.6 * push)
    a.neck = swallowed(push)
    a.hands["L"], a.hands["R"] = grip(push), edge(breath)
    a.open = open_ + .05 * breath
    a.claws = {k: a.open + v for k, v in HELD.items()}
    a.leash = Cord([V(*p) + V(0, .012 * push, 0) for p in INSIDE], 1.)
    return a


REST = pose()


def outside(way=(-.96, .05, -.2), at=(1.38, 2.06, 1.50)):
    """La sinistra aperta accanto al collo: da qui lo riprende, e qui passa quando lo lascia."""
    return Hand(at, way, (-.10, .20, .97), (.9, .1, .1), (0, 12), 1.5, (.95, -.1, .3)).tied(.7)


def leaning(a, hips=0., waist=0., chest=0., upper=0., side=0., twist=0., move=(0, 0, 0)):
    """Il busto: avanti (gradi), di lato, girato."""
    a.move = V(*move)
    a.hips, a.waist, a.chest, a.upper = (hips, twist * .25, side * .3), (waist, twist * .3, side * .3), (chest, twist * .3, side * .3), (upper, twist * .15, side * .1)
    return a


def floor(x, z, yaw=0., up=0., s=1, pole=None):
    """Una mano di piatto a terra (up: a che altezza)."""
    a = np.radians(yaw)
    return Hand((x, .25 + up, z), (np.sin(a), -.12, np.cos(a)), (0, 1, .12), (.9 * s, .35, -.5) if pole is None else pole, (-14, 12), 1.35, (.95, .12, .42))


# --- aspetta -----------------------------------------------------------------------------------
CALM_SECONDS = 9.6
LISTEN = (5.3, 7.3)     # qui si blocca tutto: ascolta


def calm(t=0.):
    """Il collo spinge e si ritira. Poi si blocca tutto, ascolta. E ricomincia, più forte."""
    t %= CALM_SECONDS
    still = key(t, LISTEN[0] - .05, 0, LISTEN[0] + .12, 1, LISTEN[1], 1, LISTEN[1] + .25, 0)
    # il tempo del respiro si ferma mentre ascolta; nel giro intero i respiri tornano comunque interi
    lost = np.clip(t - LISTEN[0], 0, LISTEN[1] - LISTEN[0])
    u = (t - lost) * (BREATH * 2) / (CALM_SECONDS - (LISTEN[1] - LISTEN[0]))
    hard = 1 + 1.1 * key(t, LISTEN[1], 0, LISTEN[1] + .3, 1, CALM_SECONDS - .7, .35, CALM_SECONDS, 0)
    push, breath = wave(u, 0, 2) * hard, wave(u)
    a = pose(push, breath)
    # ascoltando alza appena il busto e si volta con tutto il corpo di un niente
    a.waist = V(*a.waist) + V(-2.5, 2., 0) * still
    a.chest = V(*a.chest) + V(-3., 3., 1.) * still
    glances(a, t, 11 * (1 - .8 * still), CALM_SECONDS)
    return a


# --- colpito -----------------------------------------------------------------------------------
# Le mani lasciano tutto e chiudono la pancia.
def shield(share=1.):
    a = leaning(Act(), 5, 15 * share, 15 * share, 10, move=(0, -.10, -.20))
    a.neck = swallowed(2.2)
    a.hands["L"] = Hand((.60, 2.16, .16), (-1, -.10, -.06), (.10, .25, 1), (.9, .1, .4), [(6, 22)] * 4, 1.0, (.80, -.30, .45)).tied(1.)
    a.hands["R"] = Hand((-.62, 1.60, .14), (1, .16, -.06), (-.10, -.05, 1), (-.9, -.3, .4), [(6, 24)] * 4, 1.0, (.80, -.30, .45)).tied(1.)
    a.open, a.claws = -.10, {k: .02 for k in HELD}
    a.leash = REST.leash
    a.beasts = {k: (-8, 0) for k in range(1, len(body.BEASTS) + 1)}
    return a


HIT_SECONDS = 1.5


def BEHIND(at=(1.28, 2.02, .30)):
    """La sinistra che esce da dietro il collo."""
    return Hand(at, (-.5, -.3, .8), (.7, .6, .2), (.9, .2, -.3), (4, 20), 1.3).tied(.8)


def hit(t):
    a = through(t, [(0, REST, ""), (.15, shield(1.2), "stop"), (.30, shield(.9), "soft"), (.72, shield(1.), "soft"), (.96, change(shield(.6), L=BEHIND()), "soft"), (1.18, change(shield(.2), L=outside(), R=edge()), "soft"), (HIT_SECONDS, REST, "soft")], dict(L=0., R=.02, gut=.0))
    a.move = a.move + V(.02 * shiver(t) * key(t, .1, 1, .7, 0), 0, 0)
    return a


# --- a terra -----------------------------------------------------------------------------------
KNEEL = {q: Foot(FEET[q] * V(.52, 0, 0) + V(0, .13, -1.15), 0, 172, 0, (s * .55, .0, 1)) for q, s in (("L", 1), ("R", -1))}


def kneeling(slump=1., breath=0.):
    """In ginocchio, seduto sui talloni, col collo ancora dentro; le mani cadute a terra."""
    a = leaning(Act(), 10 * slump, 14 * slump + .8 * breath, 12 * slump - 1. * breath, 8 * slump, 5 * slump, move=(0, -.06, -.02))
    a.neck = swallowed(-.3, [V(*p) + V(0, -.05, -.04) for p in ROAD])
    a.hands["L"] = Hand((1.20, .17, .55), (.45, -.06, .9), (0, -1, .1), (.8, .5, -.5), [(16, 34), (14, 30), (16, 30), (20, 36)], 1.2, (.9, -.3, .4))
    a.hands["R"] = Hand((-1.16, .17, .40), (-.55, -.06, .85), (0, -1, .1), (-.8, .5, -.5), [(18, 34), (14, 32), (16, 30), (20, 38)], 1.2, (.9, -.3, .4))
    a.open, a.claws = .02, {k: .10 for k in HELD}
    a.leash = Cord([(.30, .02, .20), (.34, -.0, .36)], "R", end=None)
    a.leash = Cord(INSIDE[1:], 1.)
    a.feet = dict(KNEEL)
    return a


FALL_AT = .95
FALL_SECONDS = 1.7


def fall(t):
    """Le ginocchia cedono, batte a terra, il busto gli crolla addosso. Il collo resta dentro."""
    loose = change(shield(.8), L=Hand((.95, 1.55, .75), (.35, -.8, .5), (.5, .3, .8), (.9, .3, -.2), (10, 26)), R=Hand((-.95, 1.45, .65), (-.35, -.8, .5), (-.5, .3, .8), (-.9, .3, -.2), (10, 26)))
    loose.move = V(0, -.05, -.15)
    knees = change(kneeling(.35), L=Hand((1.15, 1.0, .70), (.35, -.8, .5), (.5, .2, .8), (.9, .3, -.2), (10, 26)), R=Hand((-1.10, .95, .58), (-.35, -.8, .5), (-.5, .2, .8), (-.9, .3, -.2), (10, 26)))
    a = through(t, [(0, REST, ""), (.17, shield(1.2), "stop"), (.34, change(shield(.9), L=BEHIND()), "soft"), (.55, loose, "soft"), (FALL_AT, knees, "fall"), (1.22, kneeling(1.35), "stop"), (FALL_SECONDS, kneeling(1.), "soft")], dict(L=.06, R=.09, neck=.10))
    a.move = a.move + V(0, -.05 * pulse(t, FALL_AT + .05, .12), 0)
    return a


def downed(t):
    a = kneeling(1., .7 * wave(t))
    return glances(a, t, 5)


RISE_SECONDS = 2.2


def rise(t):
    """Si tira su una gamba alla volta, riprende il collo e lo rimette dentro con un colpo solo."""
    push = change(kneeling(1.2), L=floor(1.25, .75, 20), R=floor(-1.25, .60, 20, s=-1))
    half = change(leaning(copy.copy(REST), 12, 16, 10, 6, move=(.06, -.30, .05)), L=floor(1.45, .95, 20), R=floor(-1.40, .70, 20, s=-1))
    half.feet = {"L": Foot(None), "R": KNEEL["R"]}
    up = change(leaning(copy.copy(REST), 8, 12, 8, 4, move=(-.05, -.16, .02)), L=floor(1.5, 1.0, 20, .25), R=edge())
    shove = change(leaning(copy.copy(REST), 0, 5, 6, 6, move=(0, -.05, 0)), neck=swallowed(3.), L=grip(3.))
    turning = change(kneeling(1.1), L=floor(1.25, .70, 35, .42), R=floor(-1.22, .55, -35, .42, s=-1))      # le mani si rigirano, e per farlo si alzano
    a = through(t, [(0, kneeling(), ""), (.20, turning, "soft"), (.42, push, "soft"), (.95, half, "soft"), (1.40, up, "soft"), (1.58, change(up, L=outside()), "soft"), (1.74, change(REST, neck=swallowed(-1.), L=grip(-1.)), "soft"), (1.86, shove, "fall"), (RISE_SECONDS, REST, "soft")])
    for q, t0, t1, lift in (("L", .50, .90, .05), ("R", 1.0, 1.42, .05)):
        if t0 < t < t1:
            a.feet[q].at = a.feet[q].at + V(0, lift * np.sin(np.pi * (t - t0) / (t1 - t0)), 0)
    return a


# --- cammina -----------------------------------------------------------------------------------
WALK_SECONDS, WALK_WAY, WALK_DUTY = 1.8, 1.50, .66      # quanto dura un giro, quanta strada fa, per quanto un piede resta a terra


def pace(u, way, duty):
    """Un piede in un passo che si ripete: (avanti rispetto al centro, quanto alto)."""
    u %= 1
    reach = way * duty
    if u < duty:
        return reach / 2 - way * u, 0.
    x = (u - duty) / (1 - duty)
    slope = -way * (1 - duty)
    h = (2 * x ** 3 - 3 * x ** 2 + 1) * -reach / 2 + (x ** 3 - 2 * x ** 2 + x) * slope + (-2 * x ** 3 + 3 * x ** 2) * reach / 2 + (x ** 3 - x ** 2) * slope
    return h, np.sin(np.pi * x) ** .9


def strides(a, t, lift=.30, wide=1.0):
    """I piedi del passo, e il corpo che ci cade sopra."""
    u = t / WALK_SECONDS
    for q, s, off in (("L", 1, 0.), ("R", -1, .5)):
        z, up = pace(u + off, WALK_WAY, WALK_DUTY)
        a.feet[q] = Foot((s * wide, .20 + lift * .6 * up + TOES * np.sin(np.radians(18 * up)), .30 + z), 0, 18 * up)
    sway = np.sin(2 * np.pi * (u - .08))       # sopra il piede che poggia
    drop = np.cos(4 * np.pi * (u - .04))
    a.move = V(*a.move) + V(.17 * sway, -.10 - .07 * drop, .05 * np.sin(4 * np.pi * u))
    a.hips = V(*a.hips) + V(3, 5 * np.sin(2 * np.pi * u), -4 * sway)
    a.waist = V(*a.waist) + V(3 + 2.5 * np.cos(4 * np.pi * (u - .12)), -3 * np.sin(2 * np.pi * u), 4 * sway)
    a.chest = V(*a.chest) + V(2 + 2.5 * np.cos(4 * np.pi * (u - .17)), -4 * np.sin(2 * np.pi * (u - .03)), 3 * np.sin(2 * np.pi * (u - .14)))
    a.upper = V(*a.upper) + V(2 * np.cos(4 * np.pi * (u - .22)), 0, 2 * np.sin(2 * np.pi * (u - .18)))
    return a


def walk(t):
    """Il passo pesante: ogni piede che arriva gli fa spingere il collo più dentro."""
    u = t / WALK_SECONDS
    a = strides(pose(1.2 * np.cos(4 * np.pi * (u - .10)), 0), t)
    return glances(a, t, 9, WALK_SECONDS)


# --- i colpi -----------------------------------------------------------------------------------
# Quando arriva ogni colpo: li legge anche il gioco, da data/config/seeker_model.tres (lo controlla la vetrina).
TARGET = V(.45, 0, 2.55)        # dove sta chi lo prende, nelle prove
BLOWS = dict(grope=(2.15,), spew=(1.55, 2.10), rummage=(1.45,), swallow=(4.15,), clasp=(4.05,))
LUNGE = [("L", .10, .50, V(1.22, .20, .95), .28)]


def home(t0, t1, where):
    """Il piede torna al suo posto."""
    return ("L", t0, t1, FEET["L"], .20) if where == "L" else ("R", t0, t1, FEET["R"], .20)


def reach(x, z, up=0., hips=10., waist=14., chest=12., upper=8., forward=.55, side=0., twist=0., sink=-.12, road=ROAD, ref=REST, **more):
    """Chino avanti, con la sinistra che arriva a terra."""
    a = leaning(copy.copy(ref), hips, waist, chest, upper, side, twist, (.10, sink, forward))
    a.neck = swallowed(.5, road)
    return change(a, L=floor(x, z, 8 * (x - .5), up, pole=(.9, .55, -.2)), **more)


def raised(ref=REST, high=3.55, **more):
    """La sinistra in alto, pronta a schiacciare."""
    a = leaning(copy.copy(ref), 2, 2, -2, -4, -5, 10, (.05, .0, .40))
    return change(a, L=Hand((1.15, high, 1.10), (-.10, .55, .85), (.15, .80, -.60), (1, .25, -.3), (-10, 10), 1.6, (.95, .1, .4)), **more)


def ready_grope(t):
    """La sinistra alzata davanti a sé, che tasta l'aria come chi non vede: dal duello la si deve vedere sopra al menu."""
    a = leaning(copy.copy(REST), 4, 5, 3, 0, -3, 6, (.05, -.04, .22))
    a = change(a, L=Hand((1.05 + .12 * wave(t), 2.42 + .08 * wave(t, .2, 2), 1.60 + .06 * wave(t, .35)), (.05 + .14 * wave(t, .1), .25, .95), (.10, .90, -.35), (1, .2, -.3), [(-6 + 9 * wave(t, .22 * k, 2), 12 + 8 * wave(t, .22 * k + .1, 2)) for k in range(4)], 1.6, (.95, .1, .42)))
    a.feet["L"] = Foot(LUNGE[0][3])
    return glances(a, t, 8)


def grope(t):
    """Tastoni: una mano lascia il collo, batte a terra qua e là. Trova. Si ferma. Schiaccia."""
    x, _y, z = TARGET
    found = reach(x, z - .18, .0, 15, 17, 14, 9, .74)
    keys = [(0, REST, ""), (.42, reach(1.15, 1.55, .55, 4, 8, 6, 4, .34), "soft"), (.62, reach(1.25, 1.70, 0, 9, 12, 10, 6, .44), "fall"),
            (.84, reach(.55, 1.90, .42, 9, 12, 9, 6, .50), "stop"), (1.00, reach(-.10, 2.00, 0, 12, 15, 12, 7, .58, twist=-8), "fall"),
            (1.20, reach(.25, 2.25, .36, 12, 14, 11, 7, .66, twist=-3), "stop"), (1.36, found, "fall"), (1.66, found, "even"),
            (1.98, raised(), "stop"), (BLOWS["grope"][0], reach(x, z - .05, .03, 17, 21, 17, 11, .86), "fall"), (2.60, reach(x, z - .05, 0, 16, 19, 15, 10, .82), "soft"),
            (2.98, reach(1.2, 1.5, .6, 4, 6, 5, 3, .34), "soft"), (3.24, change(REST, L=outside()), "soft"), (3.45, REST, "soft")]
    a = through(t, keys, dict(L=0.))
    touch = key(t, 1.40, 0, 1.48, 1, 1.62, 1, 1.70, 0)
    a.beasts = {k: (4, 0) for k in range(1, len(body.BEASTS) + 1)} if touch > .5 else glances(a, t, 9).beasts
    a.move = a.move + V(0, -.05 * pulse(t, BLOWS["grope"][0] + .03, .10), 0)
    return steps(a, t, LUNGE + [home(2.85, 3.25, "L")])


def wide(breath=0., s=1.):
    """La sinistra che apre l'altro bordo della pancia."""
    return Hand((.92, 1.90, .03), (-.86, -.02, -.34), (.20, .16, 1), (.94, -.05, .50), [(4, 34), (6, 34), (8, 36), (6, 32)], .60, (.85, -.05, .50)).tied(1.)


def spread(push, lean, open_, swell, move=(0, 0, 0), up=0.):
    a = leaning(copy.copy(REST), lean * .2, lean * .4, lean * .3, lean * .2, move=move)
    a.neck, a.open, a.swell = swallowed(push), open_, swell
    a.claws = {k: max(open_, v) for k, v in HELD.items()}
    return change(a, L=wide())


def ready_spew(t):
    a = spread(-.8 + .5 * wave(t, 0, 2), -8 + 1.5 * wave(t), .30 + .05 * wave(t, .2, 2), .55 + .30 * wave(t, 0, 2), (0, -.02, -.10))
    return glances(a, t, 14)


def spew(t):
    """Acqua nera: si gonfia, due conati a vuoto, poi la pancia rigetta due volte."""
    one, two = BLOWS["spew"]
    load, out_ = spread(-1.5, -20, .22, 1.25, (0, .03, -.20)), spread(-4.5, 26, .95, -.3, (0, -.12, .16))
    keys = [(0, REST, ""), (.16, change(REST, L=outside()), "soft"), (.30, change(spread(-.2, -2, .1, .2), L=BEHIND()), "soft"), (.46, spread(-.5, -6, .20, .5, (0, 0, -.06)), "soft"), (.62, spread(-1.5, 9, .34, .1, (0, -.05, .02)), "fall"), (.80, spread(-.8, -9, .20, .8, (0, 0, -.10)), "stop"),
            (.94, spread(-2., 11, .40, .2, (0, -.06, .03)), "fall"), (1.34, load, "stop"), (one, out_, "fall"), (one + .30, spread(-2., -10, .45, .9, (0, 0, -.10)), "stop"), (two, out_, "fall"),
            (two + .35, spread(-3., 14, .60, .0, (0, -.10, .06)), "stop"), (2.68, change(spread(-1., 5, .3, 0), L=BEHIND()), "soft"), (2.90, change(REST, L=outside()), "soft"), (3.1, REST, "soft")]
    a = through(t, keys, dict(neck=.02, gut=0.))
    return glances(a, t, 15)


def laid(angle, far=2.35, up=0., twist=0., ref=REST, neck=None):
    """Il braccio sinistro steso a terra, a tanti gradi da davanti (positivi = dalla sua parte)."""
    x, z = np.sin(np.radians(angle)), np.cos(np.radians(angle))
    a = leaning(copy.copy(ref), 24, 26, 18, 8, -7 * x, twist, (.05, -.24, .30))
    a.neck = swallowed(.3, ASIDE) if neck is None else neck
    return change(a, L=Hand((.30 + far * x, .17 + up, .60 + far * z), (x, -.02, z), (-.10 * z, 1, .10 * x), (.55 * z + .1, -1, -.6 * x) if up < .1 else (.9, .5, -.5), (-8, 8), 1.6, (.95, .1, .42)))


def flung(x=2.0, high=2.20, z=1.05, twist=20):
    """Il braccio sinistro levato di lato, prima di buttarlo a terra."""
    a = leaning(copy.copy(REST), 6, 8, 4, 0, -9, twist, (.10, -.06, .18))
    return change(a, L=Hand((x, high, z), (.55, .55, .62), (.35, .60, -.72), (.6, -.3, -.7), (-10, 12), 1.7, (.95, .1, .42)))


def ready_rummage(t):
    a = flung(2.0 + .05 * wave(t), 2.20 + .07 * wave(t, .2), 1.05, 20 + 2 * wave(t))
    a.feet["L"] = Foot((1.15, .20, .30))
    return glances(a, t, 10)


def rummage(t):
    """Rovista: il braccio steso a terra da un capo all'altro, come chi cerca sotto un letto."""
    at = BLOWS["rummage"][0]
    keys = [(0, REST, ""), (.45, flung(), "soft"), (.80, laid(86, 2.3, 0, 32), "fall"), (1.05, laid(90, 2.3, 0, 35), "soft"),
            (at, laid(8, 2.3, 0, -2), "fall"), (1.85, laid(-62, 2.15, 0, -40), "stop"), (2.25, laid(-68, 2.10, 0, -44), "soft"), (2.62, laid(-5, 1.5, 1.0, -10), "soft"), (2.92, change(leaning(copy.copy(REST), 9, 10, 7, 3, 0, -3, (.03, -.09, .12)), L=outside()), "soft"), (3.3, REST, "soft")]
    a = through(t, keys, dict(L=0., neck=.08))
    return glances(a, t, 12)


# --- Dentro
GRAB = [(34, 52), (30, 50), (30, 52), (34, 56)]
IN_HAND = Prey("L", (0, -.20, .40), turn(-90, 0, 0))


def clutch(at, way, back, pole=(1, .1, -.2), **more):
    return Hand(at, way, back, pole, GRAB, 1.15, (.55, -.85, .35), 34)


def gaping(hips, waist, chest, open_, move, swell=0., **more):
    a = leaning(copy.copy(REST), hips, waist, chest, 4, move=move)
    a.neck, a.open, a.swell = swallowed(.0, ASIDE), open_, swell
    a.claws = {k: max(open_, .2) for k in HELD} if open_ > .2 else {k: open_ for k in HELD}
    return change(a, **more)


def ready_swallow(t):
    a = gaping(3, 5, 4, .75 + .08 * wave(t, 0, 2), (0, -.04, .22), L=Hand((1.05, 1.35 + .05 * wave(t), 1.95), (-.25, .05, 1), (.55, .8, .1), (1, -.1, -.3), [(-8 + 7 * wave(t, .2 * k, 2), 22) for k in range(4)], 1.7, (.95, -.2, .4)))
    a.feet["L"] = Foot(LUNGE[0][3])
    a.prey = Prey("world", TARGET)
    return glances(a, t, 16)


def swallow(t):
    """Dentro: lo afferra e se lo mette nella pancia. Le costole si chiudono come dita. Silenzio. Non è lei. Lo ributta fuori."""
    x, _y, z = TARGET
    there = Prey("world", TARGET)
    aims = change(gaping(5, 9, 8, .6, (.05, -.06, .48), L=Hand((x + .35, .95, z - .55), (-.15, -.25, 1), (.4, .9, .1), (1, .1, -.3), (-10, 14), 1.75, (.95, -.3, .3))), prey=there)
    took = change(gaping(11, 16, 13, .7, (.08, -.14, .72), L=clutch((x + .30, .62, z - .42), (-.35, -.10, 1), (.55, .85, .2))), prey=there)
    lifted = change(gaping(0, 0, -3, .95, (.02, -.02, .30), L=clutch((.62, 1.95, 1.45), (-.55, .25, .80), (.65, .55, .5), (1, -.25, -.1))), prey=IN_HAND)
    front = change(gaping(-2, -5, -6, 1.15, (0, -.04, .18), L=clutch((.40, 2.24, .86), (-.35, -.05, -.94), (.35, .93, -.1), (1, .25, .4)).tied(1.)), prey=IN_HAND)
    inside = change(gaping(2, 6, 5, 1.15, (0, -.06, .10), L=clutch((.16, 2.14, .32), (-.10, -.12, -1), (.20, .97, -.1), (1, .3, .6)).tied(1.)), prey=Prey("waist", (-.10, 1.80, -.62), turn(0, 0, 0)))
    kept = inside.prey
    left = change(gaping(-2, -3, -3, .9, (0, -.02, .04), L=Hand((.66, 2.30, .62), (-.55, -.05, -.85), (.55, .8, .1), (1, .1, .3), (6, 24), 1.4).tied(1.)), prey=kept)
    shut = change(gaping(4, 12, 10, -.12, (0, -.12, -.06), L=Hand((.62, 2.06, .20), (-1, -.05, -.08), (.10, .25, 1), (.9, .1, .4), [(6, 22)] * 4, 1.0, (.80, -.30, .45)).tied(1.)), prey=kept)
    heave = change(gaping(-6, -12, -8, .1, (0, .02, -.18), .9, L=wide()), prey=kept)
    out_ = change(gaping(8, 15, 10, 1.1, (0, -.12, .18), -.2, L=wide()), prey=Prey("world", (TARGET + V(0, 1.45, .35)) * .5 + V(0, .75, .30)))
    land = BLOWS["swallow"][0]
    keys = [(0, change(REST, prey=there), ""), (.55, aims, "soft"), (.86, took, "fall"), (1.02, took, "even"), (1.45, lifted, "stop"), (1.85, front, "soft"), (2.10, inside, "fall"), (2.35, left, "stop"),
            (2.55, shut, "fall"), (3.45, shut, "even"), (3.75, heave, "stop"), (3.92, out_, "fall"), (land, change(gaping(5, 10, 7, .6, (0, -.08, .10), L=wide()), prey=there), "fall"), (4.48, change(gaping(2, 4, 3, .3, (0, -.04, .05), L=BEHIND()), prey=there), "soft"), (4.70, change(REST, prey=there, L=outside()), "soft"), (4.9, change(REST, prey=there), "soft")]
    a = through(t, keys, dict(L=0., gut=.03))
    quiet = key(t, 2.5, 0, 2.6, 1, 3.45, 1, 3.55, 0)
    if quiet > 0:       # le costole si chiudono una dopo l'altra, e dentro tutti guardano la stessa cosa
        for k in range(1, 8):
            for q in SIDES:
                a.claws["claw%d%s" % (k, q)] = key(t, 2.36 + .030 * k, .8, 2.47 + .030 * k, -.12, 3.45, -.12, 3.6, .1)
        a.beasts = {k: (0, 22 * np.sign(x_)) for k, (x_, *_r) in enumerate(body.BEASTS, 1)}
    else:
        glances(a, t, 14)
    return steps(a, t, [("L", .16, .55, LUNGE[0][3], .28), home(1.50, 1.90, "L")])


# --- Sei tu?
CAGE = {"L": V(1.55, .20, .95), "R": V(-1.55, .20, 1.00)}
UNDER = V(0, 0, 2.05)       # chi finisce sotto


def over(high, lean, open_, forward=1.35, swell=0., squeeze=0., ref=REST, road=ASIDE):
    """Piegato sopra qualcuno, con le mani piantate ai lati: la pancia guarda in giù."""
    a = leaning(copy.copy(ref), lean * .50, lean * .26, lean * .18 + squeeze, lean * .06, move=(0, high - .80, forward))
    a.neck, a.open, a.swell, a.claws = swallowed(0., road), open_, swell, {}
    a.leash = Cord(INSIDE[1:], 1.)
    a.feet = {q: Foot(CAGE[q]) for q in SIDES}
    a.prey = Prey("world", UNDER)
    return change(a, L=floor(1.30, 2.70, 8, pole=(1, .5, -.3)), R=floor(-1.30, 2.65, -8, s=-1, pole=(-1, .5, -.3)))


def ready_clasp(t):
    """La pancia spalancata davanti a lui, tenuta aperta con una mano."""
    a = spread(-1.2 + .4 * wave(t, 0, 2), 26 + 2 * wave(t), 1.15 + .08 * wave(t, 0, 2), .10 + .10 * wave(t, .3, 2), (0, -.05, .22))
    return glances(a, t, 18)


SHUT_AT = 2.10      # qui gli si chiude sopra


def clasp(t):
    """Sei tu?: le costole si aprono tutte, gli si piega sopra e si chiude. Si rialza con lui dentro. Non è lei: lo lascia cadere."""
    land = BLOWS["clasp"][0]
    under, kept = Prey("world", UNDER), Prey("waist", (0, 1.80, -.50), size=.75)
    wide_ = change(spread(-1.2, 26, 1.15, .10, (0, -.05, .22)), prey=under)
    inhales = change(spread(-2.0, -16, 1.30, .45, (0, .03, -.06)), prey=under)
    first = change(over(1.05, 34, .95, .70), L=floor(1.35, 2.35, 8, .9, pole=(1, .5, -.3)))
    down = change(over(.98, 80, -.02, 1.33), prey=kept)
    held = lambda lean, open_, move, swell=.0, L=None: change(gaping(lean * .3, lean * .45, lean * .25, open_, move, swell, L=L or Hand((.62, 2.06, .20), (-1, -.05, -.08), (.10, .25, 1), (.9, .1, .4), [(6, 22)] * 4, 1.0, (.80, -.30, .45)).tied(1.)), prey=kept)
    keys = [(0, change(REST, prey=under), ""), (.24, change(REST, prey=under, L=outside()), "soft"), (.50, wide_, "soft"), (.88, inhales, "soft"), (1.22, first, "soft"), (1.50, over(1.46, 62, 1.15, 1.16), "fall"), (1.74, over(1.62, 76, 1.25, 1.30), "stop"), (1.90, over(1.64, 76, 1.28, 1.30), "soft"),
            (SHUT_AT, down, "fall"), (2.32, change(over(.94, 82, -.10, 1.33, squeeze=4), prey=kept), "stop"), (2.44, change(over(.94, 82, -.10, 1.33, squeeze=4), prey=kept), "even"), (2.62, change(over(1.06, 56, -.10, 1.04), prey=kept, L=floor(1.36, 2.25, 8, .65, pole=(1, .5, -.3)), R=floor(-1.30, 2.10, -8, .60, s=-1, pole=(-1, .5, -.3))), "soft"), (2.86, change(gaping(9, 14, 8, -.10, (0, -.06, .45), L=outside()), prey=kept), "soft"),
            (3.10, held(14, -.10, (0, -.08, .10), .0, wide()), "soft"), (3.50, held(20, -.10, (0, -.12, .0), .0, wide()), "soft"), (3.72, held(-22, .05, (0, .02, -.14), .8, wide()), "stop"), (land - .16, change(held(30, 1.25, (0, -.12, .20), -.2, wide()), prey=Prey("world", (UNDER + V(0, 1.45, .1)) * .5 + V(0, .75, .20))), "fall"),
            (land, change(held(24, 1.05, (0, -.10, .14), .0, wide()), prey=under), "fall"), (land + .45, change(gaping(2, 4, 3, .4, (0, -.04, .05), L=BEHIND()), prey=under), "soft"), (land + .68, change(REST, prey=under, L=outside()), "soft"), (4.95, change(REST, prey=under), "soft")]
    a = through(t, keys, dict(neck=.06, gut=.02))
    hold = key(t, 3.0, 0, 3.15, 1, 3.5, 1, 3.6, 0)      # dentro qualcosa si muove, e lui stringe
    a.chest = V(*a.chest) + V(3 * hold * np.sin((t - 3.0) * 9), 0, 0)
    for k in range(1, 8):
        for q in SIDES:
            if hold > 0:
                a.claws["claw%d%s" % (k, q)] = -.10 + .10 * np.sin((t - 3.0) * 9 + k) * hold
    glances(a, t, 18)
    if SHUT_AT - .2 < t < land - .2:       # dentro lo guardano tutti
        a.beasts = {k: (0, -22 * np.sign(x_)) for k, (x_, *_r) in enumerate(body.BEASTS, 1)}
    return steps(a, t, [("L", .90, 1.24, CAGE["L"], .35), ("R", 1.20, 1.52, CAGE["R"], .35), ("R", 2.44, 2.78, FEET["R"], .3), ("L", 2.74, 3.06, FEET["L"], .3)])


# Nome: (posa nel tempo, quanto dura, se gira in tondo).
CLIPS = dict(calm=(calm, CALM_SECONDS, True), hit=(hit, HIT_SECONDS, False), fall=(fall, FALL_SECONDS, False), downed=(downed, BREATH, True), rise=(rise, RISE_SECONDS, False), walk=(walk, WALK_SECONDS, True),
             grope=(grope, 3.45, False), spew=(spew, 3.1, False), rummage=(rummage, 3.3, False), swallow=(swallow, 4.9, False), clasp=(clasp, 4.95, False),
             ready_grope=(ready_grope, BREATH, True), ready_spew=(ready_spew, BREATH, True), ready_rummage=(ready_rummage, BREATH, True), ready_swallow=(ready_swallow, BREATH, True), ready_clasp=(ready_clasp, BREATH, True))


def make(rig, name, clips=None):
    """Le pose di un movimento, e cosa non torna: quanto manca alle mani e ai piedi, quanto si stirano."""
    act, long, loop = (clips or CLIPS)[name]
    count = int(round(long * FPS)) + 1
    poses, missed, stretched, where = [], 0., 1., 0
    rig.flow = {}
    for i in range(-count if loop else -1, 0):      # le cose che pendono cominciano già in movimento
        rig.solve(act((i % (count - 1)) / FPS if loop else 0.))
    for i in range(count):
        poses.append(rig.solve(act(i / FPS)))
        if rig.missed > missed:
            missed, where = rig.missed, i / FPS
        stretched = max(stretched, rig.stretched)
    rig.flow = None
    return poses, missed, stretched, where
