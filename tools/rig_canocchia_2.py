"""Ricetta della canocchia, stadio 2: ritta sulla coda come un pugile, il ventre color crema a fasce, due guantoni rossi alzati accanto al muso.
Il busto si piega in quattro punti; le piastre della schiena, i guantoni e la coda sono gusci rigidi. Si sforna con python3 tools/rig_bake.py canocchia_2."""

import numpy as np

import rig_ant
import rig_bug
import rig_cut
import rig_dots
import rig_mantis
import rig_mantis_boxer
import rig_moves
from rig_core import Part, ellipse, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "canocchia_2"
PICTURE = "canocchia_2"
BLOCK = 5.0 / 3.0
INK = (38, 12, 22)
INK_MAX = 0.24
SPUR = 9.0
TIDY = True
CRUMBS = 5
SEAM = (30, 40, 66)
BLUE, TEAL, NAVY, NIGHT = (42, 138, 202), (48, 226, 218), (30, 62, 84), (30, 32, 48)
TAN, CREAM, SAND, GREY = (170, 148, 122), (250, 244, 220), (228, 214, 162), (118, 104, 108)
FLANK = (32, 76, 104)
RED, CORAL, WINE = (200, 48, 54), (255, 92, 72), (150, 46, 52)
ROLES = rig_bug.ROLES

BONES = [
    ("body", None, (124, 232), (120, 208)),
    ("waist", "body", (112, 206), (110, 180)),
    ("ribs", "waist", (113, 178), (120, 154)),
    ("chest", "ribs", (124, 152), (134, 108)),
    ("head", "chest", (118, 96), (115, 58)),
    ("eye_near", "head", (119, 49), (117, 24)), ("ball_near", "eye_near", (117, 23), (118, 12)),
    ("eye_far", "head", (110, 52), (98, 28)), ("ball_far", "eye_far", (97, 27), (90, 18)),
    ("lid_near", "ball_near", (118, 2), (118, 22)), ("lid_far", "ball_far", (90, 8), (90, 28)),
    ("ear_near", "head", (124, 60), (143, 38)), ("ear_far", "head", (106, 63), (78, 50)),
    ("barb_far", "head", (108, 70), (95, 86)),
    ("arm_near", "chest", (157, 111), (174, 116)), ("club_near", "arm_near", (172, 114), (142, 66)),
    ("arm_far", "chest", (120, 104), (102, 128)), ("club_far", "arm_far", (101, 129), (80, 78)),
    ("show_near1", "club_near", (138, 66), (138, 52)), ("show_near2", "club_near", (138, 66), (138, 50)), ("show_near3", "club_near", (138, 66), (138, 44)),
    ("show_far1", "club_far", (74, 84), (74, 70)), ("show_far2", "club_far", (74, 84), (74, 68)), ("show_far3", "club_far", (74, 84), (74, 62)),
    ("fin_a", "ribs", (99, 159), (81, 170)), ("fin_b", "waist", (91, 183), (77, 199)), ("fin_c", "body", (91, 209), (86, 226)),
    ("fin_d", "ribs", (133, 158), (117, 171)), ("fin_e", "waist", (127, 189), (118, 205)), ("fin_f", "body", (128, 211), (127, 232)),
    ("tail1", "body", (138, 222), (156, 218)), ("tail2", "tail1", (155, 222), (172, 222)), ("tail3", "tail2", (170, 222), (180, 208)), ("tail4", "tail3", (174, 208), (182, 184)),
    ("fn1", "body", (148, 226), (155, 236)), ("fn2", "fn1", (155, 236), (163, 243)), ("fn3", "fn2", (163, 243), (153, 251)),
    ("ff1", "body", (101, 216), (97, 227)), ("ff2", "ff1", (97, 227), (95, 237)), ("ff3", "ff2", (95, 237), (83, 242)),
    ("hn1", "tail1", (166, 226), (175, 232)), ("hn2", "hn1", (175, 232), (182, 235)), ("hn3", "hn2", (182, 235), (184, 242)),
]
LEGS = [("fn1", "fn2", "fn3", 1), ("ff1", "ff2", "ff3", 1), ("hn1", "hn2", "hn3", 1)]
LOOSE = [("ear_near", 0.35, 150.0, 9.0), ("ear_far", 0.35, 140.0, 9.0), ("barb_far", 0.4, 120.0, 9.0),
         ("ball_near", 0.16, 260.0, 10.0), ("ball_far", 0.16, 240.0, 10.0), ("tail4", 0.12, 170.0, 11.0),
         ("fin_a", 0.3, 150.0, 9.0), ("fin_b", 0.3, 140.0, 9.0), ("fin_d", 0.3, 160.0, 9.0), ("fin_e", 0.3, 150.0, 9.0)]

