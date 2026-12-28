"""Ricetta di Aquilaccio (pipistrello, stadio 2): ali di pelle tese su ossa d'acciaio, muso d'aquila, due falci che pendono
sotto il petto e sferzano quando colpisce. Si sforna con python3 tools/rig_bake.py aquilaccio."""

import numpy as np

import rig_moves
import rig_bat
import rig_bat_kite
import rig_dots
from rig_core import Part, dust, ellipse, smooth_shape, step
from rig_float import Float, off_ground

NAME = "pipistrello_2"
PICTURE = "pipistrello_2"
BLOCK = 1.3
INK = (4, 4, 0)
INK_MAX = 0.05
INK_REACH = 5.0
SPUR = 7.0
TIDY = True
FUR = (50, 50, 55)
ROLES = rig_moves.ROLES
FLOATS = True
LEGS = []

BONES = [
    ("body", None, (106, 210), (106, 150)),
    ("head", "body", (98, 196), (92, 150)),
    ("ear_near", "head", (112, 164), (134, 132)), ("ear_far", "head", (76, 158), (88, 126)),
    ("jaw", "head", (82, 196), (82, 208)),
    ("lid_near", "head", (101, 176), (101, 194)), ("lid_far", "head", (68, 174), (68, 188)),
    ("na", "body", (126, 180), (152, 167)), ("nb", "na", (152, 167), (170, 130)), ("nc", "nb", (172, 128), (250, 126)), ("nd", "nb", (174, 132), (218, 170)), ("ne", "na", (153, 170), (180, 198)),
    ("fa", "body", (68, 158), (57, 122)), ("fb", "fa", (54, 116), (6, 92)), ("fc", "fa", (52, 122), (24, 142)),
    ("blade_near", "body", (111, 204), (111, 246)), ("blade_far", "body", (68, 200), (60, 236)),
    ("foot_near", "body", (124, 230), (124, 252)), ("foot_far", "body", (88, 226), (84, 246)),
    ("tail", "body", (134, 214), (168, 224)),
]
LOOSE = [("ear_near", 0.35, 130.0, 9.0), ("ear_far", 0.35, 130.0, 9.0), ("blade_near", 0.3, 90.0, 7.0), ("blade_far", 0.3, 90.0, 7.0), ("tail", 0.3, 110.0, 9.0), ("foot_near", 0.35, 100.0, 8.0), ("foot_far", 0.35, 100.0, 8.0)]

# I tagli seguono il contorno di ognuno, pixel per pixel: cosi' nessuno si porta via il nero del vicino.
NEAR = [(133.5, 172), (136, 169), (146, 164), (154, 150), (162, 138), (159, 126), (164, 116), (174, 111), (184, 112), (190, 116), (204, 112), (232, 114), (258, 122), (258, 134), (240, 136), (228, 143), (222, 156), (226, 174), (214, 175), (204, 172), (192, 178), (185, 188), (184, 204), (175, 199), (168, 195.6), (160, 195.6), (152, 197.6), (145, 197.4), (133, 192.6), (126, 190), (127, 183), (131, 178)]
FAR = [(0, 98), (0, 86), (22, 87), (46, 103), (58, 103), (66, 112), (67, 124), (65.4, 130), (68, 135.6), (64, 143), (60.4, 150), (59, 158), (55, 162.4), (50, 156), (40, 147), (22, 148), (18, 140), (22, 132), (20, 116), (12, 102)]
HEAD = [(50, 163.4), (55, 162.4), (59, 158), (60.4, 150), (64, 143), (68, 135.6), (76, 126), (88, 121), (93, 121), (92.4, 143.8), (99, 142.6), (101, 146), (114, 133), (137, 126), (139, 140), (137, 154), (131.4, 169.6), (133.5, 172), (131, 178), (127, 183), (126, 190), (122.5, 191), (118, 192), (119.6, 197.6), (110, 197), (103, 197.6), (97.6, 196), (96.4, 200), (95, 204), (89, 208.6), (82, 208), (76, 207.4), (71.6, 204), (71, 199), (64, 200), (58, 195), (50, 186)]
BLADE = [(100.8, 201), (103, 198), (108, 196.8), (114, 197.4), (118, 200), (120.3, 205), (120.5, 210), (119, 215), (117.2, 221), (115.4, 228), (114, 232), (113.2, 238), (113, 247), (109, 246), (105.5, 239.6), (103.4, 233.4), (102, 226), (101.2, 216), (100.8, 208)]
BLADE_FAR = [(64.4, 200), (67.5, 198), (71.2, 199), (71.4, 204), (72.5, 209), (76.5, 211), (76, 215), (73.4, 219), (70, 224), (67, 229), (64.6, 237), (62, 240), (56, 239), (56, 222), (60, 210)]
FOOT = [(114.6, 230), (116, 226), (119.6, 226), (124, 230.6), (130, 233.8), (135, 236), (137, 239), (139, 244), (132, 251), (126, 256), (110, 252), (111, 244), (113.2, 241), (117, 238), (120.6, 237)]
FOOT_FAR = [(80, 232.4), (84, 229.4), (88, 228.6), (92, 231), (95, 233), (99, 234.4), (100, 240), (95, 243), (86, 249), (70, 247), (72, 239), (76, 233)]


