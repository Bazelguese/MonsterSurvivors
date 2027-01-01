"""Ricetta della rana, stadio 2: seduta a gambe incrociate, tre occhi, il sacco della gola che si gonfia, le mani sulle ginocchia.
Un tronco solo dalla testa al sedere (cosi' il collo non ha tagli), davanti il sacco, le braccia e le gambe; la coda avanzata sta dietro.
Si sforna con python3 tools/rig_bake.py rana_2."""

import numpy as np

import rig_cut
import rig_frog_zen
import rig_moves
from rig_core import Part, ellipse, near_to, patches, smooth_shape, step
from rig_dots import sweep
from rig_float import Float
from rig_spines import above_ground, snug, swell

NAME = "rana_2"
PICTURE = "rana_2"
BLOCK = 3.0
INK = (12, 14, 17)
LIGHT, MID, DARK, DARKEST, CREAM, GREY, SLATE, THROAT, TONGUE = (104, 153, 184), (72, 115, 148), (55, 81, 110), (46, 63, 84), (241, 231, 210), (198, 193, 190), (114, 126, 145), (24, 26, 40), (150, 84, 100)
ROLES = rig_moves.ROLES
LEGS = []

BONES = [
    ("body", None, (118, 236), (118, 180)),
    ("chest", "body", (122, 184), (124, 118)), ("belly", "body", (96, 168), (96, 130)),
    ("head", "chest", (120, 104), (84, 40)),
    ("jaw", "head", (112, 101), (40, 108)), ("sac", "jaw", (104, 103), (76, 140)),
    ("bump", "head", (97, 46), (97, 26)),
    ("eye_near", "head", (95.5, 82.5), (95.5, 68)), ("glint", "eye_near", (93.5, 78), (93.5, 72)), ("lid_near", "eye_near", (95.5, 66.5), (95.5, 98.5)),
    ("eye_far", "head", (38.5, 78), (38.5, 66)), ("glint_far", "eye_far", (39, 73), (39, 68)), ("lid_far", "eye_far", (38.5, 65), (38.5, 92)),
    ("eye_mid", "head", (62.5, 65.5), (62.5, 58)), ("lid_mid", "eye_mid", (62.5, 57), (62.5, 74)),
    ("arm1", "chest", (137, 118), (151, 146)), ("arm2", "arm1", (151, 147), (149, 184)), ("hand", "arm2", (147, 187), (136, 206)),
    ("farm1", "chest", (64, 146), (46, 166)), ("farm2", "farm1", (45, 166), (26, 188)),
    ("leg_far", "body", (76, 206), (12, 202)), ("foot_far", "leg_far", (70, 216), (46, 240)),
    ("leg_near", "body", (166, 200), (106, 216)), ("foot_near", "leg_near", (100, 214), (104, 250)),
    ("tail1", "body", (170, 168), (206, 160)), ("tail2", "tail1", (206, 160), (250, 152)),
]
LOOSE = [("bump", 0.2, 170.0, 9.0), ("sac", 0.12, 130.0, 9.0), ("tail1", 0.1, 120.0, 10.0), ("tail2", 0.25, 120.0, 9.0), ("hand", 0.14, 150.0, 11.0), ("farm2", 0.12, 150.0, 11.0)]

