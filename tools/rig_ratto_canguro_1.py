"""Ricetta del ratto canguro, stadio 1: il topino rasoterra, col piede lunghissimo, le frange gialle al tallone e il pennacchio a strisce.
Nel disegno la gamba lontana non si vede: e' la stessa di quella vicina, in ombra, proprio dietro. Coscia, stinco e piede si fondono
senza riga: ognuno ha un orlo suo, nascosto dietro al vicino. Si sforna con python3 tools/rig_bake.py ratto_canguro_1."""

import numpy as np

import rig_cut
import rig_dots
import rig_hopper as h
import rig_hopper_sand
import rig_hopper_scamp
import rig_moves
from rig_core import Part, aside_bones, find_line, smooth_shape, step, wipe
from rig_four import Four

NAME = "ratto_canguro_1"
PICTURE = "ratto_canguro_1"
BLOCK = 2 / 3
INK = (6, 4, 4)
INK_MAX = 0.25
ROLES = rig_moves.ROLES
FUR, SHADE, BROWN, DEEP = (228, 186, 122), (177, 130, 84), (92, 60, 50), (60, 30, 22)
CREAM, GREY, PINK = (237, 229, 214), (199, 189, 177), (246, 180, 136)
RUST, RUST_LIGHT, RUST_DARK, YELLOW, GOLD = (180, 112, 68), (220, 150, 88), (150, 90, 54), (255, 230, 82), (214, 158, 62)

# Gli effetti stanno dipinti in piccolo in alto a sinistra: dove, e quanto piu' piccoli.
CORNER = {"sand": (128, 200), "mound": (128, 200), "seed": (128, 128), "splash": (128, 200)}      # dove sta il perno di ogni effetto nel suo foglio
ASIDE = tuple(CORNER)      # i loro punti, da fermi, stanno fuori dal foglio (rig_core)
SIZES = {"sand": 1.0, "mound": 0.96, "seed": 1.0, "splash": 1.28}      # quanto e' grande nel foglio rispetto alla misura che i gesti chiamano 1

BONES = [
    ("body", None, (142, 200), (142, 170)),
    ("hips", "body", (142, 188), (160, 184)),
    ("chest", "body", (114, 194), (92, 188)),
    ("head", "chest", (86, 190), (50, 186)),
    ("snout", "head", (24, 197), (6, 198)), ("cheek", "head", (58, 206), (58, 224)), ("mouth", "head", (29, 206), (29, 216)),
    ("ear_near", "head", (68, 181), (90, 150)), ("ear_far", "head", (42, 164), (40, 142)),
    ("lid_near", "head", (48, 182), (48, 200)), ("lid_far", "head", (17, 180), (17, 192)),
    ("tail1", "hips", (160, 186), (187, 187)), ("tail2", "tail1", (187, 187), (212, 177)), ("tail3", "tail2", (212, 177), (228, 156)), ("tail4", "tail3", (228, 156), (226, 126)),
    ("tail5", "tail4", (226, 126), (210, 94)), ("tail6", "tail5", (210, 94), (205, 58)), ("tail7", "tail6", (205, 58), (238, 12)),
    ("fn1", "chest", (91, 212), (95, 227)), ("fn2", "fn1", (95, 227), (86, 239)), ("fn3", "fn2", (86, 239), (70, 243)),
    ("ff1", "chest", (70, 212), (67, 224)), ("ff2", "ff1", (67, 224), (56, 234)), ("ff3", "ff2", (56, 234), (43, 238)),
    ("hn1", "hips", (141, 186), (121, 206)), ("hn2", "hn1", (121, 206), (157, 232)), ("hn3", "hn2", (157, 232), (98, 246)),
    ("ham_near", "hn1", (141, 186), (125, 204)), ("frill_near", "hn2", (156, 221), (192, 220)),
    ("hf1", "hips", (141, 186), (121, 206)), ("hf2", "hf1", (121, 206), (157, 232)), ("hf3", "hf2", (157, 232), (98, 246)),
    ("ham_far", "hf1", (141, 186), (125, 204)), ("frill_far", "hf2", (156, 221), (192, 220)),
    ("still", "body", (142, 200), (142, 190)), *aside_bones(CORNER, "still"),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("tail6", 0.06, 120.0, 10.0), ("tail7", 0.1, 110.0, 10.0), ("ear_near", 0.2, 200.0, 13.0), ("ear_far", 0.2, 200.0, 13.0), ("frill_near", 0.16, 130.0, 9.0), ("frill_far", 0.16, 130.0, 9.0)]
