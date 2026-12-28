"""I lemuri che stanno su due appoggi: Voltino, seduto sulla palla della sua coda, e Lampuro, in piedi con la
coda di lampadine. Le azioni sono scritte una volta sola, a gesti (raccolto, sporto, braccia, coda...);
ogni ricetta dice con un "corpo" quali ossa muove ogni gesto. Ampero cammina a quattro zampe: usa rig_moves."""

import numpy as np

import rig_moods

from rig_core import Part, ellipse
from rig_four import curve
from rig_moves import MOODS, RATE, keys

ROLES = {"stand": "fermo", "go": "cammina", "run": "corre", "hit": "sferza", "leap": "piomba", "cast": "scarica", "place": "posa", "call": "chiama",
         "help": "incita", "hurt": "colpito", "dodge": "schiva", "hop": "balza", "fall": "cade", "rise": "si_rialza", **MOODS, "gallop": "galoppa"}
# crouch = si raccoglie (pixel), up = in aria, ahead = avanti, lean = tutto il corpo in avanti, trunk = il busto,
# head = il muso in giu', arms = le braccia in su', tail = la coda in avanti, curl = quanto si arriccia in punta,
# ears = orecchie indietro, lids = palpebre (1 = chiuse).
GESTURES = ("crouch", "up", "ahead", "lean", "trunk", "head", "arms", "tail", "curl", "ears", "lids")


def late(values, seconds):
    at = np.arange(len(values)) / RATE
    return np.interp(at - seconds, at, values)


def lids(eyes, block, ink, skin):
    parts = []
    for name, (x, y, wide, high) in eyes.items():
        lid = Part(name, [name], block, ink)
        lid.fill(ellipse(x, y, wide, high), skin, 1.6)
        # Chiuso e' una riga quasi dritta: ad arco sembrerebbe un sorriso.
        lid.stroke([(x - wide * 0.78, y + high * 0.26), (x - wide * 0.2, y + high * 0.36), (x + wide * 0.78, y + high * 0.30)], max(2.6, 1.1 * block))
        parts.append(lid)
    return parts


def lid_bones(eyes):
    return [(name, "head", (x, y - high), (x, y + high)) for name, (x, y, wide, high) in eyes.items()]


def act(body, s, beats, more=None, loop=False, **gestures):
    """I gesti si scrivono a momenti, o in una riga come in rig_four ("quando:quanto ..."). more = ossa mosse a parte, in piu'."""
    def line(how):
        if isinstance(how, list) and isinstance(how[0], tuple):
            return keys(s, how)
        return curve(s, how, loop)
    g = {name: line(gestures.get(name, 0.0)) for name in GESTURES}
    tracks = body(s, g)
    for name, points in (more or {}).items():
        tracks[name] = tracks[name] + line(points) if name in tracks else line(points)
    clip = {"seconds": s, "loop": loop, "tracks": tracks}
    if beats:
        clip["beats"] = beats
    return clip


def lash(body, out=118.0):
    """Si raccoglie con la coda tirata indietro, poi la cala addosso, due volte."""
    s = 1.3
    return act(body, s, (0.4, 0.52, 0.86, 1.16), crouch=[(0, 0), (0.32, 11), (0.4, 12), (0.5, -5), (0.6, 4), (0.86, 3), (1.05, -2), (1.18, 3), (s, 0)],
               ahead=[(0, 0), (0.34, -12), (0.4, -13), (0.52, 15), (0.86, 13), (1.12, 0), (s, 0)], lean=[(0, 0), (0.34, -7), (0.4, -8), (0.52, 13), (0.64, 8), (0.76, 12), (0.88, 8), (1.12, -2), (s, 0)],
               trunk=[(0, 0), (0.36, -10), (0.52, 16), (0.64, 8), (0.76, 15), (0.9, 8), (1.12, -2), (s, 0)], head=[(0, 0), (0.34, 10), (0.52, -10), (0.86, -8), (1.1, 3), (s, 0)],
               arms=[(0, 0), (0.34, 30), (0.4, 32), (0.52, -34), (0.64, -14), (0.76, -30), (0.9, -14), (1.12, 6), (s, 0)], tail=[(0, 0), (0.3, -32), (0.4, -36), (0.52, out), (0.63, out * 0.5), (0.75, out), (0.88, out * 0.72), (1.1, -10), (1.2, 4), (s, 0)],
               curl=[(0, 0), (0.34, 26), (0.42, 30), (0.54, -16), (0.64, 22), (0.76, -14), (0.95, 0), (s, 0)], ears=[(0, 0), (0.3, 20), (0.86, 18), (1.1, -4), (s, 0)],
               lids=[(0, 0), (0.22, 0.4), (0.5, 0.3), (0.54, 0.7), (0.64, 0.3), (0.9, 0.3), (1.05, 0), (s, 0)])


