"""I movimenti del Padrone (passo P2), un fotogramma alla volta: ogni funzione riempie un Act (padrone_rig.py) e dice cosa
poggia a terra. In piedi finge di essere un uomo, e lo fa come un cane sulle zampe di dietro. A quattro zampe smette.
Una posa è {osso: (rotazione, spostamento)}."""
import numpy as np

from padrone_rig import FPS, Act, hang, key, turn
from sculpt_core import V

# Quando succede la cosa grossa: li legge anche il gioco, da data/config/padrone_model.tres (lo controlla la vetrina).
SWAP_AT = 2.6           # fine di tear: qui cambia corpo, e comincia land
FALL_AT = dict(up=1.0, down=.8)     # tocca terra
DIE_AT = 9.6            # qui gli occhi si sono spenti
WALK_WAY = dict(up=2.20, down=1.30)     # quanta strada fa un giro del passo, in unità del modello
RUN_WAY = 2.7


def wave(t, times, late=0.):
    """Va e torna, times volte nel giro."""
    return np.sin(2 * np.pi * (t * times - late))


def bump(t, at, wide):
    """Un gesto che sale e torna, una volta nel giro."""
    d = abs((t - at + .5) % 1 - .5) / wide
    return np.cos(min(d, 1) * np.pi / 2) ** 2


def ring(t, speed=12., fade=4.):
    """Un colpo che si smorza."""
    return np.exp(-t * fade) * np.cos(t * speed) if t > 0 else 0.


def shiver(t, seed=0.):
    """Un tremito che non si ripete."""
    return (np.sin(t * 41 + seed) + np.sin(t * 67 + seed * 2.3)) / 2


def rest_up(a, t, share=1.):
    """Come sta in piedi: ondeggia sempre un po', perché su due zampe non ci sa stare."""
    b = np.sin(t * 2.36) * share
    sway = (np.sin(t * .785) + .6 * np.sin(t * 1.57 + 1)) * share
    a.move = a.move + V(.018 * sway, -.012 + .006 * b, .010 * np.sin(t * 1.57) * share)
    a.spine, a.chest = (.6 * b, 0, -.9 * sway), (-1.2 * b, 1.0 * sway, .5 * sway)
    a.neck1, a.neck2, a.head = (.8 * b, 0, .4 * sway), (-.5 * b, 0, .3 * sway), (-1.0 * b, 0, 0)
    a.jaw = 1.6 + 1.6 * b
    for q, late in (("L", 0.), ("R", .5)):
        h = a.hands[q]
        h.arm, h.fore = (-1.0 * np.sin(t * 2.36 - late) * share, 0, .8 * sway * (1 if q == "L" else -1)), (1.2 * np.sin(t * 1.57 - late) * share, 0, 0)
    return a


def rest_down(a, t, share=1.):
    """Come sta a quattro zampe: il fiato corto, la testa che cerca."""
    b, seek = np.sin(t * 4.19) * share, np.sin(t * 1.047) * share
    a.spine, a.chest = (.5 * b, 0, 0), (-.5 * b, 0, 0)
    a.move = a.move + V(0, .008 * b - .01, 0)
    a.neck1, a.neck2, a.head = (1.0 * b, 6 * seek, 0), (2 * share + 1.5 * b, 8 * np.sin(t * 1.047 - .25) * share, 2 * seek), (-2 * share - 2 * b, 8 * np.sin(t * 1.047 - .5) * share, 5 * np.sin(t * 1.047 - .6) * share)
    a.jaw = 2 * b
    return a


def more(*vs):
    """Somma di angoli."""
    return tuple(np.sum([np.asarray(v, float) for v in vs], axis=0))


# --- In piedi ----------------------------------------------------------------------------------
def standing(t):
    """Troppo fermo per essere una persona. Respira dal muso, e ogni tanto la testa scatta di lato e ci resta. 8 secondi."""
    a = rest_up(Act(), t)
    u = t / 8
    look = min(bump(u, .38, .10) + bump(u, .48, .10), 1.)
    chatter = bump(u, .74, .10) * wave(u, 34)
    a.neck1, a.neck2, a.head = more(a.neck1, (0, 5 * look, 0)), more(a.neck2, (0, 6 * look, 0)), more(a.head, (-3 * look, 9 * look, -11 * look))
    a.chatter = 2.2 * chatter
    a.hands["L"].curl, a.hands["R"].curl = 9 * bump(u, .62, .12), 9 * bump(u, .16, .12)
    return a


# I passi di chi non sa stare in piedi: due corti, uno troppo lungo che quasi lo butta giù, tre svelti per rimettersi.
# (zampa, quando si alza, quando poggia, dove poggia): la strada va avanti sempre uguale, WALK_WAY in un giro.
WALK_SECONDS = 4.0
STEPS = [("L", .00, .52, .40), ("R", .62, 1.12, .72), ("L", 1.26, 2.02, 1.50), ("R", 2.10, 2.46, 1.62), ("L", 2.52, 2.92, 1.96), ("R", 3.10, 3.66, 2.36)]


def print_of(q, t):
    """Dove sta la zampa: (avanti, alzata 0-1, quanto è a mezz'aria), rispetto al corpo che va."""
    speed = WALK_WAY["up"] / WALK_SECONDS
    mine = [(up + k * WALK_SECONDS, down + k * WALK_SECONDS, at + k * WALK_WAY["up"]) for k in (-2, -1, 0, 1) for who, up, down, at in STEPS if who == q]
    before = [s for s in mine if s[1] <= t]
    last = before[-1]
    coming = mine[mine.index(last) + 1]
    if t < coming[0]:
        return last[2] - speed * t, 0., 0.
    x = (t - coming[0]) / (coming[1] - coming[0])
    e = x * x * (3 - 2 * x)
    return last[2] + (coming[2] - last[2]) * e - speed * t, np.sin(np.pi * x) ** .8, np.sin(np.pi * x)


