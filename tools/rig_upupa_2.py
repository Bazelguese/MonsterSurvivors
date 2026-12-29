"""Ricetta dell'upupa, stadio 2: alta sulle zampe, con un fuoco vero in testa. Testa e fuoco sono un pezzo solo, cosi' non c'e'
nessun taglio: ogni lingua ha il suo osso, e le tre faville staccate salgono e si spengono per conto loro.
Si sforna con python3 tools/rig_bake.py upupa_2."""

import numpy as np

import rig_dots
import rig_hoopoe_dancer
import rig_moves
from rig_core import Part, cut, ellipse, poly_mask, smooth_shape, step, wipe
from rig_four import Four

NAME = "upupa_2"
PICTURE = "upupa_2"
BLOCK = 2.0
INK = (1, 1, 1)
INK_MAX = 0.06
INK_REACH = 6.0
SPUR = 8.0
TIDY = True
CRUMBS = 6
SKIN, SKIN_MID, SKIN_DARK, CLAW, BEAK_DARK = (228, 136, 60), (206, 98, 40), (176, 65, 30), (60, 36, 26), (40, 24, 18)
ROLES = rig_moves.ROLES

# Le lingue di fuoco: osso, da dove parte, radice, punta.
TONGUES = [
    ("flick1", "flame1", (88, 98), (63, 88)), ("flick2", "flame1", (90, 78), (54, 58)), ("flick3", "flame2", (84, 58), (53, 25)),
    ("flick4", "flame2", (100, 48), (90, 5)), ("flick5", "flame2", (124, 50), (127, 13)), ("flick6", "flame2", (140, 60), (157, 31)),
    ("flick7", "flame2", (148, 72), (171, 51)), ("flick8", "flame1", (142, 92), (167, 84)), ("flick9", "flame1", (136, 107), (171, 104))]
