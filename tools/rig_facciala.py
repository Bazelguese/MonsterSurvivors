"""Ricetta di Facciala (pipistrello, stadio 3): le ali aperte sono una faccia. La bocca si spalanca, gli occhi si chiudono,
i lembi strappati in basso ondeggiano, le ossa d'acciaio coi ganci battono e le due falci fanno da zanne.
Si sforna con python3 tools/rig_bake.py facciala."""

import rig_bat
import rig_bird
from rig_bird import Bird
from rig_core import Part, dust, ellipse, smooth_shape, step

NAME = "pipistrello_3"
PICTURE = "pipistrello_3"
BLOCK = 1.6
INK = (4, 4, 0)
INK_MAX = 0.05
INK_REACH = 5.0
SPUR = 7.0
TIDY = True
PINK = (190, 10, 70)
ROLES = rig_bird.ROLES
FLOATS = True
LEGS = []

BONES = [
    ("body", None, (92, 214), (92, 160)),
    ("ear_near", "body", (112, 158), (134, 132)), ("ear_far", "body", (74, 154), (88, 126)),
    ("jaw", "body", (84, 204), (84, 232)),
    ("lid_near", "body", (112, 176), (112, 198)), ("lid_far", "body", (58, 176), (58, 194)),
    ("na", "body", (126, 178), (152, 164)), ("nb", "na", (152, 164), (170, 130)), ("nc", "nb", (174, 126), (250, 126)), ("nd", "nb", (176, 132), (216, 166)), ("ne", "na", (153, 170), (174, 190)), ("ns", "body", (122, 200), (160, 236)),
    ("fa", "body", (66, 156), (57, 124)), ("fb", "fa", (52, 114), (6, 92)), ("fc", "fa", (50, 122), (20, 148)), ("fs", "body", (56, 186), (44, 228)),
    ("blade_near", "body", (111, 204), (111, 244)), ("blade_far", "body", (66, 202), (62, 238)),
    ("foot_near", "body", (122, 232), (124, 252)), ("foot_far", "body", (88, 230), (84, 246)),
]
LOOSE = [("ear_near", 0.35, 130.0, 9.0), ("ear_far", 0.35, 130.0, 9.0), ("ns", 0.35, 80.0, 6.5), ("fs", 0.35, 80.0, 6.5), ("blade_near", 0.25, 110.0, 8.0), ("blade_far", 0.25, 110.0, 8.0), ("foot_near", 0.3, 100.0, 8.0), ("foot_far", 0.3, 100.0, 8.0)]
BIRD = Bird(wings=[(("na", "nb", "nc"), 1.0, 20.0, 0.8, 0.0), (("nd",), 1.0, 7.0, 0.15, 1.5), (("ne",), 1.0, 7.0, 0.15, 1.2), (("fa", "fb"), -1.0, 20.0, 0.8, 0.2), (("fc",), -1.0, 7.0, 0.15, 1.5), (("ns",), 1.0, 7.0, 0.1, 1.8), (("fs",), -1.0, 6.0, 0.1, 1.8)], beats=5,
            tails=[("blade_near",), ("blade_far",)], legs=("foot_near", "foot_far"), hover=26.0, down=-2.0, lids=("lid_near", "lid_far"), limp=-34.0, dive=26.0)

# Il centro: sopracciglia, occhi, muso e bocca. I tagli corrono sul nero di sopracciglia e occhi e finiscono dietro le falci.
FACE = [(58, 158), (60, 148), (64, 138), (76, 126), (90, 121), (94, 128), (93, 142), (100, 142), (102, 146), (114, 134), (134, 126), (139, 130), (137, 150), (133, 159), (142, 162), (147, 170), (144, 182), (130, 180), (127, 191), (118, 200), (110, 204), (109, 236), (104, 238), (98, 234), (84, 230), (72, 236), (66, 236), (62, 204), (58, 194), (50, 186), (47, 176), (38, 176), (40, 162), (46, 157)]
FAR = [(0, 0), (66, 0), (70, 136), (62, 160), (50, 190), (62, 200), (68, 236), (62, 240), (0, 240)]
BLADE = [(102, 206), (104, 199), (112, 197), (120, 203), (121, 212), (115, 222), (113, 244), (107, 242), (102, 226)]
BLADE_FAR = [(54, 212), (58, 201), (66, 196), (73, 198), (72, 206), (66, 214), (66, 238), (60, 238), (55, 226)]
FOOT = [(110, 252), (112, 242), (117, 236), (118, 228), (132, 234), (139, 242), (136, 252), (124, 256), (114, 255)]
FOOT_FAR = [(72, 246), (74, 236), (80, 231), (92, 232), (99, 236), (98, 241), (90, 247), (82, 249)]


