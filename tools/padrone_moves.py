"""I movimenti del Padrone (passo P2), un fotogramma alla volta: ogni funzione riempie un Act (padrone_rig.py) e dice cosa
poggia a terra. In piedi finge di essere un uomo, e lo fa come un cane sulle zampe di dietro. A quattro zampe smette.
Una posa è {osso: (rotazione, spostamento)}."""
import numpy as np

from padrone_proportions import HEAD
from padrone_rig import FPS, Act, hang, key, turn
from sculpt_core import V

# Quando succede la cosa grossa: li legge anche il gioco, da data/config/padrone_model.tres (lo controlla la vetrina).
SWAP_AT = 2.6           # fine di tear: qui cambia corpo, e comincia land
FALL_AT = dict(up=1.0, down=.8)     # tocca terra
DIE_AT = 9.6            # qui gli occhi si sono spenti
WALK_WAY = dict(up=2.40, down=2.30)     # quanta strada fa un giro del passo, in unità del modello
RUN_WAY = 4.6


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


# Dove poggiano piedi e mani da fermo (le proporzioni sono in padrone_proportions.py), e quanto sta su una mano di piatto.
FEET_UP, FEET_DOWN, FLOORED = V(.38, .09, -.38), V(.52, .15, -1.72), .37
REST_HANDS = {"L": V(.86, FLOORED, .85), "R": V(-.86, FLOORED, .85)}
BOTH = (("L", 1), ("R", -1))
# La testa com'era scolpita e dov'è adesso: le mani prese sulla faccia sono misurate sulla scultura.
HEAD_WAS, HEAD_NOW = V(0, 4.10, .23), V(0, 4.52, 1.42)


def rest_up(a, t, share=1.):
    """Come sta in piedi: storto, le braccia che penzolano, la testa troppo pesante che se lo porta dietro."""
    b, sway = np.sin(t * 1.571) * share, np.sin(t * .785) * share
    late = np.sin(t * .785 - .6) * share
    a.move = a.move + V(.045 * sway, -.03 - .20 * share + .018 * b, .012 * np.sin(t * 1.571 + .7) * share)
    a.hips, a.spine, a.chest = (0, 1.0 * sway, -.8 * sway), (1.2 + 2 * share + .8 * b, 0, 1.4 * share - 1.0 * sway), (1.0 + 5 * share - 1.5 * b, 1.2 * sway, 2.0 * share + .5 * sway)
    a.neck1, a.neck2, a.head = (4 * share + 1.0 * b, 0, -1.5 * share + .8 * late), (3 * share + 1.0 * np.sin(t * 1.571 - .5) * share, 0, -1.5 * share + 1.0 * late), (-8 * share - 1.4 * np.sin(t * 1.571 - .9) * share, 0, -4 * share + 1.2 * late)
    a.jaw = 1.8 + 1.5 * b
    for q, s in BOTH:
        h = a.hands[q]
        h.arm, h.fore = (1.6 * np.sin(t * .785 - .8 - .3 * s) * share, 0, 1.0 * late * s), (-1.5 * share + 1.8 * np.sin(t * .785 - 1.3 - .3 * s) * share, 0, 0)
    return a


def rest_down(a, t, share=1.):
    """Come sta a quattro zampe: il fiato che gli alza la schiena, il collo che non sta mai fermo del tutto."""
    b, slow = np.sin(t * 2.094) * share, np.sin(t * 1.047) * share
    a.move = a.move + V(.03 * slow, .018 * b - .02, 0)
    a.hips, a.spine, a.chest = (0, 0, .8 * slow), (.9 * b, 0, -.6 * slow), (-.9 * b, 0, -.8 * slow)
    a.neck1, a.neck2 = (1.2 * b, 0, 1.0 * slow), (1.5 * share + 1.4 * np.sin(t * 2.094 - .5) * share, 0, 1.5 * np.sin(t * 1.047 - .5) * share)
    a.head = (-1.5 * share - 2.0 * np.sin(t * 2.094 - .9) * share, 0, 3.5 * np.sin(t * 1.047 - .9) * share)
    a.jaw = 1 + 2 * b
    return a


def more(*vs):
    """Somma di angoli."""
    return tuple(np.sum([np.asarray(v, float) for v in vs], axis=0))


def flat(h, k, at, s, out=.25, pole=(1, .25, -.8)):
    """Una mano di piatto a terra in at (k: quanto ci è già)."""
    h.reach(k, at, V(*pole) * V(s, 1, 1), (s * out, -.12, 1), (0, 1, .1))


# --- In piedi ----------------------------------------------------------------------------------
def standing(t):
    """Fermo. Fissa, e ogni tanto la testa si inclina di scatto e ci resta, come chi non capisce cosa sta guardando. 8 secondi."""
    a = rest_up(Act(), t)
    u = t % 8
    tilt = key(u, 1.9, 0, 2.05, .8, 2.6, 1, 4.6, 1, 4.72, -.55, 6.9, -.6, 7.7, 0)
    chatter = key(u, 5.2, 0, 5.4, 1, 6.1, 1, 6.4, 0)
    a.neck1, a.neck2, a.head = more(a.neck1, (0, 0, 2 * tilt)), more(a.neck2, (1.5 * abs(tilt), 0, 5 * tilt)), more(a.head, (-2 * abs(tilt), 0, 15 * tilt))
    a.chatter = 2.2 * np.sin(t * 2 * np.pi * 5) * chatter
    for q, at in (("L", .62), ("R", .20)):
        a.hands[q].curl = 14 * bump(u / 8, at, .10)
    return a


# Il passo in piedi: quanto dura un giro (due passi) e per quanto una zampa resta a terra.
WALK_SECONDS, WALK_DUTY = 2.4, .64


