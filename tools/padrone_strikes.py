"""Il Padrone in combattimento: come indica, come sta in agguato, come colpisce da vicino e da lontano. Ogni colpo ha quattro
tempi: si carica dalla parte opposta, affonda coi piedi per terra (mai in volo), il peso arriva dopo la mano, e per tirarsi su ci
mette fatica. La testa non guarda mai a caso: verso chi, lo decide il gioco (PadroneFighter), qui si scrive solo quanto pesa. I nomi
sono quelli che il duello chiede a ogni boss (scripts/systems/boss_model.gd). Al bersaglio vero ce lo porta il gioco: qui ogni
colpo arriva sempre nello stesso punto davanti a lui."""
import numpy as np

from padrone_moves import BOTH, CLIPS, FEET_DOWN, FEET_UP, FLOORED, GROUNDED, REST_HANDS, TRIALS, all_fours, flat, key, make, more, pace, paw, rest_down, rest_up, ring, shiver, wave
from padrone_rig import Act
from sculpt_core import V

# Quando arriva il colpo, e da che secondo è già carico (lì sta in agguato): stanno anche in data/config/padrone_fighter.tres.
SLAM_AT, SWEEP_AT, SNAP_AT, CAST_AT = .9667, .8667, .80, 1.0667
AGAIN_AT = .4333   # il secondo latrato, che parte dal primo
LOADED = dict(slam=.50, sweep=.42, snap=.36, cast=.42)
LURK = 3.0      # un giro di agguato
DASH = .42      # l'ultimo tratto, in cui il gioco lo porta sul bersaglio (leap_seconds)


def side(q):
    return (1, "L", "R") if q == "L" else (-1, "R", "L")


def stride(a, t, hits, k, front, far=1.45, back=1.25, wide=.12, lift=1.):
    """L'affondo: la zampa front fa un passo lunghissimo e pianta quando arriva il colpo, l'altra resta indietro a spingere.
    k: quanto è disteso (0-1); lift: quanto alza la zampa."""
    x = key(t, hits - DASH, 0, hits, 1)
    for q, s in BOTH:
        f = a.feet[q]
        if q == front:
            f.at = FEET_UP * V(s, 1, 1) + V(s * wide, 0, far) * k + V(0, .55 * lift * np.sin(np.pi * x), 0)
            f.lean, f.pitch = -6 * k + 30 * lift * np.sin(np.pi * x), 24 * lift * np.sin(np.pi * x)
        else:
            f.at = FEET_UP * V(s, 1, 1) + V(s * wide, 0, -back) * k
            f.lean, f.pitch = 38 * k, 5 * k
        f.knee = -.08 * k
    return a


def bound(a, t, hits, k, land):
    """Il balzo basso di una bestia: le zampe di dietro spingono e restano indietro, poi arrivano sotto. k: quanto è disteso; land:
    quanto più avanti atterra."""
    x = key(t, hits - DASH, 0, hits + .06, 1)
    push = np.sin(np.pi * x)
    for q, s in BOTH:
        f = a.feet[q]
        f.at = FEET_DOWN * V(s, 1, 1) + V(s * .06 * k, .30 * push, land * k - .70 * push * (1 - .35 * x))
        f.lean, f.pitch, f.knee = 26 * push + 6 * k, 40 * push, -.30 * push - .15 * (t < hits)
    return a


