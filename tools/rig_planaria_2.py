"""Ricetta della planaria, stadio 2: un collo lungo da serpente, una testa che sorride e un occhio grande sul fianco che ha idee sue.
Il corpo e' un pezzo solo, sopra una pianta di cinque suole. Si sforna con python3 tools/rig_bake.py planaria_2."""

import numpy as np

import rig_flatworm as fw
import rig_flatworm_charm
import rig_moves
from rig_core import Part, curve, ellipse, near_to, step
from rig_dots import sweep

NAME = "planaria_2"
PICTURE = "planaria_2"
BLOCK = 1.0
INK = (4, 0, 4)
SKIN, LIGHT = (254, 112, 142), (255, 156, 176)
MINT, GLOW = (87, 226, 150), (190, 255, 214)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (124, 244), (124, 206)),
    ("hips", "body", (172, 236), (196, 226)),
    ("tail1", "hips", (196, 226), (212, 204)), ("tail2", "tail1", (212, 204), (213, 178)), ("tail3", "tail2", (213, 178), (198, 158)), ("tail4", "tail3", (198, 158), (170, 163)),
    ("n1", "body", (100, 208), (105, 188)), ("n2", "n1", (105, 188), (106, 168)), ("n3", "n2", (106, 168), (103, 150)), ("n4", "n3", (103, 150), (96, 132)),
    ("head", "n4", (96, 132), (78, 100)),
    ("ln1", "head", (102, 82), (122, 67)), ("ln2", "ln1", (122, 67), (147, 67)), ("ln3", "ln2", (147, 67), (172, 71)), ("ln4", "ln3", (172, 71), (195, 66)), ("ln5", "ln4", (195, 66), (211, 32)),
    ("lf1", "head", (52, 84), (55, 64)), ("lf2", "lf1", (55, 64), (69, 52)), ("lf3", "lf2", (69, 52), (90, 46)), ("lf4", "lf3", (90, 46), (112, 37)), ("lf5", "lf4", (112, 37), (121, 6)),
    ("iris_near", "head", (98.5, 109), (98.5, 100)), ("pupil_near", "head", (98.5, 107), (98.5, 100)),
    ("iris_far", "head", (36.5, 106), (36.5, 98)), ("pupil_far", "head", (37, 105), (37, 98)),
    *fw.lid_bones("near", "head", 98.5, 109, 13.6, 112), *fw.lid_bones("far", "head", 36.4, 106, 11, 108.6),
    ("chin", "head", (72, 140), (72, 126)), ("mouth", "head", (62, 112), (62, 104)), ("oh", "head", (62, 113), (62, 104)),
    ("bulge", "body", (146, 218), (146, 180)),
    ("glow", "bulge", (145, 196.6), (145, 180)), ("iris_big", "bulge", (145, 196.6), (145, 180)), ("pupil_big", "bulge", (149.6, 195), (149.6, 184)), *fw.lid_bones("big", "bulge", 145, 196.6, 20.4, 201),
    ("wave", "body", (90, 166), (90, 120)),
    ("sole1", None, (56, 236), (56, 224)), ("sole2", None, (92, 247), (92, 235)), ("sole3", None, (130, 252), (130, 240)), ("sole4", None, (168, 246), (168, 234)), ("sole5", None, (202, 236), (202, 224)),
]
LEGS = []
LOOSE = [(n, a, k, d) for side in ("ln", "lf") for n, a, k, d in ((f"{side}2", 0.08, 170.0, 10.0), (f"{side}3", 0.12, 150.0, 9.0), (f"{side}4", 0.16, 130.0, 8.0), (f"{side}5", 0.2, 120.0, 8.0))] + [("tail2", 0.1, 160.0, 10.0), ("tail3", 0.16, 140.0, 9.0), ("tail4", 0.22, 120.0, 8.0), ("bulge", 0.05, 200.0, 11.0)]

