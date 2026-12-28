"""I montoni che si ribaltano. In rig_ram le zampe restano sempre sotto al corpo; qui il corpo rotola attorno al suo centro e
le zampe girano con lui, molli, finche' non tornano a terra."""

import numpy as np

from rig_moves import keys
from rig_ram import FEET


def rolled(r, made, roll, middle, x=0.0, y=0.0, follow=1.0, limp=None):
    """Aggiunge a un act una rotolata: roll = gradi (+ = in avanti, il muso scende), middle = il punto attorno a cui gira,
    x e y = dove va quel punto, follow = quanto le zampe girano col corpo (0-1), limp = {"fn.x": momenti}: spostamenti in piu' delle zampe, nel verso dello schermo."""
    t, s = made["tracks"], made["seconds"]
    n = len(t["body.x"])
    k = lambda p: keys(s, p)[:n] if isinstance(p, (list, tuple)) else np.full(n, float(p))
    turn, share, over = k(roll), k(follow), np.asarray(t["body.giro"], float)
    # Il centro sta fermo mentre il corpo gira: conta solo il giro in piu'.
    before, after = r.turned(np.array(middle, float), over), r.turned(np.array(middle, float), over + turn)
    t["body.x"] = t["body.x"] + k(x) + before[0] - after[0]
    t["body.y"] = t["body.y"] + k(y) + before[1] - after[1]
    t["body.giro"] = over + turn
    for foot in FEET:
        dx, dy = r.turned(np.array(r.soles[foot], float), t["body.giro"])
        for what, to in (("x", dx + t["body.x"]), ("y", dy + t["body.y"]), ("giro", t["body.giro"])):
            now = np.asarray(t[f"{foot}.{what}"], float)
            t[f"{foot}.{what}"] = now + share * (to - now) + k((limp or {}).get(f"{foot}.{what}", 0.0))
        t[f"{foot}.y"] = np.maximum(t[f"{foot}.y"], 0.0)
    return made


def soles(bones):
    return {b[0][:2]: b[2] for b in bones if b[0][:2] in FEET and b[0].endswith("3")}


def limber(ram, bones):
    """Un montone che sa anche ribaltarsi."""
    ram.soles = soles(bones)
    return ram


def ember(clip, bones, roll, out, tall=0.55, wide=0.45):
    """La fiamma di chi si ribalta: brucia sempre verso l'alto, e si riduce a una brace piccola ma intera, non a una riga.
    roll = i gradi di chi la porta, out = quanto e' spenta (0-1). Va dopo finish, che le darebbe la sua misura."""
    t, s = clip["tracks"], clip["seconds"]
    n = len(t["body.x"])
    k = lambda p: keys(s, p)[:n] if isinstance(p, (list, tuple)) else np.full(n, float(p))
    gone = k(out)
    for bone in bones:
        t[f"{bone}.lungo"] = (1 - gone) * np.asarray(t.get(f"{bone}.lungo", 0.0), float) - gone * tall
        t[f"{bone}.largo"] = (1 - gone) * np.asarray(t.get(f"{bone}.largo", 0.0), float) - gone * wide
    t[f"{bones[0]}.giro"] = np.asarray(t.get(f"{bones[0]}.giro", 0.0), float) - k(roll)