# --- In piedi ----------------------------------------------------------------------------------
def point_up(q):
    """Indica chi colpirà, col gesto di lui: il braccio lunghissimo si stende e resta lì. 1,6 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_up(Act(), t, .4)
        up = key(t, .0, 0, .50, 1, 1.10, 1, 1.6, 0)
        jab = ring(t - .50, 13, 6)
        a.move = a.move + V(.05 * s * up, -.12 * up, .16 * up)
        a.spine, a.chest = more(a.spine, (4 * up, 6 * s * up, 0)), more(a.chest, (3 * up, 11 * s * up, 3 * s * up))
        a.neck1, a.neck2, a.head = more(a.neck1, (0, -5 * s * up, 0)), more(a.neck2, (0, -5 * s * up, 3 * s * up)), more(a.head, (0, 0, 9 * s * up))
        a.jaw += 7 * up
        h = a.hands[near]
        h.reach(up, (s * (.62 + .35 * np.sin(np.pi * up)), 3.95 + .10 * jab, 3.20 + .10 * jab), (s, -.45, -.4), (s * .04, -.05, 1), (0, 1, .1))
        h.curl, h.tips = -8 * up, -6 * up
        return a
    return go


def lurking_up(t):
    """In agguato: piegato in avanti, le braccia aperte basse, le dita che si muovono. Un giro in 3 secondi."""
    a, w = Act(), 2 * np.pi / LURK
    b, small = np.sin(w * 2 * t), np.sin(w * 13 * t) * .5
    a.move = V(.06 * np.sin(w * t), -.52 + .025 * b, .05)
    a.hips, a.spine, a.chest = (5, 0, 0), (12 + .8 * b, 0, 1.5 * np.sin(w * t)), (10 - b, 0, 1.5)
    a.neck1, a.neck2 = (-6, 0, 1.5 * np.sin(w * t - .5)), (-7 + b, 0, 2 * np.sin(w * t - .8))
    a.head = (-12 - b + small, 0, 8 + 3 * np.sin(w * t - 1.2) + small)
    a.jaw, a.chatter = 7 + 2 * b, 1.4 * np.sin(w * 17 * t)
    for q, s in BOTH:
        h = a.hands[q]
        h.reach(1., (s * (1.45 + .05 * np.sin(w * t)), 1.70 + .07 * np.sin(w * 2 * t + s), 2.00), (s, .35, -.6), (-s * .25, -.45, 1), (s * .35, 1, .2))
        h.curl = 10 + 12 * np.sin(w * 2 * t + 1.6 * s)
        a.feet[q].at, a.feet[q].knee = V(s * .46, FEET_UP[1], -.38 + .25 * s), -.05
    return a


def slam_up(q):
    """La manata: il braccio si alza col gomito in alto, come una mantide; poi il corpo ci cade sopra e la schiaccia a terra. 2 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_up(Act(), t, key(t, 0, .6, .3, 0, 1.65, 0, 2, .6))
        load = key(t, 0, 0, .46, 1, .62, 1.12, SLAM_AT - .04, 0)
        drop = key(t, .56, 0, SLAM_AT, 1) ** 1.7 * (1 - key(t, 1.32, 0, 1.95, 1))
        after = ring(t - SLAM_AT, 12, 5.5)
        sink = key(t, SLAM_AT, 0, SLAM_AT + .12, 1, 1.25, 1, 1.7, 0)        # il peso arriva dopo la mano
        a.move = a.move + V(-.16 * s * load, -.30 * load - .82 * drop - .10 * sink - .05 * after, -.30 * load + .50 * drop + .06 * sink)
        a.hips = (-3 * load + 14 * drop, 4 * s * load - 4 * s * drop, 0)
        a.spine = more(a.spine, (2 * load + 16 * drop + 2 * sink, (7 * load - 6 * drop) * s, -4 * s * load))
        a.chest = more(a.chest, (-2 * load + 15 * drop + 3 * sink + 2 * after, (11 * load - 10 * drop) * s, (-6 * load + 5 * drop) * s))
        a.neck1, a.neck2 = more(a.neck1, (-8 * drop + 4 * sink, -6 * s * load + 5 * s * drop, 0)), more(a.neck2, (-10 * drop + 5 * sink, -6 * s * load + 5 * s * drop, 3 * s * load))
        a.head = more(a.head, (-14 * drop + 8 * sink + 3 * after, 0, 11 * s * load - 6 * s * drop))
        a.jaw = a.jaw + 6 * load + 14 * drop - 5 * sink
        a.chatter = 1.5 * shiver(t) * load
        stride(a, t, SLAM_AT, drop, far)
        h = a.hands[near]
        up, fly, off = key(t, 0, 0, .44, 1), key(t, .60, 0, SLAM_AT, 1) ** 1.5, key(t, 1.30, 0, 1.90, 1)
        high, low = V(s * 1.72, 4.10, 1.15), V(s * .34, FLOORED, 3.62)
        at = high * (1 - fly) + low * fly + V(s * .10, 1.35, .75) * np.sin(np.pi * fly) + V(s * .5, .55, -.2) * np.sin(np.pi * off)
        hooked = V(-s * .30, -.85, .55) * (1 - fly) + V(0, -.05, 1) * fly + V(0, .9, .3) * np.sin(np.pi * fly)
        h.reach(up * (1 - off), at, V(s, .95, -.55) * (1 - fly) + V(s, .45, -.6) * fly, hooked, V(s * .2, .55, .85) * (1 - fly) + V(0, 1, .1) * fly)
        h.curl = 26 * up * (1 - fly) - 22 * np.sin(np.pi * fly) + 3 * sink
        # l'altra mano: prima indietro a fare da contrappeso, poi regge il corpo
        o = a.hands[far]
        o.arm, o.fore = more(o.arm, (10 * load, 0, 12 * load)), more(o.fore, (-14 * load, 0, 0))
        flat(o, key(t, .70, 0, SLAM_AT + .08, 1) * (1 - key(t, 1.36, 0, 1.92, 1)), V(-s * 1.15, FLOORED, 2.15), -s)
        return a
    return go


