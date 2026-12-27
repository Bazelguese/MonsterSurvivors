"""Il Padrone in combattimento (passo P3): come indica, come sta in agguato, come colpisce da vicino e da lontano. In piedi
finge ancora: ordina, minaccia con le mani, e il morso gli scappa. A quattro zampe fa la bestia. I nomi sono quelli che il
duello chiede a ogni boss (scripts/systems/boss_model.gd). Il bersaglio vero lo raggiunge tutto il corpo, con un balzo che
fa il gioco: qui ogni colpo arriva sempre nello stesso punto davanti a lui."""
import numpy as np

from padrone_moves import CLIPS, GROUNDED, HANDS_DOWN, REST_HANDS, TRIALS, all_fours, key, make, more, pace, paw, rest_down, rest_up, ring, shiver, slumped, wave
from padrone_rig import Act
from sculpt_core import V

# Quando arriva il colpo, e da che secondo è già carico (lì sta in agguato): stanno anche in data/config/padrone_fighter.tres.
SLAM_AT, SWEEP_AT, SNAP_AT, CAST_AT = .9667, .8667, .80, 1.0667
LOADED = dict(slam=.50, sweep=.42, snap=.40, cast=.42)
LURK = 3.0      # un giro di agguato


def leap(a, air, down=False):
    """Mentre si butta sul bersaglio stacca da terra (il corpo lo sposta il gioco). air: 0-1."""
    a.move = a.move + V(0, .13 * air, 0)
    for q, s in (("L", 1), ("R", -1)):
        f = a.feet[q]
        if f.at is None:
            f.at = V(s * .25, .06, -.78) if down else V(s * .22, .06, -.15)
        f.at, f.lean, f.pitch = f.at + V(0, .17 * air, -.10 * air), f.lean + 12 * air, f.pitch + 24 * air
    return a


def side(q):
    return (1, "L", "R") if q == "L" else (-1, "R", "L")