BONES = [
    ("body", None, (144, 204), (134, 178)),
    ("chest", "body", (136, 184), (120, 160)),
    ("neck", "chest", (124, 162), (120, 142)),
    ("head", "neck", (121, 140), (112, 112)),
    ("beak", "head", (106, 135), (52, 160)),
    ("jaw", "head", (106, 137), (54, 161)),
    ("lid", "head", (116.5, 112), (116.5, 131)),
    ("flame1", "head", (113, 108), (113, 74)), ("flame2", "flame1", (113, 74), (113, 48)),
    *TONGUES,
    ("spark1", "flame2", (145, 20), (145, 12)), ("spark2", "flame1", (177, 75), (177, 67)), ("spark3", "flame1", (173.5, 92), (173.5, 84)),
    ("wing1", "chest", (137, 166), (165, 188)), ("wing2", "wing1", (165, 188), (193, 205)),
    ("wingf", "chest", (130, 166), (186, 205)),
    ("tail1", "body", (172, 206), (207, 221)),
    ("hn1", "body", (141, 196), (154, 221)), ("hn2", "hn1", (154, 221), (150, 241)), ("hn3", "hn2", (150, 241), (122, 250)),
    ("hf1", "body", (124, 194), (128, 214)), ("hf2", "hf1", (128, 214), (122, 233)), ("hf3", "hf2", (122, 233), (96, 240)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [(name, 0.14, 130.0, 9.0) for name, *_ in TONGUES] + [("tail1", 0.25, 160.0, 11.0)]

SPARKS = {"spark1": [(138, 13), (149.6, 13), (149.6, 26), (138, 26)], "spark2": [(171, 68), (185, 68), (185, 83.5), (171, 83.5)], "spark3": [(168.6, 86.5), (180, 86.5), (180, 99), (168.6, 99)]}
SPLIT = [(109, 134.5), (103, 134.5), (96, 134.6), (90, 135.6), (84, 137.6), (78, 140.6), (72, 143.6), (66, 147.4), (60, 152.4), (54, 158), (49, 161)]
BEAK = [(109, 134.5), (108, 130.4), (101, 129.4), (96, 128.4), (84, 129), (70, 138), (48, 154), (48, 161)] + SPLIT[::-1]
JAW = SPLIT + [(49, 167), (58, 166), (70, 156), (90, 146.4), (101, 145.4), (105, 143.4), (103, 139.4), (109, 137.6)]
HEAD = [(40, 0), (190, 0), (190, 116), (146, 116), (144, 131), (141, 139), (139, 145), (133, 143.6), (126, 145.4), (118, 143.8), (110, 145.6), (106, 145), (104, 140), (109, 137.6), (109, 131), (101, 129.4), (96, 128.4), (84, 131), (80, 116), (40, 116)]
WING = [(131, 164), (131, 158.6), (134.5, 156.6), (140, 157), (147, 154.4), (153, 154), (164, 159), (173, 166), (181, 174), (189, 186), (196, 196), (196, 206), (180, 206), (160, 206.2), (150, 206), (140, 202.6), (133, 197), (126.6, 189), (124.2, 180), (124.2, 171), (127.6, 167)]
TAIL = [(166, 206), (196, 206), (202, 207), (210, 215), (210, 227), (181, 227), (175, 217)]
THIGH = [(130.6, 206), (133, 202.6), (140, 202.6), (150, 206), (160.4, 206.2), (160.4, 214), (164, 218), (164, 223), (158, 227), (152, 227.4), (146, 226), (140, 220), (133.4, 213)]
FOOT = [(143, 222), (152, 227.4), (159, 224), (157, 232), (155, 239), (163, 240), (163, 250), (148, 250), (138, 254), (126, 254), (117, 250), (117, 240), (126, 238.2), (140, 238.2), (142, 232)]
THIGH_FAR = [(108, 203), (112, 200), (118, 202), (124, 203), (130.6, 206), (133.4, 213), (134.6, 220), (130, 221), (120, 219), (108, 214)]
FOOT_FAR = [(118, 218), (130, 220), (131, 226), (129, 234), (136, 236), (140, 238.2), (126, 239.6), (117, 241), (112, 246), (102, 246), (90, 242), (90, 234), (100, 228), (113, 228), (118, 224)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=4.4)
    wipe(src, [(78, 0), (90, 0), (90, 6), (78, 6)], [(136, 24), (152, 24), (152, 36), (136, 36)], [(170, 80), (184, 80), (184, 89), (170, 89)])
    # Lontano dal corpo restano anche filini azzurri dello sfondo.
    pale = (src[..., 2] > src[..., 0] + 0.12) & (src[..., :3].max(-1) > 0.4)
    src[..., 3] *= ~pale
    # Il becco si apre lungo la sua riga di mezzo, che qui e' appena piu' scura.
    beak = new("beak", ["beak"]).reach(keeps=True, grow=0.0)
    beak.fill([(x, y + 1.6) for x, y in SPLIT] + [(x, y - 1.5) for x, y in SPLIT[::-1]], BEAK_DARK).take(src, BEAK)
    jaw = new("jaw", ["jaw"]).reach(keeps=True, grow=0.0)
    jaw.fill([(x, y - 1.8) for x, y in SPLIT] + [(x, y + 2.0) for x, y in SPLIT[::-1]], BEAK_DARK)
    jaw.fill(smooth_shape([(112, 139), (113, 131), (102, 131), (88, 135), (76, 141), (66, 147), (76, 147), (92, 141)]), (120, 30, 24))
    jaw.take(src, JAW)
    wing = new("wing_near", ["wing1", "wing2"]).reach(keeps=True, grow=0.0).take(src, WING)
    far_wing = new("show_wing", ["wingf"])
    far_wing.under = cut(src, WING)
    far_wing.under[..., :3] *= 0.7
    sparks = [new(name, [name]).reach(keeps=True, grow=0.0).take(src, shape) for name, shape in SPARKS.items()]
    head = new("head", ["head", "flame1", "flame2"] + [t[0] for t in TONGUES]).reach(grow=0.0)
    head.fill(smooth_shape([(86, 124), (92, 120), (108, 124), (114, 134), (112, 144), (104, 144), (98, 136)]), SKIN_DARK)
    head.take(src, HEAD, minus=(BEAK, JAW, *SPARKS.values()))
    thigh = new("thigh_near", ["body", "hn1"]).reach(smooth_shape([(130, 211), (128.6, 200), (136, 188), (150, 186), (161, 194), (162, 208), (150, 216)]), grow=0.0, like=lambda c: c[..., 0] > 0.6)
    thigh.take(src, THIGH)
    foot = new("foot_near", ["hn2", "hn3"]).reach(grow=0.0, keeps=True)
    foot.fill(smooth_shape([(144, 238), (145, 226), (148, 214), (156, 212), (160, 220), (157, 232), (155, 240), (150, 246)]), CLAW, 4.0)
    foot.take(src, FOOT)
    thigh_far = new("thigh_far", ["body", "hf1"]).fill(smooth_shape([(110, 208), (110, 194), (122, 186), (136, 190), (138, 206), (132, 218), (120, 216)]), (140, 50, 26)).take(src, THIGH_FAR)
    foot_far = new("foot_far", ["hf2", "hf3"]).reach(grow=0.0, keeps=True)
    foot_far.fill(smooth_shape([(117, 230), (120, 220), (121, 208), (130, 206), (133, 214), (130, 226), (127, 236), (120, 238)]), CLAW, 4.0)
    foot_far.take(src, FOOT_FAR)
    tail = new("tail", ["tail1"]).reach(keeps=True, grow=0.0).fill(smooth_shape([(176, 216), (160, 208), (156, 196), (172, 194), (192, 202), (200, 210)]), (24, 22, 16), 3.4).take(src, TAIL)
    body = new("body", ["body", "chest", "neck"]).reach(grow=0.0)
    body.fill(smooth_shape([(107, 156), (105, 138), (108, 122), (122, 114), (136, 120), (142, 136), (146, 152), (126, 160)]), SKIN_DARK)
    body.fill(smooth_shape([(126, 164), (134, 150), (148, 152), (162, 162), (172, 176), (176, 192), (170, 204), (156, 210), (142, 210), (126, 204)]), SKIN_DARK)
    body.fill(smooth_shape([(124, 168), (136, 160), (150, 168), (158, 184), (154, 200), (138, 204), (126, 196)]), SKIN_MID)
    body.take_rest(src, [(60, 136), (256, 136), (256, 256), (60, 256)], [beak, jaw, wing, head, thigh, foot, thigh_far, foot_far, tail, *sparks])
    lid = new("lid", ["lid"])
    lid.fill(ellipse(116.6, 121.4, 7.6, 8.0), SKIN)
    lid.fill(ellipse(116.6, 119.4, 6.6, 5.0), SKIN_MID)
    lid.stroke([(109.6, 123.6), (113, 124.4), (117, 124.6), (121, 124.2), (124, 123.4)], 2.6)
    parts = [far_wing, tail, foot_far, thigh_far, body, foot, thigh, wing, jaw, *sparks, head, beak, lid]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        # Ogni punto del fuoco va con la lingua piu' vicina, tanto piu' quanto e' verso la punta; in mezzo comanda la fiamma intera.
        near, along = [], []
        for _, _, a, b in TONGUES:
            a, b = np.array(a, float), np.array(b, float)
            long = np.hypot(*(b - a))
            way = (b - a) / long
            u = (x - a[0]) * way[0] + (y - a[1]) * way[1]
            v = np.clip(u, 0, long)
            near.append(np.hypot(x - a[0] - v * way[0], y - a[1] - v * way[1]))
            along.append(u / long)
        near, along = np.array(near), np.array(along)
        soft = np.exp(-(((near - near.min(0)) / 5.0) ** 2))
        soft /= soft.sum(0)
        out = soft * step(-0.1, 0.7, along)
        rest = np.clip(1 - out.sum(0), 0, 1)
        up = step(84, 56, y)
        lit = step(116, 98, y)
        for k, tongue in enumerate(TONGUES):
            w.put(tongue[0], out[k])
        w.put("flame2", rest * lit * up).put("flame1", rest * lit * (1 - up)).put("head", rest * (1 - lit))
    elif part.name == "body":
        up = step(158, 142, y)
        low = step(172, 204, y + 0.2 * (x - 130))
        w.put("neck", up).put("chest", (1 - up) * (1 - low)).put("body", (1 - up) * low)
    elif part.name.startswith("thigh"):
        w.put(part.bones[1], step(198, 218, y) * 0.75).put("body", 1 - step(198, 218, y) * 0.75)
    elif part.name.startswith("foot"):
        ankle = [b for b in BONES if b[0] == part.bones[1]][0][2][1]
        solid = step(ankle - 7, ankle + 0.5, y)
        w.put(part.bones[1], solid).put(part.bones[0], 1 - solid)
    elif part.name == "wing_near":
        w.chain(part.bones, 3.0)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_hoopoe_dancer.clips(Four(BONES, middle=(138, 180), shoulder=(124, 190)), BONES, LEGS, PICTURE)
