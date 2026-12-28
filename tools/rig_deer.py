"""Quello che i tre cervi hanno in comune nel montarsi: quanto ogni pezzo segue ogni osso, e le palpebre."""

from rig_core import ellipse, step


def weigh(part, w, neck, hips, chest, rump):
    """neck = ((y dove comincia, y dove e' tutto collo), (lo stesso in x)); hips e chest = in x, come rig_heavy.trunk;
    rump = in y, dove la coscia diventa fianco."""
    x, y = w.x, w.y
    if part.name == "body":
        up = step(*neck[0], y) * step(*neck[1], x)
        back, front = step(*hips, x), step(*chest, x)
        w.put("neck", up).put("hips", (1 - up) * back).put("chest", (1 - up) * front).put("body", (1 - up) * (1 - back) * (1 - front))
    elif part.name == "hind_near":
        top = step(*rump, y)
        w.leg(part.bones[1:], -6.0, 3.0)
        w.w *= (1 - top)[:, None]
        w.put("hips", top)
    elif part.name.startswith(("front", "hind")):
        w.leg(part.bones, -6.0, 3.0)
    else:
        w.chain(part.bones, 4.0)


def lid(part, cx, cy, rx, ry, light, dark, line=2.6):
    """La palpebra. Chiusa e' una riga quasi dritta: ad arco sembrerebbe un sorriso."""
    part.fill(ellipse(cx, cy, rx, ry), light)
    part.fill(ellipse(cx, cy + ry * 0.35, rx * 0.9, ry * 0.64), dark)
    part.stroke([(cx + rx * 0.86 * a, cy + ry * (0.7 - 0.14 * a * a)) for a in (-1, -0.6, -0.2, 0.2, 0.6, 1)], line)
    return part
