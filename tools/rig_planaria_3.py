"""Ricetta della planaria, stadio 3: adesso e' l'occhio la creatura; le tre teste che sorridono sono le sue braccia, e i lobi sotto i suoi piedi.
Il corpo con l'occhio e' un pezzo, ogni collo con la sua testa un altro. Si sforna con python3 tools/rig_bake.py planaria_3."""

import numpy as np

import rig_flatworm as fw
import rig_flatworm_court
import rig_moves
from rig_core import Part, curve, ellipse, near_to, step
from rig_dots import sweep

NAME = "planaria_3"
PICTURE = "planaria_3"
BLOCK = 1.0
INK = (4, 0, 4)
SKIN, LIGHT, DARK = (255, 128, 174), (255, 176, 208), (142, 42, 122)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite

BONES = [
    ("body", None, (146, 242), (150, 205)),
    ("eye", "body", (151, 210), (151, 180)),
    ("iris_big", "eye", (151.4, 188), (151.4, 176)), ("pupil_big", "eye", (151, 186.6), (151, 178)), ("glow", "eye", (151.4, 188), (151.4, 176)), *fw.lid_bones("big", "eye", 151.4, 187.6, 22.4, 192),
    ("a1", "body", (106, 212), (80, 214)), ("a2", "a1", (80, 214), (54, 202)), ("a3", "a2", (54, 202), (46, 180)), ("a4", "a3", (46, 180), (53, 163)), ("head_a", "a4", (55, 161), (62, 144)),
    ("al1", "head_a", (64, 134), (56, 121)), ("al2", "al1", (56, 121), (32, 117)), ("al3", "al2", (32, 117), (12, 98)), ("as1", "head_a", (52, 137), (30, 136)),
    ("b1", "body", (140, 164), (134, 142)), ("b2", "b1", (134, 142), (122, 118)), ("b3", "b2", (122, 118), (108, 94)), ("b4", "b3", (108, 94), (105, 72)), ("head_b", "b4", (106, 70), (115, 48)),
    ("bl1", "head_b", (106, 40), (98, 22)), ("bl2", "bl1", (98, 22), (84, 16)), ("bl3", "bl2", (84, 16), (68, 26)), ("br1", "head_b", (126, 42), (142, 36)), ("br2", "br1", (142, 36), (157, 24)), ("br3", "br2", (157, 24), (146, 8)),
    ("c1", "body", (184, 196), (206, 182)), ("c2", "c1", (206, 182), (209, 158)), ("c3", "c2", (209, 158), (200, 136)), ("c4", "c3", (200, 136), (188, 118)), ("head_c", "c4", (187, 116), (186, 98)),
    ("cl1", "head_c", (192, 88), (210, 82)), ("cl2", "cl1", (210, 82), (228, 90)), ("cl3", "cl2", (228, 90), (242, 110)),
    ("eyes_a", "head_a", (63, 149), (63, 142)), ("eyes_b", "head_b", (116.5, 51), (116.5, 44)), ("eyes_c", "head_c", (185.5, 97.5), (185.5, 90)),
    ("lid_a", "head_a", (63, 149), (63, 140)), ("lid_b", "head_b", (116.5, 51), (116.5, 42)), ("lid_c", "head_c", (185.5, 97.5), (185.5, 88)),
    ("wave", "body", (150, 150), (150, 90)),
    ("sole1", None, (56, 231), (56, 220)), ("sole2", None, (86, 243), (86, 232)), ("sole3", None, (122, 251), (122, 238)), ("sole4", None, (184, 245), (184, 232)), ("sole5", None, (207, 230), (207, 219)),
]
LEGS = []
LOOSE = [(n, a, k, 9.0) for n, a, k in (("al2", 0.12, 150.0), ("al3", 0.2, 130.0), ("as1", 0.14, 150.0), ("bl2", 0.12, 150.0), ("bl3", 0.2, 130.0), ("br2", 0.12, 150.0), ("br3", 0.2, 130.0), ("cl2", 0.12, 150.0), ("cl3", 0.2, 130.0), ("a4", 0.05, 190.0), ("b4", 0.05, 190.0), ("c4", 0.05, 190.0))]

