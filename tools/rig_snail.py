"""Le lumache-felce: chi striscia sui piedini a foglia, con gli occhi sui gambi e una pianta sulla schiena.
Qui stanno i pezzi uguali per tutte (gli occhi, il corpo a onda) e i movimenti. Quello che cambia,
cioe' come si piega la pianta, lo dice ogni ricetta con un Snail.

Le ossa hanno sempre gli stessi nomi: body; s1-s5 il corpo da davanti a dietro; f1-f3 i piedini; leaf la
faccia; kf, kn i gambi degli occhi (lontano, vicino), ef, en gli occhi, pf, pn le pupille, lid_far e lid_near."""

import numpy as np

import rig_moods

from rig_core import RES, Part, creep, ellipse, poly_mask, spread, step
from rig_moves import MOODS, RATE, cycle, keys, paw, wave

ROLES = {"stand": "fermo", "go": "striscia", "run": "scivola", "hit": "frusta", "leap": "piomba", "cast": "sparge", "place": "posa", "call": "chiama",
         "help": "sboccia", "hurt": "colpito", "dodge": "schiva", "hop": "balza", "fall": "cade", "rise": "si_rialza", **MOODS, "gallop": "slitta",
         # "slide" = quando va così lascia la bava (Davide, 2026-12-27).
         "slide": "slitta"}


class Snail:
    """plant(whip, curl, open_, t) = le tracce della pianta: whip = gradi in avanti, curl = quanto si arrotola
    (o si srotola, sotto zero), open_ = quanto si allarga (0-1). roll = di quanto si muovono le pupille."""

    def __init__(self, plant, roll=(5.0, 8.0), sunk=9.0, wilt=(-70.0, 0.0, 0.0), sway=2.0, stride=24.0):
        self.plant, self.roll, self.sunk, self.wilt, self.sway, self.stride = plant, roll, sunk, wilt, sway, stride


# --- I pezzi ---

def eyes(src, bones, block, ink, specs, skin, lid_dark, lid, lid_light, cream):
    """Gli occhi sui gambi, dal lontano al vicino: gambo, bianco, pupilla, palpebra, e davanti l'occhio col buco.
    Ogni specs: gambo, occhio, forma del gambo, forma dell'occhio, pupilla, sua forma, palpebra, (centro, raggi), grossezza del gambo."""
    new = lambda name, names: Part(name, names, block, ink)
    b, parts = {n[0]: n for n in bones}, []
    for stalk, ball, shape, top, pupil, hole, shut_name, (cx, cy, rx, ry), thick in specs:
        neck = new(stalk, [stalk, ball])
        root, end = b[stalk][2], b[stalk][3]
        neck.stroke([(root[0], root[1] - 4), (end[0], end[1] - 8)], thick)
        neck.stroke([(root[0], root[1] - 4), (end[0], end[1] - 8)], thick - 8.0, skin)
        neck.take(src, shape, [top])
        parts.append(neck)
        # L'occhio ha un buco: dietro ci stanno il bianco, la pupilla e la palpebra.
        hole_mask = pale(src, top, (cx, cy, rx, ry))
        back = new("white_" + ball, [ball]).reach(outlined=False, grow=2.5, keeps=True)
        back.fill(ellipse(cx, cy, rx + 6, ry + 5), cream)
        back.take_mask(src, hole_mask & (poly_mask(hole) <= 0.5))
        parts.append(back)
        dot = new(pupil, [pupil]).reach(outlined=False, grow=2.5, keeps=True)
        dot.take(src, hole)
        parts.append(dot)
        shut = new(shut_name, [shut_name])
        shut.fill(ellipse(cx, cy, rx + 7, ry + 2), lid_dark)
        shut.fill(ellipse(cx, cy - 4, rx + 6, ry), lid)
        shut.fill(ellipse(cx, cy - ry * 0.55, rx * 0.5, ry * 0.2), lid_light)
        parts.append(shut)
        sprout = [n for n in ("s" + ball[1] + "p",) if n in b]
        eye = new(ball, [ball] + sprout)
        eye.take(src, top)
        eye.real[..., 3] *= ~hole_mask
        parts.append(eye)
    return parts


