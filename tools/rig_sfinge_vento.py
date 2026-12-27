"""Ricetta della sfinge, stadio 3: la statua cava con le ali di sabbia, che soffia dai buchi delle zampe.
Gli sbuffi sono pezzi loro: escono e rientrano. Si sforna con python3 tools/rig_bake.py sfinge_vento."""

import numpy as np

import rig_heavy
import rig_moves
import rig_wings
from rig_core import Part, poly_mask, smooth_shape, step
from rig_heavy import heavy_walk, more
from rig_moves import RATE

NAME = "sfinge_3"
PICTURE = "sfinge_3"
BLOCK = 2.0
INK = (6, 5, 4)
INK_MAX = 0.12
SPUR = 6.0
TIDY = True
SAND, SAND_DARK, EDGE = (223, 197, 150), (166, 116, 94), (40, 20, 14)

# Gli sbuffi: osso a cui stanno attaccati, bocca, punta, contorno.
PUFFS = {
    "puff1": ("fn1", (92, 154), (128, 132), [(88, 160), (90, 149), (98, 142), (112, 135), (128, 127), (134, 130), (128, 139), (112, 148), (98, 157)]),
    "puff2": ("hn1", (158, 148), (194, 128), [(155, 152), (160, 142), (170, 135), (182, 129), (200, 124), (200, 133), (182, 143), (166, 150)]),
    "puff3": ("ff2", (48, 212), (76, 184), [(46, 216), (50, 206), (62, 192), (69, 184.5), (78, 185), (79, 192), (72, 201), (56, 214)]),
    "puff4": ("fn2", (92, 220), (138, 186), [(88, 224), (91, 213), (102, 206), (122, 196), (136, 185), (142, 184), (144, 190), (132, 202), (106, 217)]),
    "puff5": ("hn2", (176, 212), (206, 186), [(173, 215), (180, 207), (188, 195), (198, 185), (212, 182), (210, 193), (196, 205), (184, 214)]),
}
BONES = [
    ("body", None, (120, 146), (90, 140)),
    ("hips", "body", (142, 146), (168, 146)),
    ("chest", "body", (102, 146), (66, 140)),
    ("head", "chest", (62, 106), (16, 94)),
    ("cloth", "head", (72, 70), (62, 108)),
    ("scarf", "chest", (66, 106), (48, 140)),
    ("lid_far", "head", (17, 72), (17, 87)),
    ("lid_near", "head", (44, 76), (44, 91)),
    ("wn1", "body", (112, 116), (142, 84)),
    ("wn2", "wn1", (142, 84), (184, 62)),
    ("wn3", "wn2", (184, 62), (236, 40)),
    ("wf1", "body", (92, 108), (104, 60)),
    ("wf2", "wf1", (104, 60), (144, 24)),
    ("wf3", "wf2", (144, 24), (196, 10)),
    ("tail1", "hips", (168, 150), (188, 158)),
    ("tail2", "tail1", (188, 158), (212, 134)),
    ("fn1", "chest", (82, 142), (88, 184)),
    ("fn2", "fn1", (88, 184), (88, 222)),
    ("fn3", "fn2", (88, 222), (66, 244)),
    ("ff1", "chest", (42, 146), (50, 182)),
    ("ff2", "ff1", (50, 182), (46, 214)),
    ("ff3", "ff2", (46, 214), (22, 232)),
    ("hn1", "hips", (152, 146), (162, 180)),
    ("hn2", "hn1", (162, 180), (176, 212)),
    ("hn3", "hn2", (176, 212), (154, 228)),
    ("hf1", "hips", (124, 144), (124, 176)),
    ("hf2", "hf1", (124, 176), (128, 204)),
    ("hf3", "hf2", (128, 204), (108, 216)),
] + [(name, spec[0], spec[1], spec[2]) for name, spec in PUFFS.items()]
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("cloth", 0.25, 180.0, 13.0), ("scarf", 0.2, 160.0, 12.0), ("wn2", 0.2, 130.0, 10.0), ("wn3", 0.4, 100.0, 8.0), ("wf2", 0.2, 130.0, 10.0), ("wf3", 0.4, 100.0, 8.0), ("tail1", 0.4, 110.0, 10.0), ("tail2", 0.7, 80.0, 8.0)]
LOOSE += [(name, 0.7, 70.0, 7.0) for name in PUFFS]