def walking(t):
    """Cammina come un cane sulle zampe di dietro. 4 secondi."""
    a = Act()
    late = t / WALK_SECONDS
    lifted = {}
    for q, s in (("L", 1), ("R", -1)):
        z, up, air = print_of(q, t)
        long = 1. if q == "L" and 1.26 < t < 2.02 else 0.
        f = a.feet[q]
        f.at = V(s * (.20 + .02 * air), .06 + (.17 + .10 * long) * up, z - .08)
        f.knee = -.22
        f.lean, f.pitch = 26 * air, 20 * air - 14 * key(t % WALK_SECONDS, 0, 0, 1.75, 0, 1.95, 1, 2.1, 0) * long
        lifted[q] = air
    fall = key(t, 1.45, 0, 1.95, 1, 2.55, .75, 3.1, 0)      # il passo troppo lungo
    side = lifted["R"] - lifted["L"]        # il peso sta sulla zampa a terra
    both = lifted["R"] + lifted["L"]
    lean = key(t, 0, 0, 1.3, 0, 1.8, 1, 2.3, .8, 3.0, -.3, 3.6, 0)
    a.move = V(.085 * side, -.045 + .035 * both - .11 * fall, .04 * wave(late, 3) + .10 * lean)
    a.hips = (4 * lean, 4 * side, -4.5 * side)
    a.spine = (3 + 7 * lean, -2 * side, 5 * side + 2 * wave(late, 1))
    a.chest = (2 + 4 * lean, -5 * side, 3 * side)
    a.neck1, a.neck2, a.head = (-2 - 5 * lean, 3 * side, -2 * side), (-3 * lean, 2 * side, -1.5 * side), (-2 - 8 * lean, 0, -3 * side + 4 * wave(late, 1, .1))
    a.jaw = 3 + 2 * wave(late, 6) + 9 * fall
    for q, s in (("L", 1), ("R", -1)):
        h = a.hands[q]
        swing = -10 * s * side
        # le braccia penzolano; quando sta per cadere si allargano
        h.arm = (swing - 16 * fall, 0, 5 + 3 * wave(late, 3, .2 * s) + (54 if s > 0 else 46) * fall)
        h.fore = (-6 - .6 * swing - 8 * fall, 0, 14 * fall)
        h.hand = (4 * wave(late, 6, .1 * s) + 24 * fall, 0, 26 * fall)
        h.curl = 8 - 20 * fall
    return a


def order(t):
    """Dà l'ordine, come faceva lui. Aspetta. Si guarda attorno. Non arriva nessuno. 6 secondi."""
    a = rest_up(Act(), t, key(t, 0, 1, .5, .3, 5.2, .3, 6, 1))
    up = key(t, .25, 0, 1.0, 1, 4.1, 1, 4.9, 0)
    proud = key(t, .1, 0, .9, 1, 3.4, 1, 4.3, 0)
    droop = key(t, 3.5, 0, 4.4, 1, 5.2, 1, 6.0, 0)
    look = key(t, 1.9, 0, 2.12, 26, 2.65, 26, 2.95, -28, 3.45, -26, 3.8, 0)
    tilt = key(t, 3.75, 0, 3.95, 1, 5.0, 1, 5.35, 0)
    a.move = a.move + V(-.03 * up, .03 * proud - .05 * droop, .05 * up)
    a.spine = more(a.spine, (-4 * proud + 5 * droop, -6 * up, 0))
    a.chest = more(a.chest, (-4 * proud + 5 * droop, 10 * up, 0))
    a.neck1 = more(a.neck1, (-2 * proud + 4 * droop, .25 * look, 3 * tilt))
    a.neck2 = more(a.neck2, (-1 * proud + 2 * droop, .30 * look, 6 * tilt))
    a.head = more(a.head, (2 * proud + 3 * droop, .45 * look - 5 * up * (1 - abs(look) / 28), 17 * tilt))
    a.jaw = a.jaw + 7 * key(t, .9, 0, 1.05, 1, 1.3, 1, 1.5, 0)      # abbaia, senza voce
    a.chatter = 2 * shiver(t) * key(t, 4.0, 0, 4.2, 1, 4.9, 0)
    h = a.hands["R"]
    tired = key(t, 1.4, 0, 4.0, 1)
    h.reach(up, (-.78, 2.72 - .22 * tired + .010 * shiver(t) * up, 1.50), (-1, -.75, -.35), (-.05 + .05 * look / 28, .14 - .55 * tired, 1), (0, 1, .1))
    h.curl, h.tips, h.thumb = -8 * up + 28 * tired * up, -6 * up + 24 * tired * up, 0
    a.hands["L"].fore = more(a.hands["L"].fore, (-10 * up, 0, 0))
    return a


# La mano di sinistra col palmo appoggiato sulla faccia di lui, in cima e in fondo alla carezza: dov'è il polso, da che parte guarda
# il dorso (gradi, 0 = avanti, 90 = di lato), quanto le dita vanno di lato e in avanti, quanto si chiudono dita, punte e pollice.
# Trovate cercando dove palmo e polpastrelli sfiorano la pelle senza entrarci, a ogni istante del gesto.
CARESS = (.255, 4.054, .623, 62.1, .070, .676, 18.2, -6.3, 3.6), (.235, 3.992, .649, 51.1, .264, .652, 20.7, -8.7, -27.5)
BULGE = V(.02, 0, .015)      # a metà strada, dove la faccia è più larga

BEFORE = V(.31, -.056, .49)      # quanto resta staccata mentre si gira: solo dopo si posa
LIFTED = V(.057, .027, .269)      # e quanto si stacca fra una carezza e l'altra


def held(hand, on, pose, s=1, off=(0, 0, 0), pole=(1, -.9, -.2)):
    """Mette la mano così (s = -1: la destra, allo specchio)."""
    x, y, z, turn, out, ahead, curl, tips, thumb = pose
    b = np.radians(turn)
    m = V(s, 1, 1)
    hand.reach(on, (V(x, y, z) + off) * m, V(*pole) * m, V(out, 1, ahead) * m, V(np.sin(b), 0, np.cos(b)) * m)
    hand.curl, hand.tips, hand.thumb, hand.head = curl * on, tips, thumb * on, on