TAIL = [f"tail{k}" for k in range(1, 8)]

EAR_NEAR = [(59, 158), (64, 150), (72, 141), (90, 141), (99, 150), (99, 171), (95, 180), (84, 186), (69, 187.5), (69, 183), (63, 180), (63, 167), (67.5, 166), (66, 158), (61, 161)]
EAR_FAR = [(24, 136), (58, 136), (58, 156), (52, 158), (42, 160.5), (33, 164), (26, 167)]
HEAD = [(0, 150), (26, 166), (33, 163), (42, 159.5), (52, 157), (60, 157), (98, 150), (98, 170), (94, 178), (86, 184), (78, 187.5), (70, 188), (66, 190), (78, 191), (88, 195.5), (94.6, 203), (94.6, 206), (85, 207), (84, 210), (86.4, 214), (86.4, 224.5), (81, 225), (80.5, 231), (68, 231), (58, 224.5), (46, 226), (0, 226)]
ARM = [(84, 211.5), (90, 211), (96, 214), (98.6, 217), (100.4, 220), (100.4, 226), (99, 232), (93, 240), (88, 246), (80, 249), (62, 249), (62, 234), (72, 232), (79, 232), (80, 226), (87, 225), (85, 214)]
ARM_FAR = [(36, 226), (48, 221), (58, 223.5), (70, 229), (66, 233), (54, 244), (36, 244)]
HAUNCH = [(110.6, 183), (112, 184.5), (123, 174.5), (136, 167), (148, 164), (157, 166.5), (160.6, 173), (163, 180), (165.4, 186), (165.6, 201), (163, 207), (157, 208.5), (155, 214), (155, 222), (150, 222), (142, 216), (137, 212), (127, 211), (118, 206), (110.6, 199.5)]
SHIN = [(110.6, 199), (118, 205.5), (127, 210.5), (137, 211.5), (142, 215.5), (150, 221.5), (156, 221.5), (156, 229), (149, 226), (139, 230), (134, 227), (126, 221.3), (121, 217.3), (116, 212.6), (112.4, 208.6), (110.6, 205)]
FOOT = [(92, 231.6), (110, 231), (125, 230), (138, 230), (149, 225.8), (153, 226.6), (156, 229), (161, 231), (169, 236.5), (169, 243), (150, 251), (128, 257), (92, 257)]
FRILL = [(155, 208), (164, 207), (170, 204), (182, 208), (199, 208), (199, 232), (188, 235), (187, 240), (169, 242), (168, 236.5), (161, 231), (156, 228), (155, 221)]
TAIL_AREA = [(156, 163), (164, 168), (172, 60), (172, 0), (256, 0), (256, 201), (166.5, 201), (166.5, 189), (161.5, 175)]