EYE_NEAR = [(111, 50), (112, 34), (110, 24), (104, 18), (104, 8), (112, 0), (126, 0), (132, 10), (131, 20), (124, 26), (122, 34), (126, 47), (122, 50)]
EYE_FAR = [(76, 26), (76, 10), (86, 5), (99, 7), (104, 18), (106, 30), (110, 40), (113, 49), (112, 53), (106, 52), (100, 44), (94, 34), (84, 31)]
EAR_NEAR = [(124, 53), (130, 43.6), (136, 36), (146, 34), (146, 43), (138, 48), (132.6, 54), (128, 58), (125, 62), (121, 64), (121, 59)]
EAR_FAR = [(73, 45), (84, 47), (92, 58), (106, 60.6), (106, 65), (100, 67), (86, 67), (76, 58)]
BARB_NEAR = [(127, 65.6), (131.6, 65.6), (141.4, 75), (141.4, 80), (138, 79.6), (129, 71)]
FOLD = [(127.6, 67.6), (129, 67), (135, 71.4), (140.4, 77), (142, 80), (140.6, 80.4), (138, 77), (133, 72.4)]
BARB_FAR = [(110, 70), (110, 75.4), (103, 81), (98.4, 84), (97.6, 90), (95, 90), (95, 79), (102, 72)]
HEAD = [(108, 48), (128, 46), (132, 50), (132, 60), (128, 66), (126, 70), (124.6, 88), (117, 96), (113, 106), (106, 106), (110, 90), (109, 74), (100, 72), (100, 60), (108, 58)]
CLUB_NEAR = [(132, 49), (144, 47), (160, 56), (176, 70), (188, 90), (188, 108), (184, 124), (168, 124), (163, 113.4), (150, 106), (134, 105), (124, 94), (122.6, 78), (126, 69), (128, 61)]
STRAP = [(148, 102), (155, 102), (162, 113), (162, 122), (158, 131), (150, 131)]
CLUB_FAR = [(54, 90), (62, 78), (74, 72), (90, 74), (100, 78), (106, 73), (110, 74), (110, 100), (105, 104), (104.6, 120), (110, 128), (110, 138), (88, 139), (72, 126), (56, 110)]
ARM_FAR = [(104.6, 106), (110, 103.4), (120, 104.4), (124, 110), (122, 119), (114, 127), (108.4, 129), (104.6, 120)]
P4 = [(152, 127), (164, 127), (166, 150), (156, 151), (142, 149.6), (139, 143)]
P3 = [(134.4, 152), (138, 149), (156, 149.4), (156, 162), (150, 170.6), (134, 171), (130, 172), (131, 163), (133.6, 158)]
P2 = [(125, 174), (132, 171.6), (147, 170), (147.4, 186), (142, 192), (134, 199), (127, 197), (128, 188), (125, 186)]
P1 = [(124, 199), (132, 198.4), (142, 189), (147.6, 192), (149, 202), (140, 209), (134, 220), (131, 219), (130, 209), (125, 208)]
T1 = [(131, 222), (134, 214), (142, 206), (148, 200), (155, 208), (155.4, 228), (150, 230), (142, 231), (132, 226)]
T2 = [(155, 208), (166, 208), (171.4, 219), (171.4, 229), (158, 237), (155, 230)]
T3 = [(164, 210), (169, 204), (178, 206), (183, 214), (187, 218), (186, 232), (170, 228.6), (171, 218)]
FAN = [(161, 212), (160, 196), (170, 180), (184, 179), (194, 192), (201, 202), (199, 214), (190, 220), (184, 218), (182, 209), (174, 204), (168, 204)]
FN = [(144, 229), (155, 229), (160, 236), (166, 238), (175, 246), (174, 255), (151, 255), (151, 246), (155, 240), (146, 236)]
FF = [(80, 246), (80, 240), (91, 235), (92, 222), (97, 219), (102, 228), (101, 234), (104, 238), (104, 245)]
HN = [(166, 228.6), (180, 229), (192, 232), (192, 244), (176, 244), (174, 239), (164, 238)]
FIN_A = [(78, 174), (78, 164), (88, 155), (98, 154), (98.6, 162), (91, 167), (84, 173)]
FIN_B = [(73, 203), (73, 190), (84, 180), (90, 176), (90.6, 192), (83, 195), (80, 203)]
FIN_C = [(81, 216), (85, 202), (90, 201), (94, 210), (93, 218), (90.6, 230), (81, 230)]
FIN_D = [(115.6, 174.4), (115.6, 168), (119, 163), (124, 159.6), (128, 155.6), (131, 152.8), (135, 155), (134, 164), (130, 168), (126, 171.8)]
FIN_E = [(115.8, 207.4), (115.8, 197.6), (118, 193), (121, 188.4), (126, 186), (129, 188), (129, 193), (126, 200), (120, 203), (119.6, 207.4)]
FIN_F = [(121.8, 226), (123.6, 214), (126.6, 208.6), (132, 208.6), (132, 222), (131, 233.8), (125, 233.8), (122, 230)]


