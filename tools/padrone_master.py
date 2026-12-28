"""Il Padrone in piedi: rifà i gesti con cui il suo padrone trattava lui (deciso da Davide il 2026-12-28: "deve imitare l'umano che lo
teneva ma deve restare mostruoso"). Ogni gesto ha tre tempi: composto e lento, come un uomo; poi gli scappa la bestia, in due o tre
fotogrammi; poi si ricompone, come se niente fosse. A quattro zampe non finge più: quei movimenti restano in padrone_moves.py e
padrone_strikes.py. I tempi dei colpi sono quelli di padrone_strikes.py: li legge anche il gioco.
Le mosse di lato si scrivono con la mano sinistra; mirrored() fa le altre."""
import numpy as np

from padrone_moves import BOTH, CLIPS, FEET_UP, HANDS_DOWN, WALK_DUTY, WALK_SECONDS, WALK_WAY, bump, falling_up, flat, key, more, pace, ring, rising_up, shiver, smoothing, tearing, wave
from padrone_proportions import PLACES, between
from padrone_rig import Act, mix, turn
from padrone_strikes import AGAIN_AT, CAST_AT, LOADED, LURK, SLAM_AT, SNAP_AT, SWEEP_AT
from sculpt_core import V, unit

REST = {n: V(*at) for n, at in PLACES["up"].items() if len(at) == 3}
BODY = ("hips", "spine", "chest")
CHAIN = BODY + ("neck1", "neck2", "head")
IDLE, ORDER, STEP = 8., 6., 2 * np.pi / 8      # quanto durano fermo e richiamo; un'onda di tutto il giro di fermo


WIDEST = 17.       # oltre, le radici dei denti escono dalla gengiva


# --- Attrezzi ----------------------------------------------------------------------------------
def place_of(a, upto):
    """(dov'è, com'è girato) un osso del busto o del collo in questa posa."""
    r, p, dad = np.eye(3), V(0, 0, 0), None
    for n in CHAIN:
        p = p + r @ (REST[n] - (REST[dad] if dad else 0) + (a.move if n == "hips" else 0))
        dad = n
        if n == upto and n == "head":
            return p, r
        r = r @ turn(*getattr(a, n))
        if n == upto:
            return p, r


def shoulder(a, q):
    p, r = place_of(a, "chest")
    return p + r @ (REST["arm" + q] - REST["chest"])


def gaze(a, pitch=8., yaw=0., roll=0.):
    """La faccia guarda avanti, comunque stia il corpo. Va chiamata per ultima: da qui la testa è una rotazione, non tre angoli."""
    _, r = place_of(a, "head")
    a.head = r.T @ turn(pitch, yaw, roll)
    a.jaw = min(a.jaw, WIDEST)
    return a


def snap(t, *v):
    """Come key, ma ogni passaggio è uno scatto."""
    out = [v[0], v[1]]
    for i in range(2, len(v), 2):
        out += [v[i] - .07, v[i - 1], v[i], v[i + 1]]
    return key(t, *out)


def once(t, at, long):
    """Va e torna una volta, da at, in long secondi."""
    return np.sin(np.pi * np.clip((t - at) / long, 0, 1)) ** 2


def held(place):
    """Com'è girata una mano in un posto: colonne dita, dorso, lato."""
    f = unit(V(*place[2]))
    b = unit(V(*place[3]) - f * (V(*place[3]) @ f))
    return np.stack([f, b, np.cross(f, b)], 1)


def path(t, *v):
    """Una mano da un posto all'altro: path(t, t0, posto0, t1, posto1, ...). Nei posti di passaggio non si ferma; gira per la via più corta."""
    times, places = v[::2], v[1::2]
    if t <= times[0] or len(times) == 1:
        return [np.asarray(x, float) for x in places[0]]
    if t >= times[-1]:
        return [np.asarray(x, float) for x in places[-1]]
    i = int(np.searchsorted(times, t, "right")) - 1
    long = times[i + 1] - times[i]
    x = (t - times[i]) / long
    ease = x * x * (3 - 2 * x)

    def speed(k, j):
        if k in (0, len(times) - 1):
            return 0.
        a, b, c = (np.asarray(places[n][j], float) for n in (k - 1, k, k + 1))
        if np.allclose(a, b) or np.allclose(b, c):
            return 0.
        return (c - a) / (times[k + 1] - times[k - 1])

    def go(j):
        a, b = np.asarray(places[i][j], float), np.asarray(places[i + 1][j], float)
        return a * (1 - ease) + b * ease + long * (speed(i, j) * x * (1 - x) ** 2 - speed(i + 1, j) * x * x * (1 - x))
    f = mix(held(places[i]), held(places[i + 1]), ease)
    return [go(0), go(1), f[:, 0], f[:, 1], go(4)]


