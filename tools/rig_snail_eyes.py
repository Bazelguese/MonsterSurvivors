"""Gli occhi delle tre lumache messi in ordine, sopra quelli di rig_snail.
Ogni occhio tiene tutto il suo contorno: la riga gira attorno al bianco, che e' un pezzo a parte, e senza
questo la prenderebbe l'occhio accanto, che se la porterebbe via allontanandosi."""

import numpy as np

import rig_snail

from rig_core import RES, creep, near_to, poly_mask
from rig_moves import RATE


def eyes(src, bones, block, ink, specs, *colors):
    parts = rig_snail.eyes(src, bones, block, ink, specs, *colors)
    named = {part.name: part for part in parts}
    for _, ball, _, top, pupil, iris, _, globe, _ in specs:
        eye, white, dot = named[ball], named["white_" + ball], named[pupil]
        hole = rig_snail.pale(src, top, globe)
        # Lo scuro lungo l'orlo del buco e' dell'occhio: se restasse al bianco si vedrebbe a ogni battito.
        dark = hole & (src[..., 0] < 0.74) & (poly_mask(iris) <= 0.5)
        rim = dark & (creep(~hole, dark, 10 * RES) | near_to(~hole, 3.0))
        # Quello attaccato all'iride e' dell'iride.
        dot.take_mask(src, dark & ~rim)
        eye.real = None
        eye.take(src, top)
        eye.real[..., 3] *= ~(hole & ~rim)
        eye.keeps = True
        white.real[..., 3] *= ~dark
    return parts


def tread(clip, bones, marks, feet=("f1", "f2", "f3"), slack=6.0):
    """I piedini restano attaccati: ognuno segue il punto del corpo che lo porta, al piu' a slack pixel.
    A terra non scendono: se il corpo si abbassa, li copre."""
    t = clip["tracks"]
    many = int(round(clip["seconds"] * RATE)) + 1
    of = lambda track: np.asarray(t.get(track, np.zeros(many)), float) + np.zeros(many)
    pivots = {name: np.array(root, float) for name, _, root, _ in bones}
    turn, tall = np.radians(of("body.giro")), of("body.lungo")
    wide = 1.0 - 0.4 * tall + of("body.largo")
    for foot in feet:
        root = pivots[foot]
        share = np.array([np.exp(-((root[0] - at) / 26.0) ** 2) for at in marks])
        share /= share.sum()
        x, y = root[0] - pivots["body"][0], pivots["body"][1] - root[1]
        sx, sy = x * wide, y * (1.0 + tall)
        # Quanto si e' spostato il corpo sopra il piedino: in avanti (a sinistra nel disegno) e in su.
        ahead = -(sx * np.cos(turn) - sy * np.sin(turn) - x) + of("body.x") + sum(k * of(f"s{n + 1}.x") for n, k in enumerate(share))
        above = sx * np.sin(turn) + sy * np.cos(turn) - y + of("body.y") + sum(k * of(f"s{n + 1}.y") for n, k in enumerate(share))
        t[f"{foot}.x"] = np.clip(of(f"{foot}.x"), ahead - slack, ahead + slack)
        t[f"{foot}.y"] = np.maximum(np.clip(of(f"{foot}.y"), above - slack, above + slack), 0.0)
    return clip


def narrow(clips, bones, specs):
    """Le palpebre seguono il tondo dell'occhio: alzate stanno in cima, dove e' stretto, e non sporgono."""
    pivots = {name: root for name, _, root, _ in bones}
    for clip in clips.values():
        t = clip["tracks"]
        for spec in specs:
            lid, (_, cy, rx, ry) = spec[6], spec[7]
            up = 1.0 - np.clip(np.asarray(t.get(f"{lid}.lungo", 0.0)), 0.0, 1.0)
            high = up * (cy - pivots[lid][1]) / (ry + 3.0)
            t[f"{lid}.largo"] = (rx + 3.0) / (rx + 7.0) * np.sqrt(np.maximum(1.0 - high * high, 0.03)) - 1.0
    return clips