def smoothing(t):
    """Quando pensa di essere solo si liscia la faccia di lui, piano, col palmo. 5 secondi."""
    a = rest_up(Act(), t, key(t, 0, 1, .6, .35, 4.3, .35, 5, 1))
    up, close = key(t, .3, 0, 1.05, 1, 4.05, 1, 4.9, 0), key(t, .95, 0, 1.3, 1, 3.75, 1, 4.1, 0)
    stroke = key(t, 1.25, 0, 2.2, 1, 2.65, 0, 3.7, 1)       # due carezze, dall'alto in basso
    away = key(t, 2.2, 0, 2.4, 1, 2.65, 0)
    lean = key(t, 1.0, 0, 1.8, 1, 3.7, 1, 4.6, 0)
    a.spine = more(a.spine, (2 * lean, 0, -2 * lean))
    a.neck1, a.neck2 = more(a.neck1, (3 * lean, 3 * lean, -4 * lean)), more(a.neck2, (2 * lean, 4 * lean, -5 * lean))
    a.head = more(a.head, (4 * lean, 5 * lean + 3 * stroke * up, -9 * lean))
    a.jaw = a.jaw * (1 - .8 * lean)
    h = a.hands["L"]
    held(h, up, tuple(np.array(CARESS[0]) * (1 - stroke) + np.array(CARESS[1]) * stroke), off=LIFTED * away + BULGE * np.sin(np.pi * stroke) * (1 - away) + BEFORE * (1 - close) + V(.20, 0, .10) * np.sin(np.pi * up))      # sale girando al largo del cappotto
    return a


def struck_up(t):
    """Colpito: si piega all'indietro e quasi perde l'equilibrio. 1,1 secondi."""
    a = rest_up(Act(), t, key(t, 0, 1, .1, 0, .7, 0, 1.1, 1))
    k = key(t, 0, 0, .10, 1, .28, .85, .95, 0)
    back = key(t, .25, 0, .48, 1, 1.05, 0)
    a.move = a.move + V(0, -.07 * k - .03 * back, -.17 * k + .06 * back)
    a.hips, a.spine, a.chest = (-3 * k, 6 * k, 0), more(a.spine, (-8 * k + 8 * back, 5 * k, 2 * k)), more(a.chest, (-7 * k + 7 * back, 6 * k, 0))
    a.neck1, a.neck2, a.head = more(a.neck1, (3 * k - 2 * back, -8 * k, 0)), more(a.neck2, (0, -7 * k, 4 * k)), more(a.head, (-9 * k - 3 * back, -7 * k, 10 * k))
    a.jaw = a.jaw + 12 * k
    for q, s in (("L", 1), ("R", -1)):
        h = a.hands[q]
        h.arm, h.fore, h.hand = more(h.arm, (-24 * k, 0, 26 * k)), more(h.fore, (-22 * k, 0, 6 * k)), (20 * k, 0, 10 * k)
        h.curl = -14 * k + 16 * back
    return a


# A metà strada fra in piedi e seduto la zampa destra si sposta (dove, angoli e ginocchio): se no il ginocchio buca il cappotto.
HALFWAY = V(.05, 0, .08), -.05, -8., -4.


def slumped(a, share, t=0.):
    """A terra, in piedi: è crollato seduto sulle zampe di dietro, le mani davanti, la testa che pende."""
    b = np.sin(t * 2.51)
    a.move = a.move + V(.05, -.82, -.16) * share + V(0, .010 * b, 0) * share
    a.hips = more(a.hips, V(12, 0, 3) * share)
    a.spine = more(a.spine, V(16 + .8 * b, 0, -2) * share)
    a.chest = more(a.chest, V(14 - 1.0 * b, 4, -3) * share)
    a.neck1, a.neck2 = more(a.neck1, V(13, 0, -3) * share), more(a.neck2, V(7 + 1.0 * b, 0, -4) * share)
    a.head = more(a.head, V(-7 + 1.0 * b, -5, -8) * share)
    a.jaw = a.jaw * (1 - share) + (1 + 2 * b) * share
    for q, s in (("L", 1), ("R", -1)):
        f = a.feet[q]
        f.at = V(s * (.22 + .08 * share), .06, -.15 + .13 * share)
        f.lean, f.knee, f.yaw = -55 * share, -.2 * share, 8 * share
    half, f = np.sin(np.pi * share), a.feet["R"]
    f.at, f.knee, f.yaw, f.lean = f.at + HALFWAY[0] * half, f.knee + HALFWAY[1] * half, f.yaw + HALFWAY[2] * half, f.lean + HALFWAY[3] * half
    return a


HANDS_DOWN = {"L": ((.60, .20, .62), (1, .2, -.8), (.25, -.12, 1), (0, 1, .1)), "R": ((-.54, .20, .44), (-1, .2, -.8), (-.30, -.12, 1), (0, 1, .1))}


def falling_up(t):
    """Le zampe cedono, prova a restare in piedi, crolla sulle mani. 1,7 secondi."""
    at = FALL_AT["up"]
    a = rest_up(Act(), t, key(t, 0, 1, .15, 0))
    try_ = key(t, .05, 0, .3, 1, .55, .6, .8, 0)
    down = key(t, .45, 0, at, 1)
    down = down ** 1.6
    hit = ring(t - at, 13, 5)
    slumped(a, down)
    a.move = a.move + V(.05 * try_, -.16 * try_ - .05 * hit, -.10 * try_)
    a.spine = more(a.spine, (-7 * try_ + 5 * hit, 0, 4 * try_))
    a.head = more(a.head, (-8 * try_ + 4 * hit, 8 * try_, 0))
    a.jaw = a.jaw + 9 * try_ + 7 * max(hit, 0)
    for q, s in (("L", 1), ("R", -1)):
        h = a.hands[q]
        h.arm, h.hand = more(h.arm, (-14 * try_, 0, 34 * try_)), (16 * try_, 0, 14 * try_)
        reach = key(t, .50, 0, at - (.04 if s > 0 else 0), 1)
        place, pole, fingers, back = HANDS_DOWN[q]
        h.reach(reach, V(*place) + V(0, .02 * abs(hit), 0) * 0, pole, fingers, back)
        h.curl = -12 * try_
    return a


def downed_up(t):
    """A terra: respira, e la testa pende. Ogni tanto prova ad alzarla. 5 secondi."""
    a = slumped(Act(), 1., t)
    lift = key(t, 2.2, 0, 2.7, 1, 3.1, 1, 3.6, 0)
    a.neck2, a.head = more(a.neck2, (-5 * lift, 0, 0)), more(a.head, (-12 * lift + 1.2 * shiver(t) * lift, 4 * lift, 6 * lift))
    for q in "LR":
        a.hands[q].reach(1., *HANDS_DOWN[q])
    a.hands["L"].curl = 7 * lift
    return a


