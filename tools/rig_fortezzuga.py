"""Ricetta di Fortezzuga (tartaruga, stadio 3), sul disegno del 2026-12-28: una fortezza bassa e larga, bocca spalancata a
tagliola, l'esca appesa a un cavo, sei piastre-pinna sul guscio e una coda a segmenti con l'aculeo.
Il guscio e' un pezzo solo e non si piega mai. Il collo e' un cannocchiale di tre anelli. Quello che non si vede da fermo:
la zampa lontana dietro, un secondo bordo che scende da sotto il guscio (la saracinesca, gate) e il buio della tana (show_cave).
Si sforna con python3 tools/rig_bake.py fortezzuga."""

import numpy as np
from PIL import Image

import rig_moves
import rig_turtle
import rig_turtle_fort
from rig_core import RES, SIDE, Part, cut, ellipse, grid, moved, near_to, over, poly_mask, smooth_shape, step
from rig_cut import share, touch_up
from rig_dots import sweep

NAME = "tartaruga_3"
PICTURE = "tartaruga_cyborg_3"
BLOCK = 1.0
INK = (6, 6, 7)
INK_MAX = 0.075
STEEL = (98, 108, 124)
STEEL_LOW = (74, 82, 97)
RED = (118, 24, 40)
RED_DARK = (78, 14, 22)
NIGHT = (17, 18, 21)

HINGE = (69.5, 187.0)      # il perno della tagliola
BONES = [
    ("body", None, (140, 190), (105, 190)),
    ("hips", "body", (178, 190), (205, 186)),
    ("chest", "body", (116, 190), (88, 190)),
    ("nk0", "chest", (108, 182), (96, 182)),
    ("nk1", "chest", (104, 180), (92, 180)),
    ("nk2", "nk1", (92, 180), (82, 180)),
    ("head", "nk2", (82, 180), (66, 176)),
    ("snout", "head", HINGE, (14, 146)),
    ("jaw", "head", HINGE, (40, 222)),
    ("maw", "head", HINGE, (48, 192)),
    ("brow", "head", HINGE, (48, 160)),             # gira col muso ma non sparisce mai: cosi' la palpebra non salta quando la testa e' dentro
    ("lid_near", "brow", (62, 153.6), (62, 162)),
    ("lure1", "head", (52, 201), (39, 197)),
    ("lure2", "lure1", (39, 197), (28, 185.5)),
    ("lure3", "lure2", (28, 185.5), (15.5, 188)),
    ("bulb", "lure3", (15.5, 188), (10, 194.5)),
    ("show_off", "bulb", (10, 194.5), (10, 200)),
    ("show_glow", "bulb", (10, 194.5), (10, 206)),
    ("show_cave", "chest", (96, 190), (76, 190)),
    ("show_eye", "chest", (92, 180), (84, 180)),
    ("gate", "body", (140, 160), (105, 160)),
    ("fin0", "body", (71, 130), (76, 106)),
    ("fin1", "body", (106, 125), (126, 75)),
    ("fin2", "body", (152, 114), (178, 86)),
    ("fin3", "body", (137, 141), (152, 119)),
    ("fin4", "body", (168, 141), (180, 123)),
    ("fin5", "body", (188, 131), (198, 116)),
    ("tail1", "hips", (203, 184), (221, 182)),
    ("tail2", "tail1", (221, 182), (235, 172)),
    ("tail3", "tail2", (235, 172), (241, 154)),
    ("tail4", "tail3", (241, 154), (241, 137)),
    ("tail5", "tail4", (241, 137), (242, 111)),
    ("fn1", "chest", (143, 195), (147, 215)),
    ("fn2", "fn1", (147, 215), (142, 233)),
    ("fn3", "fn2", (142, 233), (116, 248)),
    ("girdle", "chest", (61, 186), (61, 200)),      # la spalla lontana: rientra nel guscio insieme alla zampa
    ("ff1", "girdle", (61, 186), (64, 205)),
    ("ff2", "ff1", (64, 205), (59, 223)),
    ("ff3", "ff2", (59, 223), (32, 238)),
    ("hn1", "hips", (203, 189), (207, 206)),
    ("hn2", "hn1", (207, 206), (204, 221)),
    ("hn3", "hn2", (204, 221), (184, 232)),
    ("hf1", "hips", (140, 183), (144, 199)),
    ("hf2", "hf1", (144, 199), (141, 214)),
    ("hf3", "hf2", (141, 214), (121, 225)),
]
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("lure1", 0.15, 120.0, 11.0), ("lure2", 0.35, 90.0, 9.0), ("lure3", 0.6, 70.0, 7.0), ("tail2", 0.06, 220.0, 20.0), ("tail3", 0.08, 200.0, 18.0), ("tail4", 0.1, 180.0, 16.0)]