def sweep_up(q):
    """La spazzata: si torce tutto da una parte col braccio steso, poi il busto si svita e la mano arriva per ultima. 1,95 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_up(Act(), t, key(t, 0, .6, .3, 0, 1.6, 0, 1.95, .6))
        load = key(t, 0, 0, .40, 1, .52, 1.12, SWEEP_AT - .06, 0)
        lead = key(t, .46, 0, SWEEP_AT - .04, 1, 1.30, 1, 1.85, 0)       # il busto parte prima
        swing = key(t, .50, 0, SWEEP_AT, 1, 1.16, 1.75)                  # la mano resta indietro
        off = key(t, 1.22, 0, 1.85, 1)
        a.move = a.move + V(s * (.16 * load - .14 * lead), -.35 * load - .70 * lead, -.12 * load + .34 * lead)
        a.hips = (3 * load + 6 * lead, (4 * load - 6 * lead) * s, 0)
        a.spine = more(a.spine, (4 * load + 14 * lead, (11 * load - 11 * lead) * s, 3 * s * load))
        a.chest = more(a.chest, (3 * load + 13 * lead, (14 * load - 16 * lead) * s, (5 * load - 7 * lead) * s))
        a.neck1, a.neck2 = more(a.neck1, (-8 * lead, (-10 * load + 10 * lead) * s, 0)), more(a.neck2, (-9 * lead, (-10 * load + 10 * lead) * s, 0))
        a.head = more(a.head, (-14 * lead, (-10 * load + 10 * lead) * s, (-9 * load + 8 * lead) * s))
        a.jaw = a.jaw + 4 * load + 12 * lead
        stride(a, t, SWEEP_AT, lead, far, .85, 1.05, .12, .10)
        h = a.hands[near]
        x, over = np.clip(swing, 0, 1), np.clip((swing - 1) / .75, 0, 1)
        wide, round_, mid, end = V(s * 2.95, 3.45, -.10), V(s * 3.10, 1.25, 2.60), V(s * .20, 1.02, 3.75), V(-s * .80, 1.18, 3.25)
        at = wide * (1 - x) ** 2 + 2 * x * (1 - x) * round_ + mid * x * x + (end - mid) * over
        h.reach(key(t, 0, 0, .40, 1) * (1 - off), at + V(s * .9, .1, .3) * np.sin(np.pi * off), (s, .55, -.5), V(s, -.05, .25) * (1 - x) + V(-s * .50, -.15, 1) * x * (1 - over) + V(-s, -.1, .5) * over, V(0, .55, -.8) * (1 - x) + V(s * .80, .65, .3) * x)
        h.curl = 6 * load - 14 * np.sin(np.pi * x) + 12 * over
        o = a.hands[far]
        o.arm, o.fore = more(o.arm, (-8 * load, 0, 8 * load)), more(o.fore, (-16 * load, 0, 0))
        flat(o, key(t, .60, 0, SWEEP_AT + .06, 1) * (1 - key(t, 1.30, 0, 1.82, 1)), V(-s * 1.35, FLOORED, 1.70), -s)
        return a
    return go


def snap_up(q):
    """Il morso: tira indietro la testa, poi è la testa che parte e il corpo che le va dietro, giù sulle mani. Stringe e scuote. 1,9 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_up(Act(), t, key(t, 0, .6, .3, 0, 1.55, 0, 1.9, .6))
        load = key(t, 0, 0, .36, 1, .46, 1.12, SNAP_AT - .04, 0)
        out = key(t, .40, 0, SNAP_AT, 1) ** 1.5 * (1 - key(t, 1.18, 0, 1.82, 1))
        neck = key(t, .40, 0, SNAP_AT - .03, 1) ** 1.2 * (1 - key(t, 1.10, 0, 1.60, 1))
        grip = key(t, SNAP_AT + .02, 0, SNAP_AT + .10, 1, 1.12, 1, 1.24, 0)
        rip = np.sin((t - SNAP_AT) * 19) * grip
        a.move = a.move + V(.08 * s * load + .10 * rip, -.40 * load - 1.02 * out, -.34 * load + .62 * out - .10 * grip)
        a.hips = (2 * load + 13 * out, 2 * rip, 0)
        a.spine, a.chest = more(a.spine, (5 * load + 15 * out, 3 * rip, 0)), more(a.chest, (6 * load + 13 * out, 4 * rip, 3 * s * load))
        a.neck1, a.neck2 = more(a.neck1, (-3 * load - 8 * neck, 6 * rip, 0)), more(a.neck2, (-2 * load - 8 * neck, 7 * rip, 3 * rip))
        a.head = more(a.head, (-2 * load - 17 * neck, 8 * rip, 9 * s * load * (1 - neck) + 12 * rip))
        open_ = key(t, .06, 0, .36, .75, .56, 1.15, SNAP_AT - .03, 1.1, SNAP_AT + .04, -.1, 1.6, 0)
        a.jaw, a.part = 2 + 12 * open_, 1 * np.clip(open_, 0, 1)
        a.chatter = 1.5 * shiver(t) * load
        stride(a, t, SNAP_AT, out, far, 1.0, 1.0, .20)
        for k, m in BOTH:
            h = a.hands[k]
            h.arm, h.fore = more(h.arm, (12 * load, 0, 14 * load)), more(h.fore, (-20 * load, 0, 0))
            late = .03 if k == near else 0.
            flat(h, key(t, .46, 0, SNAP_AT + late, 1) * (1 - key(t, 1.24 + late, 0, 1.84, 1)), V(m * 1.25, FLOORED, 2.20 + .25 * (k == near)) + V(m * .35, .5, .2) * np.sin(np.pi * key(t, .46, 0, SNAP_AT, 1)), m)
            h.curl = 20 * load + 3 * grip
        return a
    return go


