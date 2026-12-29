"""Il Padrone che tiene qualcuno "Al guinzaglio" (docs/superpowers/specs/2026-12-29-padrone-guinzaglio-design.md). Prende la coda della
sciarpa (grasp), la tiene tesa sul pugno e aspetta (ready_leashR), poi dà tre strattoni: leashR parte dall'attesa, tugR riparte da dove
finisce leashR, hoistR da dove finisce tugR e lo tira su. In piedi con la mano destra, col peso sui talloni; a quattro zampe la tiene fra
i denti e scrolla la testa, come con una preda. Resta sempre piantato dov'è: a venirgli vicino è chi tiene, e ce lo porta il gioco.
La stoffa non è qui: la tende il gioco (scripts/ui/leash_cloth.gd) dalle dita, o dai denti, al collo di chi è preso."""
import numpy as np

from padrone_caress import CLIPS
from padrone_master import BACK as BACK_HAND, SIDE, gaze, path, put, stand
from padrone_moves import BOTH, REST_HANDS, all_fours, key, more, paw, rest_down, ring, shiver
from padrone_rig import Act
from padrone_strikes import LOADED, LURK
from sculpt_core import V

GRASP, LEASH, TUG, HOIST = 1.3, 2.1, 2.1, 2.3
# Quando prende la stoffa, e quando arriva ogni strattone: anche in data/config/padrone_fighter.tres.
GRASP_AT, LEASH_AT, TUG_AT, HOIST_AT = .70, .90, .85, .85
LOADED["leash"] = .30
KEEPS = 1.45       # fin qui resta teso, se non arriva un altro strattone; poi torna fermo

# I posti della mano destra: (polso, gomito, dita, dorso, quanto è chiusa).
OVER = (-1.05, 2.35, 2.30), (-1, .6, -.4), (.10, -.75, .7), (-.3, .6, .75), 6.
PINCH = (-.62, 1.72, 3.00), (-1, .5, -.3), (.15, -.8, .6), (-.3, .5, .8), 40.
LIFTED = (-.62, 1.98, 2.86), (-1, .5, -.35), (.10, -.62, .75), (-.25, .6, .75), 58.
TAUT = (-.42, 2.62, 2.80), (-1, -.4, -.5), (-.5, .05, .8), (.2, .9, .3), 66.
SLACK = (-.38, 2.45, 2.95), (-1, -.3, -.45), (-.45, 0, .85), (.2, .9, .3), 66.
YANK = (-1.15, 2.70, 1.15), (-1, .1, -.8), (-.4, -.1, .9), (.2, .9, .3), 66.
AGAIN = (-.45, 2.50, 2.85), (-1, -.25, -.5), (-.45, 0, .85), (.2, .9, .3), 66.
DEEP = (-1.28, 2.50, .95), (-1, .15, -.8), (-.4, -.1, .9), (.2, .9, .3), 66.
HIGH = (-.25, 3.35, 2.55), (-1, .3, -.4), (-.6, .3, .6), (.1, .5, .8), 66.
# La sinistra pende di fianco, e quando lui si butta indietro si apre a fare da contrappeso.
HANGS = (1.45, 1.40, .30), (1, .2, -.7), (.05, -1, .25), (1, .1, -.3), 14.
SPREAD = (1.95, 1.75, .55), (1, .35, -.6), (.35, -.8, .45), (.8, .5, .2), 26.


def lean(t, low, spine, chest, z=0., still=1.):
    """Dritto, abbassato di low e piegato; still: quanto respira ancora."""
    a = stand(t * still)
    a.move = a.move + V(0, -low, z)
    a.spine, a.chest = more(a.spine, (spine, 0, 0)), more(a.chest, (chest, 0, 0))
    for q, s in BOTH:
        a.feet[q].knee = .25
    put(a.hands["L"], HANGS)
    return a


# --- In piedi ----------------------------------------------------------------------------------
def grasping_up(t):
    """Chinato sopra di lui, in silenzio: la mano gli passa dietro la spalla, due dita si chiudono sulla coda della sciarpa e la sfilano
    piano. La faccia gli guarda la nuca. 1,3 secondi."""
    down, up = key(t, 0, 0, .65, 1), key(t, .80, 0, 1.3, 1)
    a = lean(t, .82 + .20 * down - .05 * up, 20 + 4 * down, 24 + 4 * down - 2 * up, -.15, .3)
    a.neck1, a.jaw = more(a.neck1, (-14, 0, 0)), 3 + 2 * up
    a.chatter = .5 * shiver(t) * up
    put(a.hands["R"], path(t, 0, OVER, GRASP_AT, PINCH, 1.3, LIFTED))
    return gaze(a, 26, 0, -10 - 8 * down)