# Di chi e' la pelle (il contorno si divide da se'). I tagli passano in mezzo alle righe nere.
BULB = ellipse(10.2, 194.6, 8.4, 8.4)
LURE = [(12, 186), (18, 181), (28, 182), (36, 191), (42, 199.2), (52.6, 199), (53, 202.6), (40, 203), (32, 198), (26, 189.5), (18, 190.5), (13, 194)]
FIN0 = [(62, 134), (62, 124), (70, 104), (79.5, 103), (79, 116), (77, 124), (72, 131), (66, 135)]
FIN1 = [(89, 126), (88.5, 116), (92, 100), (104, 84), (122, 71), (131, 71), (128, 90), (125, 101), (121.6, 101), (121.4, 116), (117, 120), (110, 124.5), (94, 126.4)]
FIN2 = [(131, 114.5), (134, 110), (141, 101), (150, 91), (167, 82), (183, 82), (178, 97), (171, 108), (168.5, 115.5), (165, 117), (142, 117), (141, 113.8), (136, 114)]
FIN3 = [(121, 141.5), (122, 138), (131, 128), (143, 119), (156, 115.5), (155, 120), (150.6, 130), (146.5, 141.8), (132, 142)]
FIN4 = [(154, 137), (158, 130), (168, 122.5), (182, 121), (181, 126), (177, 134), (174.5, 141.8), (160, 141), (157, 138)]
FIN5 = [(182, 124), (181, 118), (190, 112), (201, 112), (199, 122), (196, 128), (189, 133), (186, 131)]
SHELL = [(61.5, 146), (61.5, 134), (68, 128), (76, 112), (92, 106), (120, 98), (140, 98), (170, 112), (186, 116), (200, 126), (203, 128), (204, 148), (206, 150), (213, 158), (212, 168), (200, 178), (184, 186), (168, 188.6), (150, 186.5), (136, 184.4), (124, 180), (116, 175), (110, 169.5), (104, 162), (98, 156), (91, 149), (84, 145), (78, 146), (72, 149), (66, 149)]
TIP = [(52, 136), (62.6, 136), (62.6, 146), (60, 149), (52, 149)]      # fra la prima piastra e il sopracciglio
HEAD = [(4, 120), (30, 120), (52, 142), (62, 147.5), (69, 150), (72.4, 154), (74.2, 160), (76, 166), (78.4, 168), (79.6, 199.5), (74, 199.5), (69, 197.5), (66.6, 193.5), (66.4, 188.5), (62, 181), (60, 172.5), (57.5, 174.5), (53, 175.5), (52.6, 170), (52, 163), (45, 159.5), (40.5, 159.5), (38.5, 164.5), (34.5, 164.5), (32.8, 154), (29, 154), (26.5, 159), (26, 168), (20, 170), (12, 156), (4, 140)]
JAW = [(31, 208), (38.2, 209), (39.5, 221), (45.5, 221), (45.3, 211), (52, 217), (53.6, 205.4), (59.4, 209.4), (60.5, 197), (63.4, 189.8), (66, 189.4), (66.6, 193.5), (69, 197.5), (74, 199.5), (79.6, 199.5), (78, 205), (71, 210), (60, 219), (50, 231), (34, 231.6), (31, 229)]
MOUTH = [(26, 152), (36, 150), (66, 168), (69, 190), (62, 212), (52, 222), (39, 222), (37, 206), (30, 180), (29, 168), (25, 162)]
NECK1 = [(71, 153), (78, 157.6), (84.5, 165), (88.6, 174), (88.8, 185), (85, 196), (80, 201), (79, 201)]
NECK2 = [(76, 151), (90, 151.5), (100, 158), (106.5, 168), (106.6, 186), (101, 200), (92, 203), (84, 199), (87, 192), (89.5, 184), (89, 173), (84, 163), (79, 157)]
TAIL = [(200, 163), (214, 160), (226, 153), (228, 130), (236, 108), (250, 108), (256, 140), (253, 176), (240, 192), (222, 193), (217, 199), (211, 196), (205, 184), (202, 178)]
FRONT = [(120.4, 200), (124, 191), (131, 187.4), (136, 186.5), (150, 187), (158, 193), (165, 210), (163, 232), (160, 256), (108, 256), (108, 236), (120, 227.6), (122.8, 225), (122.6, 207)]
HIND = [(176, 206), (180, 192), (190, 184), (203, 184), (212, 194), (224, 200), (232, 222), (226, 240), (178, 240), (176, 220), (188, 215), (180, 210)]
FRONT_FAR = [(24, 246), (24, 224), (31, 231), (50, 232), (60, 219), (68, 211), (74, 212), (74.5, 220), (78, 222), (80, 246)]