def put(h, place):
    """Un posto: (polso, gomito, dita, dorso, quanto sono chiuse)."""
    h.reach(1, *place[:4])
    h.curl = h.tips = float(place[4])


def straight(a, q, way, lag, curl, share=.992):
    """Il braccio teso verso way. lag: di quanto la mano resta indietro o passa avanti."""
    r = place_of(a, "chest")[1]
    arm, fore, hand = REST["arm" + q], REST["fore" + q], REST["hand" + q]
    long = np.linalg.norm(fore - arm) + np.linalg.norm(hand - fore)
    # il gomito dove lo porta la via più corta: così la manica non si torce
    elbow = between(r @ (hand - arm), way) @ r @ (fore - (arm + hand) / 2)
    az, up = np.degrees(np.arctan2(way[0], way[2])), np.degrees(np.arcsin(np.clip(way[1], -1, 1)))
    return shoulder(a, q) + way * long * share, unit(elbow), around(az + lag, up), around(az + lag + 90, 0), curl


def around(az, up):
    """Un verso: az gira (0 avanti, + verso la sua sinistra), up alza."""
    z, u = np.radians([az, up])
    return V(np.sin(z) * np.cos(u), np.sin(u), np.cos(z) * np.cos(u))


def mirrored(way):
    """Lo stesso movimento con l'altra mano."""
    m, x = np.diag([-1., 1, 1]), V(-1, 1, 1)

    def flip(v):
        return m @ v @ m if isinstance(v, np.ndarray) and v.ndim == 2 else (v[0], -v[1], -v[2])

    def go(t):
        a = way(t)
        a.move = a.move * x
        for n in CHAIN:
            setattr(a, n, flip(getattr(a, n)))
        a.feet, a.hands = {"L": a.feet["R"], "R": a.feet["L"]}, {"L": a.hands["R"], "R": a.hands["L"]}
        for f in a.feet.values():
            f.at = None if f.at is None else V(*f.at) * x
        for h in a.hands.values():
            if h.k > 0:
                h.at, h.pole, h.fingers, h.back = h.at * x, h.pole * x, h.fingers * x, h.back * x
        return a
    return go


# --- Le due pose di sempre ---------------------------------------------------------------------
def BACK(s):
    """Le mani raccolte dietro, in basso: con braccia così lunghe arrivano sotto la giacca, e da lì oscillano dalla spalla. Tenute
    più in alto i gomiti spuntavano come ali, e ogni gesto cominciava con una frustata (Davide, 2026-12-28)."""
    return (s * .24, 1.42 + .10 * s, -1.30), (s * .8, .05, -.6), (-s * .45, -.9, .05), (-s * .1, .1, -1), 20.


def SIDE(s):
    """Dove passa la mano per uscire da dietro la schiena: il braccio pende di fianco."""
    return (s * 1.50, 1.30, -.55), (s * .7, .1, -.8), (s * .1, -1, .1), (s, .1, -.45), 14.


def CLAW(s):
    """La mano quando gli scappa la bestia: aperta, bassa, davanti."""
    return (s * 1.40, 1.05, 1.70), (s, .7, -.5), (s * .1, -.70, .65), (s * .4, .6, .6), 24.


def upright(a, k=1.):
    """Dritto come un uomo, sopra la schiena curva che ha."""
    a.spine, a.chest = more(a.spine, (-27.5 * k, 0, 0)), more(a.chest, (-29.5 * k, 0, 0))
    a.neck1, a.neck2, a.head = more(a.neck1, (14 * k, 0, 0)), more(a.neck2, (24 * k, 0, 0)), more(a.head, (21 * k, 0, 0))
    for q, _ in BOTH:
        a.hands[q].arm = more(a.hands[q].arm, (50 * k, 0, 0))
    return a


def stand(t):
    """In piedi, il peso su una gamba, il respiro lento."""
    a, b, sway = Act(), np.sin(2 * STEP * t), np.sin(STEP * t)
    upright(a)
    a.move = V(.05 * sway, -.46 + .015 * b, 0)
    a.hips, a.spine, a.chest = (0, 0, 2.), more(a.spine, (.6 * b, 0, -2)), more(a.chest, (-.9 * b, 0, -1))
    a.jaw = 1.2 + .5 * b
    for q, s in BOTH:
        a.feet[q].at = FEET_UP * V(s, 1, 1)
        put(a.hands[q], BACK(s))
    return a