EYE, EYE_FAR, EYE_MID = ellipse(95.5, 82.5, 16.4, 15.6), [(30.5, 90), (30.5, 74), (34, 67), (46, 66.5), (47.5, 72), (47.5, 84), (44, 92), (33, 93)], ellipse(62.5, 65.8, 8.2, 8.4)
BUMP = [(82, 45), (83, 34), (88, 25), (104, 25), (110, 34), (110.5, 43), (106, 49.5), (90, 49.5)]
SAC = [(28, 100), (50, 98), (60, 99), (71, 103.5), (81, 108.5), (100, 109), (112, 105), (117, 103), (118, 120), (111, 128), (102, 135), (90, 140.5), (76, 142), (56, 142), (42, 136), (31, 122), (28, 110)]
ARM = [(124, 117), (130, 108.5), (143, 108.5), (151, 120), (159, 132), (163.5, 145), (163.5, 168), (164.5, 208), (158, 214), (150, 210), (142, 213), (133, 217), (126, 213), (124, 207), (111, 206), (107, 198), (112, 192), (124, 186), (138, 178), (139, 150), (126, 131)]
FARM = [(56, 138), (68, 139), (63, 152), (60, 160), (56, 170), (51, 178), (51, 190), (46, 196), (40, 191), (22, 196), (18, 187), (5, 185), (5, 176), (22, 171), (40, 158), (48, 146)]
LEG_FAR = [(0, 206), (0, 192), (6, 186), (18, 186), (22, 196), (40, 191), (46, 196), (60, 199), (80, 203), (83, 208), (80, 222), (74, 238), (66, 247), (54, 248), (34, 244), (28, 240), (26, 234), (14, 234), (14, 220), (24, 215), (4, 212)]
LEG_NEAR = [(164.5, 170), (170, 172), (180, 188), (183, 216), (176, 236), (160, 241), (140, 241), (136, 247), (120, 253), (112, 255), (100, 251), (86, 254), (74, 247), (77, 226), (82, 208), (88, 202), (108, 201), (111, 206), (124, 207), (126, 213), (133, 217), (142, 213), (150, 210), (158, 214), (164.5, 208)]
TRUNK = [(28, 100), (28, 74), (34, 62), (60, 38), (84, 40), (110, 38), (136, 56), (142, 84), (160, 110), (168, 140), (172, 154), (166, 156), (166, 176), (163, 200), (120, 204), (82, 206), (54, 197), (48, 192), (51, 178), (60, 160), (63, 152), (68, 139), (56, 140), (76, 142), (90, 140.5), (102, 135), (111, 128), (118, 120), (117, 103), (112, 105), (100, 109), (81, 108.5), (71, 103.5), (60, 99), (50, 98)]