def pale(src, top, ball):
    """Il bianco dell'occhio, pupilla compresa: parte dal centro e si allarga sul chiaro."""
    cx, cy, rx, ry = ball
    light = (poly_mask(top) > 0.5) & (src[..., 0] > 0.66) & (src[..., 2] > 0.42)
    start = poly_mask(ellipse(cx - 1, cy, rx * 0.55, ry * 0.6)) > 0.5
    return spread(creep(start, light, 40 * RES) | start, RES)


def slab_weights(w, marks, share=1.0):
    """Il corpo a onda: ogni punto segue i pezzi piu' vicini. marks = la x di s1, s2, s3, s4."""
    value = np.stack([np.exp(-((w.x - at) / 26.0) ** 2) for at in marks], 1) + 1e-6
    value /= value.sum(1, keepdims=True)
    for k in range(4):
        w.add(f"s{k + 1}", value[:, k] * share)


def eye_weights(part, w, high):
    """high = (dove il germoglio comincia a muoversi da se', dove si muove tutto), in y."""
    up = step(*high, w.y)
    w.put(part.bones[1], up).put(part.bones[0], 1 - up)


# --- I movimenti ---

def late(values, seconds):
    at = np.arange(len(values)) / RATE
    return np.interp(at - seconds, at, values)


def act(sn, s, beats, eyes=0, look=0, lids=0, bend=0, up=0, ahead=0, bunch=0, whip=0, curl=0, open_=0, nod=0, tall=0, pupils=None, lift=None, sink=0, loop=False):
    """eyes = i gambi (0 = come sono, sotto zero rientrano, sopra si allungano), look = quanto si piegano avanti,
    lids = palpebre (1 = chiuse), bunch = il corpo raccolto (1) o disteso (-1), nod = la faccia in giu',
    up = tutto in aria, sink = tutto piu' basso ma coi piedini a terra, lift = i momenti in cui i piedini fanno un passetto (secondi, di quanto avanti)."""
    def k(points):
        return keys(s, points) if isinstance(points, (list, tuple)) else (points if isinstance(points, np.ndarray) else np.full(int(round(s * RATE)) + 1, float(points)))
    out, lean, shut, pile, air = k(eyes), k(look), k(lids), k(bunch), k(up)
    t = {"body.giro": k(bend), "body.y": air - k(sink) + 1.5 * pile, "body.x": k(ahead), "leaf.giro": k(nod), "leaf.lungo": 0.05 * k(tall), "leaf.y": 3.0 * k(tall)}
    for n, (stalk, ball, lid, wait) in enumerate((("kf", "ef", "lid_far", 0.0), ("kn", "en", "lid_near", 0.03))):
        t[f"{stalk}.lungo"] = late(out, wait) * (1.0 if n == 0 else 0.9)
        t[f"{stalk}.giro"] = late(lean, wait)
        t[f"{ball}.giro"] = -0.45 * late(lean, wait)
        # Rientrato, l'occhio scende sulla foglia.
        t[f"{ball}.y"] = sn.sunk * np.minimum(late(out, wait), 0.0) / 0.7
        t[f"{lid}.lungo"] = late(shut, wait * 0.5)
        if pupils is not None:
            for channel, points in zip("xy", pupils):
                t[f"{'pf' if n == 0 else 'pn'}.{channel}"] = late(k(points), wait) * sn.roll[n]
    # Raccolto: davanti torna indietro, dietro viene avanti, in mezzo si alza.
    for name, x, y in (("s1", -7.0, 1.0), ("s2", -3.0, 5.0), ("s3", 4.0, 5.0), ("s4", 9.0, 1.0)):
        t[f"{name}.x"], t[f"{name}.y"] = x * pile, y * np.maximum(pile, 0.0)
    t["s5.giro"] = late(12.0 * pile, 0.05)
    for name in ("f1", "f2", "f3"):
        t[f"{name}.y"] = np.maximum(air, 0.0)
        t[f"{name}.x"] = np.zeros(len(air))
        t[f"{name}.giro"] = -np.minimum(air * 1.6, 26.0)
    for start, much in lift or ():
        for name, wait in (("f1", 0.0), ("f2", 0.02), ("f3", 0.04)):
            t[f"{name}.y"] = t[f"{name}.y"] + keys(s, [(0, 0), (start + wait, 0), (start + wait + 0.06, 6), (start + wait + 0.12, 0), (s, 0)])
            t[f"{name}.x"] = t[f"{name}.x"] + keys(s, [(0, 0), (start + wait, 0), (start + wait + 0.12, much), (s, much)])
    t.update(sn.plant(k(whip), k(curl), k(open_)))
    clip = {"seconds": s, "loop": loop, "tracks": t}
    if beats:
        clip["beats"] = beats
    return clip