def rising_up(t):
    """Si rimette in piedi, e si raddrizza troppo. 1,8 secondi."""
    k = 1 - key(t, .25, 0, 1.25, 1)
    a = rest_up(Act(), t, key(t, .9, 0, 1.8, 1))
    slumped(a, k)
    proud = key(t, .9, 0, 1.3, 1, 1.8, 0)
    push = key(t, 0, 0, .25, 1, .6, 0)
    a.move = a.move + V(0, -.05 * push + .03 * proud, .06 * push)
    a.move = a.move + V(0, .03, 0) * bump(t * .5, .33, .12) - V(0, .02, 0) * push
    a.spine, a.chest = more(a.spine, (4 * push - 4 * proud, 0, 0)), more(a.chest, (-4 * proud, 0, 0))
    a.head = more(a.head, (-6 * push + 3 * proud, 0, -8 * proud))
    for q, s in (("L", 1), ("R", -1)):
        h = a.hands[q]
        h.arm = more(h.arm, (-10 * proud, 0, 12 * proud))
        h.reach(1 - key(t, .30 if s > 0 else .42, 0, 1.0 if s > 0 else 1.15, 1), *HANDS_DOWN[q])
    return a


# La faccia che si scolla, nel verso della testa: tirata dal mento, tenuta davanti agli occhi, e dov'è quando cambia corpo.
PULLED, HELD, DROPPED = (V(0, -.03, .16), (-10, 0, 0)), (V(.02, -.80, .54), (-10, 0, 0)), (V(.05, -1.0, .75), (-24, 0, 0))


# Come la prende: i palmi sulle guance, le dita sulla fronte. La faccia è appena storta: ogni mano ha la sua presa.
GRIP = dict(L=(.231, 4.095, .641, 59.7, .086, .662, 16.9, -7.5, -28.5), R=(.216, 4.131, .630, 58.6, -.022, .750, 24.8, -9.1, -13.4))
APART = V(.12, -.20, .16)


def tearing(t):
    """Metà vita: si ferma, afferra la faccia di lui e tira a strappi, dal mento; se la trova in mano, la guarda, e crolla
    a quattro zampe. Finisce dove comincia land. 2,6 secondi."""
    a = rest_up(Act(), t, key(t, 0, 1, .15, 0))
    freeze = key(t, .05, 0, .22, 1, .6, 1, .8, 0)
    grab, close = key(t, .36, 0, .66, 1), key(t, .58, 0, .82, 1)
    tug = key(t, .84, 0, .94, .40, 1.06, .24, 1.17, .70, 1.32, .50, 1.44, 1)
    rip = key(t, 1.44, 0, 1.60, 1)
    strain = key(t, .80, 0, .94, 1, 1.42, 1, 1.52, 0)
    look = key(t, 1.50, 0, 1.70, 1, 1.95, 1, 2.15, 0)
    drop = key(t, 1.98, 0, SWAP_AT, 1) ** 1.5
    loose = key(t, 2.02, 0, 2.18, 1)      # le mani la lasciano
    z = np.sin(t * 25) * strain
    a.move = a.move + V(.02 * z, .04 * freeze - .08 * strain - .30 * drop, -.04 * strain - .30 * drop)
    a.hips = (3 * strain + 16 * drop, 2 * z, 0)
    a.spine = more(a.spine, (-5 * freeze + 6 * strain - 4 * rip * (1 - drop) + 20 * drop, 3 * z, 0))
    a.chest = more(a.chest, (-5 * freeze + 5 * strain - 5 * rip * (1 - drop) + 18 * drop, 3 * z, 0))
    a.neck1, a.neck2 = more(a.neck1, (-3 * freeze + 4 * strain - 3 * drop, 3 * z, 0)), more(a.neck2, (2 * strain - 3 * drop, 3 * z, 0))
    a.head = more(a.head, (-5 * freeze - 6 * strain - 4 * look - 6 * drop, 3 * z, 3 * z + 5 * look))
    a.jaw = 3 + 4 * freeze + 3 * strain + 9 * key(t, 1.44, 0, 1.54, 1, 1.6, 1, 1.8, 0) + 6 * drop
    a.chatter = 2.5 * shiver(t) * max(freeze, strain, look)
    at = PULLED[0] * tug * (1 - rip) + HELD[0] * rip * (1 - loose) + DROPPED[0] * loose
    lean = np.array(PULLED[1]) * tug * (1 - rip) + np.array(HELD[1]) * rip * (1 - loose) + np.array(DROPPED[1]) * loose
    a.peel = at, tuple(lean)
    for q, s in (("L", 1), ("R", -1)):
        h = a.hands[q]
        h.arm = (-18 * freeze * (1 - grab), 0, 10 * freeze)
        away = key(t, 1.98, 0, SWAP_AT, 1)
        # prima si girano davanti alla faccia, poi si chiudono; alla fine la lasciano e vanno a terra
        held(h, grab, GRIP[q], s, APART * (1 - close))
        h.on = "face"
        out = V(s, -.7 + .8 * away, -.2 - .5 * away)
        h.at = h.at * (1 - away) + V(s * .50, .80, .98) * away + V(s * .30, 0, .45) * np.sin(np.pi * away)
        h.pole = np.asarray(h.pole) * (1 - away) + out * away
        h.head = grab * (1 - key(t, 1.98, 0, 2.2, 1))
        h.next = away, (s * .1, -.35, 1), (0, 1, .3)
        h.curl = 12 * freeze * (1 - grab) + h.curl * (1 - away) - 10 * away
        h.thumb = h.thumb * (1 - away)
        f = a.feet[q]
        f.lean, f.knee = -14 * drop, -.1 * drop
    return a


# --- A quattro zampe ---------------------------------------------------------------------------
REST_HANDS = {"L": V(.455, .20, .63), "R": V(-.455, .20, .63)}
FLAT = ((.10, -.10, 1), (0, 1, 0))      # dita e dorso di una mano che poggia, a sinistra


def paw(a, q, at, k=1., bend=0., pole=(.35, .05, -1)):
    """Una mano a terra (o alzata, con bend: le dita cascano)."""
    s = 1 if q == "L" else -1
    b = np.radians(bend)
    f = V(s * .10, -.10 * np.cos(b) - np.sin(b), np.cos(b))
    a.hands[q].reach(k, at, V(*pole) * V(s, 1, 1), f, V(0, np.cos(b), np.sin(b)))


def all_fours(a, moved=None):
    """Le mani ferme dove poggiano."""
    for q in "LR":
        paw(a, q, REST_HANDS[q] + (V(0, 0, 0) if moved is None else moved[q]))
    return a


