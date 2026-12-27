"""I movimenti del Padrone. Per ora solo come sta fermo (passo P1) e le pose di prova che servono a cercare gli incastri; gli
altri arrivano col passo P2. Una posa è {osso: (rotazione, spostamento)}, in gradi: x piega avanti, y gira, z inclina di lato."""
import numpy as np

from sculpt_core import V

FPS = 30


def pose(**bones):
    out = {}
    for name, value in bones.items():
        angle, move = (value[:3], value[3:]) if len(value) == 6 else (value, (0, 0, 0))
        out[name] = (turn(*angle), V(*move))
    return out


def turn(x, y, z):
    a, b, c = np.radians([x, y, z])
    rx = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    ry = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    rz = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return ry @ rx @ rz


def wave(t, times, late=0.):
    """Va e torna, times volte nel giro."""
    return np.sin(2 * np.pi * (t * times - late))


def bump(t, at, wide):
    """Un gesto che sale e torna, una volta nel giro."""
    d = abs((t - at + .5) % 1 - .5) / wide
    return np.cos(min(d, 1) * np.pi / 2) ** 2


def standing(t):
    """In piedi: troppo fermo per essere una persona. Respira dal muso, e ogni tanto la testa scatta di lato e ci resta."""
    b, look = wave(t, 3), bump(t, .38, .10) + bump(t, .48, .10)
    look = min(look, 1.)
    chatter = bump(t, .74, .10) * wave(t, 34)
    return pose(spine=(.6 * b, 0, .5 * wave(t, 1)), chest=(-1.2 * b, 1.2 * wave(t, 1, .1), 0), neck1=(.8 * b, 5 * look, 0), neck2=(-.5 * b, 6 * look, 0), head=(-1.0 * b - 3 * look, 9 * look, -11 * look),
                jawL=(1.6 + 1.6 * b + 2.2 * chatter, 0, 0), jawR=(1.6 + 1.6 * wave(t, 3, .03) + 2.2 * chatter, 0, 0),
                armL=(-1.0 * b, 0, .8 * wave(t, 1, .2)), armR=(-1.0 * wave(t, 3, .06), 0, -.8 * wave(t, 1, .2)), foreL=(1.2 * wave(t, 2, .1), 0, 0), foreR=(1.2 * wave(t, 2, .3), 0, 0),
                fingersL=(0, 0, 5 * bump(t, .62, .12)), tipsL=(0, 0, 6 * bump(t, .64, .12)), fingersR=(0, 0, -5 * bump(t, .16, .12)), tipsR=(0, 0, -6 * bump(t, .18, .12)),
                tail1=(1.5 * wave(t, 2), 0, 3 * wave(t, 1)), tail2=(0, 0, 4 * wave(t, 1, .08)), tail3=(0, 0, 5 * wave(t, 1, .16)), tail4=(0, 0, 6 * wave(t, 1, .24)),
                scarf1=(-1 + 1.5 * wave(t, 2, .1), 0, 2 * wave(t, 1, .3)), scarf2=(1.5 * wave(t, 2, .2), 0, 2.5 * wave(t, 1, .4)),
                flapB=(1.5 + 1.2 * wave(t, 2, .2), 0, 1. * wave(t, 1)), flapSL=(1. * wave(t, 2, .3), 0, .6 * wave(t, 1)), flapSR=(1. * wave(t, 2, .35), 0, .6 * wave(t, 1)))


def crawling(t):
    """A quattro zampe: la testa fiuta e cerca, la bocca non si chiude mai, la faccia di lui dondola in ritardo."""
    b, seek = wave(t, 4), wave(t, 1)
    snap = bump(t, .60, .05)
    return pose(spine=(0, 0, 0, 0, .012 * b, 0), chest=(0, 0, 0, 0, -.012 * b, 0), neck1=(1.0 * b, 6 * seek, 0), neck2=(2 + 1.5 * b, 8 * wave(t, 1, .04), 2 * seek), head=(-2 - 2 * b - 4 * snap, 8 * wave(t, 1, .08), 5 * wave(t, 1, .1)),
                jawL=(2 * b + 5 * snap, 0, 0), jawR=(2 * wave(t, 4, .03) + 5 * snap, 0, 0),
                face=(2 * wave(t, 2, .2), 5 * wave(t, 1, .22), 3 * wave(t, 2, .3)), scarf1=(1.5 * wave(t, 2, .15), 0, 2 * wave(t, 1, .2)), scarf2=(2 * wave(t, 2, .25), 0, 3 * wave(t, 1, .3)),
                tail1=(2 * wave(t, 2), 0, 5 * wave(t, 2)), tail2=(0, 0, 6 * wave(t, 2, .08)), tail3=(0, 0, 7 * wave(t, 2, .16)), tail4=(0, 0, 8 * wave(t, 2, .24)),
                flapFL=(0, 0, 1.5 + 1.5 * wave(t, 4, .1)), flapFR=(0, 0, -1.5 - 1.5 * wave(t, 4, .15)), flapSL=(0, 0, 1.5 + 1.5 * wave(t, 4, .2)), flapSR=(0, 0, -1.5 - 1.5 * wave(t, 4, .25)), flapB=(1.5 + 1.2 * wave(t, 2, .2), 0, 0))


def looped(way, seconds):
    n = int(seconds * FPS)
    return [way(k / n) for k in range(n + 1)], True


MOVES = dict(up=dict(idle=looped(standing, 8.)), down=dict(idle=looped(crawling, 6.)))


def trial(**bones): return [pose(**bones)], False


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
