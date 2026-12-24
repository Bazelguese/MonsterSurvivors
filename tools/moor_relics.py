# Disegna il viandante (art/moor/trader.png) e i 14 cimeli della brughiera (docs/PIANO_ZONE.md, sezione 3) in art/moor/relics/:
# figure piene a toni piatti con luce da sinistra e contorno scuro, 256 px.
# Dalla radice: python3 tools/moor_relics.py
from PIL import Image, ImageDraw, ImageFilter
import math, os
S = 4; N = 256; DARK = (20, 18, 32, 255)


class Pad:
    def __init__(self):
        self.im = Image.new("RGBA", (N * S, N * S), (0, 0, 0, 0)); self.d = ImageDraw.Draw(self.im)

    def poly(self, points, color): self.d.polygon([(x * S, y * S) for x, y in points], fill=color)
    def oval(self, x, y, rx, ry, color): self.d.ellipse(((x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S), fill=color)
    def box(self, x0, y0, x1, y1, color, r=0): self.d.rounded_rectangle((x0 * S, y0 * S, x1 * S, y1 * S), r * S, fill=color)

    def line(self, points, width, color):
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            steps = max(int(math.hypot(bx - ax, by - ay) / 1.0), 1)
            for k in range(steps + 1):
                t = k / steps; self.oval(ax + (bx - ax) * t, ay + (by - ay) * t, width / 2, width / 2, color)

    def save(self, name):
        shape = self.im.getchannel("A").resize((N * 2, N * 2), Image.LANCZOS)
        edge = shape.filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(1.2)).resize((N, N), Image.LANCZOS)
        out = Image.new("RGBA", (N, N), DARK[:3] + (0,)); out.putalpha(edge)
        out.alpha_composite(self.im.resize((N, N), Image.LANCZOS)); out.save(f"art/moor/relics/{name}.png")


def arc(cx, cy, rx, ry, a, b, n=40): return [(cx + math.cos(math.radians(a + (b - a) * k / n)) * rx, cy + math.sin(math.radians(a + (b - a) * k / n)) * ry) for k in range(n + 1)]
def star(cx, cy, big, small, n=5, turn=-90): return [(cx + math.cos(math.radians(turn + k * 180 / n)) * (big if k % 2 == 0 else small), cy + math.sin(math.radians(turn + k * 180 / n)) * (big if k % 2 == 0 else small)) for k in range(n * 2)]


WOOD, WOOD_L, WOOD_D = (150, 94, 58, 255), (196, 136, 84, 255), (100, 58, 42, 255)
GOLD, GOLD_L, GOLD_D = (232, 172, 62, 255), (255, 224, 130, 255), (168, 104, 40, 255)


def hourglass(p):
    glass, light = (146, 196, 220, 255), (214, 240, 250, 255)
    p.poly([(76, 52), (180, 52), (172, 96), (136, 128), (172, 160), (180, 204), (76, 204), (84, 160), (120, 128), (84, 96)], glass)
    p.poly([(94, 84), (162, 84), (156, 98), (128, 122), (100, 98)], GOLD)
    p.poly([(128, 160), (168, 200), (88, 200)], GOLD); p.poly([(128, 160), (136, 200), (88, 200)], GOLD_L)
    p.line([(128, 118), (128, 170)], 5, GOLD_L); p.poly([(86, 60), (100, 60), (102, 92), (92, 92)], light)
    for y in (36, 200): p.box(58, y, 198, y + 22, WOOD, 6); p.box(58, y, 198, y + 8, WOOD_L, 4)
    for x in (62, 182): p.box(x, 50, x + 12, 206, WOOD_D, 3)
    p.line([(160, 62), (146, 82), (158, 92), (144, 112)], 5, (40, 52, 84, 255))


def comet(p):
    for w, c in ((1.0, (52, 104, 196, 255)), (0.66, (92, 168, 240, 255)), (0.34, (206, 238, 255, 255))):
        p.poly([(176 - 46 * w, 72 - 34 * w)] + arc(178, 78, 50 * w, 50 * w, -140, 50) + [(178 + 30 * w, 78 + 48 * w), (120 + 34 * w, 178), (104 + 6 * w, 176), (96, 214), (82, 180), (34, 226), (60, 164), (44, 158), (78, 140), (84 - 10 * w, 128)], c) if w == 1.0 else p.poly([(178 - 48 * w, 78 - 30 * w), (178 + 30 * w, 78 + 48 * w), (40 + 70 * (1 - w), 220 - 70 * (1 - w))], c)
    p.oval(178, 78, 42, 42, (150, 214, 255, 255)); p.poly(star(178, 78, 40, 18), (255, 250, 214, 255))