def pulled(t, hits, from_, slack, to, was, pose, jaw):
    """Uno strattone: la mano torna avanti e la stoffa cede un po'; poi il busto si butta indietro, il bacino gira e il pugno arriva
    contro il fianco. was e pose: (quanto è basso, schiena, petto, indietro, bacino) da dove parte e dove finisce."""
    ease = key(t, .02, 0, hits - .30, 1)
    go = key(t, hits - .27, 0, hits, 1) ** 1.6
    after = ring(t - hits, 11, 5)
    mid = (.38, 12, 11, .22, -4)
    k = [(x * (1 - ease) + m * ease) * (1 - go) + y * go for x, m, y in zip(was, mid, pose)]
    a = lean(t, k[0] - .05 * after, k[1] - 2 * after, k[2] - 2 * after, k[3], .3)
    a.hips, a.neck1 = (-4 * go, k[4], 0), more(a.neck1, (NECK * go, 0, 0))
    a.jaw, a.chatter = 2 + jaw * go, 1.2 * shiver(t) * np.sin(np.pi * np.clip(ease, 0, 1)) + .6 * shiver(t) * go
    put(a.hands["R"], path(t, 0, from_, hits - .30, slack, hits, to))
    put(a.hands["L"], path(go, 0, HANGS if was is STILL else SPREAD, 1, SPREAD))
    return a


NECK = 3.
STILL = (.20, 8, 8, .05, 0)
BACK = (.76, -9, -6, -.60, -24)
FAR_BACK = (.92, -10, -6, -.72, -28)
ABOVE = (.55, 20, 22, -.10, -6)


def eased(a, t, long, to):
    """Finito lo strattone, se non ne arriva un altro torna fermo com'era."""
    off = key(t, KEEPS, 0, long, 1)
    if off <= 0:
        return a
    b = stand(t)
    a.move = a.move * (1 - off) + b.move * off
    for n in ("hips", "spine", "chest", "neck1", "neck2"):
        setattr(a, n, tuple(np.asarray(getattr(a, n), float) * (1 - off) + np.asarray(getattr(b, n), float) * off))
    a.jaw *= 1 - np.clip(off * 2.5 - 1.5, 0, 1)
    for q in "LR":
        a.feet[q].knee *= 1 - off
    put(a.hands["R"], path(t, KEEPS, to, KEEPS + (long - KEEPS) * .5, SIDE(-1), long, BACK_HAND(-1)))
    put(a.hands["L"], path(t, KEEPS, SPREAD, KEEPS + (long - KEEPS) * .5, SIDE(1), long, BACK_HAND(1)))
    return a


def leashing_up(t):
    """Il primo strattone, dall'attesa. 2,1 secondi."""
    if t <= LOADED["leash"]:
        a = lean(0, *STILL[:4])
        put(a.hands["R"], TAUT)
        a.jaw = 2
        return gaze(a, 20, 0, -10)
    u = t - LOADED["leash"]
    a = pulled(u, LEASH_AT - LOADED["leash"], TAUT, SLACK, YANK, STILL, BACK, 9)
    k = key(t, LEASH_AT - .2, 0, LEASH_AT, 1)
    return gaze(eased(a, t, LEASH, YANK), 20 - 4 * k, 0, -10 + 18 * k)


def tugging_up(t):
    """Ancora, più forte: riparte dal fianco. 2,1 secondi."""
    a = pulled(t, TUG_AT, YANK, AGAIN, DEEP, BACK, FAR_BACK, 9)
    return gaze(eased(a, t, TUG, DEEP), 16, 0, 8 - 14 * np.sin(np.pi * key(t, .1, 0, TUG_AT, 1)))


def hoisting_up(t):
    """L'ultimo: lo tira su e se lo porta sotto gli occhi, col pugno in alto. Lo guarda. 2,3 secondi."""
    a = pulled(t, HOIST_AT, DEEP, AGAIN, HIGH, FAR_BACK, ABOVE, 11)
    k = key(t, HOIST_AT - .2, 0, HOIST_AT, 1)
    a.neck1 = more(a.neck1, (-8 * k, 0, 0))
    return gaze(eased(a, t, HOIST, HIGH), 16 + 18 * k, 0, 8 + 4 * k)


# --- A quattro zampe ---------------------------------------------------------------------------
BITE = -13.      # quanto sono strette le mascelle sulla stoffa


def crouch(low=.60, z=-.15, neck=(16, 8), head=(-6, 0, 0), jaw=BITE, swing=0., roll=0., t=0.):
    """Basso, coi denti stretti. swing: da che parte è girato il collo (-1..1); roll: quanto è storta la testa."""
    a = all_fours(rest_down(Act(), t, .3))
    a.move = a.move + V(.22 * swing, -low, z)
    a.spine, a.chest = (0, 6 * swing, 4 * swing), more(a.chest, (0, 4 * swing, 0))
    a.neck1, a.neck2 = (neck[0], 14 * swing, 4 * swing), (neck[1], 14 * swing, 8 * swing)
    a.head = V(*head) + V(0, 12 * swing, 30 * roll)
    a.jaw = jaw
    return a