# --- In piedi ----------------------------------------------------------------------------------
def point_up(q):
    """Indica chi colpirà, col gesto di lui: il braccio scatta, la testa lo segue. 1,6 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_up(Act(), t, .4)
        up = key(t, .05, 0, .55, 1, 1.05, 1, 1.6, 0)
        jab = key(t, .45, 0, .58, 1, .95, .7, 1.2, 0)
        a.move = a.move + V(.03 * s * up, 0, .05 * jab)
        a.spine, a.chest = more(a.spine, (-3 * up + 4 * jab, 5 * s * up, 0)), more(a.chest, (-3 * up + 3 * jab, 8 * s * up, 0))
        a.head = more(a.head, (3 * up, -4 * s * up, -8 * s * up))
        a.jaw += 6 * jab
        h = a.hands[near]
        h.reach(up, (s * .74, 2.66 + .06 * jab, 1.36 + .12 * jab), (s, -.75, -.35), (s * .04, .04, 1), (0, 1, .1))
        h.curl, h.tips = 26 * up - 34 * jab, 20 * up - 26 * jab
        return a
    return go


def lurking_up(t):
    """In agguato: curvo in avanti, le mani aperte davanti, trema. Un giro in 3 secondi."""
    a, w = Act(), 2 * np.pi / LURK
    b, small = np.sin(w * 2 * t), np.sin(w * 13 * t) * .6
    a.move = V(.03 * np.sin(w * t), -.16 + .012 * b, .02)
    a.hips, a.spine, a.chest = (4, 0, 0), (9 + .8 * b, 0, 1.2 * np.sin(w * t)), (11 - b, 0, 0)
    a.neck1, a.neck2 = (-4, 3 * np.sin(w * t), 0), (-4 + b, 0, 0)
    a.head = (-12 - b + small, 0, 9 + small)
    a.jaw, a.chatter = 6 + 2 * b, 1.4 * np.sin(w * 17 * t)
    for q, s in (("L", 1), ("R", -1)):
        h = a.hands[q]
        h.reach(1., (s * .66, 1.86 + .03 * np.sin(w * 2 * t + s), 1.02), (s, -.5, -.6), (-s * .12, -.10, 1), (s * .25, 1, .1))
        h.curl = 14 + 8 * np.sin(w * 2 * t + s)
        a.feet[q].at = V(s * .25, .06, -.15)
    return a


def rear_up(a, share, s=0):
    """Si tira indietro prima di colpire."""
    a.move = a.move + V(-.04 * s, -.05, -.10) * share
    a.spine, a.chest = more(a.spine, (-6 * share, 6 * s * share, 0)), more(a.chest, (-7 * share, 9 * s * share, 0))
    a.neck1, a.head = more(a.neck1, (3 * share, -4 * s * share, 0)), more(a.head, (4 * share, -8 * s * share, -9 * s * share))
    return a


RAISED = V(1.16, 3.74, .36)      # la mano alzata sopra la spalla


def slam_up(q):
    """La manata: alza il braccio sopra la testa e ci si butta sopra. 2 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_up(Act(), t, key(t, 0, .6, .3, 0, 1.6, 0, 2, .6))
        load = key(t, .05, 0, .50, 1, .72, 1.1, SLAM_AT - .02, 0)
        drop = key(t, .70, 0, SLAM_AT, 1) ** 1.6 * (1 - key(t, 1.28, 0, 1.92, 1))
        hit = ring(t - SLAM_AT, 14, 7)
        rear_up(a, load, s)
        slumped(a, .92 * drop)
        a.move = a.move + V(0, -.03 * hit, .06 * drop)
        a.chest = more(a.chest, (3 * hit, -8 * s * drop, 0))
        a.head = more(a.head, (-16 * drop + 5 * hit, 0, 0))
        a.jaw = a.jaw + 5 * load + 10 * drop
        leap(a, np.sin(np.pi * key(t, .66, 0, SLAM_AT, 1)))
        h = a.hands[near]
        place, pole, fingers, back = HANDS_DOWN[near]
        low = V(*place) * V(1, 1, 1) + V(-s * .06, .05, .26)
        up = key(t, .05, 0, .48, 1)
        fly = key(t, .72, 0, SLAM_AT, 1) ** 1.4
        off = key(t, 1.22, 0, 1.85, 1)
        at = RAISED * V(s, 1, 1) * (1 - fly) + low * fly + V(s * .10, .10, .55) * np.sin(np.pi * fly) + V(s * .10, .10, .10) * np.sin(np.pi * off)
        h.reach(up * (1 - off), at, V(s, .1, -.6) * (1 - fly) + V(*pole) * fly, V(-s * .15, .75, .65) * (1 - fly) + V(*fingers) * fly + V(0, .4, .6) * np.sin(np.pi * fly), V(0, .65, -.75) * (1 - fly) + V(*back) * fly)
        h.curl = 20 * load - 16 * np.sin(np.pi * np.clip(fly, 0, 1)) + 10 * drop
        # l'altra mano lo regge
        o = a.hands[far]
        place, pole, fingers, back = HANDS_DOWN[far]
        o.reach(key(t, .78, 0, SLAM_AT + .06, 1) * (1 - key(t, 1.30, 0, 1.85, 1)), place, pole, fingers, back)
        return a
    return go


