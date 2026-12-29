"""Ricetta del bruco di ferro, stadio 2: la crisalide. Piastre di ferro infilate una sotto l'altra su un buio dove qualcosa e' vivo, un
corno a uncino in cima, un occhio tondo con la saracinesca, vene verdi che pulsano. Sta ritta sulla punta. Si sforna con python3 tools/rig_bake.py bruco_2."""

import numpy as np

import rig_chrysalis_iron
import rig_cut
import rig_dots
import rig_moves
from rig_ant import Shell
from rig_core import Part, curve, ellipse, smooth_shape, step

NAME = "bruco_2"
PICTURE = "bruco_2"
BLOCK = 1.0
INK = (14, 14, 16)
INK_MAX = 0.13
SPUR = 0.0
TIDY = True
IRON, SHADE, BROWN, TEAL = (154, 155, 166), (112, 112, 122), (76, 70, 72), (72, 90, 100)
PLATE, PLATE_LOW = (80, 86, 91), (82, 86, 89)      # la piastra attorno all'occhio, sopra e sotto
NIGHT, GLOW, ALIVE = (18, 24, 24), (44, 92, 30), (150, 236, 40)
VEIN, HOT, DEAD, FAINT = (128, 226, 24), (222, 255, 150), (92, 112, 74), (64, 80, 54)
ROLES = {**rig_moves.ROLES, "hit": "rintocco", "leap": "dardo", "cast": "trottola", "gallop": "galoppa"}

BONES = [
    ("body", None, (141, 252), (150, 226)),
    ("k4", "body", (160, 222), (160, 200)), ("k3", "k4", (158, 194), (158, 160)), ("k2", "k3", (156, 152), (150, 110)), ("k1", "k2", (134, 108), (134, 40)),
    ("p4", "k4", (146, 224), (170, 200)), ("p3", "k3", (148, 188), (176, 170)), ("p2", "k2", (132, 146), (176, 122)), ("hood", "k1", (128, 106), (150, 50)),
    ("horn", "hood", (92, 20), (62, 30)), ("face", "k1", (108, 90), (96, 130)), ("front", "k3", (122, 164), (134, 196)),
    ("gl", "face", (106, 101), (106, 97)),
    ("lid_eye", "face", (102.2, 91), (102.2, 108)), ("lid_low_eye", "face", (102.2, 119), (102.2, 106)), ("lid_far", "face", (71, 104), (71, 131)),
]
VEINS = {
    "h": ("hood", [(95, 7), (95, 17), (94.6, 27), (90, 32)]), "a": ("hood", [(133, 25), (142, 36), (151.4, 46)]), "b": ("hood", [(155.4, 38), (153, 45), (152.6, 54), (152.4, 65)]),
    "c": ("hood", [(152.4, 64), (158, 68), (165, 73), (171, 82)]), "d": ("p2", [(172.4, 108), (173, 118), (175.6, 130), (180, 143)]),
    "e": ("p3", [(173.4, 152), (174, 162), (180, 172), (183, 179), (181.4, 188)]), "f": ("p4", [(168.6, 198), (172.6, 204), (173, 212)]),
}
for _key, (_plate, _line) in VEINS.items():
    BONES += [(f"show_on_{_key}", _plate, _line[0], _line[-1]), (f"show_off_{_key}", _plate, _line[0], _line[-1])]
BONES.append(("show_off_g", "body", (168, 216), (168, 230)))      # l'ultimo filo di vena, sulla punta: si puo' solo spegnere
# Il dorso: si vede solo mentre gira, al posto di tutto il resto. Ha le stesse giunture.
BACK = ["lid_b0", "lid_b4", "lid_b3", "lid_b2", "lid_b1"]
BONES += [("lid_b0", "body", (141, 252), (150, 226)), ("lid_b4", "lid_b0", (160, 222), (160, 200)), ("lid_b3", "lid_b4", (158, 194), (158, 160)), ("lid_b2", "lid_b3", (156, 152), (150, 110)), ("lid_b1", "lid_b2", (134, 108), (134, 40))]
LEGS = []
LOOSE = []