def beast(a, k, t, low=1., ahead=.6, bend=1., wide=0., mouth=1.):
    """Smette di fingere: giù, la schiena più alta della testa, il collo che si allunga, la bocca spalancata.
    wide: quanto allarga le zampe (solo se in quel momento stacca da terra)."""
    heave = np.sin(t * 12) * k
    a.move = a.move + V(0, (-1.20 * low + .40 + .025 * heave) * k, ahead * k)
    a.hips = more(a.hips, (20 * k, 0, 0))
    a.spine, a.chest = more(a.spine, (33 * k * bend + 1.2 * heave, 0, 0)), more(a.chest, (45 * k * bend - 1.2 * heave, 0, 0))
    a.neck1, a.neck2 = more(a.neck1, (-37 * k, 0, 0)), more(a.neck2, (-32 * k, 0, 0))
    a.jaw, a.part, a.chatter = a.jaw + 18 * k * mouth, a.part + 6 * k * mouth, a.chatter + 1.3 * shiver(t) * k
    for q, s in BOTH:
        a.feet[q].at = a.feet[q].at + V(s * wide * k, 0, 0)
        a.feet[q].knee = .20 * k
    return a


def step(a, q, k, way, lift=.28):
    """Un passo di way, a k (0-1)."""
    a.feet[q].at = a.feet[q].at + V(*way) * k + V(0, lift * np.sin(np.pi * k), 0)
    a.feet[q].pitch += 22 * np.sin(np.pi * k)


# --- Aspetta -----------------------------------------------------------------------------------
def standing(t):
    """Fermo, le mani dietro la schiena, e ti guarda. Ogni tanto la testa si inclina di scatto. Poi per un attimo sta per
    scappargli: le spalle salgono, le dita si contorcono, e si riprende. 8 secondi."""
    a = stand(t)
    slip = key(t, 5.1, 0, 5.35, 1, 5.95, 1, 6.15, 0)
    back = ring(t - 6.15, 14, 6)
    beast(a, .20 * slip, t, .8, .5, 1., 0, 1.3)
    a.chest = more(a.chest, (-3 * back, 0, 0))
    for q, s in BOTH:
        a.hands[q].curl += 16 * slip * np.sin(t * 9 + s)
    return gaze(a, 9 - 3 * slip, 0, snap(t, 0, 0, 1.7, -17, 3.6, 0, 5.4, 12, 6.1, 0))


def calling(t):
    """Ti chiama come si chiama un cane: si batte la coscia, tende la mano, aspetta. Nessuno viene. Crolla, trema; e di colpo è di
    nuovo in piedi, le mani dietro la schiena. 6 secondi."""
    a = stand(t)
    pat = once(t, .72, .30) + once(t, 1.05, .30)
    bow = key(t, 1.4, 0, 2.2, 1, 3.95, 1, 4.1, 0)
    k = key(t, 3.95, 0, 4.10, 1, 4.85, 1, 4.98, 0)
    a.move = a.move + V(0, -.05 * pat - .16 * bow, .05 * bow)
    a.hips = more(a.hips, (6 * bow, 0, 0))
    a.spine, a.chest = more(a.spine, (3 * pat + 14 * bow, 0, 4 * bow)), more(a.chest, (4 * pat + 16 * bow - 5 * ring(t - 4.98, 14, 6), 0, 3 * bow))
    a.neck1, a.neck2 = more(a.neck1, (-21 * bow, 0, 0)), more(a.neck2, (-28 * bow, 0, 0))
    beast(a, k, t, 1., .45)
    beck = once(t, 2.3, .5) + once(t, 2.85, .5)
    thigh = (1.06 + .24 * pat, 1.62, .42 + .10 * pat), (1, .1, -.7), (0, -1, .15), (1, 0, .1), 6.
    out = (.60, 2.80, 2.35), (1, -.5, -.2), (-.1, .05, 1), (.1, -1, .1), 4 + 36 * beck
    put(a.hands["L"], path(t, .10, BACK(1), .40, SIDE(1), .68, thigh, 1.35, thigh, 2.15, out, 3.86, out, 4.02, ((1.35, 1.75, 2.75), (1, .4, -.4), (0, -.5, .9), (.3, .8, .4), 14.), 4.18, CLAW(1), 4.80, CLAW(1), 5.16, SIDE(1), 5.55, BACK(1)))
    put(a.hands["R"], path(t, 3.84, BACK(-1), 4.0, SIDE(-1), 4.16, CLAW(-1), 4.84, CLAW(-1), 5.22, SIDE(-1), 5.62, BACK(-1)))
    for h in a.hands.values():
        h.curl += 14 * shiver(t * .5) * k
    return gaze(a, 9 + 4 * bow - 14 * k, 0, snap(t, 0, 0, .65, 9, 3.2, -20, 4.0, 0, 4.4, 44, 4.85, 0))


