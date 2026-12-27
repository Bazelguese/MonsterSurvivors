"""Ricetta della sfinge, stadio 2: il leoncino col copricapo a strisce e le alette. Il copricapo e' tutto
della testa, il fazzoletto sotto pende dal petto. Si sforna con python3 tools/rig_bake.py nemesia."""

import rig_heavy
import rig_moves
import rig_wings
from rig_core import Part, cut, moved, smooth_shape, step, wipe
from rig_heavy import heavy_walk, more

NAME = "sfinge_2"
PICTURE = "sfinge_2"
BLOCK = 1.0
INK = (8, 6, 5)
INK_MAX = 0.12
SPUR = 5.0
TIDY = True
SAND, SAND_DARK, EDGE = (229, 207, 164), (170, 116, 98), (62, 20, 12)

BONES = [
    ("body", None, (150, 176), (110, 160)),
    ("hips", "body", (176, 176), (205, 170)),
    ("chest", "body", (128, 176), (90, 170)),
    ("head", "chest", (88, 136), (24, 118)),
    ("cloth", "head", (104, 100), (90, 144)),
    ("scarf", "chest", (100, 122), (80, 164)),
    ("lid_far", "head", (24, 89), (24, 110)),
    ("lid_near", "head", (67, 95), (67, 117)),
    ("wn1", "body", (142, 146), (165, 128)),
    ("wn2", "wn1", (165, 128), (194, 112)),
    ("wf1", "body", (118, 118), (142, 100)),
    ("tail1", "hips", (204, 184), (224, 188)),
    ("tail2", "tail1", (224, 188), (252, 174)),
    ("fn1", "chest", (121, 160), (120, 198)),
    ("fn2", "fn1", (120, 198), (116, 220)),
    ("fn3", "fn2", (116, 220), (92, 246)),
    ("ff1", "chest", (68, 168), (70, 196)),
    ("ff2", "ff1", (70, 196), (66, 214)),
    ("ff3", "ff2", (66, 214), (44, 232)),
    ("hn1", "hips", (184, 170), (190, 200)),
    ("hn2", "hn1", (190, 200), (188, 214)),
    ("hn3", "hn2", (188, 214), (164, 234)),
    ("hf1", "hips", (150, 176), (150, 198)),
    ("hf2", "hf1", (150, 198), (148, 210)),
    ("hf3", "hf2", (148, 210), (124, 228)),
]
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("cloth", 0.25, 190.0, 13.0), ("scarf", 0.2, 170.0, 13.0), ("wn1", 0.15, 170.0, 12.0), ("wn2", 0.35, 130.0, 10.0), ("wf1", 0.2, 170.0, 12.0), ("tail1", 0.4, 110.0, 10.0), ("tail2", 0.7, 80.0, 8.0)]

HEAD = [(0, 98), (6, 70), (18, 42), (38, 20), (58, 12), (86, 16), (112, 36), (124, 58), (130, 88), (128, 101), (118, 109), (105, 119), (98, 131), (96.5, 144), (82, 146.5), (80, 135), (68, 136.5), (58, 143), (50, 149), (26, 150), (18, 141), (10, 138), (10, 118)]
SCARF = [(56, 143), (68, 133), (84, 130), (100, 116), (116, 106), (122, 120), (112, 138), (100, 155), (86, 165), (74, 165), (63, 156)]
WING_FAR = [(112, 114), (124, 104), (128, 94), (144, 94), (146, 110), (143, 128), (136, 130), (126, 124)]
WING = [(137, 146), (144, 131), (142, 114), (160, 108), (190, 104), (200, 106), (195, 120), (197, 132), (188, 143), (176, 148), (166, 153), (158, 155), (146, 151)]
FRONT = [(100, 176), (102, 162), (109, 150), (118, 143), (126, 146), (137, 154), (141, 164), (137.5, 188), (138.5, 213), (129, 222), (134, 236), (128, 246), (106, 256), (84, 254), (68, 245), (68, 230), (78, 221), (92, 216), (104, 206), (102, 192)]
FRONT_FAR = [(50, 154), (60, 154), (64, 170), (74, 184), (88, 198), (88, 205), (82, 212), (81, 222), (68, 234), (56, 240), (30, 234), (23, 222), (26, 208), (42, 202), (56, 190), (56, 172)]
HIND = [(154, 180), (156, 169), (162, 159), (176, 152), (196, 152), (208.5, 163), (210, 180), (206, 195), (211, 208), (212, 219), (204, 229), (186, 241), (164, 239), (149, 233), (145, 220), (147, 210), (160, 206.5), (172, 206), (160, 199), (154, 188)]
HIND_FAR = [(136, 205), (166, 204.5), (150, 210), (136, 218)]
TAIL = [(206, 178), (212, 180), (222, 170), (236, 168), (256, 166), (256, 184), (246, 200), (232, 206), (214, 203), (206, 196)]


