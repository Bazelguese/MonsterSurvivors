"""Ricetta della planaria, stadio 1: un lumacone di gomma rosa con due lobi a corno e un occhietto sul fianco che fa per conto suo.
Il corpo e' un pezzo solo, sopra una pianta fatta di cinque suole. Si sforna con python3 tools/rig_bake.py planaria_1."""

import numpy as np

import rig_flatworm as fw
import rig_flatworm_gum
import rig_moves
from rig_core import Part, curve, ellipse, near_to, step
from rig_dots import sweep

NAME = "planaria_1"
PICTURE = "planaria_1"
BLOCK = 1.0
INK = (4, 0, 4)
SKIN, LIGHT, DEEP = (243, 91, 115), (252, 128, 154), (194, 54, 94)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (112, 240), (112, 200)),
    ("hips", "body", (168, 224), (200, 212)),
    ("tail1", "hips", (206, 204), (226, 188)), ("tail2", "tail1", (226, 188), (230, 166)), ("tail3", "tail2", (230, 166), (214, 146)), ("tail4", "tail3", (214, 146), (184, 154)),
    ("chest", "body", (94, 208), (90, 168)),
    ("head", "chest", (88, 162), (76, 112)),
    ("ln1", "head", (106, 84), (124, 67)), ("ln2", "ln1", (124, 67), (146, 61)), ("ln3", "ln2", (146, 61), (165, 47)), ("ln4", "ln3", (165, 47), (169, 31)), ("ln5", "ln4", (169, 31), (151, 17)),
    ("lf1", "head", (48, 80), (54, 62)), ("lf2", "lf1", (54, 62), (70, 48)), ("lf3", "lf2", (70, 48), (90, 38)), ("lf4", "lf3", (90, 38), (97, 24)), ("lf5", "lf4", (97, 24), (87, 6)),
    ("iris_near", "head", (92, 128), (92, 118)), ("iris_far", "head", (27, 118), (27, 108)),
    *fw.lid_bones("near", "head", 92, 128, 19, 131), *fw.lid_bones("far", "head", 28.8, 118, 14.6, 121),
    ("chin", "head", (80, 166), (80, 150)), ("mouth", "head", (51, 138), (51, 130)), ("oh", "head", (51, 139), (51, 130)),
    ("bud", "hips", (180, 215), (180, 200)), ("iris_bud", "bud", (181.4, 214), (181.4, 206)), *fw.lid_bones("bud", "bud", 181.6, 214, 8.6, 215.4),
    ("bubble", "body", (46, 139), (46, 105)),
    ("twin", "body", (104, 196), (92, 130)),
    ("sole1", None, (42, 233), (42, 222)), ("sole2", None, (82, 244), (82, 232)), ("sole3", None, (130, 250), (130, 238)), ("sole4", None, (174, 246), (174, 234)), ("sole5", None, (212, 234), (212, 222)),
]
LEGS = []
LOOSE = [(n, a, k, d) for side in ("ln", "lf") for n, a, k, d in ((f"{side}2", 0.08, 190.0, 11.0), (f"{side}3", 0.12, 170.0, 10.0), (f"{side}4", 0.16, 150.0, 9.0), (f"{side}5", 0.2, 130.0, 8.0))] + [("tail2", 0.1, 170.0, 10.0), ("tail3", 0.16, 150.0, 9.0), ("tail4", 0.22, 130.0, 8.0)]

# Dove i lobi si staccano dalla testa: di qua e di la' del taglio si muovono uguale, quindi non si apre niente.
NEAR_ROOT, NEAR_WAY = (86.0, 73.0), (0.49, -0.87)
FAR_ROOT, FAR_WAY = (24.0, 88.0), (-0.294, -0.956)
LOBE_NEAR = [(86, 73), (123, 94), (140, 100), (200, 90), (200, 0), (126, 0), (113, 46), (92, 62)]
LOBE_FAR = [(10, 92.3), (24, 88), (76, 72), (88, 71), (92, 62), (113, 46), (126, 0), (10, 0)]
# La testa e' davanti al petto, tagliata lungo la mascella; il bordo del mento spunta da sotto solo quando si china (osso chin).
JAW = curve([(20, 150), (33, 154), (44, 160), (60, 165), (80, 168.4), (100, 168.4), (118, 164), (132, 156), (146, 148)], 6)
FACE = [(0, 40), (0, 150)] + JAW + [(150, 40)]
CHIN = curve([(28, 122), (31, 146), (44, 159.6), (60, 164.6), (80, 168), (100, 168), (118, 163.6), (130, 154), (132, 140)], 6) + [(112, 104), (60, 104)]
BOTTOM = ([20, 34, 44, 60, 80, 104, 130, 150, 176, 196, 214, 224], [231, 232, 234, 240, 245, 250, 253, 252, 247, 241, 237, 230])
SOLES = (42.0, 82.0, 130.0, 174.0, 212.0)


