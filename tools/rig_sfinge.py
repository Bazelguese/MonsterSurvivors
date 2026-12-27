"""Ricetta della sfinge, stadio 1: un leoncino che spunta da un blocco di pietra. Il blocco e' duro e non si
piega: si muovono la testa, le zampe e la coda. Si sforna con python3 tools/rig_bake.py sfinge."""

import rig_heavy
import rig_moves
from rig_core import Part, cut, moved, smooth_shape, step
from rig_heavy import heavy_walk, more

NAME = "sfinge_1"
PICTURE = "sfinge_1"
BLOCK = 1.0
INK = (14, 10, 6)
INK_MAX = 0.13
SPUR = 5.0
TIDY = True
FUR, FUR_DARK = (240, 199, 114), (176, 134, 72)

BONES = [
    ("body", None, (150, 176), (110, 150)),
    ("hips", "body", (178, 176), (205, 170)),
    ("chest", "body", (130, 176), (95, 176)),
    ("head", "chest", (76, 146), (30, 146)),
    ("ear_far", "head", (30, 106), (20, 86)),
    ("ear_near", "head", (88, 106), (102, 94)),
    ("lid_far", "head", (25, 122), (25, 147)),
    ("lid_near", "head", (71, 126), (71, 150)),
    ("tail1", "hips", (204, 184), (224, 188)),
    ("tail2", "tail1", (224, 188), (252, 174)),
    ("fn1", "chest", (122, 166), (120, 200)),
    ("fn2", "fn1", (120, 200), (116, 220)),
    ("fn3", "fn2", (116, 220), (92, 246)),
    ("ff1", "chest", (68, 184), (68, 202)),
    ("ff2", "ff1", (68, 202), (66, 214)),
    ("ff3", "ff2", (66, 214), (44, 232)),
    ("hn1", "hips", (184, 170), (190, 200)),
    ("hn2", "hn1", (190, 200), (188, 214)),
    ("hn3", "hn2", (188, 214), (164, 234)),
    ("hf1", "hips", (140, 176), (138, 198)),
    ("hf2", "hf1", (138, 198), (136, 210)),
    ("hf3", "hf2", (136, 210), (114, 228)),
]
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near", 0.3, 190.0, 12.0), ("ear_far", 0.3, 190.0, 12.0), ("tail1", 0.4, 110.0, 10.0), ("tail2", 0.7, 80.0, 8.0)]

HEAD = [(12, 101), (13, 88), (20, 83), (30, 83), (38, 88), (42, 98), (43, 110), (48, 111), (60, 106), (68, 100), (80, 98), (86, 93), (97, 91), (106, 95), (110.5, 104), (110.5, 116), (105, 126), (98, 129.5), (98, 150),
        (94, 161), (80, 170), (66, 178.5), (54, 184), (42, 183), (32, 178), (28, 170), (21, 165), (20, 155), (16, 146), (17, 138), (20, 130), (18, 120), (19, 113), (13, 103)]