def build_parts(src):
    dust(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    pink = lambda c: (c[..., 0] > 0.5) & (c[..., 1] < 0.45)
    blade_far = new("blade_far", ["blade_far"]).reach(ellipse(66, 203, 7, 6)).take(src, BLADE_FAR)
    blade = new("blade", ["blade_near"]).reach(ellipse(111, 203, 8, 7)).take(src, BLADE)
    foot_far = new("foot_far", ["foot_far"]).reach(ellipse(88, 228, 9, 8)).take(src, FOOT_FAR)
    foot = new("foot", ["foot_near"]).reach(ellipse(124, 228, 10, 10)).take(src, FOOT)
    face = new("face", ["body", "ear_near", "ear_far", "jaw"])
    face.reach(smooth_shape([(64, 200), (74, 194), (106, 194), (114, 202), (112, 232), (90, 234), (68, 232)]), like=pink)
    face.take(src, FACE)
    far = new("wing_far", ["fa", "fb", "fc", "fs"]).reach(smooth_shape([(50, 160), (62, 140), (82, 148), (92, 180), (82, 216), (62, 220)]), like=pink).take(src, FAR)
    wing = new("wing", ["na", "nb", "nc", "nd", "ne", "ns"]).reach(smooth_shape([(134, 170), (112, 166), (96, 184), (98, 214), (112, 226), (130, 210)]), like=pink)
    wing.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [blade_far, blade, foot_far, foot, face, far])
    parts = [far, wing, foot_far, foot, face]
    for name, shape, line in (("lid_near", [(95, 187), (104, 182), (118, 178), (127, 177), (127, 186), (120, 193), (110, 195), (100, 192)], [(97, 189), (104, 193), (112, 194), (120, 191), (126, 184)]),
                              ("lid_far", [(49, 176), (58, 178), (67, 186), (68, 191), (60, 192), (53, 187)], [(52, 184), (57, 190), (67, 191)])):
        lid = new(name, [name])
        lid.fill(shape, PINK)
        lid.stroke(line, 2.6)
        parts.append(lid)
    return parts + [blade_far, blade]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "face":
        near = step(0, 16, (x - 108) * 0.6 - (y - 160) * 0.8) * step(94, 104, x)
        far = step(0, 14, (x - 70) * 0.35 - (y - 152) * 0.93) * step(98, 90, x)
        jaw = step(205, 220, y)
        w.put("ear_near", near).put("ear_far", far).put("jaw", jaw).put("body", 1 - near - far - jaw)
    elif part.name == "wing":
        # In alto seguono le ossa dell'ala, in basso e' un telo che pende.
        low = step(0, 26, (y - 178) - 0.35 * (x - 124))
        w.chain(["na", "nb", "nc", "nd", "ne"], 4.0)
        w.w *= (1 - low)[:, None]
        w.add("ns", low)
    elif part.name == "wing_far":
        low = step(158, 184, y)
        w.chain(["fa", "fb", "fc"], 4.0)
        w.w *= (1 - low)[:, None]
        w.add("fs", low)


def clips():
    made = rig_bird.clips(BIRD, {"blade_near": -20.0, "blade_far": -12.0})
    return rig_bat.slash(rig_bat.bite(made, 9.0), (("blade_near", 0.5), ("blade_far", 0.45)))
