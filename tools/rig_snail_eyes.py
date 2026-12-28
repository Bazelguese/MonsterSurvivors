"""Gli occhi delle tre lumache messi in ordine, sopra quelli di rig_snail.
Ogni occhio tiene tutto il suo contorno: la riga gira attorno al bianco, che e' un pezzo a parte, e senza
questo la prenderebbe l'occhio accanto, che se la porterebbe via allontanandosi."""

import numpy as np

import rig_snail

from rig_core import RES, creep, near_to, poly_mask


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