NEAR_ROOT, NEAR_WAY = (90.0, 74.0), (0.62, -0.78)
FAR_ROOT, FAR_WAY = (46.0, 82.0), (0.05, -1.0)
LOBE_NEAR = [(83, 77), (90, 72.6), (96, 80), (105, 89), (112, 86.4), (117, 84.4), (122, 88), (240, 100), (240, 14), (196, 14), (190, 44), (132, 44), (124, 50.6), (116, 53.2), (108, 56), (99, 62), (90, 66)]
LOBE_FAR = [(40, 82), (52, 82.4), (59, 81), (62.4, 76), (65, 70), (76, 64), (90, 66), (99, 62), (108, 56), (116, 53.2), (124, 50.6), (132, 44), (140, 0), (100, 0), (40, 40)]
# La testa sta davanti al collo, tagliata sotto la mascella.
JAW = curve([(34, 122), (44, 129), (56, 135.6), (68, 139.6), (80, 140.4), (94, 138), (108, 134), (122, 129), (134, 124)], 6)
FACE = [(0, 40), (0, 122)] + JAW + [(140, 40)]
CHIN = curve([(38, 112), (42, 124), (50, 131), (60, 135.8), (69, 138.8), (80, 139.6), (90, 137.4), (97, 132)], 6) + [(92, 104), (56, 100)]
TAIL = [(163.6, 146), (240, 140), (240, 252), (200, 252), (192, 214), (184, 200), (177, 186), (176, 172), (163.6, 171.2)]
TAIL_FREE = [(163.6, 146), (240, 140), (240, 214), (207, 214), (198, 198), (191, 189), (181, 188), (178, 172), (163.6, 171.2)]
BOTTOM = ([36, 46, 54, 64, 80, 112, 130, 146, 160, 176, 192, 206, 216, 224], [233, 234, 236, 240, 246, 250, 252, 252, 247, 244, 240, 234, 224, 210])
# Il collo e' un pezzo suo, che scorre davanti al petto: sotto, il tronco ha le spalle tonde col loro contorno, e la piega non lo strappa.
NECK = [(0, 0), (140, 0), (140, 150), (142.6, 164.6), (137, 168), (130, 184), (120, 197), (104, 204), (90, 198), (83, 186), (80, 174), (74, 171), (0, 171)]
DOME = curve([(77, 184), (77.6, 172), (90, 166.4), (106, 163), (122, 162), (134, 163.6), (146, 168)], 8) + [(146, 256), (77, 256)]
SOLES = (56.0, 92.0, 130.0, 168.0, 202.0)
TRUNK = ["body", "hips", "tail1", "tail2", "tail3", "tail4", "bulge", "sole1", "sole2", "sole3", "sole4", "sole5"]
ALL = ["body", "hips", "tail1", "tail2", "tail3", "tail4", "n1", "n2", "n3", "n4", "head", "bulge", "sole1", "sole2", "sole3", "sole4", "sole5"]
KEEP = {}


