"""La sabbia dei ratti canguro: onde, colonne, falci, mulinelli. Ogni effetto e' un nastro (o pochi) che corre lungo la sua strada, chiaro
dalla parte che avanza e scuro dietro, coi granelli che seguono la corrente e la punta che si chiude in un ricciolo, come i disegni che lo
stadio 3 ha sulle cosce. Si dipinge quadretto per quadretto, grande quasi come si vedra' (SIZE); il contorno e' di un quadretto, bruno."""

import numpy as np
from PIL import Image, ImageDraw

from rig_core import RES, SIDE
from rig_core import curve as through

SIZE = 0.8          # quanto si dipinge piu' piccolo di come si vede al massimo (i quadretti crescono di 1,25)
CELL = 1.0          # il quadretto nel foglio, in pixel del disegno
INK, DEEP, WARM, SAND, PALE = (92, 52, 28), (164, 104, 50), (206, 150, 78), (236, 198, 122), (255, 236, 184)


class Sand:
    """Le coordinate sono quelle di quando l'effetto e' al massimo, in pixel del disegno, attorno al perno (0, 0); y in giu'."""

    def __init__(self, to):
        n = int(256 / CELL)
        y, x = np.mgrid[0:n, 0:n]
        self.x, self.y = ((x + 0.5) * CELL - to[0]) / SIZE, ((y + 0.5) * CELL - to[1]) / SIZE
        self.to, self.n, self.cell = to, n, CELL / SIZE
        self.rgb, self.on = np.zeros((n, n, 3), np.uint8), np.zeros((n, n), bool)

    def inside(self, points):
        img = Image.new("L", (self.n * 4, self.n * 4), 0)
        ImageDraw.Draw(img).polygon([((self.to[0] + x * SIZE) / CELL * 4, (self.to[1] + y * SIZE) / CELL * 4) for x, y in points], fill=255)
        return np.asarray(img.resize((self.n, self.n), Image.BOX)) > 127

    def ribbon(self, road, widths, side=1, light=0.34, rim=False, low=2.0, high=-999.0):
        """Un nastro largo widths lungo road (y in giu'). side = da che parte e' chiaro (1 = a sinistra di chi va avanti); light = quanto e' larga
        la parte chiara; rim = ha una riga sua contro quello che c'e' gia' sotto; low, high = fra che quote sta."""
        line = np.array(through(road, 40), float)
        way = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
        s = np.linspace(0, way[-1], max(int(way[-1] / 0.8), 60))
        px, py = np.interp(s, way, line[:, 0]), np.interp(s, way, line[:, 1])
        knots = np.interp(np.arange(len(road)) * (len(line) - 1) / (len(road) - 1), np.arange(len(line)), way)
        half = np.maximum(np.interp(s, knots, widths) / 2, 0.35 * self.cell)
        dx, dy = np.gradient(px), np.gradient(py)
        size = np.maximum(np.hypot(dx, dy), 1e-6)
        nx, ny = side * dy / size, -side * dx / size
        best, k = np.full(self.x.shape, 9.0), np.zeros(self.x.shape, int)
        for i in range(len(s)):
            far = np.hypot(self.x - px[i], self.y - py[i]) / half[i]
            won = far < best
            best[won], k[won] = far[won], i
        band = (self.y < low) & (self.y > high)
        mine = (best <= 1.0) & band
        off = (self.x - px[k]) * nx[k] + (self.y - py[k]) * ny[k]
        t = np.clip(off / half[k], -1.3, 1.3) + 0.09 * np.sin(s[k] / 9.0) + 0.05 * np.sin(s[k] / 3.7 + 1.0)
        color = np.select([(t > 1 - 2 * light)[..., None], (t > -0.05)[..., None], (t > -0.62)[..., None]], [np.array(PALE), np.array(SAND), np.array(WARM)], np.array(DEEP))
        # I granelli: righine corte che seguono la corrente.
        for at, tone, phase in ((0.1, WARM, 0.0), (-0.34, SAND, 2.0), (-0.72, WARM, 4.0), (0.52, SAND, 1.2), (-0.14, DEEP, 5.2)):
            thin = (np.abs(off - at * half[k] - 1.4 * np.sin(s[k] / 12.0 + phase)) < 0.62 * self.cell) & (np.sin(s[k] / 6.0 + phase) > 0.25) & (half[k] > 4 * self.cell)
            color[thin] = tone
        if rim:
            edge = (best > 1.0) & (np.hypot(self.x - px[k], self.y - py[k]) < half[k] + 1.1 * self.cell) & self.on & band
            self.rgb[edge] = INK
        self.rgb[mine], self.on[mine] = color[mine], True
        return self

    def puffs(self, start, end, seed, big=12.0, sink=0.55):
        """La polvere a terra da start a end: tondi disuguali, piu' alti in mezzo; cosi' la base non e' mai tagliata dritta."""
        dice = np.random.default_rng(seed)
        all_, x = [], start
        while x < end:
            much = 0.35 + 0.65 * np.sin(np.pi * np.clip((x - start) / (end - start), 0, 1)) ** 0.5
            size = big * much * dice.uniform(0.6, 1.0)
            all_.append((x, -size * dice.uniform(sink, 0.95), size))
            x += size * dice.uniform(0.8, 1.3)
        dice.shuffle(all_)
        for x, y, r in all_:
            far = np.hypot(self.x - x, (self.y - y) * 1.1) / r
            who = far < 1
            self.rgb[who] = PALE
            self.rgb[who & ((self.y - y) + 0.3 * (self.x - x) > 0.1 * r)] = SAND
            self.rgb[who & ((self.y - y) + 0.3 * (self.x - x) > 0.62 * r)] = WARM
            self.on[who] = True
        return self

    def done(self, part):
        near = np.zeros_like(self.on)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            near |= np.roll(self.on, (dy, dx), (0, 1))
        rim = near & ~self.on
        self.rgb[rim] = INK
        side = int(round(CELL * RES))
        big = np.repeat(np.repeat(np.concatenate([self.rgb / 255.0, (self.on | rim)[..., None]], -1), side, 0), side, 1)
        whole = np.zeros((SIDE, SIDE, 4), np.float32)
        whole[:big.shape[0], :big.shape[1]] = big[:SIDE, :SIDE]
        part.under, part.img = whole, None
        return part