def build_parts(src):
    # Un pezzetto dello sfondo di partenza rimasto fra la zampa e la pinnetta; e il rosso del guantone attorno ai baffi.
    rig_cut.repaint(src, [(88, 214), (98, 214), (98, 229), (88, 229)], NAVY, lambda c: (c.min(-1) > 0.55))
    # Il baffo corto vicino e' disegnato sopra il guantone: li' si rifa' il guantone, con la sua piega, se no resta appeso al pugno.
    for spot, color in ((BARB_NEAR, CORAL), (FOLD, WINE)):
        src[..., :3] = np.where((poly_mask(spot) > 0.5)[..., None], np.array(color) / 255.0, src[..., :3])
    # Il fianco in ombra dietro il petto e' scuro quasi come una riga: un filo piu' chiaro, cosi' resta col ventre.
    rig_cut.repaint(src, STRAP, FLANK, lambda c: (c[..., 2] > 0.3) & (c[..., 0] < 0.16) & (c[..., 1] < 0.32))
    whole = src.copy()
    for spot in (BARB_FAR,):
        rig_cut.repaint(src, spot, INK, lambda c: (c[..., 0] > 0.5) & (c[..., 1] < 0.4))
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(shade=0.95, line=3.0)
    leg = lambda name: new(name, [f"{name}{k}" for k in (1, 2, 3)])
    ff, fn, hn = leg("ff"), leg("fn"), leg("hn")
    fin = {k: new(f"fin_{k}", [f"fin_{k}"]) for k in "abcdef"}
    fan, t3, t2, t1 = new("fan", ["tail4"]), new("t3", ["tail3"]), new("t2", ["tail2"]), new("t1", ["tail1"])
    p4, p3, p2, p1 = new("p4", ["chest"]), new("p3", ["ribs"]), new("p2", ["waist"]), new("p1", ["body"])
    belly = new("belly", ["body", "waist", "ribs", "chest"])
    head = new("head", ["head", "chest"])
    arm_far, club_far, arm_near, club_near = new("arm_far", ["arm_far"]), new("club_far", ["club_far"]), new("arm_near", ["arm_near"]), new("club_near", ["club_near"])
    eye_far, eye_near = new("eye_far", ["eye_far", "ball_far"]), new("eye_near", ["eye_near", "ball_near"])
    ear_far, ear_near, barb_far = (new(n, [n]) for n in ("ear_far", "ear_near", "barb_far"))
    for part in (p1, p2, p3, p4, t1, t2, t3, arm_near, arm_far, head, hn, fn):
        part.ink = SEAM
    # Le piastre continuano in su, sotto quella di sopra; la coda verso il corpo.
    for part, shape, far, down in ((p2, P2, 1, -11), (p1, P1, -1, -11), (t2, T2, -11, 0), (t3, T3, -9, 6)):
        part.under = rig_mantis.slid(whole, shape, far, down)
    p3.fill(smooth_shape([(132, 170), (133, 156), (138, 143), (148, 138), (158, 142), (157, 156), (150, 169)]), BLUE, 3.0)
    p4.fill(smooth_shape([(142, 148), (138, 134), (142, 120), (152, 116), (162, 122), (165, 136), (163, 149)]), BLUE, 3.0)
    fan.fill(smooth_shape([(164, 210), (166, 199), (176, 198), (186, 204), (184, 214), (174, 220)]), NAVY, 3.0)
    # Il collo scende dietro il petto; il petto sale dietro i guantoni.
    head.fill(smooth_shape([(108, 58), (113, 50), (122, 49), (127, 56), (126, 72), (125, 92), (127, 112), (118, 120), (109, 112), (110, 90), (110, 74)]), NIGHT, 3.0)
    head.fill(smooth_shape([(110, 56), (118, 49), (126, 55), (124, 67), (112, 68)]), (30, 96, 112))
    belly.fill(smooth_shape([(121, 106), (122, 96), (130, 88), (144, 88), (156, 97), (161, 112), (161, 132), (150, 148), (128, 146), (128, 124)]), NAVY, 3.0)
    belly.fill(smooth_shape([(123, 106), (125, 95), (134, 92), (145, 98), (152, 112), (150, 130), (138, 142), (128, 138), (128, 120)]), TAN)
    belly.fill(smooth_shape([(120, 104), (125, 94), (134, 93), (138, 100), (130, 106)]), GREY)
    belly.stroke([(134, 106), (136, 124), (132, 140)], 2.0, GREY)
    # Dietro le piastre la schiena continua col ventre.
    belly.fill(smooth_shape([(118, 142), (140, 134), (156, 140), (152, 158), (146, 172), (143, 190), (145, 206), (150, 222), (146, 240), (120, 242), (104, 226), (112, 200), (116, 170)]), NAVY)
    belly.fill(smooth_shape([(98, 158), (110, 146), (128, 148), (132, 160), (128, 180), (126, 200), (128, 226), (120, 238), (104, 228), (94, 208), (92, 184)]), CREAM)
    belly.fill(smooth_shape([(98, 214), (110, 208), (126, 208), (132, 222), (126, 236), (110, 234)]), TAN)
    for limb, (x, y) in (("a", (97, 159)), ("b", (90, 184)), ("c", (90, 210)), ("d", (133, 159)), ("e", (127, 190)), ("f", (129, 212))):
        fin[limb].fill(ellipse(x, y, 4.6, 4.6), BLUE if limb in "def" else NAVY, 2.4)
    for part, hip in ((fn, (149, 226)), (hn, (169, 226))):
        part.fill(ellipse(hip[0], hip[1], 8.5, 8.5), BLUE, 3.0)
    fn.fill([(146, 226), (158, 227), (167, 240), (160, 246), (152, 237)], BLUE)
    ff.fill(ellipse(100, 218, 7.5, 9.0), NAVY, 3.0)
    # Le braccia: la spalla tonda e il gomito sotto il guantone.
    arm_near.fill(smooth_shape([(147, 118), (147, 111), (153, 106), (166, 106), (179, 109), (183, 117), (178, 125), (168, 124), (160, 121), (152, 122)]), BLUE, 3.0)
    arm_far.fill(smooth_shape([(98, 136), (95, 127), (102, 117), (112, 104), (121, 99), (127, 106), (124, 117), (114, 127), (106, 136)]), BLUE, 3.0)
    club_far.fill([(92, 80), (100, 72), (110, 70), (110, 84), (98, 92), (92, 94)], WINE)
    head.fill([(121, 58), (126, 58), (126, 66), (121, 66)], NAVY)
    head.fill(ellipse(103, 63.4, 6.0, 3.6), (36, 118, 140))      # la radice del baffo lontano: se si piega non resta staccato dal muso
    head.fill(ellipse(110, 51, 3.6, 5.0), (30, 96, 112))         # e quella dell'occhio lontano
    rig_cut.share(src, [(eye_near, EYE_NEAR), (eye_far, EYE_FAR), (ear_near, EAR_NEAR), (ear_far, EAR_FAR), (barb_far, BARB_FAR), (club_near, CLUB_NEAR), (club_far, CLUB_FAR), (arm_far, ARM_FAR),
                        (fin["d"], FIN_D), (fin["e"], FIN_E), (fin["f"], FIN_F), (t1, T1), (p4, P4), (p3, P3), (p2, P2), (p1, P1), (t2, T2), (t3, T3), (fan, FAN), (fn, FN), (hn, HN), (ff, FF),
                        (fin["a"], FIN_A), (fin["b"], FIN_B), (fin["c"], FIN_C), (head, HEAD), (belly, None)],
                  ink_max=INK_MAX, wide=3.6, crumb=8.0, even=0.8)
    rig_mantis.hand_over(belly, hn, [(160, 233), (172, 233), (172, 243), (160, 243)])
    for part in (club_near, club_far, arm_far, fin["d"], fin["e"], fin["f"]):
        rig_mantis.clean_rim(src, part, INK_MAX)
    parts = [fin["a"], fin["b"], fin["c"], ff, fan, t3, t2, hn, head, belly, p1, p2, p3, arm_near, p4, t1, fn, fin["f"], fin["e"], fin["d"], arm_far, club_far, barb_far, ear_far, eye_far, eye_near, club_near, ear_near]
    for name, (x, y, wide, tall), tilt in (("lid_near", (118.4, 12, 11.6, 11.4), 0.3), ("lid_far", (89.6, 18.4, 10.6, 10.8), -0.4)):
        lid = new(name, [name])
        lid.fill(ellipse(x, y, wide, tall), NAVY)
        lid.fill(ellipse(x, y - 1.6, wide, tall - 2.0), BLUE)
        lid.stroke([(x - 0.84 * wide, y + 2.4 - tilt), (x, y + 3.2), (x + 0.84 * wide, y + 2.4 + tilt)], 2.6)
        parts.insert(parts.index(club_near), lid)
    for side, (x, y) in (("near", (138, 66)), ("far", (74, 84))):
        parts += rig_mantis.bubble(new, f"show_{side}", x, y, 9.0, 15.0)
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "belly":
        a, b, c = step(214, 199, y), step(186, 171, y), step(160, 145, y)
        w.put("chest", c).put("ribs", b * (1 - c)).put("waist", a * (1 - b)).put("body", 1 - a)
    elif part.name == "head":
        up = step(104, 82, y)
        w.put("head", up).put("chest", 1 - up)
    elif part.name.startswith("eye"):
        top = step(33, 22, y) if part.name == "eye_near" else step(36, 26, y)
        w.put(part.bones[1], top).put(part.bones[0], 1 - top)
    else:
        w.leg(part.bones, -3.0, 2.0)


HULL = {"head": [(108, 48), (128, 47), (126, 90), (108, 90)], "chest": P4 + [(118, 104), (118, 140)], "ribs": P3 + [(96, 160), (112, 142)], "waist": P2 + [(89, 184), (92, 176)], "body": P1 + [(90, 206), (112, 244), (148, 244)],
        "tail1": T1, "tail2": T2, "tail3": T3, "tail4": FAN, "club_near": CLUB_NEAR, "club_far": CLUB_FAR, "ball_near": EYE_NEAR[2:9], "ball_far": EYE_FAR[:5]}
HANGS = {"ff": "body", "fn": "body", "hn": "tail1"}


def clips():
    return rig_moves.softly(rig_mantis_boxer.clips(Four(BONES, down=18.0, middle=(124, 180), whip=[0.3, 0.3, 0.25, 0.15], hip=(122, 236), shoulder=(122, 236)), rig_ant.Shell(BONES), HULL, HANGS), BONES, pronto=0.55)
