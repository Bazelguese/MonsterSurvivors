"""Ricetta dell'istrice, stadio 1: un cucciolo seduto dentro una pelliccia bianca troppo grande, con un ciuffo che gli cade sugli
occhi. Ciuffo e mantello sono pezzi a parte, con un osso per ogni ciocca. Si sforna con python3 tools/rig_bake.py istrice_1."""

import numpy as np

import rig_cut
import rig_dots
import rig_moves
import rig_quill_pup
import rig_quills
from rig_core import Part, dust, ellipse, grid, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "istrice_1"
PICTURE = "istrice_1"
BLOCK = 1.0
INK = (24, 26, 27)
INK_MAX = 0.205
INK_REACH = 4.6
SPUR = 7.0
TIDY = True
CRUMBS = 14
ROLES = rig_moves.ROLES
PLUM, PLUM_DARK, PINK = (88, 55, 62), (70, 42, 49), (128, 98, 102)
FACE, BEIGE, WHITE, EYE = (179, 169, 167), (176, 166, 156), (231, 222, 220), (58, 22, 32)

BONES = [
    ("body", None, (138, 238), (138, 170)),
    ("fur", "body", (150, 196), (170, 130)),
    ("back1", "fur", (160, 124), (188, 97)), ("back2", "fur", (196, 136), (230, 138)), ("back3", "fur", (198, 160), (224, 178)),
    ("back4", "fur", (186, 184), (190, 214)), ("back5", "fur", (146, 146), (150, 184)), ("back6", "fur", (136, 130), (117, 154)),
    ("head", "body", (88, 172), (30, 166)),
    ("nose", "head", (36, 180), (14, 184)),
    ("tuft", "head", (82, 158), (108, 162)),
    ("crest", "head", (62, 134), (58, 96)),
    ("fringe", "crest", (48, 128), (48, 146)),
    ("lock1", "crest", (24, 124), (14, 82)), ("lock2", "crest", (44, 92), (72, 44)), ("lock3", "crest", (80, 80), (122, 55)),
    ("lock4", "crest", (98, 84), (152, 72)), ("lock5", "crest", (92, 108), (150, 107)), ("lock6", "crest", (84, 132), (127, 128)),
    ("lid_far", "head", (21, 157), (21, 172)), ("lid_near", "head", (57, 154.5), (57, 179)),
    ("tail1", "body", (184, 214), (212, 216)), ("tail2", "tail1", (212, 216), (248, 200)),
    ("fn1", "body", (103, 188), (105, 212)), ("fn2", "fn1", (105, 212), (103, 233)), ("fn3", "fn2", (103, 233), (90, 241)),
    ("ff1", "body", (80, 190), (80, 208)), ("ff2", "ff1", (80, 208), (76, 224)), ("ff3", "ff2", (76, 224), (60, 231)),
    ("hn1", "body", (152, 204), (149, 220)), ("hn2", "hn1", (149, 220), (156, 236)), ("hn3", "hn2", (156, 236), (128, 243)),
    ("hf1", "body", (148, 204), (143, 218)), ("hf2", "hf1", (143, 218), (150, 232)), ("hf3", "hf2", (150, 232), (126, 239)),
] + [(n, "body", (128, 126), (128, 108)) for n in ("lid_fluff1", "lid_fluff2", "lid_fluff3")]
# I ciuffi che perde: tre batuffoli, fatti di palle di pelo (centro, raggio) e di qualche punta.
FLUFFS = [("lid_fluff1", [(121, 131, 8.5), (128, 128, 8)], [[(112, 130), (111, 113), (124, 124)], [(116, 125), (125, 106), (131, 124)], [(123, 123), (141, 109), (134, 130)], [(126, 126), (149, 121), (128, 138)]]),
          ("lid_fluff2", [(133, 130, 8), (127, 128, 7.5)], [[(141, 130), (143, 114), (130, 124)], [(137, 124), (128, 107), (124, 124)], [(131, 122), (112, 112), (121, 130)], [(128, 126), (107, 125), (127, 137)]]),
          ("lid_fluff3", [(122, 131, 7.5), (128, 128, 7)], [[(114, 130), (116, 114), (126, 124)], [(118, 124), (131, 108), (132, 126)], [(124, 124), (146, 116), (129, 137)]])]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOCKS = ["lock1", "lock2", "lock3", "lock4", "lock5", "lock6"]
