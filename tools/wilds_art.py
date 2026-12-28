"""Il foglio delle piante della Terra intatta: art/wilds/plants.png (4 x 2 caselle da 256).

Come quello della brughiera (tools/moor_art.py): contorno scuro e tre toni; rosso = tono (0 = contorno),
verde = fiore, alfa = forma. I colori li mette lo shader wilds_plant. Si lancia dalla radice:
python3 tools/wilds_art.py
"""
import math
import random

from PIL import Image, ImageDraw

S, SIDE, OUT = 4, 256, 5
random.seed(12)
sheet = Image.new("RGBA", (SIDE * 4, SIDE * 2), (0, 0, 0, 0))


def blade(x, y, h, a, w, tone, bend=0.35):
    def draw(d, out):
        left, right, n = [], [], 10
        for i in range(n + 1):
            k = i / n
            b = a + bend * k * k * (1 if a > 0 else -1)
            cx, cy = x + math.sin(b) * h * k, y - math.cos(b) * h * k
            r = w * (1 - k) ** 0.7 * 0.5 + (OUT if out else 0.4)
            left.append(((cx - r * math.cos(b)) * S, (cy - r * math.sin(b)) * S))
            right.append(((cx + r * math.cos(b)) * S, (cy + r * math.sin(b)) * S))
        d.polygon(left + right[::-1], fill=(20 if out else int(tone * 255), 0, 0, 255))
    return draw


def dot(x, y, r, tone, flower=True, flat=1.0):
    def draw(d, out):
        q = r + (OUT if out else 0)
        d.ellipse(((x - q) * S, (y - q * flat) * S, (x + q) * S, (y + q * flat) * S), fill=(20 if out else int(tone * 255), 255 if flower and not out else 0, 0, 255))
    return draw


class Smaller:
    """Disegna rimpicciolito attorno al piede della pianta, perché niente esca dalla casella."""

    def __init__(self, d, fit):
        self.d, self.fit = d, fit

    def at(self, p):
        return ((p[0] - 128 * S) * self.fit + 128 * S, 250 * S - (250 * S - p[1]) * self.fit)

    def polygon(self, points, fill):
        self.d.polygon([self.at(p) for p in points], fill=fill)

    def ellipse(self, box, fill):
        self.d.ellipse((*self.at(box[:2]), *self.at(box[2:])), fill=fill)

    def rectangle(self, box, fill):
        self.d.rectangle(box, fill=fill)