def sweep_up(q):
    """La spazzata: il braccio parte largo e passa davanti a tutto. 1,95 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_up(Act(), t, key(t, 0, .6, .3, 0, 1.5, 0, 1.95, .6))
        load = key(t, .05, 0, .42, 1, .60, 1.1, SWEEP_AT, 0)
        go_ = key(t, .58, 0, SWEEP_AT, 1, 1.12, 1.6)
        bow = key(t, .50, 0, SWEEP_AT, 1, 1.15, 1, 1.75, 0)
        off = key(t, 1.15, 0, 1.75, 1)
        a.move = a.move + V(.05 * s * load - .05 * s * bow, -.05 * load - .32 * bow, .10 * bow)
        a.hips = (6 * bow, (6 * load - 5 * bow) * s, 0)
        a.spine = more(a.spine, (-2 * load + 14 * bow, (8 * load - 7 * bow) * s, 0))
        a.chest = more(a.chest, (-2 * load + 16 * bow, (12 * load - 12 * bow) * s, 0))
        a.neck1, a.head = more(a.neck1, (-3 * bow, 4 * s * bow, 0)), more(a.head, (-14 * bow, (-14 * load + 10 * bow) * s, -8 * s * load))
        a.jaw = a.jaw + 9 * bow
        leap(a, .8 * np.sin(np.pi * key(t, .56, 0, SWEEP_AT, 1)))
        h = a.hands[near]
        wide, mid, over = V(s * 1.34, 2.82, .34), V(s * .30, 1.22, 1.42), V(-s * .42, 1.32, 1.36)
        x = np.clip(go_, 0, 1)
        at = wide * (1 - x) ** 2 + 2 * x * (1 - x) * V(s * 1.45, 1.45, 1.20) + mid * x * x + (over - mid) * np.clip((go_ - 1) / .6, 0, 1)
        h.reach(key(t, .05, 0, .42, 1) * (1 - off), at + V(s * .75, 0, .15) * np.sin(np.pi * off), (s, .1, -.5), V(s, .10, .45) * (1 - x) + V(-s * .45, -.10, 1) * x, V(0, .55, -.8) * (1 - x) + V(s * .75, .65, .3) * x)
        h.curl = 8 * load - 10 * bow
        o = a.hands[far]
        o.arm, o.fore = more(o.arm, (6 * bow, 0, 14 * load + 12 * bow)), more(o.fore, (-14 * bow, 0, 0))
        return a
    return go


def snap_up(q):
    """Il morso: gli scappa. Le due metà della mandibola si aprono, il collo parte. 1,9 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_up(Act(), t, key(t, 0, .6, .3, 0, 1.5, 0, 1.9, .6))
        load = key(t, .05, 0, .40, 1, .56, 1.1, SNAP_AT, 0)
        out = key(t, .54, 0, SNAP_AT, 1) ** 1.3 * (1 - key(t, 1.10, 0, 1.75, 1))
        rip = shiver(t) * key(t, SNAP_AT + .04, 0, SNAP_AT + .12, 1, 1.05, 1, 1.2, 0)
        rear_up(a, load, .4 * s)
        slumped(a, .62 * out)
        a.move = a.move + V(0, 0, .16 * out)
        a.neck1, a.neck2 = more(a.neck1, (6 * out, 2 * rip, 0)), more(a.neck2, (4 * out, 2 * rip, 0))
        a.head = more(a.head, (-10 * load + 6 * out, 5 * rip, 5 * s * load - 3 * s * out + 4 * rip))
        leap(a, np.sin(np.pi * key(t, .52, 0, SNAP_AT, 1)))
        a.jaw = 2 + 9 * key(t, .10, 0, .45, 1, .62, 1.25, SNAP_AT - .02, 1.1, SNAP_AT + .05, -.1, 1.6, 0)
        a.part = 1.5 * key(t, .10, 0, .45, 1, SNAP_AT - .02, 1.2, SNAP_AT + .05, 0)
        for k, m in (("L", 1), ("R", -1)):
            h = a.hands[k]
            h.arm, h.fore, h.hand = more(h.arm, (8 * load + 20 * out, 0, 12 * load + 10 * out)), more(h.fore, (-16 * load - 10 * out, 0, 0)), (12 * out, 0, 0)
            h.curl = 22 * load
        return a
    return go