def shrunk(img, center, sx, sy, dx=0.0, dy=0.0, tint=1.0):
    """Il disegno rimpicciolito attorno a un punto, spostato e scurito: i pezzi che stanno dentro ad altri."""
    pic = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
    cx, cy = center[0] * RES, center[1] * RES
    pic = pic.transform((SIDE, SIDE), Image.AFFINE, (1 / sx, 0, cx - (cx + dx * RES) / sx, 0, 1 / sy, cy - (cy + dy * RES) / sy), Image.NEAREST)
    out = np.asarray(pic, dtype=np.float32) / 255.0
    out[..., :3] *= tint
    return out


def close_pins(src, most=12):
    """I forellini del ritaglio lungo i riflessi bianchi (il bianco era quasi quello dello sfondo): solo buchi chiusi, piccoli,
    col colore dei pixel li' attorno."""
    empty = src[..., 3] <= 0.5
    seen = np.zeros_like(empty)
    beside = lambda y, x: [(b, a) for b, a in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)) if 0 <= b < SIDE and 0 <= a < SIDE]
    full = ~empty
    rim = empty & (np.roll(full, 1, 0) | np.roll(full, -1, 0) | np.roll(full, 1, 1) | np.roll(full, -1, 1))
    for y, x in zip(*np.nonzero(rim)):
        if seen[y, x]:
            continue
        hole, k = [(y, x)], 0
        while k < len(hole) and len(hole) <= most:
            hole += [q for q in beside(*hole[k]) if empty[q] and q not in hole]
            k += 1
        for q in hole:
            seen[q] = True
        if len(hole) <= most:
            around_it = {q for spot in hole for q in beside(*spot) if full[q]}
            for spot in hole:
                near = sorted(around_it, key=lambda q: (q[0] - spot[0]) ** 2 + (q[1] - spot[1]) ** 2)[:3]
                src[spot] = np.append(np.mean([src[q][:3] for q in near], 0), 1.0)


