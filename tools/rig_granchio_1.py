"""Ricetta del granchio scultore, stadio 1: un sasso di sabbia largo e basso, due chele tonde come guantoni posate a terra, due occhi annoiati.
Le braccia nel disegno non si vedono: stanno dietro le chele, intere, ed escono quando le alza. Si sforna con python3 tools/rig_bake.py granchio_1."""

import rig_bug
import rig_crab as crab
import rig_dots
import rig_wasp
from rig_ant import Shell
from rig_core import aside_bones, ellipse, Part, smooth_shape, step
from rig_four import Four

NAME = "granchio_1"
PICTURE = "granchio_1"
BLOCK = 2.0
INK = (4, 3, 3)
INK_MAX = 0.15
SPUR = 9.0
TIDY = True
CRUMBS = 5
BARK, WOOD, WARM = (74, 47, 31), (100, 65, 41), (138, 92, 58)
CREAM, SHADE, DARK = (233, 217, 189), (178, 156, 122), (120, 98, 72)
SKIN, TAN, GLOVE, LIGHT, INNER, SEAM = (203, 159, 78), (152, 106, 58), (217, 178, 98), (234, 203, 138), (96, 68, 42), (101, 75, 41)
AMBER = (190, 114, 34)
ROLES = rig_bug.ROLES
FLOOR = 250.0

SANDS = {"orb": (204, 48), "lump": (124, 30), "puff": (50, 50), "spurt": (150, 118)}      # dove sta il perno di ogni effetto nel foglio, dipinto alla sua misura vera
ASIDE = tuple(SANDS)      # da fermi stanno di lato, fuori dal foglio (rig_core)
BONES = [
    ("body", None, (136, 206), (136, 150)),
    ("head", "body", (104, 172), (84, 140)),
    ("jaw", "head", (128, 178), (86, 190)),
    ("eye_near", "body", (111, 115), (123, 98)), ("ball_near", "eye_near", (122, 98), (124.6, 75)),
    ("eye_far", "body", (77, 110), (70, 94)), ("ball_far", "eye_far", (70, 95), (67, 70)),
    ("pupil_near", "ball_near", (123, 89), (131, 89)), ("pupil_far", "ball_far", (66, 84.4), (74, 84.4)),
    ("lid_near", "ball_near", (125, 75.4), (125, 97)), ("lid_far", "ball_far", (67, 70.8), (67, 93)),
    ("fn1", "body", (174, 170), (155, 207)), ("fn2", "fn1", (155, 207), (160, 172)), ("fn3", "fn2", (160, 172), (152, 246)),
    ("nip_near", "fn3", (168, 180), (122, 236)),
    ("ff1", "body", (68, 150), (49, 182)), ("ff2", "ff1", (49, 182), (37, 148)), ("ff3", "ff2", (37, 148), (36, 222)),
    ("nip_far", "ff3", (42, 156), (52, 218)),
    ("hn1", "body", (180, 184), (214, 191)), ("hn2", "hn1", (214, 191), (216, 212)), ("hn3", "hn2", (216, 212), (213, 227)),
    ("hf1", "body", (204, 176), (240, 178)), ("hf2", "hf1", (240, 178), (243, 200)), ("hf3", "hf2", (243, 200), (239, 213)),
    *aside_bones(SANDS),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]      # il segno e' quello con cui il gioco rimette gomiti e ginocchia dove li ha il disegno
LOOSE = [("ball_near", 0.2, 190.0, 8.0), ("ball_far", 0.2, 170.0, 8.0)]