def idle(sn):
    s = 3.4
    k = lambda *p: keys(s, p)
    c = lambda f: cycle(s, f)
    clip = act(sn, s, (), whip=c(wave(sn.sway, 0.2, 1)), curl=c(wave(3.0, 0.3, 1)), open_=c(wave(0.10, 0.35, 2)), nod=c(wave(0.9, 0.4, 2)), tall=c(wave(0.4, 0.3, 2)), loop=True)
    t = clip["tracks"]
    t.update({
        "body.y": c(wave(0.7, 0.3, 2)), "s5.giro": c(wave(5, 0.0, 1)),
        # Un occhio si allunga a guardare lontano, l'altro lo segue in ritardo; sbattono uno per volta.
        "kf.lungo": k((0, 0), (0.9, 0), (1.25, 0.42), (2.1, 0.38), (2.5, -0.1), (2.8, 0), (s, 0)), "kf.giro": k((0, 0), (0.6, -5), (1.3, 9), (2.1, 7), (2.6, -4), (s, 0)),
        "ef.giro": k((0, 0), (0.6, 4), (1.3, -7), (2.1, -5), (2.6, 3), (s, 0)),
        "kn.giro": k((0, 0), (0.7, 4), (1.5, -6), (2.3, 6), (2.9, 2), (s, 0)), "kn.lungo": k((0, 0), (1.4, 0.05), (1.75, 0.32), (2.3, 0.28), (2.7, 0), (s, 0)),
        "pf.x": sn.roll[0] * k((0, 0), (0.95, 0), (1.05, 0.8), (2.2, 0.8), (2.35, -1), (2.8, -1), (2.95, 0), (s, 0)), "pf.y": sn.roll[0] * k((0, 0), (0.95, 0), (1.05, 0.8), (2.2, 0.8), (2.35, 0), (s, 0)),
        "pn.x": sn.roll[1] * k((0, 0), (0.5, 0), (0.6, -0.9), (1.3, -0.9), (1.42, 1), (2.4, 1), (2.55, 0), (s, 0)), "pn.y": sn.roll[1] * k((0, 0), (1.3, 0), (1.42, 0.7), (2.4, 0.7), (2.55, 0), (s, 0)),
        "lid_far.lungo": k((0, 0), (0.42, 0), (0.5, 1), (0.55, 1), (0.68, 0), (2.5, 0), (2.58, 1), (2.63, 1), (2.75, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.55, 0), (0.63, 1), (0.68, 1), (0.8, 0), (2.62, 0), (2.7, 1), (2.75, 1), (2.88, 0), (s, 0)),
    })
    return clip


def crawl(sn, s=0.95, more=1.0):
    """Un'onda parte dalla coda e arriva davanti; i piedini si alzano dove passa."""
    c = lambda f: cycle(s, f)
    far = sn.stride * more
    clip = act(sn, s, (), whip=c(wave(sn.sway * 2.6, 0.10, 1, sn.sway * more)), curl=c(wave(4.0, 0.25, 1)), open_=c(wave(0.12, 0.3, 2)), nod=c(wave(2.5, 0.55, 1)), loop=True)
    t = clip["tracks"]
    t.update({
        "body.y": c(wave(1.2, 0.1, 2, 1.0)), "body.giro": c(wave(1.4, 0.05, 1)),
        "s1.y": c(wave(4.6 * more, 0.70, 1, 0.5)), "s2.y": c(wave(4.4 * more, 0.45, 1, 0.5)), "s3.y": c(wave(4.4 * more, 0.20, 1, 0.5)), "s4.y": c(wave(4.6 * more, 0.95, 1, 0.5)),
        "s1.x": c(wave(6.0, 0.95)), "s2.x": c(wave(4.0, 0.70)), "s3.x": c(wave(4.0, 0.45)), "s4.x": c(wave(6.0, 0.20)), "s5.giro": c(wave(9, 0.0, 1)),
        "leaf.y": c(wave(1.6, 0.6, 2)), "leaf.x": c(wave(5.0, 0.8, 1, 1.0)),
        "kf.giro": c(wave(10, 0.05, 1, 5.0 * more)), "ef.giro": c(wave(-5, 0.12, 1, -2.0)), "kn.giro": c(wave(9, 0.45, 1, 4.0 * more)), "en.giro": c(wave(-4, 0.52, 1, -2.0)),
        "kf.lungo": c(wave(0.10, 0.3, 2)), "kn.lungo": c(wave(0.12, 0.55, 2)), "pf.x": c(lambda p: 0.8 * sn.roll[0]), "pn.x": c(lambda p: 0.75 * sn.roll[1]),
    })
    for name, start in (("f3", 0.0), ("f2", 0.33), ("f1", 0.66)):
        for what, values in paw(s, start, 0.62, far, 6.0 * more, 9.0).items():
            t[f"{name}.{what}"] = values
    clip["stride"] = far / 0.62
    return clip


