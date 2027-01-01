"""Il vento dei serpenti delle correnti: una folata a ricciolo (stadio 1), una mezzaluna e la vela del mantello (stadio 2), un tornado
(stadio 3). Ogni volta una forma sola, dipinta quadretto per quadretto quasi grande come si vedra' (SIZE), coi quadretti e i colori del
disegno, le righe della corrente dentro e il contorno di un quadretto solo, blu scuro. Nel foglio stanno di lato (ASIDE di rig_core)."""

import numpy as np

from rig_core import RES, SIDE
from rig_serpent import smooth_line

SIZE = 0.8          # quanto si dipinge piu' piccolo di come si vede al massimo
FOAM, AIR, SKY, DEEP = (250, 251, 253), (206, 226, 246), (142, 186, 228), (44, 76, 128)


class Wind:
    """Coordinate di quando l'effetto e' al massimo, attorno al perno (0, 0); y in giu'."""

    def __init__(self, to, block, tones=(FOAM, AIR, SKY), ink=DEEP):
        n = int(np.ceil(256 / block))
        y, x = np.mgrid[0:n, 0:n]
        self.block, self.cell = block, block / SIZE
        self.x, self.y = ((x + 0.5) * block - to[0]) / SIZE, ((y + 0.5) * block - to[1]) / SIZE
        self.rgb, self.on = np.zeros((n, n, 3)), np.zeros((n, n), bool)
        self.tones, self.ink = [np.array(t, float) for t in tones], ink

    def ribbon(self, road, widths, light=1):
        """Un nastro largo widths lungo road; light = da che parte prende luce (1 = a sinistra di chi va avanti)."""
        line = smooth_line(road, 0.8)
        t = np.linspace(0, 1, len(line))
        half = np.maximum(np.interp(t, np.linspace(0, 1, len(widths)), widths) / 2, 0.3 * self.cell)
        d = np.gradient(line, axis=0)
        d /= np.maximum(np.hypot(*d.T), 1e-6)[:, None]
        best, k = np.full(self.x.shape, 9.0), np.zeros(self.x.shape, int)
        for i, (px, py) in enumerate(line):
            far = np.hypot(self.x - px, self.y - py) / half[i]
            won = far < best
            best[won], k[won] = far[won], i
        mine = best <= 1
        v = light * ((self.x - line[k, 0]) * d[k, 1] - (self.y - line[k, 1]) * d[k, 0]) / half[k]
        self._shade(mine, v, k * 0.8, half[k])
        return self

    def _shade(self, mine, v, s, half):
        """v = da -1 (in ombra) a 1 (in luce); s = quanto si e' corso lungo il vento, per le righe della corrente."""
        v = v + 0.12 * np.sin(s / 10.0)
        color = np.where((v > 0.05)[..., None], self.tones[0], np.where((v > -0.5)[..., None], self.tones[1], self.tones[2]))
        for at, tone, phase in ((0.45, 1, 0.0), (-0.22, 0, 2.0), (-0.72, 1, 4.0)):
            thin = (np.abs(v - at) * half < 0.6 * self.cell) & (np.sin(s / 8.0 + phase) > -0.2) & (half > 3.4 * self.cell)
            color[thin] = self.tones[tone]
        self.rgb[mine], self.on[mine] = color[mine], True

    def crescent(self, radius, deep=0.42):
        """Una mezzaluna: la pancia davanti (a sinistra), le punte restano indietro."""
        x, y = self.x, self.y
        out = np.hypot(x, y) / radius
        inside = np.hypot(x - deep * radius, y) / (radius * np.sqrt(1 + (deep * 0.36) ** 2) * 0.955)
        mine = (out <= 1) & (inside > 1) & (x < 0.42 * radius)
        thick = np.clip((1 - out) / np.maximum((1 - out) + (inside - 1), 1e-6), 0, 1)
        self._shade(mine, 1 - 2 * thick, np.arctan2(y, -x) * radius, np.full(x.shape, 0.2 * radius))
        return self

    def sail(self, left, right, spine, ribs, tones, rim):
        """Il mantello aperto dietro al collo: left e right = i bordi a festoni dall'alto in basso; spine = la linea in mezzo (x, y); le
        pieghe partono da li'."""
        from rig_core import poly_mask
        side = np.concatenate([left, right[::-1]])
        n = self.x.shape[0]
        # Dentro o fuori: conta quante volte il bordo passa a sinistra.
        inside = np.zeros((n, n), bool)
        for (ax, ay), (bx, by) in zip(side, np.roll(side, -1, 0)):
            hit = (ay > self.y) != (by > self.y)
            with np.errstate(divide="ignore", invalid="ignore"):
                inside ^= hit & (self.x < (bx - ax) * (self.y - ay) / (by - ay) + ax)
        mid = np.interp(self.y, [p[1] for p in spine], [p[0] for p in spine])
        across = self.x - mid
        color = np.where((np.abs(across) < 26)[..., None], np.array(tones[2], float), np.array(tones[1], float))
        for sign in (-1, 1):
            for start, end in ribs:
                # Una piega: dal collo al bordo, larga in fondo.
                u = np.clip(across * sign / 90.0, 0, 1.2)
                at = start + (end - start) * u ** 0.8
                fold = (across * sign > 4) & (np.abs(self.y - at - 3) < 1.0 + 7.0 * u)
                shine = (across * sign > 10) & (np.abs(self.y - at + 6 * u + 2) < 0.8 + 2.0 * u)
                color[fold], color[shine] = tones[2], tones[0]
        self.rgb[inside], self.on[inside] = color[inside], True
        near = np.zeros_like(self.on)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            near |= ~np.roll(self.on, (dy, dx), (0, 1))
        self.rgb[self.on & near] = rim
        return self

    def done(self, part):
        near = np.zeros_like(self.on)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            near |= np.roll(self.on, (dy, dx), (0, 1))
        edge = near & ~self.on
        self.rgb[edge] = self.ink
        side = int(round(self.block * RES))
        whole = np.zeros((SIDE, SIDE, 4), np.float32)
        big = np.repeat(np.repeat(np.concatenate([self.rgb / 255.0, (self.on | edge)[..., None]], -1), side, 0), side, 1)[:SIDE, :SIDE]
        whole[:big.shape[0], :big.shape[1]] = big
        part.under, part.img = whole, None
        return part


