"""Il collo dei martin pescatori: quattro ossa in fila e in cima una testa che pesa quasi tutto. Qui c'e' solo come si piega; che cosa
ne fa ognuno sta nei tre file dei gesti (rig_martin_heavy, rig_martin_aim, rig_martin_blade).

Nei momenti (come in rig_four) ci sono cinque canali in piu': lean = tutto il collo che si inclina (gradi, + = avanti); fold = si
raccoglie a S, come un airone, e la testa scende e rientra; curl = si piega tutto in avanti ad arco; tall = si allunga (0.1 = un
decimo); look = dove guarda il becco rispetto a terra (+ = in giu'), qualunque cosa facciano collo e corpo.
hold tiene un punto (la testa, la punta del becco) fermo nell'aria o piantato in terra: il collo trova da se' come arrivarci."""

import numpy as np

import rig_four
from rig_core import RES, poly_mask
from rig_four import Four, curve
from rig_moves import RATE

NAPE = ("n1", "n2", "n3", "n4")
# Quanto ogni osso del collo prende di ogni piega.
LEAN, FOLD, CURL = (0.42, 0.26, 0.18, 0.14), (-1.0, -0.5, 1.15, 0.75), (0.22, 0.26, 0.26, 0.26)
LAG = 0.012
BACK_MOST = 40.0     # quanto la testa si piega all'indietro sul collo, da sola
OWN = ("lean", "fold", "curl", "tall", "look")


class Wader(Four):
    """tip = la punta del becco, head = dove la testa gira sul collo (pixel del disegno)."""

    def __init__(self, bones, tip, **how):
        super().__init__(bones, **how)
        self.up = {b[0]: b[1] for b in bones}
        self.root = {b[0]: np.array((b[2][0], -b[2][1]), float) for b in bones}
        self.points = {"tip": np.array((tip[0], -tip[1]), float), "head": self.root["head"]}


def later(values, seconds, s, loop):
    at = np.arange(len(values)) / RATE
    return np.interp((at - seconds) % s, at, values) if loop else np.interp(at - seconds, at, values)


def bend(r, clip, how):
    """Mette le pieghe del collo sopra a un movimento gia' fatto."""
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    n = len(t["body.giro"])
    c = {k: np.resize(curve(s, how.get(k, 0.0), loop), n) for k in OWN}
    for i, bone in enumerate(NAPE):
        turn = LEAN[i] * c["lean"] + FOLD[i] * c["fold"] + CURL[i] * c["curl"]
        turn = later(turn, LAG * i, s, loop) if loop else np.append(later(turn, LAG * i, s, loop)[:-1], turn[-1])
        t[f"{bone}.giro"] = np.asarray(t.get(f"{bone}.giro", 0.0), float) + turn
        t[f"{bone}.lungo"] = c["tall"]
    level(t, c["look"], "look" in how)
    return clip


def level(t, look, on=True):
    """La testa guarda dove dice look, qualunque cosa facciano corpo e collo."""
    if on:
        t["head.giro"] = np.asarray(t["head.giro"], float) + look - t["body.giro"] - sum(t[f"{b}.giro"] for b in NAPE)
        # La testa non si piega di scatto sulla nuca: il pezzo in piu' lo fa la fine del collo.
        more = np.minimum(t["head.giro"] + BACK_MOST, 0.0)
        for bone, share in (("n3", 0.25), ("n4", 0.5), ("head", -0.75)):
            t[f"{bone}.giro"] = t[f"{bone}.giro"] + share * more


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
    """Come rig_four.rise, ma look qui si somma alla testa e basta (parte da chi e' steso)."""
    own = {k: how.pop(k) for k in OWN if k in how}
    look = own.pop("look", 0.0)
    clip = rig_four.rise(r, lying, s, leave, **how)
    head = clip["tracks"]["head.giro"]
    bend(r, clip, own)
    clip["tracks"]["head.giro"] = head + np.resize(curve(s, look), len(head))
    return clip


def turned(v, degrees):
    a = np.radians(degrees)
    return np.stack([v[0] * np.cos(a) - v[1] * np.sin(a), v[0] * np.sin(a) + v[1] * np.cos(a)])


def place(r, t, bone, point):
    """Dov'e' un punto portato da un osso, a ogni fotogramma (x a destra, y in su, pixel). Gli stessi conti di rig_body.gd."""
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
    return at + turned((point - r.root[bone])[:, None] * size, angle)