ARM_A = [(0, 80), (90, 80), (90, 190), (97, 193.6), (100, 206), (103, 223), (94, 229), (80, 232.6), (69.6, 229), (61.2, 226.5), (54.3, 223), (49, 216.4), (40, 208), (28, 196), (0, 196)]
# La gobba scura dietro il collo davanti: e' del corpo.
BUMP = [(74, 193.4), (76, 184), (84, 176), (95, 170), (112, 166), (112, 190), (98, 190.6), (90, 192.4), (84, 194)]
# Il lobo piu' dietro sta sotto a tutto: ha un pezzo suo, e la pelle di sopra gli scorre davanti.
TOE = [(188, 205), (196, 206), (201, 206.4), (217, 214), (220, 232), (206, 236), (195.4, 232), (194.6, 222), (189, 213)]
# Le spalle tonde sotto il collo di mezzo: quando lui si piega si vedono loro, col contorno intero.
DOME = curve([(104, 168), (116, 158), (128, 151), (141, 148.4), (154, 151), (164, 158), (172, 168)], 8) + [(172, 200), (104, 200)]
LITTLE = [(20, 128), (34, 129.6), (46, 129.6), (51, 131.4), (55, 135), (53, 139), (48.6, 142), (44, 146), (20, 146)]
ARM_B = [(55, 0), (172, 0), (172, 158), (150, 157), (124, 158), (108, 166), (96, 160), (60, 60)]
ARM_C = [(172, 60), (256, 60), (256, 190), (224, 187), (206, 178), (190, 169), (180, 160), (166, 120)]
# Quello che A nasconde: i due piedi scuri di dietro, tondi in cima.
BACK = curve([(50, 230), (52, 216), (64, 206), (84, 203), (104, 204), (114, 214), (112, 240), (80, 244), (62, 240)], 6)
FACES = {"a": ((53.4, 148), (73.4, 151)), "b": ((108.4, 51.2), (124.6, 51.2)), "c": ((177.6, 96.4), (194.2, 98.6))}
BODY = ["body", "eye", "a1", "a2", "b1", "c1", "c2", "sole1", "sole2", "sole3", "sole4", "sole5"]
KEEP = {}


def near_to_inside(mask, much):
    """La forma senza il suo bordo."""
    return mask & ~near_to(~mask, much)


