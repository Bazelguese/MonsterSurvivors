"""I movimenti del Cercatore a metà vita e dopo, con la testa fuori e il collare di lei fra i denti (passo R2): la testa che esce,
l'attesa, i colpi, la caduta, la testa che torna dentro a cercare, e la fine. Come si scrive un movimento: seeker_moves.py."""
import copy

import numpy as np

import seeker_body as body
import seeker_moves as sm
from padrone_rig import key, turn
from seeker_moves import BREATH, FEET, IN_HAND, KNEEL, LUNGE, REST, SIDES, TARGET, UNDER, change, clutch, floor, glances, home, leaning, pulse, shiver, steps, strides, through, wave, wide
from seeker_parts import HEAD_AFTER
from seeker_rig import Act, Cord, Foot, Hand, Neck, Prey, Ring, Wave
from sculpt_core import V, unit

SWAN = [(.12, 3.62, .30), (.26, 4.12, .46), (.32, 4.54, .80), (.18, 4.52, 1.24), (-.02, 4.04, 1.42), (-.08, 3.62, 1.32)]
FREE = [0.] * 6


def trunk(breath=0.):
    a = Act()
    a.waist, a.chest, a.upper, a.move = (.8 * breath, 0, -2), (-9 - 1.2 * breath, 0, -2), (-6, 0, 0), V(.04, -.20 + .012 * breath, .05)
    return a


STOOD = trunk()     # il busto con cui sono scritti collo e mani


def head(pitch=12., yaw=-6., roll=-15.):
    """Com'è girata la testa: quanto guarda in giù, di lato, e quanto è inclinata."""
    return turn(pitch, yaw, roll)


def neck(points=SWAN, face=None, tied=True, free=False):
    return Neck(points, [0.] * len(points) if tied else None, STOOD, HEAD_AFTER if face is None else face, free or not tied)


def holds(up=0., late=0.):
    """La destra tiene il guinzaglio, vicino al collare."""
    return Hand((-.98 + .02 * late, 2.02 + .015 * up, 1.40), (.62, .42, .55), (-.35, .10, .90), (-.9, -.2, -.4), (30, 62), 1.0, (.6, -.7, .4), 30).tied(.35, STOOD)


FLUNG = Hand((1.80, .95, .45), (.35, -.55, .75), (.3, .8, .5), (.9, .1, -.5), (4, 24), 1.4)      # la mano che non poggia più
PROP = lambda: Hand((2.0, .25, .45), (.22, -.12, 1), (0, 1, .12), (.9, .1, -.5), (-14, 12), 1.35, (.95, .12, .42))


def stood(breath=0., late=0.):
    """Dopo metà vita: la testa è fuori, col collare di lei fra i denti; una mano a terra, l'altra tiene il guinzaglio."""
    a = trunk(breath)
    a.neck = neck([V(*p) + V(.05 * late, .02 * breath, .02 * late) * k / 5 for k, p in enumerate(SWAN)], turn(1.5 * breath, 3 * late, 2 * late) @ HEAD_AFTER)
    a.open = 1. + .07 * breath
    a.hands["L"], a.hands["R"] = PROP(), holds(breath, late)
    a.leash = Cord([(.02, -.12, .26), (.05, -.10, .42)], "R", end="hers", slack=.5)
    return a


OUT = stood()
OUT_SECONDS = 6.4


def moved(points, by, from_=0):
    """La stessa strada, con la fine spostata: la base resta attaccata."""
    n = len(points) - 1
    return [V(*p) + V(*by) * (max(k - from_, 0) / (n - from_)) ** 1.3 for k, p in enumerate(points)]


def out(t=0.):
    """La testa ondeggia in cima al collo: l'onda parte dalle spalle e la testa, che pesa, arriva dopo. Il collare trema fra i denti.
    Ogni tanto la inclina di scatto, come chi ha sentito qualcosa."""
    a = stood(wave(t), 0.)

    def there(t):
        w = lambda p, n=1: wave(t, p, n, OUT_SECONDS)
        tic = key(t % OUT_SECONDS, 3.9, 0, 4.06, 1, 5.1, 1, 5.8, 0)
        return neck(moved(SWAN, (.24 * w(0), .07 * w(.1, 2) - .06 * tic, .10 * w(.3) + .10 * tic)), head(12 + 3 * w(.2, 2) + 3 * tic, -6 + 8 * w(-.06) - 4 * tic, -15 - 6 * w(-.10) + 34 * tic))

    a.neck = Wave([(s, there(t + .34 * (1 - s))) for s in sm.NODES])
    a.jaw = .7 * shiver(t) * key(t, 3.9, 1, 4.0, .2, 5.1, .2, 5.5, 1)
    if t in (0., OUT_SECONDS):
        a.jaw = 0.
    w = lambda p, n=1: wave(t, p, n, OUT_SECONDS)
    a.waist, a.chest = V(*a.waist) + V(0, 1.5 * w(.15), 1.2 * w(.12)), V(*a.chest) + V(0, 1.5 * w(.1), 0)
    return glances(a, t, 16, OUT_SECONDS)


# --- metà vita ---------------------------------------------------------------------------------
SPLIT_SECONDS = 6.6
SEES_AT = 5.75      # qui la testa è girata, e ti vede
TAUT = [(-.24, 1.86, .02), (-.05, 1.84, -.70)]
# Il collo che esce: la curva cresce perché dentro ce n'è sempre meno.
GROWS = [[(-.04, 3.34, .50), (.30, 3.46, .96), (.74, 3.22, 1.28), (.94, 2.66, 1.36), (.82, 2.12, 1.18), (.50, 1.84, .78), (.24, 1.78, .34), (.12, 1.82, -.10), (.02, 1.85, -.60)],
         [(-.02, 3.46, .46), (.34, 3.74, .94), (.84, 3.58, 1.40), (1.10, 2.96, 1.58), (1.00, 2.34, 1.48), (.66, 1.92, 1.14), (.32, 1.78, .72), (.14, 1.80, .28), (.04, 1.85, -.20)],
         [(.00, 3.56, .40), (.34, 4.00, .84), (.86, 4.02, 1.30), (1.22, 3.52, 1.58), (1.20, 2.86, 1.62), (.92, 2.34, 1.42), (.60, 2.06, 1.12), (.36, 1.98, .84), (.16, 1.98, .58)],
         [(.06, 3.60, .34), (.26, 4.10, .60), (.56, 4.46, .98), (.72, 4.34, 1.42), (.62, 3.86, 1.66), (.44, 3.44, 1.62), (.30, 3.16, 1.48), (.20, 3.00, 1.34), (.12, 2.90, 1.20)]]


def swan(points=SWAN, face=None):
    """La testa in cima al collo, che segue le spalle."""
    return Neck(sway9(points), [0.] * 9, STOOD, HEAD_AFTER if face is None else face)


def sway9(points):
    """La stessa strada con nove punti, per passare da quella di prima."""
    from sculpt_core import curve
    fine = curve(points, 161)
    return list(fine[np.linspace(0, 160, 9).round().astype(int)])


def pulls(far, slack=0.):
    """La destra tira il guinzaglio in fuori."""
    return Hand((-1.02 - .42 * far, 1.92 + .24 * far, .42 + .42 * far), (.80, -.10, -.55), (-.30, .75, .5), (-.8, -.5, -.2), (34, 66), 1., (.55, -.75, .4), 34)


