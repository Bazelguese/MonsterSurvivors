"""Il Padrone nella tana (passo P5), in piedi: la mano che resta piantata, la rabbia, il sonno, e quando a terra rialza il volto.
Stessa grammatica di padrone_master.py: composto e lento, poi gli scappa la bestia. Non imita il domatore e non gli dà ordini: deve solo fare
paura (Davide, 2026-12-28)."""
import numpy as np

from padrone_master import BACK, CLAW, SIDE, beast, gaze, mirrored, once, path, put, slam, snap, stand
from padrone_moves import BOTH, CLIPS, downed_up, key, more, ring, shiver
from padrone_rig import mix, turn

PINNED, ASLEEP, ROAR, WAKE, STIR, SNIFF = 3., 4., 1.9, 1.3, 4., 12.


def pinned(t):
    """La mano sinistra è rimasta giù: tira con la schiena, e non viene. Fra uno strappo e l'altro alza la faccia e ti fissa. 3 secondi."""
    a = slam(1.20)
    tug = once(t, .30, .42) + once(t, .78, .46) + 1.2 * once(t, 2.05, .50)
    look = key(t, 1.25, 0, 1.42, 1, 1.86, 1, 2.05, 0)
    b = np.sin(2 * np.pi * t / PINNED * 2)
    a.move = a.move + np.array([-.07 * tug, .09 * tug + .015 * b, -.16 * tug])
    a.spine = more(a.spine, (-5 * tug + b, 0, -2 * tug))
    a.chest = more(a.chest, (-6 * tug - b, -5 * tug, -3 * tug))
    a.jaw, a.chatter = a.jaw - 5 * look, 1.2 * shiver(t) * np.clip(tug, 0, 1)
    return gaze(a, -5 - 6 * tug + 7 * look, 0, -9 * tug + snap(t, 0, 0, 1.40, 24, 1.95, 0))


def raging(t):
    """Metà barra: resta dritto e immobile, solo la testa si inclina. Poi gli scappa tutta insieme, addosso a te; e si ricompone. 1,9 secondi."""
    a = stand(t)
    k = key(t, .62, 0, .74, 1, 1.46, 1, 1.62, 0)
    back = ring(t - 1.62, 14, 6)
    beast(a, k, t, .80, .65, .85, 0, 1.4)
    a.chest = more(a.chest, (-4 * back, 0, 0))
    a.chatter += .9 * shiver(t + 2) * k
    for q, s in BOTH:
        wide = (s * 1.80, 2.0, 1.15), *CLAW(s)[1:]
        put(a.hands[q], path(t, .40, BACK(s), .60, SIDE(s), .80, wide, 1.40, wide, 1.64, SIDE(s), 1.88, BACK(s)))
        a.hands[q].curl += 10 * shiver(t * .6 + s) * k
    return gaze(a, 9 - 16 * k, 0, snap(t, 0, 0, .30, -22, .70, 0) + 5 * shiver(t * .7) * k)


def slack(t, k=1.):
    """La testa pesa e se lo porta giù: dorme in piedi, come i cavalli."""
    a = stand(0)
    b = np.sin(2 * np.pi * t / ASLEEP)
    a.move = a.move + np.array([0, -.10 * k + .02 * b, -.10 * k])
    a.spine, a.chest = more(a.spine, ((17 + 1.2 * b) * k, 0, 2 * k)), more(a.chest, ((14 - 1.4 * b) * k, 0, 2 * k))
    a.neck1, a.neck2 = more(a.neck1, (3 * k, 0, 0)), more(a.neck2, ((5 + b) * k, 0, 2 * k))
    a.jaw = 1.5 + (4 + 2 * b) * k
    return a


def sleeping(t):
    """Dorme in piedi: la testa pende, respira. 4 secondi."""
    return gaze(slack(t), 46 + 2 * np.sin(2 * np.pi * t / ASLEEP), 0, 10)


def waking(t):
    """Sveglio di colpo: la testa su a scatti, il corpo dopo. 1,3 secondi."""
    k = 1 - key(t, .30, 0, 1.15, 1)
    return gaze(slack(0, k), snap(t, 0, 46, .20, 30, .42, 9), 0, snap(t, 0, 10, .20, -16, .60, -16, .95, 0))


def stirring(t):
    """A terra, finito. Poi la testa si rialza a scatti finché la faccia è diritta davanti a te, e resta lì. 4 secondi."""
    a = downed_up(0)
    k = snap(t, 0, 0, .50, .45, .75, .72, 1.05, 1)
    b = np.sin(2 * np.pi * t / STIR)
    a.neck1, a.neck2 = more(a.neck1, (-9 * k, 0, 2 * k)), more(a.neck2, (-15 * k + .6 * b, 0, 3 * k))
    a.jaw += 4 * once(t, .45, .8)
    low, high = turn(*downed_up(0).head), gaze(a, 4 + .6 * b, 0, snap(t, 0, 0, .75, 14, 1.3, 0)).head
    a.head = mix(low, high, k)
    return a


def sniffing(t):
    """L'ingresso: fermo, poi si china senza un rumore finché il muso è all'altezza di chi ha davanti. Lo annusa, a strappi. Poi non si muove
    più: la testa si inclina, piano. 12 secondi: 0-3 si china, 3-5 scende, 5,2-7,4 annusa, da 8 la testa si inclina."""
    a = stand(0)
    bow, low = key(t, .5, 0, 3., 1), key(t, 2.8, 0, 5., 1)
    fnf = sum(once(t, at, .24) for at in (5.25, 5.55, 5.80, 6.50, 6.72, 7.15))
    b = np.sin(2 * np.pi * t / 4) * (1 - .6 * np.clip(fnf, 0, 1))
    tilt = key(t, 8., 0, 9.6, 1)
    a.move = a.move + np.array([0, -.10 * bow - .26 * low + .015 * b, -.10 * bow - .25 * low])
    a.hips = more(a.hips, (10 * bow + 4 * low, 0, 0))
    a.spine, a.chest = more(a.spine, (25 * bow + 17 * low + .7 * b, 0, 0)), more(a.chest, (23 * bow + 15 * low - .8 * b, 0, 0))
    a.neck1, a.neck2 = more(a.neck1, (-24 * bow + 13 * low + 6 * fnf, 0, 0)), more(a.neck2, (-25 * bow + 11 * low - 9 * fnf, 0, 0))
    a.jaw, a.part = 2 + 3 * bow + 1.5 * fnf, 1.5 * fnf
    for q, s in BOTH:
        # il sedere scende e va indietro: le mani restano dietro la giacca
        a.hands[q].at = a.hands[q].at + np.array([0, -.10, -.42]) * low + np.array([0, 0, -.06]) * bow
        a.hands[q].curl += 8 * np.sin(2 * np.pi * t / 3 + s) * low
    return gaze(a, 9 + 3 * bow + 14 * low - 9 * fnf, 0, 8 * bow - 6 * low + 20 * tilt)


CLIPS["up"].update(sniff=(sniffing, SNIFF, False), stuckL=(pinned, PINNED, True), stuck=(mirrored(pinned), PINNED, True), roar=(raging, ROAR, False), asleep=(sleeping, ASLEEP, True), wake=(waking, WAKE, False),
                   stir=(stirring, STIR, False))
