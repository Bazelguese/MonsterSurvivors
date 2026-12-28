# Il foglio delle bozze: le 8 piante di oggi più 8 nuove (4 x 4 caselle).
import re
src = open("/home/user/MonsterSurvivors/tools/wilds_art.py").read()
src = src.replace("(SIDE * 4, SIDE * 2)", "(SIDE * 4, SIDE * 4)").replace('sheet.save("art/wilds/plants.png")', '')
exec(src)

def leaf(x, y, long, a, wide, tone, droop=0.0):
    """Una foglia larga con la nervatura."""
    def draw(d, out):
        g = OUT if out else 0
        L, R = [], []
        for i in range(13):
            k = i / 12; b = a + droop * k * k
            cx, cy = x + math.sin(b) * long * k, y - math.cos(b) * long * k
            r = wide * math.sin(math.pi * min(k * 0.92 + 0.08, 1)) ** 0.8 * 0.5 + g
            L.append(((cx - r * math.cos(b)) * S, (cy - r * math.sin(b)) * S)); R.append(((cx + r * math.cos(b)) * S, (cy + r * math.sin(b)) * S))
        d.polygon(L + R[::-1], fill=(20 if out else int(tone * 255), 0, 0, 255))
        if not out:
            mid = [((l[0] + r[0]) / 2, (l[1] + r[1]) / 2) for l, r in zip(L, R)]
            d.polygon(L + mid[::-1], fill=(int(tone * 0.78 * 255), 0, 0, 255))
    return draw

def cap(x, y, w, h, tone):
    def draw(d, out):
        g = OUT if out else 0
        pts = [(x - w - g, y + g), (x - w * 0.86 - g, y - h * 0.55), (x - w * 0.4, y - h - g), (x + w * 0.35, y - h - g), (x + w * 0.84 + g, y - h * 0.55), (x + w + g, y + g)]
        d.polygon([(a * S, b * S) for a, b in pts], fill=(20 if out else int(tone * 255), 0 if out else 255, 0, 255))
        if not out:
            d.polygon([(a * S, b * S) for a, b in [(x - w, y), (x + w, y), (x + w * 0.7, y - h * 0.28), (x - w * 0.8, y - h * 0.22)]], fill=(int(tone * 0.6 * 255), 255, 0, 255))
    return draw

def hosta():
    o = []
    for k in range(11):
        u = (k + 0.5) / 11 * 2 - 1
        o.append((abs(u), leaf(128 + u * 26, 250, random.uniform(120, 165) * (1 - 0.15 * abs(u)), u * 1.15, 50, [0.55, 0.8, 1][k % 3], 0.5 * u)))
    return [f for _, f in sorted(o, key=lambda q: q[0])]

def shrooms():
    o = []
    for x, h, w in ((70, 70, 22), (104, 118, 34), (146, 84, 26), (178, 48, 18), (124, 44, 16)):
        o.append(blade(x, 250, h, 0.03 * (x - 128) / 20, 15, 0.9, 0.05))
        o.append(cap(x, 250 - h + 6, w, w * 0.95, 1.0))
    return o

def foxglove():
    o = [leaf(128, 250, 88, a, 34, t, 0.4 * a) for a, t in ((-1.1, 0.6), (1.1, 0.7), (-0.5, 0.9), (0.6, 0.8))]
    for x, h, a in ((112, 222, -0.10), (148, 176, 0.14)):
        o.append(blade(x, 250, h, a, 8, 0.6, 0.08))
        for j in range(10):
            t = 0.36 + j * 0.065; s = -1 if j % 2 else 1; r = 11.5 - j * 0.75
            o.append(leaf(x + math.sin(a) * h * t, 250 - math.cos(a) * h * t, r * 2.3, a + s * 1.9, r * 1.5, [0.75, 1][j % 2]))
            f = o.pop()
            o.append(dot(x + math.sin(a) * h * t + s * r, 250 - math.cos(a) * h * t + r * 0.5, r * 0.82, [0.7, 1, 0.85][j % 3], True, 1.2))
    return o

def sapling():
    """Un alberello giovane: fusto sottile, poche foglie."""
    o = [blade(128, 250, 232, 0.03, 9, 0.35, 0.05)]
    for j in range(13):
        t = 0.26 + j * 0.057; s = -1 if j % 2 else 1; long = 78 * (1 - t * 0.62)
        x, y = 128 + 6 * t, 250 - 232 * t
        o.append(blade(x, y, long, s * 0.95, 6, 0.4, 0.2))
        for q in (0.45, 0.72, 1.0):
            o.append(leaf(x + math.sin(s * 1.05) * long * q, y - math.cos(1.05) * long * q, 30, s * (1.0 + 0.5 * (q - 0.6)) + random.uniform(-0.4, 0.4), 17, random.choice([0.6, 0.8, 1])))
    return o

def brush():
    """Erba secca, alta e rada."""
    return [blade(128 + random.uniform(-52, 52), 250, random.uniform(90, 205), random.uniform(-0.55, 0.55), 8, random.choice([0.45, 0.7, 1]), 0.5) for _ in range(20)]

def ivy():
    o = []
    for k in range(34):
        a = random.uniform(-1.45, 1.45); r = random.uniform(10, 92)
        o.append((-r, leaf(128 + math.sin(a) * r * 1.12, 250 - math.cos(a) * r * 0.95, 34, a + random.uniform(-0.5, 0.5), 29, random.choice([0.5, 0.75, 1]))))
    return [f for _, f in sorted(o, key=lambda q: q[0])]

def horsetail():
    o = []
    for x, h, a in ((86, 120, -0.16), (112, 176, -0.05), (142, 206, 0.05), (170, 140, 0.18)):
        o.append(blade(x, 250, h, a, 9, 0.6, 0.02))
        for j in range(9):
            t = 0.2 + j * 0.085; w = 40 * (1 - t * 0.72)
            for s in (-1, 1):
                o.append(blade(x + math.sin(a) * h * t, 250 - math.cos(a) * h * t, w, a + s * 1.05, 6, [0.7, 1][j % 2], 0.2))
    return o

cell2 = cell
for k, shapes, fit in ((8, hosta(), 0.72), (9, shrooms(), 1.0), (10, foxglove(), 0.76), (11, sapling(), 0.84), (12, brush(), 0.72), (13, ivy(), 1.0), (14, horsetail(), 1.0), (15, fern(9, 235, 70), 0.72)):
    cell2(k, shapes, fit)
sheet.save("plants.png")
