"""Ricetta della vespa perforatrice, stadio 3: la regina lanciere. Cresta all'indietro, mandibole, quattro ali aperte a ventaglio, l'addome
a piastre che pende e in fondo l'ago fra due guaine, che si aprono e si chiudono come tenaglie. Si sforna con python3 tools/rig_bake.py vespa_3."""

import numpy as np

import rig_dots
import rig_moves
import rig_wasp
import rig_wasp_queen
from rig_bat import clean_rim, open_eyes
from rig_core import Part, poly_mask, smooth_shape
from rig_float import Float, lay_down, off_ground
from rig_wasp import Lid, joint

NAME = "vespa_3"
PICTURE = "vespa_3"
BLOCK = 1.0
INK = (1, 0, 3)
FLOATS = True
TEAL, DEEP, SHINE, NIGHT = (47, 100, 135), (33, 78, 106), (150, 200, 238), (28, 26, 40)
WING, RIM, ROOT = (217, 199, 247), (80, 95, 165), (72, 78, 140)
PLUM, MAUVE = (66, 62, 96), (124, 128, 186)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite
LEGS = []

EYE = [(79.6, 117), (79.6, 113), (84, 108.4), (90, 103.4), (96.6, 103), (96.6, 110), (93, 115), (87, 117.6)]
EYE_FAR = [(69.4, 109), (74.4, 109), (74.4, 112.4), (74.4, 114.6), (70, 114.6), (69.4, 112.4)]
LID, LID_FAR = Lid("lid_near", EYE, 38.0, 0.64), Lid("lid_far", EYE_FAR, 0.0, 0.6)
CORNER = (33, 37)      # l'angolo vuoto, e in alto (in basso il gioco scurisce), dove si dipingono gli effetti in piccolo
SIZES = {"lance": 0.4, "wake": 0.26, "bolt": 0.32}
BONES = [
    ("body", None, (115, 108), (115, 88)),
    ("ab1", "body", (131, 118), (142, 135)), ("ab2", "ab1", (142, 135), (149, 152)), ("ab3", "ab2", (149, 152), (151, 167)), ("ab4", "ab3", (151, 167), (149, 187)),
    ("needle", "ab4", (149, 187), (90, 248)), ("claw_far", "ab4", (143, 167), (91, 208)), ("claw_near", "ab4", (164, 174), (149, 253)),
    ("wing_far", "body", (108, 98), (110, 2)), ("wing_fin", "body", (101, 98), (77, 37)), ("wing_near", "body", (123, 105), (232, 36)), ("wing_low", "body", (125, 107), (208, 115)),
    ("head", "body", (99, 107), (74, 112)), ("crest", "head", (92, 95), (137, 50)), ("jaw_near", "head", (82, 120), (74, 133)), ("jaw_far", "head", (72, 119), (66, 131)),
    ("ear_near", "head", (75, 107), (55, 102)), ("ear_near2", "ear_near", (55, 102), (52, 136)),
    ("ear_far", "head", (72, 101), (48, 78)), ("ear_far2", "ear_far", (48, 78), (28, 103)),
    LID.bone(), LID_FAR.bone(),
    ("fn1", "body", (122, 124), (118, 132)), ("fn2", "fn1", (118, 132), (124, 154)), ("ff1", "body", (106, 122), (99, 132)), ("ff2", "ff1", (99, 132), (104, 154)),
    ("lance", "body", CORNER, (33, 4)), ("wake", "body", CORNER, (33, 4)), ("bolt", "body", CORNER, (33, 4)),
]
LOOSE = [("ear_near", 0.14, 170.0, 10.0), ("ear_near2", 0.3, 120.0, 8.0), ("ear_far", 0.14, 170.0, 10.0), ("ear_far2", 0.3, 120.0, 8.0),
         ("fn1", 0.12, 140.0, 10.0), ("fn2", 0.22, 120.0, 9.0), ("ff1", 0.12, 140.0, 10.0), ("ff2", 0.22, 120.0, 9.0)]

