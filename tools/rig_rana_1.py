"""Ricetta della rana, stadio 1: il girino tondo cogli occhi enormi, il bernoccolo in testa e la coda grande quanto lui. La coda sono
quattro ossa in fila, piu' la piega chiara della pinna (fold); la mandibola chiara si apre su una bocca vuota.
Si sforna con python3 tools/rig_bake.py rana_1."""

import numpy as np

import rig_cut
import rig_moves
import rig_tadpole_spring
from rig_core import Part, ellipse, near_to, patches, smooth_shape, step
from rig_dots import sweep
from rig_float import Float
from rig_spines import above_ground, swell

NAME = "rana_1"
PICTURE = "rana_1"
BLOCK = 3.0
INK = (0, 0, 1)
SKIN, LIGHT, MID, DEEP, CREAM, SHADE, THROAT, TONGUE = (56, 135, 188), (82, 172, 210), (48, 100, 144), (38, 78, 112), (234, 232, 203), (176, 175, 150), (22, 26, 44), (152, 84, 104)
ROLES = rig_moves.ROLES
LEGS = []

BONES = [
    ("body", None, (108, 238), (108, 180)),
    ("head", "body", (112, 194), (34, 182)),
    ("jaw", "head", (112, 212), (34, 220)),
    ("eye_near", "head", (88.5, 182), (88.5, 162)), ("glint", "eye_near", (87, 174), (87, 166)), ("lid_near", "eye_near", (88.5, 158.6), (88.5, 205)),
    ("eye_far", "head", (15, 174), (15, 158)), ("glint_far", "eye_far", (15, 168), (15, 162)), ("lid_far", "eye_far", (15, 155.5), (15, 192)),
    ("bump", "head", (91.5, 129), (91.5, 106)),
    ("leg_far", "head", (40, 222), (32, 240)), ("leg_near", "body", (126, 220), (120, 250)), ("leg_back", "body", (160, 206), (170, 228)),
    ("tail1", "body", (178, 160), (222, 144)), ("tail2", "tail1", (222, 144), (226, 98)), ("tail3", "tail2", (226, 98), (229, 62)), ("tail4", "tail3", (229, 62), (231, 26)), ("fold", "tail3", (214, 84), (194, 66)),
]
LOOSE = [("bump", 0.15, 170.0, 9.0), ("tail3", 0.14, 120.0, 10.0), ("tail4", 0.22, 120.0, 9.0), ("fold", 0.25, 130.0, 9.0), ("leg_near", 0.25, 150.0, 10.0), ("leg_back", 0.25, 150.0, 10.0), ("leg_far", 0.25, 150.0, 10.0), ("jaw", 0.05, 200.0, 14.0)]

EYE = ellipse(88.5, 182.5, 22.3, 23.6)
EYE_FAR = [(0, 185), (0, 167), (6, 160), (9, 154), (21, 154), (28.5, 159), (28.5, 180), (25, 191.5), (19, 193), (8, 193), (6, 186)]
BUMP = [(77, 130), (77.5, 118), (80, 110), (85, 103), (99.5, 103), (104, 109), (106, 122), (102, 131), (90, 133)]
JAW = [(18, 206), (24, 202.5), (50, 202), (61, 206), (66, 212), (74, 216), (106, 216), (110, 214.5), (113.5, 220), (121, 220.5), (121, 229), (114, 237), (106, 246), (62, 246), (52, 240), (48, 234), (42, 229.5), (32, 225.5), (22, 220)]
LEG = [(121, 230), (122, 221), (130, 219), (140, 219), (148, 226), (143, 240), (136, 250), (122, 257), (104, 257), (104, 240), (113, 237)]
LEG_BACK = [(156, 208), (158, 203), (168, 201), (178, 205), (186, 214), (184, 226), (172, 234), (154, 234), (155, 222)]
LEG_FAR = [(20, 224), (28, 225.5), (33, 223), (42, 232), (50, 234), (52, 246), (26, 246), (20, 238)]
FOLD = [(203, 36), (206.5, 46), (206.5, 60), (210, 73), (216, 82), (221, 90), (220.5, 102), (216, 112), (206, 117), (204, 122), (194, 122), (190, 108), (184, 90), (184, 60), (190, 44), (198, 36)]
FIN = [(196, 14), (260, 14), (260, 60), (236, 86), (233, 94), (221, 94), (214, 84), (205, 66), (200, 46)]
TAIL = [(172, 120), (190, 116), (200, 124), (216, 114), (221, 92), (233, 90), (244, 118), (244, 160), (224, 178), (196, 194), (182, 194), (182, 180), (182, 160), (177, 146), (172, 134)]