def build_parts(src):
    wipe(src, [(66, 230), (73, 230), (73, 236), (66, 236)], [(90, 232), (99, 232), (99, 243), (90, 243)])
    src[int(226.5 * 3):int(230 * 3), int(128 * 3):int(135 * 3), :3] = 0.02      # un puntino bianco nel nero fra pancia e piede
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False)
    ink = (src[..., 3] > 0.5) & find_line(src, src[..., 3] > 0.5, INK_MAX)
    tail = new("tail", ["hips", *TAIL])
    h.limb(tail, [(146, 178), (158, 172), (172, 178), (180, 187), (172, 196), (156, 197), (146, 190)], RUST)
    body = new("body", ["body", "hips", "chest", "head"])
    # Sotto la coscia il sedere e' tondo; sotto la testa il collo; la pancia chiara arriva fino alle zampe dietro.
    h.limb(body, [(66, 176), (74, 162), (92, 152), (120, 149), (142, 154), (157, 168), (165, 184), (164, 200), (154, 214), (138, 225), (112, 230), (88, 230), (72, 220), (64, 200)], FUR, 4.0,
           ([(62, 196), (84, 194), (100, 186), (112, 188), (128, 204), (140, 222), (112, 230), (86, 230), (68, 218)], CREAM), ([(66, 214), (88, 210), (106, 204), (122, 214), (140, 224), (112, 230), (84, 230)], GREY))
    head = new("head", ["head", "snout", "cheek"])
    h.limb(head, [(58, 158), (70, 155), (82, 160), (88, 172), (84, 186), (70, 196), (56, 190), (52, 170)], FUR)
    head.fill(smooth_shape([(30, 164), (44, 160), (58, 158), (58, 168), (40, 172)]), FUR)
    ear_n, ear_f = new("ear_near", ["ear_near"]), new("ear_far", ["ear_far"])
    h.limb(ear_f, [(30, 158), (54, 154), (52, 168), (40, 173), (30, 170)], FUR)
    arm = new("arm_near", ["chest", "fn1", "fn2", "fn3"])
    h.limb(arm, [(82, 206), (92, 203), (101, 210), (102, 222), (92, 226), (83, 222), (80, 214)], FUR)
    arm_f = new("arm_far", ["chest", "ff1", "ff2", "ff3"])
    h.limb(arm_f, [(60, 208), (72, 205), (80, 212), (78, 224), (68, 232), (56, 229), (56, 218)], SHADE)
    haunch = new("haunch", ["ham_near"])
    h.limb(haunch, [(111, 186), (124, 173), (146, 165), (160, 172), (166.5, 188), (165, 201), (158, 212), (146, 220), (132, 221), (118, 212), (110.6, 202)], FUR, 3.4, ([(113, 203), (128, 210), (146, 212), (158, 206), (156, 214), (144, 220), (130, 221)], SHADE))
    shin = new("shin", ["hn2"])
    h.limb(shin, [(111, 201), (117, 197), (126, 200), (142, 212), (158, 220), (165, 230), (158, 238), (146, 234), (130, 226), (114, 212)], SHADE)
    foot = new("foot", ["hn3"])
    h.limb(foot, [(112, 235), (130, 232), (148, 225), (160, 226), (167, 234), (162, 242), (146, 245), (120, 250), (104, 248)], SHADE)
    frill = new("frill", ["frill_near"])
    frill.fill(smooth_shape([(146, 214), (156, 207), (168, 210), (172, 222), (164, 232), (152, 229)]), GOLD, 3.4).fill(smooth_shape([(150, 216), (160, 211), (170, 216), (170, 226), (158, 226)]), YELLOW)
    rig_cut.share(src, [(foot, FOOT), (shin, SHIN), (haunch, HAUNCH), (ear_n, EAR_NEAR), (head, HEAD), (arm, ARM), (body, None), (frill, FRILL), (tail, TAIL_AREA), (arm_f, ARM_FAR), (ear_f, EAR_FAR)], INK_MAX, 3.9)
    # La gamba lontana: la stessa, in ombra.
    far = [h.double("frill_far", ["frill_far"], frill, BLOCK), h.double("haunch_far", ["ham_far"], haunch, BLOCK), h.double("shin_far", ["hf2"], shin, BLOCK), h.double("foot_far", ["hf3"], foot, BLOCK)]
    hems = [h.hem(n, b, p, src, ink, BLOCK) for n, b, p in (("haunch", ["ham_near"], haunch), ("shin", ["hn2"], shin), ("foot", ["hn3"], foot))]
    lid = Part("lid_near", ["lid_near"], BLOCK, INK).fill(h.disc(48, 191.4, 9.4, 1.0), (150, 108, 72)).fill([(39, 192), (57, 192), (56, 197), (51, 200.6), (45, 200.6), (40, 197)], (206, 160, 104)).stroke([(40, 192), (48, 193.4), (56.4, 192.4)], 2.7)
    lid_f = Part("lid_far", ["lid_far"], BLOCK, INK).fill(h.disc(17, 186.4, 5.0, 0.72), (150, 108, 72)).stroke([(14, 187.4), (20.4, 187)], 2.2)
    mouth = Part("show_mouth", ["mouth"], BLOCK, INK).fill(smooth_shape([(21, 208), (28, 206), (36, 206.6), (35, 213), (29, 217.6), (23, 214.6)]), (92, 26, 28)).fill(smooth_shape([(25, 213), (30, 211.6), (33.6, 213), (30, 216.6), (26, 215.4)]), (226, 116, 110)).stroke(smooth_shape([(21, 208), (28, 206), (36, 206.6), (35, 213), (29, 217.6), (23, 214.6)]), 2.4, DEEP)
    effects = [draw(Part(f"show_{n}", [n], 1.0, INK), CORNER[n]) for n, draw in (("sand", rig_hopper_sand.big_wave), ("mound", rig_hopper_sand.mound))]
    effects.append(Part("show_seed", ["seed"], 0.4, INK).reach(outlined=False))
    rig_hopper_scamp.seed(h.Brush(effects[-1], CORNER["seed"], SIZES["seed"]))
    splash = rig_hopper_sand.crown(Part("show_splash", ["splash"], 1.0, INK), CORNER["splash"])
    parts = [splash, *far, tail, arm_f, ear_f, hems[0], body, hems[1], frill, haunch, hems[2], shin, foot, arm, head, lid_f, lid, mouth, ear_n, *effects]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        back, front, neck = step(126, 150, x), step(122, 98, x), step(84, 66, x)
        w.put("hips", back).put("head", front * neck * 0.7).put("chest", front * (1 - neck * 0.7)).put("body", np.maximum(1 - back - front, 0.0))
    elif part.name == "tail":
        w.chain(TAIL, 5.0)
        root = step(172, 156, x) * step(150, 165, y)
        w.w *= (1 - root)[:, None]
        w.add("hips", root)
    elif part.name == "head":
        nose = step(26, 14, x) * step(180, 188, y)
        puff = 0.9 * step(1.0, 0.35, np.hypot((x - 58) / 32.0, (y - 214) / 18.0)) * (1 - nose)
        w.put("snout", nose).put("cheek", puff).put("head", 1 - nose - puff)
    elif part.name.startswith("arm"):
        root, up, low, foot = part.bones
        near = part.name == "arm_near"
        top, knee, heel = ((214, 204), (222, 232), (236, 242)) if near else ((212, 204), (220, 228), (231, 237))
        top, knee, heel = step(*top, y), step(*knee, y), step(*heel, y)
        w.put(root, top).put(up, (1 - top) * (1 - knee)).put(low, (1 - top) * knee * (1 - heel)).put(foot, (1 - top) * knee * heel)


