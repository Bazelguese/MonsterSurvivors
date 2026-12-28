"""Ricetta di Tessonasso (tasso, stadio 2): spalle grosse, manto chiaro fino alla coda, cinque
occhi. La bocca nel disegno e' chiusa: mascella e gola si vedono quando la apre.
Si sforna con python3 tools/rig_bake.py tessonasso."""

import rig_badger
import rig_badger_digger
import rig_heavy
import rig_moves
from rig_core import Part, smooth_shape, step
from rig_four import Four

NAME = "tasso_2"
PICTURE = "tasso_occhi_2"
BLOCK = 1.0
INK = (8, 5, 5)
INK_MAX = 0.11
SPUR = 5.2
CRUMBS = 8     # granelli staccati da togliere (pixel dello sprite)
LID = (50, 35, 43)
MOUTH = (92, 18, 26)
TONGUE = (176, 66, 74)
TOOTH = (236, 214, 190)

EYES = {"lid_near": (55, 134, 10, 11), "lid_far": (38, 100.5, 11.5, 10), "lid_b": (79.5, 122.5, 9.5, 10.5), "lid_c": (107.5, 108.5, 8.5, 9.5)}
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
HEAD = [(0, 160), (0, 120), (14, 88), (28, 72), (27, 46), (54, 46), (54, 54), (90, 40), (106, 40), (105, 52), (100, 60), (104, 61.4), (112, 63.6), (117.4, 69.6), (119.8, 76), (119.6, 88),
        (128, 91.6), (132.2, 95.4), (131, 100), (128.2, 106.4), (126.4, 110.6), (135, 108), (144.4, 108), (144.2, 119),
        (136, 133), (126, 148), (118, 163), (100, 167), (84, 166), (80, 164), (68, 160), (60, 157), (46, 159), (36, 162.5), (29, 168), (24, 172), (6, 172)]
FRONT = [(98, 256), (98, 234), (111, 221), (117, 216.4), (127.5, 216.4), (129.5, 211), (131.2, 210), (131.2, 200), (134, 194), (128, 190.4), (121, 187), (114.4, 182.5), (111.6, 176), (111.4, 168), (113, 152), (122, 140), (134, 128), (150, 122), (160, 126), (163, 140), (167, 160), (171, 174), (177, 185), (178.6, 196), (178, 204),
         (174, 214), (170.5, 226), (168, 238), (156, 250), (140, 256)]
HIND = [(176, 228), (176.5, 213), (189, 203), (190.5, 195), (183, 184), (179, 174), (178, 160), (184, 150), (196, 143), (214, 147), (221, 160), (225, 172), (227, 180), (229.8, 190), (231, 200), (232, 222), (214, 233), (196, 232)]
FRONT_FAR = [(22, 240), (22, 216), (34, 206), (50, 196), (54, 186), (59, 178), (50, 161), (66, 163), (76, 172), (88, 183), (97, 188), (103.8, 193.6), (103.8, 200.5), (94, 212), (88, 226), (62, 240)]
HIND_FAR = [(107, 194.4), (131.4, 194.4), (131.4, 211.4), (107, 211.4)]
HEELS = {"front_near": (148, 160, 196, 218), "front_far": (70, 86, 184, 205), "hind_near": (212, 224, 188, 206)}  # da x a x, da y a y
TAIL = [(222, 152), (226, 148), (258, 150), (258, 174), (248, 188), (238, 200), (230, 198), (230, 184), (228, 172), (221, 162)]


def dark(rgb):
    """La pelle scura: la parte nascosta delle zampe non prende il chiaro dei talloni."""
    return rgb.max(-1) < 0.26


def build_parts(src):
    # I puntini bianchi e grigi dello sfondo rimasti lungo il bordo.
    src[..., 3] *= (src[..., :3].min(-1) < 0.28) | (src[..., 0] - src[..., 1] > 0.06)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(210, 150), (220, 142), (230, 156), (230, 180), (218, 176)]))
    tail.take(src, TAIL)
    tail.exact = True
    parts.append(tail)

    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(112, 200), (124, 184), (134, 164), (150, 156), (162, 166), (156, 188), (140, 206), (122, 210)]))
    hf.take(src, HIND_FAR)
    hf.exact, hf.grow, hf.like = True, 2.0, dark
    parts.append(hf)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(59, 185), (61, 169), (73, 155), (92, 162), (102, 186), (84, 202)]))
    ff.take(src, FRONT_FAR)
    ff.exact, ff.grow, ff.like = True, 2.0, dark
    parts.append(ff)

    body = new("body", ["chest", "body", "hips", "tail1"])
    body.reach(smooth_shape([(75, 171), (74, 146), (75, 112), (80, 84), (90, 61), (104, 52.5), (122, 53), (150, 60), (200, 96), (222, 150), (214, 184), (160, 186), (100, 188)]))
    body.take_rest(src, [(52, 160), (90, 40), (170, 46), (240, 150), (236, 196), (100, 196), (70, 186)], [tail, hf, ff])
    parts.append(body)

    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(182, 176), (184, 154), (198, 140), (214, 146), (224, 170), (204, 188)]), outlined=False)
    hn.take(src, HIND)
    hn.exact, hn.like = True, dark
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(114, 170), (118, 146), (136, 124), (154, 122), (164, 146), (168, 176), (140, 186)]))
    fn.take(src, FRONT)
    fn.exact, fn.grow, fn.like = True, 2.0, dark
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
    jaw.like = dark
    parts.append(jaw)
    head = new("head", ["head", "ear_near", "ear_far", "ruff"])
    head.take(src, HEAD, [JAW])
    head.keeps = True
    parts.append(head)
    return parts + rig_badger.lids(EYES, BLOCK, INK, skin=LID, ring=0.0)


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
        # Dietro al gomito la pelle va con la spalla e dietro alla caviglia col piede: se girassero con la gamba, da accucciato
        # farebbero una punta piu' bassa della zampa.
        x0, x1, y0, y1 = HEELS.get(part.name, (999, 1000, 0, 1))
        elbow = 0.8 * step(x0 + 8, x1 + 12, x) * step(y0 - 30, y0 - 10, y)
        w.w *= (1 - elbow)[:, None]
        w.add(part.bones[0], elbow)
        held = step(x0, x1, x) * step(y0, y1, y)
        w.w *= (1 - held)[:, None]
        w.add(part.bones[2], held)


def clips():
    return rig_badger_digger.clips(Four(BONES, down=39.0, splay=(30.0, 20.0, -14.0, -10.0)))