def slide(sn):
    """Quando corre scivola sulla bava, come sul ghiaccio: tutta stesa in avanti, la pianta piegata
    indietro dal vento, gli occhi stirati dietro. Sotto passa solo un'onda fitta."""
    s = 0.6
    c = lambda f: cycle(s, f)
    clip = act(sn, s, (), eyes=c(wave(0.08, 0.2, 2, 0.30)), look=c(wave(6.0, 0.1, 2, -40.0)), lids=c(lambda p: 0.34), bend=c(wave(1.5, 0.0, 1, -3.0)), bunch=c(wave(0.25, 0.3, 1, -2.0)),
               whip=c(wave(5.0, 0.25, 2, -12.0 - 7.0 * sn.sway)), curl=c(wave(8.0, 0.4, 2, -14.0)), open_=c(wave(0.08, 0.5, 2, -0.3)), nod=c(wave(2.5, 0.6, 2, -9.0)), tall=1.4, loop=True)
    t = clip["tracks"]
    for k, name in enumerate(("s1", "s2", "s3", "s4")):
        t[f"{name}.y"] = t[f"{name}.y"] + c(wave(1.5, 0.75 - 0.25 * k, 1, 0.5))
    t["body.x"] = c(wave(1.5, 0.2, 1))
    t["s5.giro"] = t["s5.giro"] + c(wave(6.0, 0.0, 2, -4.0))
    # I piedini stanno stesi indietro e non fanno passi.
    for name, x in (("f1", -7.0), ("f2", -5.0), ("f3", -3.0)):
        t[f"{name}.x"] = c(wave(1.0, 0.1, 2, x))
        t[f"{name}.giro"] = c(wave(2.0, 0.3, 2, 5.0))
    t["pf.x"], t["pn.x"] = c(lambda p: 0.8 * sn.roll[0]), c(lambda p: 0.75 * sn.roll[1])
    clip["stride"] = 560.0
    return clip


def flop(sn):
    """Si raccoglie, salta, e gli cade addosso con la pianta che lo schiaffeggia."""
    s = 1.4
    return act(sn, s, (0.3, 0.68, 0.88, 1.18), eyes=[(0, 0), (0.24, -0.45), (0.4, 0.3), (0.6, 0.1), (0.7, -0.6), (0.9, -0.5), (1.1, 0.2), (1.28, 0), (s, 0)], look=[(0, 0), (0.26, -14), (0.42, -20), (0.62, 14), (0.7, 26), (0.9, 14), (1.1, -8), (s, 0)],
               lids=[(0, 0), (0.22, 0.4), (0.6, 0.3), (0.69, 1), (0.88, 0.8), (1.05, 0), (s, 0)], bend=[(0, 0), (0.28, 4), (0.42, -14), (0.56, -4), (0.68, 13), (0.88, 9), (1.05, -8), (1.18, 2), (s, 0)],
               up=[(0, 0), (0.3, 0), (0.42, 6), (0.6, 8), (0.69, 0), (0.88, 0), (1.03, 10), (1.18, 0), (s, 0)], ahead=[(0, 0), (0.28, -5), (0.68, 7), (0.88, 6), (1.18, 0), (s, 0)],
               bunch=[(0, 0), (0.26, 1.2), (0.3, 1.2), (0.42, -0.9), (0.6, -0.4), (0.7, 1.0), (0.88, 0.7), (1.02, -0.5), (1.2, 0.4), (s, 0)], whip=[(0, 0), (0.28, 10), (0.44, -34), (0.58, -30), (0.7, 46), (0.78, 32), (0.88, 36), (1.06, -14), (1.22, 5), (s, 0)],
               curl=[(0, 0), (0.3, 14), (0.5, 20), (0.7, -34), (0.9, -16), (1.15, 5), (s, 0)], open_=[(0, 0), (0.28, -0.25), (0.45, 0.35), (0.7, 0.8), (0.88, 0.5), (1.15, 0), (s, 0)], nod=[(0, 0), (0.28, 4), (0.45, -9), (0.69, 9), (0.88, 6), (1.1, -3), (s, 0)])


