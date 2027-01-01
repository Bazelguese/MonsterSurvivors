"""Ricetta del bruco di ferro, stadio 1: il bruco verde. Un testone con due occhi che vanno ognuno per conto suo, una bocca a puntino
che si spalanca, la gola chiara, i piedini tozzi e un gran corno molle in fondo alla schiena. Si sforna con python3 tools/rig_bake.py bruco_1."""

import rig_cut
import rig_dots
import rig_grub_glutton
import rig_moves
from rig_ant import Shell
from rig_core import Part, curve, ellipse, smooth_shape, step

NAME = "bruco_1"
PICTURE = "bruco_1"
BLOCK = 1.33
INK = (28, 18, 12)
INK_MAX = 0.155
SPUR = 0.0
TIDY = True
DARK, GREEN, SHINE = (54, 100, 50), (106, 166, 44), (142, 192, 56)      # l'ombra, la pelle e i suoi lustri
THROAT, CREASE = (128, 140, 86), (24, 42, 20)
WHITE, GREY = (234, 234, 228), (122, 118, 102)
PIT, TONGUE, TONGUE_LIGHT = (74, 14, 18), (158, 54, 50), (194, 88, 76)
ROLES = {**rig_moves.ROLES, "hit": "ingoia", "gallop": "galoppa"}

BONES = [
    ("body", None, (140, 238), (140, 150)),
    ("s3", "body", (214, 224), (214, 130)),
    ("s2", "body", (166, 234), (166, 150)),
    ("s1", "body", (112, 238), (112, 170)),
    ("gola", "s1", (66, 232), (66, 184)),
    ("head", "s1", (112, 188), (70, 100)),
    ("en", "head", (84.5, 147), (84.5, 129)), ("un", "en", (92.2, 148), (92.2, 142)),
    ("ef", "head", (15.5, 147), (15.5, 131)), ("uf", "ef", (11, 148), (11, 142)),
    ("lid_far", "head", (15.4, 126), (15.4, 152)), ("lid_near", "head", (84.4, 126), (84.4, 152)), ("lid_low_far", "head", (15.4, 169), (15.4, 150)), ("lid_low_near", "head", (84.4, 169), (84.4, 150)),
    ("lid_mouth", "head", (44, 152), (44, 174)),
    ("c1", "s3", (223, 106), (222, 72)), ("c2", "c1", (222, 72), (208, 45)), ("c3", "c2", (208, 45), (181, 34)), ("c4", "c3", (181, 34), (147, 47)),
    ("p1", None, (122, 230), (122, 250)), ("p2", None, (160, 230), (160, 246)), ("p3", None, (198, 222), (198, 238)), ("p4", None, (228, 212), (228, 227)),
    ("q1", None, (42, 228), (42, 244)), ("q2", None, (66, 230), (66, 242)),
]
LEGS = []
LOOSE = [("c1", 0.10, 150.0, 7.0), ("c2", 0.20, 120.0, 6.0), ("c3", 0.32, 100.0, 5.5), ("c4", 0.45, 85.0, 5.0)]

HEAD = [(0, 60), (128, 60), (131, 108), (135, 118), (138.6, 130), (141.4, 148), (137, 158), (129, 164), (128, 174), (130.6, 186), (126, 195), (118, 201), (101, 199), (92, 193), (84, 186), (72, 180), (62, 177), (38, 177), (30, 180.4), (24.4, 183), (24, 189), (22, 194), (14, 197), (0, 190)]
FEET = {
    "p1": [(104, 256), (105, 241), (103.6, 228), (103.6, 217), (108, 208), (115, 203), (134, 201), (140, 208), (144, 214), (145.4, 224), (143, 233), (137, 245), (130, 256)],
    "p2": [(143, 256), (149, 240), (147, 232), (149, 216), (156, 210), (166, 208), (172, 211), (175.4, 219), (176, 229), (174, 243), (166, 256)],
    "p3": [(180, 246), (187, 234), (187, 220), (187, 207), (194, 202), (204, 201.6), (209, 208), (211, 218), (212, 226), (210, 240), (200, 250)],
    "p4": [(212, 236), (214, 222), (213, 210), (215, 199), (222, 194), (236, 193), (244, 196), (250, 214), (246, 236)],
}
SLAB = [(0, 104), (170, 104), (196, 90.6), (206, 91.4), (216, 91.4), (224, 93.6), (232, 98), (239, 104), (243, 109), (256, 109), (256, 250), (146, 250), (146, 243), (77, 243), (77, 236.4), (67, 234), (54, 232), (44, 227), (38, 220), (34, 212), (29, 206), (0, 200)]
HORN = [(136, 0), (256, 0), (256, 112), (186, 112), (186, 60), (136, 60)]
EYES = {"en": ellipse(84.4, 147.4, 20.6, 21.4), "ef": [(0, 124), (18, 124), (23, 131), (25.6, 140), (25.6, 152), (23, 161), (19.4, 166), (14, 169), (0, 169)]}