BODY = [(4, 206), (4, 150), (20, 130), (60, 112), (130, 108), (160, 118), (172, 128), (177, 146), (182, 158), (182, 192), (174, 200), (158, 206), (156, 216), (146, 226), (140, 219), (122, 221.5), (113.5, 220.5), (110, 214.5), (106, 216), (74, 216), (66, 212), (61, 206), (50, 202), (24, 202.5), (18, 206)]

# I punti che possono toccare terra, ognuno col suo osso.
EDGE = [((22, 243), "leg_far"), ((3, 190), "eye_far"), ((60, 246), "jaw"), ((122, 256), "leg_near"), ((8, 176), "eye_far"), ((14, 204), "head"), ((26, 222), "jaw"), ((44, 236), "jaw"), ((66, 243), "jaw"), ((104, 243), "jaw"), ((112, 252), "leg_near"), ((136, 246), "leg_near"), ((176, 226), "leg_back"), ((30, 243), "leg_far"), ((190, 190), "body"), ((182, 194), "body"),
        ((30, 142), "head"), ((60, 118), "head"), ((92, 106), "bump"), ((130, 114), "body"), ((164, 130), "body"), ((212, 176), "tail1"), ((234, 140), "tail2"), ((236, 118), "tail2"), ((190, 62), "fold"), ((190, 92), "fold"), ((200, 122), "fold"), ((244, 60), "tail4"), ((253, 28), "tail4"), ((222, 24), "tail4"), ((206, 36), "tail4")]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=5.0)
    whole = Part("body", ["body", "head"], BLOCK, INK).reach(line=5.0)
    # Il corpo continua sotto occhi, bernoccolo e zampe.
    whole.fill(EYE, SKIN).fill([(14, 160), (30, 156), (32, 196), (12, 198), (11, 176)], SKIN).fill([(76, 115), (106, 113), (108, 134), (76, 134)], LIGHT, 4.5)
    whole.fill([(112, 212), (124, 214), (140, 216), (146, 224), (130, 232), (112, 232)], DEEP).fill([(150, 206), (160, 198), (176, 200), (174, 210), (156, 218)], MID)
    throat = Part("throat", ["head", "jaw"], BLOCK, INK).reach(outlined=False)
    throat.fill([(28, 196), (50, 192), (70, 196), (90, 204), (112, 206), (116, 214), (112, 222), (70, 226), (40, 218), (28, 208)], THROAT)
    throat.fill(ellipse(72, 216, 22, 7), TONGUE)
    jaw = new("jaw", ["jaw", "head"]).fill([(24, 200), (40, 197), (58, 200), (70, 207), (90, 210.5), (112, 209), (124, 214), (122, 230), (100, 238), (60, 236), (30, 216)], CREAM, 4.5)
    jaw.fill([(108, 214), (128, 214), (128, 232), (112, 238), (104, 228)], SHADE)
    leg = new("leg_near", ["body", "leg_near"])
    back = new("leg_back", ["body", "leg_back"]).fill(smooth_shape([(152, 204), (164, 196), (174, 200), (172, 212), (158, 214)]), SKIN)
    far = new("leg_far", ["leg_far"]).fill(smooth_shape([(30, 230), (36, 218), (50, 216), (56, 226), (52, 238), (38, 240)]), DEEP, 5.0)
    eye, eye_far, bump = new("eye_near", ["eye_near"]), new("eye_far", ["eye_far"]), new("bump", ["head", "bump"])
    fold = new("fold", ["fold", "tail2", "tail3"])
    fin = new("fin", ["tail2", "tail3", "tail4"]).fill([(202, 40), (212, 34), (224, 50), (228, 112), (212, 112), (198, 104), (194, 84), (194, 60)], MID, 4.5)
    tail = new("tail", ["body", "tail1", "tail2", "tail3"]).fill([(150, 132), (180, 128), (188, 140), (188, 186), (176, 190), (150, 180)], MID)
    tail.fill([(196, 124), (206, 117), (216, 112), (219, 100), (222, 86), (232, 86), (232, 120), (200, 132)], SKIN, 4.5)
    # Gli occhi sono scuri quanto il contorno: si prendono per colore, il resto si divide da se'.
    rgb = src[..., :3]
    plain = (src[..., 3] > 0.5) & ((rgb.max(-1) - rgb.min(-1) < 0.13) | (rgb.max(-1) < 0.28))
    eyes = np.zeros(plain.shape, bool)
    for part, shape in ((eye, EYE), (eye_far, EYE_FAR)):
        mine = near_to(patches(plain & rig_cut.area_of(shape))[0], 0.7) & (src[..., 3] > 0.5)
        part.reach(keeps=True, grow=0.0, outlined=False).take_mask(src, mine)
        eyes |= mine
    rig_cut.share(src, [(bump, BUMP), (leg, LEG), (back, LEG_BACK), (whole, BODY), (jaw, JAW), (far, LEG_FAR), (fold, FOLD), (fin, FIN), (tail, None)], 0.2, 5.6, without=near_to(eyes, 1.0) & (src[..., 3] > 0.5))
    rig_cut.touch_up(src, jaw, [(30, 200), (113, 200), (113, 219), (62, 219), (40, 214), (30, 208)], CREAM, lambda c: c.max(-1) < 0.62)
    rig_cut.touch_up(src, jaw, [(16, 198), (124, 198), (124, 236), (60, 236), (40, 226), (16, 214)], SHADE, lambda c: (c[..., 2] > c[..., 0] + 0.05) & (c.max(-1) > 0.2))
    # Le briciole di contorno che restano sul corpo sotto l'occhio e attorno al bernoccolo.
    dark = lambda c: c.max(-1) < 0.52
    rig_cut.touch_up(src, whole, [(x, min(y, 208)) for x, y in ellipse(88.5, 182.5, 29, 29)], SKIN, dark)
    rig_cut.touch_up(src, whole, [(77, 122), (106, 122), (106, 142), (77, 142)], LIGHT, dark)
    glints = []
    for name, cx, cy, rx, ry, holder in (("glint", 87, 174.5, 10.5, 9.0, eye), ("glint_far", 14.6, 168, 6.2, 6.6, eye_far)):
        box = [(cx - rx, cy - ry), (cx + rx, cy - ry), (cx + rx, cy + ry), (cx - rx, cy + ry)]
        white = (src[..., :3].min(-1) > 0.38) & rig_cut.area_of(box)
        shine = Part(name, [name], BLOCK, INK).reach(keeps=True, grow=0.0, outlined=False)
        shine.take_mask(src, white)
        holder.fill(box, (52, 47, 50))
        holder.real[white, 3] = 0.0
        glints.append(shine)
    lids = []
    # La palpebra ha i toni della pelle li' attorno: chiara in alto, piu' scura in basso.
    lid = Part("lid_near", ["lid_near"], BLOCK, INK).fill(ellipse(88.5, 182, 23.6, 24.6), SKIN)
    lid.fill([(x, min(y, 184)) for x, y in ellipse(88.5, 182, 23.6, 24.6)], (64, 148, 197)).fill([(x, min(y, 172)) for x, y in ellipse(88.5, 182, 23.6, 24.6)], (74, 161, 205))
    lid.stroke([(69, 193), (82, 194.5), (96, 194.5), (108, 193)], 4.6)
    lid_far = Part("lid_far", ["lid_far"], BLOCK, INK).fill([(2, 184), (2, 168), (8, 161), (10, 155), (20, 155), (27.5, 160), (27.5, 180), (24, 190), (18, 192.5), (8, 192.5)], INK)
    lid_far.fill([(5, 182), (5, 169), (11, 162), (12, 158), (19, 158), (27.5, 163), (27.5, 180), (22, 189), (10, 189)], SKIN).stroke([(6, 182), (14, 183.5), (25, 183)], 4.2)
    parts = [tail, fin, fold, far, back, throat, jaw, whole, leg, bump, eye_far, glints[1], lid_far, eye, glints[0], lid]
    sweep(src, parts)
    return parts


