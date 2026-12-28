"""Ricetta di Scossetto (scoiattolo, stadio 1): un batuffolo seduto, con un pelo enorme che dalla fronte gli gira dietro fino a
terra. I lampi nel pelo sono pezzi a parte: quando si scarica si spengono. Si sforna con python3 tools/rig_bake.py scossetto."""

import numpy as np
from PIL import Image, ImageFilter

import rig_moves
import rig_squirrel_battery
from rig_core import Part, ellipse, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "scoiattolo_1"
PICTURE = "scoiattolo_1"
BLOCK = 1.0
INK = (20, 13, 4)
INK_MAX = 0.088
INK_REACH = 5.0
SPUR = 6.0
TIDY = True
CRUMBS = 4
SKIN, SKIN_DARK = (92, 83, 85), (57, 47, 45)
ROLES = rig_moves.ROLES
MIDDLE = (124, 142)

BONES = [
    ("body", None, (112, 236), (106, 165)),
    ("fur", "body", (124, 176), (140, 60)),
    ("tail1", "fur", (150, 214), (208, 160)), ("tail2", "tail1", (206, 160), (200, 84)), ("tail3", "tail2", (200, 84), (150, 24)),
    ("head", "body", (92, 158), (76, 104)),
    ("crest", "head", (92, 100), (56, 40)),
    ("zap1", "crest", (90, 74), (90, 40)), ("zap2", "tail1", (158, 186), (166, 146)), ("zap3", "crest", (35, 96), (24, 86)),
    ("ear_near", "head", (104, 106), (110, 82)),
    ("lid_far", "head", (40, 116), (40, 136)), ("lid_near", "head", (83, 110), (83, 141)),
    ("arm1", "body", (114, 168), (110, 192)), ("arm2", "arm1", (110, 192), (98, 212)),
    ("armf1", "body", (80, 172), (72, 192)), ("armf2", "armf1", (72, 192), (70, 212)),
    ("hn1", "body", (134, 194), (126, 222)), ("hn2", "hn1", (126, 222), (126, 243)), ("hn3", "hn2", (126, 243), (102, 250)),
    ("hf1", "body", (78, 194), (70, 221)), ("hf2", "hf1", (70, 221), (72, 238)), ("hf3", "hf2", (72, 238), (52, 243)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near", 0.25, 180.0, 11.0)]

FUR = [(28, 56), (54, 20), (104, 4), (160, 0), (200, 14), (202, 44), (190, 56), (214, 70), (226, 110), (234, 128), (232, 170), (214, 206), (212, 218), (180, 240), (174, 248), (150, 246), (156, 236), (160, 212), (152, 184), (134, 164), (108, 148), (114, 128), (112, 112), (120, 98), (108, 80), (96, 90), (72, 100), (58, 108), (49, 116), (41, 106), (30, 92)]
HEAD = [(31, 104), (38, 101), (42, 108), (49, 116), (58, 107), (72, 99), (90, 94), (102, 104), (112, 112), (115, 130), (108, 148), (98, 158), (82, 163), (48, 164), (36, 154), (31, 140)]
ARM = [(96, 178), (104, 168), (114, 164), (121, 172), (127, 186), (124, 193), (118, 198), (108, 204), (105, 212), (98, 217), (92, 212), (92, 202), (97, 194), (105, 188), (100, 182)]
FAR_ARM = [(58, 184), (66, 182.5), (70.5, 187), (74, 189), (75.5, 187), (78, 187), (80.5, 191), (81, 196), (79.6, 199), (79.6, 207), (77, 212), (72, 214), (66, 212.5), (63, 208), (61, 203), (57, 203)]
LEG = [(104, 208), (112, 200), (120, 193), (130, 190), (142, 190), (154, 188), (160, 198), (162, 210), (159, 226), (152, 238), (146, 243), (136, 250), (122, 256), (98, 256), (94, 248), (98, 240), (108, 239), (102, 228), (102, 216)]
FAR_LEG = [(54, 208), (57, 203), (62, 206), (72, 215), (78, 211), (79.6, 206), (80, 196), (86.5, 196), (86.5, 212), (84, 226), (92, 240), (84, 245), (70, 248), (48, 247), (47, 238), (56, 230), (53, 218)]
SPOTS = [(40.5, 100), (41, 60), (74, 40), (112, 36), (124, 33), (150, 60), (150, 92), (112, 97), (60, 98)]


def lightning(src, spark, points, far=9):
    """I lampi dentro una forma, con l'alone caldo che hanno intorno: se restasse nel pelo, da spenti se ne vedrebbe il fantasma."""
    spark = spark & (poly_mask(points) > 0.5)
    near = np.asarray(Image.fromarray((spark * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(far * 2 * src.shape[1] // 256 // 2 * 2 + 1))) > 127
    warm = (src[..., 0] - src[..., 2] > 0.025) & (src[..., 0] > 0.11)
    return spark | (near & warm & (poly_mask(points) > 0.5))


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    spark = (src[..., 0] > 0.68) & (src[..., 1] > 0.5) & (src[..., 2] < src[..., 0] * 0.92)
    skin = lambda c: (c[..., 0] > 0.15) & (c[..., 0] >= c[..., 2]) & (c[..., 0] < 0.5)
    dark = lambda c: (c[..., 0] < 0.3) & (c[..., 2] > c[..., 0] - 0.01)
    zap1 = new("zap1", ["zap1"]).reach(outlined=False, exact=True, grow=0.0)
    zap1.take_mask(src, lightning(src, spark, SPOTS))
    zap2 = new("zap2", ["zap2"]).reach(outlined=False, exact=True, grow=0.0)
    zap2.take_mask(src, lightning(src, spark, [(120, 136), (190, 136), (190, 200), (160, 206), (152, 184), (135, 161), (120, 150)]))
    # La scintilla che scappa dalla fronte sta per conto suo: ingrandendosi con gli altri volerebbe via dalla faccia.
    zap3 = new("zap3", ["zap3"]).reach(outlined=False, exact=True, grow=0.0)
    zap3.take_mask(src, (poly_mask([(20, 82), (35.5, 82), (35.5, 100), (20, 100)]) > 0.5) & spark)
    zaps = [zap1, zap2, zap3]
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(60, 216), (62, 198), (80, 192), (94, 206), (90, 226), (74, 230)]), like=skin)
    hf.take(src, FAR_LEG)
    hn = new("hind_near", ["body", "hn1", "hn2", "hn3"]).reach(smooth_shape([(106, 214), (110, 190), (132, 180), (156, 190), (158, 214), (132, 226)]), like=skin, outlined=False)
    hn.take(src, LEG)
    arm = new("arm", ["arm1", "arm2"]).reach(smooth_shape([(102, 180), (104, 160), (118, 156), (126, 170), (122, 188), (108, 192)]), like=skin, outlined=False)
    arm.take(src, ARM)
    # Il braccio di la' e' solo la zampa bruna: il pelo blu li' sopra e' il petto, che la copre. Alzandola esce da sotto il pelo.
    far_arm = new("arm_far", ["armf1", "armf2"]).reach(smooth_shape([(64, 194), (69, 174), (79, 166), (90, 170), (88, 186), (80, 198)]), like=skin, exact=True, grow=0.0)
    far_arm.take(src, FAR_ARM)
    head = new("head", ["head"]).reach(smooth_shape([(40, 112), (52, 98), (80, 88), (104, 92), (112, 112), (100, 130), (60, 124)]), like=skin)
    head.take(src, HEAD)
    ear = new("ear_near", ["ear_near"]).reach(smooth_shape([(94, 104), (96, 88), (110, 82), (120, 94), (116, 110), (102, 114)]), like=skin)
    ear.take(src, ellipse(107, 94, 14.6, 15.4))
    others = zaps + [hf, hn, arm, far_arm, head, ear]
    fur = new("fur", ["tail1", "tail2", "tail3", "crest", "fur"]).reach(smooth_shape([(52, 104), (70, 84), (112, 76), (130, 110), (128, 150), (150, 176), (162, 214), (148, 234), (112, 214), (90, 160), (70, 130)]), like=dark)
    fur.reach(smooth_shape([(42, 96), (46, 62), (84, 44), (128, 40), (146, 62), (144, 92), (100, 100), (60, 104)]), smooth_shape([(112, 142), (150, 132), (184, 140), (184, 190), (166, 206), (140, 190)]))      # sotto i lampi il pelo continua
    fur.take_rest(src, FUR, others)
    body = new("body", ["body"]).reach(smooth_shape([(64, 184), (70, 158), (92, 146), (118, 150), (140, 172), (156, 204), (150, 236), (110, 244), (76, 240), (62, 214)]))
    body.take_rest(src, [(56, 164), (84, 162), (108, 148), (134, 164), (152, 184), (162, 212), (158, 240), (120, 248), (84, 246), (56, 236), (52, 200)], others + [fur])
    lids = []
    for name, cx, cy, rx, ry in (("lid_far", 39.6, 127, 3.4, 9.0), ("lid_near", 82.5, 126, 15.0, 16.0)):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), SKIN)
        lid.fill(ellipse(cx, cy + ry * 0.35, rx * 0.92, ry * 0.64), SKIN_DARK)
        lid.stroke([(cx + rx * 0.84 * a, cy + ry * (0.7 - 0.5 * a * a)) for a in (-1, -0.6, -0.2, 0.2, 0.6, 1)], 2.0 if name == "lid_far" else 3.4)
        lids.append(lid)
    return [fur] + zaps + [hf, far_arm, body, hn, arm, head] + lids + [ear]


def rim():
    """Le punte del pelo, ognuna col suo osso: servono a non farlo finire sotto terra."""
    made = []
    for x, y in FUR[:20]:
        around = np.degrees(np.arctan2(MIDDLE[1] - y, x - MIDDLE[0]))
        made.append(((x, y), "tail1" if around < -8 else "tail2" if around < 48 else "tail3" if around < 105 else "crest"))
    return made


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "fur":
        around, far = np.degrees(np.arctan2(MIDDLE[1] - y, x - MIDDLE[0])), np.hypot(x - MIDDLE[0], y - MIDDLE[1])
        crest = step(76, 134, around)
        third, second = step(34, 62, around), step(-24, 8, around)
        loose = np.maximum(step(38, 74, far), crest)
        w.put("crest", crest).put("tail3", loose * (1 - crest) * third).put("tail2", loose * (1 - third) * second)
        w.put("tail1", loose * (1 - third) * (1 - second)).put("fur", 1 - loose)
    elif part.name == "hind_near":
        w.leg(part.bones[1:], -6.0, 3.0)
        top = step(226, 206, y)
        w.w *= (1 - top)[:, None]
        w.put("body", top)
    elif part.name == "hind_far":
        w.leg(part.bones, -6.0, 3.0)
    else:
        w.chain(part.bones, 5.0)


def clips():
    return rig_squirrel_battery.clips(Four(BONES, middle=MIDDLE, shoulder=(96, 170)), BONES, PICTURE, rim())
