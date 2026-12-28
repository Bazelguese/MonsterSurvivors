"""Usa e getta: il Padrone rifà i gesti dell'uomo che lo teneva. Composto, poi scappa fuori la bestia, poi si ricompone."""
import numpy as np
from padrone_prove import REST, learn, head_of, man, snap
from padrone_moves import V, key, more, BOTH, FEET_UP, bump, ring, shiver, WALK_SECONDS, WALK_DUTY, WALK_WAY, wave, pace
from padrone_rig import Act, turn
from padrone_strikes import CLIPS
from padrone_proportions import between

def gaze(a, pitch=8., yaw=0., roll=0., k=1.):
    """La faccia guarda sempre te, comunque stia il corpo."""
    _, R = head_of(a)
    a.head = R.T @ turn(pitch, yaw, roll)

def behind(h, s, k=1., grip=0.):
    """Le mani dietro la schiena, da padrone; i gomiti lunghissimi restano fuori."""
    h.reach(k, (s * .20, 3.05 + .12 * s, -1.45), (s * 1., .1, -.35), (-s * .75, -.65, .05), (-s * .1, .1, -1))
    h.curl, h.tips = 18 + grip, 22 + grip

def blend(h, places, ks):
    """Una mano fra più posti: places = [(polso, gomito, dita, dorso, curl)], ks = quanto ognuno."""
    w = np.array(ks, float); w = w / max(w.sum(), 1e-6)
    mix = [sum(k * np.asarray(p[i], float) for k, p in zip(w, places)) for i in range(5)]
    h.reach(1, *mix[:4]); h.curl = h.tips = float(mix[4])

def path(t, *v):
    """Da un posto all'altro: path(t, t0, posto0, t1, posto1, ...)."""
    out = [key(t, *[x if i % 2 == 0 else np.asarray(x[j], float) for i, x in enumerate(v)]) for j in range(5)]
    return out

def go(h, places):
    h.reach(1, *places[:4]); h.curl = h.tips = float(places[4])

def BACK(s):
    return ((s * .20, 3.05 + .12 * s, -1.45), (s, .1, -.35), (-s * .75, -.65, .05), (-s * .1, .1, -1), 20.)

def stand(t, k=1.):
    a = Act(); b = np.sin(t * 1.3)
    man(a, 1.02 * k)
    a.move = V(.05 * np.sin(t * .8), -.06 + .015 * b, 0)
    a.hips = (0, 0, 2.); a.spine = more(a.spine, (.6 * b, 0, -2)); a.chest = more(a.chest, (-.9 * b, 0, -1.))
    for q, s in BOTH:
        a.feet[q].at = FEET_UP * V(s, 1, 1) + V(s * .06, 0, 0)
    a.jaw = 1.2
    return a

def beast(a, k, t, low=1., ahead=.6, bend=1.):
    """Smette di fingere: giù sulle zampe, la schiena più alta della testa, il collo che si allunga, la bocca spalancata."""
    heave = np.sin(t * 13) * k
    a.move = a.move + V(0, (-1.25 * low + .03 * heave) * k, ahead * k)
    a.hips = more(a.hips, (10 * k, 0, 0))
    a.spine, a.chest = more(a.spine, (44 * k * bend + 1.5 * heave, 0, 0)), more(a.chest, (46 * k * bend - 1.5 * heave, 0, 0))
    a.neck1, a.neck2 = more(a.neck1, (-22 * k, 0, 0)), more(a.neck2, (-34 * k, 0, 0))
    a.jaw += 24 * k; a.part += 8 * k; a.chatter += 2.2 * shiver(t) * k
    for q, s in BOTH:
        a.feet[q].at = a.feet[q].at + V(s * .34, 0, 0) * k; a.feet[q].knee = .5 * k
    return a

HANG = lambda s: ((s * 1.35, .95, 1.75), (s * 1, .7, -.5), (s * .1, -.75, .6), (s * .4, .6, .6), 26.)