def cast_up(t):
    """Da lontano: gonfia la schiena, il collo gli si riempie, e lo rigetta fuori piegandosi in due. 2,1 secondi."""
    a = rest_up(Act(), t, key(t, 0, .6, .3, 0, 1.6, 0, 2.1, .6))
    load = key(t, .0, 0, .42, .75, .85, 1, CAST_AT - .02, 0)
    out = key(t, .86, 0, CAST_AT, 1, 1.45, .9, 2.0, 0)
    gag = np.sin(t * 15) * key(t, .3, 0, .5, 1, .85, 1, .95, 0)
    a.move = a.move + V(0, -.18 * load - .55 * out + .05 * gag, -.24 * load + .30 * out)
    a.spine, a.chest = more(a.spine, (-4 * load + 14 * out + 1.5 * gag, 0, 0)), more(a.chest, (-5 * load + 13 * out + 2 * gag, 0, 0))
    a.neck1, a.neck2 = more(a.neck1, (4 * load - 5 * out + 2 * gag, 0, 0)), more(a.neck2, (6 * load - 8 * out + 2.5 * gag, 0, 0))
    a.head = more(a.head, (4 * load - 15 * out + 1.5 * shiver(t) * out, 0, 3 * gag))
    a.jaw = 3 + 5 * load + 13 * key(t, .84, 0, CAST_AT, 1, 1.5, .9, 1.9, 0)
    a.part = 1 * out
    a.chatter = shiver(t) * max(load, out)
    for q, s in BOTH:
        h = a.hands[q]
        k = key(t, .0, 0, .42, 1, 1.5, 1, 2.05, 0)
        h.reach(k, V(s * (1.55 + .15 * out), 1.95 + .15 * load - .50 * out, .60 - .45 * out), (s, .25, -.6), V(s * .35, -.8, .5 + .3 * out), V(s * .5, .3, -.5))
        h.curl = 24 * load - 16 * out
    return a


RUSH_WAY, RUSH_SECONDS, RUSH_DUTY, RUSH_HANDS = 3.0, 16 / 30, .38, .30