def preening(t):
    """Si liscia la faccia di lui, dritto davanti a uno specchio che non c'è."""
    a = upright(smoothing(t))
    a.feet["L"].at, a.feet["R"].at = FEET_UP, FEET_UP * V(-1, 1, 1)
    h = a.hands["L"]
    on = key(t, .45, 0, 1.15, 1, 3.95, 1, 4.55, 0)
    tips, thumb = h.tips, h.thumb
    here = h.at, (.9, -.8, -.15), h.fingers, h.back, h.curl      # il gomito sta giù, come quando ci si tocca la faccia davvero
    put(h, path(t, 0, BACK(1), .50, SIDE(1), 1.15, here, 3.95, here, 4.50, SIDE(1), 5., BACK(1)))
    h.head, h.tips, h.thumb = on, h.tips * (1 - on) + tips * on, thumb * on
    put(a.hands["R"], BACK(-1))
    return a


def leaning(t):
    """In agguato: si china a guardarti, le mani dietro la schiena, come si guarda un cane che ha sbagliato. 3 secondi."""
    a, w = stand(0), 2 * np.pi / LURK
    b = np.sin(2 * w * t)
    a.move = V(.05 * np.sin(w * t), -.52 + .02 * b, -.05)
    a.hips, a.spine, a.chest = (12, 0, 0), more(a.spine, (26 + .8 * b, 0, 1.5 * np.sin(w * t))), more(a.chest, (24 - b, 0, 1.5))
    a.neck1, a.neck2 = more(a.neck1, (-25, 0, 0)), more(a.neck2, (-26 + b, 0, 0))
    a.jaw, a.chatter = 7 + 2 * b, .8 * np.sin(w * 13 * t)
    for q, s in BOTH:
        a.hands[q].curl += 9 * np.sin(w * 2 * t + s)
    return gaze(a, 6, 0, 13 + 5 * np.sin(w * t - .6))


def pointing(t):
    """Tu. Il braccio esce da dietro la schiena e ti indica, teso, dall'alto. 1,6 secondi."""
    a = stand(t)
    up = key(t, 0, 0, .40, 1, 1.06, 1, 1.6, 0)
    a.hips, a.chest = more(a.hips, (2 * up, 0, 0)), more(a.chest, (5 * up, -10 * up, 0))
    a.jaw += 5 * up
    out = straight(a, "L", around(4, -16 + 2 * ring(t - .42, 13, 6)), 0, 0.)
    out = (out[0], out[1], out[2], (0, 1, .1), -4.)
    put(a.hands["L"], path(t, 0, BACK(1), .20, SIDE(1), .44, out, 1.02, out, 1.34, SIDE(1), 1.6, BACK(1)))
    return gaze(a, 10, 0, snap(t, 0, 0, .55, 14, 1.3, 0))


def strolling(t):
    """A passeggio come un signore: una mano dietro la schiena, l'altra tiene un guinzaglio che non c'è. Ma le zampe sono le sue,
    e la testa sta inchiodata dov'è mentre il corpo le passa sotto; a ogni strattone gli si vede chi è. 2,4 secondi."""
    a, u = stand(0), t / WALK_SECONDS
    side, drop = wave(u, 1, .07), wave(u, 2, .10)
    tug = bump(u % 1, .60, .085)
    for (q, s), off in zip(BOTH, (0., .5)):
        z, up, air = pace(u + off, WALK_WAY["up"], WALK_DUTY)
        f = a.feet[q]
        f.at, f.lean, f.pitch, f.knee = V(s * .32, FEET_UP[1] + .78 * up, z - .30), 34 * air, 34 * air, -.22 + .25 * air
    a.move = V(.13 * side, -.20 - .08 * drop - .10 * tug, .04 * wave(u, 2, .3))
    a.hips, a.spine = (0, 6 * side, -5 * side), more(a.spine, (2 + 7 * tug, -5 * side, 5 * side))
    a.chest = more(a.chest, (2 + 9 * tug, -6 * side - 10 * tug, 3 * side))
    a.neck1, a.neck2 = more(a.neck1, (-5 * tug, 3 * side, -2 * side)), more(a.neck2, (-7 * tug, 3 * side, -2 * side))
    beast(a, .38 * tug, 0., .45, .55, 1., 0, 1.5)
    a.jaw += 5 * tug
    a.hands["L"].reach(1, (.80 + .05 * side + .55 * tug, 3.20 + .05 * drop + .65 * tug, 1.95 - .35 * tug), (1, -.5 + .9 * tug, -.6), (-.1, -.15, 1), (.7, .7, 0))
    a.hands["L"].curl = a.hands["L"].tips = 60
    gaze(a, 8 - 6 * tug, 0, 16 * tug)
    # la testa non va su e giù col passo
    p, _ = place_of(a, "head")
    a.move = a.move + V(-.75 * (p[0]), 0, 0)
    return a