def slip(a, k, t):
    """Gli scappa la bestia: le spalle salgono, il collo viene avanti, i denti battono."""
    a.move = a.move + V(0, -.30 * k, .10 * k)
    a.spine, a.chest = more(a.spine, (16 * k, 0, 0)), more(a.chest, (22 * k, 0, 5 * shiver(t) * k))
    a.neck1, a.neck2 = more(a.neck1, (-10 * k, 0, 0)), more(a.neck2, (-8 * k, 0, 0))
    a.jaw += 12 * k; a.part += 5 * k; a.chatter = 3.5 * np.sin(t * 2 * np.pi * 9) * k

def master(t):
    """Fermo, dritto, le mani dietro la schiena. Poi per un attimo gli scappa; si ricompone di colpo. 6 secondi."""
    a = stand(t)
    k = key(t, 2.95, 0, 3.12, 1, 4.55, 1, 4.66, 0)
    beast(a, k, t, 1.0, .5)
    a.chest = more(a.chest, (-5 * ring(t - 4.66, 14, 6), 0, 0))
    gaze(a, 9 - 12 * k, 0, snap(t, 0, 0, 1.2, -20, 2.5, 0, 3.45, 50, 4.5, 0, 5.1, 9))
    for q, s in BOTH:
        go(a.hands[q], path(t, 2.95, BACK(s), 3.14, HANG(s), 4.52, HANG(s), 4.68, BACK(s)))
        a.hands[q].curl += 24 * shiver(t * .5 + s) * k
    return a

def calling(t):
    """Si batte la coscia, come si chiama un cane. Tende la mano, si china, e continua a chinarsi. Poi morde. 8 secondi."""
    a = stand(t)
    pat = sum(bump(np.clip((t - x) / .34, 0, 1), .5, .5) for x in (1.05, 1.42))
    bow = key(t, 2.0, 0, 3.2, 1, 6.5, 1, 7.4, 0)
    low = key(t, 3.7, 0, 5.4, 1, 6.5, 1, 7.4, 0)
    bite = key(t, 5.50, 0, 5.64, 1, 6.2, .8, 7.1, 0)
    a.move = a.move + V(0, -.05 * pat - .15 * bow - .75 * low, .05 * bow + .25 * low + .55 * bite)
    a.hips = more(a.hips, (6 * bow + 6 * low, 0, 0))
    a.spine = more(a.spine, (3 * pat + 14 * bow + 14 * low, 0, 5 * bow)); a.chest = more(a.chest, (4 * pat + 16 * bow + 12 * low, 0, 4 * bow))
    a.neck1 = more(a.neck1, (-8 * bow - 10 * low, 0, 0)); a.neck2 = more(a.neck2, (-10 * bow - 14 * low, 0, 0))
    a.jaw += 24 * key(t, 3.8, 0, 5.4, 1, 5.60, 1, 5.70, 0); a.part = 7 * key(t, 4.4, 0, 5.4, 1, 5.62, 0)
    a.chatter = 2.5 * shiver(t) * key(t, 4.6, 0, 5.4, 1, 5.5, 0) + 3 * ring(t - 5.62, 40, 7)
    gaze(a, 8 + 4 * bow - 8 * bite, 0, snap(t, 0, 0, .9, 9, 3.4, -20, 5.5, 0, 6.9, 0))
    beast(a, bite, t, .55, 1.0, .60); a.jaw -= 22 * key(t, 5.60, 0, 5.72, 1) * bite
    beck = sum(bump(np.clip((t - x) / .5, 0, 1), .5, .5) for x in (3.1, 3.65, 4.2))
    thigh = ((.80 + .28 * pat, 2.75, .10 + .06 * pat), (1, .1, -.6), (0, -1, .15), (1, 0, .1), 6.)
    out = ((.55, 2.75 - .9 * low, 2.35 + .35 * low), (1, -.5, -.2), (-.1, .05, 1), (.1, -1, .1), 4 + 40 * beck)
    shut = ((.75, .95, 3.9), (1, -.3, -.2), (-.3, .1, 1), (.3, -1, .1), 62.)
    go(a.hands["L"], path(t, .2, BACK(1), .95, thigh, 1.85, thigh, 2.8, out, 5.5, out, 5.62, shut, 6.3, shut, 7.5, BACK(1)))
    go(a.hands["R"], path(t, 5.45, BACK(-1), 5.68, HANG(-1), 6.3, HANG(-1), 7.4, BACK(-1)))
    a.feet["L"].at = a.feet["L"].at + V(.08, 0, .55) * key(t, 2.0, 0, 2.6, 1, 6.7, 1, 7.4, 0) + V(0, .22, 0) * (bump(np.clip((t - 2.0) / .6, 0, 1), .5, .5) + bump(np.clip((t - 6.7) / .7, 0, 1), .5, .5))
    return a