FRONT = [(116, 124), (125, 125), (128, 141), (133, 146), (134, 155), (140, 155), (149, 161), (151, 168), (146.6, 175), (146, 180), (148, 190), (148, 212), (140, 213), (133, 210), (126, 206), (108, 194), (96, 182), (95, 170), (92, 158), (91, 149), (98, 149), (104, 142), (110, 132)]
HOOD = [(91.4, 0), (112, 4), (130, 17), (162, 32), (178, 50), (199, 76), (195, 82), (172, 85.4), (158, 90), (148, 97), (134, 111), (126, 111), (112, 95), (102, 84.4), (88, 79), (74, 80), (72, 62), (83, 50), (85, 36), (87, 28), (91.4, 25)]
FACE = [(60, 74), (90, 74), (112, 92), (127, 109), (127, 126), (116, 124), (110, 132), (104, 142), (98, 149), (92, 149), (90, 159), (74, 159), (58, 140)]
P2 = [(124, 100), (208, 60), (208, 131), (198, 134), (184, 145), (170, 152), (150, 154), (136, 152), (126, 146)]
P3 = [(126, 138), (208, 120), (204, 186), (188, 188), (178, 194), (166, 197), (157, 194), (147, 185), (138, 170)]
P4 = [(130, 172), (204, 172), (194, 207), (180, 211), (164, 220), (145, 229), (138, 227), (130, 214)]


def veins_of(src):
    """I pixel verdi del disegno, ognuno con la sua vena: spenta, una vena deve essere larga quanto accesa."""
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    found = {}
    for y, x in zip(*np.where((g > r + 0.06) & (g > b + 0.14) & (src[..., 3] > 0.5))):
        if x < 105:
            key = "h"
        elif y < 86:
            key = min("abc", key=lambda k: min((x - a) ** 2 + (y - c) ** 2 for a, c in curve(VEINS[k][1])))
        else:
            key = "d" if y < 146 else "e" if y < 190 else "f" if y < 215 else "g"
        found.setdefault(key, []).append((x, y, DEAD if g[y, x] > 0.55 else FAINT))
    return found


