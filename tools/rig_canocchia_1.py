"""Ricetta della canocchia, stadio 1: lunga e bassa, a piastre turchesi, due occhi ambra sugli steli e due claviette rosse ripiegate sotto il muso.
Ogni piastra e' un guscio rigido con la sua giuntura, e continua sotto quella davanti. Si sforna con python3 tools/rig_bake.py canocchia_1."""

import numpy as np

import rig_ant
import rig_bug
import rig_cut
import rig_dots
import rig_mantis
import rig_mantis_hatch
import rig_moves
from rig_core import Part, ellipse, smooth_shape, step
from rig_four import Four

NAME = "canocchia_1"
PICTURE = "canocchia_1"
BLOCK = 5.0 / 3.0
INK = (8, 14, 22)
INK_MAX = 0.22
SPUR = 9.0
TIDY = True
CRUMBS = 5
BLUE, MID, DEEP, NIGHT = (76, 178, 214), (52, 112, 142), (28, 82, 106), (12, 44, 60)
MINT, CREAM, SHADE, CORAL = (94, 236, 200), (244, 230, 190), (162, 152, 136), (255, 104, 84)
ROLES = rig_bug.ROLES

BONES = [
    ("body", None, (142, 212), (142, 176)),
    ("waist", "body", (138, 196), (118, 180)),
    ("chest", "waist", (120, 190), (80, 176)),
    ("hips", "body", (158, 192), (184, 182)),
    ("tail1", "hips", (184, 190), (208, 184)),
    ("tail2", "tail1", (206, 188), (220, 196)),
    ("tail3", "tail2", (216, 198), (224, 208)),
    ("tail4", "tail3", (222, 210), (252, 216)),
    ("head", "chest", (84, 162), (52, 112)),
    ("eye_near", "head", (66, 102), (65, 88)), ("ball_near", "eye_near", (65, 88), (80, 79)),
    ("eye_far", "head", (45, 102), (44, 87)), ("ball_far", "eye_far", (44, 87), (28, 76)),
    ("lid_near", "ball_near", (80, 66), (80, 92)), ("lid_far", "ball_far", (29, 64), (29, 89)),
    ("ear_near", "head", (70, 113), (92, 122)), ("ear_near2", "ear_near", (92, 122), (115, 151)),
    ("ear_far", "head", (29, 114), (15, 126)), ("ear_far2", "ear_far", (15, 126), (5, 151)),
    ("arm_near", "chest", (95, 166), (79, 142)), ("club_near", "arm_near", (79, 143), (86, 201)),
    ("arm_far", "chest", (43, 166), (24, 140)), ("club_far", "arm_far", (23, 142), (30, 197)),
    ("show_near1", "club_near", (84, 196), (84, 210)), ("show_near2", "club_near", (84, 196), (84, 212)), ("show_near3", "club_near", (84, 196), (84, 216)),
    ("show_far1", "club_far", (27, 193), (27, 207)), ("show_far2", "club_far", (27, 193), (27, 209)), ("show_far3", "club_far", (27, 193), (27, 213)),
    ("fn1", "waist", (124, 213), (131, 231)), ("fn2", "fn1", (131, 231), (139, 246)), ("fn3", "fn2", (139, 246), (144, 252)),
    ("mn1", "body", (151, 212), (157, 226)), ("mn2", "mn1", (157, 226), (164, 238)), ("mn3", "mn2", (164, 238), (168, 243)),
    ("hn1", "hips", (172, 207), (177, 220)), ("hn2", "hn1", (177, 220), (184, 231)), ("hn3", "hn2", (184, 231), (188, 236)),
    ("hf1", "tail1", (189, 205), (195, 215)), ("hf2", "hf1", (195, 215), (203, 224)), ("hf3", "hf2", (203, 224), (208, 229)),
    ("ff1", "chest", (66, 212), (59, 224)), ("ff2", "ff1", (59, 224), (51, 233)), ("ff3", "ff2", (51, 233), (44, 237)),
]
LEGS = [("fn1", "fn2", "fn3", 1), ("mn1", "mn2", "mn3", 1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1), ("ff1", "ff2", "ff3", -1)]
LOOSE = [("ear_near", 0.25, 150.0, 10.0), ("ear_near2", 0.42, 120.0, 9.0), ("ear_far", 0.25, 150.0, 10.0), ("ear_far2", 0.42, 120.0, 9.0),
         ("ball_near", 0.16, 260.0, 10.0), ("ball_far", 0.16, 240.0, 10.0), ("tail4", 0.12, 170.0, 11.0)]