def strings(p):
    p.poly(arc(128, 170, 62, 54, 0, 180) + [(66, 170), (190, 170)], WOOD); p.poly(arc(120, 168, 44, 40, 60, 180) + [(76, 168)], WOOD_L)
    for s in (-1, 1):
        p.line([(128 + s * 50, 176), (128 + s * 66, 120), (128 + s * 52, 70), (128 + s * 74, 40)], 20, WOOD); p.oval(128 + s * 74, 40, 14, 14, GOLD)
    p.line([(70, 84), (186, 84)], 13, GOLD)
    for x, c in ((106, (240, 92, 74, 255)), (128, (92, 206, 120, 255)), (150, (110, 176, 250, 255))): p.line([(x, 86), (x, 190)], 7, c)
    p.box(98, 186, 158, 200, GOLD_D, 5)


def mortar(p):
    a, b, c = (64, 52, 92, 255), (104, 86, 146, 255), (170, 150, 214, 255)
    p.line([(120, 110), (186, 36)], 26, (130, 122, 150, 255)); p.oval(188, 34, 20, 20, (184, 178, 200, 255))
    p.poly([(44, 104), (212, 104), (196, 168), (160, 200), (96, 200), (60, 168)], a); p.poly([(44, 104), (110, 104), (96, 150), (100, 198), (60, 168)], b)
    p.box(80, 196, 176, 220, b, 6); p.oval(128, 104, 84, 22, c); p.oval(128, 106, 68, 14, (36, 26, 56, 255))
    p.oval(104, 104, 18, 9, (244, 104, 84, 255)); p.oval(146, 105, 20, 9, (96, 178, 250, 255)); p.poly([(62, 120), (76, 120), (82, 156), (74, 160)], c)


def glass(p):
    a, b, c = (60, 160, 184, 255), (128, 226, 232, 255), (236, 255, 255, 255)
    p.poly([(150, 24), (74, 134), (116, 138), (84, 232), (188, 104), (142, 102), (180, 34)], a)
    p.poly([(150, 24), (74, 134), (116, 138), (132, 92), (164, 30)], b); p.poly([(116, 138), (84, 232), (142, 140)], b); p.poly([(144, 44), (98, 122), (114, 124)], c)
    for x, y, r in ((56, 74, 15), (206, 156, 17), (58, 190, 12)): p.poly(star(x, y, r, r * 0.35, 4), c)


def seed(p):
    p.poly(arc(128, 168, 56, 54, 0, 360), (150, 98, 52, 255)); p.poly(arc(112, 156, 32, 36, 90, 300), (204, 148, 82, 255))
    p.line([(128, 124), (124, 96), (132, 70)], 12, (84, 160, 70, 255))
    p.poly([(132, 74), (150, 36), (206, 30), (192, 76), (156, 88)], (126, 208, 88, 255)); p.poly([(130, 82), (104, 46), (56, 52), (74, 90), (108, 98)], (84, 170, 74, 255))
    p.line([(136, 76), (184, 46)], 5, (210, 244, 150, 255)); p.line([(98, 158), (118, 166)], 9, (52, 28, 24, 255)); p.line([(160, 158), (140, 166)], 9, (52, 28, 24, 255)); p.line([(114, 194), (142, 194)], 8, (52, 28, 24, 255))


def whistle(p):
    a, b, c = (226, 214, 184, 255), (255, 248, 226, 255), (168, 148, 120, 255)
    p.oval(98, 156, 58, 58, a); p.poly([(94, 98), (222, 82), (226, 124), (150, 138)], a); p.oval(86, 144, 34, 34, b); p.poly([(100, 100), (222, 84), (223, 96), (108, 114)], b)
    p.oval(104, 160, 24, 24, c); p.oval(106, 162, 15, 15, (60, 46, 52, 255)); p.poly([(150, 92), (176, 89), (166, 118), (148, 118)], (60, 46, 52, 255))
    p.line([(50, 188), (36, 214), (62, 232), (98, 222)], 8, (196, 70, 74, 255)); p.oval(48, 184, 12, 12, c)


def chair(p):
    p.box(66, 30, 86, 226, WOOD, 6); p.box(66, 30, 74, 226, WOOD_L, 4); p.box(146, 30, 164, 150, WOOD, 6)
    for y in (42, 76, 110): p.box(78, y, 156, y + 18, WOOD_L, 5); p.box(78, y + 12, 156, y + 18, WOOD, 3)
    p.box(146, 150, 162, 206, WOOD_D, 4); p.box(184, 160, 202, 226, WOOD, 6); p.box(108, 164, 124, 226, WOOD_D, 4)
    p.poly([(60, 140), (164, 138), (212, 158), (108, 172)], (206, 84, 74, 255)); p.poly([(60, 140), (108, 172), (108, 184), (60, 152)], (148, 50, 58, 255)); p.poly([(108, 172), (212, 158), (212, 170), (108, 184)], (172, 62, 64, 255))


