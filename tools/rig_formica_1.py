"""Ricetta della formica corazzata, stadio 1: appena nata, tonda, verde chiaro, con due mandibole piccole e sei zampe corte.
La testa pesa quanto il resto. Si sforna con python3 tools/rig_bake.py formica_1."""

import rig_ant
import rig_ant_baby
import rig_bug
import rig_cut
import rig_dots
from rig_core import Part, ellipse, smooth_shape, step
from rig_four import Four

NAME = "formica_1"
PICTURE = "formica_1"
BLOCK = 3.0
INK = (0, 0, 0)
INK_MAX = 0.14
SPUR = 9.0
TIDY = True
LIGHT, MID, DARK = (208, 238, 144), (160, 178, 104), (126, 146, 64)
FAR = (88, 130, 30)          # le zampe dell'altro lato, in ombra
ROLES = rig_bug.ROLES

BONES = [
    ("body", None, (152, 206), (152, 170)),
    ("hips", "body", (164, 186), (206, 160)),
    ("tail1", "hips", (208, 178), (246, 196)),
    ("rump", "body", (198, 196), (210, 196)),
    ("chest", "body", (150, 194), (130, 174)),
    ("head", "chest", (124, 172), (72, 142)),
    ("ear_near", "head", (105, 111), (112, 92)), ("ear_near2", "ear_near", (112, 92), (139, 86)),
    ("ear_far", "head", (46, 106), (36, 95)), ("ear_far2", "ear_far", (36, 95), (6, 93)),
    ("lid_near", "head", (90, 150), (90, 174)), ("lid_far", "head", (31, 150), (31, 168)),
    ("jaw_near", "head", (80, 187), (56, 206)), ("jaw_far", "head", (35, 184), (44, 210)),
    ("fn1", "chest", (130, 196), (131, 216)), ("fn2", "fn1", (131, 216), (123, 240)), ("fn3", "fn2", (123, 240), (108, 246)),
    ("ff1", "chest", (104, 198), (90, 210)), ("ff2", "ff1", (90, 210), (80, 230)), ("ff3", "ff2", (80, 230), (62, 235)),
    ("mn1", "chest", (158, 196), (163, 214)), ("mn2", "mn1", (163, 214), (164, 236)), ("mn3", "mn2", (164, 236), (178, 242)),
    ("mf1", "chest", (156, 194), (163, 212)), ("mf2", "mf1", (163, 212), (164, 230)), ("mf3", "mf2", (164, 230), (172, 238)),
    ("hn1", "rump", (202, 194), (219, 210)), ("hn2", "hn1", (219, 210), (222, 228)), ("hn3", "hn2", (222, 228), (240, 232)),
    ("hf1", "rump", (190, 196), (188, 208)), ("hf2", "hf1", (188, 208), (187, 218)), ("hf3", "hf2", (187, 218), (180, 224)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", 1), ("mn1", "mn2", "mn3", -1), ("mf1", "mf2", "mf3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("ear_near", 0.22, 150.0, 10.0), ("ear_near2", 0.4, 120.0, 9.0), ("ear_far", 0.22, 150.0, 10.0), ("ear_far2", 0.4, 120.0, 9.0), ("tail1", 0.06, 200.0, 13.0)]

EAR_NEAR = [(102, 101), (104, 92), (110, 84), (116, 75), (142, 73), (142, 97), (122, 98), (115, 102), (109, 108), (111.2, 108.2), (111.2, 111.4), (108, 111.4), (108, 114.6), (101.4, 114.6), (101.4, 111.4), (98.4, 111.4), (98.4, 107.8), (102, 107.8)]
EAR_FAR = [(1, 84), (34, 84), (42, 90), (48, 98), (48, 105), (44, 109), (38, 108), (28, 102), (1, 102)]
JAW_FAR = [(20, 180), (38, 179.5), (42, 181), (42.4, 183.6), (45, 187), (45, 191), (43, 196), (49, 203), (49, 216), (30, 216), (20, 202)]
JAW_NEAR = [(48, 200), (62, 200), (64.8, 193), (64.8, 181), (68, 180.6), (86, 182), (89.5, 188), (90, 206), (80, 214), (48, 214)]
HEAD = [(20, 150), (26, 116), (44, 108), (52, 98), (62, 92), (102, 92), (116, 100), (126, 112), (137, 130), (137, 152), (128, 172), (116, 184), (104, 192), (92, 194), (60, 199), (40, 198), (28, 184), (20, 170)]
FN = [(118, 190.4), (121, 190.4), (121.4, 187.6), (138, 187.6), (138.4, 190.4), (141.2, 192), (142, 212), (141, 220), (138, 232), (134, 250), (126, 255), (102, 255), (102, 239), (110, 232), (112, 222), (117, 214)]
MN = [(145.6, 193.8), (148.6, 193.8), (150.8, 190.4), (151, 187.6), (164, 187.6), (167, 196), (171, 204), (175, 214), (176, 232), (182, 238), (182, 246), (172, 251), (151, 246), (152, 214), (145.5, 208)]
HN = [(187.8, 194), (190.6, 193), (190.8, 187.6), (193.8, 184.6), (208, 184.6), (218, 189), (226, 197), (228, 205), (233, 210), (233, 222), (244, 226), (244, 238), (240, 242), (220, 242), (212, 232), (211, 221), (197, 221), (196, 212), (187, 210)]
THORAX = [(132, 148), (150, 150), (158, 156), (164, 165), (167, 176), (168, 190), (171, 206), (172, 214), (100, 214), (91.5, 203), (91, 194), (104, 191), (118, 182), (130, 165)]
FF = [(56, 226), (68, 222), (69, 210), (84, 206), (92, 200), (97, 205), (100, 208), (98, 218), (92, 226), (87, 242), (56, 242)]
HF = [(174, 212), (196, 212), (198, 220), (198, 229), (174, 229)]

# Il bordo della pancia: serve a sapere dove poggia.
GASTER = [(150, 208), (142, 160), (160, 136), (180, 129), (200, 129), (222, 142), (236, 160), (246, 180), (252, 188), (250, 206), (232, 211), (200, 211)]


def build_parts(src):
    # Granelli chiari rimasti sul bordo della testa.
    rig_cut.erase(src, [(74, 91), (80, 91), (80, 94.6), (74, 94.6)], [(91, 91), (96, 91), (96, 94.6), (91, 94.6)], [(114.4, 100), (120, 100), (120, 104.6), (114.4, 104.6)])
    rig_cut.repaint(src, [(197, 212), (209, 212), (209, 219), (197, 219)], INK, lambda c: c[..., 1] > c[..., 0] * 1.35)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(shade=0.97, line=5.0)
    leg = lambda name: new(name, [f"{name}{k}" for k in (1, 2, 3)])
    ear_near, ear_far = new("ear_near", ["ear_near", "ear_near2"]), new("ear_far", ["ear_far", "ear_far2"])
    jaw_near, jaw_far = new("jaw_near", ["jaw_near"]), new("jaw_far", ["jaw_far"])
    head, thorax, gaster = new("head", ["head"]), new("thorax", ["chest"]), new("gaster", ["hips", "tail1"])
    fn, mn, hn, ff, hf, mf = (leg(n) for n in ("fn", "mn", "hn", "ff", "hf", "mf"))
    # Sotto ogni pezzo il resto della sua forma: la testa e' una palla intera, il torace continua dentro la testa, la pancia dentro il torace.
    rig_cut.repaint(src, [(64, 178.6), (71.6, 178.6), (71.6, 183.4), (64, 183.4)], INK, lambda c: c.max(-1) < 0.56)
    head.fill(smooth_shape([(92, 99), (106, 97.5), (119, 104), (128, 116), (116, 126), (96, 122)]), LIGHT, 5.0)
    head.fill(smooth_shape([(26, 160), (50, 164), (92, 174), (98, 188), (86, 194), (62, 195.5), (44, 194.5), (34, 188), (28, 176)]), MID, 5.0)
    ear_far.fill(smooth_shape([(37, 100), (46, 98), (56, 106), (56, 116), (46, 116), (38, 109)]), MID, 4.0)
    thorax.fill(smooth_shape([(136, 152), (150, 152), (162, 166), (166, 190), (166, 210), (146, 211), (116, 211), (99, 205), (96, 190), (106, 172), (120, 158)]), LIGHT, 5.0)
    thorax.fill(smooth_shape([(100, 188), (116, 184), (140, 190), (163, 190), (163, 208), (146, 208.5), (116, 208.5), (101, 203)]), DARK)
    gaster.fill(smooth_shape([(142, 176), (146, 158), (156, 145), (172, 143), (200, 170), (214, 190), (232, 184), (236, 208), (176, 210.5), (154, 205), (145, 192)]), LIGHT, 5.0)
    gaster.fill(smooth_shape([(146, 182), (170, 184), (196, 182), (216, 186), (232, 184), (235, 206), (176, 208), (156, 202.5), (148, 192)]), MID)
    gaster.fill([(196, 180), (222, 180), (229, 190), (227, 207), (196, 207)], MID)
    ff.fill(smooth_shape([(86, 210), (90, 199), (100, 189), (112, 190), (114, 202), (104, 211), (95, 218)]), FAR, 4.5)
    hf.fill([(180, 192), (199, 192), (199, 214), (197, 227), (177, 227), (177, 212)], FAR, 4.5)
    # La sesta zampa nel disegno non si vede: sta tutta dietro quella di mezzo, ed esce solo camminando.
    mf.fill([(150, 192), (163, 190), (168, 204), (171, 216), (171, 231), (178, 236), (178, 243), (157, 242), (156, 214), (150, 208)], FAR, 4.5)
    rig_cut.share(src, [(ear_near, EAR_NEAR), (jaw_near, JAW_NEAR), (jaw_far, JAW_FAR), (head, HEAD), (fn, FN), (mn, MN), (hn, HN), (thorax, THORAX), (gaster, None), (ff, FF), (hf, HF), (ear_far, EAR_FAR)],
                  ink_max=INK_MAX, wide=6.6, crumb=10.0, even=1.0, lines={"hn": 10.0})
    # L'ombra di chi gli stava davanti, lungo il taglio: scoperta sarebbe un filo scuro in mezzo alla pelle.
    dim = lambda c: c.max(-1) < 0.62
    always = lambda c: c.max(-1) < 9
    rig_cut.touch_up(src, gaster, [(149, 152), (155, 152), (165, 159), (171, 171), (171, 183), (165, 183), (164, 172), (159, 162), (149, 155)], LIGHT, always)
    rig_cut.touch_up(src, gaster, [(165, 183), (171, 183), (176, 207), (168, 207)], MID, always)
    rig_cut.touch_up(src, gaster, [(138, 150), (150, 146), (170, 160), (174, 183), (160, 183)], LIGHT, dim)
    rig_cut.touch_up(src, gaster, [(160, 183), (176, 183), (178, 207), (164, 207)], MID, dim)
    rig_cut.touch_up(src, thorax, [(128, 154), (138, 154), (130, 176), (122, 183), (118, 183)], LIGHT, dim)
    parts = [ear_far, hf, mf, ff, gaster, thorax, hn, mn, fn, head]
    # Le palpebre: chiuse sono una riga corta quasi dritta.
    near = new("lid_near", ["lid_near"])
    near.fill(ellipse(90, 162.4, 13.6, 13.4), LIGHT)
    near.fill([(77, 167.5), (100, 167.5), (98, 172), (93, 176), (85, 176), (79, 172)], MID)
    near.stroke([(80.5, 165.4), (90, 166.6), (100, 165)], 3.6)
    far = new("lid_far", ["lid_far"])
    far.fill([(26, 151), (40, 151), (40, 168), (26, 168)], LIGHT)
    far.stroke([(27, 152), (25.4, 160), (27, 168)], 4.4)
    far.stroke([(28, 162.4), (38, 162.8)], 3.6)
    parts += [near, far, jaw_far, jaw_near, ear_near]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name == "gaster":
        back = step(188, 246, w.x)
        w.put("tail1", back).put("hips", 1 - back)
    elif part.name.startswith("ear"):
        w.chain(part.bones, 5.0)
    else:
        w.leg(part.bones, -5.0, 2.0)


def clips():
    hull = {"head": HEAD, "jaw_near": JAW_NEAR[-3:] + JAW_NEAR[:2], "jaw_far": JAW_FAR[-3:], "chest": THORAX, "hips": GASTER[:6], "tail1": GASTER[5:]}
    return rig_ant_baby.clips(Four(BONES, down=34.0, splay=(16.0, 12.0, -14.0, -10.0), middle=(140, 170), whip=[1.0]), rig_ant.Shell(BONES), hull)
