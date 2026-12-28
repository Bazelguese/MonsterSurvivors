"""Ricetta di Crisalume (falena, stadio 2): il bozzolo chiuso con gli occhi che guardano fuori e la candela in cima.
Non ha zampe: dondola, si piega, salta sulla base, e quando cade si rovescia. Si sforna con python3 tools/rig_bake.py crisalume."""

import rig_post
from rig_core import Part, ellipse, step

NAME = "falena_2"
PICTURE = "falena_2"
BLOCK = 2.34
INK = (3, 2, 2)
INK_MAX = 0.05
SPUR = 8.0
TIDY = False
SILK, SILK_LIGHT = (24, 13, 4), (108, 82, 90)
ROLES = rig_post.ROLES
LEGS = []

BONES = [
    ("base", None, (128, 244), (128, 222)),
    ("low", "base", (128, 224), (124, 180)),
    ("mid", "low", (124, 180), (122, 128)),
    ("top", "mid", (122, 128), (120, 74)),
    ("flame1", "top", (118, 50), (118, 30)), ("flame2", "flame1", (118, 28), (128, 2)),
    ("ef", "top", (85, 116), (85, 110)), ("en", "top", (121, 119), (121, 112)),
    ("lid_far", "top", (85, 101), (85, 132)), ("lid_near", "top", (121, 103), (121, 136)),
]
LOOSE = [("flame1", 0.35, 120.0, 9.0), ("flame2", 0.7, 90.0, 7.0), ("mid", 0.06, 150.0, 10.0), ("top", 0.12, 130.0, 9.0)]

FLAME = [(100, 0), (148, 0), (148, 34), (138, 49), (118, 50), (102, 48)]
EYE_FAR = [(79, 102), (89, 102), (92, 108), (92, 126), (89, 131), (81, 131), (79, 120)]
EYE_NEAR = [(110, 113), (117, 103), (127, 103), (134, 110), (134, 127), (127, 135.5), (116, 135.5), (110, 128)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    # Sotto, la fiamma finisce stretta sullo stoppino: quando si abbassa o si piega non spunta di fianco alla candela.
    flame = new("flame", ["flame1", "flame2"]).reach(ellipse(119, 50, 10, 5), outlined=False, grow=0.0)
    flame.take(src, FLAME)
    # Gli occhi si spostano dentro la crepa: sotto resta buio.
    eyes = []
    for name, shape in (("ef", EYE_FAR), ("en", EYE_NEAR)):
        eye = new(name, [name]).reach(outlined=False, grow=0.0, keeps=True)
        eye.take_mask(src, _inside(shape) & (src[..., 0] > 0.4))
        eyes.append(eye)
    body = new("body", ["base", "low", "mid", "top"]).reach(outlined=False)
    body.fill(ellipse(85, 117, 10, 20), (8, 4, 3))
    body.fill(ellipse(121, 119, 16, 21), (8, 4, 3))
    body.take_rest(src, [(0, 44), (256, 44), (256, 256), (0, 256)], [flame] + eyes)
    parts = [flame, body] + eyes
    for name, (cx, cy, rx, ry) in (("lid_far", (85.5, 117, 7.5, 18)), ("lid_near", (121.5, 119.5, 14.5, 19.5))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), (10, 5, 3))
        lid.fill(ellipse(cx, cy - 2, rx * 0.92, ry * 0.86), SILK)
        left = cx - rx * (0.3 if name == "lid_far" else 0.7)      # quello lontano e' sul bordo: la riga non deve uscire dalla sagoma
        lid.fill([(left, cy + 5), (cx + rx * 0.7, cy + 5), (cx + rx * 0.7, cy + 8), (left, cy + 8)], SILK_LIGHT)
        parts.append(lid)
    return parts


def _inside(shape):
    from rig_core import poly_mask
    return poly_mask(shape) > 0.5


def weigh(part, w):
    if part.name == "body":
        y = w.y
        a, b, c = step(234, 212, y), step(196, 160, y), step(150, 112, y)
        w.put("base", 1 - a).put("low", a - b).put("mid", b - c).put("top", c)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_post.clips()