# --- Colpito, a terra --------------------------------------------------------------------------
def struck(t):
    """Colpito: per un attimo è una bestia presa a bastonate. Poi si ricompone, di scatto. 1,1 secondi."""
    a = stand(t)
    k = key(t, 0, 0, .07, 1, .40, .85, .74, 0)
    whip = key(t, .02, 0, .12, 1, .40, .7, .72, 0)
    back = ring(t - .74, 15, 7)
    a.move = a.move + V(-.12 * k, 0, -.30 * k)
    a.spine, a.chest = more(a.spine, (-10 * k, 12 * k, 6 * k)), more(a.chest, (-8 * k - 4 * back, 16 * k, 8 * k))
    beast(a, k, t, .50, -.05, .62)
    a.neck2 = more(a.neck2, (0, 10 * whip, 6 * whip))
    f = a.feet["R"]
    s = key(t, .04, 0, .20, 1, .60, 1, .86, 0)
    f.at, f.lean = f.at + V(-.05 * s, .20 * (bump(t, .13, .10) + bump(t, .73, .14)), -.34 * s), 14 * s
    for q, m in BOTH:
        claw, side = ((m * 1.45, 2.0, 1.0), *CLAW(m)[1:]), ((m * 1.95, 1.45, -.75), *SIDE(m)[1:])
        put(a.hands[q], path(t, 0, BACK(m), .13, side, .32, claw, .46, claw, .78, SIDE(m), 1.06, BACK(m)))
    return gaze(a, 6 - 8 * k, 24 * whip, 26 * whip)


def falling(t):
    """Barcolla, prova a restare dritto. Le ginocchia cedono, crolla sulle mani; la testa arriva per ultima. 1,7 secondi."""
    a = falling_up(t)
    k = 1 - key(t, .18, 0, .62, 1)
    back = once(t, 0, .5)
    upright(a, k)
    a.move = a.move + V(0, 0, -.14 * back)
    a.spine = more(a.spine, (-7 * back, 0, 6 * back))
    return a


def rising(t):
    """Si rimette in piedi spingendo con le braccia; poi si raddrizza, e le mani tornano dietro la schiena. 1,8 secondi."""
    a = rising_up(t)
    k = key(t, .95, 0, 1.70, 1)
    upright(a, k)
    for q, s in BOTH:
        late, down = (0 if s > 0 else .10), Act().hands[q]
        flat(down, 1., HANDS_DOWN[q], s)
        put(a.hands[q], path(t, .45 + late, (down.at, down.pole, down.fingers, down.back, 0.), 1.25 + late, SIDE(s), 1.68 + late, BACK(s)))
    return a


def unmasked(t):
    """Metà vita: tearing com'è, ma comincia da dritto; è l'ultima volta che ci sta."""
    a = tearing(t)
    return upright(a, 1 - key(t, .30, 0, .84, 1))


# --- I colpi -----------------------------------------------------------------------------------
def slam(t):
    """«Giù!»: la mano piatta in alto, com'è stato insegnato a lui. Poi ti ci mette lui, con tutto il corpo. 2 secondi."""
    a = stand(t)
    up, wind = key(t, 0, 0, .38, 1, .66, 1, .84, 0), key(t, .50, 0, .66, 1, .80, 0)
    hit = key(t, .70, 0, SLAM_AT, 1) ** 1.6 * (1 - key(t, 1.40, 0, 1.86, 1))
    after = ring(t - SLAM_AT, 12, 5.5)
    a.move = a.move + V(-.06 * up, -.36 * up + .05 * wind - .06 * after, -.10 * up - .12 * wind + .10 * hit)
    a.spine, a.chest = more(a.spine, (-3 * up - 3 * wind, -8 * up, -5 * up)), more(a.chest, (-4 * up - 3 * wind + 2 * after, -14 * up, -8 * up))
    a.neck1, a.neck2 = more(a.neck1, (-12 * up, 6 * up, 0)), more(a.neck2, (-26 * up, 6 * up, 3 * up))
    a.jaw += 5 * up
    beast(a, hit, t, .98, .55, 1., .20)
    step(a, "R", key(t, .62, 0, SLAM_AT, 1) * (1 - key(t, 1.42, 0, 1.85, 1)), (-.10, 0, .95))
    a.feet["L"].lean = 26 * hit
    over = (2.75 - .10 * wind, 5.42 + .20 * wind, .10 - .30 * wind), (.6, -.5, -.6), (-.05, .85, .50), (0, .50, -.85), 2.
    mid = (1.55, 4.75, 2.55), (1, .3, -.5), (0, .35, 1), (0, 1, -.35), -8.
    floor = (.55, .42, 3.45), (1, .8, -.4), (0, 0, 1), (0, 1, 0), 3.
    rest = (-1.35, .42, 2.05), (-1, .8, -.4), (-.1, 0, 1), (0, 1, 0), 6.
    put(a.hands["L"], path(t, 0, BACK(1), .14, SIDE(1), .30, ((2.65, 3.1, .45), (.7, -.1, -.8), (.6, .1, .7), (.6, .5, -.5), 8.), .47, over, .70, over, .85, mid, SLAM_AT, floor, 1.34, floor, 1.68, SIDE(1), 1.98, BACK(1)))
    put(a.hands["R"], path(t, .34, BACK(-1), .62, SIDE(-1), SLAM_AT + .06, rest, 1.34, rest, 1.68, SIDE(-1), 1.98, BACK(-1)))
    return gaze(a, 9 - 15 * hit, 0, -6 * up * (1 - hit))


