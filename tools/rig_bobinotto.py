"""Ricetta di Bobinotto (barracuda, stadio 1): il pesciolino tondo con l'anello di fulmine di traverso. Nuota nell'aria,
scodinzola, apre la bocca coi dentini; l'anello pulsa. Si sforna con python3 tools/rig_bake.py bobinotto."""

import numpy as np

import rig_barracuda_bobbin
import rig_moves
from rig_core import Part, ellipse, near_to, poly_mask, smooth_shape, spread, step, wipe
from rig_float import Float, off_ground

NAME = "barracuda_1"
PICTURE = "barracuda_1"
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
BLOCK = 2.0
INK = (0, 20, 32)
INK_MAX = 0.13
SPUR = 7.0
TIDY = True
FLOATS = True
SKY = (152, 178, 218)
THROAT = (0, 10, 18)
BLACK, GREY, WHITE, LILAC, BLUE, NAVY = (0, 0, 0), (142, 155, 178), (228, 231, 255), (130, 137, 164), (98, 124, 164), (44, 62, 94)
ROLES = rig_moves.ROLES
LEGS = []

BONES = [
    ("body", None, (110, 130), (110, 80)),
    ("jaw", "body", (98, 134), (30, 148)),
    ("lid", "body", (85, 88), (85, 126)),
    ("fin", "body", (138, 142), (178, 147)),
    ("back", "body", (190, 124), (220, 122)),
    ("tail1", "body", (184, 168), (200, 190)), ("tail2", "tail1", (200, 188), (222, 206)),
    ("ring", "body", (100, 126), (100, 60)),
]
LOOSE = [("fin", 0.3, 140.0, 9.0), ("back", 0.3, 160.0, 10.0), ("tail2", 0.3, 120.0, 9.0)]

RING = [(100, 63), (98, 47), (112, 45), (130, 33), (145, 28), (165, 29), (182, 42), (185, 52), (188, 47), (202, 47), (204, 72), (192, 82), (184, 82), (178, 92), (168, 120), (160, 132), (150, 150), (144, 157), (164, 160), (170, 182), (158, 182), (140, 177), (125, 186), (112, 190),
        (116, 200), (110, 208), (98, 205), (66, 208), (66, 226), (34, 226), (34, 208), (26, 199), (20, 184), (0, 184), (0, 166), (8, 157), (28, 156), (46, 160), (50, 186), (80, 178), (118, 157), (138, 136), (148, 118), (141, 112), (142, 106), (128, 109), (127, 94), (135, 88), (153, 91),
        (158, 62), (150, 52), (138, 53), (128, 58), (118, 63)]
# Il taglio segue i quadretti del disegno: i due dentini di sotto vanno con la mascella, quelli di sopra restano alla testa.
JAW = [(8, 138), (24, 138), (24, 132), (30, 132), (30, 138), (44, 138), (44, 132), (50, 132), (50, 138), (62, 138), (62, 140), (72, 140), (72, 136), (92, 136), (92, 130), (106, 128), (116, 134), (112, 148), (104, 157), (97, 163.5), (89, 167.5), (84, 168.5), (77, 170.4), (58, 170.4), (54, 167), (46, 166), (36, 163), (24, 160), (10, 157), (4, 146)]
FIN = [(133, 124.9), (145, 124.9), (146, 131), (132, 148), (128, 152.5), (124, 152.5), (124, 148.5), (129, 141)]
FIN_TIP = [(142, 160), (150, 146), (160, 131), (168, 131), (178, 141), (179, 151), (170, 157), (160, 160)]
BACK = [(190.5, 104), (200, 100), (216, 107), (232, 122), (230, 138), (214, 142), (203, 141), (198.5, 131), (194, 119)]
# La meta' dell'anello che passa dietro la testa: nel disegno non si vede, ma quando l'anello si allarga senza di lei resterebbe
# aperto. Sua e' anche la scintilla che spunta sopra la testa.
BEHIND = [(116, 55), (108, 59), (94, 65), (78, 75), (62, 89), (49, 107), (40, 126), (35, 144), (36, 160), (40, 170)]
SPARK = [(60, 44), (76, 44), (90, 53), (92.5, 54), (92.5, 61.5), (86, 62.5), (70, 62.5), (62, 63), (60, 55)]
TAIL = [(168, 206), (180, 200.5), (190, 202), (197, 200.5), (201.5, 196), (202, 180), (209, 169), (256, 164), (256, 256), (164, 256)]