def cast_up(t):
    """Da lontano: dà l'ordine a braccia aperte, e visto che nessuno arriva lo sputa lui. 2,1 secondi."""
    a = rest_up(Act(), t, key(t, 0, .6, .3, 0, 1.6, 0, 2.1, .6))
    load = key(t, .05, 0, .42, .75, .85, 1, CAST_AT - .02, 0)
    out = key(t, .86, 0, CAST_AT, 1, 1.45, .9, 2.0, 0)
    rear_up(a, 1.25 * load)
    a.move = a.move + V(0, -.12 * out, .08 * out)
    a.spine, a.chest = more(a.spine, (9 * out, 0, 0)), more(a.chest, (11 * out, 0, 0))
    a.neck1, a.neck2 = more(a.neck1, (-3 * load + 3 * out, 0, 0)), more(a.neck2, (-3 * load + 2 * out, 0, 0))
    a.head = more(a.head, (-10 * load - 6 * out + 1.5 * shiver(t) * out, 0, 0))
    a.jaw = 3 + 6 * load + 9 * key(t, .84, 0, CAST_AT, 1, 1.5, .9, 1.9, 0)
    a.part = 1.2 * out
    a.chatter = shiver(t) * max(load, out)
    for q, s in (("L", 1), ("R", -1)):
        h = a.hands[q]
        k = key(t, .05, 0, .42, 1, 1.5, 1, 2.05, 0)
        h.reach(k, V(s * (.98 - .10 * out), 2.55 + .22 * load - .35 * out, .78 + .40 * out), (s, -.6, -.5), V(s * .45, .35 + .5 * load, .9), V(s * .3, .5, -.8 + .9 * out))
        h.curl = 16 * load - 14 * out
    return a


RUSH_WAY, RUSH_SECONDS = 1.5, .5


def rushing(t):
    """Corre in piedi, buttato in avanti, le braccia che gli restano indietro. Mezzo secondo."""
    a, u = Act(), t / RUSH_SECONDS
    for q, s, off in (("L", 1, 0.), ("R", -1, .5)):
        z, up, air = pace(u + off, RUSH_WAY, .40)
        f = a.feet[q]
        f.at, f.lean, f.pitch, f.knee = V(s * .22, .06 + .22 * up, z - .10), 26 * air, 26 * air, -.22
    a.move = V(.03 * wave(u, 1, .1), -.16 + .05 * wave(u, 2, .1), .10)
    a.hips, a.spine, a.chest = (6, 5 * wave(u, 1), 0), (11, -5 * wave(u, 1), 0), (12, -5 * wave(u, 1), 0)
    a.neck1, a.neck2, a.head = (-4, 0, 0), (-5, 0, 0), (-15 + 2 * wave(u, 2), 0, 4 * wave(u, 1))
    a.jaw = 7 + 3 * wave(u, 2)
    for q, s in (("L", 1), ("R", -1)):
        h = a.hands[q]
        h.arm, h.fore, h.hand = (20 + 7 * s * wave(u, 1), 0, 16), (-12, 0, 0), (16, 0, 0)
        h.curl = -6
    return a


# --- A quattro zampe ---------------------------------------------------------------------------
def point_down(q):
    """Niente più gesti: gira il muso e ringhia. 1,3 secondi."""
    s, near, far = side(q)

    def go(t):
        a = all_fours(rest_down(Act(), t, .5))
        on = key(t, .05, 0, .35, 1, .9, 1, 1.3, 0)
        a.move = a.move + V(0, -.05, -.05) * on
        a.neck1, a.neck2 = more(a.neck1, (4 * on, 5 * s * on, 0)), more(a.neck2, (2 * on, 5 * s * on, 0))
        a.head = more(a.head, (-4 * on + 1.2 * shiver(t) * on, 4 * s * on, 8 * s * on))
        a.jaw, a.part, a.chatter = a.jaw + 8 * on, 3 * on, 1.6 * shiver(t) * on
        return a
    return go


def scratching(t):
    """Annusa la faccia che gli pende sotto il collo, e la scuote via. 1,9 secondi."""
    a = all_fours(rest_down(Act(), t, key(t, 0, 1, .3, .3, 1.5, .3, 1.9, 1)))
    down, shk = key(t, .1, 0, .6, 1, .95, 1, 1.2, 0), key(t, 1.0, 0, 1.15, 1, 1.5, 1, 1.8, 0)
    z = np.sin(t * 25)
    a.neck1, a.neck2 = more(a.neck1, (3 * down, 5 * down + 5 * z * shk, 0)), more(a.neck2, (8 * down, 8 * down + 6 * np.sin(t * 25 - .4) * shk, 3 * z * shk))
    a.head = more(a.head, (12 * down + 1.0 * np.sin(t * 20) * down, 12 * down + 8 * np.sin(t * 25 - .8) * shk, 6 * down + 14 * np.sin(t * 25 - .6) * shk))
    a.jaw = a.jaw - 2 * down + 5 * shk
    return a