def scallops(points, lobes, deep):
    """Un bordo a festoni lungo una linea: lobes gobbe in fuori, profonde deep."""
    line = smooth_line(points, 1.0)
    t = np.linspace(0, 1, len(line))
    d = np.gradient(line, axis=0)
    d /= np.maximum(np.hypot(*d.T), 1e-6)[:, None]
    much = deep * (np.abs(np.sin(np.pi * lobes * t)) - 0.6) * np.clip(np.minimum(t, 1 - t) * 8, 0, 1)
    return line + np.stack([d[:, 1], -d[:, 0]], 1) * much[:, None]


def curl(part, to, block):
    """Stadio 1: un ricciolo solo che parte sottile dalla bocca (a destra) e si arrotola avanti."""
    a = np.linspace(0, 1, 26)
    turn, r = np.radians(-72 + 640 * a), 47 - 38 * a ** 0.9
    road = [(66, 30), (42, 44)] + [(x, -y) for x, y in zip(r * np.cos(turn), r * np.sin(turn))]
    return Wind(to, block).ribbon(road, [2, 9, 15, 19, 19, 18, 16, 14, 11, 8, 3], -1).done(part)


def crescent(part, to, block):
    return Wind(to, block).crescent(80).done(part)


def hood(part, to, block, tones, ink, rim):
    """Stadio 2: la vela, aperta; da chiusa e' il mantello del disegno."""
    left = scallops([(-6, -72), (-52, -62), (-84, -24), (-80, 22), (-56, 62), (-20, 92)], 5, -7)
    right = scallops([(12, -72), (56, -64), (90, -28), (88, 20), (62, 62), (26, 92)], 5, 7)
    spine = [(3, -80), (12, -30), (4, 10), (-10, 60), (0, 96)]
    return Wind(to, block, tones, ink).sail(left, right, spine, [(-62, -52), (-40, -20), (-10, 12), (24, 42), (56, 70)], tones, rim).done(part)


def tornado(part, to, block):
    """Stadio 3: un tornado solo, alto: il corpo e' un imbuto di fasce che girano, storto come una cosa viva, con la punta a ricciolo a terra."""
    wind = Wind(to, block)
    x, y, cell = wind.x, wind.y, wind.cell
    top, foot = -100.0, 96.0
    u = np.clip((y - top) / (foot - top), 0, 1)                      # 0 in cima, 1 a terra
    half = 2.5 + 64 * (1 - u) ** 1.2
    mid = 15 * np.sin(5.0 * u + 0.4) * (0.25 + u) * (1.15 - 0.5 * u)
    v = (x - mid) / half
    band = (y - top - 0.30 * half * np.sqrt(np.clip(1 - v ** 2, 0, 1)) - 0.16 * half * v) / 25.0 + 1      # le fasce si incurvano: e' tondo
    step = band - np.floor(band)
    lobe = 1 + 0.12 * np.sin(np.pi * step)                           # ogni fascia sporge un po'
    mine = (np.abs(v) <= lobe) & (y > top - 16) & (y < foot)
    color = np.where((step < 0.52)[..., None], wind.tones[0], np.where((step < 0.8)[..., None], wind.tones[1], wind.tones[2]))
    # L'ombra gira con le fasce: su ognuna entra a punta, chi piu' chi meno, e in fondo si fa piu' scura.
    turn = 0.13 * np.sin(2.4 * np.floor(band))
    tip = np.abs(step - 0.62) / np.where(step > 0.62, 0.38, 0.62)
    level = np.where(step < 0.52, 0, np.where(step < 0.8, 1, 2)) + (v > 0.06 + turn + 0.62 * tip).astype(int) + (v > 0.52 + turn + 0.42 * tip).astype(int)
    color = np.array([*wind.tones, (104, 150, 204)])[np.minimum(level, 3)]
    wind.rgb[mine], wind.on[mine] = color[mine], True
    # Due nastri che gli girano attorno e la punta che si arriccia: niente bordi dritti.
    wind.ribbon([(66, -78), (76, -96), (52, -112), (0, -116), (-52, -108), (-72, -92), (-58, -78), (-10, -70), (40, -76)], [3, 9, 13, 15, 15, 13, 11, 8, 2])
    wind.ribbon([(-44, -26), (-54, -16), (-36, -4), (0, 2), (34, -4), (52, -18), (58, -34)], [2, 7, 9, 9, 8, 6, 2], -1)
    wind.ribbon([(8, 58), (18, 72), (8, 88), (-12, 98), (-32, 96), (-40, 85), (-32, 76), (-24, 82)], [3, 8, 10, 10, 8, 6, 2], -1)
    return wind.done(part)