SWING = SWEEP_AT - .15      # da qui il braccio si apre


def slap(t):
    """Il manrovescio: la mano davanti alla spalla opposta, e trema. Il braccio si apre tutto, passa teso, il corpo gli gira dietro; e
    ti urla addosso. 1,95 secondi. (Davide: a braccio teso, "che esprime ancora più rabbia".)"""
    a = stand(t)
    held = key(t, 0, 0, .32, 1, SWING, 1, SWING + .12, 0)
    rage = np.clip((t - .25) / .45, 0, 1) * (t < SWING + .02)
    wind = key(t, .38, 0, SWING - .02, 1, SWING + .02, 1, SWING + .14, 0)
    off = key(t, 1.34, 0, 1.80, 1)
    marks = SWING + np.array([0, .08, .15, .30, .42, .64])      # al terzo arriva il colpo; da lì passa davanti a tutti
    hit = float(np.interp(t, marks[:4], [0, .25, .8, 1])) * (1 - off)
    body = -(.45 * held + .55 * wind) if t < SWING else float(np.interp(t, marks, [-1, -.80, -.30, .45, 1.05, 1])) * (1 - off)
    roar = key(t, SWEEP_AT + .16, 0, SWEEP_AT + .30, 1, 1.30, .95, 1.50, 0)
    sh = shiver(t * 1.1)
    a.move = a.move + V(-.10 * held + .30 * hit - .10 * roar, -.36 * held - .20 * wind - .35 * hit - .28 * roar, .10 * held + .50 * hit + .55 * roar)
    a.hips = more(a.hips, (0, 24 * body, 0))
    a.spine = more(a.spine, (10 * held + 7 * wind + 18 * roar, 18 * body - 6 * roar, 0))
    a.chest = more(a.chest, (9 * held + 6 * wind + 1.5 * sh * rage + 20 * roar, 28 * body - 12 * roar, 9 * hit * (1 - roar)))
    a.neck1, a.neck2 = more(a.neck1, (-13 * roar - 17 * held, -12 * body, 0)), more(a.neck2, (-12 * roar - 32 * held, -12 * body, 0))
    beast(a, hit, t, .42, .10, .42, .10, 0)
    a.jaw, a.part = a.jaw + 6 * rage + 11 * hit * (1 - roar) + 24 * roar, 7 * roar
    a.chatter += 1.6 * sh * (rage + roar)
    ready = (-.95 + .06 * sh * rage, 4.35 + .06 * shiver(t + 1) * rage, 2.45), (1, -.35, .5), (-.55, .82, -.05), (.45, .1, 1), 4 + 24 * rage
    deep = (-1.75, 3.80, 2.10), (.6, -.3, 1), (-.85, .45, -.2), (.2, .2, 1), 22.
    h = a.hands["L"]
    if t < SWING:
        put(h, path(t, 0, BACK(1), .13, SIDE(1), .27, ((1.35, 2.5, 1.55), (1, -.1, -.4), (-.1, .1, .9), (.8, .3, .3), 12.), .41, ready, .44, ready, SWING, deep))
    else:
        az = float(np.interp(t, marks, [-72, -58, -22, 40, 98, 114])) + 1. * sh * roar
        lift = float(np.interp(t, marks, [-4, -20, -26, -14, 6, 8])) + 1.2 * shiver(t + 3) * roar
        lag = float(np.interp(t, marks, [-10, -34, -26, 4, 22, 0]))
        open_ = float(np.interp(t, [SWING, SWING + .05, SWING + .10], [0, .6, 1]))
        out = straight(a, "L", around(az, lift), lag, -5 + 20 * roar)
        now = [np.asarray(b, float) * open_ + np.asarray(d, float) * (1 - open_) for b, d in zip(out, deep)]
        put(h, path(t, 1.36, now, 1.68, SIDE(1), 1.94, BACK(1)))
    claw = (-1.65, 1.7, .95), (-1, .5, -.6), (-.3, -.7, .5), (-.5, .6, .3), 24.
    put(a.hands["R"], path(t, SWING - .08, BACK(-1), SWING + .10, SIDE(-1), SWING + .28, claw, 1.38, claw, 1.64, SIDE(-1), 1.94, BACK(-1)))
    step(a, "L", key(t, SWING - .06, 0, SWEEP_AT, 1) * (1 - key(t, 1.42, 0, 1.85, 1)), (.10, 0, 1.0))
    a.feet["R"].lean = 24 * hit
    return gaze(a, 9 - 12 * held - 10 * hit - 15 * roar + 2 * sh * (rage + roar), 0, -10 * held - 14 * roar)