def build_parts(src):
    wipe(src, [(134, 118), (142, 118), (142, 131), (134, 131)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(192, 182), (204, 174), (214, 182), (212, 198), (198, 198)]))
    tail.take(src, TAIL)
    parts.append(tail)
    wf = new("wing_far", ["wf1"]).reach(smooth_shape([(104, 122), (112, 108), (124, 106), (134, 118), (126, 132), (112, 132)]))
    wf.take(src, WING_FAR)
    parts.append(wf)
    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(cut(src, HIND), -38, -4, (0.66, 0.62, 0.62))
    hf.take(src, HIND_FAR)
    parts.append(hf)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(52, 176), (56, 154), (70, 148), (84, 158), (90, 186), (78, 200)]))
    ff.take(src, FRONT_FAR)
    parts.append(ff)

    body = new("body", ["chest", "body", "hips"])
    body.reach(smooth_shape([(64, 150), (84, 124), (116, 112), (136, 130), (140, 160), (134, 194), (100, 200), (76, 186)]), smooth_shape([(120, 150), (150, 140), (190, 146), (206, 172), (194, 204), (150, 206), (118, 200)]),
               like=lambda c: (c[..., 0] > c[..., 2] + 0.06) & (c[..., 1] > 0.33) & (c.max(-1) > 0.4))
    body.take_rest(src, [(60, 110), (124, 108), (140, 128), (150, 140), (256, 140), (256, 216), (140, 216), (88, 210), (60, 180)], [tail, wf, hf, ff])
    parts.append(body)

    hn = new("hind_near", ["hn1", "hn2", "hn3"])
    hn.take(src, HIND)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"])
    fn.take(src, FRONT)
    parts.append(fn)
    wn = new("wing_near", ["wn1", "wn2"])
    wn.take(src, WING)
    parts.append(wn)
    scarf = new("scarf", ["scarf"]).reach(smooth_shape([(62, 144), (70, 122), (96, 110), (116, 108), (112, 134), (92, 156), (74, 158)]))
    scarf.take(src, SCARF)
    parts.append(scarf)
    head = new("head", ["head", "cloth"])
    head.take(src, HEAD)
    parts.append(head)

    far = new("lid_far", ["lid_far"])
    far.fill(smooth_shape([(20, 97), (22, 90), (26, 89.5), (29, 96), (29, 104), (25.5, 109.5), (21, 106)]), SAND_DARK)
    far.fill(smooth_shape([(20, 95), (22, 90), (26, 89.5), (28.5, 95), (28, 101), (24, 104), (20.5, 101)]), SAND)
    far.stroke([(20.5, 106), (24.5, 109.5), (29, 105)], 1.4, EDGE)
    near = new("lid_near", ["lid_near"])
    near.fill(smooth_shape([(54, 113), (56, 102), (64, 95), (72, 95), (78, 101), (77, 110), (70, 116), (60, 116.5)]), SAND_DARK)
    near.fill(smooth_shape([(55, 108), (57, 101), (64, 95), (72, 95), (77, 100), (75, 106), (68, 110), (59, 111)]), SAND)
    near.stroke([(54.5, 114), (62, 117), (71, 116), (78, 109)], 1.6, EDGE)
    return parts + [far, near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (150, 190), (140, 100))
    elif part.name in ("tail", "wing_near"):
        w.chain(part.bones, 5.0)
    elif part.name == "head":
        cloth = step(78, 92, x) * step(96, 134, y)
        w.put("cloth", cloth).put("head", 1 - cloth)
    else:
        w.leg(part.bones, -5.0, 2.0)


def clips():
    made = rig_heavy.clips(down=26.0, nod=8.0, chin=10.0, rump=0.0, walk=heavy_walk(0.78, 32.0, 11.0), turn=0.6, out=42.0, gallop=1.0, gains={"head.giro": 0.85, "tail1.giro": 1.1, "tail2.giro": 1.2})
    more(made, "morde", head_giro=[(0, 0), (0.3, -6), (0.45, 10), (0.7, 7), (1.0, 0), (1.15, 0)])
    return rig_wings.flap(made, [("wn1", 24.0, 0.0), ("wn2", 14.0, 0.05), ("wf1", 24.0, 0.03)], round_={"corre": (2, 0.6, 0.2), "galoppa": (2, 0.8, 0.3), "cammina": (2, 0.3, 0.05)})
