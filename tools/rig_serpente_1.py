"""Ricetta del serpente delle correnti, stadio 1: il cucciolo acciambellato sulle sue spire, testa tonda, perla in fronte, due baffi lunghi
e la coda a ricciolo. Il corpo e' un tubo solo tagliato in quattro (davanti, sopra, dietro, coda): sotto ogni taglio continua intero.
Si sforna con python3 tools/rig_bake.py serpente_1."""

import numpy as np

import rig_dots
import rig_moves
from rig_core import Part, aside_bones, curve, ellipse, near_to, over, poly_mask, smooth_shape
from rig_serpent import Rope, Tube, dark_lines, share
from rig_serpent_wind import curl

NAME = "serpente_1"
PICTURE = "serpente_1"
BLOCK = 2.0
INK = (10, 10, 20)

# Il tubo: (pancia, dorso), dalla nuca alla punta della coda.
SECTIONS = [
    ((70, 82), (122, 88)), ((70, 100), (120, 106)), ((70, 118), (116, 124)), ((60, 134), (110, 136)), ((54, 150), (105, 150)), ((50, 166), (104, 164)), ((50, 184), (105, 176)),
    ((53, 204), (107, 182)), ((62, 222), (111, 186)), ((76, 236), (117, 191)), ((94, 246), (125, 195)), ((114, 252), (134, 198)), ((136, 253.5), (143, 198)),
    ((158, 251), (151, 195)), ((180, 244), (158, 190)), ((200, 230), (164, 185)), ((214, 212), (167, 181)), ((222, 190), (168, 180)), ((219, 168), (168, 181)),
    ((208, 151), (166, 184)), ((192, 140), (160, 190)), ((174, 131), (152, 195)), ((152, 131), (142, 199)), ((134, 137), (130, 201)), ((116, 134), (118, 199)),
    ((98, 129), (106, 196)), ((80, 126.5), (92, 190)), ((62, 128), (78, 184)), ((44, 131), (66, 179)), ((27, 141), (60, 177)), ((15, 156), (56, 175)), ((11, 176), (55, 174)),
    ((16, 197), (57, 172)), ((31, 209), (62, 171)), ((50, 217), (70, 171)), ((74, 222), (84, 172)), ((104, 224), (104, 173)), ((140, 222), (138, 172)), ((176, 214), (170, 168)),
    ((206, 204), (196, 162)), ((229, 189), (207, 153)), ((243, 166), (216, 142)), ((248, 140), (222, 130)), ((248.5, 116), (225, 116)), ((246, 98), (225, 102)), ((238, 78), (222, 90)), ((224, 65), (214, 84)), ((208, 63), (206, 84)),
]
CUT = {"front": (0, 18), "top": (16, 32), "back": (30, 40), "tail": (37, 47)}      # da che sezione a che sezione va ogni pezzo
TUBE = Tube(SECTIONS, bones=32)


SKY, PALE, DEEP, NIGHT, WHITE = (163, 199, 216), (182, 204, 230), (98, 144, 192), (76, 112, 145), (252, 250, 247)
CREAM, SAND = (238, 232, 186), (200, 184, 170)
RED, WINE, TONGUE, TONGUE_LIGHT = (122, 36, 44), (70, 20, 32), (238, 110, 84), (252, 156, 116)
WHISKER_NEAR = [(93, 95.2), (113, 95.2), (122, 92), (131, 88), (139, 82), (145, 76), (148.5, 70), (147.5, 60), (147, 48), (143, 41), (137, 39), (137, 30), (150, 30), (157, 40), (163, 45), (163, 72), (158, 76), (153, 84), (146, 91), (140, 96), (133, 99.5), (124, 101.6), (108, 101.6), (98, 99.6), (93, 97)]
WHISKER_FAR = [(6, 0), (56, 0), (56, 14), (34, 14), (22, 28), (21, 46), (24, 56), (29, 61), (28.4, 69.4), (20, 71), (6, 54)]
JAW = [(47, 92), (52, 90.5), (60, 94), (70, 100), (75.6, 102), (75.6, 110.6), (83, 111), (83, 104.8), (114, 104.8), (108.4, 109), (100.6, 117.2), (62, 117.6), (56, 124), (30, 106), (38, 97.6), (45, 97.4)]
EYE_NEAR, EYE_FAR = ellipse(100, 75.4, 20, 21.4), [(39.5, 56), (46, 48.6), (56, 44), (61, 49), (61, 58), (57.6, 67), (52, 75), (42, 76), (36, 71), (36.4, 62)]