FRONT = [(100, 178), (104, 170), (112, 161), (124, 154), (134, 154), (140, 164), (138.5, 192), (138, 214), (128, 224), (134, 236), (128, 246), (106, 256), (84, 254), (68, 246), (66, 232), (72, 223), (88, 219), (98, 212), (106, 203), (101, 190)]
FRONT_FAR = [(47, 196), (60, 199), (72, 197), (83, 199), (84, 208), (80, 222), (66, 236), (54, 240), (30, 234), (22, 224), (23, 210), (34, 204.5), (46, 203)]
HIND = [(154, 180), (156, 168), (162, 158), (176, 150), (196, 152), (208.5, 163), (210, 180), (206, 195), (211, 208), (212, 219), (204, 229), (186, 241), (164, 239), (149, 233), (144, 220), (145, 208), (158, 205.5), (172, 206), (160, 199), (154, 188)]
TAIL = [(206, 178), (212, 180), (222, 170), (236, 168), (256, 166), (256, 184), (246, 200), (232, 206), (214, 203), (206, 196)]
GAP = [(83, 204), (98, 206), (98, 214), (86, 221), (82, 218)]      # quello che si vede fra le zampe davanti: la zampa dietro lontana
BELOW = [(134, 206), (160, 206), (150, 214), (148, 224), (134, 224)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(192, 182), (204, 174), (214, 182), (212, 198), (198, 198)]))
    tail.take(src, TAIL)
    parts.append(tail)

    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(cut(src, HIND), -50, -6, (0.5, 0.5, 0.55))
    hf.take(src, GAP).take(src, BELOW)
    parts.append(hf)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(48, 204), (50, 184), (66, 174), (84, 184), (86, 206), (68, 214)]))
    ff.take(src, FRONT_FAR)
    parts.append(ff)

    body = new("body", ["chest", "body", "hips"])
    # La pietra continua dietro la testa, il fianco dietro le zampe.
    body.reach(smooth_shape([(20, 96), (60, 80), (120, 90), (124, 150), (120, 190), (70, 194), (24, 176)]), smooth_shape([(120, 160), (160, 140), (200, 150), (206, 180), (190, 206), (150, 210), (116, 206)]),
               like=lambda c: (c[..., 0] - c[..., 2] < 0.22) & (c.max(-1) > 0.30) & (c[..., 0] > c[..., 2]))
    body.take_rest(src, [(0, 30), (256, 30), (256, 206), (150, 206), (140, 209), (100, 209), (0, 210)], [tail, hf, ff])
    parts.append(body)

    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(ink_reach=3.0)
    hn.take(src, HIND)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(ink_reach=3.0)
    fn.take(src, FRONT)
    parts.append(fn)
    head = new("head", ["head", "ear_near", "ear_far"])
    head.take(src, HEAD)
    parts.append(head)

    far = new("lid_far", ["lid_far"])
    far.fill(smooth_shape([(21, 129), (24, 124.5), (28, 127), (31, 136), (30, 143), (27, 146), (22, 143), (20, 136)]), FUR_DARK)
    far.fill(smooth_shape([(21.5, 128), (24, 124.5), (27.5, 127), (29.5, 134), (28.5, 139), (25, 141), (22, 139), (20.5, 134)]), FUR)
    far.stroke([(21.5, 143), (26, 146), (30.5, 141)], 1.4)
    near = new("lid_near", ["lid_near"])
    near.fill(smooth_shape([(58, 146), (60, 136), (68, 128), (77, 127), (83, 133), (82, 141), (76, 147), (66, 149.5)]), FUR_DARK)
    near.fill(smooth_shape([(59, 142), (61, 135), (68, 128), (76, 127), (81, 131), (80, 137), (73, 142), (65, 144)]), FUR)
    near.stroke([(58.5, 147), (67, 149.5), (77, 147), (82.5, 140)], 1.6)
    return parts + [far, near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        # La pietra e' tutta del corpo; solo l'attacco delle zampe segue petto e bacino.
        back = step(168, 206, x) * step(146, 164, y) * 0.8
        front = step(150, 116, x) * step(150, 200, y) * 0.5
        w.put("hips", back).put("chest", front).put("body", 1 - back - front)
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    elif part.name == "head":
        near = step(82, 92, x) * step(124, 108, y) * 0.9
        far = step(46, 34, x) * step(112, 98, y) * 0.9
        w.put("ear_near", near).put("ear_far", far).put("head", 1 - near - far)
    else:
        w.leg(part.bones, -5.0, 2.0)


BLOCKY = {"chest.giro": 0.2, "hips.giro": 0.3, "chest.x": 0.3, "chest.lungo": 0.0, "chest.y": 0.5, "hips.y": 0.5, "head.giro": 0.8, "tail1.giro": 1.0, "tail2.giro": 1.2}


def clips():
    made = rig_heavy.clips(down=26.0, nod=8.0, chin=10.0, rump=0.0, walk=heavy_walk(0.82, 28.0, 10.0), turn=0.55, out=42.0, gallop=1.0, gains=BLOCKY)
    more(made, "morde", head_giro=[(0, 0), (0.3, -8), (0.45, 14), (0.7, 10), (1.0, 0), (1.15, 0)], head_x=[(0, 0), (0.3, -4), (0.46, 6), (0.7, 4), (1.0, 0), (1.15, 0)])
    return made