EYE_NEAR = [(60, 100), (60, 84), (61, 76), (66, 68), (72, 65), (84, 65), (92, 70), (94, 78), (93, 86), (86, 94), (74, 97), (74, 101), (68, 102.5), (62, 102)]
EYE_FAR = [(38, 102), (38, 92), (24, 91), (17, 82), (16, 74), (22, 64), (32, 61), (40, 64), (47, 73), (50, 84), (52, 96), (50, 101), (44, 102.5)]
EAR_NEAR = [(66, 108), (76, 108), (90, 113.5), (100, 122), (106, 134), (111, 142), (117, 150), (116, 153.4), (110, 152), (100, 143), (93, 133), (86, 124), (76, 119.4), (66, 118.5)]
EAR_FAR = [(1, 156), (1, 142), (9, 128), (17, 117), (24, 109), (30, 110), (31, 119), (24, 121), (18, 128), (14, 135), (8, 145), (8, 156)]
CLUB_NEAR = [(64, 160), (66, 142), (72, 137.6), (83, 137.6), (87.4, 143), (87.6, 151), (90, 157), (93.4, 164), (93.4, 173), (88.6, 180), (89.6, 190), (91, 201), (88, 204.5), (80, 203), (72, 192), (65, 180), (63.4, 168)]
ARM_NEAR = [(71, 137), (76, 132), (84, 132.5), (92, 140), (98, 149), (100, 163), (98, 169), (92, 168), (90, 160), (88, 148), (84, 138)]
CLUB_FAR = [(6, 164), (9, 152), (12, 142), (18, 136), (26, 136), (30, 142), (31, 148), (29, 156), (31, 166), (32.4, 172), (30.4, 178), (31, 186), (33, 197), (30, 201), (24, 200), (12, 188), (7, 176)]
ARM_FAR = [(24, 135), (30, 131.5), (38, 136), (44, 146), (45, 152), (43, 160), (39, 166), (34, 167.6), (31.4, 164), (30, 156), (31.6, 146), (28, 138)]
S1 = [(100, 147), (106, 149), (113, 154), (120, 152.5), (122, 166), (119.6, 186), (116, 192.4), (106, 192), (100, 180), (99, 164)]
S2 = [(106, 193), (117, 191), (120, 178), (122, 164), (117, 145), (126, 148), (132, 160), (137.6, 176), (136, 188), (131, 197), (128.6, 212), (108, 213), (105, 203)]
S3 = [(121, 145), (140, 145), (150, 156), (158, 167), (160, 182), (155, 195), (153, 210), (134, 211), (129, 202), (134, 194), (137.6, 180), (134, 162)]
S4 = [(134, 145), (144, 139), (154, 134), (166, 134), (174, 142), (184, 156), (189.6, 164), (189.4, 180), (180, 188), (178, 201), (158, 202), (153.6, 196), (159.6, 182), (157, 167), (146, 152)]
S5 = [(172, 143), (176, 140), (190, 140), (200, 146), (206, 157), (210.6, 172), (210, 183), (201, 190), (200, 202), (184, 202.4), (178.4, 198), (180, 188), (189, 180), (189, 164)]
S6 = [(204, 153), (214, 158), (222, 168), (224.6, 181), (220.6, 190), (215, 196), (214, 206), (208, 205), (201, 199), (201, 190), (210, 183), (210.6, 170)]
BASE = [(203, 208), (208, 203), (214, 199), (216, 192), (221, 184), (226, 180), (232, 192), (238, 202), (234, 204.4), (221, 202), (219, 210), (213, 219), (206, 218)]
FAN = [(209, 219), (213, 210), (219, 208), (220, 201.4), (238, 202), (250, 212), (256, 218), (252, 230), (236, 232), (218, 231), (209, 225)]
FN = [(112, 223), (113, 212), (132, 212), (134, 222), (140, 230), (147, 246), (147, 256), (138, 256), (128, 244), (122, 236), (115, 227)]
MN = [(140, 220), (141, 209), (159, 209), (161, 217), (162, 224), (165, 230), (171, 240), (171, 247), (160, 246), (148, 236), (142, 229)]
HN = [(165, 214), (166, 200), (180, 200), (181.6, 212), (183, 220), (188, 230), (192, 233), (192, 239), (182, 239), (170, 228), (165, 220)]
HF = [(183.6, 208), (184, 202), (199, 202), (202, 212), (206, 220), (210, 226), (210, 232), (200, 232), (190, 225), (184, 218)]
FF = [(50, 212), (56, 210), (62, 217), (66, 224), (78, 226), (72, 231), (58, 238), (42, 242), (41, 233), (49, 226), (52, 218)]
BELLY = [(32, 168), (33, 182), (41, 181), (41, 168), (40, 146), (48, 137), (52, 136), (64, 136), (68, 142), (100, 160), (106, 192), (108, 212), (118, 215), (114, 222), (124, 236), (122, 242), (100, 243), (84, 238), (72, 229), (62, 217), (56, 211), (46, 210), (34, 200), (33, 182), (40, 172)]