def crawling(t):
    """Fiuta e cerca, la bocca non si chiude mai, la faccia di lui dondola in ritardo. 6 secondi."""
    a = all_fours(rest_down(Act(), t))
    snap = bump(t / 6, .60, .05)
    a.head, a.jaw = more(a.head, (-4 * snap, 0, 0)), a.jaw + 5 * snap
    return a


def landing(t):
    """Tocca terra con le mani, si scrolla di dosso il cappotto, alza la testa e ringhia: ha smesso di fingere. 3,8 secondi."""
    a = Act()
    start = 1 - key(t, 0, 0, .16, 1)
    hit = ring(t - .14, 13, 5)
    shk = key(t, .62, 0, .78, 1, 1.45, 1, 1.75, 0)
    z = np.sin(t * 25)
    rear = key(t, 1.75, 0, 2.15, 1, 3.0, 1, 3.6, 0)
    crouch = key(t, .05, 0, .2, 1, .55, 1, .9, .35, 1.6, .5, 2.1, 0)
    calm = key(t, 3.1, 0, 3.8, 1)
    rest_down(a, t - 3.8, calm)
    a.move = a.move + V(.05 * z * shk, -.10 * start - .17 * crouch - .06 * hit + .03 * rear, .20 * start - .10 * crouch - .06 * rear)
    a.hips = (-17 * start + 4 * crouch, 0, 9 * z * shk)
    a.spine = more(a.spine, (-14 * start + 2 * crouch - 3 * rear, 3 * z * shk, 8 * np.sin(t * 25 - .5) * shk))
    a.chest = more(a.chest, (-8 * start + 3 * crouch - 5 * rear, 4 * z * shk, 7 * np.sin(t * 25 - .9) * shk))
    a.neck1 = more(a.neck1, (26 * start + 14 * crouch - 8 * rear, 9 * np.sin(t * 25 - 1.2) * shk, 6 * z * shk))
    a.neck2 = more(a.neck2, (50 * start + 8 * crouch - 6 * rear, 11 * np.sin(t * 25 - 1.5) * shk, 8 * z * shk))
    a.head = more(a.head, (-8 * crouch - 3 * rear, 12 * np.sin(t * 25 - 1.9) * shk + 1.2 * shiver(t) * rear, 20 * np.sin(t * 25 - 1.7) * shk))
    a.jaw = a.jaw - 4 * crouch * (1 - shk) + 4 * shk + 13 * rear
    a.part = 6 * rear
    a.chatter = 1.5 * shiver(t) * rear
    for q, s in (("L", 1), ("R", -1)):
        air = start
        paw(a, q, REST_HANDS[q] + V(s * .05 * crouch * (1 - key(t, .6, 0, .8, 1)), .66 * air, .22 * air), bend=20 * air)
        a.hands[q].curl = -6 * rear
    return a


# Le zampe di dietro in corsa e al passo: quanto larghe, dove stanno in media, quanto si alzano, garretto, ginocchio in fuori; e
# quanto sta basso il corpo. Trovati cercando quelli che non bucano il cappotto.
RUN_LEGS = (.20, -.94, .26, 25, -.35, -.11)
WALK_LEGS = (.35, -.94, .13, 40, -.30, -.03)


def prowling(t):
    """Il passo a quattro zampe, basso, con le scapole che salgono. 1,6 secondi."""
    a = Act()
    u = t / 1.6
    for (q, off), s in zip((("L", 0.), ("R", .5)), (1, -1)):
        z, up, air = pace(u + off, WALK_WAY["down"], .64)
        wide, middle, lift, lean, knee, tall = WALK_LEGS
        a.feet[q].at, a.feet[q].lean, a.feet[q].pitch, a.feet[q].knee = V(s * wide, .06 + lift * up, z + middle), lean * air, 26 * air, knee
        z, up, air = pace(u + off + .27, WALK_WAY["down"], .64)
        paw(a, q, V(s * .44, .20 + .26 * up, z * .96 + .60), bend=58 * air)
        a.hands[q].curl = 16 * air
    a.move = V(.03 * wave(u, 1, .1), tall + .02 * wave(u, 2), 0)
    a.hips, a.spine = (2, 4 * wave(u, 1, .05), 3 * wave(u, 1, .1)), (0, -3 * wave(u, 1), -2 * wave(u, 1, .1))
    a.chest = (3, -4 * wave(u, 1, .1), -4 * wave(u, 1, .3))
    a.neck1, a.neck2 = (12 + 2 * wave(u, 2), 3 * wave(u, 1), 0), (6 + 2 * wave(u, 2, .1), 3 * wave(u, 1, .1), 0)
    a.head = (-15 - 3 * wave(u, 2, .2), -2 * wave(u, 1), 3 * wave(u, 1))
    a.jaw = -2 + 2 * wave(u, 2, .2)
    return a


def pace(u, way, duty):
    """Una zampa in un'andatura che si ripete: (avanti rispetto al centro, alzata, quanto è a mezz'aria)."""
    u %= 1
    reach = way * duty
    if u < duty:
        return reach / 2 - way * u, 0., 0.
    x = (u - duty) / (1 - duty)
    # parte e arriva alla velocità della terra, così il piede non si ferma mai di colpo
    slope = -way * (1 - duty)
    h = (2 * x ** 3 - 3 * x ** 2 + 1) * -reach / 2 + (x ** 3 - 2 * x ** 2 + x) * slope + (-2 * x ** 3 + 3 * x ** 2) * reach / 2 + (x ** 3 - x ** 2) * slope
    return h, np.sin(np.pi * x) ** .8, np.sin(np.pi * x)


RUN_SECONDS = .60