def walking(t):
    """Il passo di chi ha troppa testa: alza la zampa come un trampoliere, si lascia cadere in avanti, e la testa resta ferma a
    guardare mentre il corpo le va sotto. 2,4 secondi."""
    a = Act()
    u = t / WALK_SECONDS
    side = wave(u, 1, .07)      # il peso: + sulla sinistra
    drop = wave(u, 2, .10)      # si abbassa a ogni appoggio
    for (q, s), off in zip(BOTH, (0., .5)):
        z, up, air = pace(u + off, WALK_WAY["up"], WALK_DUTY)
        f = a.feet[q]
        f.at, f.lean, f.pitch, f.knee = V(s * .34, FEET_UP[1] + .55 * up, z - .30), 34 * air, 34 * air, -.22
        h = a.hands[q]
        swing = wave(u + off, 1, .30)
        h.arm, h.fore, h.hand = (-12 * swing - 4, 0, 3), (-8 - 7 * wave(u + off, 1, .42), 0, 0), (7 * wave(u + off, 1, .52), 0, 0)
        h.curl = 8 + 6 * swing
    a.move = V(.11 * side, -.20 - .07 * drop, .03 * wave(u, 2, .3))
    a.hips, a.spine, a.chest = (5, 5 * side, -4 * side), (6 + 1.5 * drop, -4 * side, 4.5 * side), (5 + 1.5 * wave(u, 2, .2), -5 * side, 2.5 * side)
    a.neck1, a.neck2 = (-3 - 1.5 * drop, 2 * side, -1.5 * side), (-4 - 1.5 * wave(u, 2, .2), 1 * side, -1 * side)
    a.head = (-7 - 2 * wave(u, 2, .25), 1 * side, -4 + 3 * wave(u, 1, .2))
    a.jaw = 3 + 1.5 * wave(u, 2, .3)
    return a


def order(t):
    """Dà l'ordine, come faceva lui: il braccio lunghissimo si alza e indica. Aspetta. Nessuno arriva, e la mano cala piano. 6 secondi."""
    a = rest_up(Act(), t, key(t, 0, 1, .5, .85, 5.2, .85, 6, 1))
    up = key(t, .3, 0, 1.25, 1, 4.2, 1, 5.4, 0)
    jab = ring(t - 1.25, 11, 5)
    tired = key(t, 1.8, 0, 4.2, 1)
    tilt = key(t, 2.6, 0, 2.75, 1, 4.9, 1, 5.6, 0)
    a.move = a.move + V(-.06 * up, -.05 * up, .10 * up)
    a.spine, a.chest = more(a.spine, (2 * up, -4 * up, 2 * up)), more(a.chest, (2 * up, 9 * up, 3 * up))
    a.neck1, a.neck2 = more(a.neck1, (0, -3 * up, 2 * tilt)), more(a.neck2, (0, -3 * up, 4 * tilt))
    a.head = more(a.head, (0, 0, 16 * tilt))
    a.jaw = a.jaw + 9 * key(t, 1.0, 0, 1.2, 1, 1.45, 1, 1.75, 0)      # abbaia, senza voce
    a.chatter = 2 * shiver(t) * key(t, 3.4, 0, 3.7, 1, 4.6, 0)
    h = a.hands["R"]
    h.reach(up, (-.62, 4.10 - .75 * tired + .06 * jab, 3.10 - .10 * tired), (-1, -.55, -.35), (.08, .10 - .85 * tired, 1), (0, 1, .1))
    h.curl, h.tips = 24 * tired * up - 6 * up, 26 * tired * up - 4 * up
    return a


# La mano di sinistra col palmo appoggiato sulla faccia di lui, in cima e in fondo alla carezza: dov'è il polso, da che parte guarda
# il dorso (gradi, 0 = avanti, 90 = di lato), quanto le dita vanno di lato e in avanti, quanto si chiudono dita, punte e pollice.
# Trovate cercando dove palmo e polpastrelli sfiorano la pelle senza entrarci, a ogni istante del gesto. Misure della scultura.
CARESS = (.266, 4.079, .651, 58.7, .109, .761, 18.4, -.3, 8.8), (.246, 4.017, .677, 47.7, .303, .737, 20.9, -2.7, -22.3)
BULGE = V(.02, 0, .015)      # a metà strada, dove la faccia è più larga
BEFORE = V(.31, -.056, .49)      # quanto resta staccata mentre si gira: solo dopo si posa
LIFTED = V(.057, .027, .269)      # e quanto si stacca fra una carezza e l'altra


def held(hand, on, pose, s=1, off=(0, 0, 0), pole=(1, -.35, -.3)):
    """Mette la mano così (s = -1: la destra, allo specchio)."""
    x, y, z, turn, out, ahead, curl, tips, thumb = pose
    b = np.radians(turn)
    m = V(s, 1, 1)
    hand.reach(on, HEAD_NOW + ((V(x, y, z) + off) * m - HEAD_WAS) * HEAD, V(*pole) * m, V(out, 1, ahead) * m, V(np.sin(b), 0, np.cos(b)) * m)
    hand.curl, hand.tips, hand.thumb, hand.head = curl * on, tips, thumb * on, on