def bite(t):
    """«Vieni qui»: la mano tesa col palmo in su. Poi morde, stringe e scuote. 1,9 secondi."""
    a = stand(t)
    bow = key(t, 0, 0, .34, 1, .50, 1.1, SNAP_AT - .06, 0)
    out = key(t, .48, 0, SNAP_AT, 1) ** 1.5 * (1 - key(t, 1.22, 0, 1.80, 1))
    grip = key(t, SNAP_AT + .02, 0, SNAP_AT + .10, 1, 1.10, 1, 1.24, 0)
    rip = np.sin((t - SNAP_AT) * 18) * grip
    a.move = a.move + V(.09 * rip, -.24 * bow, .02 * bow)
    a.hips = more(a.hips, (7 * bow, 2 * rip, 0))
    a.spine, a.chest = more(a.spine, (17 * bow, 3 * rip, 4 * bow)), more(a.chest, (18 * bow, 4 * rip, 3 * bow))
    a.neck1, a.neck2 = more(a.neck1, (-21 * bow, 5 * rip, 0)), more(a.neck2, (-28 * bow, 7 * rip, 3 * rip))
    beast(a, out, t, 1.0, .95, .92, .22, 0)
    # Morde lui, non l'aria sopra: il collo scende e il muso arriva all'altezza di chi ha davanti.
    a.neck1, a.neck2 = more(a.neck1, (7 * out, 0, 0)), more(a.neck2, (6 * out, 0, 0))
    open_ = key(t, .10, 0, .36, .45, .60, 1.05, SNAP_AT - .03, 1.1, SNAP_AT + .03, -.08, 1.5, 0)
    a.jaw, a.part = 2 + 21 * open_, 5 * np.clip(open_, 0, 1)
    beck = .5 + .5 * np.sin(t * 9)
    offer = (.68, 2.45, 2.40), (1, -.5, -.2), (-.1, .05, 1), (.1, -1, .1), 6 + 14 * beck * bow
    for (q, s), late in zip(BOTH, (0., .03)):
        down = (s * 1.30, .42, 2.55), (s, .8, -.5), (s * .1, 0, 1), (0, 1, 0), 6 + 3 * grip
        lifted = (s * 1.55, 1.9, 2.0), (s, .6, -.6), (s * .1, -.2, 1), (0, 1, .2), 0.
        go = (0, BACK(s), .17, SIDE(s), .40, offer, .52, offer) if q == "L" else (.32, BACK(s), .50, SIDE(s))
        put(a.hands[q], path(t, *go, .67 + late, lifted, SNAP_AT + late, down, 1.20 + late, down, 1.58, SIDE(s), 1.88, BACK(s)))
    step(a, "R", key(t, .52, 0, SNAP_AT, 1) * (1 - key(t, 1.28, 0, 1.80, 1)), (-.05, 0, .80))
    a.feet["L"].lean = 24 * out
    return gaze(a, 9 + 3 * bow + 12 * out, 8 * rip, -15 * bow * (1 - out) + 11 * rip)


def FLUNG(s):
    """Le mani mentre abbaia: buttate indietro e in fuori, aperte."""
    return (s * 1.70, 1.62, -.70), (s, .35, -.7), (s * .35, -.80, -.35), (s * .6, .3, -.6), 6.


def howl(a, t, swell, out, gag=0.):
    """Quanto è gonfio (swell) e quanto sta abbaiando (out). Si alza, il petto pieno; poi si butta in avanti e la faccia di lui si
    rovescia verso il cielo: è il muso, sotto, che guarda te. Restituisce quanto è piegata la testa."""
    a.move = a.move + V(0, .10 * swell + .03 * gag, -.22 * swell - .10 * out)
    a.hips = more(a.hips, (-3 * swell, 0, 0))
    a.spine, a.chest = more(a.spine, (-9 * swell + 1.5 * gag, 0, 0)), more(a.chest, (-11 * swell + 2 * gag, 0, 0))
    a.neck1, a.neck2 = more(a.neck1, (8 * swell + 2 * gag, 0, 0)), more(a.neck2, (9 * swell + 2 * gag, 0, 0))
    beast(a, out, t, .52, .70, .62, 0, 1.25)
    a.jaw -= 1.0 * swell
    a.chatter += .9 * shiver(t) * (swell + out)
    return 14 * swell - 50 * out + 2 * gag + 1.6 * shiver(t) * out


