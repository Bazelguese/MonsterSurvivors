"""Ricetta del cuculo, stadio 3: il predatore in volo, ali e cresta azzurro ghiaccio, coda lunga a barre. Ogni penna grande ha il suo osso,
la coda si apre a ventaglio in tre punte, gli artigli pendono. Si sforna con python3 tools/rig_bake.py cuculo_3."""

import numpy as np

import rig_cuckoo_hawk
import rig_dots
import rig_moves
from rig_core import RES, Part, dust, ellipse, near_to, smooth_shape, step, wipe
from rig_float import Float

NAME = "cuculo_3"
PICTURE = "cuculo_3"
BLOCK = 1.0
INK = (2, 4, 3)
INK_MAX = 0.1
PINK = (209, 153, 178)
DUSK = (151, 82, 103)
ICE = (163, 209, 253)
CLAW = (56, 38, 50)
ROLES = rig_moves.ROLES
FLOATS = True
LEGS = []

# Le penne dell'ala vicina: attacco, punta, chi le porta. I nomi in w non contano per il terreno.
NEAR = {
    "w1": ((172, 84), (214, 54), "wb"), "w2": ((188, 84), (253, 44), "wb"), "w3": ((198, 90), (252, 72), "wb"), "w4": ((196, 104), (248, 93), "wb"), "w5": ((186, 118), (223, 113), "wb"),
    "w6": ((174, 130), (217, 132), "wb"), "w7": ((164, 142), (198, 140), "wb"), "w8": ((156, 152), (191, 157), "wb"),
    "w9": ((146, 162), (170, 168), "wa"), "w10": ((134, 168), (150, 184), "wa"), "w11": ((120, 168), (140, 189), "wa"), "w12": ((108, 168), (121, 186), "wa"),
}
FAR = {"wf1": ((40, 104), (40, 74)), "wf2": ((52, 98), (77, 48)), "wf3": ((66, 104), (110, 67)), "wf4": ((76, 112), (116, 95))}
BONES = [
    ("body", None, (112, 198), (142, 206)),
    ("chest", "body", (104, 194), (74, 188)),
    ("neck", "chest", (82, 172), (64, 156)),
    ("head", "neck", (62, 152), (34, 140)),
    ("jaw", "head", (44, 156), (34, 168)),
    ("crest", "head", (60, 123), (90, 115)),
    ("lid_near", "head", (43, 128), (43, 155)),
    ("ruff", "neck", (72, 150), (100, 138)),
    ("wa", "chest", (95, 168), (134, 143)), ("wb", "wa", (134, 143), (162, 82)),
] + [(n, up, a, b) for n, (a, b, up) in NEAR.items()] + [("wfa", "chest", (66, 128), (50, 104))] + [(n, "wfa", a, b) for n, (a, b) in FAR.items()] + [
    ("tail1", "body", (142, 205), (176, 218)), ("tail2", "tail1", (176, 218), (206, 230)),
    ("tu", "tail2", (202, 218), (230, 228)), ("tm", "tail2", (206, 233), (243, 244)), ("tl", "tail2", (202, 242), (228, 252)),
    ("near1", "body", (120, 206), (132, 222)), ("near2", "near1", (132, 222), (146, 240)),
    ("far1", "body", (102, 210), (107, 226)), ("far2", "far1", (107, 226), (120, 238)),
]
# Il rovescio dell'ala vicina: le stesse ossa un'altra volta. Se ne vede una sola.
BONES += [(rig_cuckoo_hawk.UNDER + b[0], b[1] if b[1] == "chest" else rig_cuckoo_hawk.UNDER + b[1], *b[2:]) for b in BONES if b[0] in ("wa", "wb", *NEAR)]
LOOSE = [("crest", 0.3, 150.0, 9.0), ("tail2", 0.15, 120.0, 10.0), ("tu", 0.2, 130.0, 9.0), ("tm", 0.2, 120.0, 9.0), ("tl", 0.2, 110.0, 9.0), ("near2", 0.2, 140.0, 10.0), ("far2", 0.2, 130.0, 10.0)]

