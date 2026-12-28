"""Usa e getta: tre caratteri di prova per il Padrone in piedi."""
import numpy as np
from padrone_moves import *
from padrone_moves import V, Act, key, more, BOTH, FEET_UP
from padrone_rig import turn, FPS
import padrone_strikes
from padrone_strikes import CLIPS

REST = {}
def learn(rig):
    REST.update(rig.rest)

def head_of(a):
    """Dove porta la testa questa posa."""
    names = ["root", "hips", "spine", "chest", "neck1", "neck2", "head"]
    R, p = np.eye(3), V(0, 0, 0)
    for d, n in zip(names, names[1:]):
        p = p + R @ (REST[n] - REST[d] + (a.move if n == "hips" else 0))
        if n != "head": R = R @ turn(*getattr(a, n))
    return p, R

def nail(a, at, face):
    """La testa sta lì, girata così, qualunque cosa faccia il corpo sotto: è il bacino che si adatta."""
    for _ in range(3):
        p, R = head_of(a); a.move = a.move + (V(*at) - p)
    a.head = R.T @ turn(*face)
    return a

def man(a, k=1.):
    """Dritto come un uomo."""
    a.spine, a.chest = more(a.spine, (-27 * k, 0, 0)), more(a.chest, (-29 * k, 0, 0))
    a.neck1, a.neck2, a.head = more(a.neck1, (-3 * k, 0, 0)), more(a.neck2, (24 * k, 0, 0)), more(a.head, (38 * k, 0, 0))
    for q, _ in BOTH:
        a.hands[q].arm = more(a.hands[q].arm, (50 * k, 0, 0))
    return a

def snap(t, *v):
    """Come key, ma il passaggio dura due fotogrammi."""
    out = []
    for i in range(0, len(v), 2):
        if i: out += [v[i] - .05, v[i - 1]]
        out += [v[i], v[i + 1]]
    return key(t, *out)

def nailed(t):
    """A: la faccia è inchiodata a mezz'aria, sotto il corpo si muove per conto suo."""
    a = Act()
    side = 1.35 * key(t, 1.0, 0, 1.9, 1, 2.3, 1, 3.3, -1, 3.7, -1, 4.5, 0)
    low = key(t, 4.4, 0, 5.9, 1, 7.3, 1, 8.6, 0)
    b = np.sin(t * 1.57)
    yaw = snap(t, 0, 0, 6.35, 12, 7.25, 0)
    roll = snap(t, 0, 0, 2.95, -24, 4.2, 0, 6.35, 38, 7.25, 0)
    a.hips = (3 * low, 9 * side, -9 * side)
    a.spine = (2 + 1. * b - 20 * low, -12 * side, 15 * side)
    a.chest = (3 - 1.2 * b - 22 * low, -8 * side, 13 * side)
    a.neck1, a.neck2 = (-2 + 6 * low, 4 * side, -9 * side), (2 + 15 * low, 4 * side, -8 * side)
    a.jaw = 2
    nail(a, (0, 4.42, 1.42), (0, yaw, roll))
    for q, s in BOTH:
        h, f = a.hands[q], a.feet[q]
        f.at = FEET_UP * V(s, 1, 1) + V(s * .30 * low, 0, 0); f.knee = .55 * low
        h.arm, h.fore = (-6 * side * s + 30 * low, 0, 12 * low + 7 * side * s), (-4 - 12 * low, 0, 0)
        h.curl = 10 + 10 * low
    return a

def begging(t):
    """B: un cane ritto sulle zampe di dietro. Annusa, si scrolla, sta per cadere; poi si ricorda di fingere."""
    a = Act()
    dog = key(t, 0, 1, 6.9, 1, 7.6, 0)          # poi fa l'uomo
    step = [bump(np.clip((t - k) / .42, 0, 1), .5, .5) for k in (.55, .95, 1.35, 3.0, 3.4)]
    sway = np.sin(t * 2.6) * dog
    sniff = key(t, 1.7, 0, 1.95, 1, 2.9, 1, 3.2, 0)
    shake = key(t, 3.95, 0, 4.15, 1, 4.95, 1, 5.35, 0)
    w = np.sin((t - 3.95) * 2 * np.pi * 4.2)
    w2 = np.sin((t - 3.95) * 2 * np.pi * 4.2 - 1.1)
    tip = key(t, 5.45, 0, 5.95, 1, 6.2, 1, 6.75, 0)      # cade in avanti, quasi
    man(a, .42 * dog * (1 - .7 * tip) + 1.0 * (1 - dog))
    a.move = V(.10 * sway, -.62 * dog - .10 * abs(w) * shake - .25 * tip, .06 * np.sin(t * 1.9) * dog + .15 * tip)
    a.hips = more(a.hips, (0, 6 * w2 * shake, 3 * sway + 5 * w2 * shake))
    a.spine = more(a.spine, (5 * tip, 8 * w * shake, -4 * sway)); a.chest = more(a.chest, (4 * tip, 13 * w * shake, 2 * sway + 5 * w * shake))
    a.neck1 = more(a.neck1, (-5 * sniff, 10 * w2 * shake, 0)); a.neck2 = more(a.neck2, (-8 * sniff, 14 * w2 * shake + 9 * np.sin(t * 5) * sniff, 0))
    tilt = snap(t, 0, 0, .35, 20, 1.55, -16, 1.75, 0, 5.4, 0)
    a.head = more(a.head, (-14 * sniff + 3 * np.sin(t * 31) * sniff - 8 * tip, 9 * np.sin(t * 5 - .5) * sniff, tilt + 24 * np.sin((t - 3.95) * 2 * np.pi * 4.2 - 2) * shake))
    a.jaw = 3 + 5 * tip + 4 * shake
    p, _ = head_of(a)
    for q, s in BOTH:
        f, h = a.feet[q], a.hands[q]
        up = step[0] + step[2] + step[4] if s > 0 else step[1] + step[3]
        f.at = FEET_UP * V(s, 1, 1) + V(s * .06, .60 * up, .22 * up); f.pitch = 26 * up; f.lean = 14 * up
        k = dog * (1 - .75 * tip)
        h.reach(k, (s * (.52 + .10 * w * shake), 3.05 + .55 * (1 - tip) + .10 * up + .08 * w2 * shake * s + .06 * np.sin(t * 2.6 + s), 1.30), (s * .9, -.5, -.6), (s * .1, -1, .30), (0, .35, 1))
        h.curl, h.tips = 14 * dog + 6, 26 * dog + 4
        h.arm, h.fore = more(h.arm, (-22 * tip, 0, 0)), (-10 * tip - 6, 0, 0)
    a.shake = shake
    return a

