"""Ricetta di Scintillo (furetto, stadio 1). Coda, quattro zampe, busto col collo, mandibola,
bocca, testa, palpebre. Dove un pezzo ne copriva un altro il disegno non c'era: qui viene
completato (pancia dietro le zampe, collo sotto la testa, quarta zampa, interno della bocca).
Si sforna con python3 tools/rig_bake.py furetto."""

import numpy as np

import rig_ferret_evolve as evolve
import rig_moves
from rig_core import RES, Part, curve, poly_mask, step

NAME = "furetto_1"
PICTURE = "furetto_mascherato_1"

INK = (3, 13, 11)
RED = (172, 40, 36)
RED_DARK = (126, 32, 32)
LEG = (69, 28, 29)
BEIGE = (174, 149, 126)
MASK = (255, 42, 34)
MASK_DARK = (92, 20, 22)
MOUTH = (74, 12, 20)
TONGUE = (206, 84, 92)
TOOTH = (250, 238, 214)
MUZZLE = (120, 72, 66)

# Le ossa: nome, da chi dipende, dove gira, dove finisce.
BONES = [
    ("body", None, (128, 190), (100, 180)),
    ("hips", "body", (152, 188), (172, 188)),
    ("chest", "body", (104, 180), (78, 172)),
    ("neck", "chest", (84, 166), (82, 138)),
    ("head", "neck", (84, 134), (50, 100)),
    ("jaw", "head", (54, 133), (20, 134)),
    ("ear_near", "head", (100, 92), (112, 66)),
    ("ear_far", "head", (38, 70), (34, 56)),
    ("flame", "head", (88, 106), (106, 98)),
    ("lid_near", "head", (60, 97), (60, 122)),
    ("lid_far", "head", (13, 95), (13, 113)),
    ("tail1", "hips", (168, 206), (190, 209)),
    ("tail2", "tail1", (190, 209), (210, 213)),
    ("tail3", "tail2", (210, 213), (230, 208)),
    ("tail4", "tail3", (230, 208), (250, 188)),
    ("fn1", "chest", (112, 188), (115, 214)),
    ("fn2", "fn1", (115, 214), (113, 236)),
    ("fn3", "fn2", (113, 236), (100, 244)),
    ("ff1", "chest", (74, 184), (74, 206)),
    ("ff2", "ff1", (74, 206), (70, 224)),
    ("ff3", "ff2", (70, 224), (56, 230)),
    ("hn1", "hips", (156, 192), (151, 212)),
    ("hn2", "hn1", (151, 212), (164, 225)),
    ("hn3", "hn2", (164, 225), (150, 232)),
    ("hf1", "hips", (116, 184), (111, 204)),
    ("hf2", "hf1", (111, 204), (124, 217)),
    ("hf3", "hf2", (124, 217), (110, 224)),
]
# Le zampe: coscia, gamba, piede, e da che parte piega il ginocchio (+1 = in avanti).
ROLES = {**rig_moves.ROLES, "gather": evolve.GATHER}
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
# Le ossa morbide: vanno dietro al movimento da sole (quanto, molla, freno).
LOOSE = [("tail1", 0.25, 90.0, 9.0), ("tail2", 0.5, 70.0, 7.0), ("tail3", 0.75, 55.0, 6.0), ("tail4", 1.0, 45.0, 5.0),
         ("ear_near", 0.7, 160.0, 12.0), ("ear_far", 0.7, 160.0, 12.0), ("flame", 0.6, 120.0, 10.0)]