def pounce(body, out=90.0):
    """Salta e gli piomba addosso. Quanto sale lo decide chi lo muove."""
    s = 1.4
    return act(body, s, (0.3, 0.68, 0.88, 1.18), crouch=[(0, 0), (0.24, 14), (0.3, 15), (0.4, -10), (0.56, -3), (0.69, 13), (0.8, 7), (0.88, 8), (1.0, -6), (1.14, 2), (1.2, 10), (1.3, -1), (s, 0)],
               up=[(0, 0), (0.3, 0), (0.4, 5), (0.58, 6), (0.68, 0), (0.88, 0), (1.03, 9), (1.18, 0), (s, 0)], ahead=[(0, 0), (0.28, -8), (0.68, 8), (0.88, 6), (1.18, 0), (s, 0)],
               lean=[(0, 0), (0.28, 5), (0.4, -14), (0.55, -6), (0.68, 18), (0.88, 12), (1.05, -9), (1.2, 3), (s, 0)], trunk=[(0, 0), (0.28, 8), (0.42, -14), (0.58, -10), (0.69, 18), (0.88, 12), (1.05, -6), (s, 0)],
               head=[(0, 0), (0.28, -6), (0.42, 10), (0.58, 8), (0.69, -12), (0.88, -8), (1.05, 4), (s, 0)], arms=[(0, 0), (0.28, -22), (0.42, 46), (0.58, 54), (0.69, -30), (0.8, -20), (0.88, -24), (1.04, 26), (1.2, -6), (s, 0)],
               tail=[(0, 0), (0.28, -14), (0.44, -38), (0.58, -34), (0.7, out), (0.8, out * 0.6), (0.9, out * 0.66), (1.06, -16), (1.22, 6), (s, 0)], curl=[(0, 0), (0.3, 14), (0.5, 24), (0.7, -16), (0.9, 0), (s, 0)],
               ears=[(0, 0), (0.28, 14), (0.45, -8), (0.6, 24), (0.7, 6), (1.05, 16), (1.2, -6), (s, 0)], lids=[(0, 0), (0.24, 0.35), (0.6, 0), (0.68, 0.8), (0.86, 0.4), (1.02, 0), (s, 0)])