EAR_NEAR = [(42, 131), (43, 118), (48, 108), (53, 99), (62, 99), (77, 105), (78, 111), (70, 110.4), (62, 107), (56, 107), (52, 114), (50.6, 126), (56, 138), (50, 137)]
EAR_FAR = [(21, 98), (21, 88), (28, 81), (40, 75), (51, 75), (58, 83), (68, 93), (75, 101), (74, 104), (69, 104), (60, 96), (50, 87), (46, 83.4), (36, 87), (30, 92), (30, 105), (26, 104)]
FN = [(112, 133), (117, 129.5), (119, 126), (118.6, 124.8), (126, 124.8), (126, 131), (121.4, 135), (122, 141), (123.6, 146.6), (126.4, 150), (126.4, 156), (122, 155), (115, 147), (112, 142)]
FF = [(94, 133), (98, 128), (105, 126.4), (100, 121.6), (110.4, 121.4), (111, 128), (104, 133), (103, 135), (104, 146), (105.6, 150), (105.6, 156), (99, 151), (94.6, 142)]
HEAD = [(68, 108), (74, 100), (82, 96.2), (98, 97), (99.8, 104), (99.4, 110), (95, 116.6), (88, 120.6), (72, 121), (68, 115)]
CREST = [(80, 97), (85, 92), (92, 84), (99, 77.4), (104, 73.6), (112, 67), (130, 53), (138, 48), (139, 54), (125, 66), (113, 83), (109, 90.6), (104.4, 92), (101, 98), (98, 97)]
JAW_NEAR = [(72, 135), (72, 129.6), (76, 126.6), (76.4, 121), (88, 120.4), (88, 124), (80, 131), (75.6, 135)]
JAW_FAR = [(65, 132), (65, 121), (69, 117.6), (72.6, 119), (76, 121), (76, 124.4), (72, 125.4), (70, 132)]
THORAX = [(98, 97), (101, 98), (104.4, 92), (109, 90), (113, 87), (129.6, 82), (129.6, 88), (125.6, 93), (125.6, 100), (127, 108), (127, 110.6), (133, 111), (134.6, 117), (130, 119.6), (129, 127), (112, 126), (110, 121.6), (100, 121.6), (94, 117), (99.4, 110)]
AB1 = [(130, 119.6), (134.6, 117), (142, 120.6), (152, 124), (147, 130), (149.4, 134), (148.6, 139), (145.6, 142), (140, 139), (136, 135), (133, 134), (129, 127)]
AB2 = [(133, 134), (136, 135), (140, 139), (145.6, 142), (148.6, 139), (149.4, 131), (157, 134), (165, 140), (171, 150), (177, 160), (180, 170), (176, 170), (168, 162.4), (158, 157), (150, 151), (146.6, 150), (144, 153), (141, 153), (136, 145)]
AB3 = [(142, 152), (144, 153), (146.6, 150), (150, 151), (158, 157), (168, 162.4), (169, 170), (164, 174), (158, 174.4), (152, 167), (149, 162), (142.4, 163)]
AB4 = [(139.4, 173.6), (142, 162.6), (149, 162), (152, 167), (158, 174.4), (161, 186), (151, 190), (142, 196.6), (139.4, 197), (138.6, 184)]
CLAW_FAR = [(89, 210), (90, 202), (99, 186), (117, 169), (131, 161), (142.4, 159.6), (142, 168), (139.4, 174), (128, 180), (112, 187), (103, 195), (95, 207)]
CLAW_NEAR = [(158, 174.4), (164, 174), (169, 169.6), (171, 175), (177, 185), (178, 200), (176, 216), (171, 230), (161, 244), (152, 254.4), (147, 254.4), (147, 249), (157, 234), (162, 222), (162, 206), (161.4, 194), (160.6, 187)]
NEEDLE = [(138.6, 184), (139.4, 197), (142, 196.6), (151, 190), (161, 186), (162, 191), (150, 205), (130, 223), (108, 239), (92, 250), (88, 250), (88, 246), (103, 231), (119, 211), (131, 196)]
WING_NEAR = [(126, 108), (126, 92), (132, 85), (149, 68), (169, 51), (200, 39), (233, 32), (235, 44), (223, 62), (203, 84), (181, 93), (163, 97.6), (151, 98.6), (145, 99.4), (140, 101.6), (132, 104.6)]
WING_LOW = [(126, 111), (130, 105.6), (140, 101.6), (145, 99.4), (151, 98.6), (190, 98), (201, 106), (211, 112), (210, 118), (197, 123), (185, 127), (173, 127), (150, 118), (138, 112.6), (128, 112)]
WING_FAR = [(91.6, 58), (91, 40), (95, 27), (101, 15), (108, 0), (114, 2), (120, 15), (122, 29), (122, 43), (119, 60), (117, 66), (104, 77), (97, 79), (93.6, 66)]
WING_FIN = [(75, 35), (80, 36), (92, 54), (92, 60), (94, 66), (97.4, 76), (90, 87.6), (86, 84), (79, 72), (75, 52)]