# I punti che possono toccare terra, ognuno col suo osso (la coda e i piedi ci pensano da soli).
EDGE = [((4, 195), "head"), ((8, 209), "head"), ((30, 223), "head"), ((60, 229), "head"), ((40, 138), "ear_far"), ((80, 141), "ear_near"), ((97, 160), "ear_near"), ((78, 230), "chest"), ((102, 232), "chest"), ((130, 229), "body"),
        ((110, 142), "chest"), ((140, 149), "body"), ((158, 168), "hips"), ((166, 190), "hips"), ((162, 206), "hips"), ((146, 222), "hips")]


# Quanto resta grande la coda nei gesti in cui non lo regge da terra: intera frusterebbe a ogni mossa.
CALM = {"morde": 0.7, "piomba": 0.7, "soffia": 0.7, "posa": 0.6, "chiama": 0.6, "incita": 0.55, "colpito": 0.65, "balza": 0.6, "esulta": 0.6, "trionfa": 0.6, "sussulta": 0.6}


def clips():
    four = Four(BONES, hip=(141, 186), shoulder=(84, 212), middle=(114, 192))
    foot = h.Foot((157, 232), (99, 248), (156, 243))
    tail = h.Tail(BONES, TAIL, rig_hopper_scamp.SHAPES, high=[9, 10, 16, 30, 36, 28, 19])
    return rig_hopper_scamp.clips(h.Hopper(four, BONES, {"tail": tail}, {"hn": foot, "hf": foot}, CALM), BONES, EDGE, SIZES)