def running(t):
    """Il galoppo: si raccoglie, si stende. Così sì che sa correre. 0,6 secondi."""
    a = Act()
    u = t / RUN_SECONDS
    duty = .30
    stretch = wave(u, 1, .22)       # 1 tutto disteso, -1 tutto raccolto
    for q, s, off in (("L", 1, .50), ("R", -1, .42)):
        z, up, air = pace(u + off, RUN_WAY, duty)
        wide, middle, lift, lean, knee, tall = RUN_LEGS
        a.feet[q].at, a.feet[q].lean, a.feet[q].pitch, a.feet[q].knee = V(s * wide, .06 + lift * up, z + middle), lean * air, 46 * air, knee
    for q, s, off in (("L", 1, .02), ("R", -1, .12)):
        z, up, air = pace(u + off, RUN_WAY, duty)
        paw(a, q, V(s * .38, .20 + .46 * up, z + .70), bend=78 * air)
        a.hands[q].curl = 22 * air
    a.move = V(0, tall + .10 * wave(u, 1, .35), .05 * wave(u, 1))
    a.hips = (9 * wave(u, 1, .60) - 1, 0, 1.5 * wave(u, 1))
    a.spine, a.chest = (-7 * stretch + 2, 0, 0), (-7 * stretch + 4, 0, -2 * wave(u, 1))
    a.neck1, a.neck2 = (16 + 6 * stretch, 0, 0), (9 + 5 * wave(u, 1, .3), 0, 0)
    a.head = (-22 - 6 * wave(u, 1, .35), 0, 2 * wave(u, 1))
    a.jaw = 3 + 4 * wave(u, 1, .4)
    a.part = 3
    return a


def struck_down(t):
    """Colpito a quattro zampe: la testa vola di lato, si acquatta, torna su. 0,9 secondi."""
    a = rest_down(Act(), t, key(t, 0, 1, .1, 0, .55, 0, .9, 1))
    k = key(t, 0, 0, .09, 1, .24, .9, .75, 0)
    low = key(t, .05, 0, .2, 1, .4, 1, .85, 0)
    a.move = a.move + V(0, -.13 * low, -.16 * k)
    a.spine, a.chest = more(a.spine, (0, 3 * k, 3 * k)), more(a.chest, (3 * low, 6 * k, 4 * k))
    a.neck1, a.neck2, a.head = more(a.neck1, (6 * low, 15 * k, 0)), more(a.neck2, (0, 14 * k, 6 * k)), more(a.head, (4 * low, 12 * k, 16 * k))
    a.jaw = a.jaw + 7 * k
    return all_fours(a)


# La faccia di lui, nella posa della fine: dove la mano la prende, dove la prova sul muso, dove la posa. (posto, angoli)
HUNG, WORN, LAID = (V(.40, 1.86, 1.46), (0, 14, 0)), (V(.06, 2.31, 2.09), (-18, 5, 1)), (V(.42, .20, 1.98), (-62, -8, 6))

# Come la tiene la mano: il polso rispetto alla faccia, dita, dorso.
GRASP = (.577, -.116, -.17, V(-.884, .208, .447), V(.50, -.722, -.267))


def sprawled(a, share, t=0.):
    """A terra a quattro zampe: steso sulla pancia, il collo a terra girato dall'altra parte, per non guardare la faccia di lui."""
    b = np.sin(t * 2.51)
    a.move = a.move + V(0, -.79, -.10) * share + V(0, .012 * b, 0) * share
    a.hips, a.spine = more(a.hips, V(4, 0, 5) * share), more(a.spine, V(5 + .8 * b, 0, -2) * share)
    a.chest = more(a.chest, V(5 - .8 * b, -3, -2) * share)
    a.neck1, a.neck2 = more(a.neck1, V(13, -22, 0) * share), more(a.neck2, V(20, -20, -4) * share)
    a.head = more(a.head, V(4 + 1.5 * b, -14, -10) * share)
    a.jaw = a.jaw * (1 - share) + (-9 + 1.5 * b) * share
    rest = V(.05, 2.09, 1.60)
    a.face = (share, rest * (1 - share) + LAID[0] * share, tuple(np.array(LAID[1]) * share))       # la faccia finisce a terra, dall'altra parte
    for q, s in (("L", 1), ("R", -1)):
        f = a.feet[q]
        f.at = V(s * (.25 + .15 * share), .06, -.78 + .25 * share)
        f.lean, f.knee, f.yaw = -50 * share, -.03 * share, 17 * share
    return a


STRETCHED = {"L": V(.90, .20, 1.22), "R": V(-.98, .20, .78)}


def falling_down(t):
    """Le mani scivolano in avanti e cade sulla pancia. 1,4 secondi."""
    at = FALL_AT["down"]
    a = rest_down(Act(), t, key(t, 0, 1, .15, 0))
    up = key(t, 0, 0, .25, 1, .5, 0)
    down = key(t, .25, 0, at, 1) ** 1.5
    hit = ring(t - at, 13, 5)
    sprawled(a, down)
    a.move = a.move + V(0, .05 * up - .04 * hit, -.05 * up)
    a.neck1, a.head = more(a.neck1, (-10 * up + 4 * hit, 0, 0)), more(a.head, (-12 * up + 8 * hit, 0, 0))
    a.jaw = a.jaw + 9 * up + 6 * max(hit, 0)
    for q, s in (("L", 1), ("R", -1)):
        k = key(t, .22 if s > 0 else .34, 0, at, 1)
        paw(a, q, REST_HANDS[q] * (1 - k) + STRETCHED[q] * k + V(0, .10 * np.sin(np.pi * k), 0), pole=(1 * k + .35 * (1 - k), .05 + .5 * k, -1))
    return a


def downed_down(t):
    """Steso: respira forte, e non si volta. 5 secondi."""
    a = sprawled(Act(), 1., t)
    for q in "LR":
        paw(a, q, STRETCHED[q], pole=(1, .55, -1))
    a.hands["R"].curl = 9 * bump(t / 5, .5, .12)
    return a


def rising_down(t):
    """Si tira su dalle zampe di dietro, poi dalle mani. 1,5 secondi."""
    k = 1 - key(t, .15, 0, 1.0, 1)
    a = rest_down(Act(), t, key(t, .8, 0, 1.5, 1))
    sprawled(a, k)
    push = key(t, .1, 0, .5, 1, 1.0, 0)
    a.hips = more(a.hips, (10 * push, 0, 0))
    a.neck1 = more(a.neck1, (-14 * push, 0, 0))
    a.head = more(a.head, (0, 8 * push, 0))
    for q, s in (("L", 1), ("R", -1)):
        g = key(t, .45 if s > 0 else .70, 0, .80 if s > 0 else 1.05, 1)
        paw(a, q, STRETCHED[q] * (1 - g) + REST_HANDS[q] * g + V(0, .16 * np.sin(np.pi * g), 0), bend=40 * np.sin(np.pi * g), pole=(.35 * g + 1 * (1 - g), .05 + .5 * (1 - g), -1))
    return a