def build_parts(src):
    clean_rim(src, INK)
    # La carta rimasta fra le ali e accanto alle antenne.
    for hole in ([(124.6, 87.6), (130.4, 87.6), (130, 94), (124.6, 95)], [(151, 97), (164, 96), (164, 100), (151, 100)], [(66, 100), (71, 100), (71, 105.4), (66, 105.4)]):
        area = src[..., :3]
        src[(poly_mask(hole) > 0.5) & (area.min(-1) > 0.62) & (area.max(-1) - area.min(-1) < 0.09), 3] = 0.0
    spot = [(99.4, 59), (103.8, 61), (103.8, 73), (99.4, 76)]
    src[(poly_mask(spot) > 0.5) & (src[..., 2] < 0.9) & (src[..., 3] > 0.5), :3] = np.array(WING) / 255.0          # una scheggia di cresta dipinta sull'ala: con l'ala si muoverebbe
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False)
    ear_n, ear_f = new("ear_near", ["ear_near", "ear_near2"]), new("ear_far", ["ear_far", "ear_far2"])
    fn, ff = new("fn", ["fn1", "fn2"]), new("ff", ["ff1", "ff2"])
    head, crest, jaw_n, jaw_f, thorax = (new(n, [n if n != "thorax" else "body"]) for n in ("head", "crest", "jaw_near", "jaw_far", "thorax"))
    ab1, ab2, ab3, ab4, needle, claw_f, claw_n = (new(n, [n]) for n in ("ab1", "ab2", "ab3", "ab4", "needle", "claw_far", "claw_near"))
    wn, wl, wf, wi = (new(n, [n]) for n in ("wing_near", "wing_low", "wing_far", "wing_fin"))
    # Le ali continuano fino all'attaccatura, col loro bordo blu, sotto il torace e sotto la cresta.
    joint(wn, 123, 105, 5.4, WING)
    wn.fill([(122, 98), (134, 84), (152, 80), (156, 98), (140, 104), (126, 110)], WING).stroke([(134, 84), (127, 92), (121, 100), (120, 106)], 2.4, RIM).stroke([(152, 98.6), (143, 101), (132, 106), (125, 110)], 2.4, RIM)
    joint(wl, 125, 107, 5.0, ROOT)
    wl.fill([(122, 102), (134, 102), (150, 98.6), (150, 104), (138, 113), (124, 112)], ROOT)
    joint(wf, 107, 96, 5.0, WING)
    wf.fill([(94, 62), (118, 58), (116, 72), (113, 90), (110, 100), (103, 100), (99, 84)], WING).stroke([(94, 62), (97, 76), (101, 88), (102.6, 99)], 2.4, RIM).stroke([(117.6, 60), (116, 72), (113.4, 88), (111.4, 99)], 2.4, RIM)
    joint(wi, 100, 97, 4.6, WING)
    wi.fill([(88, 80), (97, 68), (100, 82), (104, 96), (97, 100)], WING).stroke([(87, 79), (92, 90), (97, 99)], 2.4, RIM).stroke([(95, 62), (98, 74), (102, 86), (105, 96)], 2.4, RIM)
    # Testa, cresta, mandibole, antenne.
    joint(ear_f, 73, 102.4, 4.0, NIGHT)
    joint(crest, 92, 96, 11.6, TEAL).fill([(82, 97), (92, 86), (104, 88), (102, 98), (94, 106), (84, 104)], TEAL)
    joint(jaw_n, 82, 120, 5.6, TEAL).fill([(76, 118), (88, 117), (88, 124), (78, 126)], TEAL)
    joint(jaw_f, 72.4, 119, 4.4, NIGHT)
    head.fill([(71, 103), (80, 98.6), (82, 104), (80, 114), (71, 117)], TEAL).fill([(77, 100), (82, 100), (80, 113), (76, 113)], SHINE).stroke([(69.8, 116), (70, 107), (74, 102), (81, 97.6)], 3.0)
    # Il torace: il collo sotto la testa, la pancia sotto le zampe, il fianco dietro la spina.
    joint(thorax, 99, 107, 9.6, NIGHT)
    thorax.fill([(97, 96), (118, 90), (132, 100), (132, 118), (118, 125), (100, 120)], DEEP).stroke([(100, 121), (110, 122.6), (120, 126), (129, 125.6)], 3.0)
    joint(fn, 122, 123, 4.6, TEAL)
    joint(ff, 106, 121, 5.0, NIGHT)
    # L'addome: ogni piastra scivola sotto quella davanti; ago e guaine nascono da sotto l'ultima.
    joint(ab1, 131, 118, 8.6, NIGHT)
    joint(ab2, 142, 135, 8.0, NIGHT).fill([(134, 134), (146, 130), (156, 134), (152, 150), (140, 150)], DEEP)
    joint(ab3, 149, 152, 8.0, DEEP).fill([(143, 146), (156, 146), (166, 158), (152, 164), (143, 160)], DEEP)
    joint(ab4, 151, 167, 8.6, DEEP).fill([(144, 160), (156, 162), (158, 176), (144, 176)], DEEP)
    joint(claw_f, 143, 167, 6.4, NIGHT)
    joint(claw_n, 164, 174, 6.4, PLUM)
    joint(needle, 149, 187, 10.6, PLUM).fill([(140, 180), (158, 180), (160, 188), (150, 196), (140, 196)], PLUM)
    rig_wasp.carve(src, [(ear_n, EAR_NEAR), (ear_f, EAR_FAR)],
                   [(fn, FN), (ff, FF), (head, HEAD), (crest, CREST), (jaw_n, JAW_NEAR), (jaw_f, JAW_FAR), (thorax, THORAX), (ab1, AB1), (ab2, AB2), (ab3, AB3), (ab4, AB4), (needle, NEEDLE), (claw_f, CLAW_FAR), (claw_n, CLAW_NEAR),
                    (wn, WING_NEAR), (wl, WING_LOW), (wi, WING_FIN), (wf, WING_FAR)], ink_max=0.13, wide=3.2)
    lids = [LID.paint(new("lid_near", ["lid_near"]), (70, 126, 164), DEEP, 3.0), LID_FAR.paint(new("lid_far", ["lid_far"]), TEAL, DEEP, 1.8, 0.2)]
    # Gli effetti: la stoccata, la scia della picchiata, la lama che parte.
    lance, wake, bolt = (Part(f"show_{n}", [n], max(size * BLOCK, 0.34), INK).reach(outlined=False) for n, size in SIZES.items())
    for part, draw, name in ((lance, rig_wasp_queen.lunge, "lance"), (wake, rig_wasp_queen.comet, "wake"), (bolt, rig_wasp_queen.blade, "bolt")):
        draw(rig_wasp.Small(part, (128, 128), CORNER, 90.0, SIZES[name]))
    parts = [wake, claw_f, ear_f, jaw_f, wi, wf, ff, claw_n, needle, ab4, ab3, ab2, ab1, wn, wl, thorax, fn, crest, jaw_n, head, *lids, ear_n, lance, bolt]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if len(part.bones) == 2:
        w.chain(part.bones, 5.0)


