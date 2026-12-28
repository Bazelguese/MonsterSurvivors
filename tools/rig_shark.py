"""Gli squali martello di metallo (stadi 1-3): come si montano i loro pezzi (le forme le da' ogni ricetta). I movimenti sono
uno per file: rig_shark_nail (Martellotto), rig_shark_jet (Turbomaglio, coi getti e le ventole) e rig_shark_anvil (Incudone).

Ossa: body; neck, head, jaw, lid_far e lid_near; sail, fin, fin_far, vent; c1, tail; chi ha le turbine tf e tn,
coi getti jf1-jf2 e jn1-jn2, e chi ha le ventole wf e wn."""

import numpy as np

from rig_core import Part, ellipse, poly_mask, step



def build(src, recipe, shapes, roots, lids, throat, dark, fans=()):
    """shapes = {pezzo: contorno}; roots = {pezzo: forme con cui continua sotto quelli davanti}; lids = [(osso, ellisse, colori)];
    throat = il buio dietro la mascella; fans = [(osso, centro, raggio)], la ventola tolta dalla sua turbina."""
    bones_of = {"jet_far": ["jf1", "jf2"], "jet_near": ["jn1", "jn2"], "turb_far": ["tf"], "turb_near": ["tn"], "body": ["neck", "body", "c1", "tail"]}
    new = lambda name, bones=None: Part(name, bones or bones_of.get(name, [name]), recipe.BLOCK, recipe.INK)
    skin = lambda c: c.max(-1) > 0.2
    made = {}
    # Il nero che nel disegno riempie il vuoto fra due pezzi vicini non e' di nessuno: chi se lo portasse via avrebbe uno sbafo attaccato.
    for area in getattr(recipe, "GAPS", []):
        src[..., 3][(poly_mask(area) > 0.5) & (src[..., :3].max(-1) < 0.2)] = 0.0
    # Un avanzo di un pezzo attaccato a un altro diventa contorno.
    for area in getattr(recipe, "INKED", []):
        src[..., :3][poly_mask(area) > 0.5] = np.array(recipe.INK) / 255.0
    for name, shape in shapes.items():
        part = new(name)
        if name in roots:
            # La mascella finisce sotto la testa e la pinna: li' dietro non ha un bordo suo, se no aprendosi mostra un uncino nero.
            part.reach(*roots[name], like=skin, outlined=name not in ("jaw", "jet_near", "jet_far"))
        for area, color in getattr(recipe, "ROOT_COLORS", {}).get(name, []):
            part.fill(area, color)
        behind = {"turb_far": [], "turb_near": [], "jet_far": ["turb_far", "sail"], "jet_near": ["turb_near"], "head": ["turb_near", "fin", "turb_far"], "jaw": ["head", "fin"], "fin_far": ["jaw", "head"]}.get(name, [])
        holes = [ellipse(*at, r, r) for bone, at, r in fans if name == {"wf": "turb_far", "wn": "turb_near"}[bone]]
        part.take(src, shape, [shapes[other] for other in behind if other in shapes] + holes)
        if holes:
            part.fill(holes[0], dark)
            part.real[..., 3] = np.maximum(part.real[..., 3], 0)
        part.ink_reach = {"jaw": 4.0, "jet_near": 0.5, "jet_far": 0.5, **getattr(recipe, "LINES", {})}.get(name, getattr(recipe, "LINE", None))
        made[name] = part
    body = new("body")
    body.reach(*roots["body"], like=skin)
    for area, color, *line in getattr(recipe, "HIDDEN", []):  # il muso tondo sotto il martello, coi colori suoi: si vede quando la testa si china
        body.fill(area, color, *line)
    wheels = []
    for bone, at, r in fans:
        wheel = new(bone)
        wheel.reach(keeps=True, outlined=False, exact=True, grow=0.0)
        wheel.take(src, ellipse(*at, r, r))
        wheels.append(wheel)
    # Il bordo di sotto di una turbina tocca la testa: gli si dice di chi e', se no se lo porta via lei.
    rims = []
    for bone, area in getattr(recipe, "RIMS", []):
        rim = new("rim_" + bone, [bone]).reach(keeps=True, outlined=False, exact=True, grow=0.0)
        rim.take(src, area)
        rims.append(rim)
        made["turb_far" if bone == "tf" else "turb_near"].rim = rim
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], list(made.values()) + wheels + rims)
    gap = new("throat", ["neck"]).reach(keeps=True, outlined=False)
    gap.fill(throat, dark)
    order = []
    for name in ("jet_far", "turb_far", "wf", "sail", "fin_far", "throat", "body", "jaw", "vent", "head", "jet_near", "fin", "turb_near", "wn"):
        part = {"throat": gap, "body": body, **{w.name: w for w in wheels}}.get(name, made.get(name))
        if part is not None:
            order.append(part)
            if getattr(part, "rim", None):
                order.append(part.rim)
    for bone, (cx, cy, rx, ry), (low, high) in lids:
        lid = new(bone)
        lid.fill(ellipse(cx, cy, rx, ry), low)
        lid.fill(ellipse(cx, cy - ry * 0.18, rx, ry * 0.8), high)
        # L'occhio chiuso e' una riga quasi dritta.
        lid.stroke([(cx - rx * 0.85, cy + 1.0), (cx, cy + 1.6), (cx + rx * 0.85, cy + 1.0)], 2.4, recipe.INK)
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
