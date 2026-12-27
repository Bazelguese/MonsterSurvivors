"""Ricetta di Tessonasso (tasso, stadio 2): spalle grosse, manto chiaro fino alla coda, cinque
occhi. La bocca nel disegno e' chiusa: mascella e gola si vedono quando la apre.
Si sforna con python3 tools/rig_bake.py tessonasso."""

import rig_badger
import rig_heavy
import rig_moves
from rig_core import Part, smooth_shape, step
from rig_heavy import heavy_walk

NAME = "tasso_2"
PICTURE = "tasso_occhi_2"
BLOCK = 1.0
INK = (8, 5, 5)
INK_MAX = 0.11
SPUR = 5.2
MOUTH = (92, 18, 26)
TONGUE = (176, 66, 74)
TOOTH = (236, 214, 190)

EYES = {"lid_near": (55, 134, 10, 11), "lid_far": (38, 99.5, 12, 10), "lid_b": (79.5, 122.5, 9.5, 10.5), "lid_c": (107.5, 108.5, 8.5, 9.5)}
BONES = [
    ("body", None, (150, 180), (115, 176)),
    ("hips", "body", (185, 170), (215, 160)),
    ("chest", "body", (135, 166), (100, 168)),
    ("head", "chest", (112, 118), (22, 148)),
    ("jaw", "head", (92, 152), (32, 164)),
    ("ear_near", "head", (105, 90), (105, 64)),
    ("ear_far", "head", (40, 74), (44, 54)),
    ("ruff", "head", (120, 116), (143, 112)),
    ("tail1", "hips", (224, 152), (236, 166)),
    ("tail2", "tail1", (236, 166), (250, 164)),
    ("fn1", "chest", (140, 158), (150, 194)),
    ("fn2", "fn1", (150, 194), (146, 224)),
    ("fn3", "fn2", (146, 224), (116, 240)),
    ("ff1", "chest", (72, 172), (78, 192)),
    ("ff2", "ff1", (78, 192), (68, 210)),
    ("ff3", "ff2", (68, 210), (36, 222)),
    ("hn1", "hips", (200, 166), (212, 190)),
    ("hn2", "hn1", (212, 190), (212, 208)),
    ("hn3", "hn2", (212, 208), (190, 220)),
    ("hf1", "body", (146, 160), (146, 180)),
    ("hf2", "hf1", (146, 180), (138, 194)),
    ("hf3", "hf2", (138, 194), (118, 204)),
] + rig_badger.lid_bones(EYES)
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near", 0.5, 180.0, 13.0), ("ear_far", 0.4, 180.0, 13.0), ("ruff", 0.3, 190.0, 13.0), ("tail1", 0.3, 110.0, 10.0), ("tail2", 0.6, 80.0, 8.0)]

JAW = [(26, 172), (28, 163.5), (36, 159.5), (48, 156.5), (62, 153.5), (76, 151), (92, 149), (97, 157), (92, 167), (80, 174), (68, 168), (60, 162), (46, 164), (34, 170)]
HEAD = [(0, 160), (0, 120), (14, 88), (28, 72), (27, 46), (54, 46), (54, 54), (90, 40), (106, 40), (106, 52), (104, 60), (112, 62), (120, 70), (121, 88), (132, 94), (132, 102), (127, 111), (146, 107), (146, 120),
        (136, 133), (126, 148), (118, 163), (100, 167), (84, 166), (80, 175), (68, 169), (60, 163), (40, 164), (30, 171), (6, 171)]
FRONT = [(98, 256), (98, 234), (112, 221), (130, 214), (133, 200), (128, 193), (116, 182), (111, 168), (113, 152), (122, 140), (134, 128), (150, 122), (160, 126), (163, 140), (167, 160), (171, 178), (179, 186), (181, 204),
         (173, 222), (168, 238), (156, 250), (140, 256)]