def build_parts(src):
    close_pins(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    # Dentro la figura niente pixel a meta' (la lampada e i riflessi erano quasi del colore dello sfondo).
    for spot in (ellipse(10.2, 194.6, 6.4, 6.4), [(14, 189), (20, 184), (28, 184), (30, 187), (20, 187.6), (16, 190)], [(24, 131), (30, 131), (48, 143), (44, 143), (30, 136)]):
        src[poly_mask(spot) > 0.5, 3] = 1.0
    glass = (poly_mask(BULB) > 0.5) & (src[..., 3] > 0.5)
    # Un filo di luce sul bordo alto del ginocchio: quando la zampa si piega sotto il guscio resta leggibile.
    shine = Part("shine", [], 1.0, INK).stroke(ellipse(199.9, 207.2, 10.2, 8.5, 12, -1.2, 0.5), 1.9, (78, 96, 109)).painted()
    src[(shine[..., 3] > 0.5) & (src[..., :3].max(-1) > 0.09), :3] = np.array((78, 96, 109)) / 255.0
    near_leg, back_leg = cut(src, FRONT), cut(src, HIND)

    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(back_leg, -64, -8, (0.66, 0.66, 0.68))
    tail = new("tail", ["tail1", "tail2", "tail3", "tail4", "tail5"]).reach(smooth_shape([(190, 176), (204, 166), (214, 172), (216, 196), (204, 200), (190, 192)]))
    ff = new("front_far", ["ff1", "ff2", "ff3"])
    # La gamba lontana e' quella vicina, senza unghie: le sue si vedono sotto il mento, e il dorso del piede e' dipinto.
    ff.under = moved(cut(near_leg, [(108, 180), (170, 180), (170, 256), (150, 256), (142, 236), (126, 231), (108, 231)]), -84, -10, (0.84, 0.84, 0.86))
    ff.fill(smooth_shape([(27, 235), (31, 225), (40, 219), (54, 218), (64, 222), (68, 232), (58, 238), (40, 238)]), (44, 56, 67), 2.4)
    ff.stroke([(37, 225), (46, 222), (54, 222)], 2.0, (64, 80, 94))
    belly = new("belly", ["body"])
    belly.fill(smooth_shape([(66, 190), (74, 160), (92, 146), (150, 160), (200, 166), (208, 184), (200, 206), (180, 212), (150, 216), (120, 216), (90, 212), (72, 210)]), (26, 27, 30))
    # Le piastre del ventre continuano dietro la zampa davanti.
    belly.fill([(118, 207), (130, 206), (150, 206), (172, 206), (170, 213), (165, 217.4), (150, 222.6), (134, 225.6), (118, 226)], (104, 91, 77), 2.6)
    belly.fill([(118, 221.6), (134, 221), (150, 218), (165, 212.8), (166, 215), (150, 220.6), (134, 223.8), (118, 224.4)], (150, 112, 26))
    belly.stroke([(140, 206), (143, 224)], 2.0).stroke([(158, 206), (160, 219)], 2.0)
    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(180, 196), (184, 176), (200, 170), (216, 180), (218, 200), (200, 206)]))
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(122, 200), (124, 182), (140, 173), (158, 180), (164, 200), (142, 210)]))
    neck0 = new("neck0", ["nk0"])
    neck0.fill(smooth_shape([(78, 158), (90, 153), (100, 161), (104, 178), (99, 194), (88, 199), (77, 192), (73, 176)]), (22, 26, 31), 2.2)
    neck0.stroke([(94, 162), (98, 178), (94, 191)], 2.4, (33, 42, 50))
    neck2 = new("neck2", ["nk1"]).reach(smooth_shape([(70, 158), (84, 146), (98, 152), (100, 180), (92, 200), (76, 200), (68, 180)]))
    neck1 = new("neck1", ["nk2"]).reach(smooth_shape([(60, 164), (70, 152), (82, 158), (86, 180), (78, 202), (64, 202), (56, 184)]), like=lambda c: c.max(-1) < 0.43)
    cave = new("show_cave", ["show_cave"])
    mouth = new("mouth", ["snout", "jaw", "maw"])
    mouth.fill([(26, 150), (50, 150), (72, 160), (76, 190), (62, 214), (52, 224), (38, 224), (38, 206), (32, 180), (29, 168)], RED)
    mouth.fill([(50, 176), (62, 170), (74, 176), (74, 188), (50, 188)], RED_DARK)
    mouth.fill([(30, 168), (34, 168), (43, 188), (43, 208), (38, 208), (37, 196), (31, 180)], STEEL_LOW, 1.6)
    lure = new("lure", ["lure1", "lure2", "lure3"])
    bulb = new("bulb", ["bulb"])
    jaw = new("jaw", ["jaw"]).reach(ellipse(*HINGE, 12.0, 13.5), line=2.0, shade=1.0, like=lambda c: (c[..., 0] - c[..., 1] < 0.03) & (c.max(-1) > 0.36) & (c.max(-1) < 0.55))
    head = new("head", ["snout"])
    gate = new("gate", ["gate"])
    shell = new("shell", ["body"]).reach(smooth_shape([(64, 134), (70, 120), (80, 112), (92, 106), (112, 101), (140, 101), (160, 108), (178, 117), (194, 122), (201, 134), (196, 142), (120, 142)]), line=2.6, shade=0.9, like=lambda c: (c.max(-1) < 0.4) & (c[..., 0] < c[..., 2] + 0.01))
    fins = [new(f"fin{k}", [f"fin{k}"]) for k in range(6)]
    for fin in fins:
        fin.keeps = True

    # Un puntino color sabbia rimasto fra testa e collo.
    tan = (poly_mask([(71, 154), (80, 154), (80, 163), (71, 163)]) > 0.5) & (src[..., 0] - src[..., 2] > 0.08)
    src[tan, :3] = np.array((62, 84, 104)) / 255.0
    # La guancia: nel disegno dietro l'occhio c'era una toppa piu' chiara coi bordi dritti, e il dietro della testa era senza riga.
    metal = np.array((101, 109, 125)) / 255.0
    cheek = (poly_mask([(66.5, 160), (71, 155.4), (77.4, 155.4), (77.4, 168), (56, 168), (59, 165.4), (64, 165.4)]) > 0.5) & (src[..., :3].max(-1) > 0.44) & (src[..., 0] > 0.36)
    src[cheek, :3] = metal * (1.0 + 0.05 * np.clip((163.0 - grid()[1]) / 8.0, -1.0, 1.0))[cheek][:, None]
    back = Part("back", [], 0.0, INK).stroke([(73, 157), (75.6, 161), (77.2, 166), (78, 172)], 1.9).painted()
    src[back[..., 3] > 0.5, :3] = np.array(INK) / 255.0
    # Il pezzetto fra la prima piastra e il sopracciglio non e' di nessuno: via, cosi' il bordo del guscio finisce con una riga liscia.
    light = (src[..., 3] > 0.5) & (src[..., :3].max(-1) > 0.4)
    skin = light & ((poly_mask([(62, 138), (74, 133), (74, 149), (62, 149)]) > 0.5) | (poly_mask([(44, 146), (68, 146), (68, 154), (44, 154)]) > 0.5) | (poly_mask(FIN0) > 0.5))
    src[(poly_mask(TIP) > 0.5) & ~near_to(skin, 2.4), 3] = 0.0
    share(src, [*zip(fins, (FIN0, FIN1, FIN2, FIN3, FIN4, FIN5)), (shell, SHELL), (head, HEAD), (jaw, JAW), (lure, LURE), (mouth, MOUTH), (neck1, NECK1), (neck2, NECK2), (fn, FRONT), (hn, HIND), (ff, FRONT_FAR), (tail, TAIL), (belly, None)],
          INK_MAX, 3.4, 5.0, lines={"lure": 2.6, "fin3": 2.4, "fin4": 2.4, "fin5": 2.4}, without=glass, even=0.5)
    # Le punte nere dove mascella, muso e collo si toccano: restano al ventre, che sta dietro.
    corner = poly_mask([(79.8, 195), (88, 195), (88, 210), (76, 210), (76, 206), (79.8, 200)]) > 0.5
    for part in (head, jaw):
        spot = corner & (part.real[..., 3] > 0.5)
        part.real[spot, 3] = 0.0
        belly.real[spot] = src[spot]
    # Le righe rimaste a chi sta dietro, lungo il taglio: quando il pezzo davanti si alza sarebbero puntini neri.
    black = lambda c: c.max(-1) < 0.075
    touch_up(src, neck2, [(77, 155), (84, 160), (91, 171), (92, 186), (87, 199), (81, 199), (85.4, 186), (85, 173), (79, 162)], (33, 41, 48), black)
    outside = near_to(src[..., 3] <= 0.5, 3.0)
    touch_up(src, shell, near_to(np.any([fin.real[..., 3] > 0.5 for fin in fins], 0), 1.9) & ~outside, (42, 54, 64), black)
    bulb.keeps, bulb.grow = True, 0.0
    bulb.take_mask(src, glass)

    # La saracinesca: la fascia bassa del guscio, col suo bordo, piu' stretta e piu' scura. Da ferma sta tutta dietro il guscio.
    low = shell.real.copy()
    low[..., 3] *= poly_mask([(104, 134), (120, 134), (208, 140), (214, 156), (212, 192), (110, 192), (101, 160)]) > 0.5
    gate.under = shrunk(low, (150, 160), 0.9, 1.0, 0.0, -30.0, 0.74)
    edge = Part("edge", [], BLOCK, INK).stroke([(107, 105), (105.6, 118), (107.6, 129), (112, 137)], 2.6).painted()
    gate.under = over(gate.under, edge)
    cave.fill(smooth_shape([(70, 172), (76, 156), (92, 148), (122, 168), (130, 196), (122, 209), (96, 211), (76, 208), (68, 192)]), NIGHT, 2.4)
    cave.stroke([(80, 200), (92, 204), (112, 204)], 1.6, (32, 34, 40)).stroke([(84, 164), (79, 176), (80, 190)], 1.6, (30, 32, 38))
    eye = new("show_eye", ["show_eye"])
    eye.fill([(83, 178.5), (92, 180), (91, 184), (86, 184)], (236, 240, 246))
    off = new("show_off", ["show_off"])
    off.fill(ellipse(10.2, 194.6, 7.6, 7.6), (52, 58, 70), 1.6).fill(ellipse(8.2, 192.4, 2.6, 2.2), (96, 106, 122))
    glow = new("show_glow", ["show_glow"])
    glow.fill(star(10.2, 194.6, 15.5, 9.6), (176, 214, 226)).fill(ellipse(10.2, 194.6, 9.2, 9.2), (222, 244, 250)).fill(ellipse(10.2, 194.6, 6.8, 6.8), (255, 255, 255))

    lid = new("lid_near", ["lid_near"])
    lid.fill([(56, 153.6), (67.5, 153.6), (67.5, 159.6), (64, 161.6), (59, 160.6), (56, 158)], STEEL_LOW)
    lid.stroke([(56, 159), (61, 160.2), (67.4, 159.6)], 1.7)
    sweep(src, [hf, tail, ff, belly, hn, fn, neck2, neck1, mouth, lure, jaw, head, shell, *fins])
    return [hf, tail, ff, belly, hn, fn, neck0, neck2, neck1, cave, eye, mouth, lure, glow, bulb, off, jaw, head, lid, gate, shell, *fins]


def star(cx, cy, far, near, points=8):
    """Una stella tonda: i raggi della lampada."""
    out = []
    for k in range(points * 2):
        a, r = np.pi * k / points, (far if k % 4 == 0 else far * 0.8) if k % 2 == 0 else near
        out.append((cx + r * np.sin(a), cy - r * np.cos(a)))
    return out


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "tail":
        # Segmenti rigidi: si piega solo nelle giunture.
        w.chain(part.bones, 9.0)
    elif part.name == "lure":
        w.chain(part.bones, 3.0)
    elif part.name == "mouth":
        # In mezzo sta ferma, sopra segue il muso, sotto la mascella.
        up, low = step(192, 166, y), step(188, 208, y)
        w.put("snout", up).put("jaw", low).put("maw", 1 - up - low)
    else:
        rig_turtle.pillar(w, part.bones[-3:], 14.0)


def clips():
    return rig_turtle_fort.clips(rig_turtle.Shell(BONES, bite=44.0, snout=27.0, wide=0.35, gape=30.0, down=23.0, splay=(22.0, 16.0, -14.0, -10.0), whip=(0.2, 0.2, 0.2, 0.2, 0.2), late=0.02))