def leaving(points, open_, lean, pull, twist=0., move=(0, 0, 0), ride=True, face=None, **more):
    a = leaning(Act(), lean * .3, lean * .5, lean * .6, lean * .3, 0, twist, move)
    a.neck = Neck(points, sm.RIDE if ride else None, None, face, not ride)
    a.open, a.claws = open_, {}
    a.hands["L"], a.hands["R"] = wide(), pulls(pull)
    a.leash = Cord(TAUT, 1.)
    return change(a, **more)


def split(t):
    """Si ferma di colpo. Il guinzaglio si tende: dall'altra parte c'è qualcosa. Tira. Il collo esce, un collare dopo l'altro, e non
    finisce più. La testa esce di nuca, ferma. Si gira. Ha un collare fra i denti, e ti vede."""
    stop = change(REST, waist=V(-3, 2, 0), chest=V(-4, 3, 0), beasts={k: (0, 0) for k in range(1, 11)})
    hers = Cord([(.02, -.12, .26)], "R", end="hers", slack=0.)
    hung = dict(leash=hers, R=holds(), L=Hand((1.25, 1.55, 1.05), (.35, -.55, .75), (.55, .75, .3), (1, -.2, -.3), (4, 26), 1.3))
    nape = lambda pitch=18, yaw=176: head(pitch, yaw, 0)
    high = leaving(sway9(SWAN), 1., -12, 0, -4, (.03, -.12, .02), False, nape(), **hung)
    still = leaving(sway9(moved(SWAN, (.0, .10, -.04))), 1., -10, 0, -2, (.04, -.20, .05), False, nape(10, 178), **hung)
    still = change(still, L=PROP())
    half = change(still, neck=Neck(sway9(moved(SWAN, (.06, .08, 0))), None, None, head(14, 96, -10), True))
    sees = change(OUT, neck=swan())
    lunge = change(leaning(copy.copy(OUT), 4, 6, 0, -2, 0, 0, (.04, -.16, .25)), neck=Neck(sway9([(.10, 3.50, .62), (.22, 3.86, .96), (.26, 4.02, 1.40), (.14, 3.90, 1.86), (.00, 3.62, 2.10), (-.06, 3.34, 2.10)]), None, None, head(4, -2, -6), True), jaw=14.)
    last = change(OUT, neck=swan())
    keys = [(0, REST, ""), (.10, stop, "stop"), (.95, stop, "even"), (1.08, leaving(sm.ROAD, .18, -3, .25, 3, L=sm.BEHIND()), "soft"), (1.24, leaving(sm.ROAD, .30, -6, .55, 6), "stop"), (1.45, leaving(sm.ROAD, .34, 2, .15, 2), "soft"),
            (1.70, leaving(sm.ROAD, .55, -12, 1.0, 10, (0, .02, -.08)), "fall"), (1.95, leaving(GROWS[0], .65, -4, .6, 6), "soft"), (2.20, leaving(GROWS[0], .75, -11, 1.0, 10, (0, .02, -.06)), "fall"),
            (2.95, leaving(GROWS[1], .90, -8, .9, 6, (.02, -.03, -.02)), "soft"), (3.62, leaving(GROWS[2], 1.05, -12, .9, 2, (.03, -.08, 0), False), "even"),
            (3.95, leaving(GROWS[3], 1.1, -14, .6, -2, (.03, -.12, .02), False, nape(40), leash=hers), "soft"), (4.35, high, "stop"), (4.60, still, "soft"), (5.05, still, "even"),
            (5.40, half, "soft"), (SEES_AT, sees, "stop"), (5.98, sees, "even"), (6.14, lunge, "fall"), (6.34, lunge, "even"), (SPLIT_SECONDS, last, "soft")]
    a = through(t, keys, dict(gut=.02, L=.04, R=.0, neck=.03, lead=.08))
    glances(a, t, 18)
    if t < 1.0:
        a.beasts = {k: (0, 0) for k in a.beasts}
    a.jaw = a.jaw + .9 * shiver(t) * key(t, 4.4, 0, 4.6, 1, 6.2, 1, SPLIT_SECONDS, 0)
    return a


# --- torna a cercare ---------------------------------------------------------------------------
BACK_SECONDS, EMERGE_SECONDS = 2.5, 2.1


def back(t):
    """Non l'ha trovata: rimette la testa nella pancia."""
    looks = change(leaning(copy.copy(OUT), 2, 2, -4, -2, 0, 0, (.02, -.14, .0)), neck=Neck(sway9([(.10, 3.62, .34), (.24, 4.02, .62), (.34, 4.20, 1.06), (.26, 3.90, 1.48), (.12, 3.36, 1.58), (.06, 2.88, 1.42)]), None, None, head(52, 176, 0), True), L=wide())
    gut = Cord(sm.INSIDE, 1.)
    enters = leaving(GROWS[1], 1.15, 4, 0, 0, (0, -.10, .0), True, leash=gut, R=sm.edge())
    deep = leaving(GROWS[0], .7, 8, 0, 0, (0, -.08, .02), True, leash=gut, R=sm.edge())
    shove = change(REST, neck=sm.swallowed(3.), chest=V(6, 0, 0), move=V(0, -.06, 0))
    keys = [(0, change(OUT, neck=swan()), ""), (.55, looks, "soft"), (.85, looks, "even"), (1.05, leaving(GROWS[2], 1.2, 0, 0, 0, (0, -.12, .0), False, leash=Cord([(.02, -.12, .26)], "R", end="hers", slack=.3), R=holds()), "soft"),
            (1.30, enters, "even"), (1.62, deep, "soft"), (1.80, change(REST, neck=sm.swallowed(-1.), L=sm.outside()), "soft"), (1.97, change(REST, neck=sm.swallowed(-1.)), "soft"), (2.12, shove, "fall"), (BACK_SECONDS, REST, "soft")]
    return glances(through(t, keys, dict(neck=0., R=0.)), t, 16)


def emerge(t):
    """La tira fuori di nuovo, in fretta."""
    hers = Cord([(.02, -.12, .26)], "R", end="hers", slack=.1)
    nape = head(20, 172, 0)
    keys = [(0, REST, ""), (.14, leaving(sm.ROAD, .3, 4, .1, 2, L=sm.BEHIND()), "soft"), (.28, leaving(sm.ROAD, .5, 8, .2, 4), "stop"), (.48, leaving(GROWS[0], .8, -8, .8, 8), "fall"), (.72, leaving(GROWS[1], .95, -8, .8, 5), "even"), (.95, leaving(GROWS[2], 1.1, -10, .7, 2, (.03, -.10, 0), False), "even"),
            (1.15, leaving(GROWS[3], 1.1, -12, .4, 0, (.03, -.14, 0), False, nape, leash=hers, R=holds()), "even"), (1.38, leaving(sway9(SWAN), 1., -10, 0, 0, (.04, -.20, .05), False, head(14, 100, -10), leash=hers, R=holds(), L=PROP()), "soft"),
            (1.75, change(OUT, neck=Neck(sway9(moved(SWAN, (0, -.05, .22))), None, None, head(8, -4, -10), True)), "stop"), (EMERGE_SECONDS, change(OUT, neck=swan()), "soft")]
    return glances(through(t, keys, dict(neck=0., R=0., lead=.06)), t, 16)


