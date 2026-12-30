"""Ricetta di Lampuro (lemure, stadio 3): in piedi, a braccia aperte, con la coda di lampadine piu' alta di lui.
Attacca calando la coda dall'alto. Si sforna con python3 tools/rig_bake.py lampuro."""

import numpy as np

import rig_knees
import rig_lemur
import rig_lemur_lamp
from rig_core import Part, ellipse, poly_mask, smooth_shape, step
from rig_lemur import late
from rig_moves import cycle, keys, paw, wave

NAME = "lemure_3"
PICTURE = "lemure_3"
BLOCK = 3.34
INK = (33, 12, 15)
INK_MAX = 0.15
INK_REACH = 5.5
SPUR = 8.0
CRUMBS = 6
TIDY = True
ROLES = rig_lemur.ROLES
LEGS = [("hf1", "hf2", "hf3", 1), ("hn1", "hn2", "hn3", -1)]
EYES = {"lid_near": (131, 121, 10.0, 12.0), "lid_far": (103, 121, 6.5, 11.5)}
TAIL = ("t1", "t2", "t3", "t4", "t5", "t6")
BONES = [
    ("body", None, (124, 206), (124, 170)),
    ("chest", "body", (124, 184), (122, 152)),
    ("head", "chest", (128, 142), (118, 104)),
    ("ear_far", "head", (107, 98), (102, 78)),
    ("ear_near", "head", (146, 104), (153, 86)),
    ("t1", "body", (158, 226), (184, 194)), ("t2", "t1", (184, 194), (180, 148)), ("t3", "t2", (180, 148), (172, 106)),
    ("t4", "t3", (172, 106), (154, 68)), ("t5", "t4", (154, 68), (122, 46)), ("t6", "t5", (122, 46), (88, 40)),
    ("af1", "chest", (106, 160), (62, 163)), ("af2", "af1", (62, 163), (30, 160)),
    ("an1", "chest", (142, 160), (192, 163)), ("an2", "an1", (192, 163), (224, 160)),
    ("hf1", "body", (102, 196), (90, 216)), ("hf2", "hf1", (90, 216), (96, 236)), ("hf3", "hf2", (96, 236), (74, 244)),
    ("hn1", "body", (142, 198), (156, 218)), ("hn2", "hn1", (156, 218), (152, 240)), ("hn3", "hn2", (152, 240), (140, 250)),
    ("show_dark", "t6", (122, 46), (88, 40)),
] + rig_lemur.lid_bones(EYES)
LOOSE = [("t3", 0.12, 90.0, 11.0), ("t4", 0.16, 90.0, 10.0), ("t5", 0.2, 90.0, 10.0), ("t6", 0.25, 90.0, 9.0), ("ear_far", 0.4, 140.0, 9.0), ("ear_near", 0.4, 140.0, 9.0), ("af2", 0.35, 120.0, 9.0), ("an2", 0.35, 120.0, 9.0)]

