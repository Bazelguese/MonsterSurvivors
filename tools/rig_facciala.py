"""Ricetta di Facciala (pipistrello, stadio 3): le ali aperte sono una faccia. La bocca si spalanca, gli occhi si chiudono,
i lembi strappati in basso ondeggiano, le ossa d'acciaio coi ganci battono e le due falci fanno da zanne.
Si sforna con python3 tools/rig_bake.py facciala."""

import numpy as np

import rig_moves
import rig_bat
import rig_bat_face
from rig_core import Part, dust, ellipse, smooth_shape, step
from rig_float import Float, off_ground

NAME = "pipistrello_3"
PICTURE = "pipistrello_3"
BLOCK = 1.6
INK = (4, 4, 0)
INK_MAX = 0.05
INK_REACH = 5.0
SPUR = 7.0
TIDY = True
PINK = (190, 10, 70)
# Da elite: come avanza (prowl).
ROLES = {**rig_moves.ROLES, "prowl": "incede"}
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

# I tagli seguono il contorno di ognuno, pixel per pixel: cosi' nessuno si porta via il nero del vicino.
EAR_FAR = [(57, 157.6), (59.4, 148), (61.4, 142.5), (66.5, 134), (72, 130), (80, 124), (87, 120.6), (94, 121), (95, 131), (93.4, 143), (92.4, 145), (84, 150), (80.5, 151.6), (76, 151.4), (71, 154.4), (68.4, 159), (67.6, 164), (64, 162), (61, 160)]
EAR_NEAR = [(95, 168), (95.4, 163), (97, 158), (99, 150), (100.3, 146.6), (100.3, 143), (108, 136), (118, 130), (130, 126), (140, 125), (141, 133), (140, 146), (139, 157), (136, 159), (131, 158.6), (122, 159), (112, 162), (105, 165), (100, 169)]
FACE = [(39, 176), (39, 170), (42, 163), (41.6, 158), (47, 155.6), (57.4, 156), (57.4, 157.6), (61, 160), (64, 162), (67.6, 164), (68.4, 159), (71, 154.4), (76, 151.4), (80.5, 151.6), (84, 150), (92.4, 145), (95, 143), (100, 143), (100.3, 146.6), (99, 150), (97, 158), (95.4, 163), (95, 168), (100, 169), (105, 165), (112, 162), (122, 159), (131, 158.6), (136, 159), (139, 157), (142.4, 157), (142.4, 164),
        (141.4, 168), (140.4, 172), (141.4, 176), (144, 177.4), (144, 181.4), (141, 182.4), (135, 180.8), (129, 180), (128.4, 185), (125, 191.4), (120, 196.4), (117, 199.6), (121.6, 203), (122, 210), (120.4, 216), (117.4, 220), (119.6, 224), (119, 230), (119, 237.4), (113.6, 240), (112, 248), (101, 242), (100.6, 238.4), (98.6, 237.6), (95.5, 238), (92, 237), (88, 234.5), (84, 235.5), (82, 234.5), (78.5, 233.5), (72, 236.4), (65, 239), (58, 239), (54, 214), (56, 200), (62, 195), (56, 193.4), (51, 187.6), (48, 181), (47, 175.4), (43.5, 175.6)]
FAR = [(0, 0), (66, 0), (66.5, 135.6), (62, 142.5), (60, 148), (57.4, 156), (47, 155.6), (41.6, 158), (42, 163), (39, 170), (39, 176), (43.5, 175.6), (47, 175.4), (48, 181), (51, 187.6), (56, 193.4), (62, 195), (58, 198.4), (55, 204), (54, 214), (55, 221), (57, 228), (58, 234), (0, 240)]
BLADE = [(100.2, 210), (100.8, 204), (104, 199.4), (108, 198), (113, 198), (117, 200), (119, 204), (118.8, 209), (118, 212.4), (115.6, 217), (114, 222), (113, 228), (113, 235), (113.8, 241), (113.6, 244), (111.6, 244.4), (109, 241), (106, 236), (103, 228), (101, 220)]
BLADE_FAR = [(54, 214), (55, 204), (58, 198.4), (62, 195), (66, 194), (70, 195.4), (73.6, 198.6), (74, 203), (71, 206), (68.6, 210), (66.6, 214), (65.4, 219), (65.2, 226), (65.2, 237), (64, 239.6), (61.4, 239), (59.4, 235), (57, 228), (55, 221)]
FOOT = [(119.6, 224), (122, 226.6), (126.4, 231.6), (131, 235.6), (135, 238.4), (138, 241.5), (137.4, 245), (133, 250), (124, 255), (116, 253), (110, 251), (111.6, 244.4), (113.6, 244), (113.8, 240), (119, 237.4), (119, 230)]
FOOT_FAR = [(73.4, 244), (75.4, 236.6), (78.5, 233.5), (82, 234.5), (84, 235.5), (88, 234.5), (92, 237), (95.5, 238), (98.6, 237.6), (101, 238.4), (97, 242.4), (90, 246), (83, 248.4), (75, 247)]
SKIN, MOUTH = (235, 33, 99), (56, 5, 9)