def build_parts(src):
    solid = src[..., 3] > 0.5
    ball = fw.disc(151.4, 188.2, 20.8, 20.6) & ((src[..., 1] > 0.42) & (src[..., 0] < 0.75) | fw.disc(151.4, 188, 17, 17))
    dot = near_to(fw.inside([(145, 180), (158.4, 180), (158.4, 193), (145, 193)]) & ((src[..., 1] < 0.32) | (src[..., 0] > 0.75)), 0.8) & ball
    clean = src.copy()
    clean[ball, :3] = np.array((40, 24, 44)) / 255.0
    eyes = {}
    for k, spots in FACES.items():
        hole = np.zeros_like(solid)
        for x, y in spots:
            w = 2.7 if k == "c" else 3.6
            hole |= fw.inside([(x - w, y - 3.8), (x + w, y - 3.8), (x + w, y + 3.8), (x - w, y + 3.8)])
        hole &= solid & ((src[..., :3].max(-1) < 0.5) | (src[..., 1] > src[..., 0]))
        eyes[k] = fw.own(f"eyes_{k}", [f"eyes_{k}"], INK).take_mask(src, hole)
        clean = fw.fill_from(clean, near_to(hole, 0.8) & solid)
    iris = fw.under(fw.own("iris_big", ["iris_big"], INK).take_mask(src, ball & ~dot), fw.blend(src, near_to(dot, 3.6) & ball), ball)
    pupil = fw.own("pupil_big", ["pupil_big"], INK).take_mask(src, dot)
    little = fw.own("little", ["as1", "head_a"], INK).take(src, LITTLE)
    arms = {}
    for k, shape, bones in (("a", ARM_A, ["al1", "al2", "al3"]), ("b", ARM_B, ["bl1", "bl2", "bl3", "br1", "br2", "br3"]), ("c", ARM_C, ["cl1", "cl2", "cl3"])):
        arm = fw.own(f"arm_{k}", BODY + [f"{k}{n}" for n in range(1, 5)] + [f"head_{k}"] + bones, INK)
        if k == "a":
            shape_ = fw.inside(shape) & ~fw.inside(BUMP)
        else:
            shape_ = fw.inside(shape)
        mine = solid & shape_ & ~(little.real[..., 3] > 0.5)
        reach = near_to(shape_, 3.0) & solid & ~(little.real[..., 3] > 0.5) & ~near_to(ball, 3.0)
        if k == "a":        # sotto il suo bordo ci sono i piedi scuri: li' niente bavero
            reach &= shape_ | fw.inside([(94, 192), (112, 192), (112, 222), (94, 222)])
        fw.under(arm, clean, reach)
        arms[k] = arm.take_mask(src, mine & ~sum(e.real[..., 3] > 0.5 for e in eyes.values()).astype(bool)) or arm
        KEEP[k] = mine
    # La radice del collo di mezzo sta sotto l'occhio, e l'occhio ha il suo cerchio: quando il corpo si schiaccia la piega finisce li' dietro.
    low_b, y = fw.inside(ARM_B) & (fw.grid()[1] > 146), fw.grid()[1]
    root = fw.own("root_b", arms["b"].bones, INK)
    fw.under(root, clean, solid & fw.inside(ARM_B) & (y > 139)).take_mask(src, KEEP["b"] & low_b)
    arms["b"].real[..., 3] *= ~low_b
    arms["b"].under[..., 3] *= y < 149
    around = fw.disc(151.4, 188.2, 24.6, 24.4) & solid
    ring = fw.under(fw.own("ring", ["eye"], INK), clean, around).take_mask(src, around & ~ball)
    for part in (root, arms["c"]):
        part.real[..., 3] *= ~around
    dark = clean.copy()
    behind = fw.inside(ARM_A) & fw.inside(BACK) & (fw.grid()[0] < 100)
    dark[behind, :3] = np.array(DARK) / 255.0
    whole = (solid & ~KEEP["a"] & ~KEEP["b"] & ~KEEP["c"] & ~(little.real[..., 3] > 0.5)) | behind | (solid & near_to(solid & ~KEEP["b"] & ~KEEP["c"] & ~KEEP["a"], 3.0) & ~(fw.inside(ARM_A) & ~fw.inside(BUMP)))
    whole |= solid & fw.inside(ARM_A) & (near_to(fw.inside(BUMP), 3.0) | (fw.grid()[0] > 92) & (fw.grid()[1] > 190))
    whole &= ~fw.inside(TOE) | near_to(solid & ~fw.inside(TOE), 3.0)
    top = fw.inside(curve([(178, 220), (177, 205), (184, 198), (194, 199), (202, 206), (208, 214), (196, 224), (184, 224)], 6)) & solid
    hidden = src.copy()
    hidden[..., :3] = np.array((204, 50, 142)) / 255.0
    hidden[~near_to_inside(top, 2.0), :3] = np.array(INK) / 255.0
    toe = fw.under(fw.own("toe", ["sole5", "body"], INK), hidden, top).take_mask(src, solid & fw.inside(TOE))
    dome = fw.inside(DOME) & solid
    top_edge = dome & ~near_to_inside(fw.inside(DOME), 2.2) & fw.inside(ARM_B)
    dark[top_edge, :3] = np.array(INK) / 255.0
    whole = (whole & ~(fw.inside(ARM_B) & solid)) | dome
    skin = fw.under(fw.own("skin", BODY, INK), dark, whole)
    skin.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [toe, *arms.values(), root, ring, little, iris, pupil, *eyes.values()])
    low, lid = fw.closed("big", 151.4, 187.6, 22.6, 22.4, 192, SKIN, SKIN, INK, light=LIGHT, line=4.4)
    glow = Part("show_glow", ["glow"], BLOCK, INK).fill(ellipse(151.4, 188.2, 21, 20.8), (196, 255, 214))
    wave = fw.surge(Part("show_wave", ["wave"], BLOCK, (58, 14, 62)), 150, 150, 86, 23, 84, (58, 14, 62), (240, 110, 190), (190, 255, 214), (164, 50, 146))
    lids = []
    for k, spots in FACES.items():
        part = Part(f"lid_{k}", [f"lid_{k}"], BLOCK, INK)
        for x, y in spots:
            part.fill(ellipse(x, y, 4.6, 4.6), SKIN).stroke([(x - 3.4, y), (x + 3.4, y + 0.2)], 2.6)
        lids.append(part)
    lids = dict(zip("abc", lids))
    parts = [toe, skin, root, ring, iris, glow, pupil, low, lid]
    for k in "cba":
        parts += [little] * (k == "a") + [arms[k], eyes[k], lids[k]]
    parts.append(wave)
    sweep(src, parts)
    KEEP["parts"] = parts
    return parts