# --- colpito, a terra --------------------------------------------------------------------------
OUT_HIT_SECONDS = 1.3


def out_hit(t):
    """Il busto va indietro e si porta via il collo; la testa, che pesa, parte dopo, ricade in avanti e dondola. Stringe i denti sul
    collare."""
    hurt = change(leaning(copy.copy(OUT), -3, -6, -14, -8, 5, -12, (-.05, -.16, -.16)), neck=neck([(.10, 3.60, .36), (.12, 4.10, .40), (.04, 4.56, .46), (-.14, 4.86, .66), (-.30, 4.76, .98), (-.34, 4.50, 1.12)], head(-30, -30, 20)), jaw=-5., open=.72, L=FLUNG)
    falls = change(leaning(copy.copy(OUT), 1, 2, -6, -4, 0, 0, (.02, -.20, .0)), neck=neck(moved(SWAN, (.26, -.62, .26)), head(42, 10, -32)), jaw=-5., open=.85, L=FLUNG)
    swings = change(OUT, neck=neck(moved(SWAN, (-.08, .02, -.06)), head(6, -12, -8)), jaw=-2.)
    keys = [(0, OUT, ""), (.22, hurt, "soft"), (.56, falls, "soft"), (.94, swings, "soft"), (OUT_HIT_SECONDS, OUT, "soft")]
    a = through(t, keys, dict(neck=.05, lead=.12))
    a.jaw = a.jaw + 1.5 * shiver(t) * key(t, .1, 0, .2, 1, .7, 0)
    return glances(a, t, 20)


# Il collare caduto a terra: piatto, col suo punto in alto verso di lui.
LOST = V(-.52, .035, 2.18)
FLAT = np.stack([V(1, 0, 0), V(0, 0, -1), V(0, 1, 0)], 1)
GROUND = Ring("world", LOST, FLAT @ turn(0, 0, 24))
WILT = V(.46, .40, 1.85)      # dove giace la testa
LYING = head(8, -18, -82)


# Dove batte la mano che cerca: (istante, x, z, quanto alta). Il collare sta fra -.80 e -.24, da 2.18 a 2.74.
PATS = [(0., -1.25, 1.45, 0.), (.55, -1.30, 2.10, .22), (.75, -1.26, 2.22, 0.), (1.30, -1.00, 1.80, .20), (1.50, -.92, 1.66, 0.), (1.95, -.92, 1.66, 0.), (2.30, -.60, 1.95, .24), (2.48, -.45, 1.72, 0.), (2.95, -.45, 1.72, 0.), (3.40, -1.15, 1.95, .26), (3.60, -1.22, 2.35, 0.), (4.10, -1.22, 2.35, 0.), (4.55, -1.25, 1.80, .14), (4.8, -1.25, 1.45, 0.)]


def sunk(breath=0.):
    """A terra: in ginocchio, la testa caduta di lato, la bocca aperta e vuota."""
    a = sm.kneeling(1., breath)
    a.neck = toward(WILT, LYING)
    a.jaw, a.open, a.claws, a.hers = 16., .55, {}, GROUND
    a.hands["L"], a.hands["R"] = floor(1.15, 1.75, 14), floor(*PATS[0][1:3], -12, s=-1)
    a.leash = Cord([(.02, -.05, .25), ], "R", end="hers", slack=1.2)
    return a


OUT_FALL_AT = .90
OUT_FALL_SECONDS = 2.0


def out_fall(t):
    hurt = change(leaning(copy.copy(OUT), -2, -4, -12, -6, 4, -10, (-.04, -.16, -.14)), neck=neck(moved(SWAN, (-.30, .10, -.36)), head(-16, -30, 20)), jaw=-4., L=FLUNG)
    sags = change(leaning(copy.copy(OUT), 6, 8, 2, 2, -3, 4, (.02, -.12, .0)), neck=neck(moved(SWAN, (.15, -.10, .22)), head(36, 10, -34)))
    knees = change(sm.kneeling(.5), neck=toward((.50, 1.16, 1.85), head(46, -4, -50)), open=.8, claws={}, leash=OUT.leash, L=floor(1.45, 1.55, 15), R=floor(-1.25, 1.35, -12, .5, s=-1), jaw=2.)
    down = sunk()
    bounce = change(down, neck=toward(WILT + V(.03, .12, .02), head(4, -14, -74)))
    keys = [(0, OUT, ""), (.20, hurt, "soft"), (.50, sags, "soft"), (OUT_FALL_AT, knees, "fall"), (1.16, down, "fall"), (1.30, bounce, "stop"), (1.46, down, "fall"), (OUT_FALL_SECONDS, down, "soft")]
    a = through(t, keys, dict(neck=.02, L=.03, gut=.1, lead=.08))
    # il collare gli scappa di bocca quando la testa batte
    leave, land = 1.18, 1.46
    if t < leave:
        a.hers = Ring()
    elif t < land + .5:
        x = (t - leave) / (land - leave)
        hop = V(0, .30 * x * (1 - x) * 2 if x < 1 else .10 * np.sin(np.pi * np.clip((t - land) / .2, 0, 1)), 0)
        a.hers = sm.blend(Ring(), Ring("world", LOST + hop, GROUND.turned), min(x, 1) ** .8)
    a.move = a.move + V(0, -.05 * pulse(t, OUT_FALL_AT + .04, .12), 0)
    return glances(a, t, 14)


OUT_DOWNED_SECONDS = 4.8


def out_downed(t):
    """Una mano cerca il collare a tentoni. Gli passa vicino, e non lo trova."""
    t %= OUT_DOWNED_SECONDS
    a = sunk(.7 * np.sin(2 * np.pi * t / OUT_DOWNED_SECONDS * 2))
    times = [p[0] for p in PATS]
    x, z, up = (key(t, *[v for p in PATS for v in (p[0], p[k])]) for k in (1, 2, 3))
    a.hands["R"] = floor(x, z, 14 * (x + .6), up, s=-1)
    a.jaw = 16 + 2.5 * np.sin(2 * np.pi * t / OUT_DOWNED_SECONDS * 2)
    a.neck = toward(WILT, head(8, -18 + 5 * np.sin(2 * np.pi * t / OUT_DOWNED_SECONDS), -82))
    for k in range(1, len(body.BEASTS) + 1):       # dentro, lo guardano tutti
        a.beasts[k] = 14, -16
    return a


OUT_RISE_SECONDS = 3.0