def lurking_down(t):
    """In agguato: schiacciato, il muso in avanti, la bocca aperta. Un giro in 3 secondi."""
    a, w = Act(), 2 * np.pi / LURK
    b = np.sin(w * 2 * t)
    a.move = V(.025 * np.sin(w * t), -.20 + .012 * b, -.10)
    a.hips, a.spine, a.chest = (-3, 0, 0), (1 + .6 * b, 2 * np.sin(w * t), 0), (4 - .6 * b, 0, 0)
    a.neck1, a.neck2, a.head = (8 + b, 2 * np.sin(w * t), 0), (6, 2 * np.sin(w * t - .5), 0), (-12 - b, 0, 5 * np.sin(w * t - .8) + .6 * np.sin(w * 13 * t))
    a.jaw, a.part, a.chatter = 6 + 2 * b, 3, 1.4 * np.sin(w * 17 * t)
    return all_fours(a)


def coiled(a, share, s=0):
    """Si raccoglie sulle zampe di dietro prima di saltare."""
    a.move = a.move + V(0, -.16, -.20) * share
    a.hips = more(a.hips, (-6 * share, 0, 0))
    a.spine, a.chest = more(a.spine, (-2 * share, 2 * s * share, 0)), more(a.chest, (-1 * share, 4 * s * share, 0))
    a.neck1, a.neck2 = more(a.neck1, (3 * share, -3 * s * share, 0)), more(a.neck2, (6 * share, 0, 0))
    a.head = more(a.head, (6 * share, -6 * s * share, -7 * s * share))
    return a


