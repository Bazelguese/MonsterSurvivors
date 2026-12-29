"""Ricetta della vespa perforatrice, stadio 2: la schermitrice. Testa a elmo, vita sottile, addome a segmenti che fa una falce, ago lungo.
Quattro zampe nere che pendono e due ali affusolate. Si sforna con python3 tools/rig_bake.py vespa_2."""

import rig_cut
import rig_dots
import rig_moves
import rig_wasp
import rig_wasp_fencer
from rig_bat import clean_rim, open_eyes
from rig_core import Part, poly_mask, smooth_shape, step
from rig_float import Float, off_ground
from rig_wasp import Lid, joint

NAME = "vespa_2"
PICTURE = "vespa_2"
BLOCK = 1.0
INK = (2, 4, 3)
FLOATS = True
TEAL, DARK, BAND = (31, 58, 80), (28, 47, 64), (100, 97, 130)
BLUE, STEEL, NIGHT, PALE = (76, 94, 126), (156, 180, 232), (44, 60, 92), (218, 230, 251)
WING, LEG, LEG_FAR = (217, 213, 245), (52, 52, 58), (26, 26, 26)
ROLES = rig_moves.ROLES
LEGS = []

EYE = [(56.4, 118), (56.4, 111), (60, 103), (66, 96), (74, 91), (85.4, 85.6), (85.4, 97), (83, 104), (75, 111), (66, 116.4)]
EYE_FAR = [(30, 99), (35.4, 98.6), (38, 105), (41, 117.4), (36.4, 116.6), (32, 109)]
LID, LID_FAR = Lid("lid_near", EYE, 45.0, 0.66), Lid("lid_far", EYE_FAR, -66.0, 0.6)
CORNER = (54, 18)       # l'angolo vuoto, e in alto (in basso il gioco scurisce), dove si dipingono gli effetti in piccolo
SIZES = {"slash": 0.27, "bolt1": 0.6, "bolt2": 0.6, "glint": 0.24}
BONES = [
    ("body", None, (114, 112), (114, 84)),
    ("ab1", "body", (128, 113), (150, 114)), ("ab2", "ab1", (150, 114), (172, 115)), ("ab3", "ab2", (172, 115), (188, 126.5)), ("ab4", "ab3", (188, 126.5), (203, 145)),
    ("ab5", "ab4", (203, 145), (208, 168)), ("ab6", "ab5", (208, 168), (193, 205)), ("ab7", "ab6", (193, 205), (184.5, 211.5)), ("needle", "ab7", (184.5, 211.5), (130, 251)),
    ("wing_far", "body", (109, 96), (176, 4)), ("wing_near", "body", (117, 100), (250, 23)),
    ("head", "body", (97, 111), (50, 110)),
    ("ear_near", "head", (62, 85), (66, 48)), ("ear_near2", "ear_near", (66, 48), (36, 56)),
    ("ear_far", "head", (45, 85), (28, 64)), ("ear_far2", "ear_far", (28, 64), (4, 79)),
    LID.bone(), LID_FAR.bone(),
    ("fn1", "body", (107, 123), (97, 139)), ("fn2", "fn1", (97, 139), (112, 158)),
    ("ff1", "body", (95, 129), (74, 140)), ("ff2", "ff1", (74, 140), (93, 156)),
    ("hn1", "body", (118, 121), (149, 143)), ("hn2", "hn1", (149, 143), (155, 182)),
    ("hf1", "body", (118, 130), (128, 150)), ("hf2", "hf1", (128, 150), (131, 176)),
    ("slash", "body", (36, 7), (6, 7)), ("drill1", "needle", (184.5, 211.5), (130, 251)), ("drill2", "needle", (184.5, 211.5), (130, 251)), ("glint", "body", (62, 24), (62, 4)), ("bolt1", "body", CORNER, (4, 18)), ("bolt2", "body", CORNER, (4, 18)),
]
LOOSE = [("ear_near", 0.12, 190.0, 11.0), ("ear_near2", 0.25, 150.0, 9.0), ("ear_far", 0.12, 190.0, 11.0), ("ear_far2", 0.25, 150.0, 9.0),
         ("fn1", 0.12, 150.0, 10.0), ("fn2", 0.2, 130.0, 9.0), ("ff1", 0.12, 150.0, 10.0), ("ff2", 0.2, 130.0, 9.0), ("hn1", 0.12, 140.0, 10.0), ("hn2", 0.22, 120.0, 9.0),
         ("hf1", 0.12, 140.0, 10.0), ("hf2", 0.22, 120.0, 9.0)]