def bolt(c):
    """Il fulmine e il suo contorno bruno, non il pesce che e' azzurro."""
    return ((c[..., 0] >= c[..., 2] - 0.004) & (c.max(-1) > 0.05)) | ((c.max(-1) < 0.2) & (c[..., 0] > 0.1))


def under_ring(body):
    """Il pesce dove l'anello, la mascella e la pinna lo coprono: coi suoi colori, a mano."""
    body.reach(outlined=False, grow=0.0, keeps=True)
    body.fill([(88, 56), (122, 57), (138, 54), (156, 49), (172, 43), (180, 47), (178, 62), (178, 78), (186, 92), (196, 104), (208, 130), (204, 200), (180, 202), (126, 190), (126, 206), (116, 214), (104, 210), (102, 192), (92, 189), (84, 190), (66, 195), (50, 192), (48, 172), (30, 156), (30, 140), (90, 130)], INK)
    body.fill([(127, 63.5), (140, 59), (158, 54), (173, 48.5), (174, 60), (173, 80), (174, 90), (160, 80), (146, 73)], BLUE)
    body.fill([(146, 70), (160, 66), (174, 60), (173, 80), (174, 90), (160, 80)], NAVY)
    body.fill([(100, 66), (124, 67), (142, 72.5), (160, 82), (176, 95), (188, 110), (198, 132), (198, 192), (190, 197), (130, 181), (124, 206), (114, 209), (107, 204), (107, 184), (92, 183), (84, 180), (78, 188), (58, 188), (57, 172), (60, 166), (44, 158), (90, 140)], LILAC)
    body.fill([(100, 66), (124, 67), (142, 72.5), (160, 82), (176, 95), (188, 110), (182, 120), (150, 118), (124, 100), (100, 92)], SKY)
    body.fill([(142, 76), (152, 79), (166, 88), (178, 99), (184, 108), (176, 116), (166, 100), (154, 92), (142, 90)], GREY)
    body.fill([(116, 92), (142, 92), (158, 100), (166, 118), (182, 138), (184, 144), (170, 140), (158, 131), (144, 140), (126, 146), (124, 120)], WHITE)
    body.fill([(108, 186), (120, 184), (121, 204), (112, 206), (108, 200)], WHITE)
    body.fill([(90, 126), (112, 124), (118, 134), (112, 148), (98, 152), (90, 140)], WHITE)
    body.fill([(18, 130), (74, 130), (76, 136), (96, 136), (104, 146), (92, 158), (70, 163), (54, 161), (18, 144)], THROAT)
    body.stroke([(108, 63), (122, 65), (132, 67.5), (142, 71.5), (152, 76), (160, 80.5), (168, 87), (176, 94), (184, 102), (192, 112)], 2.6, BLACK)
    return body