EYE_NEAR = [(110, 76), (118, 74), (132, 74), (138, 80), (138.4, 93), (136, 96.6), (134, 101), (131.4, 104.6), (127, 108), (122.6, 112), (119, 118), (104.6, 118), (104.6, 112.4), (108.4, 108.4), (111.4, 105.6), (115.2, 102), (116.4, 99), (114, 95), (111.6, 91)]
EYE_FAR = [(53, 77), (60, 69), (73, 69), (80, 77), (80, 90), (76, 94), (74.6, 101), (77.6, 104), (80, 108), (80, 111), (74, 111), (71, 107), (67, 103), (65, 96), (56, 91)]
PUPIL_NEAR = [(115.4, 87), (131.4, 87), (131.4, 92), (117, 92)]
PUPIL_FAR = [(58.4, 81.8), (73, 81.8), (73, 87.4), (58.4, 87.4)]
NIP_NEAR = [(110, 214), (115, 207), (118.4, 200), (121.4, 194), (124.4, 190.4), (127.6, 186.6), (131, 183), (136, 179.6), (140, 176.6), (146, 173), (150, 170.6), (162, 169.6), (170, 171), (176, 176), (178, 186), (178, 200), (173, 208), (166, 214.6), (162, 220), (160, 223), (146, 224), (140, 226), (128, 236), (124, 243), (114, 243), (111, 232)]
PALM_NEAR = [(160, 167), (168, 162), (175, 158), (184, 158), (190, 168), (194, 182), (197, 202), (196, 222), (188, 234), (174, 246), (160, 254), (138, 254), (134, 246), (138, 238), (147, 230), (150, 220), (160, 218), (172, 204), (174, 190), (172, 176)]
NIP_FAR = [(22, 160), (28, 154), (36, 149.6), (48, 150), (56, 158), (62, 170), (66, 186), (66, 204), (62, 216), (56, 223), (48, 223), (46, 218), (38, 210), (30, 200), (22, 196), (20, 186), (20, 168)]
PALM_FAR = [(28, 133), (40, 133), (48, 142), (50, 151), (36, 151), (24, 158), (20, 170), (21, 196), (30, 200), (46, 218), (50, 225), (42, 232), (26, 226), (12, 212), (4, 196), (2, 174), (10, 154)]
SHELL = [(37, 128), (46, 117), (60, 106), (80, 98), (110, 90), (138, 88), (166, 88), (196, 102), (216, 124), (234, 142), (235, 158), (228, 164), (222, 170), (214, 172), (192, 173), (158, 172), (148, 167), (134, 156), (126, 151), (122, 146), (117, 138), (112, 131), (102, 126), (99, 131), (90, 131.6), (82, 128), (74, 122), (64, 121), (61, 128), (60, 136), (44, 138), (38, 134)]
HEAD = [(44, 137), (60, 120), (120, 124), (152, 170), (150, 184), (130, 196), (121, 188), (112, 185), (102, 178), (92, 171), (76, 170), (64, 173), (54, 160), (46, 146)]
JAW = [(60, 174), (76, 169.6), (92, 170.6), (102, 177), (112, 184), (122, 187.6), (130, 190), (124, 206), (96, 206), (76, 196), (62, 186)]
STRIP = [(188, 170), (226, 164), (222, 182), (188, 182)]
HN = [(188, 180), (214, 180), (218, 188), (226, 192), (228, 212), (222, 224), (216, 230), (208, 230), (207, 212), (200, 204), (190, 202)]
HF = [(212, 182), (218, 172), (228, 160), (244, 158), (254, 170), (255, 190), (252, 202), (246, 212), (236, 217), (234, 198), (228, 191), (216, 190)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(shade=0.95, line=2.6)
    leg = lambda name: new(name, [f"{name}{k}" for k in (1, 2, 3)])
    hn, hf = leg("hn"), leg("hf")
    head, jaw, shell, strip = new("head", ["head"]), new("jaw", ["jaw"]), new("shell", ["body"]), new("strip", ["body"])
    eye_near, eye_far = new("eye_near", ["eye_near", "ball_near"]), new("eye_far", ["eye_far", "ball_far"])
    pupil_near, pupil_far = new("pupil_near", ["pupil_near"]), new("pupil_far", ["pupil_far"])
    palm_near, nip_near, palm_far, nip_far = new("palm_near", ["fn3"]), new("nip_near", ["nip_near"]), new("palm_far", ["ff3"]), new("nip_far", ["nip_far"])
    # Le braccia: due segmenti duri ognuna, nascosti dietro la chela.
    upper_near, lower_near, upper_far, lower_far = new("upper_near", ["fn1"]), new("lower_near", ["fn2"]), new("upper_far", ["ff1"]), new("lower_far", ["ff2"])
    brown = (BARK, WOOD, WARM)
    arm, arm_far = ((112, 76, 44), (156, 110, 62), (206, 160, 92)), ((100, 68, 42), (138, 96, 54), (178, 134, 78))
    crab.plate(upper_near, (174, 170), (155, 207), 7.0, 11.8, arm, LIGHT, out=-1, spike=5.0)
    crab.plate(lower_near, (155, 207), (160, 172), 7.6, 11.0, arm, LIGHT, out=-1)
    crab.plate(upper_far, (68, 150), (49, 182), 6.6, 11.2, arm_far, CREAM, out=-1, spike=4.4)
    crab.plate(lower_far, (49, 182), (37, 148), 7.2, 10.4, arm_far, CREAM, out=-1)
    # Il guscio dietro gli occhi e sopra la chela.
    shell.fill([(76, 112), (74, 103), (82, 98), (110, 92), (124, 89), (138, 89), (140, 100), (130, 122), (100, 122)], SKIN)
    shell.fill([(84, 100), (112, 92), (138, 89), (138, 98), (118, 105), (90, 106)], LIGHT)
    shell.stroke([(60, 109), (70, 104.6), (80, 100.4), (92, 97.4), (110, 93), (124, 90.4), (140, 90)], 3.0)
    shell.fill([(154, 160), (196, 158), (196, 174), (160, 174)], TAN)
    shell.stroke([(156, 171), (196, 171)], 3.0, SEAM)
    # La faccia sotto il guscio e dietro le chele, col ventre tondo.
    head.fill(smooth_shape([(46, 142), (56, 128), (84, 118), (120, 120), (160, 150), (178, 172), (168, 186), (140, 192), (118, 188), (92, 172), (66, 174), (52, 160)]), CREAM)
    head.fill(smooth_shape([(120, 184), (140, 176), (176, 170), (190, 176), (176, 188), (150, 194), (128, 196)]), SHADE)
    jaw.fill(smooth_shape([(56, 172), (66, 160), (92, 158), (120, 166), (150, 170), (190, 170), (194, 180), (172, 192), (146, 201), (118, 203), (90, 199), (70, 190)]), SHADE)
    jaw.fill(smooth_shape([(62, 168), (72, 160), (92, 159), (112, 165), (128, 172), (134, 186), (120, 187), (104, 181), (90, 174), (74, 174), (64, 176)]), (74, 34, 30))      # l'interno della bocca
    jaw.stroke([(118, 201.6), (146, 200.4), (172, 191), (192, 181)], 3.0)
    strip.fill([(170, 164), (222, 160), (222, 178), (180, 180)], SHADE)
    # La mano: dietro il dito c'e' il palmo, scuro e tondo.
    palm_near.fill(smooth_shape([(152, 176), (166, 164), (182, 162), (190, 180), (188, 210), (172, 236), (150, 246), (142, 236), (150, 224), (146, 206), (146, 190)]), (150, 105, 58))
    palm_near.fill(smooth_shape([(152, 184), (160, 176), (170, 178), (172, 192), (168, 208), (160, 220), (154, 236), (146, 238), (151, 224), (148, 204)]), INNER)
    palm_near.stroke([(164, 165), (154, 173), (147, 186), (145, 202), (148, 216), (151, 226)], 2.6)
    palm_far.fill(smooth_shape([(24, 150), (36, 142), (48, 148), (56, 160), (56, 180), (48, 196), (42, 210), (40, 222), (28, 218), (16, 196), (16, 170)]), (150, 105, 58))
    palm_far.fill(smooth_shape([(34, 160), (44, 158), (50, 168), (48, 184), (40, 198), (40, 214), (28, 204), (26, 186), (27, 170)]), INNER)
    palm_far.stroke([(47, 146), (54, 156), (57, 170), (54, 186), (46, 198), (43, 210), (46, 219)], 2.6)
    nip_near.fill(ellipse(168, 181, 8.6, 9.0), GLOVE)
    # Le zampe, su per l'anca, a segmenti.
    crab.limb(hn, (180, 184), (208, 190), 9.0, 9.0, brown)
    crab.limb(hf, (204, 177), (230, 178), 9.0, 9.0, brown)
    eye_near.fill(ellipse(123, 89, 10, 6), AMBER)
    eye_far.fill(ellipse(66, 84, 10, 6), AMBER)
    rig_wasp.carve(src, [(pupil_near, PUPIL_NEAR), (pupil_far, PUPIL_FAR)],
                   [(eye_near, EYE_NEAR), (eye_far, EYE_FAR), (nip_near, NIP_NEAR), (palm_near, PALM_NEAR), (nip_far, NIP_FAR), (palm_far, PALM_FAR), (hf, HF), (hn, HN), (shell, SHELL), (head, HEAD), (jaw, JAW), (strip, None)],
                   ink_max=INK_MAX, wide=3.2, crumb=8.0, even=0.6, lines={"eye_near": 4.6, "eye_far": 4.6})
    parts = [hf, hn, strip, lower_far, upper_far, jaw, head, lower_near, upper_near, shell, palm_far, nip_far, eye_far, pupil_far, eye_near, pupil_near]
    for name, (x, y) in (("lid_near", (124.8, 86)), ("lid_far", (66.8, 81.6))):
        parts.append(crab.eyelid(new(name, [name]), x, y, 11.4, 11.4, (BARK, (118, 74, 44), (156, 106, 66))))
    parts += [palm_near, nip_near]      # la chela vicina sta davanti a tutto
    parts += sand(new)
    rig_dots.sweep(src, parts)
    return parts


def sand(new):
    """La sabbia lavorata, dipinta alla sua misura vera, di lato (ASIDE): la palla con la sua spirale, il mucchietto, lo sbuffo."""
    ball = new("show_orb", ["orb"])
    crab.ball(ball, *SANDS["orb"], 35.0)
    lump = new("show_lump", ["lump"])
    crab.heap(lump, *SANDS["lump"], 28.0, 18.0)
    puff = new("show_puff", ["puff"])
    crab.cloud(puff, *SANDS["puff"], 32.0)
    spurt = new("show_spurt", ["spurt"])
    crab.spurt(spurt, *SANDS["spurt"], 92.0, 66.0)
    return [ball, lump, puff, spurt]


JOINTS = {"hn": [((209, 191), (1.0, 0.55)), ((216, 211), (0, 1))], "hf": [((235, 177), (1.0, 0.45)), ((242, 200), (0, 1))]}


def weigh(part, w):
    if part.name.startswith("eye"):
        root, tip = (99, 93) if part.name == "eye_near" else (97, 90)
        top = step(root, tip, w.y)
        w.put(part.bones[1], top).put(part.bones[0], 1 - top)
    else:
        crab.rigid(part, w, JOINTS[part.name])


HULL = {"body": [(40, 130), (60, 108), (84, 98), (120, 90), (160, 90), (196, 103), (218, 128), (232, 146), (230, 164), (192, 180), (160, 196)], "head": [(48, 146), (56, 162)], "jaw": [(66, 184), (84, 196), (118, 202)],
        "ball_near": [(114, 80), (125, 74), (137, 82), (136, 92)], "ball_far": [(55, 80), (66, 70), (79, 80), (78, 90)]}


def clips():
    import rig_crab_lazy
    return rig_crab_lazy.clips(Four(BONES, down=18.0, middle=(136, 150), hip=(200, 206), shoulder=(70, 206)), Shell([b for b in BONES if not b[0].startswith("nip")]), HULL, LEGS, BONES)