FAR_WING = [(33, 70), (43, 70), (45.5, 78), (48, 68), (56, 56), (72, 44), (81, 44), (80, 54), (67, 70), (63, 80), (69, 81), (75, 81), (75, 87), (90, 68), (100, 63), (113, 63), (112, 72), (99, 82), (89, 94), (95, 95), (95, 100), (104, 93), (119, 91), (118, 100), (105, 111), (93, 116), (92, 113.4), (84, 113.6), (74, 115), (64, 117), (58, 119), (53, 121.4), (51, 123.4), (42, 124), (39, 118), (33, 110)]
RUFF = [(69, 121.6), (78, 119.6), (90, 119), (102, 119), (102, 152), (93, 152.4), (91, 156), (88, 161), (78, 160.4), (70, 157), (64, 150), (61.6, 141), (62, 137.4), (68, 138), (78, 135), (81, 131.6), (76, 129), (69, 127)]
WING = [(90, 154), (100, 147), (110, 142.6), (124, 137), (131, 131), (135, 122), (143, 108), (147.6, 98), (147.6, 84), (152, 75), (160, 73), (168, 69), (173, 69), (172, 78), (180, 64), (192, 56), (206, 50), (219, 50), (219, 57), (210, 62), (222, 60), (227, 57), (228, 52), (246, 42), (256, 41), (251, 54), (236, 66), (226, 76), (240, 71), (250, 68), (255, 69), (255, 76), (244, 84), (228, 94), (240, 91), (250, 90), (251, 98), (236, 106), (226, 110.6), (226, 116), (214, 122), (204, 127), (214, 128.4), (219, 134), (212, 138), (201, 140.6), (196, 146), (186, 150), (193, 156), (193, 162), (176, 164.4), (172, 168), (171, 173), (152, 174.6), (149, 175), (152, 187), (139, 182), (143, 191), (134, 191), (126, 190.4), (123, 191.4), (116, 187), (108, 181), (102, 175), (100, 171.6), (96, 175), (94, 170), (89, 172), (92, 166), (86, 163), (91, 159)]
JAW = [(31.6, 158.6), (35, 156.8), (39, 156.6), (43.4, 158), (43.4, 161.6), (40, 164.4), (36, 168.4), (32, 169)]
TAIL = [(147, 198.6), (156, 199.6), (175, 202.6), (190, 206), (206, 209), (222, 219), (232, 225), (232, 232), (231, 235), (241, 236), (246, 246), (244, 250.4), (230, 250.6), (229, 254), (212, 255), (192, 251), (178, 243), (166, 231), (154, 222), (147, 214)]
LEG = [(110.6, 207), (116, 204.6), (122, 204.6), (127, 203), (130, 208), (131.6, 212.6), (133, 214.8), (141, 213.6), (147, 217), (146, 221), (140, 226), (142, 230), (150, 230), (152, 236), (149, 243), (142, 248), (134, 247.6), (127, 238), (126, 224), (120, 224), (112, 218), (110, 211)]
LEG_FAR = [(94, 214.8), (112, 215), (117, 217.4), (112.6, 222), (114.6, 226.6), (119, 224.6), (125, 224.6), (125, 236), (122, 244), (110, 245), (103, 238), (99, 226), (96, 219)]