def strew(sn):
    """La pianta si carica all'indietro tremando, poi frusta avanti e lancia: semi, spine, spore."""
    s = 1.2
    shake = [(0.08 + 0.035 * i, -16 - 2.5 * i + (3 if i % 2 else -3)) for i in range(5)]
    return act(sn, s, (0.24, 0.34, 0.5, 0.95), eyes=[(0, 0), (0.22, -0.25), (0.34, 0.35), (0.6, 0.25), (0.95, 0), (s, 0)], look=[(0, 0), (0.22, -12), (0.35, 16), (0.62, 12), (0.95, -3), (s, 0)],
               lids=[(0, 0), (0.14, 0.45), (0.28, 0.45), (0.36, 0), (0.7, 0), (0.77, 1), (0.82, 1), (0.92, 0), (s, 0)], bend=[(0, 0), (0.22, -5), (0.34, 7), (0.6, 5), (0.95, 0), (s, 0)],
               ahead=[(0, 0), (0.22, -7), (0.34, 7), (0.6, 5), (0.95, 0), (s, 0)], bunch=[(0, 0), (0.22, 0.9), (0.34, -0.7), (0.6, -0.4), (0.95, 0), (s, 0)],
               whip=[(0, 0), *shake, (0.26, -30), (0.35, 44), (0.43, 26), (0.52, 34), (0.66, 24), (0.92, -6), (1.06, 2), (s, 0)], curl=[(0, 0), (0.24, 26), (0.36, -46), (0.5, -26), (0.7, -14), (0.95, 5), (s, 0)],
               open_=[(0, 0), (0.24, -0.35), (0.35, 0.9), (0.55, 0.6), (0.9, 0), (s, 0)], nod=[(0, 0), (0.22, -4), (0.35, 6), (0.6, 4), (0.95, 0), (s, 0)], pupils=([(0, 0), (0.2, 0.9), (0.8, 0.9), (1.0, 0), (s, 0)], [(0, 0), (s, 0)]))


def lay(sn):
    """La pianta si china fino a terra davanti e picchietta: li' sotto spunta qualcosa."""
    s = 1.2
    return act(sn, s, (0.24, 0.34, 0.5, 0.95), eyes=[(0, 0), (0.22, 0.2), (0.34, -0.2), (0.62, -0.1), (0.95, 0), (s, 0)], look=[(0, 0), (0.22, -14), (0.34, 26), (0.64, 24), (0.95, -2), (s, 0)], lids=[(0, 0), (0.24, 0), (0.36, 0.4), (0.62, 0.35), (0.9, 0), (s, 0)],
               bend=[(0, 0), (0.22, -4), (0.34, 7), (0.64, 6), (0.95, 0), (s, 0)], sink=[(0, 0), (0.24, 0), (0.35, 5), (0.64, 5), (0.95, 0), (s, 0)], bunch=[(0, 0), (0.24, 0.5), (0.36, -0.6), (0.64, -0.5), (0.95, 0), (s, 0)],
               whip=[(0, 0), (0.2, -18), (0.34, 50), (0.42, 38), (0.5, 52), (0.58, 40), (0.66, 48), (0.95, -5), (1.08, 2), (s, 0)], curl=[(0, 0), (0.2, 12), (0.35, -16), (0.42, 4), (0.5, -16), (0.58, 4), (0.66, -10), (0.95, 0), (s, 0)],
               open_=[(0, 0), (0.22, -0.2), (0.36, 0.3), (0.66, 0.3), (0.95, 0), (s, 0)], nod=[(0, 0), (0.22, -6), (0.35, 11), (0.64, 10), (0.95, 0), (s, 0)], pupils=([(0, 0), (0.3, 0.6), (0.7, 0.6), (1.0, 0), (s, 0)], [(0, 0), (0.3, -0.7), (0.7, -0.7), (1.0, 0), (s, 0)]))