def build_parts(src):
    wipe(src, [(46, 168), (54, 168), (54, 180), (46, 180)], [(98, 199), (105.5, 199), (105.5, 212), (98, 212)])
    fish = lambda c: ~((c[..., 0] > c[..., 2] + 0.03) | (c.min(-1) > 0.97))
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    ring = new("ring", ["ring"]).reach(outlined=False, grow=0.0, keeps=True)
    ring.take_mask(src, near_to(poly_mask(RING) > 0.5, 4.0) & bolt(src[..., :3]))
    ring.take(src, [(118, 50), (160, 50), (160, 61), (138, 61), (134, 60.5), (126, 62.5), (118, 62.5)])
    # L'orlo sfumato che l'anello lascia sulla pelle prende il colore della pelle.
    near = near_to(ring.real[..., 3] > 0.5, 3.0) & ~(ring.real[..., 3] > 0.5)
    for spot, color, wrong in (([(96, 146), (170, 146), (170, 186), (96, 186)], LILAC, lambda c: np.abs(c - np.array(GREY) / 255.0).max(-1) < 0.09), (FIN, BLUE, lambda c: (c.max(-1) > 0.4) & (c[..., 2] - c[..., 0] < 0.2)),
                               ([(126, 98), (154, 98), (154, 124.6), (134, 124.6), (134, 126), (126, 126)], WHITE, lambda c: (c.max(-1) > 0.3) & (c.min(-1) < 0.86))):
        src[near & (poly_mask(spot) > 0.5) & wrong(src[..., :3]), :3] = np.array(color) / 255.0
    behind = new("behind", ["ring"]).reach(outlined=False, grow=0.0, keeps=True)
    behind.band(BEHIND, (21, (31, 30, 12)), (13.5, (159, 131, 13)), (10, (254, 248, 89)), (5, (255, 255, 255)))
    behind.take(src, SPARK)
    parts.append(behind)
    back = new("back", ["back"]).take(src, BACK)
    parts.append(back)
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(176, 184), (184, 170), (198, 168), (208, 180), (204, 200), (188, 206)]), like=fish)
    tail.take(src, TAIL)
    parts.append(tail)
    fin = new("fin", ["body", "fin"]).reach(outlined=False, grow=0.0, keeps=True, exact=True)
    fin.fill([(133, 126), (148, 128), (164, 135), (176, 145), (170, 152), (150, 157), (136, 154), (122, 150)], BLUE)
    fin.fill([(122, 148), (150, 149), (176, 147), (170, 152), (150, 157), (134, 154)], NAVY)
    fin.stroke([(133, 126.5), (147, 128), (162, 134), (176, 145)], 2.4, BLACK).stroke([(176, 147), (170, 152.5), (150, 157.5)], 2.4, BLACK)
    fin.take_mask(src, ((poly_mask(FIN) > 0.5) | (poly_mask(FIN_TIP) > 0.5)) & fish(src[..., :3]) & ~(ring.real[..., 3] > 0.5) & (src[..., :3].max(-1) < 0.67) & ((src[..., 2] - src[..., 0] > 0.17) | (src[..., :3].max(-1) < 0.3)))
    jaw = new("jaw", ["body", "jaw"]).reach(outlined=False, grow=0.0, keeps=True, exact=True)
    jaw.take_mask(src, (poly_mask(JAW) > 0.5) & ~(ring.real[..., 3] > 0.5))
    # La goccia di giallo che la scintilla lascia sul bordo della testa: senza, quando l'anello si muove resta li' un puntino.
    drop = (poly_mask([(70, 62.6), (86, 62.6), (86, 70), (70, 70)]) > 0.5) & bolt(src[..., :3]) & (src[..., :3].max(-1) > 0.2)
    src[drop, :3] = 0.0
    body = under_ring(new("body", ["body", "tail1"]))
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [back, tail, fin, jaw, ring, behind])
    parts.append(body)
    mouth = new("mouth", ["body", "jaw"])
    mouth.fill([(20, 134), (50, 139), (76, 137), (94, 129), (102, 132), (92, 150), (74, 160), (54, 160), (34, 152)], THROAT)
    parts.append(mouth)
    parts.append(jaw)
    parts.append(fin)
    lid = new("lid", ["lid"])
    # Copre anche il giro dell'occhio, e si chiude con una riga dritta (a U sembrava un sorriso).
    lid.fill(ellipse(85, 108, 21, 21.5), SKY)
    lid.stroke([(66, 116.6), (85, 117.4), (104, 116.4)], 3.0)
    parts.append(lid)
    parts.append(ring)
    return parts


def weigh(part, w):
    if part.name == "body":
        low = step(178, 200, w.x) * step(150, 190, w.y)
        w.put("tail1", low).put("body", 1 - low)
    elif part.name in ("jaw", "fin"):
        # Vicino al perno restano con la testa: la riga della guancia e la radice della pinna non si spezzano.
        free = step(112, 90, w.x) if part.name == "jaw" else step(126, 146, w.x)
        w.put(part.name, free).put("body", 1 - free)
    elif part.name == "mouth":
        low = step(140, 160, w.y)
        w.put("jaw", low).put("body", 1 - low)
    else:
        w.chain(part.bones, 8.0)


def clips():
    made = off_ground(rig_barracuda_bobbin.clips(Float(BONES, hip=(184, 168), shoulder=(60, 150), middle=(130, 140), whip=[0.45, 0.8], late=0.035)), BONES, PICTURE)
    # Quando l'occhio e' quasi chiuso si chiude del tutto: sotto la palpebra spuntava il fondo dell'occhio, tondo, e tornava il sorriso.
    for clip in made.values():
        lid = np.asarray(clip["tracks"]["lid.lungo"], float)
        clip["tracks"]["lid.lungo"] = np.where(lid > 0.36, 1.0, lid)
    return made