def smoothing(t):
    """Si liscia la faccia di lui, piano, col palmo. 5 secondi."""
    a = rest_up(Act(), t, key(t, 0, 1, .6, .85, 4.3, .85, 5, 1))
    up, close = key(t, .2, 0, 1.15, 1, 3.95, 1, 5.0, 0), key(t, 1.0, 0, 1.4, 1, 3.7, 1, 4.05, 0)
    stroke = key(t, 1.35, 0, 2.25, 1, 2.65, 0, 3.65, 1)       # due carezze, dall'alto in basso
    away = key(t, 2.25, 0, 2.42, 1, 2.65, 0)
    lean = key(t, 1.0, 0, 1.8, 1, 3.7, 1, 4.6, 0)
    a.spine = more(a.spine, (2 * lean, 0, -2 * lean))
    a.neck1, a.neck2 = more(a.neck1, (3 * lean, 3 * lean, -3 * lean)), more(a.neck2, (3 * lean, 3 * lean, -4 * lean))
    a.head = more(a.head, (4 * lean, 5 * lean + 3 * stroke * up, -10 * lean))
    a.jaw = a.jaw * (1 - .8 * lean)
    h = a.hands["L"]
    held(h, up, tuple(np.array(CARESS[0]) * (1 - stroke) + np.array(CARESS[1]) * stroke), off=LIFTED * away + BULGE * np.sin(np.pi * stroke) * (1 - away) + BEFORE * (1 - close) + V(.30, 0, .10) * np.sin(np.pi * up))      # sale girando al largo del cappotto
    return a


def struck_up(t):
    """Colpito: la testa parte di lato e il corpo le va dietro; una zampa arretra per reggerlo. 1,1 secondi."""
    a = rest_up(Act(), t, key(t, 0, 1, .1, 0, .7, 0, 1.1, 1))
    k = key(t, 0, 0, .08, 1, .26, .9, .95, 0)
    late = key(t, .04, 0, .17, 1, .36, .8, 1.02, 0)
    low = key(t, .08, 0, .26, 1, .45, .9, 1.05, 0)
    a.move = a.move + V(-.10 * k, -.28 * low, -.42 * k)
    a.hips, a.spine, a.chest = (-3 * k, 7 * k, 2 * k), more(a.spine, (-8 * k + 6 * low, 6 * k, 4 * k)), more(a.chest, (-8 * k + 6 * low, 8 * k, 5 * k))
    a.neck1, a.neck2, a.head = more(a.neck1, (5 * k, 4 * late, 5 * late)), more(a.neck2, (6 * k, 6 * late, 8 * late)), more(a.head, (-6 * late, 8 * late, 20 * late))
    a.jaw = a.jaw + 13 * k
    a.chatter = 2 * shiver(t) * key(t, .3, 0, .4, 1, .8, 0)
    f = a.feet["R"]
    back = key(t, .05, 0, .24, 1, .68, 1, 1.0, 0)
    f.at, f.lean = FEET_UP * V(-1, 1, 1) + V(-.05 * back, .20 * (bump(t, .15, .12) + bump(t, .84, .17)), -.62 * back), 14 * back
    for q, s in BOTH:
        h = a.hands[q]
        h.arm, h.fore, h.hand = more(h.arm, (-13 * late, 0, 9 * late)), more(h.fore, (-20 * late, 0, 0)), (14 * late, 0, 0)
        h.curl = 18 * late
    return a


# A terra, in piedi: dove sono i piedi e le mani quando è crollato in ginocchio.
KNEELING, HANDS_DOWN = V(.49, .09, -.78), {"L": V(1.02, FLOORED + .04, 1.55), "R": V(-.94, FLOORED + .04, 1.20)}


def slumped(a, share, t=0.):
    """A terra: in ginocchio, il peso sulle mani, la testa che lo tira giù."""
    b = np.sin(t * 2.513)
    a.move = a.move + V(.05, -1.54, -.05) * share + V(0, .020 * b, 0) * share
    a.hips, a.spine, a.chest = more(a.hips, V(12, 0, 3) * share), more(a.spine, V(17 + 1.0 * b, 0, -2) * share), more(a.chest, V(15 - 1.2 * b, 4, -3) * share)
    a.neck1, a.neck2 = more(a.neck1, V(4, 0, -3) * share), more(a.neck2, V(-6 + 1.0 * b, 0, -4) * share)
    a.head = more(a.head, V(-27 + 1.2 * b, -5, -12) * share)
    a.jaw = a.jaw * (1 - share) + (2 + 2 * b) * share
    for q, s in BOTH:
        f = a.feet[q]
        f.at = (FEET_UP * (1 - share) + KNEELING * share) * V(s, 1, 1) + V(0, .10 * np.sin(np.pi * share), 0)
        f.lean, f.knee, f.yaw = -20 * share, .10 * share - .15 * np.sin(np.pi * share), 2 * share
    return a


def falling_up(t):
    """La testa gli cade in avanti, le ginocchia cedono, crolla sulle mani; la testa arriva per ultima. 1,7 secondi."""
    at = FALL_AT["up"]
    a = rest_up(Act(), t, key(t, 0, 1, .15, 0))
    try_ = key(t, .02, 0, .22, 1, .50, .5, .75, 0)
    down = key(t, .30, 0, at, 1) ** 1.8
    hit = ring(t - at, 11, 4.5)
    nod = key(t, at - .06, 0, at + .14, 1, at + .55, 0)
    slumped(a, down)
    a.move = a.move + V(.10 * try_, -.22 * try_ - .10 * hit, -.16 * try_)
    a.spine, a.chest = more(a.spine, (-6 * try_ + 5 * hit, 0, 5 * try_)), more(a.chest, (4 * hit, 0, 0))
    a.neck2 = more(a.neck2, (5 * nod, 0, 0))
    a.head = more(a.head, (-6 * try_ + 11 * nod, 0, 14 * try_))
    a.jaw = a.jaw + 9 * try_ + 9 * nod
    for q, s in BOTH:
        h = a.hands[q]
        late = 0 if s > 0 else .06
        flat(h, key(t, .34 + late, 0, at - .04 + late, 1), HANDS_DOWN[q] + V(s * .25, .35, .25) * np.sin(np.pi * key(t, .34, 0, at, 1)), s)
        h.curl = 16 * try_ - 10 * hit
    return a