def dying(t):
    """La fine: prova a rimettersi la faccia di lui, due volte. Non ci riesce. La posa davanti a te, si accuccia lì accanto,
    e aspetta un ordine. Gli occhi si spengono da soli."""
    a = rest_down(Act(), t, key(t, 0, 1, .6, .15))
    sit = key(t, .1, 0, 1.2, 1)                     # le zampe di dietro cedono: seduto come un cane
    bow = key(t, .9, 0, 2.2, 1, 3.0, 1, 3.35, .55, 3.7, .6, 4.5, 1.05, 5.0, 1.05, 5.4, .8, 6.2, .8, 7.2, 0)      # la testa va dentro la faccia
    lie = key(t, 5.7, 0, 7.3, 1)                    # si accuccia
    slip = key(t, 3.0, 0, 3.2, 1, 3.5, 1, 4.1, 0) + key(t, 5.0, 0, 5.2, 1, 5.9, 0)
    push = shiver(t) * key(t, 4.4, 0, 4.6, 1, 4.95, 1, 5.05, 0)     # la seconda volta spinge
    ask = key(t, 7.9, 0, 8.6, 1)
    b = np.sin(t * 2.1) * (1 - key(t, 8.6, 0, 9.5, 1))
    a.move = a.move + V(0, -.37 * sit - .42 * lie, -.10 * sit)
    a.hips = more(a.hips, (-16 * sit + 20 * lie, 0, 0))
    a.spine, a.chest = more(a.spine, (-2 * sit + 5 * lie + .8 * b, 0, 0)), more(a.chest, (9 * bow + 8 * lie - .8 * b, 0, 0))
    a.neck1 = more(a.neck1, (23 * bow + 24 * lie, -4 * lie, 0))
    a.neck2 = more(a.neck2, (35 * bow + 24 * lie, -8 * lie, 0))
    a.head = more(a.head, (18 * bow - 54 * lie + 4 * ask + 1.5 * push, 6 * slip + 6 * lie + 2 * push, 7 * slip + 13 * ask + 2 * push))
    a.jaw = a.jaw * (1 - lie) - 9 * bow * (1 - lie) - 12 * lie + 3 * slip
    for q, s in (("L", 1), ("R", -1)):
        f = a.feet[q]
        f.at = V(s * (.25 + .11 * sit + .04 * lie), .06, -.78 + .38 * sit - .13 * lie)
        f.lean, f.knee, f.yaw = -31 * sit - 19 * lie, -.16 * sit + .13 * lie, 11 * sit + 6 * lie
    # la destra regge il peso e poi si stende
    k = key(t, 5.9, 0, 7.2, 1)
    paw(a, "R", REST_HANDS["R"] * (1 - k) + V(-.95, .20, .95) * k + V(0, .10 * np.sin(np.pi * k), 0), pole=(.35 + .65 * lie, .05 + .45 * lie, -1))
    # la sinistra prende la faccia, la prova, la perde, la riprova, la posa
    hold = key(t, 1.55, 0, 1.85, 1, 3.45, 1, 3.7, 0) + key(t, 3.85, 0, 4.1, 1)
    up = key(t, 1.85, 0, 2.65, 1) * (1 - np.clip((t - 3.05) / .38, 0, 1) ** 2) + key(t, 4.08, 0, 4.55, 1) * (1 - np.clip((t - 5.02) / .38, 0, 1) ** 2)
    down = key(t, 5.75, 0, 7.1, 1)
    # gira attorno al muso, dalla parte della mano; quando scivola cade dalla stessa parte
    round_ = V(.62, .04, .62) * np.sin(np.pi * up)
    at = HUNG[0] * (1 - up) * (1 - down) + WORN[0] * up + LAID[0] * down + round_ + V(.22, 0, .10) * np.sin(np.pi * down) + V(.012, .012, 0) * push
    # scivola in avanti, giù dal muso
    off = np.sin(np.pi * np.clip((t - 3.05) / .38, 0, 1)) + np.sin(np.pi * np.clip((t - 5.02) / .38, 0, 1)) + .35 * np.sin(np.pi * np.clip((t - 4.08) / .47, 0, 1))
    at = at + V(.12, .10, .36) * off + V(.26, 0, 0) * key(t, 5.75, 0, 6.4, 1, 7.1, 0)
    lean = np.array(HUNG[1]) * (1 - up) * (1 - down) + np.array(WORN[1]) * up + np.array(LAID[1]) * down
    a.face = (hold, at, tuple(lean))
    go = key(t, 1.0, 0, 1.6, 1, 6.9, 1, 7.6, 0)
    open_ = key(t, 2.95, 0, 3.1, 1, 3.6, 1, 3.95, 0) + key(t, 4.95, 0, 5.08, 1, 5.35, 1, 5.6, 0)
    # quando la porta attorno al muso la spinge da dietro; quando gli scivola, la mano resta dov'era
    follow = key(t, 1.85, 0, 2.65, 1, 3.45, 1, 3.85, 0) + key(t, 4.08, 0, 4.55, 1, 5.35, 1, 5.7, 0)
    turned = np.sin(np.pi * follow) * (1. if t < 2.7 or 4.0 < t < 4.6 else 0.)
    kept = at if turned > 0 or t > 5.7 or t < 1.85 else HUNG[0] * (1 - follow) + WORN[0] * follow
    grip = kept + V(GRASP[0] + .10 * open_, GRASP[1], GRASP[2]) * (1 - turned) + V(.12, -.12, -.52) * turned + V(.10, .06, -.06) * np.sin(np.pi * down)
    rest = REST_HANDS["L"] * (1 - lie) + V(.88, .20, 1.45) * lie
    flat = V(.10, -.10, 1) * (1 - go) + GRASP[3] * go * (1 - down) + V(-.45, -.25, .85) * go * down
    back = V(0, 1, 0) * (1 - go) + GRASP[4] * go * (1 - down) + V(.35, .9, .1) * go * down
    a.hands["L"].reach(1., rest * (1 - go) + grip * go + V(.12, .10, 0) * np.sin(np.pi * go), (1, -.35 + .8 * lie, -.8), flat, back)
    a.hands["L"].next = turned, (-.35, .10, 1), (.9, .25, .1)
    a.hands["L"].curl = -5 * hold * go - 12 * open_
    return a