def build_parts(src):
    dust(src)
    rig_bat.clean_rim(src, INK)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    pink = lambda c: (c[..., 0] > 0.5) & (c[..., 1] < 0.45)
    dark = lambda c: c.max(-1) < 0.3
    own = {"keeps": True, "grow": 3.0}
    blade_far = new("blade_far", ["blade_far"]).reach(ellipse(66, 201, 6, 5), **own).take(src, BLADE_FAR)
    blade = new("blade", ["blade_near"]).reach(ellipse(111, 203, 7, 5), **own).take(src, BLADE)
    foot_far = new("foot_far", ["foot_far"]).reach(ellipse(88, 231, 9, 8), like=dark, **own).fill(ellipse(88, 230, 8, 7), (32, 31, 38)).take(src, FOOT_FAR)
    foot = new("foot", ["foot_near"]).reach(ellipse(124, 228, 9, 9), like=dark, **own).fill(ellipse(124, 227, 8, 8), (32, 31, 38)).take(src, FOOT)
    ear_far = new("ear_far", ["ear_far"]).reach(ellipse(74, 158, 11, 9), like=dark, **own).take(src, EAR_FAR)
    ear_near = new("ear_near", ["ear_near"]).reach(ellipse(114, 163, 17, 8), like=dark, **own).take(src, EAR_NEAR)
    # Sotto le due falci la bocca continua: il buio, il labbro e l'angolo del mento, dipinti a mano.
    face = new("face", ["body", "jaw"])
    face.reach(smooth_shape([(60, 197), (57, 206), (57, 222), (60, 234), (68, 237), (90, 233), (112, 238), (118, 234), (118, 222), (120, 206), (114, 197)]), line=3.2, keeps=True, grow=2.0)
    face.fill([(54, 192), (74, 194), (74, 240), (54, 240)], SKIN)
    face.fill([(98, 192), (123, 196), (123, 242), (98, 242)], SKIN)
    face.fill([(60, 207), (66, 203), (76, 204), (76, 222), (68, 221), (62, 218)], MOUTH)
    face.fill([(96, 202), (119, 204), (119, 213), (115, 219), (104, 224), (96, 222)], MOUTH)
    face.stroke([(75, 202), (66, 202), (61, 206), (60, 213), (62, 219), (68, 223)], 3.0)
    face.stroke([(98, 201), (108, 200), (118, 203)], 3.0)
    face.stroke([(97, 227), (106, 225), (116, 219.5)], 3.0)
    face.take(src, FACE, minus=(EAR_FAR, EAR_NEAR, BLADE, BLADE_FAR, FOOT, FOOT_FAR))
    far = new("wing_far", ["body", "fa", "fb", "fc", "fs"]).reach(smooth_shape([(50, 160), (62, 144), (76, 152), (86, 180), (80, 216), (60, 226)]), like=pink, **own)
    far.fill([(40, 156), (60, 140), (90, 150), (90, 230), (54, 232), (46, 180)], SKIN).take(src, FAR)
    wing = new("wing", ["body", "na", "nb", "nc", "nd", "ne", "ns"]).reach(smooth_shape([(146, 172), (112, 168), (96, 184), (98, 212), (112, 222), (134, 212)]), like=pink, **own)
    wing.fill([(90, 160), (144, 168), (136, 226), (90, 230)], SKIN)
    wing.take_rest(src, [(142, 0), (256, 0), (256, 256), (112, 256), (112, 196), (128, 178), (142, 178)], [blade_far, blade, foot_far, foot, face, far, ear_far, ear_near])
    parts = [far, wing, foot_far, foot, ear_far, ear_near, face]
    # Palpebre a due toni; la riga di chi dorme e' quasi dritta, inclinata come l'occhio.
    for name, shape, line in (("lid_near", [(95, 187), (104, 182), (118, 178), (127, 177), (127, 186), (120, 193), (110, 196), (100, 193)], [(98, 190.4), (107, 190.6), (117, 188), (126, 183.4)]),
                              ("lid_far", [(49, 176), (58, 178), (67, 186), (68, 191), (60, 193), (53, 188)], [(51, 182), (58, 187), (68, 190)])):
        lid = new(name, [name])
        lid.fill(shape, (150, 8, 58))
        lid.stroke(line, 3.0)
        parts.append(lid)
    return parts + [blade_far, blade]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "face":
        # Si allunga solo il buio della bocca, fra i denti di sopra e quelli di sotto: labbra e denti restano interi.
        jaw = step(207, 214, y)
        w.put("jaw", jaw).put("body", 1 - jaw)
    elif part.name == "wing":
        # In alto seguono le ossa dell'ala, in basso e' un telo che pende; la pelle dietro la faccia resta ferma con lei.
        low = step(0, 26, (y - 178) - 0.35 * (x - 124))
        w.chain(["na", "nb", "nc", "nd", "ne"], 4.0)
        w.w *= (1 - low)[:, None]
        w.add("ns", low)
        still = step(136, 122, x)
        w.w *= (1 - still)[:, None]
        w.add("body", still)
    elif part.name == "wing_far":
        low = step(158, 184, y)
        w.chain(["fa", "fb", "fc"], 4.0)
        w.w *= (1 - low)[:, None]
        w.add("fs", low)
        still = step(54, 66, x) * step(136, 150, y)
        w.w *= (1 - still)[:, None]
        w.add("body", still)


def clips():
    made = rig_bat_face.clips(Float(BONES, hip=(110, 220), shoulder=(76, 196), middle=(92, 190)))
    off_ground({name: clip for name, clip in made.items() if name not in ("cade", "si_rialza")}, BONES, PICTURE, room=-8.0)
    # Chi e' a terra ci sta sdraiato: ali e falci la toccano.
    off_ground({name: made[name] for name in ("cade", "si_rialza")}, BONES, PICTURE, room=-6.0)
    return with_face(rig_bat.open_eyes(made))


def with_face(made):
    """Palpebre e mandibola si stringono con la faccia: da sole resterebbero larghe e sporgerebbero squadrate."""
    for clip in made.values():
        tracks = clip["tracks"]
        if "body.largo" in tracks:
            wide = np.asarray(tracks["body.largo"], float)
            for name in ("lid_near.largo", "lid_far.largo", "jaw.largo"):
                tracks[name] = (1.0 + np.asarray(tracks.get(name, 0.0), float)) * (1.0 + wide) - 1.0
    return made