def slam_down(q):
    """La zampata: si alza davanti e cala. 2 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_down(Act(), t, key(t, 0, .6, .3, 0, 1.6, 0, 2, .6))
        load = key(t, .05, 0, .50, 1, .74, 1.15, SLAM_AT, 0)
        drop = key(t, .68, 0, SLAM_AT, 1) ** 1.3 * (1 - key(t, 1.30, 0, 1.85, 1))
        hit = ring(t - SLAM_AT, 14, 7)
        a.move = a.move + V(0, .12 * load - .16 * drop - .04 * hit, -.20 * load + .16 * drop)
        a.hips = (-15 * load + 5 * drop, 0, 0)
        a.spine, a.chest = more(a.spine, (-6 * load + 3 * drop, 0, 0)), more(a.chest, (-7 * load + 5 * drop + 2 * hit, 0, 7 * s * load))
        a.neck1, a.neck2 = more(a.neck1, (5 * load + 5 * drop, -4 * s * load, 0)), more(a.neck2, (9 * load, 0, 0))
        a.head = more(a.head, (11 * load - 12 * drop + 4 * hit, -6 * s * load, -6 * s * load))
        a.jaw, a.part = a.jaw + 6 * load + 9 * drop, 4 * drop
        lifted = key(t, .10, 0, .52, 1) * (1 - key(t, .76, 0, SLAM_AT + .02, 1))        # si alza su due zampe
        leap(a, np.sin(np.pi * key(t, .70, 0, SLAM_AT, 1)), True)
        paw(a, far, REST_HANDS[far] + V(0, .72, .12) * lifted, bend=60 * lifted)
        up = key(t, .05, 0, .48, 1)
        fly = key(t, .66, 0, SLAM_AT, 1)
        off = key(t, 1.30, 0, 1.80, 1)
        high, low = V(s * .64, 2.44, 1.26), V(s * .42, .20, 1.30)
        at = (REST_HANDS[near] * (1 - up) + high * up) * (1 - fly) + low * fly + (REST_HANDS[near] - low) * off + V(0, .22, 0) * np.sin(np.pi * off)
        paw(a, near, at, bend=50 * np.sin(np.pi * np.clip(up / 2, 0, 1)) * (1 - fly) + 35 * np.sin(np.pi * off), pole=(.7, .05, -1))
        a.hands[near].curl = 14 * up * (1 - fly) - 6 * drop
        return a
    return go


def sweep_down(q):
    """L'artigliata di traverso. 1,95 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_down(Act(), t, key(t, 0, .6, .3, 0, 1.5, 0, 1.95, .6))
        load = key(t, .05, 0, .42, 1, .62, 1.1, SWEEP_AT, 0)
        go_ = key(t, .48, 0, SWEEP_AT, 1, 1.10, 1.5)
        on = key(t, .55, 0, SWEEP_AT, 1, 1.15, 1, 1.75, 0)
        a.move = a.move + V(-.05 * s * load, .12 * load - .06 * on, -.20 * load + .10 * on)
        a.hips = (-15 * load, 0, 0)
        a.spine, a.chest = more(a.spine, (-5 * load, (3 * load - 4 * on) * s, 0)), more(a.chest, (-6 * load + 3 * on, (3 * load - 5 * on) * s, (1 * load - 1 * on) * s))
        a.neck2 = more(a.neck2, (9 * load, 0, 0))
        a.neck1 = more(a.neck1, (2 * on + 3 * load, (-5 * load + 4 * on) * s, 0))
        a.head = more(a.head, (-4 * on + 5 * load, (-8 * load + 6 * on) * s, -8 * s * load))
        a.jaw, a.part = a.jaw + 4 * load + 8 * on, 3 * on
        air = np.sin(np.pi * key(t, .58, 0, SWEEP_AT, 1))
        leap(a, .8 * air, True)
        lifted = key(t, .10, 0, .52, 1) * (1 - key(t, .66, 0, SWEEP_AT + .02, 1))
        paw(a, far, REST_HANDS[far] + V(0, .72, .12) * lifted + V(0, .20, 0) * air * (1 - lifted), bend=60 * lifted + 30 * air * (1 - lifted))
        up, off = key(t, .05, 0, .42, 1), key(t, 1.15, 0, 1.70, 1)
        wide, mid, over = V(s * 1.02, 2.36, 1.02), V(s * .26, .80, 1.46), V(-s * .10, .72, 1.40)
        x = np.clip(go_, 0, 1)
        at = wide * (1 - x) ** 2 + 2 * x * (1 - x) * V(s * 1.10, .95, 1.30) + mid * x * x + (over - mid) * np.clip((go_ - 1) / .5, 0, 1)
        at = REST_HANDS[near] * (1 - up) + at * up
        at = at * (1 - off) + REST_HANDS[near] * off + V(s * .15, .12, .10) * np.sin(np.pi * off)
        turned = up * (1 - off)
        a.hands[near].reach(1., at, (s * (.35 + .5 * turned), .05, -1), V(s * .10, -.10, 1) * (1 - turned) + (V(s * .75, .1, .7) * (1 - x) + V(-s * .5, -.1, 1) * x) * turned, V(0, 1, 0) * (1 - turned) + (V(0, .8, -.5) * (1 - x) + V(s * .6, .75, .2) * x) * turned)
        a.hands[near].curl = 10 * load - 8 * on
        return a
    return go