def out_rise(t):
    """La mano lo trova, lo riporta ai denti, e solo allora si tira su."""
    finds = change(sunk(), R=floor(LOST[0] - .02, LOST[2] - .30, 4, s=-1))
    held = Ring("R", taken=(finds, GROUND))
    takes = change(finds, R=Hand((LOST[0] - .10, .66, LOST[2] - .24), (.10, -.45, .9), (-.1, .9, .4), (-.9, .5, -.3), (30, 50), 1.1, (.55, -.8, .35), 30), hers=held)
    eats = change(sm.kneeling(.7), neck=toward((.18, 1.46, 1.85), head(22, -10, -24)), jaw=10., open=.7, claws={}, leash=OUT.leash,
                  L=floor(1.25, 1.65, 14), R=Hand((-.66, .98, 1.96), (.55, .30, .35), (-.5, .2, .85), (-1, .1, .2), (26, 46), 1.1, (.55, -.8, .35), 30), hers=held)
    eats.leash = finds.leash
    bites = change(eats, hers=Ring(), jaw=0., R=Hand((-.80, .72, 2.05), (.55, .10, .35), (-.5, .2, .85), (-1, .1, .2), (6, 20), 1.1, (.55, -.8, .35), 10))
    half = change(leaning(copy.copy(OUT), 10, 12, 2, 0, 0, 0, (.06, -.28, .06)), neck=neck(moved(SWAN, (.1, -.35, .25)), head(26, -6, -18)), L=floor(1.6, .95, 20))
    half.feet = {"L": Foot(None), "R": KNEEL["R"]}
    keys = [(0, sunk(), ""), (.35, finds, "soft"), (.62, finds, "even"), (.85, takes, "stop"), (1.25, eats, "soft"), (1.38, bites, "fall"), (2.05, half, "soft"), (2.55, change(OUT, neck=neck(moved(SWAN, (-.05, .06, -.05)), head(8, -6, -12))), "soft"), (OUT_RISE_SECONDS, OUT, "soft")]
    a = through(t, keys, dict(neck=.0, L=0., lead=.16))
    for q, t0, t1, lift in (("L", 1.45, 1.90, .05), ("R", 2.02, 2.48, .05)):
        if t0 < t < t1:
            a.feet[q].at = a.feet[q].at + V(0, lift * np.sin(np.pi * (t - t0) / (t1 - t0)), 0)
    return glances(a, t, 14)


# --- cammina, tre appoggi ----------------------------------------------------------------------
def out_walk(t):
    """La testa resta ferma, lei sola: sotto, il resto arranca."""
    u = t / sm.WALK_SECONDS
    a = strides(stood(0, 0), t)
    z, up = sm.pace(u + .62, sm.WALK_WAY, sm.WALK_DUTY)
    a.hands["L"] = floor(1.75, .72 + z, 10, .34 * up, pole=(.9, .3, -.5))
    a.neck = Neck([V(*p) * (1 - w) + (V(*p) + V(0, -.10, .10)) * w for p, w in zip(SWAN, np.linspace(0, 1, 6))], [0., 0., 0., 0., 0., 0.], STOOD, head(14, -6 + 3 * np.sin(2 * np.pi * u), -15), False)
    a.jaw = .6 * np.sin(2 * np.pi * u * 7)
    return glances(a, t, 14, sm.WALK_SECONDS)


# --- i colpi: adesso ci vede -------------------------------------------------------------------
BLOWS = dict(out_grope=(1.28,), out_spew=(1.55, 2.15), out_rummage=(1.62,), out_swallow=(5.20,), out_clasp=(4.72,))


TREE = dict(hips=V(0, .80, -.72), waist=V(0, 1.24, -.84), chest=V(-.03, 2.36, -.82), upper=V(-.08, 2.82, -.56), neck=V(-.06, 3.20, .10))      # le stesse di seeker_bones.py


def collar_of(a):
    """Da dove parte il collo col busto così, e verso dove."""
    at, T, was = TREE["hips"] + a.move, turn(*a.hips), TREE["hips"]
    for name in ("waist", "chest", "upper"):
        at, was = at + T @ (TREE[name] - was), TREE[name]
        T = T @ turn(*getattr(a, name))
    return at + T @ (TREE["neck"] - was), T @ body.NECK_WAY


LEAST, MOST = 2.15, 3.55        # quanto collo sta fuori dal bavero: quello che non serve rientra


def toward(end, face, long=None, arrive=(0, -.85, .45), bow=1.28):
    """Il collo esce dal colletto e porta la testa a quel punto, girata così. Ne esce quanto ne serve: un po' più della strada dritta
    (bow), o long. Mai una lunghezza fissa: vicino alle spalle farebbe un cappio."""
    def made(a):
        base, out_ = collar_of(a)
        t1, e = face @ unit(V(*arrive)), V(*end)
        x = np.linspace(0, 1, 41)[:, None]
        road = lambda k: (2 * x ** 3 - 3 * x ** 2 + 1) * base + (x ** 3 - 2 * x ** 2 + x) * k * out_ + (-2 * x ** 3 + 3 * x ** 2) * e + (x ** 3 - x ** 2) * k * t1
        size = lambda k: np.linalg.norm(np.diff(road(k), axis=0), axis=1).sum()
        goal = long or np.clip(np.linalg.norm(e - base) * bow, LEAST, MOST)
        low, high = .4, 14.
        for _ in range(24):
            mid = (low + high) / 2
            low, high = (mid, high) if size(mid) < goal else (low, mid)
        return Neck(list(road(low)[[4, 8, 13, 18, 23, 28, 33, 37, 40]]), None, None, face, True)
    return made


def stare(at, ahead=(0, 1.75, -.75), roll=0.):
    """La testa davanti a un punto, che lo guarda. ahead: dove sta la testa rispetto a lui."""
    end = V(*at) + V(*ahead)
    way = unit(V(*at) + V(0, .45, 0) - end)
    return toward(end, head(np.degrees(np.arcsin(-way[1])), np.degrees(np.arctan2(way[0], way[2])), roll))


def with_neck(a, look):
    a.neck = look
    return a


def nine(a):
    """La stessa posa, col collo scritto in nove punti fermi nel mondo."""
    return change(a, neck=swan())


HOME = nine(OUT)


def seeing(hips, waist, chest, upper, move, look, side=0., twist=0., **more):
    a = leaning(copy.copy(OUT), hips, waist, chest, upper, side, twist, move)
    return change(with_neck(a, look), **more)


def nine_of(a):
    """Il collo di una posa passato a nove punti, per mescolarlo con gli altri."""
    n = a.neck
    return change(a, neck=Neck(sway9(n.points), [0.] * 9 if n.ride is not None else None, n.ref, n.head, n.free))


# --- il collare di lei, quando la bocca serve ad altro -------------------------------------------
# La destra glielo toglie dai denti prima, e glielo rimette appena finito. Presa da un lato, vicino alla bocca.
FETCH = lambda: Hand((-.80, 2.80, 1.66), (.88, .30, .36), (-.35, .30, .88), (-.9, -.4, .1), (26, 58), 1.1, (.55, -.8, .35), 30)
TAKEN = change(OUT, neck=swan(), R=FETCH(), jaw=9.)
KEPT = Ring("R", taken=(TAKEN, Ring()))
LACE = Cord([(.02, -.12, .26)], "R", end="hers", slack=.8)


def aside(at=(-1.42, 1.72, 1.02)):
    """La destra col collare, in disparte."""
    return Hand(at, (-.10, -.25, .95), (-.55, .75, .2), (-.9, -.1, -.5), (26, 58), 1.1, (.55, -.8, .35), 30)


def freed(a, hand=None, **more):
    """La stessa posa, col collare nella mano destra invece che fra i denti."""
    return change(a, R=aside() if hand is None else hand, hers=KEPT, leash=LACE, **more)


TAKES, TOOK = change(TAKEN, leash=LACE), change(TAKEN, leash=LACE, hers=KEPT)      # le stesse mani: qui il collare passa dai denti alla mano