def cough(t):
    """Il latrato: un colpetto di tosse nel pugno, da persona educata. Un altro. Poi gli viene su: si gonfia, e te lo abbaia addosso.
    2,1 secondi."""
    a = stand(t)
    fist = key(t, 0, 0, .36, 1, .62, 1, .84, 0)
    hem = once(t, .38, .14) + once(t, .54, .16)
    swell = key(t, .55, 0, .92, 1, CAST_AT - .02, 0)
    out = key(t, .94, 0, CAST_AT, 1, 1.44, .88, 1.94, 0)
    gag = np.sin(t * 15) * key(t, .55, 0, .68, 1, .90, 1, .98, 0)
    a.move = a.move + V(0, -.05 * hem, 0)
    a.spine, a.chest = more(a.spine, (5 * fist + 4 * hem, 0, 0)), more(a.chest, (6 * fist + 5 * hem, 0, 0))
    a.neck1, a.neck2 = more(a.neck1, (3 * hem, 0, 0)), more(a.neck2, (4 * hem, 0, 0))
    pitch = howl(a, t, swell, out, gag)
    a.jaw += 5 * hem
    for q, s in BOTH:
        if q == "L":
            head, r = place_of(a, "head")
            mouth = head + V(.30, -1.42, 1.72 + .08 * hem)
            fist_ = mouth, (1, -.8, -.1), (-.75, .55, .1), (.35, .25, 1), 58.
            put(a.hands[q], path(t, 0, BACK(1), .17, SIDE(1), .40, fist_, .64, fist_, .90, SIDE(1), CAST_AT, FLUNG(1), 1.44, FLUNG(1), 1.78, SIDE(1), 2.08, BACK(1)))
        else:
            put(a.hands[q], path(t, .60, BACK(-1), .86, SIDE(-1), CAST_AT, FLUNG(-1), 1.44, FLUNG(-1), 1.78, SIDE(-1), 2.08, BACK(-1)))
    return gaze(a, 10 + 5 * hem + pitch, 0, 7 * fist)


def again(t):
    """Ancora: la testa torna indietro di scatto, e abbaia più forte. Poi si ricompone. 1,5 secondi."""
    a = stand(t)
    swell = key(t, .02, 0, .22, .55, .31, .58, AGAIN_AT - .02, 0)
    out = key(t, 0, 1, .20, .34, .32, .30, AGAIN_AT, 1., .84, .88, 1.36, 0)
    pitch = howl(a, t + CAST_AT, swell, out)
    for q, s in BOTH:
        put(a.hands[q], path(t, 0, FLUNG(s), .86, FLUNG(s), 1.20, SIDE(s), 1.48, BACK(s)))
    return gaze(a, 10 + pitch)


def poised(way, kind):
    """Prima di un colpo: fermo nel gesto, mentre sotto trema tutto. Il colpo riparte da lì."""
    def go(t):
        w = 2 * np.pi / LURK
        b, small = np.sin(w * 2 * t), np.sin(w * 13 * t)
        a = way(LOADED[kind])
        a.move = a.move + V(.02 * np.sin(w * t), .018 * b, 0)
        a.chest = more(a.chest, (.8 * b, 0, 0))
        a.head = a.head @ turn(-1.2 * b, 0, .9 * small + 1.5 * np.sin(w * t))
        a.jaw, a.chatter = a.jaw + 1.5 * b, .8 * np.sin(w * 17 * t)
        for h in a.hands.values():
            h.curl += 6 * np.sin(w * 2 * t - 1)
        return a
    return go


mine = CLIPS["up"]
for kind, left, long_ in (("slam", slam, 2.), ("snap", bite, 1.9)):
    for q, way in (("L", left), ("R", mirrored(left))):
        mine[kind + q], mine["ready_" + kind + q] = (way, long_, False), (poised(way, kind), LURK, True)
# il manrovescio esce dalla spalla opposta: per passare da sinistra a destra lo dà la mano destra (strike_hand in padrone_fighter.tres)
for q, way in (("R", slap), ("L", mirrored(slap))):
    mine["sweep" + q], mine["ready_sweep" + q] = (way, 1.95, False), (poised(way, "sweep"), LURK, True)
mine.update(idle=(standing, IDLE, True), walk=(strolling, WALK_SECONDS, True), order=(calling, ORDER, False), smooth=(preening, 5., False), hit=(struck, 1.1, False),
            fall=(falling, 1.7, False), rise=(rising, 1.8, False), tear=(unmasked, mine["tear"][1], False), cast=(cough, 2.1, False), again=(again, 1.5, False), ready_cast=(poised(cough, "cast"), LURK, True),
            loom=(leaning, LURK, True), point=(mirrored(pointing), 1.6, False), pointL=(pointing, 1.6, False))