BULB = [(56, 0), (124, 0), (126, 20), (120, 40), (118, 60), (128, 76), (112, 90), (56, 90)]
HEAD = [(86, 97), (98, 97), (98, 70), (105, 70), (113, 88), (118, 94), (134, 94), (138, 100), (142, 98), (143, 90), (149, 83), (156.6, 83), (156.6, 105), (161, 108), (161, 114), (157, 119), (151, 121), (150, 130), (142, 136), (136, 139), (122, 140), (104, 141), (94, 133), (93, 116), (86, 113)]
ARM_FAR = [(24, 136), (62, 136), (62, 154), (88, 154), (92, 150), (98, 146), (98, 140), (103, 141), (103, 146), (112, 152), (113, 156), (107, 162), (104, 170), (106, 175), (106, 185), (80, 186), (60, 182), (24, 182)]
ARM_NEAR = [(137, 156), (140, 150), (147, 144), (152, 141), (157, 152), (160, 156.5), (196, 156.5), (198, 140), (230, 140), (230, 180), (212, 178), (205, 173), (196, 170), (190, 174), (181, 178), (173, 182), (165, 185), (152, 185), (149, 176), (146, 172), (143, 164)]
LEG_FAR = [(60, 256), (60, 228), (72, 226), (68, 212), (68, 200), (78, 190), (88, 185), (102, 185), (105, 190), (103, 197), (101, 208), (101, 220), (106, 229), (115, 232), (115, 256)]
LEG_NEAR = [(134, 190), (150, 186), (159, 190), (168, 202), (171, 215), (169, 228), (163, 233), (180, 233), (180, 256), (128, 256), (128, 235), (141, 234), (134, 226), (130, 215), (129, 205), (131, 196)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    tail = new("tail", list(TAIL))
    tail.reach(smooth_shape([(150, 120), (160, 150), (158, 180), (140, 206), (134, 226), (150, 234), (180, 232), (200, 200), (200, 150), (170, 118)]), shade=0.94)
    # Sotto il braccio la coda continua: un tratto scuro bombato, con la piega come negli altri, e la sua lampadina con le punte.
    tail.fill(smooth_shape([(164, 146), (157, 155), (154, 165), (158, 180), (182, 182), (207, 177), (211, 165), (207, 154), (201, 147), (182, 145)]), (58, 62, 76))
    tail.fill(smooth_shape([(172, 149), (190, 148), (197, 154), (190, 159), (174, 160), (167, 155)]), (74, 80, 102))
    tail.fill(smooth_shape([(155, 165), (170, 170), (190, 168), (210, 162), (208, 177), (182, 182), (158, 180)]), (44, 47, 58))
    tail.stroke([(155, 163), (166, 168), (182, 169), (198, 167), (210, 161)], 2.4, (48, 26, 32))
    for points in ([(160, 182), (147, 177), (158, 190)], [(160, 188), (149, 191), (160, 195)], [(172, 175), (174, 162), (178, 174)], [(188, 172), (192, 160), (194, 171)], [(203, 175), (217, 170), (209, 182)]):
        tail.fill(points, (244, 214, 40))
    tail.fill([(156, 178), (172, 171), (194, 169), (208, 176), (210, 186), (196, 189), (174, 189), (158, 196)], (222, 190, 40)).fill([(162, 181), (176, 175), (194, 174), (202, 180), (190, 184), (174, 184), (162, 189)], (250, 244, 226))
    tail.exact = True
    af = new("arm_far", ["af1", "af2", "chest"])
    af.reach(ellipse(108, 160, 12, 11), shade=0.94)
    af.take(src, ARM_FAR)
    an = new("arm_near", ["an1", "an2", "chest"])
    an.reach(ellipse(140, 160, 12, 11), shade=0.94)
    an.take(src, ARM_NEAR)
    torso = new("torso", ["body", "chest"])
    torso.reach(smooth_shape([(112, 116), (140, 116), (142, 150), (146, 184), (152, 206), (148, 228), (124, 236), (102, 228), (96, 206), (106, 184), (106, 150)]), shade=0.94)
    hf = new("leg_far", ["hf1", "hf2", "hf3"])
    hf.take(src, LEG_FAR)
    hn = new("leg_near", ["hn1", "hn2", "hn3"])
    hn.take(src, LEG_NEAR)
    head = new("head", ["head", "ear_far", "ear_near"])
    head.take(src, HEAD)
    torso.take_rest(src, [(98, 136), (142, 136), (152, 148), (159, 160), (159, 196), (150, 198), (150, 237), (100, 237), (100, 180)], [af, an, hf, hn, head])
    tail.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [af, an, torso, hf, hn, head])
    # Il bulbo spento: lo stesso disegno, senza luce. Si mostra al posto di quello acceso quando sfarfalla o quando e' a terra.
    dark = new("show_dark", ["show_dark"])
    light = src[..., :3].max(-1)
    dark.under = src.copy()
    dark.under[..., 3] *= (poly_mask(BULB) > 0.5) & (src[..., 3] > 0.5)
    dark.under[..., :3] = np.where(light[..., None] > 0.45, np.array([0.20, 0.17, 0.17]) + 0.26 * src[..., :3].mean(-1, keepdims=True) * np.array([1.0, 0.88, 0.72]), src[..., :3])
    return [tail, dark, af, an, torso, hf, hn, head] + rig_lemur.lids(EYES, BLOCK, INK, (62, 66, 92))


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "tail":
        w.chain(list(TAIL), 4.0)
        # Il bulbo in cima e' di vetro: non si piega.
        glass = step(126, 114, x) * step(96, 88, y)
        w.w *= (1 - glass)[:, None]
        w.add("t6", glass)
    elif part.name in ("arm_far", "arm_near"):
        far = part.name == "arm_far"
        free = step(116, 100, x) if far else step(132, 150, x)
        hand = step(70, 54, x) if far else step(186, 202, x)
        w.put(part.bones[0], free * (1 - hand)).put(part.bones[1], free * hand).put("chest", 1 - free)
    elif part.name == "torso":
        up = step(196, 160, y)
        w.put("chest", up).put("body", 1 - up)
    elif part.name == "head":
        a = step(100, 88, y) * step(118, 108, x)
        b = step(106, 94, y) * step(138, 146, x)
        w.put("ear_far", a).put("ear_near", b).put("head", 1 - a - b)
    elif part.name.startswith(("lid", "show")):
        w.put(part.name, np.ones(len(x)))
    else:
        w.leg(part.bones, -4.0, 4.0)