def rushing(t):
    """Corre buttato in avanti, arrampicandosi sul terreno con le mani: per un attimo smette di fingere. Mezzo secondo."""
    a, u = Act(), t / RUSH_SECONDS
    for (q, s), off in zip(BOTH, (0., .5)):
        z, up, air = pace(u + off, RUSH_WAY, RUSH_DUTY)
        f = a.feet[q]
        f.at, f.lean, f.pitch, f.knee = V(s * .36, FEET_UP[1] + .48 * up, z - .55), 22 + 14 * air, 36 * air, -.22
        z, up, air = pace(u + off + RUSH_HANDS, RUSH_WAY, RUSH_DUTY)
        b = np.radians(62 * air)
        a.hands[q].reach(1., V(s * .92, FLOORED + .70 * up, z + 1.45), (s, .45, -.7), (s * .2, -.12 - np.sin(b), np.cos(b)), (0, np.cos(b), np.sin(b)))
        a.hands[q].curl = 24 * air
    a.move = V(.05 * wave(u, 1, .1), -.62 + .07 * wave(u, 2, .1), .10)
    a.hips, a.spine, a.chest = (13, 6 * wave(u, 1), 3 * wave(u, 1)), (17, -5 * wave(u, 1), -3 * wave(u, 1)), (15, -7 * wave(u, 1), -4 * wave(u, 1, .1))
    a.neck1, a.neck2, a.head = (-9, 2 * wave(u, 1), 0), (-11, 2 * wave(u, 1), 0), (-18 + 2 * wave(u, 2), 0, 5 * wave(u, 1))
    a.jaw = 9 + 3 * wave(u, 2)
    return a


# --- A quattro zampe ---------------------------------------------------------------------------
def point_down(q):
    """Niente più gesti: abbassa le spalle, si pianta e ringhia. 1,3 secondi."""
    s, near, far = side(q)

    def go(t):
        a = all_fours(rest_down(Act(), t, .5))
        on = key(t, .0, 0, .30, 1, .9, 1, 1.3, 0)
        a.move = a.move + V(-.08 * s, -.42, -.22) * on
        a.chest = more(a.chest, (4 * on, 0, -4 * s * on))
        a.neck1, a.neck2 = more(a.neck1, (2 * on, 0, 0)), more(a.neck2, (-2 * on, 0, 3 * s * on))
        a.head = more(a.head, (-4 * on + 1.4 * shiver(t) * on, 0, 10 * s * on))
        a.jaw, a.part, a.chatter = a.jaw + 11 * on, 4 * on, 1.8 * shiver(t) * on
        return a
    return go


def scratching(t):
    """La faccia che gli pende sotto la gola lo sfiora: si irrigidisce, la annusa, la scosta con uno strattone. 1,9 secondi."""
    a = all_fours(rest_down(Act(), t, key(t, 0, 1, .3, .3, 1.5, .3, 1.9, 1)))
    down, jerk = key(t, .1, 0, .7, 1, 1.05, 1, 1.18, 0), key(t, 1.05, 0, 1.18, 1, 1.32, .7, 1.8, 0)
    a.move = a.move + V(0, -.12 * down, -.12 * down)
    a.neck1, a.neck2 = more(a.neck1, (1 * down - 3 * jerk, 5 * down - 6 * jerk, 0)), more(a.neck2, (4 * down - 4 * jerk, 7 * down - 8 * jerk, 4 * jerk))
    a.head = more(a.head, (9 * down + 1.0 * np.sin(t * 20) * down - 5 * jerk, 9 * down - 9 * jerk, 9 * down - 15 * jerk))
    a.jaw = a.jaw - 2 * down + 10 * jerk
    return a


def lurking_down(t):
    """In agguato: schiacciato fra le spalle, il muso in avanti, la bocca aperta. Un giro in 3 secondi."""
    a, w = Act(), 2 * np.pi / LURK
    b = np.sin(w * 2 * t)
    a.move = V(.05 * np.sin(w * t), -.72 + .02 * b, -.30)
    a.hips, a.spine, a.chest = (-2, 0, 0), (1 + .8 * b, 0, 1.5 * np.sin(w * t)), (5 - .8 * b, 0, -1.5 * np.sin(w * t))
    a.neck1, a.neck2, a.head = (3 + b, 0, 0), (1, 0, 2 * np.sin(w * t - .5)), (-9 - b, 0, 6 * np.sin(w * t - .8) + .6 * np.sin(w * 13 * t))
    a.jaw, a.part, a.chatter = 9 + 2 * b, 4, 1.6 * np.sin(w * 17 * t)
    return all_fours(a)