def call(sn):
    """Si tira su con gli occhi al cielo, e la pianta si apre tremando."""
    s = 1.35
    quake = [(0.34 + 0.06 * i, -10 + (4 if i % 2 else -4)) for i in range(9)]
    return act(sn, s, (0.28, 0.86, 1.1), eyes=[(0, 0), (0.12, -0.4), (0.28, 0.62), (0.86, 0.55), (1.08, -0.1), (s, 0)], look=[(0, 0), (0.12, 8), (0.3, -16), (0.86, -13), (1.1, 2), (s, 0)], lids=[(0, 0), (0.12, 0.5), (0.24, 0), (0.94, 0), (1.02, 1), (1.07, 1), (1.18, 0), (s, 0)],
               bend=[(0, 0), (0.12, 3), (0.28, -7), (0.86, -6), (1.1, 1), (s, 0)], bunch=[(0, 0), (0.12, 0.9), (0.28, -0.4), (0.86, -0.3), (1.05, 0.4), (s, 0)],
               whip=[(0, 0), (0.12, 14), (0.28, -14), *quake, (1.1, 5), (s, 0)], curl=[(0, 0), (0.12, 18), (0.3, -40), (0.86, -34), (1.1, 6), (s, 0)], open_=[(0, 0), (0.12, -0.35), (0.3, 1.0), (0.86, 0.9), (1.1, -0.1), (s, 0)],
               nod=[(0, 0), (0.12, 6), (0.28, -9), (0.86, -7), (1.1, 1), (s, 0)], tall=[(0, 0), (0.12, -0.8), (0.28, 1), (0.86, 0.8), (1.1, 0), (s, 0)], pupils=([(0, 0), (s, 0)], [(0, 0), (0.14, 0), (0.28, 1), (0.86, 1), (1.05, 0), (s, 0)]))


def bloom(sn):
    """Si chiude tutta, poi sboccia con un saltello."""
    s = 1.5
    return act(sn, s, (0.2, 0.55), eyes=[(0, 0), (0.2, -0.62), (0.55, -0.66), (0.68, 0.6), (0.85, 0.2), (0.98, 0.45), (1.25, 0), (s, 0)], look=[(0, 0), (0.2, 12), (0.55, 13), (0.7, -12), (0.85, 6), (1.0, -6), (1.25, 0), (s, 0)], lids=[(0, 0), (0.16, 1), (0.55, 1), (0.65, 0), (s, 0)],
               bend=[(0, 0), (0.2, 4), (0.55, 5), (0.68, -8), (0.95, -2), (s, 0)], up=[(0, 0), (0.56, 0), (0.7, 13), (0.84, 0), (s, 0)], bunch=[(0, 0), (0.2, 1.0), (0.55, 1.1), (0.68, -0.8), (0.86, 0.7), (1.05, -0.2), (s, 0)],
               whip=[(0, 0), (0.2, 14), (0.55, 16), (0.7, -16), (0.84, 9), (0.98, -9), (1.12, 5), (s, 0)], curl=[(0, 0), (0.2, 30), (0.55, 34), (0.7, -40), (0.86, -14), (1.0, -28), (1.25, 4), (s, 0)], open_=[(0, 0), (0.2, -0.5), (0.55, -0.55), (0.7, 1.0), (0.86, 0.5), (1.0, 0.85), (1.3, 0), (s, 0)],
               nod=[(0, 0), (0.2, 6), (0.55, 7), (0.7, -9), (0.95, -3), (s, 0)])