def bell(p):
    p.poly(arc(128, 112, 56, 66, 180, 360) + [(190, 172), (212, 196), (44, 196), (66, 172)], GOLD); p.poly(arc(116, 114, 34, 54, 180, 280) + [(110, 196), (52, 196), (72, 172)], GOLD_L)
    p.box(40, 186, 216, 204, GOLD_D, 8); p.oval(128, 212, 20, 17, GOLD_D); p.line(arc(128, 40, 17, 17, 0, 360), 10, GOLD_D); p.poly([(160, 90), (172, 124), (176, 170), (164, 170)], GOLD_D)


def saddle(p):
    a, b, c = (190, 214, 246, 255), (250, 252, 255, 255), (128, 156, 212, 255)
    for x, y, r in ((62, 186, 32), (104, 200, 32), (152, 200, 34), (196, 184, 30)): p.oval(x, y, r, r, a)
    for x, y, r in ((62, 176, 24), (104, 188, 24), (150, 188, 26), (192, 174, 22)): p.oval(x, y, r, r, b)
    p.poly([(44, 92), (70, 66), (96, 106), (140, 118), (178, 96), (196, 56), (222, 70), (212, 128), (176, 168), (92, 168), (54, 136)], WOOD)
    p.poly([(44, 92), (70, 66), (96, 106), (140, 118), (178, 96), (176, 116), (138, 136), (88, 128), (62, 96)], WOOD_L); p.poly([(112, 136), (156, 134), (152, 184), (118, 184)], (206, 84, 74, 255)); p.line([(126, 180), (126, 206), (146, 206), (146, 180)], 7, GOLD); p.oval(206, 60, 14, 14, GOLD); p.oval(56, 80, 12, 12, c)


def staff(p):
    p.line([(92, 236), (120, 104)] + arc(156, 76, 38, 40, 160, 400), 22, WOOD); p.line([(88, 232), (115, 104)] + arc(156, 76, 40, 42, 160, 330), 7, WOOD_L)
    p.line([(100, 170), (124, 176)], 12, (206, 84, 74, 255)); p.line([(104, 156), (127, 162)], 12, (206, 84, 74, 255)); p.poly([(122, 168), (160, 186), (140, 192), (150, 214), (118, 180)], (236, 120, 96, 255))
    p.line([(186, 104), (184, 128)], 5, GOLD_D); p.poly([(168, 156), (174, 130), (194, 130), (200, 156)], GOLD); p.oval(184, 160, 8, 8, GOLD_L)


def boots(p):
    for dx, dy, a, b in ((52, -18, WOOD_D, WOOD), (0, 6, WOOD, WOOD_L)):
        p.poly([(50 + dx, 40 + dy), (112 + dx, 40 + dy), (110 + dx, 138 + dy), (164 + dx * 0.7, 168 + dy), (170 + dx * 0.7, 204 + dy), (52 + dx, 204 + dy), (56 + dx, 130 + dy)], a); p.poly([(56 + dx, 48 + dy), (80 + dx, 48 + dy), (78 + dx, 142 + dy), (100 + dx, 190 + dy), (62 + dx, 190 + dy)], b)
        p.box(44 + dx, 34 + dy, 118 + dx, 58 + dy, (226, 206, 170, 255), 8); p.box(48 + dx, 200 + dy, 176 + dx * 0.7, 216 + dy, (66, 40, 40, 255), 5)
    p.poly([(38, 130), (6, 112), (22, 134), (2, 144), (24, 152), (10, 172), (44, 160)], (250, 250, 255, 255))


def banner(p):
    p.box(58, 24, 72, 240, WOOD, 4); p.poly([(65, 4), (80, 34), (50, 34)], GOLD); p.line([(56, 48), (206, 40)], 10, WOOD_D)
    p.poly([(74, 50), (204, 44), (208, 150), (188, 134), (178, 180), (156, 150), (138, 206), (118, 166), (96, 190), (76, 166)], (198, 52, 92, 255)); p.poly([(74, 50), (104, 48), (102, 176), (96, 190), (76, 166)], (240, 100, 128, 255))
    p.oval(142, 98, 30, 30, (66, 26, 74, 255)); p.oval(132, 96, 7, 9, (255, 80, 70, 255)); p.oval(154, 96, 7, 9, (255, 80, 70, 255))