BACKS = ["back6", "back1", "back2", "back3", "back4", "back5"]
LOOSE = [(n, 0.3, 120.0, 8.0) for n in LOCKS] + [(n, 0.28, 110.0, 8.0) for n in BACKS] + [("crest", 0.12, 150.0, 10.0), ("tuft", 0.3, 130.0, 9.0), ("tail1", 0.2, 140.0, 10.0), ("tail2", 0.35, 110.0, 8.0)]

CREST = [(0, 60), (60, 30), (165, 40), (165, 82), (132, 84), (124, 93), (132, 95), (142, 99), (149, 100), (153, 104), (153, 109), (140, 112), (125, 116), (112, 120), (104, 122.6), (112, 124), (122, 124), (128, 127), (125, 131), (112, 134), (102, 138), (94, 142), (84, 143), (80, 144), (80, 150), (0, 150)]
HEAD = [(0, 132), (82, 132), (84, 142), (104, 142), (111, 150), (112, 155), (100, 157), (99, 160), (104, 168), (102, 174), (86, 176), (80, 181), (70, 188), (62, 194), (40, 198), (0, 198)]
COAT = [(150, 80), (196, 80), (245, 120), (245, 186), (222, 189), (210, 191), (208, 196), (204, 199), (201, 208), (197, 219), (191, 216), (188, 206), (180, 218), (175, 213), (171, 202), (168, 188), (160, 192), (155, 188), (150, 176), (142, 174), (130, 163), (121, 168), (112, 153), (111, 140), (116, 132), (128, 132), (133, 126), (123, 122), (122, 117), (138, 111.5), (152, 109), (153, 100)]
TAIL = [(176, 220), (183, 211), (189, 206), (193, 219), (197, 220), (202, 212), (203, 204), (206, 196), (222, 192), (236, 180), (256, 178), (256, 252), (172, 252)]
FRONT = [(78, 250), (78, 236), (84, 229), (90.5, 224), (91, 200), (91, 188), (95, 181), (103, 177), (112, 181), (117, 190), (120.5, 198), (120.5, 215), (118, 226), (115, 238), (112, 250)]
HIND = [(113, 256), (116, 238), (125, 231), (137, 230), (131, 226), (127, 218), (127, 206), (130, 199), (136, 194.5), (150, 193), (161, 197), (165, 206), (165, 218), (163, 226), (164, 231), (170, 238), (170, 256)]
FRONT_FAR = [(44, 242), (46, 222), (64, 214), (67, 186), (71, 190), (73.5, 203), (80, 212.5), (88, 217.5), (92, 222), (90, 227), (84, 231), (78, 242)]
BODY = [(66, 188), (72, 180), (96, 150), (106, 110), (124, 84), (134, 84), (134, 96), (150, 110), (160, 180), (180, 196), (178, 222), (170, 232), (60, 232)]
# La pelle che sta sotto a ciuffo e mantello: tinta unita.
SKIN = [[(98, 84), (150, 84), (150, 120), (140, 150), (134, 160), (112, 160), (100, 160), (96, 140)], [(122, 160), (140, 168), (152, 180), (166, 186), (178, 200), (178, 226), (167, 226), (163, 196), (150, 191), (140, 180)], [(70, 178), (100, 158), (106, 176), (92, 184), (76, 190)]]
EDGES = {}