def down(t):
    """«Giù!»: la mano piatta che scende, com'è stato insegnato a lui. Tu non ubbidisci. Allora ti ci mette lui. 7 secondi."""
    a = stand(t)
    up2 = key(t, 2.75, 0, 3.35, 1, 3.55, 1, 3.70, 0)
    hit = key(t, 3.55, 0, 3.74, 1, 5.0, 1, 6.1, 0)
    say = ring(t - 1.95, 12, 5) * (t > 1.95)
    a.move = a.move + V(-.05 * up2, .06 * up2 - .2 * hit, -.10 * up2 + .5 * hit)
    a.hips = more(a.hips, (8 * hit, 0, 0))
    a.spine = more(a.spine, (-8 * up2, -8 * up2, -6 * up2)); a.chest = more(a.chest, (-12 * up2, -14 * up2 - 6 * hit, -10 * up2))
    a.neck1 = more(a.neck1, (6 * up2, 0, 0)); a.neck2 = more(a.neck2, (6 * up2, 0, 0))
    a.jaw += 2 * abs(say) + 6 * up2
    beast(a, hit, t, 1.0, .5)
    gaze(a, 8 - 16 * hit, 0, snap(t, 0, 0, 2.3, -22, 2.8, 0, 4.15, 48, 5.05, 0))
    high = ((.95, 5.2, 1.9), (1, -.2, -.3), (0, .15, 1), (0, 1, -.1), 0.)
    half = ((.95, 3.7 + .10 * say, 2.2), (1, .3, -.3), (0, -.12, 1), (0, 1, .1), 0.)
    over = ((1.35, 8.1, -.6), (1, .3, .2), (.1, .8, -.5), (0, .5, 1), 10.)
    floor = ((.70, .40, 3.15), (1, .8, -.3), (0, 0, 1), (0, 1, 0), 3.)
    go(a.hands["L"], path(t, .3, BACK(1), 1.0, high, 1.5, high, 1.95, half, 2.75, half, 3.35, over, 3.55, over, 3.74, floor, 5.0, floor, 6.2, BACK(1)))
    FR = ((-1.35, .40, 2.0), (-1, .8, -.3), (-.1, 0, 1), (0, 1, 0), 6.)
    go(a.hands["R"], path(t, 3.55, BACK(-1), 3.82, FR, 5.1, FR, 6.2, BACK(-1)))
    st = key(t, 3.45, 0, 3.74, 1, 5.3, 1, 6.0, 0)
    a.feet["L"].at = a.feet["L"].at + V(.15, 0, 1.0) * st + V(0, .3, 0) * np.sin(np.pi * st) * (st < 1); a.feet["R"].at = a.feet["R"].at + V(-.1, 0, -.35) * 0
    a.feet["R"].lean = 24 * hit
    return a

def shoulder_of(a, q):
    """Dov'è la spalla in questa posa."""
    names, R, p = ["root", "hips", "spine", "chest"], np.eye(3), V(0, 0, 0)
    for d, n in zip(names, names[1:]):
        p = p + R @ (REST[n] - REST[d] + (a.move if n == "hips" else 0)); R = R @ turn(*getattr(a, n))
    return p + R @ (REST["arm" + q] - REST["chest"])

def elbow_of(a, q, way):
    """Da che parte sta il gomito perché la manica non si torca: com'è scolpito, portato lì per la via più corta."""
    R = np.eye(3)
    for n in ("hips", "spine", "chest"):
        R = R @ turn(*getattr(a, n))
    arm, fore, hand = (REST[n + q] for n in ("arm", "fore", "hand"))
    return between(R @ (hand - arm), way) @ R @ (fore - (arm + hand) / 2)