# Srotolato, dalla schiena al ricciolo il corpo e' un pezzo solo.
SLIM = [(0, 25), (0.55, 26), (0.8, 21), (0.9, 15), (1, 11)]
ROPE = Rope(TUBE, 214, 690, [(200, 25.6), (420, 26.4), (612, 21.4), (690, 14.6)], SLIM, squeeze=[(270, 600, 0.28)], x0=8.0, y0=224.0)

WIND = {"gust": (120, 110)}      # il vento nel foglio dipinto
ASIDE = tuple(WIND) + tuple(ROPE.names)
BONES = [("body", None, (130, 250), (130, 150))] + TUBE.rows() + [
    ("head", "body", (98, 104), (84, 40)),
    ("jaw", "head", (100, 106), (46, 106)),
    ("fin", "head", (132, 92), (168, 92)),
    ("far1", "head", (24, 66), (14, 46)), ("far2", "far1", (14, 46), (16, 20)), ("far3", "far2", (16, 20), (50, 6)),
    ("near1", "head", (97, 97), (136, 92)), ("near2", "near1", (136, 92), (155, 68)), ("near3", "near2", (155, 68), (144, 35)),
    ("u1", "head", (64, 99), (44, 104)), ("u2", "u1", (44, 104), (22, 113)),
    *aside_bones(WIND), *ROPE.rows(),
    ("lid_far", "head", (48, 45), (46, 74)), ("lid_near", "head", (100, 55), (100, 95)),
]
BONES += [("lip", "body", (150, 205), (170, 205))]
BONES += [(name, "lip", at, tip) for name, _, at, tip in TUBE.rows(names=["lip" + n[1:] for n in TUBE.names])[3:14]]      # l'orlo della ciambella davanti alla testa, quando ci si tuffa dentro
LEGS = []
LOOSE = [("far1", 0.10, 180.0, 15.0), ("far2", 0.14, 130.0, 11.0), ("far3", 0.16, 100.0, 9.0), ("near1", 0.08, 190.0, 16.0), ("near2", 0.14, 130.0, 11.0), ("near3", 0.18, 100.0, 9.0), ("fin", 0.10, 200.0, 14.0)]