def build_parts(src):
    dust(src)
    wipe(src, [(84, 116.8), (90, 116.8), (90, 119.4), (84, 119.4)], [(88, 150.6), (96, 150.6), (96, 153), (88, 153)], [(192, 138.4), (202, 138.4), (202, 141), (192, 141)], [(182, 149.8), (188, 149.8), (188, 153), (182, 153)])
    whole = src[..., 3] > 0.05
    rgb = src[..., :3]
    pale = whole & near_to(~whole, 1.7) & (rgb.min(-1) > 0.32)
    src[pale, :3] = np.array(INK) / 255.0
    own = {"keeps": True, "grow": 3.0, "line": 3.4}
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    far = new("wing_far", ["wfa", *FAR]).reach(**own).take(src, FAR_WING)
    far.fill(smooth_shape([(42, 112), (60, 108), (86, 108), (88, 126), (78, 146), (60, 144), (46, 128)]), ICE)
    far.fill(smooth_shape([(40, 112), (48, 112), (60, 128), (72, 144), (62, 146), (48, 130)]), PINK)
    leg_far = new("leg_far", ["far1", "far2"]).reach(**own).take(src, LEG_FAR).fill(ellipse(103, 209, 8, 9), CLAW)
    tail = new("tail", ["tail1", "tail2", "tu", "tm", "tl"]).reach(outlined=False, **own).take(src, TAIL).fill(smooth_shape([(150, 201), (140, 194), (126, 198), (128, 210), (142, 214), (150, 214)]), DUSK)
    jaw = new("jaw", ["jaw"]).reach(outlined=False, keeps=True, grow=1.5).take(src, JAW).fill(ellipse(42, 157, 4, 3.4), CLAW)
    leg = new("leg", ["near1", "near2"]).reach(outlined=False, **own).take(src, LEG).fill(ellipse(119, 203, 9, 9), PINK)
    ruff = new("ruff", ["ruff"]).reach(keeps=True, grow=2.0).take(src, RUFF)
    wing = new("wing", ["wa", "wb", *NEAR]).reach(keeps=True, grow=2.0).take(src, WING)
    under = new("show_wing", [rig_cuckoo_hawk.UNDER + b for b in wing.bones])
    body = new("body", ["body", "chest", "neck", "head", "crest"]).reach(**own)
    body.fill(smooth_shape([(60, 124), (72, 126), (84, 142), (96, 154), (110, 166), (126, 184), (122, 196), (100, 190), (84, 176), (68, 158)]), PINK)
    # Sotto l'ala il dorso ha le sue piume.
    for x, y, long, c in ((98, 164, 22, (180, 116, 142)), (104, 176, 20, (180, 116, 142)), (90, 158, 18, (180, 116, 142)), (108, 186, 16, DUSK)):
        body.fill([(x - 4, y - 3), (x + 3, y - 4), (x + 0.6 * long, y + 2), (x + long, y + 10), (x + 0.4 * long, y + 8), (x - 1, y + 4)], c)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [far, leg_far, tail, jaw, leg, ruff, wing])
    lid = new("lid", ["lid_near"])
    lid.fill([(28.4, 146), (29, 137), (33, 131), (40, 127.6), (50, 126.6), (57.6, 127), (57.8, 141), (54, 148), (51.6, 154), (40, 155.6), (36, 151.6), (30.6, 150)], PINK)
    lid.fill([(30, 146), (57, 143), (53, 151), (51.6, 154), (40, 155.6), (36, 151.6), (30.6, 150)], (190, 130, 156))
    lid.stroke([(32.6, 147), (39, 149.4), (47, 149.6), (54.6, 146.6)], 3.0)
    parts = [far, leg_far, tail, jaw, body, leg, ruff, lid, wing]
    rig_dots.sweep(src, parts)
    under.under = wing.real.copy()
    return parts + [under]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        s = (x - 42) * 0.8 + (y - 142) * 0.6
        tuft = step(60, 76, x) * step(127, 124, y)
        head = np.maximum(step(31, 17, s), step(132, 126, y))
        front = np.maximum(step(64, 40, s), head)
        rear = step(-6, 26, (x - 92) * 0.9 + (y - 190) * 0.4) * (1 - front)
        w.put("crest", tuft).put("head", head * (1 - tuft)).put("neck", front - head).put("body", rear).put("chest", 1 - front - rear)
    elif part.name in ("wing", "show_wing", "wing_far"):
        w.chain(part.bones, 5.0)
    elif part.name in ("tail", "leg", "leg_far"):
        w.chain(part.bones, 3.0)


def clips():
    return rig_cuckoo_hawk.clips(Float(BONES, hip=(136, 206), shoulder=(88, 178), middle=(112, 186)), BONES, PICTURE)
