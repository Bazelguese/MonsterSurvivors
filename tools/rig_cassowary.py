"""Quello che i tre casuari hanno in comune: due zampe grosse, un collo che porta la testa, e i conti per sapere dov'e' un punto
del corpo a ogni istante. Che cosa ne fa ognuno sta nel suo file: rig_cassowary_chick, rig_cassowary_runner, rig_cassowary_ram.

Nei momenti (come in rig_four) ci sono canali in piu': lean = tutto il collo che si inclina (gradi, + = avanti); fold = si raccoglie
a esse e la testa scende; look = dove guarda il becco rispetto a terra (+ = in giu'), qualunque cosa facciano collo e corpo."""

import numpy as np

import rig_four
from rig_core import Part, near_to, poly_mask
from rig_four import Four, curve
from rig_moves import RATE

OWN = ("lean", "fold", "look", "tall")


class Strider(Four):
    """neck = le ossa del collo, dal petto alla testa."""

    def __init__(self, bones, neck, **how):
        super().__init__(bones, hip=how.pop("hip", None), **how)
        self.bones, self.neck = bones, neck
        self.up = {b[0]: b[1] for b in bones}
        self.root = {b[0]: np.array((b[2][0], -b[2][1]), float) for b in bones}


def turned(v, degrees):
    a = np.radians(degrees)
    return np.stack([v[0] * np.cos(a) - v[1] * np.sin(a), v[0] * np.sin(a) + v[1] * np.cos(a)])


def place(r, t, bone, point):
    """Dov'e' un punto (pixel del disegno) portato da un osso, a ogni fotogramma: x a destra, y in su. Gli stessi conti di rig_body.gd."""
    n = len(t["body.giro"])
    get = lambda name: np.asarray(t[name], float) if name in t else np.zeros(n)
    chain = [bone]
    while r.up[chain[0]]:
        chain.insert(0, r.up[chain[0]])
    at, angle, size = r.root[chain[0]][:, None] * np.ones(n), np.zeros(n), np.ones((2, n))
    for i, name in enumerate(chain):
        if i:
            at = at + turned((r.root[name] - r.root[chain[i - 1]])[:, None] * size, angle)
        at = at + np.stack([-get(f"{name}.x"), get(f"{name}.y")])
        angle = angle + get(f"{name}.giro")
        size = np.stack([1 - 0.4 * get(f"{name}.lungo") + get(f"{name}.largo"), 1 + get(f"{name}.lungo")])
    return at + turned((np.array((point[0], -point[1]), float) - r.root[bone])[:, None] * size, angle)


def bend(r, clip, how):
    """Le pieghe del collo, sopra a un movimento gia' fatto; look per ultimo: la testa guarda dove deve."""
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    n = len(t["body.giro"])
    c = {k: np.resize(curve(s, how.get(k, 0.0), loop), n) for k in OWN}
    many = len(r.neck)
    folds = {2: (-1.0, 1.3), 3: (-1.0, 0.3, 1.2), 4: (-1.0, -0.4, 1.0, 0.8)}[many]
    for i, bone in enumerate(r.neck):
        share = (1.4 - 0.8 * i / max(many - 1, 1)) / many
        t[f"{bone}.giro"] = np.asarray(t.get(f"{bone}.giro", 0.0), float) + share * c["lean"] + folds[i] * c["fold"]
        t[f"{bone}.lungo"] = np.asarray(t.get(f"{bone}.lungo", 0.0), float) + c["tall"]
    if "look" in how:
        t["head.giro"] = np.asarray(t["head.giro"], float) + c["look"] - carried(r, t, r.up["head"])
    return clip


def carried(r, t, bone):
    """Di quanto e' girato un osso rispetto a terra."""
    total = 0.0
    while bone:
        total = total + np.asarray(t.get(f"{bone}.giro", 0.0), float)
        bone = r.up[bone]
    return total


def book(r):
    made, plain = rig_four.book(r)

    def do(title, s=None, loop=False, **how):
        own = {k: how.pop(k) for k in OWN if k in how}
        plain(title, s, loop, **how)
        bend(r, made[title], own)
    return made, do


def gait(r, *args, **how):
    own = {k: how.pop(k) for k in OWN if k in how}
    return bend(r, rig_four.gait(r, *args, **how), own)


def rise(r, lying, s, leave=(0.14, 0.5), **how):
    """Come rig_four.rise; look qui si somma alla testa e basta, perche' si parte da chi e' steso."""
    own = {k: how.pop(k) for k in OWN if k in how}
    how["head"] = [how.get("head", 0.0), own.pop("look", 0.0)]
    return bend(r, rig_four.rise(r, lying, s, leave, **how), own)