LIP = [(46, 184), (60, 180), (76, 179), (92, 181), (104, 184), (112, 187), (124, 194), (137, 197), (148, 194), (158, 188), (169, 180), (186, 176), (224, 172)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    span = lambda name: [TUBE.marks[k] for k in CUT[name]]
    names = lambda name: [n for n, at, end in zip(TUBE.names, TUBE.at, np.append(TUBE.at[1:], TUBE.long)) if end > span(name)[0] - 1 and at < span(name)[1] + 1]
    front, top, back, tail = (new(n, names(n)) for n in ("front", "top", "back", "tail"))
    head, jaw = new("head", ["head", "fin"]), new("jaw", ["jaw"])
    near, far = new("near", ["near1", "near2", "near3"]), new("far", ["far1", "far2", "far3"])
    lines = dark_lines(src, zones=[[(182, 60), (250, 60), (250, 190), (224, 190), (221, 160), (204, 150), (182, 130)]])
    share(src, [
        (near, WHISKER_NEAR), (far, WHISKER_FAR), (head, [(20, 64), (30, 60), (50, 20), (120, 20), (136, 64), (180, 64), (180, 112), (160, 126), (124, 121), (117, 110), (112, 104.6), (82.4, 105.4), (82.4, 111), (76, 110), (76, 102), (70, 100), (60, 94), (52, 90.5), (47, 92), (45, 97.4), (38, 97.6), (20, 90)]),
        (jaw, JAW),
        (front, [(60, 117), (100.6, 117), (112, 104), (126, 112), (114, 132), (106, 148), (103, 160), (104, 178), (112, 186), (124, 194), (137, 196), (148, 194), (158, 188), (169, 180), (218, 164), (224, 164), (226, 200), (240, 256), (60, 256), (58, 216), (54, 205), (51, 196), (51.6, 160), (57, 149), (59, 138), (62, 130)]),
        (top, [(0, 110), (108, 122), (108, 128), (120, 134), (150, 126), (190, 126), (204, 146), (226, 170), (169, 200), (130, 210), (60, 174), (0, 176)]),
        (back, [(0, 176), (60, 174), (134, 200), (60, 230), (0, 230)]),
        (tail, None)], lines, wide=5.0, even=0.6)
    # Le schegge di riga fuori dalla sagoma del tubo davanti sono di chi gli sta dietro.
    m = TUBE.marks
    stray = (front.real[..., 3] > 0.5) & ~TUBE.hull(0, m[18]) & (poly_mask([(0, 126), (66, 126), (66, 226), (0, 226)]) > 0.5)
    front.real[..., 3] *= ~stray
    back.take_mask(src, stray & (poly_mask([(0, 176), (70, 173), (70, 230), (0, 230)]) > 0.5))
    top.take_mask(src, stray & (poly_mask([(0, 176), (70, 173), (70, 120), (0, 120)]) > 0.5))
    sky = [(-1, PALE), (-0.72, SKY), (0.45, (128, 168, 208)), (0.72, DEEP)]
    dusk = [(-1, NIGHT), (0.3, (62, 96, 130))]
    neck = [(-1, SAND), (0.12, DEEP)]
    front.under = TUBE.paint(0, m[4], [(0, neck)], block=BLOCK)
    top.under = TUBE.paint(m[16], m[32], [(m[16], sky), (m[23], sky), (m[24], dusk), (m[27], dusk), (m[28], sky)], [(m[18] - 26, -0.35, 20, 11, WHITE)], block=BLOCK)
    back.under = TUBE.paint(m[30], m[40], [(m[28], sky), (m[36], sky), (m[38], dusk)], [(m[35] + 14, 0.1, 22, 11, WHITE), (m[35] + 34, -0.25, 15, 9, WHITE)], block=BLOCK)
    tail.under = TUBE.paint(m[37], m[47], [(m[36], sky), (m[38], dusk)], block=BLOCK)
    for part in (front, top, back, tail):
        part.outlined = False
    # Sotto il baffo la testa continua; la mandibola ha la gola dentro.
    head.fill([(90, 90), (126, 88), (150, 70), (164, 74), (160, 90), (140, 100), (124, 102), (90, 102)], SKY)
    head.fill([(20, 58), (36, 58), (36, 76), (24, 78)], SKY)
    head.stroke([(29, 64), (26, 67), (24, 74)], 4.0)
    dirt = near_to(near.real[..., 3] > 0.5, 3.0) & (poly_mask([(126, 80), (146, 73), (158, 78), (164, 84), (150, 100), (126, 101)]) > 0.5) & (src[..., :3].max(-1) < 0.8)
    src[dirt, :3] = head.real[dirt, :3] = np.array(SKY) / 255.0
    jaw.real[..., 3] *= poly_mask([(74, 101), (74, 111), (85, 111), (85, 103)]) < 0.5
    jaw.fill([(44, 84), (112, 88), (110, 110), (80, 108), (60, 100), (45, 95)], CREAM)
    jaw.fill([(45, 97), (46, 78), (84, 82), (88, 104), (76, 108)], RED)
    jaw.fill([(50, 92), (52, 80), (80, 84), (82, 100), (74, 102)], WINE)
    tongue = new("show_tongue", ["u1", "u2"])
    tongue.fill(smooth_shape([(66, 94), (52, 95), (40, 99), (28, 103), (17, 105), (24, 109), (16, 116), (29, 113), (42, 110), (54, 108), (66, 106)]), INK)
    tongue.fill(smooth_shape([(66, 97), (52, 98), (40, 101.6), (30, 105), (30, 109), (42, 107), (54, 105), (66, 103)]), TONGUE)
    tongue.fill([(64, 98), (44, 101.6), (44, 103.6), (64, 100.4)], TONGUE_LIGHT)
    lid_near, lid_far = new("lid_near", ["lid_near"]), new("lid_far", ["lid_far"])
    lid_near.fill(EYE_NEAR, SKY)
    lid_near.stroke(curve([(85, 83), (94, 84), (106, 84), (115, 82.6)]), 3.0)
    lid_far.fill(EYE_FAR, SKY)
    lid_far.stroke(curve([(40, 65.6), (47, 65.4), (54, 63.6)]), 2.8)
    # Una copia dell'orlo davanti: si accende solo quando la testa si tuffa fra le spire.
    lip = new("show_lip", [f"lip{k}" for k in range(3, 14)])
    lip.under = front.real.copy()
    lip.under[..., 3] *= poly_mask(LIP[4:] + [(240, 256), (112, 256), (106, 214)]) > 0.5
    edge = new("edge", ["head"]).stroke(curve(LIP[5:8]), 4.0).painted()
    edge[..., 3] *= front.real[..., 3] > 0.5
    lip.under = over(lip.under, edge)
    parts = [tail, back, top, front, jaw, tongue, far, head, lid_far, lid_near, near, lip, curl(new("show_gust", ["gust"]), WIND["gust"], BLOCK)]
    low, dusk, spot = (168, 188, 226), (90, 128, 166), (150, 172, 208)
    rope = ROPE.paint(new("show_rope", ROPE.names), [
        (0, [(-1, (150, 170, 214)), (-0.62, (104, 142, 192)), (0.12, (150, 186, 208))]), (222, [(-1, (150, 170, 214)), (-0.62, (104, 142, 192)), (0.12, (150, 186, 208))]), (268, [(-1, low), (-0.62, SKY)]), (330, [(-1, low), (-0.6, SKY)]), (480, [(-1, DEEP), (-0.6, (130, 170, 204))]), (610, [(-1, NIGHT), (-0.55, dusk)]), (700, [(-1, (66, 98, 130)), (-0.5, NIGHT)])],
        [([(at, up), (at + long, up + rise)], [wide, wide * 0.86], tone) for at, up, long, rise, wide, tone in ((238, -0.38, 10, 0.16, 15, WHITE), (252, -0.44, 6, 0.0, 12, WHITE), (262, 0.42, 5, 0.1, 5, (120, 172, 214)), (296, 0.36, 24, -0.12, 13, WHITE), (330, 0.2, 14, 0.0, 9, WHITE), (372, -0.4, 26, 0.1, 12, WHITE),
         (418, 0.4, 14, 0.0, 6, DEEP), (462, 0.0, 28, -0.14, 11, (206, 218, 238)), (532, 0.36, 22, 0.0, 9, spot), (586, -0.34, 14, 0.1, 9, spot), (634, 0.3, 4, 0.0, 7, (122, 150, 184)), (658, -0.2, 4, 0.0, 6, (122, 150, 184)))],
        block=BLOCK, ink=INK, line=3.2, ends=(0, 6.0))
    parts.insert([p.name for p in parts].index("front"), rope)
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name in CUT:
        a, b = [TUBE.marks[k] for k in CUT[part.name]]
        at = TUBE.follow(w.x, w.y, a, b)
        if part.name == "tail":      # il ricciolo e' un pezzo solo: gira tutto con la punta
            stiff = np.clip((229 - w.x) / 8, 0, 1) * np.clip((134 - w.y) / 8, 0, 1) * (w.x > 176)
            at *= 1 - stiff[:, None]
            at[:, -1] += stiff
        for name, value in zip(TUBE.names, at.T):
            w.put(name, value)
    elif part.name == "show_lip":
        at = TUBE.follow(w.x, w.y, TUBE.marks[3], TUBE.marks[18])
        at[:, 3] += at[:, :3].sum(1)
        at[:, 13] += at[:, 14:].sum(1)
        for k in range(3, 14):
            w.put(f"lip{k}", at[:, k])
    elif part.name == "show_rope":
        ROPE.weigh(w)
    elif part.name == "head":
        fin = np.clip((w.x - 128) / 24, 0, 1) * np.clip((w.y - 60) / 12, 0, 1)
        w.put("head", 1 - fin).put("fin", fin)
    else:
        w.chain(part.bones, 4.0)


ROLES = {**rig_moves.ROLES}


def clips():
    import rig_serpent_spring
    return rig_serpent_spring.clips(TUBE, BONES, ROPE, SLIM)