def build_parts(src):
    rig_mantis.lift_shade(src, INK_MAX)
    # Gli angolini di ventre rimasti in cima alle zampe e in fondo alle piastre.
    warm = lambda c: c[..., 0] > 0.72 * c[..., 2]
    for spot in ([(110, 211), (134, 211), (134, 224), (142, 230), (120, 232), (110, 224)], [(139, 208), (161, 208), (163, 226), (150, 232), (139, 228)], [(164.6, 199), (180, 199), (182, 214), (172, 226), (164.6, 222)], [(183, 200), (199, 200), (203, 214), (190, 220), (183, 218)]):
        rig_cut.repaint(src, spot, (18, 62, 82), lambda c: warm(c) & (c.max(-1) > 0.25))
    for spot in (S2, S3, S4, S5):
        rig_cut.repaint(src, spot, DEEP, lambda c: (c[..., 0] > c[..., 1] * 0.98) & (c.max(-1) > 0.25) & (c.max(-1) < 0.75))
    rig_cut.repaint(src, [(33.2, 158), (42, 158), (42, 184), (33.2, 184)], DEEP, lambda c: (c[..., 0] > 0.4) & (c[..., 1] < 0.42))
    whole = src.copy()
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(shade=0.95, line=3.4)
    leg = lambda name: new(name, [f"{name}{k}" for k in (1, 2, 3)])
    ff, fn, mn, hn, hf = (leg(n) for n in ("ff", "fn", "mn", "hn", "hf"))
    ear_far, ear_near = new("ear_far", ["ear_far", "ear_far2"]), new("ear_near", ["ear_near", "ear_near2"])
    under = new("under", ["chest", "waist", "body", "hips", "tail1", "tail2"])
    fan, base = new("fan", ["tail4"]), new("base", ["tail3"])
    s6, s5, s4, s3, s2, s1 = (new(n, [b]) for n, b in (("s6", "tail2"), ("s5", "tail1"), ("s4", "hips"), ("s3", "body"), ("s2", "waist"), ("s1", "chest")))
    belly = new("belly", ["head", "chest", "waist"])
    head = new("head", ["head"])
    arm_far, club_far, arm_near, club_near = new("arm_far", ["arm_far"]), new("club_far", ["club_far"]), new("arm_near", ["arm_near"]), new("club_near", ["club_near"])
    eye_far, eye_near = new("eye_far", ["eye_far", "ball_far"]), new("eye_near", ["eye_near", "ball_near"])
    for part in (arm_near, belly, head, fn, mn, hn, hf, ff, s2, s3, s4, s5, s6, base):       # dentro la figura le righe sono blu scuro, non nere
        part.ink = (13, 38, 56)
    under.ink = (24, 58, 78)       # si piega con la schiena: una riga nera farebbe dei ghirigori
    # Le piastre continuano sotto quella davanti.
    s2.under = rig_mantis.fanned(whole, S2, (120, 190))
    s3.under = rig_mantis.fanned(whole, S3, (138, 196))
    s4.under = rig_mantis.fanned(whole, S4, (158, 192))
    s5.under = rig_mantis.fanned(whole, S5, (184, 190))
    s6.under = rig_mantis.fanned(whole, S6, (206, 188))
    base.under = rig_mantis.fanned(whole, BASE, (216, 198))
    fan.fill(smooth_shape([(214, 208), (218, 198), (228, 197), (238, 204), (234, 214), (220, 216)]), MID, 3.4)
    # Il ventre segue tutto il corpo, dietro le piastre e le zampe.
    under.fill(smooth_shape([(96, 214), (100, 186), (130, 180), (160, 180), (190, 180), (208, 186), (214, 200), (212, 214), (196, 219), (166, 221), (140, 226), (112, 230)]), DEEP)
    under.fill([(104, 206), (132, 206), (160, 199), (184, 198), (204, 198), (210, 214), (180, 219), (150, 222), (116, 228)], (92, 78, 100))
    # Le zampe, su per l'anca.
    for part, hip in ((fn, (123, 209)), (mn, (150, 208)), (hn, (171, 203)), (hf, (190, 202))):
        x, y = hip
        part.fill(smooth_shape([(x - 9, y + 8), (x - 7, y - 4), (x + 2, y - 8), (x + 10, y - 3), (x + 12, y + 9), (x + 2, y + 14)]), DEEP, 3.4)
    ff.fill(smooth_shape([(52, 216), (57, 205), (66, 201), (75, 206), (79, 218), (76, 226), (64, 227)]), DEEP, 3.4)
    # Il petto dietro le clave, e la faccia dietro l'antenna e gli steli.
    belly.fill(smooth_shape([(44, 150), (50, 130), (66, 120), (84, 128), (98, 150), (106, 178), (108, 206), (100, 214), (74, 214), (52, 200), (42, 180)]), SHADE)
    belly.fill(smooth_shape([(46, 166), (62, 159), (80, 163), (92, 172), (94, 190), (88, 206), (70, 208), (52, 198), (44, 182)]), CREAM)
    for seam in ([(63, 158), (76, 162), (88, 158), (102, 158)], [(60, 182), (72, 184), (84, 180), (96, 184)], [(78, 201), (88, 198), (98, 202)]):
        belly.stroke(seam, 2.0, (78, 82, 98))
    belly.fill(smooth_shape([(50, 146), (41, 144), (35, 158), (33, 176), (36, 194), (48, 206), (54, 180)]), DEEP)
    head.fill(smooth_shape([(30, 112), (40, 100), (56, 95), (72, 99), (88, 108), (102, 124), (112, 142), (116, 154), (104, 158), (98, 172), (84, 166), (66, 136), (46, 134), (32, 140), (28, 126)]), NIGHT, 3.4)
    head.fill(smooth_shape([(32, 111), (42, 101), (56, 97), (72, 101), (80, 110), (70, 119), (50, 120), (36, 116)]), BLUE)
    head.fill([(70, 108), (84, 112), (100, 126), (109, 146), (100, 146), (90, 132), (72, 122)], MID)
    # Le braccia: la spalla tonda, e sotto la clava il gomito.
    arm_near.fill(smooth_shape([(72, 146), (70, 136), (78, 131), (88, 137), (97, 150), (101, 164), (97, 172), (89, 170), (84, 158)]), MID, 3.4)
    arm_far.fill(smooth_shape([(16, 146), (17, 137), (26, 132), (35, 136), (43, 148), (46, 158), (43, 168), (35, 169), (29, 158)]), MID, 3.4)
    rig_cut.share(src, [(eye_near, EYE_NEAR), (eye_far, EYE_FAR), (club_near, CLUB_NEAR), (ear_near, EAR_NEAR), (arm_near, ARM_NEAR), (club_far, CLUB_FAR), (arm_far, ARM_FAR), (s1, S1), (s2, S2), (s3, S3), (s4, S4), (s5, S5), (s6, S6),
                        (base, BASE), (fan, FAN), (fn, FN), (mn, MN), (hn, HN), (hf, HF), (belly, BELLY), (ff, FF), (ear_far, EAR_FAR), (under, UNDER), (head, None)],
                  ink_max=INK_MAX, wide=3.6, crumb=8.0, even=0.8, lines={"ear_near": 2.4})
    rig_mantis.hand_over(head, eye_near, [(57, 92), (76, 92), (76, 99.6), (57, 99.6)])
    rig_mantis.hand_over(head, eye_far, [(36, 92), (54.5, 92), (54.5, 99.6), (36, 99.6)])
    rig_mantis.hand_over(head, club_far, [(17, 130), (24, 130), (24, 138), (17, 138)])
    rig_mantis.hand_over(head, belly, [(28, 158), (43, 158), (43, 185), (28, 185)])      # un pezzetto di petto sotto il braccio lontano, che il taglio dava alla testa
    for part in (club_near, club_far, arm_near, arm_far):
        rig_mantis.clean_rim(src, part, INK_MAX)
    for part in (mn, hn, hf):       # le zampe di dietro, raccolte, finiscono in mezzo alla figura: anche la loro riga e' blu scuro, se no fa una macchia nera
        ink = (part.real[..., 3] > 0.5) & (part.real[..., :3].max(-1) < 0.2)
        part.real[ink, :3] = src[ink, :3] = np.array(part.ink) / 255.0
    parts = [ff, ear_far, under, fan, base, s6, hf, hn, mn, belly, head, fn, s5, s4, s3, s2, s1, arm_far, club_far, arm_near, ear_near, club_near, eye_far, eye_near]
    # Le palpebre: il guscio blu scende sull'occhio e finisce in una riga dritta.
    for name, (x, y, wide, tall), tilt in (("lid_near", (80, 79.4, 11.6, 12.4), 0.6), ("lid_far", (28.6, 76, 9.6, 12.4), -0.6)):
        lid = new(name, [name])
        lid.fill(ellipse(x, y, wide, tall), MID)
        lid.fill(ellipse(x, y - 2.0, wide, tall - 2.4), BLUE)
        lid.stroke([(x - 0.86 * wide, y + 2.6 - tilt), (x, y + 3.4), (x + 0.86 * wide, y + 2.6 + tilt)], 2.6)
        parts.append(lid)
    # La bolla davanti alla clava: nasce, si gonfia, scoppia.
    for side, (x, y) in (("near", (84, 196)), ("far", (27, 193))):
        parts += rig_mantis.bubble(new, f"show_{side}", x, y, 8.0, 13.0)
    rig_dots.sweep(src, parts)
    return parts