def cell(k, shapes, fit=1.0):
    im = Image.new("RGBA", (SIDE * S, SIDE * S), (0, 0, 0, 0))
    d = Smaller(ImageDraw.Draw(im), fit)
    for out in (True, False):
        for s in shapes:
            s(d, out)
    d.rectangle((0, 250 * S, SIDE * S, SIDE * S), fill=(0, 0, 0, 0))
    sheet.paste(im.resize((SIDE, SIDE), Image.LANCZOS), ((k % 4) * SIDE, (k // 4) * SIDE))


def tuft(n, h, spread, w):
    o = []
    for k in range(n):
        u = (k + 0.5) / n * 2 - 1
        o.append(blade(128 + u * spread * 0.42 + random.uniform(-4, 4), 250, h * (1 - 0.5 * abs(u)) * random.uniform(0.8, 1.08), u * 0.75 + random.uniform(-0.1, 0.1), w, [0.45, 0.7, 1][k % 3]))
    random.shuffle(o)
    return o


def broom():
    """La ginestra: rami dritti a ventaglio, pieni di fiori in alto."""
    o = []
    for k in range(13):
        u = (k + 0.5) / 13 * 2 - 1
        a, h, x = u * 0.72 + random.uniform(-0.06, 0.06), 200 * (1 - 0.22 * abs(u)) * random.uniform(0.85, 1.05), 128 + u * 34
        o.append(blade(x, 250, h, a, 9, [0.45, 0.65, 0.8][k % 3], 0.1))
        for j in range(8):
            t = 0.42 + j * 0.08
            b = a + 0.1 * t * t * (1 if a > 0 else -1)
            side = -1 if j % 2 else 1
            o.append(dot(x + math.sin(b) * h * t + side * 7 * math.cos(b), 250 - math.cos(b) * h * t, 8.6 - j * 0.45, [0.62, 0.85, 1][(j + k) % 3]))
    return o


def daisies():
    o = tuft(8, 78, 120, 14)
    for x, h, a in ((78, 118, -0.32), (106, 158, -0.12), (134, 186, 0.05), (158, 142, 0.18), (182, 104, 0.36)):
        o.append(blade(x, 250, h, a, 7, 0.6, 0.05))
        cx, cy = x + math.sin(a * 1.1) * h, 250 - math.cos(a) * h
        for j in range(7):
            t = j * 2 * math.pi / 7
            o.append(dot(cx + math.cos(t) * 12, cy + math.sin(t) * 8.5, 7.6, 1 if math.sin(t) < 0.2 else 0.78))
        o.append(dot(cx, cy, 5.5, 0.52))
    return o


def fern(n, h, spread):
    """Felci: archi che ricadono, con le foglioline ai lati."""
    o = []
    for k in range(n):
        u = (k + 0.5) / n * 2 - 1
        a0, tall = u * 1.05, h * (1 - 0.18 * abs(u)) * random.uniform(0.9, 1.05)
        x, y, a = 128 + u * spread * 0.1, 250.0, a0 * 0.45
        steps = 12
        tone = [0.5, 0.72, 0.95][k % 3]
        for j in range(steps):
            t = j / steps
            nx, ny = x + math.sin(a) * tall / steps, y - math.cos(a) * tall / steps
            o.append(blade(x, y, tall / steps * 1.25, a, 5, tone * 0.8, 0))
            leaf = tall * 0.21 * math.sin(math.pi * min(t * 0.86 + 0.16, 1.0))
            for side in (-1, 1):
                o.append(blade(x, y, leaf, a + side * 1.12, 10.5, tone * (1.0 if side * u < 0 else 0.86), 0.15))
            x, y = nx, ny
            a += (0.13 + 0.09 * t) * (1 if a0 > 0 else -1) * (0.45 + abs(u))
    return o


def bells():
    o = tuft(9, 96, 110, 13)
    for x, h, a in ((92, 140, -0.22), (124, 178, -0.02), (152, 156, 0.16), (176, 112, 0.34)):
        o.append(blade(x, 250, h, a, 7, 0.55, 0.5))
        for j in range(5):
            t = 0.58 + j * 0.1
            b = a + 0.5 * t * t * (1 if a > 0 else -1)
            side = 1 if a > 0 else -1
            cx, cy = x + math.sin(b) * h * t + side * 9, 250 - math.cos(b) * h * t + 7
            o.append(dot(cx, cy, 8.2 - j * 0.6, [0.7, 1, 0.85][j % 3], True, 1.25))
    return o


def ears():
    o = []
    for k in range(11):
        u = (k + 0.5) / 11 * 2 - 1
        a, h, x = u * 0.5, 190 * (1 - 0.3 * abs(u)) * random.uniform(0.85, 1.05), 128 + u * 44
        o.append(blade(x, 250, h, a, 6, [0.5, 0.7, 0.9][k % 3], 0.3))
        b = a + 0.3 * (1 if a > 0 else -1)
        for j in range(4):
            t = 0.8 + j * 0.07
            o.append(dot(x + math.sin(b) * h * t, 250 - math.cos(b) * h * t, 5.6, 1 - 0.12 * j, False, 1.5))
    return o


cell(0, tuft(12, 150, 124, 18))
cell(1, tuft(9, 78, 130, 19))
cell(2, broom(), 0.84)
cell(3, daisies())
cell(4, fern(7, 205, 90), 0.82)
cell(5, fern(5, 128, 90))
cell(6, bells(), 0.84)
cell(7, ears(), 0.80)
sheet.save("art/wilds/plants.png")