def build_parts(src):
    eye_near = fw.green(src) & fw.disc(92, 128, 19.5, 17.5) | (fw.disc(92, 128, 15.5, 13.5))
    eye_far = (fw.green(src) | (src[..., :3].min(-1) > 0.6)) & fw.disc(27, 118, 9.5, 14.5) & (src[..., 3] > 0.5)
    eye_bud = fw.disc(181.8, 214, 7.8, 5.8)
    smile = fw.inside([(38, 130), (46, 130), (52, 137), (56, 137), (58, 133), (64, 133), (64, 141), (58, 146), (46, 146), (38, 138)]) & (src[..., 0] < 0.86)
    clean = src.copy()
    for eye in (eye_near, eye_far, eye_bud):
        clean[eye, :3] = np.array(INK) / 255.0
    clean = fw.fill_from(clean, near_to(smile, 1.0))
    whole = src[..., 3] > 0.5
    lobe_near, lobe_far = fw.own("lobe_near", [f"ln{k}" for k in range(1, 6)] + ["head"], INK).take(src, LOBE_NEAR), fw.own("lobe_far", [f"lf{k}" for k in range(1, 6)] + ["head"], INK).take(src, LOBE_FAR)
    irises = [fw.own("iris_near", ["iris_near"], INK).take_mask(src, eye_near), fw.own("iris_far", ["iris_far"], INK).take_mask(src, eye_far), fw.own("iris_bud", ["iris_bud"], INK).take_mask(src, eye_bud)]
    mouth = fw.own("mouth", ["mouth"], INK).take_mask(src, smile)
    skin = fw.under(fw.own("skin", ["body", "chest", "head", "hips", "tail1", "tail2", "tail3", "tail4", "bud", "sole1", "sole2", "sole3", "sole4", "sole5"], INK), clean, whole & (lobe_near.real[..., 3] <= 0.5) & (lobe_far.real[..., 3] <= 0.5))
    face = fw.under(fw.own("face", ["head", "chest"], INK), clean, whole & fw.inside(FACE) & (near_to(skin.under[..., 3] > 0.5, 3.0)))
    face.take_rest(src, FACE, [lobe_near, lobe_far, mouth, *irises])
    chin = Part("show_chin", ["chin"], BLOCK, INK).fill(CHIN, SKIN).stroke(CHIN[:-2], 4.6)
    skin.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [lobe_near, lobe_far, face, mouth, *irises])
    low, lid = fw.closed("near", 92, 128, 20.5, 19, 131, SKIN, SKIN, INK, light=LIGHT, line=3.6)
    low_far, lid_far = fw.closed("far", 28.8, 118, 8.8, 14.6, 121, SKIN, SKIN, INK, line=3.4, sag=0.4)
    low_bud, lid_bud = fw.closed("bud", 181.6, 214, 9.6, 8.6, 215.4, (249, 100, 132), (249, 100, 132), INK, line=2.4, sag=0.6)
    oh = Part("show_oh", ["oh"], BLOCK, INK).fill(ellipse(51, 139, 9.4, 8.6), (112, 22, 58), line=3.4).fill(ellipse(50, 142.4, 5.6, 3.6), (246, 120, 150))
    ball = fw.bubble(Part("show_bubble", ["bubble"], BLOCK, (58, 14, 62)), 46, 139, 36, (222, 112, 204), (255, 214, 246), (150, 62, 158), (58, 14, 62))
    twin = Part("show_twin", ["twin"], BLOCK, INK)
    fw.under(twin, src, whole & fw.inside([(0, 0), (200, 0), (200, 90), (150, 118), (150, 200), (60, 200), (52, 170), (0, 160)]))
    parts = [twin, lobe_far, skin, chin, face, irises[1], low_far, lid_far, irises[0], low, lid, irises[2], low_bud, lid_bud, mouth, oh, lobe_near, ball]
    sweep(src, parts)
    KEEP["parts"] = parts
    return parts


KEEP = {}


def weigh(part, w):
    x, y = w.x, w.y
    if part.name in ("lobe_near", "lobe_far"):
        key, root, way = ("ln", NEAR_ROOT, NEAR_WAY) if part.name == "lobe_near" else ("lf", FAR_ROOT, FAR_WAY)
        far = step(2, 38, (x - root[0]) * way[0] + (y - root[1]) * way[1])
        w.chain([f"{key}{k}" for k in range(1, 6)], 4.0, far)
        w.add("head", 1 - far)
        return
    # Il corpo: davanti petto e testa, dietro il sedere e la coda, sotto le suole; si sfumano una nell'altra come gomma.
    back = np.maximum(step(128, 178, x), step(114, 168, x) * (y > 100) * step(150, 175, y))
    tail = step(190, 214, x + 0.35 * np.maximum(200 - y, 0)) * step(232, 206, y)
    tail = np.maximum(tail, step(166, 174, x) * step(170, 160, y))
    top = step(195, 164, y)
    chest = step(234, 202, y)
    w.chain(["tail1", "tail2", "tail3", "tail4"], 4.0, tail)
    left = 1 - tail
    w.add("hips", left * back * step(246, 214, y))
    w.add("body", left * back * (1 - step(246, 214, y)))
    w.add("head", left * (1 - back) * top).add("chest", left * (1 - back) * (1 - top) * chest).add("body", left * (1 - back) * (1 - top) * (1 - chest))
    # Il rigonfiamento dell'occhietto.
    bump = step(22, 9, np.hypot(x - 181, y - 214))
    w.w *= (1 - bump)[:, None]
    w.add("bud", bump)
    # La pianta.
    sole = 0.92 * step(30, 5, np.interp(x, *BOTTOM) - y)
    w.w *= (1 - sole)[:, None]
    near = np.clip(np.stack([1 - np.abs(x - at) / 48.0 for at in SOLES], 1), 0.0, 1) ** 1.5 + 1e-6
    near[:, 0] += (x < SOLES[0]) * 2.0
    near[:, -1] += (x > SOLES[-1]) * 2.0
    near /= near.sum(1, keepdims=True)
    for k in range(5):
        w.add(f"sole{k + 1}", sole * near[:, k])


def clips():
    r = fw.Worm(BONES, middle=(104, 170), hip=(180, 236), shoulder=(60, 238))
    return rig_flatworm_gum.clips(r, *fw.cloud(__import__("rig_planaria_1"), KEEP["parts"]))