def discharge(body, out=74.0):
    """Si carica tremando, poi punta la coda e le mani verso il nemico e lascia partire la scarica."""
    s = 1.2
    shiver = [(0.09 + 0.03 * i, 1.5 if i % 2 else -1.5) for i in range(5)]
    kick = [(0.4 + 0.045 * i, out * (0.86 if i % 2 else 1.0)) for i in range(5)]
    return act(body, s, (0.24, 0.34, 0.5, 0.95), crouch=[(0, 0), (0.22, 8), (0.34, -4), (0.44, 1), (0.6, 0), (0.95, 0), (s, 0)], ahead=[(0, 0), *[(at, -5 + v) for at, v in shiver], (0.25, -8), (0.34, 7), (0.6, 5), (0.95, 0), (s, 0)],
               lean=[(0, 0), (0.22, -5), (0.34, 7), (0.6, 5), (0.95, 0), (s, 0)], trunk=[(0, 0), (0.22, -9), (0.34, 10), (0.6, 8), (0.95, -1), (s, 0)], head=[(0, 0), (0.22, 9), (0.34, -8), (0.62, -6), (0.95, 0), (s, 0)],
               arms=[(0, 0), (0.22, -26), (0.34, 30), (0.44, 22), (0.62, 24), (0.95, -3), (s, 0)], tail=[(0, 0), (0.22, -26), (0.25, -28), (0.34, out), *kick, (0.68, out * 0.7), (0.95, -6), (1.08, 2), (s, 0)],
               curl=[(0, 0), (0.24, 26), (0.35, -18), (0.62, -8), (0.95, 3), (s, 0)], ears=[(0, 0), (0.22, -8), (0.36, 22), (0.62, 16), (0.95, -3), (s, 0)],
               lids=[(0, 0), (0.12, 0.85), (0.27, 0.85), (0.34, 0), (0.72, 0), (0.79, 1), (0.84, 1), (0.93, 0), (s, 0)])


def plant(body, out=100.0):
    """Si china e tocca terra con la coda e le mani: li' resta qualcosa."""
    s = 1.2
    return act(body, s, (0.24, 0.34, 0.5, 0.95), crouch=[(0, 0), (0.22, -4), (0.34, 13), (0.42, 10), (0.5, 13), (0.66, 11), (0.95, -1), (s, 0)], ahead=[(0, 0), (0.22, -4), (0.34, 8), (0.66, 7), (0.95, 0), (s, 0)],
               lean=[(0, 0), (0.22, -5), (0.34, 12), (0.66, 11), (0.95, -1), (s, 0)], trunk=[(0, 0), (0.22, -8), (0.34, 17), (0.66, 16), (0.95, -1), (s, 0)], head=[(0, 0), (0.22, -6), (0.36, 10), (0.66, 9), (0.95, 0), (s, 0)],
               arms=[(0, 0), (0.22, 34), (0.34, -38), (0.42, -26), (0.5, -40), (0.58, -28), (0.66, -36), (0.95, 3), (s, 0)], tail=[(0, 0), (0.22, -22), (0.35, out), (0.43, out * 0.82), (0.51, out), (0.6, out * 0.84), (0.68, out * 0.9), (0.95, -6), (1.08, 3), (s, 0)],
               curl=[(0, 0), (0.24, 14), (0.36, -8), (0.66, -4), (0.95, 0), (s, 0)], ears=[(0, 0), (0.22, -6), (0.36, 16), (0.66, 12), (s, 0)], lids=[(0, 0), (0.24, 0), (0.36, 0.45), (0.64, 0.4), (0.88, 0), (s, 0)])


def summon(body):
    """Braccia e coda al cielo: chiama il fulmine."""
    s = 1.35
    quake = [(0.34 + 0.06 * i, 3.5 if i % 2 else -3.5) for i in range(9)]
    return act(body, s, (0.28, 0.86, 1.1), crouch=[(0, 0), (0.12, 10), (0.28, -7), (0.86, -5), (1.08, 5), (1.2, -1), (s, 0)], lean=[(0, 0), (0.12, 4), (0.28, -6), (0.86, -5), (1.1, 1), (s, 0)], trunk=[(0, 0), (0.12, 10), (0.28, -11), (0.86, -9), (1.1, 2), (s, 0)],
               head=[(0, 0), (0.12, 10), (0.28, -20), (0.86, -17), (1.1, 3), (s, 0)], arms=[(0, 0), (0.12, -30), (0.28, 58), *[(at, 54 + v) for at, v in quake], (1.1, -6), (s, 0)],
               tail=[(0, 0), (0.12, 14), (0.3, -10), *[(at, -10 + 1.4 * v) for at, v in quake], (1.1, 4), (s, 0)], curl=[(0, 0), (0.12, 16), (0.3, -26), (0.86, -22), (1.1, 4), (s, 0)],
               ears=[(0, 0), (0.12, 14), (0.3, -10), (0.86, -8), (1.1, 6), (s, 0)], lids=[(0, 0), (0.12, 0.6), (0.24, 0), (0.92, 0), (1.0, 1), (1.05, 1), (1.16, 0), (s, 0)])