def fetched(t0, t1):
    """Dal collare fra i denti al collare in mano: due pose uguali, una dopo l'altra."""
    return [(t0, TAKES, "soft"), (t0 + .001, TOOK, "even"), (t1, None, "soft")]


def gulp(t, *moments):
    """Un boccone che va lungo il collo: [(istante, a che punto, quanto grosso)]."""
    return key(t, *[v for m in moments for v in m[:2]]), key(t, *[v for m in moments for v in (m[0], m[2])])


def craned(pitch, y=4.30, z=.45, x=-.04, roll=-6):
    """La testa in alto sopra le spalle, che guarda su."""
    return toward((x, y, z), head(pitch, -4, roll), None)


HOSE = (0, -.30, .95)       # il collo teso dietro alla bocca, come un tubo
BITE = (0, -.45, .90)       # come arriva il collo quando la faccia guarda in giù: da sopra, non da davanti


def reins(at=(-1.05, 1.05, 1.72)):
    """La destra che tiene il guinzaglio, e non segue il busto."""
    return Hand(at, (.62, .10, .75), (-.35, .30, .85), (-.9, .2, -.4), (30, 62), 1.0, (.6, -.7, .4), 30)


# --- Testata: il collo si raccoglie a S come quello di un airone, resta fermo un istante, e la testa parte
NAPE = (0, -.42, .90)       # il collo arriva alla testa da dietro, non da sopra


def coiled(t=0., high=4.16, far=.80, long=2.60, lean=0., roll=-6.):
    """Il collo raccolto a S, la testa alta e vicina alle spalle, che lo fissa."""
    x, _y, z = TARGET
    end = V(.05 + .05 * wave(t, .1), high + .04 * wave(t), far + .02 * wave(t, .3))
    way = unit(V(x, .3, z) - end)
    look = toward(end, head(np.degrees(np.arcsin(-way[1])) - 14, np.degrees(np.arctan2(way[0], way[2])), roll + 5 * wave(t, .2)), long + .05 * wave(t, .15), NAPE)
    return seeing(-4 - lean, -6 - lean, -10 - lean, -4, (.02, -.14, -.14 - .02 * lean), look, L=FLUNG)


def ready_out_grope(t):
    a = coiled(t)
    a.jaw = .5 * (wave(t, 0, 13) + wave(t, .3, 21))
    return glances(a, t, 18)


def out_grope(t):
    x, _y, z = TARGET
    hit = BLOWS["out_grope"][0]
    down = lambda up=0., back=0.: toward((x - .10, .58 + up, z - .10 - back), head(58, 6, -8), None, BITE, 1.10)
    struck = lambda up=0., back=0.: seeing(8, 11, 6, 2, (.06, -.16, .34), down(up, back), L=floor(1.60, 1.40, 14), R=reins())
    flung = seeing(5, 7, 3, 1, (.05, -.15, .24), toward((x - .06, 3.05, 2.72), head(38, 6, -8), None, (0, -.55, .83), 1.14), L=floor(1.60, 1.40, 14), R=reins())
    drags = seeing(5, 7, 1, -2, (.06, -.17, .22), toward((.30, .78, 2.30), head(50, 2, 12), None, BITE, 1.16), L=floor(1.65, 1.25, 14), R=reins((-1.03, 1.35, 1.66)))
    lifts = seeing(1, 2, -4, -5, (.05, -.17, .12), toward((.22, 2.55, 2.05), head(36, 2, 14), None, (0, -.75, .6), 1.30), L=floor(1.72, 1.10, 14), R=reins((-1.02, 1.70, 1.58)))
    keys = [(0, HOME, ""), (.40, coiled(0., 4.20, 1.05, 2.7), "soft"), (.74, coiled(), "soft"), (hit - .34, coiled(0., 4.24, .56, 2.55, 2.), "soft"), (hit - .09, flung, "fall"), (hit, struck(), "even"),
            (hit + .09, struck(.20, .06), "stop"), (hit + .21, struck(.03, .05), "fall"), (hit + .42, struck(.02, .08), "even"), (hit + .80, drags, "soft"), (hit + 1.20, lifts, "soft"), (2.95, HOME, "soft")]
    a = through(t, keys, dict(L=0., neck=.0, lead=.07))
    a.move = a.move + V(0, -.06 * pulse(t, hit + .03, .10), 0)
    return glances(a, t, 20)


# --- Acqua nera: sale dalla pancia lungo il collo
def ready_out_spew(t):
    a = freed(seeing(0, 0, -7, -4, (.02, -.18, .02), toward((.05 * wave(t), 4.22 + .05 * wave(t, .1), 1.08), head(8 + 3 * wave(t, .2), -4, -8), 2.34 + .08 * wave(t, 0, 2), NAPE)), swell=.7 + .3 * wave(t, 0, 2), open=.25, jaw=6 + 4 * wave(t, .1, 2))
    a.gulps = [(.36 + .05 * wave(t, 0, 2), .75 + .15 * wave(t, .2, 2))]
    return glances(a, t, 20)


def out_spew(t):
    """La pancia si strizza e il collo rientra nelle spalle; poi il boccone sale, il collo si tende dietro di lui, e la testa lo butta fuori
    di slancio. Due volte. Alla fine la testa resta appesa."""
    one, two = BLOWS["out_spew"]
    heave = freed(seeing(1, 2, -3, -2, (.02, -.16, .0), toward((.02, 3.70, 1.55), head(26, -4, -8), 2.3)), jaw=4., open=.9, swell=.9)
    squeeze = freed(seeing(5, 11, 5, -1, (.02, -.22, .02), toward((.0, 2.86, 2.06), head(50, 0, -4), None, (0, -.7, .7), 1.2)), open=-.08, swell=-.2, jaw=2.)
    rear = lambda high=5.02, far=.86, swell=.6: freed(seeing(-3, -6, -12, -6, (.02, -.12, -.12), toward((.0, high, far), head(-24, -2, 2), None, HOSE, 1.22), L=FLUNG), open=.1, swell=swell, jaw=8.)
    burst = lambda high=3.90, far=2.86, side=0., jaw=44.: freed(seeing(3, 5, 2, 0, (.02, -.20, .12), toward((side, high, far), head(32, 6 * side, -4), None, HOSE, 1.16)), open=-.05, swell=-.2, jaw=jaw)
    hangs = freed(seeing(3, 5, 0, -3, (.02, -.22, .08), toward((.12, 2.05, 2.15), head(60, 2, 12), None, (0, -.85, .5), 1.3)), jaw=18., open=.5)
    keys = [(0, HOME, "")] + fetched(.34, .62)[:2] + [(.60, heave, "soft"), (.86, squeeze, "fall"), (1.16, rear(), "soft"), (one - .20, rear(5.06, .74), "even"), (one - .05, burst(), "fall"), (one + .07, burst(3.66, 2.94, 0., 48.), "stop"), (one + .16, burst(3.74, 2.86), "soft"),
            (one + .38, rear(4.72, 1.16, .3), "soft"), (two - .05, burst(3.74, 2.94, .10), "fall"), (two + .08, burst(3.44, 3.02, .10, 48.), "stop"), (two + .20, burst(3.52, 2.94, .10), "soft"), (two + .58, hangs, "soft"), (two + .72, hangs, "even"), (two + 1.06, TOOK, "soft"), (two + 1.061, TAKES, "even"), (3.5, HOME, "soft")]
    a = through(t, keys, dict(neck=.0, R=0., gut=0., lead=.07))
    a.gulps = [gulp(t, (.80, .06, 0), (.92, .14, 1.2), (one - .05, .93, 1.6), (one + .03, 1.02, 0)), gulp(t, (one - .02, .06, 0), (one + .08, .14, 1.2), (two - .05, .93, 1.6), (two + .03, 1.02, 0))]
    return glances(a, t, 22)