EAR_NEAR = [(33, 58), (34, 53.6), (38, 50.6), (50, 43), (58, 39), (67, 41), (74, 49), (74, 56), (70.6, 60), (70.4, 69), (69, 76), (66.6, 82), (66.4, 86), (63, 89), (58, 89), (57.4, 80), (60.4, 74), (60.6, 56), (57, 55.4), (46, 57.4), (36, 59)]
EAR_FAR = [(1, 82), (1, 76), (14, 64), (21, 59), (31, 59), (41, 66), (47.6, 73.6), (47.6, 80.4), (42, 87), (39, 86), (40.4, 80), (30, 71), (24, 70), (10, 81)]
FN = [(103, 120), (110, 120), (110.4, 134.6), (107.4, 138.4), (105.4, 141.6), (114.4, 152), (114.4, 160), (110, 161), (92, 143), (90, 139.6), (96, 134.8), (101, 132.6), (103, 129)]
HN = [(112.6, 119), (119, 117), (124, 118), (129, 123), (134, 128.4), (150, 138.4), (154.4, 143), (154.4, 148), (159, 158), (161, 162), (160, 180), (156, 185), (149.4, 184), (148.6, 171), (144, 157), (143.4, 146.4), (131, 139.4), (118, 127.4), (113, 123.4)]
FF = [(68, 138), (76, 133.6), (86, 129.6), (87, 128), (104, 127.6), (104, 131), (100.6, 132), (91.6, 139.6), (85, 142.4), (95, 151), (96, 159), (90, 159), (70, 145)]
HF = [(104, 127.6), (118, 127.4), (131, 139.4), (131.6, 148), (136, 153), (136, 174), (132, 178), (126, 178), (125, 163), (123.4, 152), (112, 136.4), (104, 136.4)]
HEAD = [(24, 96), (34, 90), (50, 78), (60, 68), (106, 64), (106, 72), (99, 90), (94, 98), (92.4, 104), (98.6, 108), (100, 110.4), (92, 115), (84, 118.4), (72, 128), (62, 148), (48, 146), (24, 112)]
WING_N = [(116, 104), (113, 99), (118, 94), (160, 57), (190, 36), (256, 14), (256, 30), (222, 72), (180, 90), (134, 100), (124, 104)]
WING_F = [(100, 95), (110, 68), (122, 38), (150, 8), (180, -2), (178, 20), (170, 50), (160, 57), (118, 94), (112, 96)]
THORAX = [(84, 118.4), (92, 115), (100, 110.4), (96, 100), (96, 95), (118, 95), (128.6, 104), (128.8, 121), (112, 128), (90, 127)]
S1 = [(128.8, 100), (150, 97), (159, 97), (158.4, 112), (155.4, 122), (152, 130), (140, 128), (128.8, 124)]
S2 = [(155, 96), (186, 96), (184, 104), (183, 116), (180.4, 121.6), (173.6, 128.6), (168.6, 135), (148, 130), (155, 118)]
S3 = [(180, 98), (200, 107), (210, 120), (206.6, 127), (200.6, 134.6), (194, 140.4), (185, 142), (168, 143), (166, 132), (176, 120)]
S4 = [(196, 122), (212, 124), (228, 140), (226, 146), (220.6, 149.4), (210.6, 156.8), (203, 160.8), (190, 160.4), (180, 160), (174, 138)]
S5 = [(182, 150), (222, 142), (231, 172), (217, 176), (206, 178.4), (194, 176.4), (185, 175)]
S6 = [(178, 170), (232, 168), (228, 190), (214, 214), (202, 213), (180, 197), (178, 192)]
NEEDLE = [(174, 204), (180, 203), (187, 203), (190.4, 206), (192.6, 211), (193, 222), (170, 236), (130, 256), (122, 252), (150, 228)]
COLLAR = [(174, 204), (180, 195.6), (186, 193), (194, 193), (199, 196), (203, 203), (204.4, 210), (197, 222), (188, 222)]


