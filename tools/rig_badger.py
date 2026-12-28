"""Quello che i tre tassi hanno in comune: tanti occhi, che si chiudono uno dopo l'altro."""

import numpy as np

from rig_core import Part, ellipse

SKIN = (50, 44, 45)


def lids(eyes, block, ink, skin=SKIN, ring=1.6):
    """Le palpebre: eyes = nome: (x, y, larghezza, altezza). ring = il bordo attorno: negli occhi piccoli sembra un sorriso."""
    parts = []
    for name, (x, y, wide, high) in eyes.items():
        lid = Part(name, [name], block, ink)
        lid.fill(ellipse(x, y, wide, high), skin, ring)
        lid.stroke([(x - wide * 0.7, y + high * 0.46), (x, y + high * 0.5), (x + wide * 0.7, y + high * 0.46)], 1.8, ink)
        parts.append(lid)
    return parts


def lid_bones(eyes, bone="head"):
    return [(name, bone, (x, y - high), (x, y + high)) for name, (x, y, wide, high) in eyes.items()]


def many_eyes(clips, names, late=0.05):
    """Gli occhi in piu' fanno quello che fa il primo, ognuno un po' dopo."""
    for clip in clips.values():
        first = clip["tracks"].get("lid_near.lungo")
        if first is None:
            continue
        first = np.asarray(first, float)
        t = np.linspace(0, clip["seconds"], len(first))
        for k, name in enumerate(names):
            back = t - late * (k + 1)
            clip["tracks"][f"{name}.lungo"] = np.interp(back % clip["seconds"] if clip["loop"] else np.maximum(back, 0), t, first)
            if not clip["loop"]:
                clip["tracks"][f"{name}.lungo"][-1] = first[-1]
    return clips