def slam_down(q):
    """La zampata: si acquatta, un braccio si alza col gomito sopra la schiena, poi balza basso e la cala con tutto il peso. 2 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_down(Act(), t, key(t, 0, .6, .3, 0, 1.6, 0, 2, .6))
        load = key(t, 0, 0, .46, 1, .60, 1.12, SLAM_AT - .04, 0)
        drop = key(t, .56, 0, SLAM_AT, 1) ** 1.5 * (1 - key(t, 1.32, 0, 1.90, 1))
        after = ring(t - SLAM_AT, 12, 5.5)
        sink = key(t, SLAM_AT, 0, SLAM_AT + .12, 1, 1.25, 1, 1.7, 0)
        a.move = a.move + V(-.22 * s * load, -.45 * load - .48 * drop - .16 * sink - .05 * after, -.50 * load + .62 * drop)
        a.hips = (-4 * load + 3 * drop, 0, 0)
        a.spine, a.chest = more(a.spine, (-3 * load + 3 * drop, 2 * s * load, 0)), more(a.chest, (-4 * load + 6 * drop + 3 * sink + 2 * after, (5 * load - 6 * drop) * s, (8 * load - 5 * drop) * s))
        a.neck1, a.neck2 = more(a.neck1, (5 * load - 34 * drop, -4 * s * load, 0)), more(a.neck2, (4 * load - 24 * drop + 3 * sink, -4 * s * load, 0))
        a.head = more(a.head, (-1 * load + 44 * drop + 5 * sink + 3 * after, 0, -9 * s * load + 5 * s * drop))
        a.jaw, a.part = a.jaw + 8 * load + 14 * drop - 6 * sink, 2 * load + 4 * drop
        a.chatter = 1.6 * shiver(t) * load
        bound(a, t, SLAM_AT, drop, .70)
        dash = np.sin(np.pi * key(t, SLAM_AT - DASH, 0, SLAM_AT + .04, 1))
        paw(a, far, REST_HANDS[far] + V(-s * .15, 0, .95) * drop + V(-s * .10, .40, .10) * dash, bend=26 * dash)
        up, fly, off = key(t, 0, 0, .44, 1), key(t, .58, 0, SLAM_AT, 1) ** 1.3, key(t, 1.32, 0, 1.86, 1)
        high, low = V(s * 1.72, 3.10, 1.78), V(s * .40, FLOORED, 3.62)
        at = (REST_HANDS[near] * (1 - up) + high * up) * (1 - fly) + low * fly + V(s * .3, .5, .2) * np.sin(np.pi * up) * (1 - fly) + V(0, .75, .45) * np.sin(np.pi * fly)
        at = at * (1 - off) + REST_HANDS[near] * off + V(s * .15, .35, 0) * np.sin(np.pi * off)
        hook = up * (1 - fly) * (1 - off)
        a.hands[near].reach(1., at, V(s * .55, .10, -1) * (1 - hook) + V(s, 1.0, -.45) * hook, V(s * .10, -.10, 1) * (1 - hook) + V(-s * .20, -.60, .8) * hook + V(0, .7, .2) * np.sin(np.pi * fly), V(0, 1, .05) * (1 - hook) + V(s * .2, .6, .85) * hook)
        a.hands[near].curl = 24 * hook - 18 * np.sin(np.pi * fly) + 3 * sink
        return a
    return go


def sweep_down(q):
    """L'artigliata di traverso: il braccio si apre tutto di lato, le spalle si svitano, la mano arriva per ultima. 1,95 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_down(Act(), t, key(t, 0, .6, .3, 0, 1.5, 0, 1.95, .6))
        load = key(t, 0, 0, .40, 1, .52, 1.12, SWEEP_AT - .06, 0)
        lead = key(t, .46, 0, SWEEP_AT - .04, 1, 1.28, 1, 1.80, 0)
        swing, off = key(t, .50, 0, SWEEP_AT, 1, 1.10, 1.7), key(t, 1.26, 0, 1.80, 1)
        past = key(t, SWEEP_AT - .02, 0, 1.10, 1, 1.26, 1, 1.80, 0)      # la mano passa dall'altra parte e si porta dietro le spalle
        a.move = a.move + V(s * (-.24 * load + .10 * lead), -.50 * load - .40 * lead, -.42 * load + .52 * lead)
        a.hips = (-3 * load, (4 * load - 4 * lead - 12 * past) * s, 0)
        a.spine, a.chest = more(a.spine, (-2 * load + 2 * lead, (6 * load - 6 * lead - 9 * past) * s, 0)), more(a.chest, (-2 * load + 5 * lead, (7 * load - 9 * lead - 7 * past) * s, (6 * load - 6 * lead) * s))
        a.neck1, a.neck2 = more(a.neck1, (3 * load - 30 * lead, (-7 * load + 7 * lead + 3 * past) * s, 0)), more(a.neck2, (3 * load - 22 * lead, (-7 * load + 7 * lead + 3 * past) * s, 0))
        a.head = more(a.head, (-1 * load + 40 * lead, (-6 * load + 6 * lead) * s, (-9 * load + 8 * lead) * s))
        a.jaw, a.part = a.jaw + 6 * load + 12 * lead, 4 * lead
        bound(a, t, SWEEP_AT, lead, .60)
        dash = np.sin(np.pi * key(t, SWEEP_AT - DASH, 0, SWEEP_AT + .04, 1))
        paw(a, far, REST_HANDS[far] + V(-s * .22, 0, .75) * lead + V(-s * .10, .40, .10) * dash, bend=26 * dash)
        up, x, over = key(t, 0, 0, .40, 1), np.clip(swing, 0, 1), np.clip((swing - 1) / .7, 0, 1)
        wide, round_, mid, end = V(s * 2.45, 3.75, .10), V(s * 2.90, .95, 3.10), V(s * .15, .95, 3.90), V(-s * 2.05, 1.05, 3.55)
        at = wide * (1 - x) ** 2 + 2 * x * (1 - x) * round_ + mid * x * x + (end - mid) * over
        at = (REST_HANDS[near] * (1 - up) + at * up) * (1 - off) + REST_HANDS[near] * off + V(s * .45, .40, .15) * np.sin(np.pi * off)
        turned = up * (1 - off)
        a.hands[near].reach(1., at, V(s * .55, .10, -1) * (1 - turned) + V(s, .75, -.6) * turned, V(s * .10, -.10, 1) * (1 - turned) + (V(s, -.1, .5) * (1 - x) + V(-s * .55, -.1, 1) * x * (1 - over) + V(-s, -.1, .45) * over) * turned, V(0, 1, 0) * (1 - turned) + (V(0, .8, -.5) * (1 - x) + V(s * .7, .7, .25) * x) * turned)
        a.hands[near].curl = 8 * load - 14 * np.sin(np.pi * x) + 12 * over * (1 - off)
        return a
    return go