HIND = [(176, 228), (176, 212), (190, 201), (194, 194), (186, 184), (179, 174), (178, 160), (184, 150), (196, 143), (214, 147), (221, 160), (225, 172), (229, 180), (233, 200), (232, 222), (214, 233), (196, 232)]
FRONT_FAR = [(22, 240), (22, 216), (34, 206), (50, 196), (54, 186), (59, 178), (50, 161), (66, 163), (76, 172), (90, 184), (103, 192), (106, 200), (94, 212), (88, 226), (62, 240)]
HIND_FAR = [(107, 193.5), (136, 193.5), (136, 214), (107, 214)]
TAIL = [(222, 152), (226, 148), (258, 150), (258, 174), (248, 188), (238, 200), (230, 198), (230, 184), (228, 172), (221, 162)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(210, 150), (220, 142), (230, 156), (230, 180), (218, 176)]))
    tail.take(src, TAIL)
    parts.append(tail)

    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(112, 200), (124, 184), (134, 164), (150, 156), (162, 166), (156, 188), (140, 206), (122, 210)]))
    hf.take(src, HIND_FAR)
    parts.append(hf)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(54, 184), (56, 166), (72, 154), (92, 162), (102, 186), (84, 202)]))
    ff.take(src, FRONT_FAR)
    parts.append(ff)

    body = new("body", ["chest", "body", "hips", "tail1"])
    body.reach(smooth_shape([(66, 172), (70, 146), (82, 112), (96, 76), (110, 54), (150, 58), (200, 96), (222, 150), (214, 184), (160, 186), (100, 188)]))
    body.take_rest(src, [(52, 160), (90, 40), (170, 46), (240, 150), (236, 196), (100, 196), (70, 186)], [tail, hf, ff])
    parts.append(body)

    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(182, 176), (184, 154), (198, 140), (214, 146), (224, 170), (204, 188)]), outlined=False)
    hn.take(src, HIND)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(114, 170), (118, 146), (136, 124), (154, 122), (164, 146), (168, 176), (140, 186)]))
    fn.take(src, FRONT)
    parts.append(fn)

    mouth = new("mouth", ["head", "jaw"]).reach(keeps=True)
    mouth.fill([(33, 156), (60, 150), (92, 147), (95, 156), (84, 166), (60, 160), (36, 163)], MOUTH, 2.0)
    mouth.fill([(44, 159), (66, 156), (84, 157), (78, 163), (60, 160), (46, 162)], TONGUE)
    parts.append(mouth)
    fangs = new("fangs", ["head"]).reach(keeps=True, outlined=False)
    for x, y, high in ((36, 157, 11), (46, 155, 7), (56, 153, 6), (66, 151, 9)):
        fangs.fill([(x, y - 1), (x + 5, y - 2), (x + 2.2, y + high)], TOOTH)
    parts.append(fangs)
    low = new("low_fangs", ["jaw"]).reach(keeps=True, outlined=False)
    for x, y, high in ((41, 160, 8), (52, 158, 6), (74, 154, 8)):
        low.fill([(x, y + 1), (x + 5, y), (x + 2.6, y - high)], TOOTH)
    parts.append(low)
    jaw = new("jaw", ["jaw"]).reach(smooth_shape([(30, 164), (34, 157), (60, 150), (90, 143), (103, 148), (101, 164), (86, 170), (60, 160)]), line=2.6)
    jaw.take(src, JAW)
    parts.append(jaw)
    head = new("head", ["head", "ear_near", "ear_far", "ruff"])
    head.take(src, HEAD, [JAW])
    parts.append(head)
    return parts + rig_badger.lids(EYES, BLOCK, INK)


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (170, 208), (158, 112))
        low = step(140, 166, y) * step(214, 226, x)
        w.w *= (1 - low)[:, None]
        w.add("tail1", low)
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    elif part.name == "mouth":
        low = step(155, 161, y) * step(94, 80, x)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "head":
        near = step(92, 78, y) * step(88, 96, x)
        far = step(72, 60, y) * step(56, 50, x)
        ruff = step(118, 138, x) * step(100, 108, y) * 0.7
        w.put("ear_near", near).put("ear_far", far).put("ruff", ruff).put("head", 1 - near - far - ruff)
    else:
        w.leg(part.bones, -5.0, 2.0)


def clips():
    made = rig_heavy.clips(down=39.0, nod=14.0, chin=6.0, rump=0.0, walk=heavy_walk(0.82, 36.0, 12.0), turn=0.6, out=45.0,
                           gains={"head.giro": 0.75, "jaw.giro": 0.7, "tail1.giro": 1.0, "tail2.giro": 1.0})
    return rig_badger.many_eyes(made, ["lid_b", "lid_c"])