def downed_up(t):
    """A terra: respira, e la testa pende. Ogni tanto prova ad alzarla. 5 secondi."""
    a = slumped(Act(), 1., t)
    lift = key(t, 2.2, 0, 2.7, 1, 3.1, 1, 3.6, 0)
    a.neck2, a.head = more(a.neck2, (-5 * lift, 0, 0)), more(a.head, (-9 * lift + 1.4 * shiver(t) * lift, 4 * lift, 8 * lift))
    for q, s in BOTH:
        flat(a.hands[q], 1., HANDS_DOWN[q], s)
    a.hands["L"].curl = 7 * lift
    return a


def rising_up(t):
    """Si rimette in piedi spingendo con le braccia; la testa si stacca da terra per ultima. 1,8 secondi."""
    k = 1 - key(t, .22, 0, 1.30, 1)
    a = rest_up(Act(), t, key(t, .9, 0, 1.8, 1))
    slumped(a, k)
    push = key(t, 0, 0, .25, 1, .65, 0)
    late = key(t, .45, 0, .95, 1, 1.65, 0)      # la testa resta giù mentre la schiena sale
    a.move = a.move + V(0, -.08 * push, .10 * push)
    a.spine, a.chest = more(a.spine, (4 * push + 6 * late, 0, 3 * late)), more(a.chest, (5 * late, 0, 0))
    a.neck1, a.neck2 = more(a.neck1, (6 * late, 0, 0)), more(a.neck2, (8 * late, 0, 0))
    a.head = more(a.head, (-4 * push + 6 * late, 0, -9 * late))
    a.jaw = a.jaw + 6 * push
    for q, s in BOTH:
        late_ = 0 if s > 0 else .14
        flat(a.hands[q], 1 - key(t, .50 + late_, 0, 1.25 + late_, 1), HANDS_DOWN[q], s)
    return a


# La faccia che si scolla, nel verso della testa: tirata dal mento, tenuta davanti agli occhi, e dov'è quando cambia corpo.
PULLED, HELD, DROPPED = (V(0, -.045, .24), (-10, 0, 0)), (V(.03, -1.05, .85), (-10, 0, 0)), (V(.06, -1.45, .95), (-24, 0, 0))
# Come la prende: i palmi sulle guance, le dita sulla fronte. La faccia è appena storta: ogni mano ha la sua presa.
GRIP = dict(L=(.254, 4.114, .694, 52.7, .124, .746, 16.5, -10.1, -26.9), R=(.239, 4.150, .683, 51.6, .016, .834, 24.4, -11.7, -11.8))
APART = V(.12, -.20, .16)
# Dove sono le mani quando comincia land.
CAUGHT = V(.86, 1.30, 1.45)


def tearing(t):
    """Metà vita: si ferma, afferra la faccia di lui e tira a strappi, dal mento; se la trova in mano, la guarda, e crolla
    a quattro zampe. Finisce dove comincia land. 2,6 secondi."""
    a = rest_up(Act(), t, key(t, 0, 1, .15, 0))
    freeze = key(t, .05, 0, .22, 1, .6, 1, .8, 0)
    grab, close = key(t, .30, 0, .66, 1), key(t, .58, 0, .82, 1)
    tug = key(t, .84, 0, .94, .40, 1.06, .24, 1.17, .70, 1.32, .50, 1.44, 1)
    rip = key(t, 1.44, 0, 1.60, 1)
    strain = key(t, .80, 0, .94, 1, 1.42, 1, 1.52, 0)
    look = key(t, 1.50, 0, 1.70, 1, 1.95, 1, 2.15, 0)
    drop = key(t, 1.96, 0, SWAP_AT, 1) ** 1.6
    loose = key(t, 2.02, 0, 2.18, 1)      # le mani la lasciano
    z = np.sin(t * 25) * strain
    a.move = a.move + V(.03 * z, .04 * freeze - .16 * strain - .42 * drop, -.06 * strain - .27 * drop)
    a.hips = (3 * strain + 13 * drop, 2 * z, 0)
    a.spine = more(a.spine, (-4 * freeze + 7 * strain - 4 * rip * (1 - drop) + 18 * drop, 3 * z, 0))
    a.chest = more(a.chest, (-4 * freeze + 6 * strain - 5 * rip * (1 - drop) + 16 * drop, 3 * z, 0))
    a.neck1, a.neck2 = more(a.neck1, (-3 * freeze + 4 * strain - 6 * drop, 3 * z, 0)), more(a.neck2, (2 * strain - 8 * drop, 3 * z, 0))
    a.head = more(a.head, (-5 * freeze - 6 * strain - 2 * look - 16 * drop, 3 * z, 3 * z + 6 * look))
    a.jaw = 3 + 4 * freeze + 3 * strain + 9 * key(t, 1.44, 0, 1.54, 1, 1.6, 1, 1.8, 0) + 6 * drop
    a.chatter = 2.5 * shiver(t) * max(freeze, strain, look)
    at = PULLED[0] * tug * (1 - rip) + HELD[0] * rip * (1 - loose) + DROPPED[0] * loose
    lean = np.array(PULLED[1]) * tug * (1 - rip) + np.array(HELD[1]) * rip * (1 - loose) + np.array(DROPPED[1]) * loose
    a.peel = at, tuple(lean)
    for q, s in BOTH:
        h = a.hands[q]
        h.arm = (-10 * freeze * (1 - grab), 0, 6 * freeze)
        away = key(t, 1.98, 0, SWAP_AT, 1)
        # prima si girano davanti alla faccia, poi si chiudono; alla fine la lasciano e vanno a terra
        held(h, grab, GRIP[q], s, APART * (1 - close) + V(.30, 0, .12) * np.sin(np.pi * grab))
        h.on = "face"
        out = V(s, -.35 + .5 * away, -.3 - .4 * away)
        h.at = h.at * (1 - away) + CAUGHT * V(s, 1, 1) * away + V(s * .45, 0, .55) * np.sin(np.pi * away)
        h.pole = np.asarray(h.pole) * (1 - away) + out * away
        h.head = grab * (1 - key(t, 1.98, 0, 2.2, 1))
        h.next = away, (s * .1, -.35, 1), (0, 1, .3)
        h.curl = 12 * freeze * (1 - grab) + h.curl * (1 - away) - 10 * away
        h.thumb = h.thumb * (1 - away)
        f = a.feet[q]
        f.lean, f.knee = -10 * drop, -.1 * drop
    return a