def snap_down(q):
    """Il morso: si schiaccia all'indietro, poi parte lunghissimo e basso, col muso davanti a tutto. Stringe e strattona. 1,9 secondi."""
    s, near, far = side(q)

    def go(t):
        a = rest_down(Act(), t, key(t, 0, .6, .3, 0, 1.5, 0, 1.9, .6))
        load = key(t, 0, 0, .36, 1, .46, 1.12, SNAP_AT - .04, 0)
        out = key(t, .40, 0, SNAP_AT, 1) ** 1.4 * (1 - key(t, 1.28, 0, 1.86, 1))
        grip = key(t, SNAP_AT + .02, 0, SNAP_AT + .10, 1, 1.14, 1, 1.28, 0)
        rip = np.sin((t - SNAP_AT) * 19) * grip
        a.move = a.move + V(.12 * rip, -.62 * load - .67 * out, -.75 * load + .85 * out - .16 * grip)
        a.hips, a.spine = (-5 * load + 2 * out, 0, 0), more(a.spine, (-2 * load + 2 * out, 2 * rip, 0))
        a.chest = more(a.chest, (2 * load + 3 * out, 4 * rip, 3 * rip))
        a.neck1, a.neck2 = more(a.neck1, (-4 * load + 1 * out, 7 * rip, 0)), more(a.neck2, (8 * load - 3 * out, 8 * rip, 4 * rip))
        a.head = more(a.head, (-2 * load - 4 * out, 8 * rip, -8 * s * load + 15 * rip))
        open_ = key(t, .05, 0, .36, .7, .56, 1.15, SNAP_AT - .03, 1.1, SNAP_AT + .04, -.2, 1.25, -.15, 1.6, 0)
        a.jaw, a.part = 1 + 20 * open_, 6 * np.clip(open_, 0, 1)
        a.chatter = 1.6 * shiver(t) * load
        bound(a, t, SNAP_AT, out, .80)
        dash = np.sin(np.pi * key(t, SNAP_AT - DASH, 0, SNAP_AT + .04, 1))
        for k, m in BOTH:
            paw(a, k, REST_HANDS[k] + V(m * .14, 0, 1.05) * out + V(m * .08, .42, .20) * dash, bend=30 * dash)
            a.hands[k].curl = 3 * load + 4 * grip
        return a
    return go


