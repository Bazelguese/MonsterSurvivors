"""Gli squali martello di metallo (stadi 1-3): il nuoto e' quello dei pesci (rig_fish), in piu' la testa a martello che
dondola, la mascella, le turbine coi loro getti e la coda che spazza. Ogni ricetta da' le forme dei pezzi; qui c'e' come si montano.

Ossa: body; neck, head, jaw, lid_far e lid_near; sail, fin, fin_far, vent; c1, tail; chi ha le turbine tf e tn,
coi getti jf1-jf2 e jn1-jn2, e chi ha le ventole wf e wn."""

import numpy as np

import rig_fish
import rig_worm
from rig_core import Part, ellipse, smooth_shape, step
from rig_moves import RATE

ROLES = rig_fish.ROLES
# Quanto spingono i getti: di quanto si allungano al momento forte.
PUSH = {"stoccata": 0.35, "picchiata": 0.45, "schiva": 0.3, "balza": 0.35, "sfreccia": 0.28, "vola": 0.12, "festa": 0.2, "trionfa": 0.2, "esulta": 0.15, "stanco": -0.25}


def build(src, recipe, shapes, roots, lids, throat, dark, fans=()):
    """shapes = {pezzo: contorno}; roots = {pezzo: forme con cui continua sotto quelli davanti}; lids = [(osso, ellisse, colori)];
    throat = il buio dietro la mascella; fans = [(osso, centro, raggio)], la ventola tolta dalla sua turbina."""
    bones_of = {"jet_far": ["jf1", "jf2"], "jet_near": ["jn1", "jn2"], "turb_far": ["tf"], "turb_near": ["tn"], "body": ["neck", "body", "c1", "tail"]}
    new = lambda name, bones=None: Part(name, bones or bones_of.get(name, [name]), recipe.BLOCK, recipe.INK)
    skin = lambda c: c.max(-1) > 0.2
    made = {}
    for name, shape in shapes.items():
        part = new(name)
        if name in roots:
            part.reach(*roots[name], like=skin)
        behind = {"turb_far": [], "turb_near": [], "jet_far": ["turb_far", "sail"], "jet_near": ["turb_near"], "head": ["turb_near", "fin", "turb_far"], "jaw": ["head", "fin"], "fin_far": ["jaw", "head"]}.get(name, [])
        holes = [ellipse(*at, r, r) for bone, at, r in fans if name == {"wf": "turb_far", "wn": "turb_near"}[bone]]
        part.take(src, shape, [shapes[other] for other in behind if other in shapes] + holes)
        if holes:
            part.fill(holes[0], dark)
            part.real[..., 3] = np.maximum(part.real[..., 3], 0)
        if name == "jaw":
            part.ink_reach = 4.0
        made[name] = part
    body = new("body")
    body.reach(*roots["body"], like=skin)
    wheels = []
    for bone, at, r in fans:
        wheel = new(bone)
        wheel.reach(keeps=True, outlined=False, exact=True, grow=0.0)
        wheel.take(src, ellipse(*at, r, r))
        wheels.append(wheel)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], list(made.values()) + wheels)
    gap = new("throat", ["neck"]).reach(keeps=True, outlined=False)
    gap.fill(throat, dark)
    order = []
    for name in ("jet_far", "turb_far", "wf", "sail", "fin_far", "throat", "body", "jaw", "vent", "head", "jet_near", "fin", "turb_near", "wn"):
        part = {"throat": gap, "body": body, **{w.name: w for w in wheels}}.get(name, made.get(name))
        if part is not None:
            order.append(part)
    for bone, (cx, cy, rx, ry), (low, high) in lids:
        lid = new(bone)
        lid.fill(ellipse(cx, cy, rx, ry), low)
        lid.fill(ellipse(cx, cy - ry * 0.18, rx, ry * 0.8), high)
        order.append(lid)
    return order


def weigh(part, w, neck=(150, 112), back=(158, 190), tail=None):
    if part.name == "body":
        edge = np.interp(w.y, *tail) if isinstance(tail[0], (list, tuple)) else tail[0]
        far = step(-8, 8, w.x - edge)
        front, rear = step(*neck, w.x), step(*back, w.x) * (1 - far)
        w.put("tail", far).put("c1", rear * (1 - front)).put("neck", front).put("body", (1 - far) * (1 - front) * (1 - step(*back, w.x)))
    else:
        w.chain(part.bones, 4.0)


def clips(fish, jets=(), fans=(), sway=1.0, lift=None):
    """lift = {movimento: di quanto sta piu' in alto}, per chi ha pinne lunghe sotto la pancia."""
    made = rig_fish.clips(fish)
    for pair in jets:
        rig_worm.flicker(made, pair, 0.9)
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        n = int(round(s * RATE)) + 1
        u = np.linspace(0, 1, n)
        def get(name):
            v = np.atleast_1d(np.asarray(t.get(name, 0.0), float))
            return np.interp(u, np.linspace(0, 1, len(v)), v)
        alive = {"cade": np.clip(1 - u / 0.55, 0, 1), "si_rialza": np.clip((u - 0.25) / 0.4, 0, 1)}.get(title, np.ones(n))
        # La coda spazza di lato: di fianco si vede che si accorcia e si riapre.
        turns = max(round(s * (2.4 if title in ("sfreccia", "vola") else 0.9)), 1)
        t["tail.lungo"] = get("tail.lungo") + sway * alive * (0.14 if title in ("sfreccia", "vola") else 0.06) * (np.sin(2 * np.pi * turns * u) - (0 if clip["loop"] else np.sin(2 * np.pi * turns * u) * (u < 0.05)))
        t["body.y"] = get("body.y") + (lift or {}).get(title, 0.0) * (1.0 if clip["loop"] else np.sin(np.pi * u))
        # I getti restano indietro: quando il muso scende non si alzano dritti.
        for first, second in jets:
            t[f"{first}.giro"] = get(f"{first}.giro") - 0.75 * np.maximum(get("body.giro") + get("neck.giro"), 0.0) - (7.0 if title in ("sfreccia", "vola") else 0.0)
        push = PUSH.get(title, 0.0) * (np.ones(n) if clip["loop"] else np.sin(np.pi * u) ** 2)
        for first, second in jets:
            t[f"{first}.lungo"] = get(f"{first}.lungo") + push
            t[f"{second}.lungo"] = get(f"{second}.lungo") + 0.6 * push
        for bone in ("tf", "tn") if jets else ():
            t[f"{bone}.giro"] = get(f"{bone}.giro") + alive * 1.6 * np.sin(2 * np.pi * (turns * u + (0.3 if bone == "tn" else 0.0))) * (1 if clip["loop"] else np.sin(np.pi * u)) + (1 - alive) * 6.0
        for bone in fans:
            # Giri interi, cosi' dove il movimento ricomincia non si vede.
            rounds = max(round(s * (2.0 if push.any() else 1.1)), 1)
            t[f"{bone}.giro"] = -360.0 * rounds * u if title not in ("cade", "si_rialza") else -360.0 * (1 - (1 - u) ** 2 if title == "cade" else u ** 2)
    return made