UNDER = [(104, 212), (112, 196), (206, 190), (212, 206), (216, 222), (120, 240), (110, 226)]
HEAD = [(28, 108), (40, 99), (60, 98), (76, 100), (92, 107), (106, 122), (116, 142), (122, 148), (118, 153), (112, 153), (101, 147), (99, 164), (92, 168), (70, 136), (50, 137), (44, 160), (32, 150), (28, 136)]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "under":
        w.chain(["waist", "body", "hips", "tail1", "tail2"], 5.0)
    elif part.name == "belly":
        up, back = step(168, 142, y), step(98, 124, x)
        w.put("head", up).put("waist", (1 - up) * back).put("chest", (1 - up) * (1 - back))
    elif part.name.startswith("eye"):
        top = step(94, 84, y)
        w.put(part.bones[1], top).put(part.bones[0], 1 - top)
    elif part.name.startswith("ear"):
        w.chain(part.bones, 5.0)
    else:
        w.leg(part.bones, -4.0, 2.0)


# I bordi di ogni guscio: servono a sapere dove poggia quando rotola o sviene.
HULL = {"chest": S1 + BELLY[-16:], "waist": S2, "body": S3, "hips": S4, "tail1": S5, "tail2": S6, "tail3": BASE, "tail4": FAN, "head": HEAD,
        "club_near": CLUB_NEAR, "club_far": CLUB_FAR, "ball_near": EYE_NEAR[2:9], "ball_far": EYE_FAR[2:9]}
HANGS = {"ff": "chest", "fn": "waist", "mn": "body", "hn": "hips", "hf": "tail1"}


def clips():
    return rig_moves.softly(rig_mantis_hatch.clips(Four(BONES, down=18.0, middle=(140, 184), whip=[0.25, 0.25, 0.25, 0.25]), rig_ant.Shell(BONES), HULL, HANGS), BONES, teme=0.55)