# --- A quattro zampe ---------------------------------------------------------------------------
def paw(a, q, at, k=1., bend=0., pole=(.55, .10, -1)):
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
    """Fissa e respira, il peso che passa da una spalla all'altra; la bocca gli scatta da sola. 6 secondi."""
    a = all_fours(rest_down(Act(), t))
    snap, tilt = bump(t / 6, .60, .05), key(t % 6, .8, 0, .95, 1, 2.6, 1, 3.1, 0)
    a.neck2, a.head = more(a.neck2, (0, 0, 5 * tilt)), more(a.head, (-4 * snap, 0, 13 * tilt))
    a.jaw = a.jaw + 9 * snap - 2 * bump(t / 6, .65, .03)
    a.chatter = 1.2 * np.sin(t * 2 * np.pi * 7) * key(t % 6, 4.4, 0, 4.6, 1, 5.2, 1, 5.5, 0)
    return a


def landing(t):
    """Piomba sulle mani e resta giù, gonfiando la schiena. Poi il collo gli si raddrizza a scatti, un pezzo alla volta, finché ti
    trova; e ti urla addosso. Ha smesso di fingere. 3,8 secondi."""
    a = Act()
    start = 1 - key(t, 0, 0, .14, 1)
    hit = ring(t - .12, 11, 4.5)
    low = key(t, .02, 0, .18, 1, .95, 1, 1.75, 0)
    up = key(t, .92, 0, 1.0, .34, 1.18, .30, 1.26, .68, 1.46, .64, 1.56, 1)      # tre scatti
    roar = key(t, 1.62, 0, 1.88, 1, 2.75, .9, 3.3, 0)
    calm = key(t, 3.0, 0, 3.8, 1)
    heave = np.sin(t * 9) * low * (1 - start)
    rest_down(a, t - 3.8, calm)
    a.move = a.move + V(0, -.38 * start - .52 * low - .10 * hit - .10 * roar + .03 * heave, .26 * start - .14 * low + .16 * roar)
    a.hips = (-7 * start + 3 * low - 2 * roar, 0, 0)
    a.spine = more(a.spine, (-5 * start + 5 * low + 2 * heave - 2 * roar, 0, 0))
    a.chest = more(a.chest, (-3 * start + 5 * low + 2 * heave + 3 * roar, 0, 0))
    hang_ = (1 - start) * (1 - up) * (1 - calm)
    a.neck1 = more(a.neck1, (6 * start + 5 * hang_ + 3 * roar, 3 * shiver(t, 1) * hang_, 0))
    a.neck2 = more(a.neck2, (14 * start + 5 * hang_ - 3 * roar, 0, 7 * np.sin(up * 9.4) * (1 - calm)))
    a.head = more(a.head, (4 * start + -13 * hang_ - 9 * roar + 1.6 * shiver(t) * roar, 0, 22 * np.sin(up * 9.4) * (1 - roar) + 4 * roar))
    a.jaw = a.jaw + 5 * start + 3 * hang_ + 19 * roar
    a.part = 7 * roar
    a.chatter = 2.0 * shiver(t) * roar
    for q, s in BOTH:
        paw(a, q, REST_HANDS[q] + V(s * .16 * low, .93 * start, .60 * start), bend=20 * start)
        a.hands[q].curl = 12 * roar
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


# Il passo a quattro zampe: quanto dura, per quanto una zampa resta a terra, quanto dopo quella dietro parte quella davanti.
PROWL_SECONDS, PROWL_DUTY, PROWL_LATE = 1.8, .66, .27


def prowling(t):
    """Il passo da caccia: basso, le spalle che salgono una alla volta sopra la schiena, la testa ferma. 1,8 secondi."""
    a = Act()
    u = t / PROWL_SECONDS
    for (q, s), off in zip(BOTH, (0., .5)):
        z, up, air = pace(u + off, WALK_WAY["down"], PROWL_DUTY)
        f = a.feet[q]
        f.at, f.lean, f.pitch, f.knee = V(s * .50, FEET_DOWN[1] + .30 * up, z - 1.66), 26 * air, 26 * air, -.30
        z, up, air = pace(u + off + PROWL_LATE, WALK_WAY["down"], PROWL_DUTY)
        paw(a, q, V(s * .74, FLOORED + .42 * up, z + .82), bend=42 * air)
        a.hands[q].curl = 16 * air
    a.move = V(.05 * wave(u, 1, .1), -.30 + .03 * wave(u, 2), 0)
    a.hips, a.spine = (2, 5 * wave(u, 1, .05), 4 * wave(u, 1, .1)), (1, -4 * wave(u, 1), -3 * wave(u, 1, .1))
    a.chest = (3, -4 * wave(u, 1, .1), -6 * wave(u, 1, .3))
    a.neck1, a.neck2 = (7 + 2 * wave(u, 2), 3 * wave(u, 1), 3 * wave(u, 1, .3)), (4 + 2 * wave(u, 2, .1), 2 * wave(u, 1, .1), 2 * wave(u, 1, .3))
    a.head = (-12 - 3 * wave(u, 2, .2), -1 * wave(u, 1), 3 * wave(u, 1))
    a.jaw = 1 + 2 * wave(u, 2, .2)
    return a