# --- Rovista: il collo intero gira, e la testa spazza tutta la squadra, in faccia a chi guarda
def swung(angle, far=2.75, high=1.05, twist_=0., lag=0., jaw=10., roll=0.):
    """La testa bassa, a tanti gradi da davanti, rivolta in fuori. lag: di quanto il collo è più indietro di lei."""
    x, z = np.sin(np.radians(angle)), np.cos(np.radians(angle))
    a = leaning(copy.copy(OUT), 16, 18, 2, -12, -9 * x, twist_, (.05, -.20, .28))
    a.upper = V(*a.upper) + V(0, .3 * angle, 0)      # il colletto si volta dalla sua parte
    look = toward((.05 + far * x, high, .55 + far * z), head(-4, angle, roll), None, (-np.sin(np.radians(lag)), -.50, .84), 1.16)
    return freed(change(a, neck=look, L=floor(1.50, .95, 20), open=.8, jaw=jaw), HID())


HID = lambda: Hand((-1.25, 1.30, .05), (-.25, -.45, .85), (-.75, .60, .1), (-.9, .1, -.5), (26, 58), 1.1, (.55, -.8, .35), 30)      # il collare tenuto dietro, al riparo


def ready_out_rummage(t):
    a = swung(-52 + 2.5 * wave(t), 2.5, 2.55 + .05 * wave(t, .2), -19, 0, 12 + 4 * wave(t, 0, 2), 14)
    return glances(a, t, 16)


def out_rummage(t):
    at = BLOWS["out_rummage"][0]
    keys = [(0, HOME, "")] + fetched(.32, 0)[:2] + [(.72, swung(-50, 2.5, 2.3, -18, 0, 6, 10), "soft"), (1.0, swung(-66, 2.95, 1.45, -28, 0, 8, 16), "stop"), (at - .30, swung(-72, 2.95, 1.35, -31, 0, 10, 18), "soft"), (at, swung(4, 2.95, 1.02, 2, 25, 34, -10), "fall"),
            (at + .24, swung(62, 2.95, 1.25, 28, 20, 26, -18), "stop"), (at + .50, swung(70, 2.90, 1.45, 32, 0, 12, -10), "soft"), (at + .95, swung(34, 2.5, 2.5, 12, 0, 6, 0), "soft"), (at + 1.35, TOOK, "soft"), (at + 1.351, TAKES, "even"), (3.6, HOME, "soft")]
    return glances(through(t, keys, dict(L=0., R=0., neck=.0, lead=.08)), t, 16)


# --- Dentro: dalla pancia alla bocca
def ready_out_swallow(t):
    a = seeing(4, 7, 2, 0, (.02, -.12, .38), stare(TARGET, (-.15 + .03 * wave(t), 1.20 + .03 * wave(t, .2), -.72), -16 + 8 * wave(t, .1)), open=1.1, L=Hand((1.45, 1.10 + .05 * wave(t), 1.95), (-.45, -.10, 1), (.55, .8, .1), (1, .1, -.3), [(-8 + 7 * wave(t, .2 * k, 2), 22) for k in range(4)], 1.7, (.95, -.2, .4)))
    a.feet["L"] = Foot(LUNGE[0][3])
    a.prey = Prey("world", TARGET)
    return glances(a, t, 20)


def out_swallow(t):
    """Prima scende a guardarlo da vicino. Lo afferra, e se lo mette nella pancia. Silenzio. Non è lei: gli risale su per il collo,
    e lo sputa dalla bocca."""
    x, _y, z = TARGET
    land = BLOWS["out_swallow"][0]
    spit = land - .34
    there = Prey("world", TARGET)
    near, tilt = stare(TARGET, (-.20, 1.20, -.72), -6), stare(TARGET, (-.12, 1.14, -.66), -34)
    aim = lambda: Hand((x + .75, .95, z - .55), (-.35, -.25, 1), (.4, .9, .1), (1, .1, -.3), (-10, 14), 1.75, (.95, -.3, .3))
    looks = seeing(4, 7, 2, 0, (.02, -.14, .40), near, L=aim(), open=1., prey=there)
    took = seeing(11, 15, 8, 3, (.08, -.16, .70), stare(TARGET, (-.66, 1.78, .22), -24), L=clutch((x + .30, .62, z - .42), (-.35, -.10, 1), (.55, .85, .2)), open=1., prey=there)
    hold = V(.35, 2.05, 1.60)
    lifted = seeing(-2, -2, -8, -6, (.02, -.10, .25), stare(hold - V(0, .45, 0), (-.15, 1.70, .10), -12), L=clutch((.66, 1.95, 1.35), (-.55, .25, .80), (.65, .55, .5), (1, -.25, -.1)), open=1.15, prey=IN_HAND)
    down = lambda far: toward((-.02, 2.95, far + .25), head(58, 178, -30))       # si guarda dentro
    front = seeing(-3, -6, -8, -4, (.0, -.10, .12), down(1.62), L=clutch((.42, 1.86, .78), (-.35, .0, -.94), (.35, .93, -.1), (1, .15, .4)).tied(1.), open=1.25, prey=IN_HAND)
    inside = change(front, L=clutch((.22, 1.86, .22), (-.15, .0, -1), (.20, .97, -.1), (1, .1, .6)).tied(1.), prey=Prey("waist", (-.0, 1.80, -.66)))
    kept = inside.prey
    left = change(front, L=Hand((.66, 1.95, .62), (-.55, .05, -.85), (.55, .8, .1), (1, .1, .3), (6, 24), 1.4).tied(1.), prey=kept, open=1.1)
    cover = lambda: Hand((.62, 2.06, .20), (-1, -.05, -.08), (.10, .25, 1), (.9, .1, .4), [(6, 22)] * 4, 1.0, (.80, -.30, .45)).tied(1.)
    shut = seeing(3, 9, 4, 0, (.0, -.16, -.02), down(1.78), L=cover(), open=-.12, prey=kept)
    gone = Prey("waist", (-.0, 1.80, -.66), size=0.)
    throat = Prey("head", (0, 0, 0), size=0.)
    chokes = change(TAKES, L=cover(), open=-.12, prey=gone)
    pulls_ = change(chokes, hers=KEPT, prey=throat)
    rear = freed(seeing(-4, -8, -15, -7, (.0, -.10, -.20), craned(-60, 5.55, .35), L=cover()), open=-.1, jaw=16., prey=throat)
    spits = freed(seeing(5, 8, 5, 3, (.02, -.20, .18), toward((.20, 4.40, 2.15), head(50, 5, -4), None, HOSE), L=cover()), open=-.05, jaw=48., prey=Prey("head", (0, 0, 0), size=.8))
    keys = [(0, change(HOME, prey=there), ""), (.60, looks, "soft"), (.85, change(looks, neck=tilt), "stop"), (1.15, change(looks, neck=tilt), "even"), (1.32, took, "fall"), (1.46, took, "even"), (1.88, lifted, "stop"), (2.25, front, "soft"), (2.50, inside, "fall"), (2.75, left, "stop"),
            (2.95, shut, "fall"), (3.45, shut, "even"), (3.66, change(shut, neck=toward((-.30, 3.45, 2.05), head(22, -92, -8), None, (0, -.95, .25), 1.6)), "soft"), (3.92, chokes, "soft"), (3.921, pulls_, "even"), (4.20, rear, "soft"), (spit - .16, rear, "even"), (spit, spits, "fall"), (spit + .12, change(spits, prey=Prey("world", TARGET * .6 + V(.10, 2.6, 1.10), size=1.)), "even"), (land, change(spits, prey=there, neck=toward((.20, 4.20, 2.15), head(54, 5, -4), None, HOSE), jaw=26.), "fall"),
            (land + .55, change(TOOK, prey=there), "soft"), (land + .551, change(TAKES, prey=there), "even"), (6.3, change(HOME, prey=there), "soft")]
    a = through(t, keys, dict(L=0., R=0., gut=.03, neck=0.))
    a.gulps = [gulp(t, (3.45, .05, 0), (3.60, .14, 1.4), (4.05, .36, 1.75), (spit - .08, .95, 1.65), (spit + .02, 1.03, 0))]
    if 2.9 < t < 3.75:
        for k in range(1, 8):
            for q in SIDES:
                a.claws["claw%d%s" % (k, q)] = key(t, 2.76 + .030 * k, 1., 2.87 + .030 * k, -.12, 3.75, -.12)
        a.beasts = {k: (0, 22 * np.sign(x_)) for k, (x_, *_r) in enumerate(body.BEASTS, 1)}
    else:
        glances(a, t, 20)
    return steps(a, t, [("L", .20, .58, LUNGE[0][3], .28), home(1.95, 2.35, "L")])