def build_parts(src):
    solid = src[..., 3] > 0.5
    ball = {"near": (98.5, 109, 13.4, 12.6), "far": (36.4, 105.8, 6.0, 9.4), "big": (145, 196.6, 18.6, 18.8)}
    eyes = {k: fw.disc(*v) & solid & ((src[..., :3].max(-1) > 0.36) | fw.disc(v[0], v[1], v[2] * 0.8, v[3] * 0.8)) for k, v in ball.items()}
    pupils = {"near": fw.inside([(92, 100.4), (105.2, 100.4), (105.2, 113.6), (92, 113.6)]), "far": fw.inside([(33.6, 101.6), (40.4, 101.6), (40.4, 108.6), (33.6, 108.6)]), "big": fw.inside([(140, 186), (159, 186), (159, 204.4), (140, 204.4)])}
    pupils = {k: near_to(m & (src[..., 1] < 0.32) & solid, 1.0) & eyes[k] for k, m in pupils.items()}
    smile = fw.inside([(48, 106), (54, 106), (58, 112), (66, 112), (70, 106), (76, 106), (76, 113), (70, 117), (54, 117), (48, 113)]) & (src[..., 1] < 0.36)
    clean = src.copy()
    for eye in eyes.values():
        clean[eye, :3] = np.array(INK) / 255.0
    clean = fw.fill_from(clean, near_to(smile, 1.0))
    lobe_near, lobe_far = fw.own("lobe_near", [f"ln{k}" for k in range(1, 6)] + ["head"], INK).take(src, LOBE_NEAR), fw.own("lobe_far", [f"lf{k}" for k in range(1, 6)] + ["head"], INK).take(src, LOBE_FAR)
    irises, black = {}, {}
    for k in eyes:
        filled = fw.blend(src, near_to(pupils[k], 2.0) & eyes[k])
        irises[k] = fw.under(fw.own(f"iris_{k}", [f"iris_{k}"], INK).take_mask(src, eyes[k] & ~pupils[k]), filled, eyes[k])
        black[k] = fw.own(f"pupil_{k}", [f"pupil_{k}"], INK).take_mask(src, pupils[k])
    mouth = fw.own("mouth", ["mouth"], INK).take_mask(src, smile)
    away = [lobe_near, lobe_far, mouth, *irises.values(), *black.values()]
    lobes = (lobe_near.real[..., 3] > 0.5) | (lobe_far.real[..., 3] > 0.5)
    dome, y = fw.inside(DOME), fw.grid()[1]
    trunk = solid & ~lobes & ~fw.inside(TAIL_FREE) & (dome | ~near_to(fw.inside(NECK), 0.4))
    shoulders = clean.copy()
    edge = dome & near_to(~dome, 2.0) & solid & fw.inside(NECK)
    shoulders[edge, :3] = np.array(INK) / 255.0
    skin = fw.under(fw.own("skin", TRUNK, INK), shoulders, trunk)
    neck = fw.under(fw.own("neck", ALL, INK), clean, solid & ~lobes & fw.inside(NECK))
    face = fw.under(fw.own("face", ALL, INK), clean, solid & fw.inside(FACE) & near_to(solid & ~lobes, 3.0))
    face.take_rest(src, FACE, away)
    # La punta della coda quasi tocca il dorso dell'occhio: e' un pezzo a parte, cosi' non resta appiccicata.
    tail = fw.under(fw.own("tail", ALL, INK), clean, solid & (fw.inside(TAIL) & ~fw.inside(FACE) | near_to(fw.inside(TAIL), 5.0) & (y > 190))).take(src, TAIL)
    # Il cerchio scuro dell'occhio sta davanti al collo: se lui si piega indietro, gli passa dietro.
    around = fw.disc(145.2, 196.6, 24.2, 24.2) & solid
    ring = fw.under(fw.own("ring", ["bulge"], INK), clean, around).take_mask(src, around & ~eyes["big"])
    chin = Part("show_chin", ["chin"], BLOCK, INK).fill(CHIN, (236, 110, 150)).stroke(CHIN[:-2], 4.4)
    neck.take_rest(src, NECK, [face, tail, ring, *away])
    skin.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [face, tail, neck, ring, *away])
    low, lid = fw.closed("near", 98.5, 109, 14.6, 13.6, 112, SKIN, SKIN, INK, light=LIGHT, line=3.2, sag=0.8)
    low_far, lid_far = fw.closed("far", 36.4, 106, 6.2, 11, 108.6, SKIN, SKIN, INK, line=3.0, sag=0.2)
    low_big, lid_big = fw.closed("big", 145, 196.6, 20.6, 20.4, 201, SKIN, SKIN, INK, light=LIGHT, line=4.0)
    oh = Part("show_oh", ["oh"], BLOCK, INK).fill(ellipse(62, 113, 9.0, 8.4), (104, 24, 62), line=3.4).fill(ellipse(61, 116.4, 5.4, 3.4), (250, 130, 158))
    glow = Part("show_glow", ["glow"], BLOCK, INK).fill(ellipse(145, 196.6, 18.8, 18.8), GLOW)
    wave = fw.surge(Part("show_wave", ["wave"], BLOCK, (58, 14, 62)), 112, 166, 74, 22, 80, (58, 14, 62), (226, 116, 206), (190, 255, 214), (150, 62, 158))
    parts = [wave, lobe_far, tail, skin, neck, chin, face, irises["far"], black["far"], low_far, lid_far, irises["near"], black["near"], low, lid, mouth, oh, ring, irises["big"], glow, black["big"], low_big, lid_big, lobe_near]
    sweep(src, parts)
    KEEP["parts"] = parts
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name in ("lobe_near", "lobe_far"):
        key, root, way = ("ln", NEAR_ROOT, NEAR_WAY) if part.name == "lobe_near" else ("lf", FAR_ROOT, FAR_WAY)
        far = step(2, 34, (x - root[0]) * way[0] + (y - root[1]) * way[1])
        w.chain([f"{key}{k}" for k in range(1, 6)], 4.0, far)
        w.add("head", 1 - far)
        return
    if part.name == "ring":
        w.add("bulge", 1.0 + 0.0 * x)
        return
    # Su il collo e la testa, in mezzo il rigonfiamento dell'occhio, dietro il sedere e la coda, sotto le suole.
    tail = step(188, 208, x) * step(234, 214, y)
    tail = np.maximum(tail, step(175, 185, x) * step(208, 186, y))
    tail = np.maximum(tail, step(161, 165, x) * step(171.5, 169.5, y))
    w.chain(["tail1", "tail2", "tail3", "tail4"], 4.0, tail)
    left = 1 - tail
    neck = step(204, 170, y + 0.35 * np.maximum(x - 112, 0)) * step(150, 126, x + 0.25 * np.maximum(y - 150, 0))
    neck = np.where(y < 150, 1.0, neck) * (part.name != "skin")
    solid_head = step(154, 122, y - 0.12 * (x - 90) - 0.45 * np.maximum(84 - x, 0))
    w.chain(["n1", "n2", "n3", "n4"], 5.0, left * neck * (1 - solid_head))
    w.add("head", left * neck * solid_head)
    left = left * (1 - neck)
    back = step(150, 196, x)
    w.add("hips", left * back).add("body", left * (1 - back))
    bump = step(45, 24, np.hypot(x - 146, y - 196)) * (1 - tail)
    w.w *= (1 - bump)[:, None]
    w.add("bulge", bump)
    sole = 0.92 * step(28, 5, np.interp(x, *BOTTOM) - y) * step(150, 200, y)
    w.w *= (1 - sole)[:, None]
    near = np.clip(np.stack([1 - np.abs(x - at) / 46.0 for at in SOLES], 1), 0.0, 1) ** 1.5 + 1e-6
    near[:, 0] += (x < SOLES[0]) * 2.0
    near[:, -1] += (x > SOLES[-1]) * 2.0
    near /= near.sum(1, keepdims=True)
    for k in range(5):
        w.add(f"sole{k + 1}", sole * near[:, k])


def clips():
    r = fw.Worm(BONES, middle=(126, 180), hip=(180, 244), shoulder=(60, 240))
    return rig_flatworm_charm.clips(r, *fw.cloud(__import__("rig_planaria_2"), KEEP["parts"]))