def snap_down(q):
    """Il morso: si raccoglie e scatta col collo tutto teso. 1,9 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_down(Act(), t, key(t, 0, .6, .3, 0, 1.5, 0, 1.9, .6))
        load = key(t, .05, 0, .40, 1, .58, 1.15, SNAP_AT, 0)
        out = key(t, .56, 0, SNAP_AT, 1) ** 1.3 * (1 - key(t, 1.12, 0, 1.75, 1))
        rip = np.sin(t * 27) * key(t, SNAP_AT + .04, 0, SNAP_AT + .12, 1, 1.05, 1, 1.25, 0)
        coiled(a, load, s)
        a.move = a.move + V(0, -.10 * out, .24 * out)
        a.chest = more(a.chest, (4 * out, 0, 0))
        a.neck1, a.neck2 = more(a.neck1, (15 * out, 4 * rip, 0)), more(a.neck2, (12 * out, 4 * rip, 2 * rip))
        a.head = more(a.head, (-14 * out - 2 * load, 5 * rip, -5 * s * out + 7 * rip))
        a.jaw = 14 * key(t, .10, 0, .45, .8, .62, 1.2, SNAP_AT - .02, 1.1, SNAP_AT + .05, -.4, 1.2, -.3, 1.6, 0)
        a.part = 6 * key(t, .10, 0, .45, 1, SNAP_AT - .02, 1.2, SNAP_AT + .05, 0)
        air = np.sin(np.pi * key(t, .54, 0, SNAP_AT, 1))
        leap(a, air, True)
        return all_fours(a, {k: V(0, .24 * air, .06 * air) for k in "LR"})
    return go


def cast_down(t):
    """Da lontano: tira su il collo, e lo sputa. 2,1 secondi."""
    a = all_fours(rest_down(Act(), t, key(t, 0, .6, .3, 0, 1.6, 0, 2.1, .6)))
    load = key(t, .05, 0, .42, .75, .85, 1, CAST_AT - .02, 0)
    out = key(t, .86, 0, CAST_AT, 1, 1.45, .9, 2.0, 0)
    a.move = a.move + V(0, .02 * load - .10 * out, -.12 * load + .06 * out)
    a.chest = more(a.chest, (-4 * load + 3 * out, 0, 0))
    a.neck1, a.neck2 = more(a.neck1, (-5 * load + 8 * out, 0, 0)), more(a.neck2, (-4 * load + 6 * out, 0, 0))
    a.head = more(a.head, (4 * load - 8 * out + 1.5 * shiver(t) * out, 0, 0))
    a.jaw = 5 * load + 13 * key(t, .84, 0, CAST_AT, 1, 1.5, .9, 1.9, 0)
    a.part, a.chatter = 7 * out, 1.8 * shiver(t) * max(load, out)
    return a


# --- L'agguato prima di un colpo: fermo dov'è già carico, e il colpo riparte da lì -------------------
def poised(way, kind):
    def go(t):
        w = 2 * np.pi / LURK
        b = np.sin(w * 2 * t)
        a = way(LOADED[kind])
        a.move = a.move + V(.012 * np.sin(w * t), .010 * b, 0)
        a.chest, a.head = more(a.chest, (.8 * b, 0, 0)), more(a.head, (-1.2 * b, 0, .9 * np.sin(w * 13 * t)))
        a.jaw, a.chatter = a.jaw + 1.5 * b, 1.3 * np.sin(w * 17 * t)
        for h in a.hands.values():
            h.curl += 5 * np.sin(w * 2 * t - 1)
        return a
    return go


for pose_, kinds, casts, lurks in (("up", (("slam", slam_up, 2.), ("sweep", sweep_up, 1.95), ("snap", snap_up, 1.9)), cast_up, lurking_up),
                                   ("down", (("slam", slam_down, 2.), ("sweep", sweep_down, 1.95), ("snap", snap_down, 1.9)), cast_down, lurking_down)):
    mine = CLIPS[pose_]
    for kind_, way_, long_ in kinds:
        for q_ in "LR":
            mine[kind_ + q_] = way_(q_), long_, False
            mine["ready_" + kind_ + q_] = poised(way_(q_), kind_), LURK, True
    mine["cast"], mine["ready_cast"], mine["loom"] = (casts, 2.1, False), (poised(casts, "cast"), LURK, True), (lurks, LURK, True)
CLIPS["up"].update(point=(point_up("R"), 1.6, False), pointL=(point_up("L"), 1.6, False), run=(rushing, RUSH_SECONDS, True))
CLIPS["down"].update(point=(point_down("R"), 1.3, False), pointL=(point_down("L"), 1.3, False), twitch=(scratching, 1.9, False))