HEAD = [(2, 80), (6, 50), (18, 29), (36, 21), (58, 25), (74, 40), (83.5, 60), (85, 82), (78, 90), (66, 97), (65.5, 110), (54, 112.5), (52, 103), (38, 111), (30, 116), (20, 113), (13, 106), (7, 106), (6, 90)]
SCARF = [(32, 114), (40, 106), (54, 102), (66, 100), (78, 88), (88, 103), (74, 115), (65, 130), (57, 142), (42, 144), (33, 134)]
WING_FAR = [(66, 46), (72, 28), (82, 8), (98, 0), (112, 4), (112, 18), (145, 0), (175, 0), (204, 4), (204, 18), (178, 26), (164, 34), (152, 38), (134, 48), (124, 90), (104, 110), (84, 104), (78, 60)]
WING = [(96, 116), (102, 104), (118, 92), (121, 60), (130, 46), (150, 36), (200, 26), (222, 14), (234, 16), (228, 24), (244, 20), (246, 32), (226, 48), (240, 46), (232, 60), (208, 70), (226, 62), (256, 62), (256, 74), (240, 86), (222, 96), (222, 107), (204, 108), (194, 116), (176, 123), (160, 118), (150, 124.5), (120, 124), (104, 123.5)]
FRONT = [(64, 142), (66, 130), (78, 126), (94, 127), (98.5, 138), (99, 170), (105, 184), (109, 200), (103, 222), (102, 240), (86, 256), (58, 252), (51, 242), (55, 229), (75, 224), (74, 190), (66, 172)]
FRONT_FAR = [(22, 144), (26, 118), (34, 118), (34, 148), (42, 164), (54, 174), (65, 178), (65, 196), (59, 212), (59, 230), (38, 242), (18, 240), (10, 228), (13, 217), (30, 213), (34, 186), (26, 168)]
HIND = [(133, 152), (134, 140), (144, 132), (158, 132), (170, 146), (175, 162), (177, 174), (189, 182), (191, 200), (187, 212), (192, 224), (184, 234), (152, 235), (144, 226), (148, 214), (160, 210), (161, 196), (150, 184), (138, 168)]
HIND_FAR = [(102, 176), (110, 170), (122, 165), (139, 165), (150, 178), (143, 188), (143, 212), (130, 224), (102, 222)]
TAIL = [(168, 147), (176, 148), (196, 147), (188, 136), (198, 128), (220, 124), (220, 148), (208, 159), (190, 165), (172, 164)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    dark = src[..., :3].max(-1) < 0.35
    puffs = []
    for name, (_, _, _, shape) in PUFFS.items():
        puff = new(name, [name]).reach(outlined=False, grow=0.0, keeps=True)
        puff.take_mask(src, (poly_mask(shape) > 0.5) & ~dark & (src[..., 0] - src[..., 2] > 0.14) & (src[..., 1] > 0.5))
        puffs.append(puff)
    parts = []
    wf = new("wing_far", ["wf1", "wf2", "wf3"]).reach(smooth_shape([(80, 116), (84, 80), (100, 60), (130, 50), (136, 80), (120, 112), (100, 124)]))
    wf.take(src, WING_FAR)
    parts.append(wf)
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(154, 152), (164, 142), (178, 148), (178, 164), (162, 166)]))
    tail.take(src, TAIL)
    parts.append(tail)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(104, 176), (106, 150), (124, 138), (142, 150), (146, 178), (142, 206), (110, 210)]))
    hf.take(src, HIND_FAR)
    parts.append(hf)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(26, 160), (28, 132), (42, 122), (60, 134), (66, 170), (56, 190), (36, 184)]))
    ff.take(src, FRONT_FAR)
    parts.append(ff)

    body = new("body", ["chest", "body", "hips"])
    body.reach(smooth_shape([(34, 140), (40, 112), (70, 98), (110, 104), (124, 130), (112, 172), (70, 176), (44, 166)]), smooth_shape([(90, 124), (120, 112), (150, 118), (172, 140), (170, 170), (140, 180), (100, 172)]),
               like=lambda c: (c[..., 0] > c[..., 2] + 0.10) & (c.max(-1) > 0.5))
    body.take_rest(src, [(28, 104), (90, 100), (170, 118), (172, 176), (112, 178), (60, 180), (32, 150)], [wf, tail, hf, ff] + puffs)
    parts.append(body)

    hn = new("hind_near", ["hn1", "hn2", "hn3"])
    hn.take(src, HIND)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"])
    fn.take(src, FRONT)
    parts.append(fn)
    wn = new("wing_near", ["wn1", "wn2", "wn3"])
    wn.take(src, WING)
    parts.append(wn)
    scarf = new("scarf", ["scarf"]).reach(smooth_shape([(36, 122), (42, 98), (62, 90), (80, 92), (72, 116), (56, 134), (42, 134)]))
    scarf.take(src, SCARF)
    parts.append(scarf)
    head = new("head", ["head", "cloth"])
    head.take(src, HEAD)
    parts.append(head)

    far = new("lid_far", ["lid_far"])
    far.fill([(15, 74), (19, 74), (20, 80), (19, 85), (16, 85), (14.5, 80)], SAND_DARK)
    far.fill([(15, 74), (19, 74), (20, 80), (18.5, 82), (15, 81)], SAND)
    near = new("lid_near", ["lid_near"])
    near.fill([(38, 82), (41, 77), (49, 77), (51, 81), (50, 87), (46, 89), (40, 89), (38, 86)], SAND_DARK)
    near.fill([(38, 82), (41, 77), (49, 77), (51, 81), (49, 85), (40, 85)], SAND)
    near.stroke([(39, 88.5), (45, 89), (50, 87)], 2.0, EDGE)
    return parts + puffs + [far, near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (130, 158), (112, 76))
    elif part.name == "tail":
        w.chain(part.bones, 4.0)
    elif part.name.startswith("wing"):
        w.chain(part.bones, 9.0)
    elif part.name == "head":
        cloth = step(54, 66, x) * step(66, 100, y)
        w.put("cloth", cloth).put("head", 1 - cloth)
    else:
        w.leg(part.bones, -6.0, 2.0)