def back_of(src):
    """Il dorso, ricavato dal disegno: ogni riga delle piastre, dal mezzo al bordo, messa due volte a specchio dentro la stessa sagoma. Il corno
    da dietro non si vede; la punta e' la stessa."""
    rows = np.arange(256)
    mid = np.interp(rows, [0, 20, 30, 48, 55, 75, 84, 100, 109, 124, 146, 150, 176, 184, 196, 210, 220], [100, 106, 110, 113, 112, 112, 116, 128, 136, 136, 146, 152, 152, 160, 160, 152, 150])
    out = np.zeros_like(src)
    for y in rows:
        solid = np.where(src[y // 2 * 2 + 1, :, 3] > 0.5)[0]
        if y > 216:
            out[y] = src[y]
        elif len(solid) > 2 and y > 5:
            left, right = np.interp(y // 2 * 2, [4, 14, 48, 62, 78, 90, 112, 130, 146, 165, 180, 200, 216], [101, 93, 85, 77, 72, 74, 66, 70, 82, 93, 104, 122, 133]), solid[-1]
            center, half = (left + right + 1) / 2, (right - left + 1) / 2
            for x in range(int(round(left)), right + 1):
                out[y, x] = src[y, int(np.clip(round(mid[y] + (right - mid[y]) * min(abs(x + 0.5 - center) / half, 1.0)), 0, 255))]
    return out


def build_parts(src):
    small = src[1::3, 1::3]      # il disegno alla sua misura: qui dentro e' tre volte piu' grande
    veins, dorsal = veins_of(small), back_of(small)
    new = lambda name, bones=None: Part(name, bones or [name], BLOCK, INK)
    # Dentro: buio, un bagliore verde, e due occhi che si vedono solo se le piastre si aprono davvero.
    core = new("core", ["k1", "k2", "k3", "k4", "body"])
    core.fill(smooth_shape([(112, 60), (150, 50), (172, 78), (182, 112), (180, 150), (172, 190), (160, 226), (148, 236), (142, 214), (138, 184), (126, 150), (118, 112)]), NIGHT, 3.0)
    core.fill(smooth_shape([(122, 72), (150, 62), (166, 80), (176, 112), (174, 148), (166, 188), (155, 222), (149, 214), (145, 184), (133, 150), (125, 112)]), GLOW)
    core.fill(smooth_shape([(148, 72), (160, 82), (168, 112), (167, 148), (160, 184), (153, 212), (151, 180), (146, 150), (142, 112)]), (84, 160, 34))
    core.fill([(140, 84), (178, 84), (180, 100), (140, 104)], NIGHT)
    for x, y in ((153, 94), (169, 92.6)):
        core.fill(ellipse(x, y, 5.6, 4.4), ALIVE)
        core.fill(ellipse(x - 1.4, y, 1.5, 3.4), NIGHT)
    neck = new("neck", ["k1", "k2", "k3"])
    neck.fill([(97, 128), (126, 118), (142, 168), (118, 184), (102, 170), (97, 158)], NIGHT)
    horn, hood, face, front = new("horn"), new("hood"), new("face"), new("front")
    p2, p3, p4, tip = new("p2"), new("p3"), new("p4"), new("tip", ["body"])
    horn.fill(ellipse(95, 17, 13, 14), (84, 80, 84), 3.0)
    # Ogni piastra continua sotto quella di sopra, e finisce col suo bordo.
    p2.fill([(127, 116), (130, 101), (147, 87), (170, 76), (190, 74), (190, 112), (170, 122), (130, 134)], SHADE, 3.0)
    p2.fill([(166, 78), (189, 76), (189, 104), (172, 104)], BROWN)
    p2.fill([(127, 112), (138, 100), (138, 148), (128, 146)], (92, 94, 104))
    p3.fill([(131, 158), (134, 142), (150, 144), (170, 141), (186, 134), (193, 128), (192, 160), (160, 166), (134, 176)], BROWN, 3.0)
    p3.fill([(133, 158), (136, 144), (150, 146), (162, 145), (162, 158), (150, 188), (136, 172)], SHADE)
    p4.fill([(133, 206), (138, 180), (147, 176), (157, 184), (166, 186), (187, 177), (184, 204), (160, 208), (136, 214)], BROWN, 3.0)
    p4.fill([(135, 206), (140, 182), (147, 178), (157, 186), (162, 187), (162, 206), (136, 214)], SHADE)
    tip.fill(smooth_shape([(144, 236), (142, 220), (150, 213), (166, 206), (180, 199), (182, 210), (174, 228), (158, 234)]), (66, 68, 74), 3.0)
    face.fill([(76, 82), (80, 64), (98, 58), (116, 66), (130, 92), (130, 130), (116, 142), (100, 150), (88, 150), (86, 120)], BROWN, 3.0)
    face.fill([(84, 112), (120, 112), (116, 140), (100, 149), (90, 148)], TEAL)
    front.fill([(94, 152), (104, 140), (116, 122), (127, 126), (134, 150), (150, 164), (149, 212), (134, 210), (108, 192), (97, 178)], TEAL)
    rig_cut.share(src, [(front, FRONT), (hood, HOOD), (face, FACE), (p2, P2), (p3, P3), (p4, P4), (horn, [(48, 0), (92, 0), (92, 34), (84, 40), (48, 54)]), (tip, None)], ink_max=INK_MAX, wide=3.4, crumb=5.0, even=0.6)
    # Il riflesso dell'occhio e' lo sguardo: si prende intero, e sotto resta il vetro.
    glint = new("gl")
    spot = ellipse(105.6, 101, 6.6, 6.2)
    glint.take(src, spot)
    glint.keeps, glint.grow = True, 0.0
    face.real[..., 3] *= glint.real[..., 3] < 0.5
    face.fill(ellipse(102.2, 105.4, 13.4, 13), (96, 94, 100))
    face.fill([(x, max(y, 107)) for x, y in ellipse(102.2, 105.4, 12.6, 12.4)], (118, 146, 156))
    pale = src[..., :3].mean(-1)
    glass = (glint.real[..., 3] > 0.5) & (pale < 0.6)
    src[glass, :3] = np.array((178, 178, 182)) / 255.0
    lids = []
    # La saracinesca: una lamina di ferro col suo bordo, e quella di sotto che le viene incontro.
    for name in ("lid_low_eye", "lid_eye"):
        low = name == "lid_low_eye"
        cut = (lambda pts: [(x, max(y, 106.0)) for x, y in pts]) if low else (lambda pts: [(x, min(y, 108.4)) for x, y in pts])
        lid = new(name)
        # Chiusa del tutto non resta il cerchio dell'occhio: la lamina ha il colore della piastra attorno, e si vede solo la riga.
        lid.fill(cut(ellipse(102.0, 105.2, 17.2, 16.8)), PLATE_LOW if low else PLATE)
        if not low:
            lid.stroke([(94, 98.6), (110, 98.6)], 1.6, (132, 136, 140))
            lid.stroke([(92.6, 107.2), (112, 107.2)], 2.8)
        lids.append(lid)
    far = new("lid_far")
    far.fill([(66, 104), (72, 107), (78, 118), (80, 130), (74, 130), (66, 120), (64, 110)], (70, 74, 82), 2.0)
    far.stroke([(65.4, 118), (72, 119), (78, 122)], 2.0)
    lids.append(far)
    for key in "habcdefg":
        off, room = new(f"show_off_{key}"), 1.4 if key in "defg" else 0.3      # sulle piastre in giu' il lustro chiaro della vena sta un filo piu' a sinistra
        for x, y, color in veins[key]:
            off.fill([(x - room, y - 0.3), (x + 1.3, y - 0.3), (x + 1.3, y + 1.3), (x - room, y + 1.3)], color)
        lids.append(off)
    for key, (plate, line) in VEINS.items():
        on = new(f"show_on_{key}")
        on.stroke(curve(line), 7.6, VEIN)
        on.stroke(curve(line), 3.6, HOT)
        lids.append(on)
    back = new("lid_back", BACK)
    for y in range(256):
        x = 0
        while x < 256:
            end = x + 1
            if dorsal[y, x, 3] > 0.5:
                while end < 256 and dorsal[y, end, 3] > 0.5 and np.abs(dorsal[y, end, :3] - dorsal[y, x, :3]).max() < 0.012:
                    end += 1
                back.fill([(x, y), (end, y), (end, y + 1), (x, y + 1)], [int(v * 255 + 0.5) for v in dorsal[y, x, :3]])
            x = end
    parts = [core, neck, tip, p4, p3, p2, horn, face, glint] + lids[:3] + [hood, front] + lids[3:] + [back]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    y = w.y
    if part.name == "neck":
        a, b = step(168, 154, y), step(148, 134, y)
        w.put("k3", 1 - a).put("k2", a - b).put("k1", b)
        return
    # L'anima, e il dorso, segue tutte le piastre insieme.
    a, b, c, d = step(222, 206, y), step(196, 172, y), step(156, 132, y), step(112, 88, y)
    for bone, share in zip(BACK if part.name == "lid_back" else ("body", "k4", "k3", "k2", "k1"), (1 - a, a - b, b - c, c - d, d)):
        w.put(bone, share)


HULL = {
    "body": [(135, 249), (138, 252), (144, 253), (158, 247), (170, 234), (180, 214), (142, 230), (134, 214)],
    "p4": [(186, 205), (184, 194)], "p3": [(189, 186), (190, 166), (196, 144)], "p2": [(202, 129), (201, 134), (188, 108)],
    "hood": [(196, 77), (192, 83), (182, 56), (166, 38), (130, 18), (104, 6), (84, 4), (76, 64)],
    "horn": [(60, 48), (54, 36), (56, 20), (68, 6)], "face": [(65, 106), (66, 118), (74, 131), (78, 148), (82, 156), (72, 88)], "front": [(97, 172), (98, 180), (112, 197), (130, 209)],
}


def clips():
    return rig_chrysalis_iron.clips(Shell(BONES), HULL)