def horn(p):
    pts = arc(116, 84, 78, 108, 196, 62, 48); n = len(pts)
    for off, k, c in ((0, 1.0, (204, 118, 36, 255)), (-5, 0.55, (255, 190, 84, 255))):
        for i, (x, y) in enumerate(pts): w = (7 + 35 * (i / n) ** 1.2) * k; p.oval(x + off * i / n, y + off * 1.6 * i / n, w, w, c)
    x, y = pts[-1]; x += 16; p.oval(x, y - 6, 26, 47, GOLD); p.oval(x + 5, y - 6, 17, 37, (84, 40, 30, 255))
    for i in (16, 28): p.oval(pts[i][0], pts[i][1], 10 + 30 * (i / n) ** 1.2, 9, GOLD_L)
    p.line([(48, 76), (110, 34), (178, 122)], 5, (206, 84, 74, 255))


def trader(p):
    """Incappucciato, lo zaino pieno sulle spalle, il bastone con la lanterna: guarda a sinistra."""
    robe, light, dark, trim = (92, 70, 118, 255), (132, 106, 160, 255), (58, 44, 82, 255), (226, 150, 74, 255)
    # Lo zaino, più alto della testa: coperta arrotolata, pentola, un rotolo di carta.
    p.poly([(136, 70), (206, 62), (226, 104), (222, 178), (150, 186), (134, 130)], WOOD); p.poly([(136, 70), (160, 67), (162, 180), (150, 186), (134, 130)], WOOD_L)
    p.oval(172, 58, 48, 17, (196, 74, 66, 255)); p.oval(172, 54, 44, 9, (232, 116, 92, 255)); p.oval(218, 58, 9, 15, (150, 48, 52, 255))
    p.line([(196, 60), (214, 18)], 13, (236, 222, 184, 255)); p.oval(214, 18, 8, 8, (190, 168, 124, 255))
    p.oval(220, 142, 17, 17, (112, 120, 136, 255)); p.oval(216, 138, 10, 10, (168, 176, 190, 255)); p.box(166, 116, 198, 146, WOOD_D, 5); p.box(176, 126, 188, 136, GOLD, 2)
    # La veste, larga in basso, con l'orlo chiaro.
    p.poly([(94, 92), (150, 92), (176, 170), (190, 236), (62, 236), (74, 170)], robe); p.poly([(94, 92), (112, 92), (98, 172), (92, 236), (62, 236), (74, 170)], light)
    p.poly([(150, 92), (176, 170), (190, 236), (158, 236), (150, 170), (134, 100)], dark); p.poly([(63, 226), (188, 226), (190, 240), (60, 240)], trim)
    p.poly([(78, 158), (174, 158), (177, 170), (75, 170)], trim); p.box(114, 154, 130, 175, GOLD_L, 3)
    # Il cappuccio a punta, il viso nell'ombra con due occhi chiari.
    p.poly([(84, 100), (80, 62), (102, 28), (150, 8), (142, 34), (156, 66), (156, 104), (120, 114)], robe); p.poly([(84, 100), (80, 62), (102, 28), (150, 8), (118, 40), (104, 104)], light)
    p.oval(106, 74, 25, 28, trim); p.oval(104, 75, 20, 23, (30, 22, 46, 255)); p.oval(96, 74, 4.5, 6.5, (255, 232, 150, 255)); p.oval(113, 74, 4.5, 6.5, (255, 232, 150, 255))
    # Il bastone col braccio, e la lanterna accesa.
    p.line([(48, 240), (42, 60), (30, 44)], 10, WOOD_D); p.poly([(98, 116), (112, 140), (58, 152), (40, 146), (42, 132), (62, 132)], light); p.oval(46, 139, 11, 11, (236, 186, 146, 255))
    p.line([(30, 44), (22, 54)], 5, WOOD_D); p.box(8, 56, 36, 62, (70, 62, 80, 255), 2); p.box(11, 62, 33, 92, (255, 206, 96, 255), 4); p.box(16, 68, 27, 88, (255, 246, 206, 255), 4); p.box(8, 92, 36, 98, (70, 62, 80, 255), 2)


os.makedirs("art/moor/relics", exist_ok=True)
pad = Pad(); trader(pad); pad.save("../trader")
sheet = Image.new("RGBA", (7 * N, 2 * N), (58, 66, 84, 255))
for k, make in enumerate((hourglass, comet, strings, mortar, glass, seed, whistle, chair, bell, saddle, staff, boots, banner, horn)):
    pad = Pad(); make(pad); pad.save(make.__name__)
    sheet.alpha_composite(Image.open(f"art/moor/relics/{make.__name__}.png"), (k % 7 * N, k // 7 * N))
import sys
if len(sys.argv) > 1: sheet.save(sys.argv[1])