RUN_SECONDS, RUN_DUTY = 19 / 30, .30


def running(t):
    """Il galoppo: si raccoglie, si stende. Così sì che sa correre. 0,63 secondi."""
    a = Act()
    u = t / RUN_SECONDS
    stretch = wave(u, 1, .22)       # 1 tutto disteso, -1 tutto raccolto
    for (q, s), off in zip(BOTH, (.50, .42)):
        z, up, air = pace(u + off, RUN_WAY, RUN_DUTY)
        f = a.feet[q]
        f.at, f.lean, f.pitch, f.knee = V(s * .36, FEET_DOWN[1] + .52 * up, z - 1.80), 24 * air, 46 * air, -.35
    for (q, s), off in zip(BOTH, (.02, .12)):
        z, up, air = pace(u + off, RUN_WAY, RUN_DUTY)
        paw(a, q, V(s * .72, FLOORED + .75 * up, z + .84), bend=44 * air)
        a.hands[q].curl = 22 * air
    a.move = V(0, -.34 + .15 * wave(u, 1, .35), .08 * wave(u, 1))
    a.hips = (6 * wave(u, 1, .60) - 1, 0, 1.5 * wave(u, 1))
    a.spine, a.chest = (-7 * stretch + 2, 0, 0), (-7 * stretch + 4, 0, -2 * wave(u, 1))
    a.neck1, a.neck2 = (5 + 5 * stretch, 0, 0), (0 + 4 * wave(u, 1, .3), 0, 0)
    a.head = (-14 - 5 * wave(u, 1, .35), 0, 2 * wave(u, 1))
    a.jaw = 6 + 4 * wave(u, 1, .4)
    a.part = 3
    return a


def struck_down(t):
    """Colpito a quattro zampe: la testa vola di lato e si porta dietro le spalle; si acquatta, torna su. 0,9 secondi."""
    a = rest_down(Act(), t, key(t, 0, 1, .1, 0, .55, 0, .9, 1))
    k = key(t, 0, 0, .08, 1, .22, .9, .75, 0)
    late = key(t, .04, 0, .15, 1, .32, .85, .85, 0)
    low = key(t, .05, 0, .2, 1, .4, 1, .85, 0)
    a.move = a.move + V(-.08 * k, -.34 * low, -.34 * k)
    a.spine, a.chest = more(a.spine, (0, 4 * k, 4 * k)), more(a.chest, (4 * low, 7 * k, 6 * k))
    a.neck1, a.neck2, a.head = more(a.neck1, (4 * low, 9 * k, 4 * k)), more(a.neck2, (0, 11 * late, 7 * late)), more(a.head, (-3 * low, 12 * late, 20 * late))
    a.jaw = a.jaw + 12 * k
    return all_fours(a)


# La faccia di lui, nella posa della fine: dove la mano la prende, dove la prova sul muso, dove la posa. (posto, angoli)
HUNG, WORN, LAID = (V(.70, 2.10, 1.75), (0, 14, 0)), (V(.152, 2.535, 3.609), (-35.6, 8.0, 7.8)), (V(.75, .48, 3.05), (-62, -8, 6))
# Come la tiene la mano: il polso rispetto alla faccia, dita, dorso.
GRASP = (.577 * HEAD, -.116 * HEAD, -.17 * HEAD, V(-.884, .208, .447), V(.50, -.722, -.267))
STRETCHED = {"L": V(1.25, FLOORED, 2.35), "R": V(-1.60, FLOORED, .45)}
LONG_POLE = (1, .55, -1)


def sprawled(a, share, t=0.):
    """A terra a quattro zampe: steso sulla pancia, il collo a terra girato dall'altra parte, per non guardare la faccia di lui."""
    b = np.sin(t * 2.513)
    a.move = a.move + V(0, -1.69, -.10) * share + V(0, .022 * b, 0) * share
    a.hips, a.spine = more(a.hips, V(5, 0, 5) * share), more(a.spine, V(5 + 1.0 * b, 0, -2) * share)
    a.chest = more(a.chest, V(4 - 1.0 * b, -3, -2) * share)
    a.neck1, a.neck2 = more(a.neck1, V(-2, -20, 0) * share), more(a.neck2, V(0, -20, -4) * share)
    a.head = more(a.head, V(-23 + 1.5 * b, -14, -10) * share)
    a.jaw = a.jaw * (1 - share) + (-7 + 1.5 * b) * share
    rest = V(.05, 2.41, 1.66)
    a.face = (share, rest * (1 - share) + LAID[0] * share, tuple(np.array(LAID[1]) * share))       # la faccia finisce a terra, dall'altra parte
    for q, s in BOTH:
        f = a.feet[q]
        f.at = V(s * (.52 + .46 * share), FEET_DOWN[1], FEET_DOWN[2] + .50 * share)
        f.lean, f.knee, f.yaw = -38 * share, -.02 * share, 13 * share
    return a


def falling_down(t):
    """Le mani scivolano in avanti e cade sulla pancia. 1,4 secondi."""
    at = FALL_AT["down"]
    a = rest_down(Act(), t, key(t, 0, 1, .15, 0))
    up = key(t, 0, 0, .22, 1, .45, 0)
    down = key(t, .18, 0, at, 1) ** 1.6
    hit = ring(t - at, 11, 4.5)
    sprawled(a, down)
    a.move = a.move + V(0, .06 * up - .07 * hit, -.10 * up)
    a.neck1, a.head = more(a.neck1, (-8 * up + 4 * hit, 0, 0)), more(a.head, (-10 * up + 7 * hit, 0, 0))
    a.jaw = a.jaw + 11 * up + 8 * max(hit, 0)
    for q, s in BOTH:
        k = key(t, .16 if s > 0 else .26, 0, at, 1)
        paw(a, q, REST_HANDS[q] * (1 - k) + STRETCHED[q] * k + V(0, .16 * np.sin(np.pi * k), 0), pole=(1 * k + .55 * (1 - k), .10 + .45 * k, -1))
    return a