def orders(t):
    """C: copia il domatore. Lo stesso ordine quattro volte, e ogni volta il corpo lo fa più sbagliato."""
    a = Act()
    starts = (1.0, 3.0, 4.75, 6.15)
    dead = 1.
    man(a, 1.)
    n = sum(t >= s for s in starts)
    u = t - starts[n - 1] if n else 0.
    fast = (1.3, 1.3, .85, .7)[max(n - 1, 0)]
    draw = key(u, 0, 0, .19 * fast, 1, .31 * fast, 0) if n else 0.
    ends = (1.15, 1.05, .95, 1.75)[max(n - 1, 0)]
    aim = key(u, .19 * fast, 0, .33 * fast, 1, ends, 1, ends + .28, 0) if n else 0.
    ring_ = ring(u - .33 * fast, 13, 7) * (u > .33 * fast) if n else 0.
    fold = key(t, 4.80, 0, 4.98, 1, 5.75, 1, 6.05, 0)
    broken = key(t, 6.2, 0, 6.42, 1, 7.75, 1, 7.95, 0)
    tilt = snap(t, 0, 0, 2.2, 13, 2.95, 0, 3.85, -24, 4.7, 0, 5.15, 30, 6.1, 0, 6.7, -38, 7.9, 0)
    a.move = V(0, -.16 - .10 * aim, .10 * aim - .06 * draw)
    a.hips = (2 * aim, -14 * aim * (1 - fold), 0)
    a.spine = more(a.spine, (34 * fold - 6 * broken, -4 * aim + 7 * draw, 16 * broken)); a.chest = more(a.chest, (40 * fold - 8 * broken, -9 * aim + 12 * draw, 22 * broken))
    a.neck1 = more(a.neck1, (-10 * fold, 10 * aim, -10 * broken)); a.neck2 = more(a.neck2, (-16 * fold, 8 * aim, -8 * broken))
    a.head = more(a.head, (-22 * fold, 8 * aim, tilt))
    a.jaw = 1.5
    a.chatter = 2.5 * shiver(t) * key(t, 6.7, 0, 6.9, 1, 7.7, 1, 7.8, 0)
    L, R = a.hands["L"], a.hands["R"]
    # In guardia come il domatore: la mano del guantone davanti al petto.
    guard = V(.55, 3.65, 1.05)
    front = V(1.15, 4.55 + .05 * ring_, 3.05) * (1 - fold) + V(.62, 3.75, 3.55) * fold
    wrong = V(1.7, 7.6 + .06 * shiver(t * 2), -1.6)
    front = front * (1 - broken) + wrong * broken
    at = guard + (V(.95, 4.0, .45) - guard) * draw + (front - guard) * aim
    L.reach(1, at, V(1, -.75, -.4) * (1 - broken) + V(1, .6, .9) * broken, V(.12, .05 + .5 * (1 - aim), 1) * (1 - broken) + V(.5, .9, -.6) * broken, V(.25, 1, .1))
    L.curl, L.tips = 24 * (1 - aim), 18 * (1 - aim)
    R.arm, R.fore, R.curl = more(R.arm, (6 * aim, 0, -2)), (-7, 0, 0), 9
    a.feet["L"].at = FEET_UP + V(.05, 0, .42); a.feet["R"].at = FEET_UP * V(-1, 1, 1) + V(-.05, 0, -.22)
    return a

PROVE = dict(provaA=(nailed, 9.0, False), provaB=(begging, 9.0, False), provaC=(orders, 9.0, False))
CLIPS["up"].update(PROVE)