def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "little":
        far = step(54, 42, x)
        w.add("as1", far).add("head_a", 1 - far)
        return
    if part.name == "ring":
        w.add("eye", 1.0 + 0.0 * x)
        return
    if part.name == "toe":
        up = step(212, 200, y) * step(206, 196, x)
        w.add("body", up).add("sole5", 1 - up)
        return
    if part.name.startswith(("arm_", "root_")):
        k = part.name[-1]
    else:       # il corpo: di chi e' ogni punto lo dice dove sta
        k = None
    a = step(112, 84, x - 0.2 * np.maximum(212 - y, 0)) * (y > 186) * step(236, 222, y + 0.12 * (x - 60)) if k is None else (k == "a") * 1.0
    b = 0.0 * y
    c = step(176, 200, x + 0.1 * (200 - y)) * step(212, 198, y) if k is None else (k == "c") * 1.0
    if k == "a":
        a = step(112, 84, x - 0.2 * np.maximum(212 - y, 0))
        a = np.where(y < 188, 1.0, a)
        solid = step(172, 160, y - 0.25 * (x - 62)) * step(38, 46, x + 0.5 * np.maximum(150 - y, 0)) * step(108, 122, y + 0.0 * x)
        lobe = np.clip(step(140, 124, y - 0.35 * (62 - x)), 0, 1)
        lobe = np.maximum(lobe, step(46, 38, x) * (y < 142))
        w.chain(["al1", "al2", "al3"], 4.0, a * lobe)
        head = step(174, 160, y - 0.3 * (x - 62)) * (1 - lobe)
        w.add("head_a", a * head)
        w.chain(["a1", "a2", "a3", "a4"], 4.0, a * (1 - lobe) * (1 - head))
    elif k == "b":
        b = step(163, 139, y + 0.2 * np.abs(x - 140))
        left, right = step(46, 34, y - 0.3 * (104 - x)) * step(114, 108, x), step(124, 134, x + 0.2 * (40 - y)) * step(56, 48, y)
        lobes = np.maximum(left, right)
        w.chain(["bl1", "bl2", "bl3"], 4.0, b * left)
        w.chain(["br1", "br2", "br3"], 4.0, b * right * (1 - left))
        lobes = left + right * (1 - left)
        head = step(78, 64, y) * (1 - lobes)
        w.add("head_b", b * head)
        w.chain(["b1", "b2", "b3", "b4"], 4.0, b * (1 - lobes) * (1 - head))
    elif k == "c":
        c = np.where(y < 186, step(176, 200, x + 0.1 * (200 - y) + 1.2 * np.maximum(168 - y, 0)), step(176, 200, x + 0.1 * (200 - y)))
        lobe = step(192, 204, x + 0.35 * (92 - y)) * step(112, 104, y - 0.55 * np.maximum(x - 206, 0))
        w.chain(["cl1", "cl2", "cl3"], 4.0, c * lobe)
        head = step(124, 110, y) * (1 - lobe)
        w.add("head_c", c * head)
        w.chain(["c1", "c2", "c3", "c4"], 4.0, c * (1 - lobe) * (1 - head))
    else:
        w.chain(["a1", "a2"], 4.0, a)
        w.add("b1", b * (1 - a))
        w.chain(["c1", "c2"], 4.0, c * (1 - a) * (1 - b))
    left = np.clip(1 - w.w.sum(1), 0, 1)
    ring = step(40, 25, np.hypot(x - 151, y - 187))
    if k:       # i colli non toccano i piedi: gli scorrono davanti
        w.add("eye", left * ring).add("body", left * (1 - ring))
        return
    # I piedi: ogni lobo di sotto e' il suo.
    feet = {"sole1": (54, 228, 17, 13), "sole2": (88, 238, 27, 14), "sole3": (128, 238, 21, 20), "sole4": (184, 234, 20, 17), "sole5": (206, 221, 16, 14)}
    got = {n: step(1.3, 0.72, np.hypot((x - cx) / rx, (y - cy) / ry)) for n, (cx, cy, rx, ry) in feet.items()}
    total = sum(got.values())
    scale = 0.94 / np.maximum(total, 1.0)
    for n, g in got.items():
        w.add(n, left * g * scale)
    left = left * (1 - total * scale)
    w.add("eye", left * ring).add("body", left * (1 - ring))


def clips():
    r = fw.Worm(BONES, middle=(140, 180), hip=(200, 236), shoulder=(80, 240))
    return rig_flatworm_court.clips(r, *fw.cloud(__import__("rig_planaria_3"), KEEP["parts"]))
