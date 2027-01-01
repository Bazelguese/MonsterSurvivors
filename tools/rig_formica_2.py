"""Ricetta della formica corazzata, stadio 2: l'operaia. Piu' lunga, un elmo e una corazza di pietra a spunzoni, due mandibole verdi
lunghe come seghe, sei zampe. La pietra e' rigida: si piegano solo il collo, la vita e le antenne. Si sforna con python3 tools/rig_bake.py formica_2."""

import rig_knees
import rig_ant
import rig_ant_worker
import rig_bug
import rig_cut
import rig_dots
from rig_core import Part, ellipse, smooth_shape
from rig_four import Four

NAME = "formica_2"
PICTURE = "formica_2"
BLOCK = 2.0
INK = (0, 0, 0)
INK_MAX = 0.165
SPUR = 9.0
TIDY = True
STONE, SHADE = (137, 101, 86), (63, 46, 41)
LIGHT, MID, DARK = (129, 187, 75), (88, 128, 51), (48, 72, 30)
FAR = (43, 60, 26)           # le zampe dell'altro lato, in ombra
ROLES = rig_bug.ROLES

BONES = [
    ("body", None, (164, 208), (164, 172)),
    ("hips", "body", (178, 190), (216, 172)),
    ("rump", "body", (204, 202), (216, 202)),
    ("chest", "body", (164, 196), (146, 180)),
    ("head", "chest", (142, 170), (96, 152)),
    ("ear_near", "head", (113, 125), (112, 104)), ("ear_near2", "ear_near", (112, 104), (131, 78)),
    ("ear_far", "head", (89, 123), (79, 105)), ("ear_far2", "ear_far", (79, 105), (40, 90)),
    ("lid_near", "head", (121, 161), (121, 181)), ("lid_far", "head", (80, 159), (80, 178)),
    ("jaw_near", "head", (110, 191), (60, 226)), ("jaw_far", "head", (90, 187), (12, 214)),
    ("fn1", "chest", (154, 204), (153, 226)), ("fn2", "fn1", (153, 226), (150, 243)), ("fn3", "fn2", (150, 243), (139, 249)),
    ("ff1", "chest", (126, 204), (120, 222)), ("ff2", "ff1", (120, 222), (114, 237)), ("ff3", "ff2", (114, 237), (104, 241)),
    ("mn1", "chest", (177, 204), (179, 226)), ("mn2", "mn1", (179, 226), (180, 241)), ("mn3", "mn2", (180, 241), (191, 247)),
    ("mf1", "chest", (170, 202), (172, 222)), ("mf2", "mf1", (172, 222), (172, 236)), ("mf3", "mf2", (172, 236), (182, 241)),
    ("hn1", "rump", (208, 206), (225, 221)), ("hn2", "hn1", (225, 221), (226, 236)), ("hn3", "hn2", (226, 236), (240, 241)),
    ("hf1", "rump", (196, 206), (199, 219)), ("hf2", "hf1", (199, 219), (198, 230)), ("hf3", "hf2", (198, 230), (207, 233)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", 1), ("mn1", "mn2", "mn3", -1), ("mf1", "mf2", "mf3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near", 0.16, 170.0, 11.0), ("ear_near2", 0.32, 130.0, 10.0), ("ear_far", 0.16, 170.0, 11.0), ("ear_far2", 0.32, 130.0, 10.0)]

EAR_FAR = [(34, 82), (60, 82), (84, 97), (90, 115), (94.4, 120), (94.4, 124), (94.4, 129.6), (89.6, 129.6), (87, 127.6), (82, 127.6), (76, 118), (60, 104), (34, 97)]
EAR_NEAR = [(105, 98), (111, 84), (121, 72), (138, 72), (138, 88), (125, 98), (119, 104), (118, 120), (116.4, 121), (116.4, 129.6), (109, 129.6), (108.6, 121.6), (105, 119)]
JAW_FAR = [(0, 232), (0, 205), (20, 188), (50, 178), (74, 176.6), (80, 179), (86, 181), (87.4, 190), (92, 194), (90, 198), (80, 200), (60, 207), (45, 214), (24, 222), (14, 232)]
JAW_NEAR = [(32, 232), (33, 222), (46, 214), (60, 210), (76, 204), (88, 197), (95.6, 194), (100, 194), (100, 192), (104, 190), (108.6, 189.8), (110.6, 186), (114, 186), (116, 190), (117.6, 193), (117.6, 200), (116, 206), (108, 215), (96, 227), (84, 236), (60, 240), (36, 238)]
HEAD = [(72, 182), (72, 150), (78, 138), (78, 126), (86, 122), (96, 114), (152, 114), (153, 134), (159, 139), (159.4, 151), (158.4, 158.4), (149, 158.4), (146, 160), (145, 178), (141, 185), (134, 194), (118, 197), (100, 193), (88, 191), (86, 181), (78, 179)]
FN = [(145.6, 212), (147.6, 211), (147.6, 208.6), (150.4, 208), (151, 206.8), (153, 206.6), (160, 206.6), (161.6, 208), (161.6, 226), (158.6, 234), (158.6, 256), (134, 256), (134, 243), (141, 238), (142, 226), (145.6, 216)]
MN = [(169, 208), (171.6, 206.8), (180, 206.8), (183, 209), (186.4, 214), (187, 222), (188, 238), (195, 242), (195, 252), (172, 251), (172, 228), (169, 222)]
HN = [(200.4, 210), (203, 205), (205, 202.6), (215, 202.6), (219.6, 207), (224, 214), (226, 219), (232, 222), (232.6, 230), (238, 234), (244, 238), (244, 247), (217, 247), (214, 233), (206, 231), (202, 226), (200.4, 218)]
GASTER = [(159.6, 142), (174, 138), (174, 116), (256, 116), (256, 222), (233, 222), (226, 222), (200, 221), (187, 221), (186, 214), (181, 207), (180, 187), (179, 180), (178, 173), (176, 169), (173, 165), (170.4, 161), (167, 157.4), (163.6, 155.4), (161, 155)]
FF = [(100, 246), (100, 235), (107, 222), (111, 212), (116, 206), (122, 205), (126, 211), (129, 217), (129.6, 226), (124, 234), (122, 246)]
HF = [(186, 221), (207, 221), (211, 228), (207, 239), (186, 239)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(shade=0.97, line=4.0)
    leg = lambda name: new(name, [f"{name}{k}" for k in (1, 2, 3)])
    ear_near, ear_far = new("ear_near", ["ear_near", "ear_near2"]), new("ear_far", ["ear_far", "ear_far2"])
    jaw_near, jaw_far = new("jaw_near", ["jaw_near"]), new("jaw_far", ["jaw_far"])
    head, thorax, gaster = new("head", ["head"]), new("thorax", ["chest"]), new("gaster", ["hips"])
    fn, mn, hn, ff, hf, mf = (leg(n) for n in ("fn", "mn", "hn", "ff", "hf", "mf"))
    # Sotto le antenne l'elmo continua; sotto la mandibola continua il muso.
    head.fill([(84, 121), (94, 119), (122, 118), (122, 132), (84, 134)], STONE, 4.0)
    head.fill([(88, 178), (118, 178), (121, 192), (104, 192), (90, 189)], MID, 4.0)
    jaw_far.fill(smooth_shape([(76, 182), (90, 181), (99, 187), (97, 194), (86, 196), (76, 195)]), DARK, 4.0)
    # Il torace: pietra sopra e verde sotto, davanti fin dentro l'elmo e dietro fin sotto la corazza.
    thorax.fill(smooth_shape([(130, 146), (150, 144), (164, 147), (180, 152), (194, 164), (196, 190), (150, 192), (132, 188), (124, 168)]), SHADE, 4.0)
    thorax.fill(smooth_shape([(112, 196), (124, 189), (150, 190), (190, 190), (200, 200), (196, 216), (180, 221), (150, 221), (128, 216), (117, 203)]), DARK, 4.0)
    thorax.fill([(148, 200), (188, 200), (188, 214), (150, 214)], MID)
    gaster.fill([(190, 200), (232, 200), (234, 220), (190, 220)], MID, 4.0)
    ff.fill(smooth_shape([(122, 210), (121, 201), (129, 197), (136, 203), (134, 214), (127, 222), (119, 220)]), FAR, 4.0)
    hf.fill([(190, 202), (204, 202), (207, 214), (206, 224), (192, 224)], FAR, 4.0)
    # La sesta zampa nel disegno non si vede: sta tutta dietro quella di mezzo, ed esce solo camminando.
    mf.fill([(165, 200), (176, 200), (178, 216), (178, 229), (185, 234), (186, 242), (167, 242), (166, 226), (165, 216)], FAR, 4.0)
    rig_cut.share(src, [(ear_near, EAR_NEAR), (ear_far, EAR_FAR), (jaw_near, JAW_NEAR), (head, HEAD), (jaw_far, JAW_FAR), (fn, FN), (mn, MN), (hn, HN), (gaster, GASTER), (thorax, None), (ff, FF), (hf, HF)],
                  ink_max=INK_MAX, wide=6.0, crumb=8.0, even=1.0)
    # Le palpebre: chiuse sono una riga corta quasi dritta.
    near = new("lid_near", ["lid_near"])
    near.fill(ellipse(121.4, 171, 10.4, 11.0), MID)
    near.stroke([(113, 173.6), (121, 174.8), (129.4, 173.4)], 3.2)
    far = new("lid_far", ["lid_far"])
    far.fill([(76, 160), (86, 160), (86, 178), (76, 178)], MID)
    far.stroke([(76.6, 159), (75.6, 168), (77, 178)], 3.6)
    far.stroke([(77, 172), (85, 172.4)], 3.0)
    parts = [hf, mf, ff, jaw_far, thorax, gaster, hn, mn, fn, head, near, far, jaw_near, ear_far, ear_near]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name.startswith("ear"):
        w.chain(part.bones, 5.0)
    else:
        w.leg(part.bones, -4.0, 2.0)


# Il bordo della corazza: serve a sapere dove poggia.
SHELL = [(183, 120), (216, 126), (240, 152), (252, 200), (244, 220), (200, 222), (160, 146)]


def clips():
    hull = {"head": [(145, 117), (110, 116), (80, 128), (75, 170), (90, 190), (130, 196), (112, 211)], "jaw_near": [(34, 230), (50, 236), (70, 235), (90, 229)], "jaw_far": [(4, 230), (14, 228), (30, 217), (4, 206)], "chest": [(120, 200), (150, 221), (176, 221), (158, 146)], "hips": SHELL}
    return rig_knees.lifted(rig_ant_worker.clips(Four(BONES, down=30.0, splay=(16.0, 12.0, -14.0, -10.0), middle=(160, 180)), rig_ant.Shell(BONES), hull), BONES, LEGS, ("cade", "si_rialza"), 6.0)
