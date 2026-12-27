"""Chi sta dritto e non ha gambe: un bozzolo, un baccello, una torre. Si piega e si schiaccia come una molla, si
sposta a salti sulla punta di sotto, attacca a testate. I movimenti sono quelli di Gocciolo (rig_gocciolo.act), detti
a un corpo a tre pezzi uno sull'altro.

Le ossa: base (per terra, comandata dal passo), low, mid, top uno sull'altro; lid_far e lid_near; ef e en le pupille o
gli occhi che si spostano. crown(open_, forward, tall) = le tracce di quello che c'e' in cima (una fiamma, delle foglie)."""

import numpy as np

import rig_moods
from rig_moves import MOODS, RATE, cycle, keys, paw, wave

ROLES = {"stand": "fermo", "go": "saltella", "run": "saltella", "hit": "testata", "leap": "piomba", "cast": "sguardo", "place": "posa", "call": "chiama",
         "help": "sboccia", "hurt": "colpito", "dodge": "schiva", "hop": "balza", "fall": "cade", "rise": "si_rialza", **MOODS, "gallop": "galoppa"}


def late(values, seconds):
    at = np.arange(len(values)) / RATE
    return np.interp(at - seconds, at, values)


class Post:
    """bend = quanto si piega (1 = come Gocciolo), tall = quanto si allunga e si schiaccia, half = mezza larghezza della base
    (piegandosi gira sul bordo, non sul centro), high = di quanto salta in piu', topple = di quanti gradi si rovescia quando cade
    (0 = si affloscia li' dov'e'), eyes = di quanto si spostano gli occhi, crown = cio' che ha in cima, long = meta' della sua altezza."""

    def __init__(self, crown=None, bend=1.0, tall=1.0, half=40.0, high=1.0, topple=0.0, eyes=0.35, stride=(34.0, 58.0), long=80.0):
        self.crown, self.bend, self.tall, self.half, self.high, self.topple, self.eyes, self.stride, self.long = crown, bend, tall, half, high, topple, eyes, stride, long


def act_of(p):
    """Come rig_gocciolo.act (stessi argomenti), ma sul corpo a tre pezzi."""
    def act(s, beats, long, lean, up, spread, lid, sweep=None, ahead=None, eye_x=None, eye_y=None, stare=None, shiver=0.0, loop=False):
        k = lambda points: keys(s, points) if isinstance(points, (list, tuple)) else points
        tall, bend, open_ = k(long), p.bend * k(lean), k(spread)
        forward = k(sweep) if sweep is not None else np.zeros(len(tall))
        squash = p.tall * tall
        t = {"base.y": p.high * k(up), "low.giro": 0.4 * bend, "mid.giro": late(0.32 * bend, 0.02), "top.giro": late(0.28 * bend, 0.04)}
        for bone, share in (("low", 1.0), ("mid", 0.9), ("top", 0.5)):
            t[f"{bone}.lungo"] = 0.10 * share * squash
            t[f"{bone}.largo"] = -0.07 * share * squash
        # Piegandosi si appoggia sul bordo della base.
        t["base.giro"] = 0.18 * bend
        t["base.y"] = t["base.y"] + p.half * np.abs(np.sin(np.radians(t["base.giro"])))
        t["base.x"] = k(ahead) if ahead is not None else np.zeros(len(tall))
        for name in ("lid_near", "lid_far"):
            t[f"{name}.lungo"] = k(lid)
        for eye in ("ef", "en"):
            for what, points in (("x", eye_x), ("y", eye_y)):
                if points is not None:
                    t[f"{eye}.{what}"] = p.eyes * k(points)
            if stare is not None:
                t[f"{eye}.lungo"] = k(stare)
                t[f"{eye}.largo"] = 1.2 * k(stare)
        if shiver:
            at = np.arange(len(tall)) / RATE
            t["mid.x"] = 0.12 * shiver * np.sin(2 * np.pi * 9.0 * at) * np.minimum(np.abs(open_) / 15, 1.0)
        if p.crown is not None:
            t.update(p.crown(open_, forward, tall))
        return {"seconds": s, "loop": loop, "beats": beats, "tracks": t}
    return act


def bounce(p, act, s=0.62, ground=0.46, stride=34.0, high=26.0):
    """Si schiaccia, scatta, atterra."""
    c = lambda points: keys(s, [(at * s, v) for at, v in points])
    foot = paw(s, 0.0, ground, stride, high, 0.0, 0.9)
    clip = act(s, (), c([(0, 0.1), (0.1, -0.95), (0.26, -0.55), (0.42, 1.0), (0.58, 0.55), (0.75, 0.2), (0.92, 0.5), (1, 0.1)]), c([(0, -5), (0.12, 2), (0.4, 12), (0.6, 5), (0.85, -7), (1, -5)]), np.zeros(len(foot["y"])),
               c([(0, 12), (0.12, 26), (0.42, -12), (0.62, -18), (0.85, 4), (1, 12)]), [(0, 0), (s, 0)], sweep=c([(0, 6), (0.15, 16), (0.45, -16), (0.7, -10), (0.9, 2), (1, 6)]), loop=True)
    t = clip["tracks"]
    t["base.y"], t["base.x"] = foot["y"], foot["x"]
    # Il corpo avanza sempre uguale: resta indietro solo la base, e la parte sopra si piega per seguirla.
    t["low.x"] = -0.45 * foot["x"]
    t["base.giro"] = c([(0, 0), (0.44, 0), (0.56, 10), (0.75, 3), (0.92, -6), (1, 0)])
    clip["stride"] = stride / ground
    del clip["beats"]
    return clip