def hook(x, y, angle, radius, turns=1.2, way=1, tight=0.22, count=9):
    """I punti di un ricciolo che comincia in (x, y) andando verso angle (gradi; 0 = destra, 90 = su). way = 1 gira in senso antiorario."""
    a = np.radians(angle)
    cx, cy = x - way * np.sin(a) * radius, y - way * np.cos(a) * radius
    start = np.arctan2(-(y - cy), x - cx)
    pts = []
    for q in np.linspace(0, 1, count + 1)[1:]:
        r, g = radius * (1 - (1 - tight) * q), start + way * q * turns * 2 * np.pi
        pts.append((cx + r * np.cos(g), cy - r * np.sin(g)))
    return pts


def curl(road, widths, angle, radius, turns=1.1, way=1, end=5.0):
    """Una strada che finisce in un ricciolo: i punti e le larghezze, che si assottigliano fino a end."""
    more = hook(*road[-1], angle, radius, turns, way)
    return road + more, widths + list(np.linspace(widths[-1], end, len(more) + 1)[1:])


def big_wave(part, to):
    """L'onda: una cresta sola che si arriccia in avanti (a sinistra), con la coda lunga dietro. Il perno e' dove tocca terra."""
    sand = Sand(to)
    sand.ribbon([(142, -6), (104, -14), (66, -34), (34, -70)], [4, 18, 34, 44], 1, 0.2)
    road, wide = curl([(18, 4), (22, -38), (8, -88), (-26, -124)], [96, 84, 62, 40], 160, 34, 1.05, 1, 6.0)
    sand.ribbon(road, wide, -1, 0.2, True)
    return sand.puffs(-52, 132, 3, 15).done(part)


def low_wave(part, to):
    """La riga di sabbia che si alza dietro all'alluce: piu' bassa e lunga, col ricciolo."""
    sand = Sand(to)
    sand.ribbon([(112, -4), (80, -12), (48, -30), (22, -56)], [4, 16, 28, 36], 1, 0.2)
    road, wide = curl([(6, 2), (8, -30), (-6, -68), (-34, -92)], [78, 68, 48, 32], 165, 26, 1.05, 1, 6.0)
    sand.ribbon(road, wide, -1, 0.2, True)
    return sand.puffs(-48, 104, 8, 12).done(part)


