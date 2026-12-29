"""L'acqua delle megattere: ogni effetto e' un nastro (o pochi) che corre lungo la sua strada, si assottiglia a punta e si chiude nel ricciolo
delle loro pinne. Si dipinge quadretto per quadretto, grande quasi come si vedra', coi quadretti e i colori del disegno, tre toni d'acqua
in fila e la schiuma sul bordo che avanza; il contorno e' di un quadretto solo, blu scuro."""

import numpy as np

from rig_core import RES, SIDE
from rig_core import curve as through

SIZE = 0.8          # quanto si dipinge piu' piccolo di come si vede al massimo (i quadretti crescono di 1,25)
FOAM = (240, 250, 254)


class Water:
    """Le coordinate sono quelle di quando l'effetto e' al massimo, in pixel del disegno, attorno al perno (0, 0); y in giu'."""

    def __init__(self, to, block, tones, ink, mist):
        """to = dove sta il perno nel foglio; tones = turchese, azzurro, blu; mist = la schiuma in ombra."""
        n = int(np.ceil(256 / block))
        y, x = np.mgrid[0:n, 0:n]
        self.block, self.cell = block, block / SIZE
        self.x, self.y = ((x + 0.5) * block - to[0]) / SIZE, ((y + 0.5) * block - to[1]) / SIZE
        self.rgb, self.on = np.zeros((n, n, 3), np.uint8), np.zeros((n, n), bool)
        self.soft = np.zeros((n, n), bool)      # la schiuma di terra: il suo contorno e' chiaro
        self.tones, self.ink, self.mist = tones, ink, mist

    def ribbon(self, road, widths, foam=(0.0, 0.4), side=1, wave=15.0, below=None):
        """Un nastro largo widths lungo road; foam = quanta schiuma all'inizio e alla fine (parte della larghezza), side = da che parte
        (1 = a sinistra di chi va avanti, -1 = a destra). below = sotto questa quota non c'e'."""
        line = np.array(through(road, 40), float)
        way = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
        s = np.linspace(0, way[-1], max(int(way[-1] / 0.8), 60))
        px, py = np.interp(s, way, line[:, 0]), np.interp(s, way, line[:, 1])
        knots = np.interp(np.arange(len(road)) * (len(line) - 1) / (len(road) - 1), np.arange(len(line)), way)
        half = np.maximum(np.interp(s, knots, widths) / 2, 0.35 * self.cell)
        dx, dy = np.gradient(px), np.gradient(py)
        size = np.maximum(np.hypot(dx, dy), 1e-6)
        nx, ny = side * dy / size, -side * dx / size
        bump = np.abs(np.sin(np.pi * (s / wave + 0.45 * np.sin(s / 21.0))))      # disuguali
        much = np.interp(s, [0, s[-1]], foam)
        best = np.full(self.x.shape, 9.0)
        where = np.zeros(self.x.shape, int)
        for k in range(len(s)):
            grown = half[k] + (0.2 * bump[k] * min(half[k], 9.0) if much[k] > 0.15 else 0.0)
            far = np.hypot(self.x - px[k], self.y - py[k]) / grown
            won = far < best
            best[won], where[won] = far[won], k
        mine = best <= 1.0
        if below is not None:
            mine &= self.y < below
        k = where
        off = (self.x - px[k]) * nx[k] + (self.y - py[k]) * ny[k]
        t = np.clip(off / half[k], -1.3, 1.3) + 0.1 * np.sin(s[k] / 11.0) + 0.06 * np.sin(s[k] / 4.3 + 1.0)
        color = np.where((t > 0.12)[..., None], self.tones[0], np.where((t > -0.42)[..., None], self.tones[1], self.tones[2]))
        # Le righe della corrente, che seguono il nastro.
        for at, tone, phase in ((-0.2, 0, 0.0), (0.42, 1, 2.0), (-0.68, 1, 4.0), (0.02, 2, 5.2)):
            thin = (np.abs(off - at * half[k] - 1.6 * np.sin(s[k] / 13.0 + phase)) < 0.62 * self.cell) & (np.sin(s[k] / 9.0 + phase) > -0.1) & (half[k] > 4 * self.cell)
            color[thin] = self.tones[tone]
        edge = 1 - 2 * much[k] * (0.82 + 0.28 * bump[k])
        white = (t > edge) & (much[k] > 0.02)
        color[white] = FOAM
        color[white & (t < edge + 1.1 * self.cell / half[k])] = self.mist
        self.rgb[mine], self.on[mine], self.soft[mine] = color[mine], True, False
        return self

    def foam(self, puffs):
        """Schiuma a terra: tanti tondi disuguali, uno sull'altro."""
        for x, y, r in puffs:
            far = np.hypot(self.x - x, (self.y - y) * 1.15) / r
            who = far < 1
            shade = who & ((self.y - y) + 0.35 * (self.x - x) > 0.42 * r)
            self.rgb[who], self.rgb[shade] = FOAM, self.mist
            self.on[who] = self.soft[who] = True
        return self

    def boil(self, start, end, seed, big=12.0):
        """Schiuma che ribolle a terra da start a end: tondi disuguali, piu' alti in mezzo, coi bordi che si perdono."""
        dice = np.random.default_rng(seed)
        puffs, x = [], start
        while x < end:
            much = 0.35 + 0.65 * np.sin(np.pi * (x - start) / (end - start)) ** 0.5
            size = big * much * dice.uniform(0.45, 1.0)
            puffs.append((x, -size * dice.uniform(-0.05, 0.95), size))
            x += size * dice.uniform(0.7, 1.35)
        dice.shuffle(puffs)
        return self.foam(puffs)

    def done(self, part):
        """Il contorno, un quadretto, e poi tutto nel pezzo."""
        near = np.zeros_like(self.on)
        soft = np.zeros_like(self.on)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            near |= np.roll(self.on & ~self.soft, (dy, dx), (0, 1))
            soft |= np.roll(self.soft, (dy, dx), (0, 1))
        rim, light = near & ~soft & ~self.on, soft & ~self.on
        self.rgb[rim], self.rgb[light] = self.ink, self.tones[0]
        on = self.on | rim | light
        side = int(round(self.block * RES))
        whole = np.zeros((SIDE, SIDE, 4), np.float32)
        big = np.repeat(np.repeat(np.concatenate([self.rgb / 255.0, on[..., None]], -1), side, 0), side, 1)[:SIDE, :SIDE]
        whole[:big.shape[0], :big.shape[1]] = big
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


def arc(radius, start, end, count=7, squash=1.0):
    return [(radius * np.cos(np.radians(v)), -radius * squash * np.sin(np.radians(v))) for v in np.linspace(start, end, count)]