def front(x):
    """Quanto la pelle segue la testa."""
    return step(134, 84, x)


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        w.put("head", front(x)).put("body", 1 - front(x))
    elif part.name == "throat":
        low = step(208, 222, y) * step(112, 90, x)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "jaw":
        own = step(126, 104, x)
        w.put("jaw", own).put("head", 1 - own)
    elif part.name == "leg_near":
        w.put("leg_near", step(219, 232, y)).put("body", step(232, 219, y))
    elif part.name == "leg_back":
        w.put("leg_back", step(202, 214, y)).put("body", step(214, 202, y))
    elif part.name == "bump":
        w.put("bump", step(132, 122, y)).put("head", step(122, 132, y))
    elif part.name == "fold":
        # In basso resta attaccata alla coda, in mezzo e in cima si apre da se'.
        low = step(96, 120, y)
        own = 0.8 * step(212, 200, x) * (1 - low)
        w.put("fold", own).put("tail2", low).put("tail3", 1 - own - low)
    elif part.name == "fin":
        w.chain(part.bones, 4.0)
    elif part.name == "tail":
        free = step(172, 196, x)
        w.chain(part.bones[1:], 4.0, free)
        w.add("body", 1 - free)


def drape(made, lid, eye, tall, radius):
    """La palpebra mentre scende e' larga quanto l'occhio tondo a quell'altezza: in cima stretta, da meta' in giu' tutta."""
    for clip in made.values():
        t = clip["tracks"]
        if f"{lid}.lungo" in t:
            down = np.minimum(np.clip(t[f"{lid}.lungo"], 0, 1) * tall, radius)
            chord = np.sqrt(np.maximum(radius ** 2 - (radius - down) ** 2, 4.0)) / radius
            t[f"{lid}.largo"] = chord * (1 + np.maximum(t.get(f"{eye}.lungo", 0.0), 0.0)) - 1.0


def lifted(made, **bumps):
    """Qualche pixel in piu' da terra dove le parti molli arrivano oltre: {momento: [(secondi, pixel)...]}."""
    for title, points in bumps.items():
        t = made[title]["tracks"]
        when = np.linspace(0, made[title]["seconds"], len(t["body.y"]))
        t["body.y"] = t["body.y"] + np.interp(when, *zip(*points))
    return made


def clips():
    made = rig_tadpole_spring.clips(Float(BONES, hip=(170, 236), shoulder=(60, 236), middle=(104, 182), whip=[0.28, 0.36, 0.26, 0.3], late=0.035))
    drape(made, "lid_near", "eye_near", 47.0, 23.5)
    drape(made, "lid_far", "eye_far", 37.0, 18.5)
    made = above_ground(swell(made, ["head"]), BONES, EDGE, floor=3.0, lying=1.0)
    return rig_moves.softly(lifted(made, morde=[(0.42, 0), (0.46, 4), (0.52, 3), (0.62, 0)]), BONES, teme=0.45, pronto=0.45)