EDGE = [((14, 212), "leg_far"), ((4, 196), "leg_far"), ((30, 242), "foot_far"), ((58, 246), "foot_far"), ((84, 251), "foot_near"), ((112, 254), "foot_near"), ((136, 247), "foot_near"), ((170, 238), "leg_near"), ((180, 214), "leg_near"), ((178, 186), "leg_near"),
        ((166, 150), "body"), ((162, 122), "chest"), ((150, 100), "chest"), ((140, 80), "head"), ((132, 56), "head"), ((108, 32), "bump"), ((90, 26), "bump"), ((60, 44), "head"), ((31, 72), "head"), ((31, 98), "head"), ((32, 104), "jaw"), ((34, 124), "sac"), ((62, 141), "sac"),
        ((136, 216), "hand"), ((160, 212), "hand"), ((110, 200), "hand"), ((164, 150), "arm2"), ((8, 180), "farm2"), ((24, 194), "farm2"), ((48, 192), "farm2"), ((44, 158), "farm1"), ((182, 190), "tail1"), ((214, 132), "tail2"), ((236, 134), "tail2"), ((253, 152), "tail2"), ((224, 172), "tail2")]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=4.0)
    trunk = Part("trunk", ["body", "chest", "belly", "head"], BLOCK, INK).reach(line=4.0)
    trunk.fill([(56, 160), (56, 128), (70, 116), (100, 112), (124, 112), (132, 130), (128, 180), (90, 200), (62, 190)], SLATE)
    trunk.fill([(122, 100), (146, 98), (156, 110), (162, 126), (165, 142), (168, 158), (173, 176), (174, 200), (120, 202), (106, 200), (124, 186), (132, 170), (128, 140)], DARK).fill([(56, 150), (68, 140), (68, 196), (52, 194)], DARKEST)
    trunk.fill([(80, 200), (110, 198), (172, 196), (168, 214), (90, 216), (60, 208), (56, 196)], DARKEST)
    for shape, color in ((EYE, LIGHT), (EYE_FAR, MID), (EYE_MID, LIGHT)):
        trunk.fill(shape, color)
    # Dietro la bocca aperta e' tutto scuro.
    trunk.fill([(34, 92), (60, 90), (84, 98), (108, 98), (115, 104), (110, 114), (34, 114)], THROAT)
    trunk.fill([(78, 46), (88, 43.5), (104, 43.5), (114, 47), (112, 56), (80, 56)], LIGHT, 4.0)
    mouth = Part("mouth", ["head", "jaw"], BLOCK, INK).reach(outlined=False)
    mouth.fill([(36, 94), (60, 92), (84, 100), (108, 100), (114, 106), (108, 116), (80, 122), (50, 122), (36, 112)], THROAT).fill(ellipse(74, 113, 20, 6), TONGUE)
    sac = new("sac", ["sac", "jaw", "head"]).fill([(33, 94), (52, 91), (64, 92), (76, 98), (86, 103), (102, 104), (116, 98), (118, 116), (100, 132), (50, 132), (34, 118)], CREAM, 4.0)
    sac.fill([(100, 101), (122, 98), (124, 116), (110, 126), (98, 118)], SLATE)
    arm = new("arm", ["arm1", "arm2", "hand", "chest"])
    farm = new("farm", ["farm1", "farm2", "chest"]).fill(smooth_shape([(52, 146), (64, 136), (78, 138), (76, 154), (62, 162), (52, 160)]), DARK)
    leg = new("leg_near", ["leg_near", "foot_near", "body"]).fill(smooth_shape([(86, 210), (96, 203), (112, 199), (130, 193), (146, 184), (160, 176), (171, 178), (176, 196), (172, 216), (130, 224), (96, 220)]), MID)
    leg.fill([(108, 208), (130, 206), (168, 204), (166, 222), (130, 224)], LIGHT)
    far = new("leg_far", ["leg_far", "foot_far", "body"]).fill(smooth_shape([(5, 201), (13, 194), (28, 190), (46, 190), (66, 194), (84, 198), (92, 208), (84, 220), (30, 212), (6, 208)]), MID)
    tail = new("tail", ["body", "tail1", "tail2"]).fill([(140, 160), (166, 152), (178, 158), (184, 190), (164, 196), (142, 188)], DARK)
    bump = new("bump", ["bump", "head"])
    eye, eye_far, eye_mid = (new(name, [name]) for name in ("eye_near", "eye_far", "eye_mid"))
    # Gli occhi si prendono per colore: scuri quanto il contorno, coi riflessi chiari.
    rgb = src[..., :3]
    plain = (src[..., 3] > 0.5) & ((rgb.max(-1) < 0.36) | (rgb.min(-1) > 0.6))
    eyes = np.zeros(plain.shape, bool)
    for part, shape, core in ((eye, EYE, ellipse(95.5, 82.5, 13, 12)), (eye_far, EYE_FAR, ellipse(40, 80, 5, 9)), (eye_mid, EYE_MID, ellipse(62.5, 65.8, 5, 5))):
        mine = (near_to(patches(plain & rig_cut.area_of(shape))[0], 0.7) | rig_cut.area_of(core)) & (src[..., 3] > 0.5)
        part.reach(keeps=True, grow=0.0, outlined=False).take_mask(src, mine)
        eyes |= mine
    rig_cut.share(src, [(bump, BUMP), (arm, ARM), (trunk, TRUNK), (sac, SAC), (farm, FARM), (leg, LEG_NEAR), (far, LEG_FAR), (tail, None)], 0.19, 5.2, without=near_to(eyes, 1.0) & (src[..., 3] > 0.5))
    dark = lambda c: c.max(-1) < 0.34
    rig_cut.touch_up(src, trunk, ellipse(95.5, 82.5, 19.5, 18.5), MID, dark)
    rig_cut.touch_up(src, trunk, ellipse(62.5, 65.8, 11, 11), LIGHT, lambda c: c.max(-1) < 0.7)
    rig_cut.touch_up(src, sac, [(44, 96), (76, 96), (76, 114), (44, 114)], CREAM, lambda c: c.min(-1) > 0.87)
    rig_cut.touch_up(src, leg, [(100, 198), (163, 198), (163, 217), (100, 214)], (88, 134, 166), lambda c: c.max(-1) < 0.4)
    glints = []
    for name, cx, cy, rx, ry, holder in (("glint", 93.5, 78, 9.0, 7.5, eye), ("glint_far", 39, 73.5, 6.0, 6.5, eye_far)):
        box = [(cx - rx, cy - ry), (cx + rx, cy - ry), (cx + rx, cy + ry), (cx - rx, cy + ry)]
        white = (rgb.min(-1) > 0.38) & rig_cut.area_of(box)
        shine = Part(name, [name], BLOCK, INK).reach(keeps=True, grow=0.0, outlined=False)
        shine.take_mask(src, white)
        holder.fill(box, (36, 50, 65))
        holder.real[white, 3] = 0.0
        glints.append(shine)
    lid = Part("lid_near", ["lid_near"], BLOCK, INK).fill(ellipse(95.5, 82.5, 17.2, 16.4), MID).fill([(x, min(y, 82)) for x, y in ellipse(95.5, 82.5, 17.2, 16.4)], LIGHT)
    lid.stroke([(81, 89.5), (90, 91), (101, 91), (110, 89.5)], 4.2)
    lid_far = Part("lid_far", ["lid_far"], BLOCK, INK).fill([(29.5, 91), (29.5, 74), (34, 66), (46, 65.5), (47.5, 72), (47.5, 84), (44, 92), (33, 93)], INK)
    lid_far.fill([(33, 90), (33, 75), (36, 69), (46, 68), (47.5, 72), (47.5, 84), (44, 91)], MID).stroke([(33, 86), (40, 87), (47, 86.4)], 3.8)
    lid_mid = Part("lid_mid", ["lid_mid"], BLOCK, INK).fill(ellipse(62.5, 65.8, 8.8, 9.0), LIGHT).stroke([(55.5, 69.5), (62, 70.2), (69.5, 69.5)], 3.4)
    parts = [tail, far, farm, trunk, mouth, sac, leg, bump, eye_far, glints[1], lid_far, eye, glints[0], lid, eye_mid, lid_mid, arm]
    sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "trunk":
        # Davanti la testa finisce sotto il sacco, dietro sfuma piano nella schiena.
        low = 96 + 18 * (1 - step(105, 135, x))
        head = step(low + 24, low, y)
        chest = step(186, 140, y) * (1 - head)
        far = np.hypot((x - 96) / 36.0, (y - 168) / 32.0)
        belly = step(1.0, 0.45, far) * (1 - head)
        w.put("head", head).put("belly", belly).put("chest", chest * (1 - belly)).put("body", np.maximum(1 - head - belly - chest * (1 - belly), 0))
    elif part.name == "mouth":
        own = step(100, 114, y)
        w.put("jaw", own).put("head", 1 - own)
    elif part.name == "sac":
        # Il labbro sta con la mandibola, il resto si gonfia.
        own = step(120, 108, x)
        full = own * step(100, 118, y)
        w.put("sac", full).put("jaw", own - full).put("head", 1 - own)
    elif part.name == "arm":
        w.chain(["arm1", "arm2", "hand"], 5.0)
    elif part.name == "farm":
        w.chain(["farm1", "farm2"], 5.0)
    elif part.name in ("leg_near", "leg_far"):
        side = part.name[4:]
        foot = step(206, 224, y) * (step(140, 116, x) if side == "near" else 1.0)
        w.put(f"foot_{side}", foot).put(f"leg_{side}", 1 - foot)
    elif part.name == "bump":
        own = step(48, 40, y)
        w.put("bump", own).put("head", 1 - own)
    elif part.name == "tail":
        free = step(164, 182, x)
        w.chain(["tail1", "tail2"], 5.0, free)
        w.add("body", 1 - free)