def around(az, up):
    """Un verso: az gira (0 davanti, + verso la sua sinistra), up alza."""
    z, u = np.radians([az, up])
    return V(np.sin(z) * np.cos(u), np.sin(u), np.cos(z) * np.cos(u))

HIT = 2.43      # quando la mano passa davanti

def slap(t):
    """Alza la mano e la tiene lì, e trema: si sta trattenendo. Non ci riesce: il braccio si apre tutto e spazza, teso, con tutto il
    corpo dietro. Poi ti urla addosso. Poi si aggiusta la sciarpa. 6,6 secondi."""
    a = stand(t)
    held_ = key(t, .3, 0, .95, 1, 2.26, 1, 2.40, 0)
    rage = np.clip((t - .95) / 1.3, 0, 1) ** 2 * (t < 2.3)          # quanto gli sta salendo
    wind = key(t, 1.95, 0, 2.26, 1, 2.30, 1, 2.42, 0)
    hit = float(np.interp(t, [2.28, 2.36, 2.43, 2.50, 3.9, 4.5], [0, .25, .8, 1, 1, 0]))
    if t > 3.9: hit = key(t, 3.75, 1, 4.5, 0)
    spin = float(np.interp(t, [2.28, 2.36, 2.43, 2.50, 2.60, 2.85], [-1, -.75, -.05, .75, 1.08, 1])) if t < 3.75 else key(t, 3.75, 1, 4.5, 0)
    body = spin if t > 2.28 else -(.45 * held_ + .55 * wind)
    roar = key(t, 2.72, 0, 2.86, 1, 3.55, .95, 3.85, 0)
    sh = shiver(t * 1.1)
    a.move = a.move + V(-.10 * held_ + .30 * hit, -.10 * held_ - .30 * wind - .20 * hit, .10 * held_ + .55 * hit + .30 * roar)
    a.hips = more(a.hips, (0, 26 * body, 0))
    a.spine = more(a.spine, (6 * held_ + 8 * wind, 20 * body, 0)); a.chest = more(a.chest, (5 * held_ + 7 * wind + 2 * sh * rage, 30 * body, 10 * hit * (1 - roar)))
    a.neck1 = more(a.neck1, (0, -16 * body, 0)); a.neck2 = more(a.neck2, (-6 * roar, -22 * body, 0))
    beast(a, hit, t, .42, .10, .42)
    a.move = a.move + V(-.10, -.30, .35) * roar
    a.spine, a.chest = more(a.spine, (20 * roar + 1.5 * sh * roar, -8 * roar, 0)), more(a.chest, (22 * roar, -14 * roar, 0))
    a.neck1, a.neck2 = more(a.neck1, (-14 * roar, 0, 0)), more(a.neck2, (-16 * roar, 0, 0))
    a.jaw += -20 * hit + 7 * rage + 12 * hit * (1 - roar) + 30 * roar; a.part += -4 * hit + 9 * roar
    a.chatter += 5 * sh * rage + 3 * sh * roar
    gaze(a, 10 - 12 * held_ - 10 * hit - 17 * roar + 2.5 * sh * (rage + roar), 0, snap(t, 0, 0, 1.3, 24, 2.3, 0, 2.95, -16, 3.7, 0, 5.0, -10, 5.6, 0) + 2 * shiver(t * 1.3 + 2) * rage)
    # la mano: chiusa sulla spalla opposta, poi tesa
    L, sho = a.hands["L"], shoulder_of(a, "L")
    ready = ((-.95 + .10 * sh * rage, 4.35 + .10 * shiver(t + 1) * rage, 2.45), (1, -.35, .5), (-.55, .82, -.05), (.45, .1, 1), 4 + 30 * rage)
    deep = ((-1.75, 3.75, 2.05), (.6, -.3, 1), (-.85, .45, -.2), (.2, .2, 1), 24.)
    scarf = ((.42, 4.55, 1.05), (1, -.5, -.1), (-.6, .55, .2), (.2, .1, 1), 40.)
    if t < 2.28:
        go(L, path(t, .2, BACK(1), .95, ready, 1.95, ready, 2.28, deep))
    elif t < 3.75:
        T = [2.28, 2.36, 2.43, 2.50, 2.57, 2.68, 2.90]
        az = float(np.interp(t, T, [-72, -45, 5, 66, 104, 124, 114])); up = float(np.interp(t, T, [8, -8, -22, -16, 2, 14, 8]))
        lag = float(np.interp(t, T, [-10, -34, -26, 4, 24, 16, 0]))      # la mano frusta: resta indietro, poi passa avanti
        open_ = float(np.interp(t, [2.28, 2.33, 2.38], [0, .6, 1]))
        way = around(az + 1.2 * sh * roar, up + 1.5 * shiver(t + 3) * roar)
        long = np.linalg.norm(REST["foreL"] - REST["armL"]) + np.linalg.norm(REST["handL"] - REST["foreL"])
        at = V(*deep[0]) * (1 - open_) + (sho + way * long * .992) * open_
        tan = around(az + lag + 90, 0)
        bow = elbow_of(a, "L", way)
        L.reach(1, at, bow / np.linalg.norm(bow) * open_ + V(*deep[1]) * (1 - open_), around(az + lag, up), tan)
        L.curl = L.tips = 20 * (1 - open_) - 6 * open_ + 22 * roar
    else:
        way = around(114, 8); long = 3.6
        out = (tuple(sho + way * long), tuple(elbow_of(a, "L", way)), tuple(way), tuple(around(204, 0)), 16.)
        go(L, path(t, 3.75, out, 4.5, scarf, 5.3, scarf, 6.2, BACK(1)))
        L.at = L.at + V(0, -.12, .05) * bump(np.clip((t - 4.75) / .3, 0, 1), .5, .5)
    CL = ((-1.7, 1.5, .9), (-1, .5, -.6), (-.3, -.7, .5), (-.5, .6, .3), 26.)
    go(a.hands["R"], path(t, 2.28, BACK(-1), 2.55, CL, 3.75, CL, 4.6, BACK(-1)))
    # il passo dentro il colpo
    st = key(t, 2.22, 0, 2.44, 1, 3.9, 1, 4.5, 0)
    a.feet["L"].at = a.feet["L"].at + V(.10, 0, 1.05) * st + V(0, .26, 0) * np.sin(np.pi * st)
    a.feet["R"].lean = 26 * hit; a.feet["R"].at = a.feet["R"].at + V(-.05, 0, -.25 * hit)
    return a