def hurt(sn):
    s = 0.72
    # Gli occhi spariscono dentro di colpo e tornano fuori piano.
    return act(sn, s, (), eyes=[(0, 0), (0.07, -0.7), (0.34, -0.64), (0.58, 0.15), (s, 0)], look=[(0, 0), (0.07, -16), (0.3, -8), (0.55, 5), (s, 0)], lids=[(0, 0), (0.05, 1), (0.42, 1), (0.56, 0), (s, 0)], bend=[(0, 0), (0.07, -6), (0.24, 2), (0.46, 0), (s, 0)],
               ahead=[(0, 0), (0.07, -9), (0.24, -6), (0.5, 1), (s, 0)], bunch=[(0, 0), (0.08, 1.0), (0.22, -0.5), (0.4, 0.2), (s, 0)], whip=[(0, 0), (0.08, -26), (0.22, 17), (0.36, -9), (0.5, 4), (s, 0)], curl=[(0, 0), (0.09, -24), (0.24, 16), (0.4, -7), (s, 0)],
               open_=[(0, 0), (0.08, 0.6), (0.22, -0.3), (0.38, 0.15), (s, 0)], nod=[(0, 0), (0.08, -7), (0.22, 5), (0.4, -2), (s, 0)])


def dodge(sn):
    s = 0.58
    return act(sn, s, (0.13, 0.36), eyes=[(0, 0), (0.05, -0.3), (0.14, 0.3), (0.26, -0.35), (0.42, 0.1), (s, 0)], look=[(0, 0), (0.12, 20), (0.28, -12), (0.44, 3), (s, 0)], lids=[(0, 0), (0.06, 0.5), (0.24, 0.35), (0.36, 0), (s, 0)], bend=[(0, 0), (0.12, 7), (0.26, -3), (0.42, 0), (s, 0)],
               up=[(0, 0), (0.04, 0), (0.13, 13), (0.24, 0), (s, 0)], bunch=[(0, 0), (0.05, 0.8), (0.14, -0.7), (0.26, 1.0), (0.42, -0.2), (s, 0)], whip=[(0, 0), (0.12, 24), (0.28, -20), (0.44, 5), (s, 0)], curl=[(0, 0), (0.13, 14), (0.3, -12), (s, 0)], open_=[(0, 0), (0.12, -0.3), (0.28, 0.4), (0.46, 0), (s, 0)])


def hop(sn):
    s = 0.72
    return act(sn, s, (0.42,), eyes=[(0, -0.25), (0.12, 0.4), (0.3, 0.2), (0.45, -0.45), (0.6, 0.15), (s, 0)], look=[(0, 6), (0.12, -14), (0.34, 8), (0.46, 14), (0.6, -4), (s, 0)], lids=[(0, 0), (0.1, 0), (0.18, 0.9), (0.34, 0.9), (0.46, 0), (s, 0)], bend=[(0, 3), (0.12, -8), (0.34, 4), (0.46, 4), (0.6, 0), (s, 0)],
               up=[(0, 0), (0.1, 4), (0.27, 9), (0.41, 0), (s, 0)], bunch=[(0, 1.0), (0.1, -0.9), (0.28, -0.3), (0.46, 1.1), (0.6, -0.2), (s, 0)], whip=[(0, 8), (0.12, -20), (0.32, 6), (0.47, 24), (0.6, -6), (s, 0)], curl=[(0, 12), (0.14, -20), (0.34, 6), (0.48, 18), (s, 0)], open_=[(0, -0.2), (0.14, 0.4), (0.3, 0.6), (0.47, -0.1), (s, 0)])


def fall(sn):
    """La pianta appassisce: gli occhi si chiudono e si posano, il corpo si spiana. L'ultima posa resta."""
    s = 1.0
    whip, curl, open_ = sn.wilt
    return act(sn, s, (0.35,), eyes=[(0, 0), (0.07, 0.3), (0.3, -0.2), (0.55, -0.5), (s, -0.5)], look=[(0, 0), (0.08, -20), (0.3, 6), (0.48, 34), (0.6, 27), (s, 28)], lids=[(0, 0), (0.05, 0.9), (0.2, 0.4), (0.45, 0.6), (0.66, 1), (s, 1)], bend=[(0, 0), (0.08, -6), (0.35, 2), (0.5, -1), (s, 0)],
               ahead=[(0, 0), (0.08, -7), (0.35, -2), (s, -2)], sink=[(0, 0), (0.08, -3), (0.36, 7), (0.46, 5), (0.58, 7), (s, 7)], bunch=[(0, 0), (0.1, 0.9), (0.4, -0.9), (s, -0.8)], whip=[(0, 0), (0.1, whip * -0.12), (0.4, whip * 0.55), (0.6, whip * 1.06), (0.72, whip * 0.95), (0.84, whip), (s, whip)],
               curl=[(0, 0), (0.1, -14), (0.45, curl * 0.5), (0.68, curl), (s, curl)], open_=[(0, 0), (0.1, -0.2), (0.42, open_ * 0.6), (0.62, open_ * 1.08), (0.76, open_), (s, open_)], nod=[(0, 0), (0.08, -8), (0.4, 5), (0.6, 7), (s, 6)])