def lifted(made, **bumps):
    """Qualche pixel in piu' da terra dove le parti molli arrivano oltre: {momento: [(secondi, pixel)...]}."""
    for title, points in bumps.items():
        t = made[title]["tracks"]
        when = np.linspace(0, made[title]["seconds"], len(t["body.y"]))
        t["body.y"] = t["body.y"] + np.interp(when, *zip(*points))
    return made


def clips():
    made = rig_frog_zen.clips(Float(BONES, hip=(150, 236), shoulder=(40, 240), middle=(110, 160), whip=[0.45, 0.6], late=0.04))
    snug(made, "lid_near", "eye_near", 16.4, 24.5, 17.2)
    snug(made, "lid_mid", "eye_mid", 8.4, 13.0, 8.8)
    made = above_ground(swell(made, ["head", "chest"], 0.8), BONES, EDGE, floor=3.0, lying=2.0)
    return rig_moves.softly(lifted(made, colpito=[(0.1, 0), (0.2, 7), (0.32, 7), (0.45, 0)], cade=[(0.62, 0), (0.7, 3), (0.92, 3), (1.0, 1)], si_rialza=[(0, 1), (0.36, 3), (0.46, 6), (0.6, 4), (0.9, 4), (1.1, 0)]), BONES, teme=0.45, pronto=0.5)