def cheer(body):
    """Si chiude, poi scatta su con un saltello e agita braccia e coda."""
    s = 1.5
    return act(body, s, (0.2, 0.55), crouch=[(0, 0), (0.2, 11), (0.55, 12), (0.66, -9), (0.84, 9), (0.96, -4), (1.1, 3), (1.3, 0), (s, 0)], up=[(0, 0), (0.57, 0), (0.7, 13), (0.84, 0), (s, 0)], lean=[(0, 0), (0.2, 3), (0.55, 4), (0.7, -6), (1.0, -2), (s, 0)],
               trunk=[(0, 0), (0.2, 11), (0.55, 12), (0.7, -9), (0.86, 3), (1.0, -5), (s, 0)], head=[(0, 0), (0.2, 13), (0.55, 14), (0.7, -14), (0.86, -2), (1.0, -10), (1.25, 0), (s, 0)], arms=[(0, 0), (0.2, -32), (0.55, -34), (0.68, 62), (0.84, 26), (0.96, 58), (1.1, 30), (1.35, 0), (s, 0)],
               tail=[(0, 0), (0.2, 12), (0.55, 14), (0.7, -16), (0.84, 14), (0.98, -14), (1.12, 9), (1.3, 0), (s, 0)], curl=[(0, 0), (0.2, 22), (0.55, 24), (0.7, -26), (0.86, 10), (1.0, -18), (1.25, 0), (s, 0)], ears=[(0, 0), (0.2, 22), (0.55, 24), (0.68, -14), (0.85, 12), (1.0, -8), (s, 0)],
               lids=[(0, 0), (0.16, 1), (0.54, 1), (0.63, 0), (s, 0)])


def hurt(body):
    s = 0.7
    return act(body, s, (), crouch=[(0, 0), (0.07, -4), (0.18, 9), (0.34, -3), (0.5, 1), (s, 0)], ahead=[(0, 0), (0.07, -11), (0.22, -8), (0.48, 1), (s, 0)], lean=[(0, 0), (0.07, -9), (0.22, 2), (0.42, 0), (s, 0)], trunk=[(0, 0), (0.07, -15), (0.2, 9), (0.4, -2), (s, 0)],
               head=[(0, 0), (0.06, -14), (0.15, 18), (0.26, 10), (0.44, -4), (s, 0)], arms=[(0, 0), (0.08, 38), (0.22, -20), (0.42, 5), (s, 0)], tail=[(0, 0), (0.08, 26), (0.24, -20), (0.4, 9), (0.55, -3), (s, 0)], curl=[(0, 0), (0.1, 20), (0.26, -16), (0.42, 6), (s, 0)],
               ears=[(0, 0), (0.08, 34), (0.3, 20), (0.5, -5), (s, 0)], lids=[(0, 0), (0.05, 1), (0.38, 1), (0.5, 0), (s, 0)])


def dodge(body):
    s = 0.56
    return act(body, s, (0.13, 0.36), crouch=[(0, 0), (0.04, 7), (0.13, -7), (0.25, 10), (0.38, -2), (s, 0)], up=[(0, 0), (0.04, 0), (0.13, 13), (0.24, 0), (s, 0)], lean=[(0, 0), (0.12, 9), (0.26, -5), (0.42, 0), (s, 0)], trunk=[(0, 0), (0.12, 8), (0.26, -4), (0.42, 0), (s, 0)],
               head=[(0, 0), (0.12, -10), (0.28, 5), (s, 0)], arms=[(0, 0), (0.12, 40), (0.26, -12), (0.42, 3), (s, 0)], tail=[(0, 0), (0.12, 26), (0.28, -18), (0.44, 5), (s, 0)], curl=[(0, 0), (0.14, 14), (0.3, -12), (s, 0)], ears=[(0, 0), (0.12, -14), (0.28, 20), (s, 0)],
               lids=[(0, 0), (0.06, 0.45), (0.24, 0.25), (0.36, 0), (s, 0)])


