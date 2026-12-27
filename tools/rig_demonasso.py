"""Ricetta di Demonasso (tasso, stadio 1): un mascherone di pelo su un corpo piccolo. Non ha una
bocca disegnata: attacca a testate. Si sforna con python3 tools/rig_bake.py demonasso."""

import rig_badger
import rig_heavy
import rig_moves
from rig_core import Part, cut, moved, smooth_shape, step
from rig_heavy import heavy_walk, more

NAME = "tasso_1"
PICTURE = "tasso_occhi_1"
BLOCK = 2.0
INK = (15, 11, 11)
INK_MAX = 0.09
SPUR = 5.2

EYES = {"lid_near": (104, 130, 17, 19), "lid_far": (31, 120, 10.5, 17), "lid_b": (63, 88, 19, 9)}
BONES = [
    ("body", None, (155, 196), (125, 190)),
    ("hips", "body", (185, 180), (215, 170)),
    ("chest", "body", (140, 184), (100, 184)),
    ("head", "chest", (150, 140), (50, 130)),
    ("ruff", "head", (168, 74), (206, 62)),
    ("cheek", "head", (160, 124), (200, 112)),
    ("beard", "head", (106, 168), (112, 188)),
    ("tail1", "hips", (228, 168), (242, 178)),
    ("tail2", "tail1", (240, 176), (246, 200)),
    ("fn1", "chest", (142, 180), (146, 208)),
    ("fn2", "fn1", (146, 208), (136, 226)),
    ("fn3", "fn2", (136, 226), (118, 242)),
    ("ff1", "chest", (68, 174), (74, 200)),
    ("ff2", "ff1", (74, 200), (74, 214)),
    ("ff3", "ff2", (74, 214), (56, 228)),
    ("hn1", "hips", (206, 172), (208, 200)),
    ("hn2", "hn1", (208, 200), (200, 212)),
    ("hn3", "hn2", (200, 212), (182, 226)),
    ("hf1", "hips", (200, 162), (202, 190)),
    ("hf2", "hf1", (202, 190), (194, 202)),
    ("hf3", "hf2", (194, 202), (176, 216)),
] + rig_badger.lid_bones(EYES)
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ruff", 0.35, 170.0, 12.0), ("cheek", 0.3, 180.0, 12.0), ("beard", 0.4, 170.0, 12.0), ("tail1", 0.4, 110.0, 10.0), ("tail2", 0.7, 80.0, 8.0)]

HEAD = [(0, 14), (212, 14), (212, 82), (203, 87), (203, 104), (198, 116), (186, 128), (172, 138), (160, 149), (160, 158), (153, 169), (138, 172), (119, 173), (118, 190), (108, 188), (98, 179), (90, 171),
        (70, 170), (54, 171), (50, 179), (34, 182), (28, 174), (27, 160), (0, 160)]
FRONT = [(106, 256), (106, 232), (118, 224), (120, 211), (114, 199), (113, 184), (124, 175), (146, 171), (166, 172), (170, 184), (170, 204), (165, 222), (161, 246), (140, 256)]
FRONT_FAR = [(44, 244), (44, 220), (56, 210), (57, 200), (50, 184), (48, 166), (64, 166), (76, 178), (80, 191), (90, 202), (101, 208), (104, 218), (101, 234), (74, 244)]
HIND = [(170, 240), (170, 222), (180, 212), (182, 204), (181, 184), (186, 172), (200, 161), (218, 157), (228, 163), (233, 180), (231, 212), (222, 228), (200, 239)]
TAIL = [(226, 150), (240, 147), (258, 172), (258, 190), (248, 208), (232, 208), (230, 190), (231, 170)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(214, 160), (226, 152), (236, 164), (234, 190), (222, 192)]))
    tail.take(src, TAIL)
    parts.append(tail)

    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(cut(src, HIND), -6, -10, (0.62, 0.62, 0.66))
    parts.append(hf)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(52, 184), (52, 164), (66, 154), (84, 162), (90, 186), (80, 200)]))
    ff.take(src, FRONT_FAR)
    parts.append(ff)

    body = new("body", ["chest", "body", "hips"])
    body.reach(smooth_shape([(64, 178), (66, 140), (90, 112), (130, 92), (176, 84), (206, 88), (228, 130), (230, 180), (200, 204), (150, 206), (96, 200)]))
    body.take_rest(src, [(50, 80), (240, 80), (240, 214), (90, 214), (70, 190)], [tail, ff])
    parts.append(body)

    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(184, 184), (188, 166), (204, 152), (220, 156), (230, 176), (208, 194)]), outlined=False)
    hn.take(src, HIND)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(116, 192), (118, 170), (136, 158), (156, 162), (168, 182), (142, 200)]), outlined=False)
    fn.take(src, FRONT)
    parts.append(fn)

    head = new("head", ["head", "ruff", "cheek", "beard"])
    head.take(src, HEAD)
    parts.append(head)
    return parts + rig_badger.lids(EYES, BLOCK, INK, (30, 38, 42))


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (176, 212), (156, 112))
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    elif part.name == "head":
        ruff = step(160, 200, x) * step(98, 86, y) * 0.85
        cheek = step(150, 196, x) * step(92, 104, y) * 0.8
        beard = step(168, 184, y) * 0.8
        w.put("ruff", ruff).put("cheek", cheek).put("beard", beard).put("head", 1 - ruff - cheek - beard)
    else:
        w.leg(part.bones, -5.0, 2.0)


def clips():
    made = rig_heavy.clips(down=25.0, nod=6.0, chin=8.0, rump=0.0, walk=heavy_walk(0.78, 30.0, 11.0), turn=0.45, out=45.0, gallop=1.0,
                           gains={"head.giro": 0.6, "ruff.giro": 1.4, "tail1.giro": 1.2, "tail2.giro": 1.2})
    # La testata: abbassa la fronte e ci va contro tutto intero.
    more(made, "morde", head_giro=[(0, 0), (0.3, -6), (0.42, 16), (0.5, 20), (0.7, 16), (1.0, 0), (1.15, 0)], head_y=[(0, 0), (0.3, 6), (0.46, -4), (0.7, -3), (1.0, 0), (1.15, 0)])
    more(made, "piomba", head_giro=[(0, 0), (0.5, 0), (0.66, 18), (0.9, 14), (1.1, 0), (1.4, 0)])
    return rig_badger.many_eyes(made, ["lid_b"])