# --- Sei tu?: dalla bocca alla pancia
def looms(high=3.80, jaw=34., roll=0., yaw=0., pitch=48., far=2.62):
    """La testa sopra di lui, con la bocca che si apre."""
    return freed(seeing(8, 12, 6, 2, (.02, -.14, .36), toward((.0, high, far), head(pitch, yaw, roll), None, (0, -.7, .7), 1.35), L=floor(1.65, 1.45, 12)), jaw=jaw, open=.6, prey=Prey("world", UNDER))


def ready_out_clasp(t):
    a = looms(3.66 + .05 * wave(t), 19 + 5 * wave(t, .1), 10 * wave(t, .25))
    return glances(a, t, 20)


def out_clasp(t):
    """Lo guarda da vicino. La mascella si sgancia, e lo inghiotte intero. Scende lungo il collo fino alla pancia, fra gli occhi. Poi
    le costole si aprono, e lo lasciano cadere."""
    land = BLOWS["out_clasp"][0]
    under, throat = Prey("world", UNDER), Prey("head", (0, 0, 0), size=0.)
    belly = lambda size=.75: Prey("waist", (0, 1.80, -.50), size=size)
    face = freed(seeing(7, 11, 5, 2, (.02, -.14, .34), toward((.0, 1.05, 1.52), head(14, 0, -14), None), L=floor(1.65, 1.45, 12)), jaw=3., open=.9, prey=under)
    bites = freed(seeing(9, 14, 8, 2, (.02, -.18, .48), toward((.0, .78, 2.12), head(70, 0, 0), None, (0, -.7, .7), 1.2), L=floor(1.60, 1.60, 12)), jaw=42., open=.5, prey=under)
    shuts = change(bites, jaw=2., prey=throat)
    high = lambda pitch, y, z, **more: freed(seeing(-3, -5, -11, -5, (.02, -.12, -.10), craned(pitch, y, z, roll=0), L=FLUNG), prey=throat, **more)
    tips = high(-62, 5.60, .35, jaw=12., open=-.1)
    down = change(high(-30, 5.0, .75, jaw=2., open=-.12), swell=.1)
    lands = freed(seeing(1, 3, -2, 0, (.02, -.18, .0), toward((-.02, 2.95, 1.70), head(52, 178, -24)), L=PROP()), prey=belly(), open=-.1, swell=1.1, jaw=2.)
    grips = change(lands, swell=.3, prey=belly())
    opens = freed(seeing(8, 15, 8, 2, (.02, -.24, .20), craned(24, 3.62, 2.15), L=PROP()), open=1.35, swell=-.2, prey=Prey("world", (UNDER + V(0, 1.45, .1)) * .5 + V(0, .75, .20)))
    keys = [(0, change(HOME, prey=under), ""), (.34, change(TAKES, prey=under), "soft"), (.341, change(TOOK, prey=under), "even"), (.80, face, "soft"), (1.15, face, "even"), (1.55, looms(), "soft"), (1.80, looms(4.05, 44), "soft"), (2.0, bites, "fall"), (2.08, shuts, "fall"), (2.20, shuts, "even"), (2.42, change(shuts, neck=toward((.0, 3.2, 2.75), head(44, 0, 0), None, (0, -.7, .7), 1.25), **{k: getattr(looms(), k) for k in ("hips", "waist", "chest", "upper", "move")}), "even"), (2.74, tips, "soft"), (3.00, tips, "even"), (3.36, down, "soft"), (3.54, change(lands, neck=toward((-.03, 3.9, 1.45), head(20, -92, -12), None), prey=belly(0.)), "even"), (3.74, lands, "soft"), (4.20, grips, "even"), (4.38, change(grips, neck=toward((-.02, 3.25, 1.75), head(34, -92, -16), None)), "soft"),
            (land - .16, opens, "fall"), (land, change(opens, prey=under, open=1.1), "fall"), (land + .60, change(TOOK, prey=under), "soft"), (land + .601, change(TAKES, prey=under), "even"), (5.9, change(HOME, prey=under), "soft")]
    a = through(t, keys, dict(neck=.0, R=0., L=0., gut=.0))
    a.gulps = [gulp(t, (2.05, 1.0, 0), (2.25, .92, 1.5), (2.66, .86, 1.8), (3.42, .16, 1.75), (3.56, .03, 0))]
    grip = key(t, 3.66, 0, 3.8, 1, 4.25, 1, 4.35, 0)
    a.chest = V(*a.chest) + V(3 * grip * np.sin((t - 3.7) * 9), 0, 0)
    for k in range(1, 8):
        for q in SIDES:
            if grip > 0:
                a.claws["claw%d%s" % (k, q)] = -.10 + .10 * np.sin((t - 3.7) * 9 + k) * grip
    glances(a, t, 20)
    if 3.5 < t < 4.4:       # dentro lo guardano tutti
        a.beasts = {k: (0, -22 * np.sign(x_)) for k, (x_, *_r) in enumerate(body.BEASTS, 1)}
    return a


# --- la fine -----------------------------------------------------------------------------------
DIE_SECONDS = 11.0
DARK_FROM, DARK_TO = 7.2, 9.6        # gli occhi si spengono uno a uno; i suoi per ultimi
WORN = unit(V(.05, .42, -.90))       # dalla parte della nuca: lì si apre
NORMAL = unit(V(-.02, .90, .42))
NORMAL = unit(NORMAL - WORN * (NORMAL @ WORN))
AROUND = np.stack([np.cross(WORN, NORMAL), WORN, NORMAL], 1)