# I punti che possono toccare terra, ognuno col suo osso.
EDGE = [((90, 248), "needle"), ((91, 208), "claw_far"), ((110, 186), "claw_far"), ((149, 253), "claw_near"), ((176, 200), "claw_near"), ((104, 155), "ff2"), ((124, 155), "fn2"), ((74, 134), "jaw_near"), ((66, 132), "jaw_far"), ((69, 114), "head"),
        ((90, 121), "head"), ((137, 50), "crest"), ((52, 137), "ear_near2"), ((44, 120), "ear_near2"), ((28, 104), "ear_far2"), ((22, 92), "ear_far2"), ((178, 169), "ab2"), ((166, 141), "ab2"), ((150, 125), "ab1"), ((137, 146), "ab2"),
        ((168, 168), "ab3"), ((139, 194), "ab4"), ((160, 186), "ab4"), ((129, 83), "body"), ((149, 85), "body"), ((104, 121), "body")]


def clips():
    made = rig_wasp_queen.clips(Float(BONES, hip=(128, 112), shoulder=(100, 108), middle=(118, 110)), BONES)
    off_ground(made, [b for b in BONES if b[0] not in SIZES], PICTURE, room=-3.0, extra=EDGE)
    lay_down(made, 14.0)
    rig_wasp_queen.after(made, BONES, SIZES)
    for lid in (LID, LID_FAR):
        lid.settle(made)
    return open_eyes(made)