def rise(lying):
    """Gli occhi rispuntano per primi, poi la pianta si rialza e si scrolla."""
    s = 1.15
    t = {}
    for name, values in lying["tracks"].items():
        v = float(values[-1])
        if abs(v) < 1e-6:
            continue
        if name.startswith("lid"):
            t[name] = keys(s, [(0, v), (0.14, v), (0.24, 0.3), (0.32, 0.9), (0.44, 0), (s, 0)])
        elif name[:2] in ("kf", "kn", "ef", "en"):
            t[name] = keys(s, [(0, v), (0.12, v), (0.34, -0.4 * v), (0.5, 0.1 * v), (0.7, 0), (s, 0)])
        else:
            t[name] = keys(s, [(0, v), (0.2, v), (0.5, -0.16 * v), (0.66, 0.09 * v), (0.82, -0.03 * v), (s, 0)])
    return {"seconds": s, "loop": False, "beats": (), "tracks": t}


def clips(sn, frusta):
    lying = fall(sn)
    return {"fermo": idle(sn), "striscia": crawl(sn), "scivola": crawl(sn, 0.52, 1.35), "slitta": slide(sn), "frusta": frusta, "piomba": flop(sn), "sparge": strew(sn), "posa": lay(sn), "chiama": call(sn), "sboccia": bloom(sn),
            "colpito": hurt(sn), "schiva": dodge(sn), "balza": hop(sn), "cade": lying, "si_rialza": rise(lying), **rig_moods.snails(act, sn)}


def lash(sn, whip=(-42.0, 78.0), curl=(34.0, -60.0)):
    """Tira indietro la pianta arrotolandola, poi la srotola addosso come una frusta, due volte."""
    s = 1.3
    back, out = whip
    tight, loose = curl
    return act(sn, s, (0.4, 0.52, 0.86, 1.16), eyes=[(0, 0), (0.24, -0.4), (0.5, -0.5), (0.86, -0.4), (1.08, 0.2), (1.2, 0), (s, 0)], look=[(0, 0), (0.3, -14), (0.52, 24), (0.86, 18), (1.1, -5), (s, 0)], lids=[(0, 0), (0.2, 0.45), (0.46, 0.45), (0.52, 0.8), (0.62, 0.4), (0.86, 0.4), (1.02, 0), (s, 0)],
               bend=[(0, 0), (0.36, -7), (0.4, -7), (0.52, 9), (0.86, 7), (1.12, -1), (s, 0)], ahead=[(0, 0), (0.34, -13), (0.4, -14), (0.52, 14), (0.86, 12), (1.12, 0), (s, 0)], bunch=[(0, 0), (0.36, 1.1), (0.4, 1.1), (0.52, -1.0), (0.68, -0.5), (0.86, -0.7), (1.1, 0.3), (s, 0)],
               whip=[(0, 0), (0.34, back), (0.4, back * 1.08), (0.52, out), (0.62, out * 0.42), (0.74, out * 0.98), (0.86, out * 0.7), (1.1, -8), (1.2, 3), (s, 0)], curl=[(0, 0), (0.34, tight), (0.42, tight * 0.9), (0.53, loose), (0.63, tight * 0.3), (0.75, loose), (0.88, loose * 0.4), (1.12, 6), (s, 0)],
               open_=[(0, 0), (0.36, -0.45), (0.52, 0.25), (0.62, -0.2), (0.75, 0.3), (0.9, 0), (s, 0)], nod=[(0, 0), (0.36, -6), (0.52, 9), (0.86, 6), (1.12, -2), (s, 0)], lift=[(0.42, 10), (0.98, -10)])