def build_parts(src):
    rig_wasp.seal(src, [WING_N, WING_F, NEEDLE, COLLAR, S6, S5, S4])
    clean_rim(src, INK)
    # La carta rimasta fra le due ali, fra le zampe davanti e nei buchini della pancia.
    pale = lambda c: (c.min(-1) > 0.5) & (c.max(-1) - c.min(-1) < 0.12)
    for hole in ([(113, 97), (113, 93), (158, 56), (166, 52), (164, 60), (120, 96)], [(90, 140), (96, 128), (101, 128), (101, 133), (93, 142)]):
        src[(poly_mask(hole) > 0.5) & (src[..., :3].min(-1) > 0.3), 3] = 0.0
    rig_cut.repaint(src, [(120, 131), (128, 131), (131, 141), (126, 142)], INK, lambda c: c.max(-1) > 0.2)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False)
    ear_n, ear_f = new("ear_near", ["ear_near", "ear_near2"]), new("ear_far", ["ear_far", "ear_far2"])
    fn, ff, hn, hf = (new(k, [f"{k}1", f"{k}2"]) for k in ("fn", "ff", "hn", "hf"))
    head, thorax = new("head", ["head"]), new("thorax", ["body"])
    wing_n, wing_f = new("wing_near", ["wing_near"]), new("wing_far", ["wing_far"])
    seg = [new(f"seg{k}", [f"ab{k}"]) for k in range(1, 7)]
    collar, needle = new("collar", ["ab7"]), new("needle", ["needle"])
    # Cio' che sta sotto quelli davanti. L'antenna lontana e le zampe continuano nere dentro il corpo.
    joint(ear_f, 45.5, 86, 4.4, (24, 24, 26))
    head.fill([(50, 79), (60, 72), (74, 70), (76, 80), (70, 92), (52, 92)], STEEL).fill([(52, 84), (60, 80), (72, 82), (72, 92), (52, 92)], PALE).stroke([(50, 80.4), (55, 76.6), (60.6, 73), (66, 71.4), (72, 71)], 4.4)
    joint(ff, 95, 129, 6.0, LEG_FAR, 3.0).fill(smooth_shape([(88, 126), (98, 118), (108, 122), (106, 134), (96, 138), (88, 136)]), INK)
    joint(hf, 118, 130, 7.0, INK, 2.0).fill(smooth_shape([(110, 120), (126, 116), (136, 138), (134, 150), (122, 150)]), INK)
    # Il torace: il collo sotto la testa, il petto sotto le zampe e sotto l'ala.
    joint(thorax, 98, 110, 11.0, NIGHT)
    thorax.fill([(98, 97), (128, 97), (127, 122), (112, 125), (98, 124)], BLUE).fill([(108, 98), (126, 98), (124, 110), (108, 112)], STEEL)
    thorax.stroke([(100, 96), (112, 95.6), (120, 96.4), (126, 101), (128, 106)], 3.6)
    thorax.stroke([(94, 126.6), (104, 127.6), (114, 126.6), (122, 124), (127.4, 119)], 4.0)
    joint(wing_f, 110, 99, 6.0, WING)
    wing_f.fill([(105, 90), (113, 90), (116, 99), (106, 101)], (190, 184, 230)).stroke([(103.4, 92), (104, 99)], 3.4)
    for part, (x, y, r) in zip(seg[:5], ((130, 113, 6.6), (150.5, 114.4, 11.0), (172, 115.6, 14.6), (187.4, 126.4, 16.4), (202.6, 145.6, 17.8))):
        joint(part, x, y, r, DARK)
    joint(seg[5], 207.4, 166.6, 16.6, DARK)
    seg[5].fill([(182, 191), (198, 190), (206, 198), (206, 211), (196, 215), (184, 205)], BAND)
    joint(collar, 187, 208, 8.0, BAND, 0.5).fill([(180, 201), (192, 203), (198, 214), (190, 220)], BAND)
    rig_wasp.carve(src, [(ear_n, EAR_NEAR), (fn, FN), (hn, HN), (ear_f, EAR_FAR), (ff, FF), (hf, HF)],
                   [(head, HEAD), (wing_n, WING_N), (thorax, THORAX), (needle, NEEDLE), (collar, COLLAR), *zip(seg, (S1, S2, S3, S4, S5, S6)), (wing_f, WING_F)], ink_max=0.13, wide=4.2)
    lids = [LID.paint(new("lid_near", ["lid_near"]), (112, 134, 182), BLUE, 3.4), LID_FAR.paint(new("lid_far", ["lid_far"]), (112, 134, 182), BLUE, 2.8, 0.4)]
    # Gli effetti: la falciata, il trapano attorno all'ago e la punta che parte.
    arc, *bolts, glint = (Part(f"show_{n}", [n], max(size * BLOCK, 0.34), INK).reach(outlined=False) for n, size in SIZES.items())
    rig_wasp.slash(rig_wasp.Small(arc, (114, 112), (36, 7), 0.0, SIZES["slash"]), (114, 112), 98, -20, -186, 27)
    for k, part in enumerate(bolts):
        rig_wasp_fencer.cone(rig_wasp.Small(part, (136, 128), CORNER, 0.0, SIZES["bolt1"]), (140, 128), (52, 128), 25, 0.5 * k, 0.9)
    rig_wasp_fencer.glint(rig_wasp.Small(glint, (128, 128), (62, 24), 0.0, SIZES["glint"]))
    drills = [rig_wasp_fencer.cone(new(f"show_drill{k + 1}", [f"drill{k + 1}"]), (188, 209), (122, 256), 23, 0.5 * k) for k in range(2)]
    parts = [glint, arc, hf, ff, ear_f, wing_f, seg[5], collar, needle, *drills, seg[4], seg[3], seg[2], seg[1], seg[0], thorax, wing_n, hn, fn, head, *lids, ear_n, *bolts]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    names = part.bones
    if len(names) == 2:
        w.chain(names, 5.0)


# I punti che possono toccare terra, ognuno col suo osso.
EDGE = [((129, 253), "needle"), ((92, 157), "ff2"), ((112, 159), "fn2"), ((155, 183), "hn2"), ((131, 177), "hf2"), ((56, 143), "head"), ((29, 104), "head"), ((103, 67), "head"), ((3, 80), "ear_far2"), ((35, 57), "ear_near2"),
        ((206, 210), "ab6"), ((184, 196), "ab6"), ((226, 172), "ab5"), ((190, 174), "ab5"), ((224, 142), "ab4"), ((184, 157), "ab4"), ((206, 120), "ab3"), ((172, 140), "ab3"), ((182, 101), "ab2"), ((166, 132), "ab2"), ((100, 127), "body")]


def clips():
    made = rig_wasp_fencer.clips(Float(BONES, hip=(126, 112), shoulder=(98, 112), middle=(118, 118)), BONES)
    off_ground(made, [b for b in BONES if b[0] not in SIZES], PICTURE, room=-3.0, extra=EDGE)
    rig_wasp_fencer.after(made, BONES, SIZES)
    for lid in (LID, LID_FAR):
        lid.settle(made)
    return open_eyes(made)