def breath(made):
    """Dai buchi soffia sempre: gli sbuffi si allungano e si accorciano, uno dopo l'altro. A terra non soffia piu'."""
    for title, clip in made.items():
        n = int(round(clip["seconds"] * RATE)) + 1
        at, times = np.linspace(0, 1, n), max(round(clip["seconds"] * 1.1), 1)
        live = {"cade": np.clip(1 - at / 0.3, 0, 1), "si_rialza": np.clip(at / 0.6, 0, 1)}.get(title, np.ones(n))
        for i, name in enumerate(PUFFS):
            phase = 2 * np.pi * (times * at + 0.23 * i)
            clip["tracks"][f"{name}.lungo"] = (0.12 * np.sin(phase) + 0.04) * live - 0.97 * (1 - live)
            clip["tracks"][f"{name}.largo"] = 0.10 * np.sin(phase + 1.6) * live - 0.92 * (1 - live)
            clip["tracks"][f"{name}.giro"] = 5.0 * np.sin(phase + 0.8) * live
    return made


def clips():
    made = rig_heavy.clips(down=36.0, nod=10.0, chin=12.0, rump=0.0, walk=heavy_walk(1.0, 44.0, 14.0), turn=0.7, out=42.0, gallop=1.1, stride=1.0, gains={"head.giro": 0.9, "tail1.giro": 1.3, "tail2.giro": 1.3})
    more(made, "morde", head_giro=[(0, 0), (0.3, -6), (0.45, 12), (0.7, 8), (1.0, 0), (1.15, 0)])
    wings = [("wn1", 20.0, 0.0), ("wn2", 14.0, 0.05), ("wn3", 14.0, 0.10), ("wf1", 18.0, 0.02), ("wf2", 12.0, 0.07), ("wf3", 12.0, 0.12)]
    return breath(rig_wings.flap(made, wings))