def mound(part, to):
    """Un mucchietto di sabbia, col ciuffo in cima."""
    sand = Sand(to)
    road, wide = curl([(6, 2), (6, -12), (0, -25)], [66, 44, 16], 130, 8, 0.9, 1, 4.0)
    sand.ribbon(road, wide, -1, 0.24)
    return sand.puffs(-36, 42, 5, 11).done(part)


def geyser(part, to):
    """La colonna di sabbia che salta su dal terreno: stretta in vita, e in cima si apre in due riccioli."""
    sand = Sand(to)
    for way in (1, -1):
        road, wide = curl([(way * -10, 4), (way * -8, -60), (way * -14, -116), (way * -34, -156)], [62, 36, 36, 32], 90 + way * 48, 25, 1.0, way, 6.0)
        sand.ribbon(road, wide, -way, 0.22 if way > 0 else 0.1, way < 0)
    sand.ribbon([(0, 0), (0, -70), (2, -140), (4, -184)], [34, 24, 26, 3], 1, 0.36, True)
    return sand.puffs(-62, 66, 11, 17).done(part)


def crown(part, to):
    """La sabbia che schizza via ai due lati di chi atterra pesante: due riccioli bassi, uno per parte."""
    sand = Sand(to)
    for way in (1, -1):
        road, wide = curl([(way * -8, -4), (way * -46, -18), (way * -84, -52), (way * -112, -70)], [22, 42, 38, 28], 90 + way * 74, 22, 1.0, way, 6.0)
        sand.ribbon(road, wide, -way, 0.24 if way > 0 else 0.12)
    return sand.puffs(-96, 98, 4, 14).done(part)


def circle(x, y, r, start, end, n=9):
    return [(x + r * np.cos(np.radians(v)), y - r * np.sin(np.radians(v))) for v in np.linspace(start, end, n)]


def crescent(part, to):
    """La falce che si lascia dietro un tallone calato dall'alto: una sola, a punta in cima e a ricciolo dove arriva."""
    sand = Sand(to)
    sand.ribbon(circle(6, 0, 104, 82, 230, 8), [2, 8, 15, 21, 25, 22, 14, 3], 1, 0.0, low=999)
    road, wide = curl(circle(0, 0, 112, 64, 262, 10), [2, 10, 18, 26, 34, 40, 42, 36, 26, 18], 352, 13, 0.95, 1, 5.0)
    sand.ribbon(road, wide, -1, 0.24, True, low=999)
    return sand.done(part)


def funnel(part, to):
    """La trivella: un imbuto di sabbia con la punta in basso, fatto di giri sempre piu' stretti."""
    sand = Sand(to)
    sand.ribbon([(0, 0), (-3, -40), (3, -84), (0, -128), (0, -160)], [3, 26, 52, 88, 120], 1, 0.0, high=-128)
    for y, r, thick, side in ((-26, 17, 14, 1), (-56, 32, 20, 1), (-92, 52, 26, 1), (-134, 80, 32, 1)):
        lean = r * 0.22
        sand.ribbon([(r * 1.05, y - lean * 1.7), (r * 0.7, y + lean * 0.2), (0, y + lean * 1.1), (-r * 0.75, y + lean * 0.9), (-r * 1.12, y - lean * 0.5), (-r * 0.9, y - lean * 1.9)], [3, thick * 0.8, thick, thick * 0.9, thick * 0.55, 3], 1, 0.26, True)
    return sand.done(part)


def whirl(part, to):
    """Il mulinello: la spirale che lo stadio 3 ha disegnata sulla coscia, con due code dietro."""
    sand = Sand(to)
    sand.ribbon([(150, -44), (104, -40), (56, -52), (10, -54)], [2, 14, 26, 24], 1, 0.2, low=999)
    sand.ribbon([(168, 34), (118, 36), (66, 46), (24, 52), (-4, 54)], [2, 16, 24, 20, 8], -1, 0.0, low=999)
    sand.ribbon(circle(0, 0, 14, 0, 360, 9), [34] * 9, 1, 0.0, low=999)
    spiral = [((66 - 58 * q) * np.cos(np.radians(-28 + 620 * q)), -(66 - 58 * q) * np.sin(np.radians(-28 + 620 * q))) for q in np.linspace(0, 1, 22)]
    sand.ribbon([(178, -6), (128, 4), (88, 22)] + spiral, [2, 14, 24] + list(np.linspace(28, 9, 22)), -1, 0.26, True, low=999)
    return sand.done(part)