def build_parts(src):
    dust(src)
    rig_bat.clean_rim(src, INK)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    skin = lambda c: c.max(-1) < 0.35
    own = {"keeps": True, "grow": 3.0}
    far = new("wing_far", ["fa", "fb", "fc"]).reach(smooth_shape([(56, 158), (59, 144), (68, 144), (78, 160), (74, 172), (62, 170)]), like=skin, **own).take(src, FAR)
    wing = new("wing", ["na", "nb", "nc", "nd", "ne"]).reach(smooth_shape([(134, 171), (120, 175), (112, 184), (118, 193), (134, 193)]), like=skin, **own).take(src, NEAR)
    foot_far = new("foot_far", ["foot_far"]).reach(ellipse(89, 226, 9, 9), like=skin, **own).take(src, FOOT_FAR)
    foot = new("foot", ["foot_near"]).reach(ellipse(124, 226, 10, 9), like=skin, **own).take(src, FOOT)
    blade_far = new("blade_far", ["blade_far"]).reach(ellipse(70, 199, 5, 7), **own).take(src, BLADE_FAR)
    head = new("head", ["head", "ear_near", "ear_far", "jaw"]).reach(keeps=True).take(src, HEAD)
    blade = new("blade", ["blade_near"]).reach(ellipse(110, 200, 9, 6), **own).take(src, BLADE)
    body = new("body", ["body", "tail"])
    body.reach(smooth_shape([(72, 208), (68, 186), (74, 166), (96, 158), (118, 162), (128, 178), (134, 196), (138, 238), (118, 233), (98, 233), (82, 228), (74, 219)]), like=skin, line=3.6, grow=5.0)
    # Sotto la falce vicina: il petto buio da una parte, la pelliccia dall'altra.
    body.fill([(99, 196), (112, 196), (116, 214), (113, 234), (99, 234)], (31, 20, 30))
    body.fill([(110, 196), (124, 196), (124, 224), (117, 222), (114.5, 208)], (68, 68, 75))
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [far, wing, foot_far, foot, blade_far, head, blade])
    parts = [far, wing, foot_far, foot, blade_far, body, blade, head]
    # Palpebre col colore di sopra e quello di sotto; la riga e' quasi dritta.
    for name, (cx, cy, rx, ry), up, low in (("lid_near", (101.2, 184.6, 7.4, 7.6), (84, 84, 92), (62, 62, 68)), ("lid_far", (67, 181, 4.8, 7.2), (62, 62, 68), (50, 50, 55))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), low)
        lid.fill([(x, min(y, cy)) for x, y in ellipse(cx, cy, rx, ry)], up)
        lid.stroke([(cx - 0.85 * rx, cy + 0.6), (cx - 0.3 * rx, cy + 1.8), (cx + 0.3 * rx, cy + 1.8), (cx + 0.85 * rx, cy + 0.6)], 2.8)
        parts.append(lid)
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        near = step(0, 16, (x - 108) * 0.6 - (y - 164) * 0.8) * step(94, 104, x)
        far = step(0, 14, (x - 72) * 0.35 - (y - 156) * 0.93) * step(98, 90, x)
        jaw = step(196, 201, y) * step(68, 73, x) * step(100, 95, x)
        w.put("ear_near", near).put("ear_far", far).put("jaw", jaw).put("head", np.clip(1 - near - far - jaw, 0, 1))
    elif part.name == "body":
        wag = step(126, 156, x)
        w.put("tail", wag).put("body", 1 - wag)
    elif part.name in ("wing", "wing_far"):
        w.chain(part.bones, 4.0)


def clips():
    made = rig_bat_kite.clips(Float(BONES, hip=(120, 214), shoulder=(84, 196), middle=(104, 188)))
    off_ground({name: clip for name, clip in made.items() if name not in ("cade", "si_rialza")}, BONES, PICTURE, room=-8.0)
    # Chi e' a terra ci sta sdraiato: ali e falci la toccano.
    off_ground({name: made[name] for name in ("cade", "si_rialza")}, BONES, PICTURE, room=1.0)
    return rig_bat.open_eyes(made)