def downed_down(t):
    """Steso: respira forte, e non si volta. 5 secondi."""
    a = sprawled(Act(), 1., t)
    for q in "LR":
        paw(a, q, STRETCHED[q], pole=LONG_POLE)
    a.hands["R"].curl = 9 * bump(t / 5, .5, .12)
    return a


def rising_down(t):
    """Si tira su dalle zampe di dietro, poi dalle mani. 1,5 secondi."""
    k = 1 - key(t, .12, 0, 1.05, 1)
    a = rest_down(Act(), t, key(t, .8, 0, 1.5, 1))
    sprawled(a, k)
    push = key(t, .1, 0, .5, 1, 1.0, 0)
    a.hips = more(a.hips, (9 * push, 0, 0))
    a.neck1 = more(a.neck1, (-9 * push, 0, 0))
    a.head = more(a.head, (0, 6 * push, 0))
    for q, s in BOTH:
        g = key(t, .42 if s > 0 else .68, 0, .82 if s > 0 else 1.08, 1)
        paw(a, q, STRETCHED[q] * (1 - g) + REST_HANDS[q] * g + V(0, .26 * np.sin(np.pi * g), 0), bend=40 * np.sin(np.pi * g), pole=(.55 * g + 1 * (1 - g), .10 + .45 * (1 - g), -1))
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
    a.move = a.move + V(0, -.95 * sit - .72 * lie, -.10 * sit)
    a.hips = more(a.hips, (-15 * sit + 17 * lie, 0, 0))
    a.spine, a.chest = more(a.spine, (-2 * sit + 5 * lie + .8 * b, 0, 0)), more(a.chest, (5 * bow + 7 * lie - .8 * b, 0, 0))
    a.neck1 = more(a.neck1, (6 * bow + 1 * lie, -4 * lie, 0))
    a.neck2 = more(a.neck2, (12 * bow + 6 * lie, -8 * lie, 0))
    a.head = more(a.head, (16 * bow - 27 * lie + 4 * ask + 1.5 * push, 6 * slip + 6 * lie + 2 * push, 7 * slip + 13 * ask + 2 * push))
    a.jaw = a.jaw * (1 - lie) - 8 * bow * (1 - lie) - 9 * lie + 3 * slip
    for q, s in BOTH:
        f = a.feet[q]
        f.at = V(s * (.52 + .30 * sit + .16 * lie), FEET_DOWN[1], FEET_DOWN[2] + .55 * sit - .05 * lie)
        f.lean, f.knee, f.yaw = -20 * sit - 18 * lie, .05 * sit - .07 * lie, 11 * sit + 2 * lie
    # la destra regge il peso e poi si stende
    k = key(t, 5.9, 0, 7.2, 1)
    paw(a, "R", REST_HANDS["R"] * (1 - k) + V(-1.40, FLOORED, 1.70) * k + V(0, .16 * np.sin(np.pi * k), 0), pole=(.55 + .45 * lie, .10 + .40 * lie, -1))
    # la sinistra prende la faccia, la prova, la perde, la riprova, la posa
    hold = key(t, 1.55, 0, 1.85, 1, 3.45, 1, 3.7, 0) + key(t, 3.85, 0, 4.1, 1)
    up = key(t, 1.85, 0, 2.65, 1) * (1 - np.clip((t - 3.05) / .38, 0, 1) ** 2) + key(t, 4.08, 0, 4.55, 1) * (1 - np.clip((t - 5.02) / .38, 0, 1) ** 2)
    down = key(t, 5.75, 0, 7.1, 1)
    # gira attorno al muso, dalla parte della mano; quando scivola cade dalla stessa parte
    round_ = V(.95, .06, .95) * np.sin(np.pi * up)
    at = HUNG[0] * (1 - up) * (1 - down) + WORN[0] * up + LAID[0] * down + round_ + V(.32, 0, .15) * np.sin(np.pi * down) + V(.018, .018, 0) * push
    # scivola in avanti, giù dal muso
    off = np.sin(np.pi * np.clip((t - 3.05) / .38, 0, 1)) + np.sin(np.pi * np.clip((t - 5.02) / .38, 0, 1)) + .35 * np.sin(np.pi * np.clip((t - 4.08) / .47, 0, 1))
    at = at + V(.18, .15, .54) * off + V(.38, 0, 0) * key(t, 5.75, 0, 6.4, 1, 7.1, 0)
    lean = np.array(HUNG[1]) * (1 - up) * (1 - down) + np.array(WORN[1]) * up + np.array(LAID[1]) * down
    a.face = (hold, at, tuple(lean))
    go = key(t, 1.0, 0, 1.6, 1, 6.9, 1, 7.6, 0)
    open_ = key(t, 2.95, 0, 3.1, 1, 3.6, 1, 3.95, 0) + key(t, 4.95, 0, 5.08, 1, 5.35, 1, 5.6, 0)
    # quando la porta attorno al muso la spinge da dietro; quando gli scivola, la mano resta dov'era
    follow = key(t, 1.85, 0, 2.65, 1, 3.45, 1, 3.85, 0) + key(t, 4.08, 0, 4.55, 1, 5.35, 1, 5.7, 0)
    turned = np.sin(np.pi * follow) * (1. if t < 2.7 or 4.0 < t < 4.6 else 0.)
    kept = at if turned > 0 or t > 5.7 or t < 1.85 else HUNG[0] * (1 - follow) + WORN[0] * follow
    grip = kept + V(GRASP[0] + .15 * open_, GRASP[1], GRASP[2]) * (1 - turned) + V(.18, -.18, -.78) * turned + V(.15, .09, -.09) * np.sin(np.pi * down)
    rest = REST_HANDS["L"] * (1 - lie) + V(1.35, FLOORED, 2.20) * lie
    flat_ = V(.10, -.10, 1) * (1 - go) + GRASP[3] * go * (1 - down) + V(-.45, -.25, .85) * go * down
    back = V(0, 1, 0) * (1 - go) + GRASP[4] * go * (1 - down) + V(.35, .9, .1) * go * down
    a.hands["L"].reach(1., rest * (1 - go) + grip * go + V(.18, .15, 0) * np.sin(np.pi * go), (1, -.35 + .8 * lie, -.8), flat_, back)
    a.hands["L"].next = turned, (-.35, .10, 1), (.9, .25, .1)
    a.hands["L"].curl = -5 * hold * go - 12 * open_
    return a


