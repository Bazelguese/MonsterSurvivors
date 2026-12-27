"""Ricetta di Bobinotto (barracuda, stadio 1): il pesciolino tondo con l'anello di fulmine di traverso. Nuota nell'aria,
scodinzola, apre la bocca coi dentini; l'anello pulsa. Si sforna con python3 tools/rig_bake.py bobinotto."""

import numpy as np

import rig_barracuda_bobbin
import rig_moves
from rig_core import Part, ellipse, poly_mask, smooth_shape, spread, step, wipe
from rig_float import Float, off_ground

NAME = "barracuda_1"
PICTURE = "barracuda_1"
BLOCK = 2.0
INK = (0, 20, 32)
INK_MAX = 0.13
SPUR = 7.0
TIDY = True
FLOATS = True
SKY, SKY_DARK = (152, 178, 220), (112, 130, 172)
THROAT = (0, 10, 18)
ROLES = rig_moves.ROLES
LEGS = []

BONES = [
    ("body", None, (110, 130), (110, 80)),
    ("jaw", "body", (98, 134), (30, 148)),
    ("lid", "body", (85, 88), (85, 126)),
    ("fin", "body", (152, 144), (178, 146)),
    ("back", "body", (190, 124), (220, 122)),
    ("tail1", "body", (184, 168), (200, 190)), ("tail2", "tail1", (200, 188), (222, 206)),
    ("ring", "body", (100, 126), (100, 60)),
]
LOOSE = [("fin", 0.3, 140.0, 9.0), ("back", 0.3, 160.0, 10.0), ("tail2", 0.3, 120.0, 9.0)]

RING = [(100, 63), (98, 47), (112, 45), (130, 33), (145, 28), (165, 29), (182, 42), (185, 52), (188, 47), (202, 47), (204, 72), (192, 82), (184, 82), (178, 92), (168, 120), (160, 132), (150, 150), (144, 157), (164, 160), (170, 182), (158, 182), (140, 177), (125, 186), (112, 190),
        (116, 200), (110, 208), (98, 205), (66, 208), (66, 226), (34, 226), (34, 208), (26, 199), (20, 184), (0, 184), (0, 166), (8, 157), (28, 156), (46, 160), (50, 186), (80, 178), (118, 157), (138, 136), (148, 118), (141, 112), (142, 106), (128, 109), (127, 94), (135, 88), (153, 91),
        (158, 62), (150, 52), (138, 53), (128, 58), (118, 63)]
JAW = [(13, 139), (24, 141.5), (50, 143.5), (74, 142.5), (86, 137), (96, 131), (106, 128), (113, 134), (108, 148), (98, 158), (78, 167), (58, 167), (38, 159), (24, 152), (15, 146)]
FIN = [(142, 159), (150, 146), (160, 133), (168, 134), (178, 145), (179, 152), (166, 160), (150, 161)]
BACK = [(190, 107), (204, 108), (216, 120), (224, 124), (218, 135), (204, 140), (197, 133), (192, 120)]
# La meta' dell'anello che passa dietro la testa: nel disegno non si vede, ma quando l'anello si allarga senza di lei resterebbe
# aperto. Sua e' anche la scintilla che spunta sopra la testa.
BEHIND = [(116, 55), (108, 59), (94, 65), (78, 75), (62, 89), (49, 107), (40, 126), (35, 144), (36, 160), (40, 170)]
SPARK = [(61, 44), (76, 44), (90, 54), (91, 60), (80, 62.5), (70, 61), (63, 55)]
TAIL = [(182, 198), (196, 200), (201, 180), (208, 171), (240, 170), (256, 180), (256, 190), (230, 204), (214, 222), (208, 240), (192, 256), (176, 254), (180, 226)]


def bolt(c):
    """Il fulmine e il suo contorno bruno, non il pesce che e' azzurro."""
    return ((c[..., 0] >= c[..., 2] - 0.004) & (c.max(-1) > 0.05)) | ((c.max(-1) < 0.2) & (c[..., 0] > 0.1))


def build_parts(src):
    wipe(src, [(46, 162), (54, 162), (54, 180), (46, 180)])
    fish = lambda c: ~((c[..., 0] > c[..., 2] + 0.03) | (c.min(-1) > 0.97))
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    ring = new("ring", ["ring"]).reach(outlined=False, grow=0.0, keeps=True)
    ring.take_mask(src, spread(poly_mask(RING) > 0.5, 6) & bolt(src[..., :3]))
    behind = new("behind", ["ring"]).reach(outlined=False, grow=0.0, keeps=True)
    behind.band(BEHIND, (21, (31, 30, 12)), (13.5, (159, 131, 13)), (10, (254, 248, 89)), (5, (255, 255, 255)))
    behind.take(src, SPARK)
    parts.append(behind)
    back = new("back", ["back"]).take(src, BACK)
    parts.append(back)
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(176, 184), (184, 170), (198, 168), (208, 180), (204, 200), (188, 206)]), like=fish)
    tail.take(src, TAIL)
    parts.append(tail)
    fin = new("fin", ["fin"]).reach(smooth_shape([(142, 150), (146, 136), (158, 130), (166, 140), (160, 154), (148, 160)]), like=fish)
    fin.take_like(src, FIN, fish)
    jaw = new("jaw", ["jaw"])
    jaw.take(src, JAW)
    body = new("body", ["body", "tail1"])
    body.reach(smooth_shape([(26, 104), (54, 78), (92, 64), (134, 66), (172, 86), (194, 120), (200, 160), (196, 192), (180, 194), (140, 184), (124, 204), (112, 204), (106, 186), (60, 182), (58, 172), (28, 150), (20, 126)]), like=fish)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [back, tail, fin, jaw, ring, behind])
    parts.append(body)
    mouth = new("mouth", ["body", "jaw"])
    mouth.fill([(20, 134), (50, 139), (76, 137), (94, 129), (102, 132), (92, 150), (74, 160), (54, 160), (34, 152)], THROAT)
    parts.append(mouth)
    parts.append(jaw)
    parts.append(fin)
    lid = new("lid", ["lid"])
    lid.fill(ellipse(85, 107, 19.5, 19), SKY_DARK)
    lid.fill(ellipse(85, 105, 19, 17), SKY)
    lid.stroke(ellipse(85, 107, 19.5, 19, 20, 0.1 * np.pi, 0.9 * np.pi), 2.6)
    parts.append(lid)
    parts.append(ring)
    return parts


def weigh(part, w):
    if part.name == "body":
        low = step(178, 200, w.x) * step(150, 190, w.y)
        w.put("tail1", low).put("body", 1 - low)
    elif part.name == "mouth":
        low = step(140, 160, w.y)
        w.put("jaw", low).put("body", 1 - low)
    else:
        w.chain(part.bones, 8.0)


def clips():
    return off_ground(rig_barracuda_bobbin.clips(Float(BONES, hip=(184, 168), shoulder=(60, 150), middle=(130, 140), whip=[0.45, 0.8], late=0.035)), BONES, PICTURE)