def leash(t):
    """Passeggia come un signore: una mano dietro la schiena, l'altra tiene un guinzaglio che non c'è. Le zampe però sono le sue."""
    a = stand(t); u = t / WALK_SECONDS
    side, drop = wave(u, 1, .07), wave(u, 2, .10)
    for (q, s), off in zip(BOTH, (0., .5)):
        z, up, air = pace(u + off, WALK_WAY["up"], WALK_DUTY); f = a.feet[q]
        f.at, f.lean, f.pitch, f.knee = V(s * .30, FEET_UP[1] + .75 * up, z - .30), 34 * air, 34 * air, -.22
    a.move = V(.12 * side, -.16 - .07 * drop, .03 * wave(u, 2, .3))
    a.hips = (0, 5 * side, -4 * side); a.spine = more(a.spine, (0, -4 * side, 4 * side)); a.chest = more(a.chest, (0, -4 * side, 2 * side))
    gaze(a, 8, 0, 0)
    tug = bump(u % 1, .62, .07)
    a.hands["L"].reach(1, (.75 + .05 * side, 3.25 + .05 * drop + .55 * tug, 1.85 - .75 * tug), (1, -.5, -.6), (-.1, -.15, 1), (.7, .7, 0)); a.hands["L"].curl = a.hands["L"].tips = 62
    behind(a.hands["R"], -1)
    return a

GESTI = dict(gFermo=(master, 6.0, False), gChiama=(calling, 8.0, False), gGiu=(down, 7.0, False), gSchiaffo=(slap, 6.6, False), gPasso=(leash, 4.8, False))
CLIPS["up"].update(GESTI)