def hold(r, clip, much, x=0.0, y=0.0, what="head", soft=2.0):
    """Da quando a quando (much, 0-1) un punto resta dove dicono x e y: pixel da dove sta nel disegno (avanti, in su). La testa
    continua a guardare dove guardava. Ogni fotogramma parte da dov'era il collo in quello prima, cosi' non salta."""
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    n = len(t["body.giro"])
    line = lambda how: np.resize(curve(s, how, loop), n)
    much, point = line(much), r.points[what]
    goal = point[:, None] + np.stack([-line(x), line(y)])
    world = t["body.giro"] + sum(np.asarray(t[f"{b}.giro"], float) for b in NAPE) + t["head.giro"]
    used = [f"{b}.{c}" for b in ("body", *NAPE, "head") for c in ("x", "y", "giro", "lungo", "largo") if f"{b}.{c}" in t]
    all_turns = np.zeros((2, n))
    trials = np.array([(0, 0.5, 0), (0, 0, 0.5)])

    def bent(k, turns):
        """Il fotogramma k con le pieghe date (2 x prove)."""
        new = {name: np.full(turns.shape[1], float(t[name][k])) for name in used}
        for bone, extra in zip(NAPE, (turns[0], turns[0], turns[1], turns[1])):
            new[f"{bone}.giro"] = new[f"{bone}.giro"] + extra / 2
        new["head.giro"] = world[k] - new["body.giro"] - sum(new[f"{bone}.giro"] for bone in NAPE)
        return new
    turns = np.zeros(2)
    for _ in range(2 if loop else 1):
        for k in range(n):
            if much[k] <= 0:
                turns = np.zeros(2)
                continue
            start = turns
            for _ in range(24):
                at = place(r, bent(k, turns[:, None] + trials), "head", point)
                slope = (at[:, 1:] - at[:, :1]) * 2
                off = goal[:, k] - at[:, 0]
                # Se il punto e' troppo lontano ci si avvicina e basta, senza piegare il collo a caso.
                step = np.linalg.solve(slope.T @ slope + soft * np.eye(2) * 0.1, slope.T @ off - soft * 0.002 * (turns - start))
                turns = turns + np.clip(step, -10, 10)
            all_turns[:, k] = turns
    all_turns *= much
    for bone, extra in zip(NAPE, (all_turns[0], all_turns[0], all_turns[1], all_turns[1])):
        t[f"{bone}.giro"] = t[f"{bone}.giro"] + extra / 2
    t["head.giro"] = world - t["body.giro"] - sum(t[f"{bone}.giro"] for bone in NAPE)
    clip["missed"] = float((np.hypot(*(place(r, t, "head", point) - goal)) * (much > 0.99)).max())
    return clip


def above(r, made, points, floor=257.0):
    """Chi finirebbe sotto terra si alza quanto serve. points = [(osso, x, y)] da tenere d'occhio, pixel del disegno. (Quello di rig_float
    con un collo che si allunga conta l'allungamento anche per la testa, e alza troppo.)"""
    for clip in made.values():
        t = clip["tracks"]
        low = np.max([-place(r, t, bone, np.array((x, -y), float))[1] for bone, x, y in points], 0)
        need = np.pad(np.maximum(low - floor, 0.0), 4, mode="edge")
        wide = np.max([np.roll(need, k) for k in (-2, -1, 0, 1, 2)], 0)
        lift = np.convolve(wide, np.ones(5) / 5, "same")[4:-4]
        t["body.y"] = t["body.y"] + lift
        for foot, share in clip.get("carried", {}).items():
            t[f"{foot}.y"] = t[f"{foot}.y"] + share * lift


def ground(r, made, holds, points, floor=257.0):
    """In fondo a tutto: nessuno finisce sotto terra, e i punti tenuti fermi restano dov'erano anche se il corpo si e' alzato."""
    for again in (True, False):
        for title, how in holds:
            hold(r, made[title], **how)
        if again:
            above(r, made, points, floor)
    return made


def give(src, taker, givers, points, ink=None, tone=0.16):
    """Quello che sta dentro una forma passa da un pezzo a un altro (dove una punta e' troppo sottile perche' il taglio la veda).
    ink = True solo le righe nere, False solo i colori; tone = fin dove e' nero."""
    area = poly_mask(points) > 0.5
    if ink is not None:
        area &= (src[..., :3].max(-1) < tone) == ink
    for part in givers:
        taker.take_mask(src, area & (part.real[..., 3] > 0.5))
        part.real[..., 3] *= ~area


def paper(src, boxes):
    """Fra le punte delle penne e' rimasto un po' del foglio bianco: si toglie, se no si muove con le ali. boxes = (x0, y0, x1, y1)."""
    white = src[..., :3].min(-1) > 0.55
    warm = src[..., 0] >= src[..., 2]
    for x0, y0, x1, y1 in boxes:
        spot = (slice(int(y0 * RES), int(y1 * RES)), slice(int(x0 * RES), int(x1 * RES)))
        src[spot][..., 3] *= ~(white & warm)[spot]