# Nome: (come, quanto dura, si ripete, cosa poggia e a che velocità va la terra, vento)
CLIPS = dict(
    up=dict(idle=(standing, 8., True), walk=(walking, WALK_SECONDS, True), order=(order, 6., False), smooth=(smoothing, 5., False), hit=(struck_up, 1.1, False),
            fall=(falling_up, 1.7, False), downed=(downed_up, 5., True), rise=(rising_up, 1.8, False), tear=(tearing, SWAP_AT, False)),
    down=dict(idle=(crawling, 6., True), land=(landing, 3.8, False), walk=(prowling, 1.6, True), run=(running, RUN_SECONDS, True), hit=(struck_down, .9, False),
              fall=(falling_down, 1.4, False), downed=(downed_down, 5., True), rise=(rising_down, 1.5, False), die=(dying, DIE_AT, False)),
)
WIND = dict(run=14., walk=2.)


def GROUNDED(pose, name):
    """Chi poggia a terra e quando: [(osso, (da, a, a che velocità va la terra))]. Lo legge il controllo."""
    seconds = CLIPS[pose][name][1]
    if name == "walk" and pose == "up":
        speed, out = WALK_WAY["up"] / WALK_SECONDS, []
        for q in "LR":
            mine = [s for s in STEPS if s[0] == q]
            out += [("foot" + q, (a[2], b[1], speed)) for a, b in zip(mine, mine[1:])] + [("foot" + q, (0, mine[0][1], speed)), ("foot" + q, (mine[-1][2], seconds, speed))]
        return out
    if name[:4] in ("slam", "swee", "snap"):      # si butta sul bersaglio: stacca da terra
        return []
    if name == "run" and pose == "up":
        from padrone_strikes import RUSH_SECONDS, RUSH_WAY
        return [("foot" + q, (max((k - off) * seconds, 0), min((k + .40 - off) * seconds, seconds), RUSH_WAY / RUSH_SECONDS)) for q, off in (("L", 0.), ("R", .5)) for k in (0, 1, 2) if (k - off) * seconds < seconds]
    if name in ("walk", "run"):
        way, duty = (WALK_WAY["down"], .64) if name == "walk" else (RUN_WAY, .30)
        offs = dict(footL=0., footR=.5, handL=.27, handR=.77) if name == "walk" else dict(footL=.50, footR=.42, handL=.02, handR=.12)
        share = dict(handL=.96, handR=.96) if name == "walk" else {}
        out = []
        for bone, off in offs.items():
            for k in (0, 1, 2):
                a, b = (k - off) * seconds, (k + duty - off) * seconds
                out.append((bone, (max(a, 0), min(b, seconds), way / seconds * share.get(bone, 1.))))
        return out
    feet = ["footL", "footR"] if pose == "up" or name not in ("land",) else ["footL", "footR"]
    if name in ("fall", "rise", "die", "downed"):
        return [(b, (0, seconds, 0)) for b in feet + ["handL", "handR"]] if name == "downed" else []
    if pose == "up":
        return [(b, (0, seconds, 0)) for b in feet]
    if name[:10] in ("ready_slam", "ready_swee"):      # la zampa che colpirà è già alzata
        return [(b, (0, seconds, 0)) for b in feet + ([] if name[6:10] == "slam" else ["hand" + ("R" if name[-1] == "L" else "L")])]
    return [(b, (.8 if name == "land" else 0, seconds, 0)) for b in feet + ["handL", "handR"]]


def make(rig, only=None):
    """{nome: (pose, si ripete)}, e quanto piedi e mani mancano dove devono stare: {nome: (di quanto, a che secondo)}."""
    out, short = {}, {}
    for name, (way, seconds, loop) in CLIPS[rig.pose].items():
        if only and name not in only:
            continue
        n = int(round(seconds * FPS))
        acts = [way(k / FPS) for k in range(n + 1)]
        solved = [rig.solve(a) for a in acts]
        poses = [p for p, _ in solved]
        worst = int(np.argmax([m for _, m in solved]))
        short[name] = solved[worst][1], worst / FPS
        out[name] = hang(rig, poses, loop, WIND.get(name, 0.), lambda k, bone: acts[k].face[0] if bone == "face" and acts[k].face else 0.), loop
        if loop:        # l'ultimo fotogramma è il primo
            out[name][0][-1] = out[name][0][0]
    return out, short


def pose(**bones):
    return {name: (turn(*value[:3]), V(*value[3:]) if len(value) == 6 else V(0, 0, 0)) for name, value in bones.items()}


def trial(**bones):
    return [pose(**bones)], False
# Pose forti, mai giocate così: se la stoffa regge qui, regge nei movimenti.
TRIALS = dict(
    up=dict(
        turns=trial(neck1=(0, 10, 0), neck2=(0, 12, 0), head=(0, 14, -10), jawL=(8, 0, 0), jawR=(8, 0, 0)),
        bows=trial(spine=(8, 0, 0), chest=(8, 0, 0), neck1=(6, 0, 0), neck2=(4, 0, 0), jawL=(-6, 0, 0), jawR=(-6, 0, 0)),
        reaches=trial(chest=(6, -8, 0), armL=(-55, 0, 0), foreL=(-35, 0, 0), handL=(-15, 0, 0), fingersL=(0, 0, 15), armR=(-15, 0, -8), foreR=(-50, 0, 0)),
        strides=trial(thighL=(-14, 0, 0), shinL=(10, 0, 0), hockL=(-6, 0, 0), thighR=(10, 0, 0), shinR=(6, 0, 0), flapFL=(-14, 0, 0), flapSL=(-4, 0, 0), flapSR=(8, 0, 0), flapB=(9, 0, 0), flapFR=(10, 0, 0)),
    ),
    down=dict(
        turns=trial(neck1=(0, 14, 0), neck2=(0, 14, 0), head=(0, 12, 8), face=(0, 10, 0)),
        shuts=trial(neck1=(6, -10, 0), neck2=(6, -12, 0), head=(-10, -10, 0), jawL=(-14, 0, 0), jawR=(-14, 0, 0)),
        steps=trial(armL=(-28, 0, 0), foreL=(16, 0, 0), handL=(12, 0, 0), armR=(20, 0, 0), foreR=(-14, 0, 0), thighL=(12, 0, 0), thighR=(-14, 0, 0), shinR=(10, 0, 0), flapSL=(0, 0, 9), flapSR=(-14, 0, -8), flapFR=(-16, 0, -10), flapFL=(0, 0, 9)),
    ),
)