def body(s, g):
    tail, curl = 0.9 * g["tail"], g["curl"]
    t = {"body.y": g["up"] - 0.9 * g["crouch"], "body.x": 0.8 * g["ahead"], "body.giro": 0.55 * g["lean"], "chest.giro": 0.65 * g["trunk"], "chest.lungo": -0.007 * g["crouch"],
         "head.giro": late(0.7 * g["head"], 0.02), "head.x": 0.12 * g["trunk"], "af1.giro": late(-g["arms"], 0.01), "af2.giro": late(-0.5 * g["arms"], 0.05), "an1.giro": late(0.9 * g["arms"], 0.02), "an2.giro": late(0.5 * g["arms"], 0.06),
         "ear_far.giro": -0.7 * g["ears"], "ear_near.giro": -0.8 * g["ears"], "lid_near.lungo": g["lids"], "lid_far.lungo": g["lids"]}
    for k, (name, share) in enumerate(zip(TAIL, (0.10, 0.20, 0.22, 0.20, 0.16, 0.12))):
        t[f"{name}.giro"] = late(share * tail, 0.012 * k) + curl * (0.0, 0.0, 0.1, 0.25, 0.45, 0.6)[k]
    for name in ("hf", "hn"):
        t[f"{name}.y"] = np.maximum(g["up"], 0.0)
        t[f"{name}.giro"] = np.minimum(1.4 * np.maximum(g["up"], 0.0), 18.0)
    return t


def still(s):
    return {n: np.zeros(int(round(s * 60)) + 1) for n in rig_lemur.GESTURES}


def idle():
    s = 3.4
    c = lambda f: cycle(s, f)
    k = lambda *p: keys(s, p)
    g = still(s)
    g.update(crouch=c(wave(1.2, 0.2, 2, 1.0)), trunk=c(wave(1.6, 0.3, 1)), tail=c(wave(4.5, 0.1, 1)), curl=c(wave(7.0, 0.35, 1)), arms=c(wave(5.0, 0.3, 2)),
             head=k((0, 0), (0.7, -5), (1.3, -4), (1.6, 6), (2.5, 5), (2.9, 0), (s, 0)), ears=k((0, 0), (2.0, 0), (2.08, 18), (2.16, -4), (2.26, 0), (s, 0)),
             lids=k((0, 0), (1.4, 0), (1.48, 1), (1.53, 1), (1.64, 0), (2.8, 0), (2.88, 1), (2.92, 1), (3.02, 0), (s, 0)))
    return {"seconds": s, "loop": True, "tracks": body(s, g)}


def waddle(s, far, high, lean, ground=0.6, flight=0.0):
    """Cammina dondolando da un piede all'altro, con le braccia che tengono l'equilibrio."""
    c = lambda f: cycle(s, f)
    g = still(s)
    g.update(crouch=c(wave(2.0, 0.1, 2, 2.0)), lean=c(wave(1.0, 0.2, 2, lean)), trunk=c(wave(2.0, 0.3, 2, lean)), tail=c(wave(5.0, 0.2, 2, -4.0)), curl=c(wave(9.0, 0.45, 2)), arms=c(wave(6.0, 0.4, 2, 6.0)), head=c(wave(3.0, 0.5, 2, -0.8 * lean)), ears=c(wave(6.0, 0.4, 2, 5.0)))
    t = body(s, g)
    roll = c(wave(5.0, 0.0, 1))
    t["body.giro"] = t["body.giro"] + roll
    t["chest.giro"] = t["chest.giro"] - 1.3 * roll
    t["af1.giro"], t["an1.giro"] = t["af1.giro"] + 2.2 * roll, t["an1.giro"] + 2.2 * roll
    if flight:
        # Fra un piede e l'altro e' in volo.
        t["body.y"] = t["body.y"] + c(lambda p: flight * np.sin(np.pi * min(max(((p * 2) % 1.0 - 2 * ground) / (1 - 2 * ground), 0.0), 1.0)))
    for name, start in (("hn", 0.0), ("hf", 0.5)):
        for what, values in paw(s, start, ground, far, high, 10.0).items():
            t[f"{name}.{what}"] = values
    return {"seconds": s, "loop": True, "stride": far / ground, "tracks": t}


def clips():
    lying = rig_lemur_lamp.felled(body, [bone[1:] for bone in BONES if bone[0] in TAIL])
    made = rig_lemur.clips(body, idle(), waddle(0.86, 24.0, 9.0, 3.0), waddle(0.5, 34.0, 13.0, 9.0), waddle(0.36, 50.0, 24.0, 16.0, 0.24, 18.0), lying, droop=-46.0)
    made.update(rig_lemur_lamp.own(body), si_rialza=rig_lemur_lamp.risen(body, lying))
    return rig_knees.lifted(made, BONES, LEGS, ("cade", "si_rialza"), 24.0)