# Nome: (come, quanto dura, si ripete, cosa poggia e a che velocità va la terra, vento)
CLIPS = dict(
    up=dict(idle=(standing, 8., True), walk=(walking, WALK_SECONDS, True), order=(order, 6., False), smooth=(smoothing, 5., False), hit=(struck_up, 1.1, False),
            fall=(falling_up, 1.7, False), downed=(downed_up, 5., True), rise=(rising_up, 1.8, False), tear=(tearing, SWAP_AT, False)),
    down=dict(idle=(crawling, 6., True), land=(landing, 3.8, False), walk=(prowling, PROWL_SECONDS, True), run=(running, RUN_SECONDS, True), hit=(struck_down, .9, False),
              fall=(falling_down, 1.4, False), downed=(downed_down, 5., True), rise=(rising_down, 1.5, False), die=(dying, DIE_AT, False)),
)
WIND = dict(run=14., walk=2.)


def GROUNDED(pose, name):
    """Chi poggia a terra e quando: [(osso, (da, a, a che velocità va la terra))]. Lo legge il controllo."""
    seconds = CLIPS[pose][name][1]
    if name[:4] in ("slam", "swee", "snap", "mawR") or name in ("fall", "rise", "die"):      # si butta sul bersaglio, o cade: stacca da terra
        return []
    if name in ("walk", "run"):
        if pose == "up":
            from padrone_strikes import RUSH_DUTY, RUSH_HANDS, RUSH_WAY
            way, duty, offs = (WALK_WAY["up"], WALK_DUTY, dict(footL=0., footR=.5)) if name == "walk" else (RUSH_WAY, RUSH_DUTY, dict(footL=0., footR=.5, handL=RUSH_HANDS, handR=RUSH_HANDS + .5))
        elif name == "walk":
            way, duty, offs = WALK_WAY["down"], PROWL_DUTY, dict(footL=0., footR=.5, handL=PROWL_LATE, handR=PROWL_LATE + .5)
        else:
            way, duty, offs = RUN_WAY, RUN_DUTY, dict(footL=.50, footR=.42, handL=.02, handR=.12)
        spans = [(bone, max((k - off) * seconds, 0), min((k + duty - off) * seconds, seconds)) for bone, off in offs.items() for k in (0, 1, 2)]
        return [(bone, (a, b, way / seconds)) for bone, a, b in spans if a < b]
    feet = ["footL"] if (pose, name) == ("up", "hit") else ["footL", "footR"]
    hands = ["handL", "handR"]
    if name == "downed":
        return [(b, (0, seconds, 0)) for b in feet + hands]
    if pose == "up":
        return [(b, (0, seconds, 0)) for b in feet]
    if name[:10] in ("ready_slam", "ready_swee"):      # la zampa che colpirà è già alzata
        return [(b, (0, seconds, 0)) for b in feet + ["hand" + ("R" if name[-1] == "L" else "L")]]
    if name in ("caress", "hold", "squeeze"):        # la destra sta sulla testa di chi tiene
        return [(b, (0, seconds, 0)) for b in feet + ["handL"]]
    if name == "land":
        return [(b, (.2, seconds, 0)) for b in feet]
    return [(b, (0, seconds, 0)) for b in feet + hands]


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
        # lo sguardo del gioco (PadroneFighter): collo e testa girati verso chi guarda, più giù e più su
        looks=trial(neck1=(5, 8, 0), neck2=(6, 10, 0), head=(9, 15, 0)),
        peers=trial(neck1=(5, -8, 0), neck2=(6, -10, 0), head=(9, -15, 0)),
    ),
    down=dict(
        turns=trial(neck1=(0, 14, 0), neck2=(0, 14, 0), head=(0, 12, 8), face=(0, 10, 0)),
        shuts=trial(neck1=(6, -10, 0), neck2=(6, -12, 0), head=(-10, -10, 0), jawL=(-14, 0, 0), jawR=(-14, 0, 0)),
        steps=trial(armL=(-28, 0, 0), foreL=(16, 0, 0), handL=(12, 0, 0), armR=(20, 0, 0), foreR=(-14, 0, 0), thighL=(12, 0, 0), thighR=(-14, 0, 0), shinR=(10, 0, 0), flapSL=(0, 0, 9), flapSR=(-14, 0, -8), flapFR=(-16, 0, -10), flapFL=(0, 0, 9)),
        # lo sguardo del gioco (PadroneFighter): collo e testa girati verso chi guarda, più giù e più su
        looks=trial(neck1=(5, 8, 0), neck2=(6, 10, 0), head=(9, 15, 0)),
        peers=trial(neck1=(-4, -8, 0), neck2=(-4, -10, 0), head=(-6, -15, 0)),
    ),
)