def idle(p, act):
    """Dondola piano, gli occhi vanno in giro."""
    s = 3.4
    c = lambda f: cycle(s, f)
    clip = act(s, (), c(wave(0.13, 0.0, 2)), c(wave(3.4, 0.1, 1)), np.zeros(int(round(s * RATE)) + 1), c(wave(4.0, 0.2, 2)), [(0, 0), (0.7, 0), (0.77, 1), (0.83, 1), (0.95, 0), (2.5, 0), (2.56, 1), (2.6, 1), (2.7, 0), (s, 0)],
               eye_x=[(0, 0), (0.9, 0), (1.0, -9), (1.6, -9), (1.72, 6), (2.3, 6), (2.5, 0), (s, 0)], eye_y=[(0, 0), (0.9, 0), (1.0, -3), (1.6, -3), (1.72, 4), (2.3, 4), (2.5, 0), (s, 0)], loop=True)
    # Da fermo la base resta per terra.
    clip["tracks"]["base.giro"] = clip["tracks"]["base.giro"] * 0.0
    clip["tracks"]["base.y"] = clip["tracks"]["base.y"] * 0.0
    del clip["beats"]
    return clip


def topple(p, act):
    """Barcolla, perde l'equilibrio e si rovescia lungo disteso; un rimbalzo e resta li'."""
    clip = act(1.0, (0.35,), [(0, 0), (0.08, 0.7), (0.3, -0.3), (0.56, 0.0), (0.62, -0.7), (0.72, 0.1), (1.0, 0)], [(0, 0), (0.08, -12), (0.26, 9), (0.4, -6), (0.6, 8), (0.72, 0), (1.0, 0)], [(0, 0), (1.0, 0)],
               [(0, 0), (0.1, 20), (0.4, -20), (0.62, 26), (0.8, 4), (1.0, 6)], [(0, 0), (0.05, 0.9), (0.2, 0.3), (0.42, 0.5), (0.66, 1.0), (1.0, 1.0)], sweep=[(0, 0), (0.3, -10), (0.6, 26), (1.0, 14)])
    t, way = clip["tracks"], p.topple
    lie = keys(1.0, [(0, 0), (0.12, -0.06 * way), (0.26, 0.05 * way), (0.36, 0.2 * way), (0.58, way), (0.68, 0.93 * way), (0.78, way), (1.0, way)])
    t["base.giro"] = t["base.giro"] * 0.3 + lie
    # Rotola sul bordo della base e poi sul fianco: a terra il fianco sta a mezza larghezza.
    angle = np.radians(np.abs(lie))
    t["base.y"] = p.half * np.sin(angle)
    t["base.x"] = np.sign(way) * p.half * (1 - np.cos(angle)) * 0.6 - 0.35 * np.sign(way) * p.half * np.sin(angle)
    # Il corpo steso resta al centro del suo posto, non tutto da una parte.
    t["base.x"] = t["base.x"] - np.sign(way) * p.long * np.sin(angle)
    return clip


def slump(p, act):
    """Cede e si affloscia: l'ultima posa resta."""
    return act(1.0, (0.35,), [(0, 0), (0.08, 0.8), (0.35, -2.6), (0.45, -1.8), (0.56, -2.4), (1.0, -2.3)], [(0, 0), (0.08, -15), (0.3, 8), (0.42, 22), (0.56, 17), (1.0, 18)], [(0, 0), (1.0, 0)],
               [(0, 0), (0.1, -14), (0.36, 20), (0.5, 66), (0.66, 54), (1.0, 56)], [(0, 0), (0.05, 0.9), (0.2, 0.4), (0.42, 0.6), (0.66, 1.0), (1.0, 1.0)], eye_x=[(0, 0), (0.06, -6), (0.2, 3), (0.5, 0), (1.0, 0)])


def rise(p, lying):
    """Torna su di scatto, come una molla, e si scrolla."""
    s = 1.1
    end = {name: float(values[-1]) for name, values in lying["tracks"].items()}
    ease = lambda v: keys(s, [(0, v), (0.12, v), (0.2, v * 1.04), (0.48, -0.12 * v), (0.62, 0.07 * v), (0.76, -0.02 * v), (0.9, 0), (s, 0)])
    t = {name: (keys(s, [(0, v), (0.18, v), (0.36, 0), (s, 0)]) if name.startswith("lid") else ease(v)) for name, v in end.items() if abs(v) > 1e-6}
    if "base.y" in t:
        t["base.y"] = np.maximum(t["base.y"], 0.0)
    t["mid.giro"] = t.get("mid.giro", 0.0) + keys(s, [(0, 0), (0.6, 0), (0.68, 7), (0.76, -7), (0.84, 5), (0.94, -2), (s, 0)])
    return {"seconds": s, "loop": False, "beats": (), "tracks": t}


def clips(p):
    import rig_gocciolo as g
    act = act_of(p)
    # I gesti sono gli stessi di Gocciolo: si leggono da li', detti a questo corpo.
    old, g.act = g.act, act
    try:
        made = {"testata": g.butt(), "piomba": g.flop(), "sguardo": g.gaze(), "posa": g.lay(), "chiama": g.call(), "sboccia": g.bloom(), "colpito": g.hurt(), "schiva": g.dodge(), "balza": g.hop()}
    finally:
        g.act = old
    lying = topple(p, act) if p.topple else slump(p, act)
    walk, run = p.stride
    return {"fermo": idle(p, act), "saltella": bounce(p, act, stride=walk), "galoppa": bounce(p, act, 0.32, 0.16, run, 44.0), **made, "cade": lying, "si_rialza": rise(p, lying), **rig_moods.polyp(act)}