def build_parts(src):
    dust(src, 12)
    # Un pixel di sfondo rimasto fra due ciocche, e una sfumatura di pelle dentro il contorno.
    rig_cut.repaint(src, [(69, 52), (75, 52), (75, 58), (69, 58)], INK, lambda c: c.max(-1) > 0.3)
    rig_cut.repaint(src, [(123, 80), (134, 80), (134, 99), (123, 99)], INK, lambda c: (c[..., 0] < 0.3) & (c[..., 0] > c[..., 1] * 1.4))
    rig_cut.repaint(src, [[(116, 112), (128, 112), (128, 122), (116, 122)], [(101, 132), (119, 132), (119, 144), (101, 144)]], PLUM, lambda c: (c[..., 0] > c[..., 1] * 1.12) & (c.max(-1) > 0.3) & (c.max(-1) < 0.6) & (c[..., 2] > c[..., 1] * 1.08))
    rgb = src[..., :3]
    x, y = grid()
    pale = (rgb.max(-1) > 0.22) & (rgb[..., 0] < rgb[..., 1] * 1.28)      # il pelo e le sue ombre, mai la pelle prugna
    inside = lambda points: poly_mask(points) > 0.5
    fringe = inside(CREST) & ((y < 133) | (rgb.min(-1) > 0.83) | (x > 82))
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=5.0)
    crest = new("crest", ["crest", "fringe"] + LOCKS)
    head = new("head", ["head", "nose", "tuft"]).fill(smooth_shape([(17, 156), (16, 134), (24, 116), (45, 106), (68, 108), (86, 122), (98, 140), (90, 152), (60, 156)]), FACE)
    coat = new("coat", ["fur"] + BACKS).fill(smooth_shape([(104, 114), (106, 104), (120, 98), (136, 96), (152, 97), (160, 112), (150, 134), (134, 136), (124, 124), (112, 119)]), BEIGE)
    tail = new("tail", ["tail1", "tail2"]).fill(smooth_shape([(176, 226), (174, 208), (184, 196), (198, 194), (210, 200), (208, 218), (196, 232)]), BEIGE)
    fn, hn = new("front_near", ["body", "fn1", "fn2", "fn3"]), new("hind_near", ["body", "hn1", "hn3"])
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(line=3.8).fill(smooth_shape([(68, 206), (68, 188), (76, 178), (88, 178), (96, 190), (96, 212), (90, 226), (76, 228)]), PLUM_DARK)
    body = new("body", ["body"]).fill(smooth_shape([(72, 208), (66, 190), (68, 168), (80, 146), (98, 126), (116, 112), (136, 106), (160, 110), (186, 124), (200, 148), (204, 176), (200, 204), (186, 222), (160, 230), (120, 230), (90, 222)]), PLUM)
    # La zampa dietro di la' nel disegno non si vede: sta tutta dietro a quella vicina.
    hf = new("hind_far", ["body", "hf1", "hf3"]).reach(line=3.8).fill(smooth_shape([(128, 208), (134, 196), (150, 194), (164, 202), (167, 218), (164, 232), (166, 241), (156, 247), (134, 249), (121, 249), (120, 241), (126, 234), (136, 230)]), PLUM_DARK)
    hf.fill(ellipse(130, 240.5, 5.5, 2.6), PINK)
    hf.take_mask(src, np.zeros(src.shape[:2], bool))
    # Il pelo della nuca, che si vede solo quando abbassa la testa, e la punta della ciocca davanti, solo quando la frangia si alza.
    none = np.zeros(src.shape[:2], bool)
    nape = new("nape", ["head", "fur"]).fill(smooth_shape([(62, 104), (78, 90), (104, 92), (124, 98), (142, 104), (156, 110), (160, 122), (150, 142), (130, 146), (104, 146), (84, 144), (66, 130)]), BEIGE)
    nape.take_mask(src, none)
    neck = Part("neck", ["head", "fur"], BLOCK, INK).fill([(60, 122), (70, 112), (78, 120), (85, 110), (92, 119), (99, 109), (106, 118), (113, 109), (121, 118), (128, 110), (136, 119), (144, 112), (152, 122), (158, 118), (158, 148), (140, 156), (98, 158), (70, 160)], PLUM)
    tip = Part("crest_tip", ["crest", "fringe"], BLOCK, INK).reach(outlined=True, line=4.0).fill([(17, 128), (40, 128), (40, 136), (30, 145), (21, 161), (19.5, 146)], WHITE)
    tip.take_mask(src, none)
    cuts = [(crest, fringe), (head, HEAD), (coat, inside(COAT) & pale), (fn, FRONT), (hn, HIND), (tail, inside(TAIL) & pale), (ff, FRONT_FAR), (neck, [(96, 108), (134, 108), (134, 156), (98, 158)]), (body, BODY)]
    rig_cut.share(src, cuts, INK_MAX, 4.6, even=0.9)
    neck.outlined = False
    # Le tracce chiare della frangia sulla fronte, e le briciole di riga e di pelo rimaste sulla pelle: si vedrebbero appena il pelo si alza.
    rig_cut.touch_up(src, head, [(19.6, 130), (81, 130), (81, 149.5), (19.6, 149.5)], FACE, lambda c: c.min(-1) > 0.68)
    rig_cut.touch_up(src, body, SKIN, PLUM, lambda c: (c.max(-1) < 0.3) | (c[..., 0] < c[..., 1] * 1.28) | (c.max(-1) > 0.42))
    rig_cut.touch_up(src, neck, [(60, 100), (160, 100), (160, 160), (60, 160)], PLUM, lambda c: np.abs(c - np.array(PLUM) / 255.0).max(-1) > 0.02)
    rig_cut.touch_up(src, coat, [(110, 100), (152, 100), (152, 131), (110, 131)], BEIGE, lambda c: c.max(-1) < 0.5)
    rig_cut.touch_up(src, tail, [(178, 205), (200, 198), (204, 222), (186, 228)], BEIGE, lambda c: c.max(-1) < 0.5)
    head.outlined = True
    lids = []
    for name, cx, cy, rx, ry, thick in (("lid_near", 57, 167, 10.8, 12.4, 3.0), ("lid_far", 21.2, 164.5, 1.9, 7.4, 2.4)):
        lid = Part(name, [name], BLOCK, INK).fill(ellipse(cx, cy, rx, ry), FACE)
        lid.stroke([(cx + rx * 0.86 * a, cy + ry * 0.42 + 0.2 * a * a) for a in (-1, -0.5, 0, 0.5, 1)] if rx > 4 else [(cx - 0.6, cy + ry * 0.42), (cx + 0.8, cy + ry * 0.42)], thick, EYE)
        lids.append(lid)
    fluffs = []
    for name, balls, tips in FLUFFS:
        fluff = Part(name, [name], BLOCK, INK)
        for more, dy, color in ((2.4, 0.0, INK), (0.0, 0.0, BEIGE), (-2.0, -2.0, WHITE)):
            for lock in tips:
                cx, cy = np.mean(lock, 0)
                fluff.fill([(cx + (x - cx) * (1 + more * 0.11), cy + dy + (y - cy) * (1 + more * 0.11)) for x, y in lock], color)
            for x, y, radius in balls:
                fluff.fill(ellipse(x, y + dy, radius + more, radius + more), color)
        fluffs.append(fluff)
    parts = [hf, ff, tail, body, hn, nape, neck, fn, coat, tip, head] + lids[1:] + lids[:1] + [crest] + fluffs
    rig_dots.sweep(src, parts)
    EDGES.update(rig_quills.rim(parts, skip=("front_near", "front_far", "hind_near", "hind_far")))
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name in ("nape", "neck"):
        back = step(84, 146, x)
        w.put("fur", back).put("head", 1 - back)
    elif part.name in ("crest", "crest_tip"):
        low = step(122, 140, y) * step(88, 74, x)
        w.chain(["crest"] + LOCKS, 3.2, 1.0 - low) if part.name == "crest" else w.put("crest", 1.0 - low)
        w.add("fringe", low)
    elif part.name == "coat":
        w.chain(["fur"] + BACKS, 3.2)
    elif part.name == "head":
        nose = step(40, 26, x) * step(168, 180, y)
        tuft = step(82, 100, x)
        w.put("nose", nose).put("tuft", tuft).put("head", 1 - nose - tuft)
    elif part.name == "front_near":
        w.leg(part.bones[1:], -8.0, 2.0)
        top = step(204, 186, y)
        w.w *= (1 - top)[:, None]
        w.put("body", top)
    elif part.name in ("hind_near", "hind_far"):
        # La coscia e' una palla attaccata al fianco: si muove davvero solo il piede.
        foot = step(222, 236, y)
        w.put(part.bones[2], foot).put(part.bones[1], 0.3 * (1 - foot)).put("body", 0.7 * (1 - foot))
    elif part.name == "front_far":
        w.leg(part.bones, -8.0, 2.0)
    else:
        w.chain(part.bones, 4.0)


def clips():
    import sys
    return rig_quill_pup.clips(Four(BONES, middle=(140, 170), shoulder=(96, 190), hip=(152, 206)), sys.modules[__name__])