def around(open_=0., off=0.):
    return Ring("neck", WORN * .17 - WORN * off, AROUND, open_, .17)


def die(t):
    """Guarda il collare. Se lo infila al collo, accanto agli altri. Chiude la pancia con le mani. Guarda la medaglietta, non te."""
    def sat(lean=.25, breath=0.):
        a = sm.kneeling(lean, breath)
        a.claws, a.open = {}, 1.
        a.leash = Cord([(.02, -.10, .25)], "R", end="hers", slack=.9)
        a.hands["R"] = Hand((-1.0, 1.15, .75), (.45, -.55, .7), (-.5, .6, .6), (-.9, .1, -.4), (16, 40), 1.1, (.8, -.5, .4), 10)
        return a

    near = lambda pts, h: Neck(sway9(pts), None, None, h, True)
    bow = [(.02, 3.40, .30), (.16, 3.86, .52), (.24, 4.12, .90), (.16, 4.00, 1.34), (.02, 3.56, 1.54), (-.04, 3.16, 1.46)]
    fingers = dict(bends=(28, 48), spread=1.1, thumb=(.55, -.8, .35), close=30)
    first = change(sat(.1), neck=near(bow, head(18, -4, -14)), L=Hand((1.05, 1.6, 1.3), (-.3, .35, .85), (.5, .3, .8), (1, -.3, -.2), (4, 24), 1.3), jaw=0.)
    reach_ = change(first, L=Hand((.52, 2.26, 1.73), (-.75, .25, .25), (.25, .30, .90), (1, -.5, -.1), **fingers))
    hold = Ring("L", taken=(reach_, Ring()))
    takes = change(reach_, hers=hold, jaw=10.)
    gaze = change(sat(.1), neck=near(moved(bow, (-.10, .12, -.18)), head(34, 6, -18)), L=Hand((.66, 2.18, 1.72), (-.70, .45, .25), (.35, .10, .92), (1, -.5, -.1), **fingers), hers=hold, jaw=4.)
    tilt = change(gaze, neck=near(moved(bow, (.06, .06, -.14)), head(36, 4, 16)))
    lift = [(.02, 3.52, .22), (.10, 4.02, .42), (.12, 4.36, .84), (.02, 4.30, 1.30), (-.10, 3.94, 1.54), (-.16, 3.60, 1.50)]
    raised_ = change(sat(.05), neck=near(lift, head(42, 10, -6)), jaw=4.)
    opens = change(raised_, L=Hand((.66, 3.00, 1.34), (-.66, .30, -.55), (.55, .15, .80), (1, -.5, .1), **fingers), R=Hand((-.68, 2.98, 1.30), (.66, .30, -.55), (-.55, .15, .80), (-1, -.5, .1), **fingers), hers=around(62, .30))
    wears = change(raised_, L=Hand((.66, 3.12, 1.00), (-.55, .30, -.72), (.75, .10, .60), (1, -.5, .2), **fingers), R=Hand((-.70, 3.10, .98), (.55, .30, -.72), (-.75, .10, .60), (-1, -.5, .2), **fingers), hers=around(62, .02))
    shut = change(wears, hers=around(0., 0.))
    sees = toward((.92, 3.42, 1.38), head(26, -112, 4))      # di profilo: si vede che guarda la medaglietta
    ribs = lambda open_, lean: change(sat(lean), neck=sees, hers=around(), open=open_, L=Hand((.95 - .42 * (1 - open_), 1.90, .20), (-.85, -.05, -.45), (.45, .25, .85), (1, -.2, .2), (10, 26), 1.2, (.80, -.35, .45)).tied(1.), R=Hand((-.95 + .42 * (1 - open_), 1.74, .20), (.85, .05, -.45), (-.45, .15, .85), (-1, -.3, .2), (10, 26), 1.2, (.80, -.35, .45)).tied(1.))
    closed = ribs(-.05, .45)
    rest_ = change(ribs(-.05, .85), neck=toward((.88, 2.92, 1.60), head(34, -110, 10)))
    keys = [(0, HOME, ""), (1.10, first, "soft"), (1.55, reach_, "soft"), (1.72, takes, "soft"), (2.35, gaze, "soft"), (3.00, gaze, "even"), (3.35, tilt, "soft"), (3.95, tilt, "even"), (4.60, opens, "soft"), (4.95, wears, "soft"), (5.15, shut, "fall"), (5.35, shut, "even"),
            (5.70, change(ribs(1., .15), neck=shut.neck, L=Hand((1.02, 2.45, 1.05), (-.5, -.3, -.3), (.6, .2, .75), (1, -.1, .1), (6, 22), 1.3), R=Hand((-1.02, 2.40, 1.05), (.5, -.3, -.3), (-.6, .2, .75), (-1, -.1, .1), (6, 22), 1.3)), "soft"), (6.15, ribs(1., .2), "soft"), (6.90, ribs(.02, .35), "soft"), (7.10, closed, "stop"), (9.70, closed, "even"), (10.5, rest_, "soft"), (DIE_SECONDS, rest_, "even")]
    a = through(t, keys, dict(neck=.0, L=0., R=0., trunk=0., gut=0., lead=.14))
    for q, s, t0, t1 in (("L", 1, .30, .90), ("R", -1, .45, 1.05)):       # si inginocchia piano, una gamba alla volta
        k = key(t, t0, 0, t1, 1)
        a.feet[q] = Foot(FEET[q] * (1 - k) + KNEEL[q].at * k + V(s * .75, 0, 0) * np.sin(np.pi * k), 0, KNEEL[q].pitch * k, 0, sm.REST_KNEE[q] * (1 - k) + V(*KNEEL[q].knee) * k + V(s * 1.6, 3.2, 0) * np.sin(np.pi * k) if k > 0 else None)
    breath = key(t, 1, 1, 9.5, .0)
    a.chest = V(*a.chest) + V(1.2 * breath * np.sin(t * 2), 0, 0)
    return glances(a, t, 12 * key(t, 7., 1, 8., 0))


CLIPS = dict(out=(out, OUT_SECONDS, True), split=(split, SPLIT_SECONDS, False), back=(back, BACK_SECONDS, False), emerge=(emerge, EMERGE_SECONDS, False), out_hit=(out_hit, OUT_HIT_SECONDS, False), out_fall=(out_fall, OUT_FALL_SECONDS, False), out_downed=(out_downed, OUT_DOWNED_SECONDS, True),
             out_rise=(out_rise, OUT_RISE_SECONDS, False), out_walk=(out_walk, sm.WALK_SECONDS, True), out_grope=(out_grope, 2.95, False), out_spew=(out_spew, 3.5, False), out_rummage=(out_rummage, 3.6, False), out_swallow=(out_swallow, 6.3, False), out_clasp=(out_clasp, 5.9, False), die=(die, DIE_SECONDS, False),
             ready_out_grope=(ready_out_grope, BREATH, True), ready_out_spew=(ready_out_spew, BREATH, True), ready_out_rummage=(ready_out_rummage, BREATH, True), ready_out_swallow=(ready_out_swallow, BREATH, True), ready_out_clasp=(ready_out_clasp, BREATH, True))