def build_parts(src):
    # Le grinze fra testa e corpo nel disegno si interrompono: continuate, cosi' la testa ha un orlo anche li'.
    for line in ([(141, 146), (138.6, 155), (131, 163), (128, 168)], [(128, 172), (129.6, 180), (129, 187)]):
        _ink(src, line, 2.6)
    rig_cut.erase(src, [(56, 241), (61, 241), (61, 245), (56, 245)], [(235, 192), (239.6, 192), (239.6, 197.6), (237.4, 197.6)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    horn = new("horn", ["c1", "c2", "c3", "c4"])
    horn.fill(smooth_shape([(202, 84), (240, 84), (246, 104), (238, 122), (222, 128), (206, 120), (199, 102)]), DARK, 6.0)
    slab = new("slab", ["s1", "s2", "s3", "gola"])
    # Il collo sotto la testa: un anello come gli altri, con la gola chiara che gli sale davanti.
    slab.fill(smooth_shape([(26, 200), (24, 168), (42, 138), (72, 120), (104, 112), (132, 111.6), (150, 126), (156, 170), (140, 216), (90, 226), (44, 222)]), DARK, 6.0)
    slab.fill(smooth_shape([(28, 200), (30, 172), (46, 152), (70, 146), (90, 160), (112, 182), (122, 206), (112, 224), (60, 224)]), THROAT)
    slab.stroke(curve([(46, 151), (70, 145), (91, 159), (113, 181), (123, 203)]), 3.0, (58, 62, 32))
    # Dietro i piedini la pancia finisce diritta.
    slab.fill([(98, 200), (150, 196), (180, 196), (240, 186), (241, 200), (214, 224), (182, 231), (148, 236), (112, 239.5), (98, 239.5)], DARK)
    slab.fill([(98, 200), (112, 200), (116, 214), (112, 238), (98, 238)], THROAT)
    slab.stroke([(100, 239.6), (112, 239.6), (146, 235), (182, 230), (212, 222), (232, 206), (241, 190)], 6.0)
    # Il mento: quando la testa si stacca dal petto, sotto la guancia c'e' ancora gola.
    chin = new("chin", ["head"])
    chin.fill(smooth_shape([(23, 184), (30, 172), (60, 168), (96, 180), (118, 194), (108, 204), (80, 206), (50, 203), (31, 197)]), THROAT, 3.4)
    q1, q2 = new("q1", ["q1", "s1"]), new("q2", ["q2", "s1"])
    q1.fill(smooth_shape([(25, 226), (28, 208), (42, 200), (56, 208), (60, 228), (56, 243), (44, 246), (32, 240)]), DARK, 6.0)
    q2.fill(smooth_shape([(54, 224), (58, 210), (68, 208), (78, 214), (80, 230), (74, 242), (60, 242)]), DARK, 6.0)
    feet = [new(name, [name, seg]) for name, seg in (("p1", "s1"), ("p2", "s2"), ("p3", "s3"), ("p4", "s3"))]
    head = new("head", ["head"])
    # Sotto gli occhi la testa e' intera, col suo orlo dalla parte di quello lontano.
    head.fill(ellipse(84.4, 147.4, 22, 23), GREEN)
    head.fill([(14, 120), (28, 120), (28, 172), (16, 172), (13, 160), (12, 146), (14, 132)], GREEN)
    head.stroke(curve([(21, 119), (15, 130), (12.6, 146), (14, 160), (15, 172)]), 6.4)
    head.fill([(35, 147), (52, 147), (52, 157), (35, 157)], GREEN)
    parts_eyes = []
    for name in ("en", "ef"):
        eye = new(name, [name])
        eye.fill([(86, 140), (92.4, 140), (92.4, 155), (86, 155)] if name == "en" else [(9, 140), (15, 140), (15, 155), (9, 155)], WHITE)
        if name == "en":
            eye.fill([(92.4, 140), (97, 140), (97, 155), (91, 155), (92.4, 151)], GREY)
        else:
            eye.stroke([(8.2, 140), (8.2, 156)], 3.0)
        parts_eyes.append(eye)
    un, uf = new("un", ["un"]), new("uf", ["uf"])
    un.fill(ellipse(92.2, 147.6, 3.3, 5.0), (22, 20, 16))
    uf.fill(ellipse(11.2, 147.6, 2.5, 4.8), (22, 20, 16))
    rig_cut.share(src, [(parts_eyes[0], EYES["en"]), (parts_eyes[1], EYES["ef"]), (head, HEAD)]
                  + [(foot, FEET[foot.name]) for foot in feet]
                  + [(slab, SLAB), (horn, HORN), (q1, [(0, 200), (56.6, 200), (56.6, 256), (0, 256)]), (q2, [(54, 200), (80, 200), (80, 256), (54, 256)])],
                  ink_max=INK_MAX, wide=6.6, lines={"en": 5.0, "ef": 9.0}, crumb=6.0, even=0.8)
    # Le briciole di riga altrui rimaste lungo i tagli: tornano pelle.
    touch = lambda part, where, color, which: rig_cut.touch_up(src, part, where, color, which)
    dark = lambda level: lambda rgb: rgb.max(-1) < level
    touch(head, ellipse(84.4, 147.4, 25, 26), GREEN, dark(0.6))
    touch(head, [(17, 122), (30, 122), (30, 170), (18, 170), (16, 150)], GREEN, dark(0.6))
    touch(slab, [(30, 172), (66, 172), (90, 182), (112, 196), (117, 203), (98, 204), (80, 192), (62, 184), (40, 184), (31.6, 187)], THROAT, dark(0.5))
    touch(slab, [(98, 202), (110, 202), (110, 235), (98, 235)], THROAT, dark(0.5))
    touch(slab, [(114, 202), (236, 192), (236, 200), (214, 217), (182, 225), (146, 230), (114, 232)], DARK, dark(0.36))
    for x0, y0, x1, y1 in ((135, 121.4, 139.4, 124.8), (132, 155, 141, 162.6), (128, 185.4, 131.4, 189.8)):      # tre schegge dell'orlo della testa rimaste sul corpo
        touch(slab, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], DARK, dark(0.3))
    # Le pupille sono intere e tutte nere: si prendono a mano, dopo il taglio.
    for pupil, eye, spot in ((un, parts_eyes[0], ellipse(92.2, 147.6, 3.3, 5.0)), (uf, parts_eyes[1], ellipse(11.4, 147.6, 2.5, 4.8))):
        pupil.take(src, spot)
        pupil.keeps, pupil.grow = True, 0.0
        eye.real[..., 3] *= pupil.real[..., 3] < 0.5
        touch(pupil, spot, (22, 20, 16), lambda rgb: rgb.max(-1) > -1)
    # Dove la pupilla c'era resta il bianco, o il grigio dell'ombra.
    touch(parts_eyes[0], [(86, 140), (92.6, 140), (92.6, 146), (92.6, 154), (86, 154)], WHITE, dark(0.42))
    touch(parts_eyes[0], [(92.6, 140), (97, 140), (97, 155), (92.6, 155)], GREY, dark(0.4))
    touch(parts_eyes[1], [(8.6, 141), (13.4, 141), (13.4, 154), (8.6, 154)], WHITE, dark(0.42))
    # Le palpebre: quella di sopra scende con la sua riga sul bordo, quella di sotto le viene incontro solo quando l'occhio si chiude.
    lids = []
    for side, (cx, rx) in (("near", (84.4, 20.6)), ("far", (15.4, 11.6))):
        for name in ("lid_low_", "lid_"):
            low = name == "lid_low_"
            lid = new(name + side, [name + side])
            near = side == "near"
            cut = (lambda pts: [(x, max(y, 150.0)) for x, y in pts]) if low else (lambda pts: [(x, min(y, 152.0)) for x, y in pts])
            # Pelle uguale a quella attorno, piu' larga dell'occhio: niente cerchio, resta solo la riga. L'orlo c'e' solo dove l'occhio lontano fa da profilo.
            if not near:
                lid.fill(cut(ellipse(cx, 147.4, rx, 21.2)), INK)
            lid.fill(cut(ellipse(cx + (0.0 if near else 4.4), 147.4, rx + 1.2 if near else rx - 1.0, 27.0)), GREEN)
            if not low:
                lid.stroke([(cx - 0.8 * rx, 150.2), (cx, 151.4), (cx + 0.8 * rx, 150.2)] if side == "near" else [(9, 150.6), (22, 150.6)], 3.4)
            lids.append(lid)
    # La bocca aperta: un ovale storto sotto e in mezzo agli occhi, che non li tocca mai. Da chiusa resta il puntino del disegno.
    mouth = new("lid_mouth", ["lid_mouth"])
    mouth.fill(smooth_shape([(28.6, 158), (32, 150.6), (38, 149), (44, 147.2), (50.6, 149.4), (56.4, 151), (59.6, 157.6), (57.4, 164.6), (53.4, 170), (46, 172), (40, 174.4), (33, 170.6), (30.4, 164.6)]), INK)
    mouth.fill(smooth_shape([(32, 158), (35, 153.4), (39.6, 153), (44, 151), (49.4, 153.2), (54, 154.6), (56, 158.4), (54, 163.6), (50.6, 167.2), (45, 168.6), (40, 170.8), (35.6, 167.6), (33.8, 163)]), PIT)
    mouth.fill(smooth_shape([(35, 165.6), (39, 161.6), (43.6, 162.6), (48, 160.8), (52.6, 163.4), (50.2, 167), (45, 168.4), (40, 170.4), (36.2, 167.8)]), TONGUE)
    mouth.fill(smooth_shape([(38.4, 165), (41.4, 163.6), (44, 164.8), (42, 167), (39.4, 167)]), TONGUE_LIGHT)
    parts = [horn, q2, q1, chin, slab] + feet[::-1] + [head] + parts_eyes[::-1] + [uf, un] + lids + [mouth]
    rig_dots.sweep(src, parts)
    return parts


def _ink(src, line, width):
    pen = Part("riga", [], 0.0, CREASE)
    pen.stroke(curve(line), width)
    a = pen.painted()
    on = a[..., 3:4] * (src[..., 3:4] > 0.5)
    src[..., :3] = src[..., :3] * (1 - on) + a[..., :3] * on


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "slab":
        a, b = step(118, 164, x), step(166, 212, x)
        throat = (1 - a) * step(1.25, 0.55, (((x - 62) / 52) ** 2 + ((y - 208) / 34) ** 2) ** 0.5)
        w.put("s1", 1 - a - throat).put("gola", throat).put("s2", a - b).put("s3", b)
    elif part.name == "horn":
        w.chain(part.bones, 4.0)
    else:
        down = step(*{"p1": (206, 236), "p2": (212, 234), "p3": (204, 226), "p4": (196, 216), "q1": (206, 230), "q2": (212, 234)}[part.name], y)
        w.put(part.bones[0], down).put(part.bones[1], 1 - down)


HULL = {
    "s1": [(28, 196), (32, 216), (46, 234), (70, 243), (112, 243), (140, 238), (130, 112)],
    "s2": [(150, 238), (182, 233), (150, 116), (176, 110)],
    "s3": [(212, 226), (240, 200), (246, 170), (252, 140), (246, 110), (186, 104), (206, 92), (236, 96)],
    "head": [(10, 188), (22, 196), (14, 170), (6, 150), (6, 134), (18, 118), (26, 100), (46, 82), (78, 76), (104, 80), (124, 98), (134, 114), (100, 200), (124, 198)],
    "c2": [(214, 38), (236, 58)], "c3": [(180, 21), (200, 24), (184, 48)], "c4": [(146, 44), (148, 53), (160, 27)],
}


def clips():
    return rig_moves.softly(rig_grub_glutton.clips(Shell(BONES), HULL), BONES, teme=0.6)