def howl_down(a, t, load, out, gag=0.):
    """Quanto è raccolto (load) e quanto sta abbaiando (out): indietro sulle cosce con la testa fra le spalle; poi tutto in avanti,
    il collo teso, la gola aperta. Mani e zampe restano dove sono."""
    hum = shiver(t) * out
    a.move = a.move + V(0, -.06 * load - .14 * out + .04 * gag, -.26 * load + .48 * out)
    a.hips = more(a.hips, (-7 * load + 5 * out, 0, 0))
    a.spine, a.chest = more(a.spine, (-4 * load + 3 * out + 1.2 * gag, 0, 0)), more(a.chest, (-5 * load + 3 * out + 1.6 * gag, 0, 0))
    a.neck1 = more(a.neck1, (-20 * load + 11 * out + 2 * gag, 0, 0))
    a.neck2 = more(a.neck2, (-9 * load + 3 * out + 2 * gag + .6 * hum, 0, 0))
    a.head = more(a.head, (30 * load - 21 * out + 1.6 * hum, 0, 3 * gag + 1.2 * hum))
    a.jaw = max(a.jaw - 1 * load, 0) + 26 * out
    a.part, a.chatter = 9 * out, 1.0 * shiver(t) * load + 1.8 * hum
    return a


def cast_down(t):
    """Il latrato: si raccoglie all'indietro a bocca stretta, il ringhio che gli sale; poi si tende tutto in avanti e abbaia. 2,1 secondi."""
    a = all_fours(rest_down(Act(), t, key(t, 0, .6, .3, 0, 1.6, 0, 2.1, .6)))
    load = key(t, 0, 0, .42, .72, .92, 1, CAST_AT - .02, 0)
    out = key(t, .95, 0, CAST_AT, 1, 1.42, .86, 1.98, 0)
    return howl_down(a, t, load, out, np.sin(t * 15) * key(t, .3, 0, .5, 1, .85, 1, .95, 0))


def again_down(t):
    """Ancora: la testa torna indietro di scatto, e abbaia più forte. 1,5 secondi."""
    a = all_fours(rest_down(Act(), t, key(t, .9, 0, 1.5, .6)))
    load = key(t, .02, 0, .22, .62, .31, .66, AGAIN_AT - .02, 0)
    out = key(t, 0, 1, .20, .12, .32, .10, AGAIN_AT, 1.04, .86, .92, 1.42, 0)
    return howl_down(a, t + CAST_AT, load, out)


# --- L'agguato prima di un colpo: fermo dov'è già carico, e il colpo riparte da lì -------------------
def poised(way, kind):
    def go(t):
        w = 2 * np.pi / LURK
        b = np.sin(w * 2 * t)
        a = way(LOADED[kind])
        a.move = a.move + V(.02 * np.sin(w * t), .018 * b, 0)
        a.chest, a.head = more(a.chest, (.8 * b, 0, 0)), more(a.head, (-1.2 * b, 0, .9 * np.sin(w * 13 * t)))
        a.jaw, a.chatter = a.jaw + 1.5 * b, 1.3 * np.sin(w * 17 * t)
        for h in a.hands.values():
            h.curl += 7 * np.sin(w * 2 * t - 1)
        return a
    return go


for pose_, kinds, casts, lurks in (("up", (("slam", slam_up, 2.), ("sweep", sweep_up, 1.95), ("snap", snap_up, 1.9)), cast_up, lurking_up),
                                   ("down", (("slam", slam_down, 2.), ("sweep", sweep_down, 1.95), ("snap", snap_down, 1.9)), cast_down, lurking_down)):
    mine = CLIPS[pose_]
    for kind_, way_, long_ in kinds:
        for q_ in "LR":
            mine[kind_ + q_] = way_(q_), long_, False
            mine["ready_" + kind_ + q_] = poised(way_(q_), kind_), LURK, True
    if pose_ == "down":
        mine["again"] = again_down, 1.5, False
    mine["cast"], mine["ready_cast"], mine["loom"] = (casts, 2.1, False), (poised(casts, "cast"), LURK, True), (lurks, LURK, True)
CLIPS["up"].update(point=(point_up("R"), 1.6, False), pointL=(point_up("L"), 1.6, False), run=(rushing, RUSH_SECONDS, True))
CLIPS["down"].update(point=(point_down("R"), 1.3, False), pointL=(point_down("L"), 1.3, False), twitch=(scratching, 1.9, False))