def hop(body):
    s = 0.7
    return act(body, s, (0.42,), crouch=[(0, 10), (0.09, -9), (0.26, 0), (0.38, -3), (0.46, 13), (0.58, -3), (s, 0)], up=[(0, 0), (0.09, 3), (0.26, 8), (0.41, 0), (s, 0)], lean=[(0, 4), (0.1, -9), (0.32, 4), (0.46, 5), (0.6, -1), (s, 0)], trunk=[(0, 8), (0.1, -10), (0.34, 5), (0.47, 10), (0.6, -2), (s, 0)],
               head=[(0, 5), (0.1, -8), (0.34, -2), (0.47, 10), (0.6, -2), (s, 0)], arms=[(0, -20), (0.12, 44), (0.32, 30), (0.46, -18), (0.6, 5), (s, 0)], tail=[(0, 8), (0.12, -20), (0.34, 8), (0.48, 24), (0.6, -6), (s, 0)], curl=[(0, 10), (0.14, -16), (0.36, 6), (0.5, 16), (s, 0)],
               ears=[(0, 10), (0.12, 24), (0.34, -14), (0.48, 14), (s, 0)], lids=[(0, 0), (0.42, 0), (0.46, 0.7), (0.56, 0), (s, 0)])


def fall(body, down, lean, trunk, head, arms, tail, curl):
    """Cede, si affloscia e chiude gli occhi. L'ultima posa resta."""
    s = 1.0
    def drop(v, back=-0.15):
        return [(0, 0), (0.08, v * back), (0.36, v * 0.6), (0.52, v * 1.07), (0.64, v * 0.94), (0.78, v), (s, v)]
    return act(body, s, (0.35,), crouch=[(0, 0), (0.08, -5), (0.35, down * 1.1), (0.47, down * 0.8), (0.6, down), (s, down)], ahead=[(0, 0), (0.08, -7), (0.35, -3), (s, -3)], lean=drop(lean), trunk=drop(trunk), head=drop(head, -0.5), arms=drop(arms, -0.5), tail=drop(tail, -0.12), curl=drop(curl),
               ears=[(0, 0), (0.08, 28), (0.4, -6), (0.6, 24), (s, 20)], lids=[(0, 0), (0.05, 0.9), (0.2, 0.45), (0.45, 0.6), (0.68, 1), (s, 1)])


def rise(lying):
    """Riapre gli occhi, si tira su e si scrolla."""
    s = 1.1
    t = {}
    for name, values in lying["tracks"].items():
        v = float(values[-1])
        if abs(v) < 1e-6:
            continue
        if name.startswith("lid"):
            t[name] = keys(s, [(0, v), (0.12, v), (0.22, 0.3), (0.3, 0.9), (0.42, 0), (s, 0)])
        else:
            t[name] = keys(s, [(0, v), (0.18, v), (0.5, -0.12 * v), (0.66, 0.07 * v), (0.82, -0.02 * v), (s, 0)])
    t["head.giro"] = t.get("head.giro", 0) + keys(s, [(0, 0), (0.56, 0), (0.63, 9), (0.7, -9), (0.77, 7), (0.85, -4), (0.94, 0), (s, 0)])
    return {"seconds": s, "loop": False, "beats": (), "tracks": t}


def clips(body, stand, go, run, gallop, lying, out=118.0, droop=-20.0):
    return {"fermo": stand, "cammina": go, "corre": run, "galoppa": gallop, "sferza": lash(body, out), "piomba": pounce(body, out * 0.76), "scarica": discharge(body, out * 0.62), "posa": plant(body, out * 0.85), "chiama": summon(body), "incita": cheer(body),
            "colpito": hurt(body), "schiva": dodge(body), "balza": hop(body), "cade": lying, "si_rialza": rise(lying), **rig_moods.lemurs(act, body, droop)}