def steady(r, clip, up=0.8, fore=0.0, point=None):
    """La testa resta ferma nell'aria mentre il corpo sotto fa quello che vuole: collo e testa si prendono la differenza."""
    t = clip["tracks"]
    x, y = place(r, t, "head", point or (r.root["head"][0], -r.root["head"][1]))
    n = len(r.neck)
    for bone in (*r.neck, "head"):
        t[f"{bone}.y"] = np.asarray(t.get(f"{bone}.y", 0.0), float) - up * (y - y.mean()) / (n + 1)
        t[f"{bone}.x"] = np.asarray(t.get(f"{bone}.x", 0.0), float) + fore * (x - x.mean()) / (n + 1)
    return clip


def above(r, made, points, floor=255.0):
    """Chi finirebbe sotto terra si alza quanto serve: points = [(osso, x, y)] da tenere d'occhio, pixel del disegno."""
    for clip in made.values():
        t = clip["tracks"]
        # Una palpebra tutta aperta si stringe a niente: se no resterebbe un filo sopra l'occhio.
        for name in [k for k in t if k.startswith("lid") and k.endswith(".lungo")]:
            t[name.replace(".lungo", ".largo")] = -0.97 * np.clip(1.0 - np.asarray(t[name], float) / 0.06, 0.0, 1.0)
        low = np.max([-place(r, t, bone, (x, y))[1] for bone, x, y in points], 0)
        need = np.pad(np.maximum(low - floor, 0.0), 4, mode="edge")
        wide = np.max([np.roll(need, k) for k in (-2, -1, 0, 1, 2)], 0)
        lift = np.convolve(wide, np.ones(5) / 5, "same")[4:-4]
        t["body.y"] = np.asarray(t["body.y"], float) + lift
        for foot, share in clip.get("carried", {}).items():
            t[f"{foot}.y"] = t[f"{foot}.y"] + share * lift
    return made


def ring(s, times, much, start=0.0, end=None, fade=6.0):
    """Un cristallo che vibra: trema fitto e si spegne da solo. times = vibrazioni al secondo."""
    n = int(round(s * RATE)) + 1
    at = np.arange(n) / RATE
    end = s if end is None else end
    live = (at >= start) & (at <= end)
    return np.where(live, much * np.exp(-fade * (at - start)) * np.sin(2 * np.pi * times * (at - start)), 0.0) * np.clip((end - at) * 12, 0, 1)


def rest_on(r, clip, points, much, floor=254.0):
    """Chi e' steso poggia: il corpo sale o scende finche' il suo punto piu' basso tocca terra. much = da quando a quando (0-1)."""
    t = clip["tracks"]
    n = len(t["body.giro"])
    much = np.resize(curve(clip["seconds"], much, clip["loop"]), n)
    low = np.max([-place(r, t, bone, (x, y))[1] for bone, x, y in points], 0)
    lift = much * (low - floor)
    t["body.y"] = np.asarray(t["body.y"], float) + lift
    for foot, share in clip.get("carried", {}).items():
        t[f"{foot}.y"] = np.maximum(t[f"{foot}.y"] + share * lift, 0.0)
    return clip


def give(src, taker, givers, points, dark=None, light=None):
    """Quello che sta dentro una forma passa da un pezzo a un altro; dark = solo i colori piu' scuri di cosi', light = solo i piu' chiari."""
    area = poly_mask(points) > 0.5
    tone = src[..., :3].max(-1)
    if dark is not None:
        area &= tone < dark
    if light is not None:
        area &= tone >= light
    for part in givers:
        taker.take_mask(src, area & (part.real[..., 3] > 0.5))
        part.real[..., 3] *= ~area


def lids(name, above, below, line, high, low, block, ink, wide=2.8):
    """Due palpebre che si incontrano: sopra scende col colore delle piume, sotto sale con quello della guancia. Coprono anche il
    cerchio scuro attorno all'occhio, cosi' chiuso resta solo la riga. above, below = forme; line = la riga; high, low = i colori."""
    top, bottom = Part(name, [name], block, ink), Part(f"{name}_low", [f"{name}_low"], block, ink)
    top.fill(above, high)
    top.stroke(line, wide, ink)
    bottom.fill(below, low)
    return [bottom, top]


def maw(bones, shape, color, block, ink):
    """L'interno della bocca: sta dietro becco e mandibola, in alto segue la testa e in basso la mandibola, e riempie lo spazio in mezzo."""
    part = Part("mouth", bones, block, ink).reach(outlined=False, keeps=True, line=0.0, grow=0.0)
    return part.fill(shape, color)


def no_halo(src, ink):
    """Il filo chiaro attorno al contorno diventa contorno: quando un pezzo passa davanti a un altro farebbe dei puntini."""
    rgb, whole = src[..., :3], src[..., 3] > 0.05
    halo = whole & near_to(src[..., 3] <= 0.5, 1.4) & (rgb.max(-1) - rgb.min(-1) < 0.2) & (rgb.max(-1) > 0.12)
    src[halo, :3] = np.array(ink) / 255.0