def grasping_down(t):
    """Il muso gli arriva accanto, piano, a bocca socchiusa; i denti si chiudono sulla stoffa. 1,3 secondi."""
    near, shut, back = key(t, 0, 0, .62, 1), key(t, GRASP_AT - .10, 0, GRASP_AT, 1), key(t, .80, 0, 1.3, 1)
    a = crouch(.38 + .16 * near, -.35 + .35 * near - .22 * back, (14 + 4 * near, 7), (-8 + 4 * near, 0, 0), 9 * near * (1 - shut) + BITE * shut, .25 * near - .15 * back, .5 * near, t * .3)
    a.chatter = .8 * shiver(t) * near
    return a


# (quanto è basso, quanto è indietro, da che parte gira, quanto è storta la testa, quanto si impunta: 0-1)
WAIT, ONE, TWO, UP = (.60, -.15, 0., 0., 0.), (.66, -.62, .75, .80, 1.), (.64, -.60, -.70, -.80, 1.), (.46, -.55, .25, .30, 1.)


def shaken(t, hits, was, to, dips=.10):
    """Una scrollata: la testa va prima un po' dalla parte opposta, poi il collo gira tutto e si porta dietro il corpo."""
    ease, go = key(t, .02, 0, hits - .28, 1), key(t, hits - .25, 0, hits, 1) ** 1.5
    after = ring(t - hits, 12, 5)
    mid = (.62, -.20, was[2] + (.22 if was[2] >= to[2] else -.22), was[3] + (.22 if was[3] >= to[3] else -.22), .4)
    k = [(x * (1 - ease) + m * ease) * (1 - go) + y * go for x, m, y in zip(was, mid, to)]
    k[2], k[3] = k[2] + .10 * after * np.sign(to[2] or 1), k[3] + .14 * after * np.sign(to[3] or 1)
    a = crouch(k[0] + dips * np.sin(np.pi * go), k[1], neck=(16 - 11 * k[4], 8 - 7 * k[4]), swing=k[2], roll=k[3], t=t * .3)
    a.hips = (-6 * k[4], 0, 0)
    a.chatter = 1.1 * shiver(t) * ease
    for q, s in BOTH:      # le zampe davanti scavano: si puntano mentre tira
        a.hands[q].curl = 10 * go
    return a


def loosened(a, t, long):
    """Molla e torna fermo, come eased."""
    off = key(t, KEEPS, 0, long, 1)
    if off <= 0:
        return a
    b = all_fours(rest_down(Act(), t, .5))
    a.move = a.move * (1 - off) + b.move * off
    for n in ("hips", "spine", "chest", "neck1", "neck2", "head"):
        setattr(a, n, tuple(np.asarray(getattr(a, n), float) * (1 - off) + np.asarray(getattr(b, n), float) * off))
    a.jaw = a.jaw * (1 - off) + b.jaw * off
    for q, s in BOTH:
        a.hands[q].curl *= 1 - off
    return a


def leashing_down(t):
    """Il primo strattone, dai denti: da una parte. 2,1 secondi."""
    if t <= LOADED["leash"]:
        return crouch()
    return loosened(shaken(t - LOADED["leash"], LEASH_AT - LOADED["leash"], WAIT, ONE), t, LEASH)


def tugging_down(t):
    """Dall'altra. 2,1 secondi."""
    return loosened(shaken(t, TUG_AT, ONE, TWO), t, TUG)


def hoisting_down(t):
    """L'ultimo: tutto indietro sulle zampe di dietro, la testa su, e lo guarda. 2,3 secondi."""
    a = shaken(t, HOIST_AT, TWO, UP)
    k = key(t, HOIST_AT - .22, 0, HOIST_AT, 1)
    a.neck1, a.head = more(a.neck1, (-10 * k, 0, 0)), more(a.head, (12 * k, 0, 0))
    return loosened(a, t, HOIST)


def waiting(way):
    """Fermo con la stoffa tesa: respira, e la mano (o la testa) dà piccoli strappi per sentire se c'è. Un giro in 3 secondi."""
    w = 2 * np.pi / LURK

    def go(t):
        b, feel = np.sin(w * 2 * t), np.sin(w * 5 * t) * np.sin(w * t) ** 2
        a = way(0)
        a.move = a.move + V(.02 * np.sin(w * t), .018 * b, 0)
        a.chest = more(a.chest, (.7 * b, 0, 0))
        if way is leashing_up:
            h = a.hands["R"]
            h.at = V(*h.at) + V(-.02 * feel, .02 * b, -.05 * feel)
            a.jaw += 1.5 + 1.2 * b
        else:
            a.head = more(a.head, (1.5 * feel, 2.5 * feel, 5 * feel))
        a.chatter = .9 * np.sin(w * 17 * t)
        return a
    return go


for pose_, ways in (("up", (grasping_up, leashing_up, tugging_up, hoisting_up)), ("down", (grasping_down, leashing_down, tugging_down, hoisting_down))):
    CLIPS[pose_].update(grasp=(ways[0], GRASP, False), leashR=(ways[1], LEASH, False), tugR=(ways[2], TUG, False), hoistR=(ways[3], HOIST, False), ready_leashR=(waiting(ways[1]), LURK, True))