def build_parts(src):
    parts = []
    # --- Coda: sotto al sedere continua, cosi' puo' alzarsi senza staccarsi.
    tail = Part("tail", ["tail1", "tail2", "tail3", "tail4"], 0.0, INK)
    tail.fill(curve([(182, 186), (166, 190), (157, 204), (164, 220), (184, 229)]), BEIGE, 5.0, False)
    tail.fill([(166, 192), (184, 188), (184, 204), (166, 204)], (250, 234, 207))
    tail.take(src, [(172, 178), (256, 178), (256, 240), (176, 240), (175, 226), (172, 200)])
    parts.append(tail)

    # --- Zampa dietro lontana: quasi tutta nascosta nel disegno. E' la copia di
    # quella vicina, piu' scura, al posto che dicono i pezzetti che si vedono.
    haunch = [(147, 180), (139, 190), (135, 200), (136, 210), (141, 217), (145, 220), (141, 224), (140, 238), (150, 244), (176, 242),
              (177, 225), (173.5, 212), (173.5, 190), (175, 186), (171, 178), (160, 174), (151, 176)]
    near = src.copy()
    near[..., 3] *= poly_mask(haunch) > 0.5
    far = np.zeros_like(src)
    dx, dy = -40 * RES, -8 * RES
    far[:dy, :dx] = near[-dy:, -dx:]
    lum = far[..., :3].copy()
    far[..., :3] = lum * np.array([0.50, 0.52, 0.60])
    hf = Part("hind_far", ["hf1", "hf2", "hf3"], 0.0, INK)
    hf.under = far
    hf.take(src, [(94, 207), (145, 207), (145, 240), (94, 240)])   # i pezzetti che nel disegno si vedono
    parts.append(hf)

    # --- Zampa davanti lontana: la coscia continua sotto il petto.
    ff = Part("front_far", ["ff1", "ff2", "ff3"], 0.0, INK)
    ff.fill([(60, 200), (61, 182), (68, 174), (80, 174), (87, 184), (86, 206)], LEG, 4.0)
    ff.fill([(62, 206), (62, 184), (86, 184), (85, 206)], LEG)
    ff.take(src, [(56, 184), (62, 190), (68, 197), (78, 204), (87, 208), (91, 209), (91, 215), (84, 240), (44, 242), (44, 220), (56, 214)])
    parts.append(ff)

    # --- Busto e collo: la pancia continua dietro le zampe vicine, il collo sotto la testa.
    body = Part("body", ["hips", "chest", "neck", "head"], 0.0, INK).reach(grow=3.5)
    belly = curve([(60, 183), (70, 193), (84, 201), (97, 206), (116, 209), (136, 209), (156, 208), (168, 202), (174, 190), (172, 178)])
    body.fill([(58, 176), (100, 164), (160, 166)] + belly[::-1], RED_DARK)
    body.fill([(98, 176), (110, 168), (168, 168), (172, 190), (150, 194), (128, 190), (104, 196)], RED)
    body.stroke(belly, 5.0)
    # Il collo, sotto la testa.
    body.fill([(53, 146), (54, 122), (70, 112), (96, 110), (107, 114), (110, 146)], BEIGE)
    body.fill([(86, 146), (87, 126), (92, 111), (106, 113), (111, 146)], RED_DARK)
    body.stroke([(51, 146), (52, 122)], 5.0)
    body.stroke([(110.5, 146), (109.5, 119)], 5.0)
    chin = [(40, 146), (50, 141.5), (62, 142.5), (76, 140), (90, 135), (99, 128), (105, 119), (107, 108), (107, 101), (130, 101)]
    body.take(src, chin + [(200, 150), (178, 184), (174.5, 184), (171, 178), (165, 173), (118, 173), (112, 175), (103, 182), (96, 190), (98, 206), (86, 204), (76, 198), (66, 190), (58, 182), (44, 180), (36, 150)])
    body.take(src, [(112, 172), (165, 172), (171, 178), (171, 211), (100, 211), (100, 184)])   # la pancia fra le due zampe
    parts.append(body)

    # --- Zampa dietro vicina, con la coscia.
    hn = Part("hind_near", ["hn1", "hn2", "hn3"], 0.0, INK)
    hn.take(src, haunch)
    parts.append(hn)

    # --- Zampa davanti vicina, con la spalla.
    fn = Part("front_near", ["fn1", "fn2", "fn3"], 0.0, INK)
    fn.take(src, [(97.5, 191), (103, 184), (110, 178), (120, 178), (124.5, 182), (127, 196), (128.5, 208), (129, 214), (128.5, 226), (127.5, 234), (130, 240), (124, 256), (88, 256), (88, 232),
                  (98.5, 226), (99, 208), (98, 200)])
    parts.append(fn)

    # --- Bocca: l'interno si allunga fra labbro e mandibola; coi denti di sopra.
    lip = [(11, 124), (20, 127.5), (28, 128), (36, 130.5), (47, 132.5), (54, 133)]
    mouth = Part("mouth", ["head", "jaw"], 0.0, INK).reach(keeps=True)
    mouth.fill([(12, 122), (22, 124), (36, 126), (54, 129), (54, 137), (44, 139), (26, 137), (14, 131)], MOUTH, 3.0)
    mouth.fill([(24, 134), (36, 132), (46, 135), (40, 138), (28, 137)], TONGUE)
    parts.append(mouth)
    fangs = Part("fangs", ["head"], 0.0, INK).reach(keeps=True)
    fangs.fill([(18, 124), (24, 125), (21.5, 136)], TOOTH)
    fangs.fill([(36, 127), (43, 129), (38.5, 140)], TOOTH)
    fangs.fill([(27, 126), (31, 126), (29, 131)], TOOTH)
    parts.append(fangs)

    jaw = Part("jaw", ["jaw"], 0.0, INK).reach(keeps=True)
    under = [(x, y) for x, y in lip]
    jaw.fill([(14, 125), (30, 126), (56, 130), (56, 139), (30, 139), (17, 132)], MUZZLE)
    jaw.take(src, under + [(56, 136), (54, 146), (30, 146), (6, 134), (6, 124)])
    # Il dente di sotto, che si vede solo a bocca aperta.
    parts.append(jaw)

    head = Part("head", ["head", "ear_near", "ear_far", "flame"], 0.0, INK)
    head.take(src, [(0, 124)] + under + [(55, 138), (50, 141.5), (62, 142.5), (76, 140), (90, 135), (99, 128), (105, 119), (107, 108), (107.5, 102), (126, 100), (126, 50), (0, 50)])
    parts.append(head)

    # --- Palpebre: chiuse di regola non si vedono (l'osso le schiaccia in alto).
    for name, cx, cy, rx, ry in (("lid_near", 60.5, 111, 13.5, 14.0), ("lid_far", 13, 104, 6.0, 10.0)):
        lid = Part(name, [name], 0.0, INK)
        ring = [(cx + rx * np.cos(a), cy + ry * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 28, endpoint=False)]
        lid.fill(ring, MASK)
        low = [(cx + rx * np.cos(a), cy + ry * np.sin(a)) for a in np.linspace(0.12 * np.pi, 0.88 * np.pi, 12)]
        lid.stroke(low, 3.2, MASK_DARK)
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        back = step(100, 158, x)
        up = step(174, 142, y) * step(122, 108, x)
        # La cima del collo segue la testa: cosi' sulla nuca non si apre mai.
        nape = step(126, 106, y)
        w.put("neck", up * (1 - nape)).put("head", up * nape)
        w.put("hips", back * (1 - up)).put("chest", (1 - back) * (1 - up))
    elif part.name == "head":
        near = step(84, 70, y) * step(84, 108, x) * 0.8
        far = step(70, 60, y) * step(48, 38, x) * 0.7
        flame = step(88, 106, x) * step(84, 92, y) * step(126, 112, y) * 0.6 * (1 - near)
        w.put("ear_near", near).put("ear_far", far).put("flame", flame).put("head", 1 - near - far - flame)
    elif part.name == "mouth":
        low = step(125, 135, y) * step(56, 44, x)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    else:
        w.leg(part.bones)


def clips():
    """Qui i movimenti sono come sono scritti."""
    return {**rig_moves.clips(), evolve.GATHER: evolve.curl()}
