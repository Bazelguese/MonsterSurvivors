"""Gli effetti delle stelle canestro: una forma sola, viola, dipinta quadretto per quadretto quasi grande come si vedra' (il perno sta in `to`), con
quattro toni in fila, l'orlo chiaro da una parte e il contorno di un quadretto viola notte. Stanno da parte (ASIDE di rig_core)."""

import numpy as np

from rig_core import RES, SIDE
from rig_core import curve as through

NIGHT = (44, 20, 66)
TONES = [(255, 200, 232), (216, 92, 184), (134, 58, 170), (82, 34, 118)]       # orlo, chiaro, viola, fondo
SIZE = 0.8          # si dipinge un po' piu' piccolo di come si vede al massimo


class Glow:
    """Coordinate di quando l'effetto e' al massimo, in pixel del disegno, attorno al perno (0, 0); y in giu'."""

    def __init__(self, to, block=2.0, size=SIZE, tones=None):
        n = int(np.ceil(256 / block))
        y, x = np.mgrid[0:n, 0:n]
        self.block, self.cell, self.tones = block, block / size, tones or TONES
        self.x, self.y = ((x + 0.5) * block - to[0]) / size, ((y + 0.5) * block - to[1]) / size
        self.rgb, self.on = np.zeros((n, n, 3), np.uint8), np.zeros((n, n), bool)

    def ribbon(self, road, widths, side=1, streaks=True):
        """Un nastro lungo road, che si assottiglia: side = da che parte sta l'orlo chiaro."""
        line = np.array(through(road, 30), float)
        way = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
        s = np.linspace(0, way[-1], max(int(way[-1] / 0.8), 60))
        px, py = np.interp(s, way, line[:, 0]), np.interp(s, way, line[:, 1])
        half = np.maximum(np.interp(np.linspace(0, 1, len(s)), np.linspace(0, 1, len(widths)), widths) / 2, 0.4 * self.cell)
        dx, dy = np.gradient(px), np.gradient(py)
        size = np.maximum(np.hypot(dx, dy), 1e-6)
        nx, ny = side * dy / size, -side * dx / size
        best, k = np.full(self.x.shape, 9.0), np.zeros(self.x.shape, int)
        for i in range(len(s)):
            far = np.hypot(self.x - px[i], self.y - py[i]) / half[i]
            won = far < best
            best[won], k[won] = far[won], i
        off = (self.x - px[k]) * nx[k] + (self.y - py[k]) * ny[k]
        t = np.clip(off / half[k], -1.2, 1.2) + 0.12 * np.sin(s[k] / 12.0)
        edge = 1 - np.clip(1.5 * self.cell / half[k], 0, 0.7)
        tone = np.where(t > edge, 0, np.where(t > 0.15, 1, np.where(t > -0.5, 2, 3)))
        if streaks:
            for at, col, phase in ((-0.2, 1, 0.0), (0.45, 2, 2.0), (-0.7, 2, 4.0)):
                tone[(np.abs(off - at * half[k]) < 0.6 * self.cell) & (np.sin(s[k] / 8.0 + phase) > 0.1) & (half[k] > 4 * self.cell)] = col
        return self.put(best <= 1, tone)

    def put(self, mask, tone):
        """tone = un numero, o uno per quadretto."""
        self.on |= mask
        self.rgb[mask] = np.array(self.tones, np.uint8)[np.broadcast_to(tone, mask.shape)[mask]]
        return self

    def ink(self, mask):
        self.on |= mask
        self.rgb[mask] = NIGHT
        return self

    def done(self, part, rim=NIGHT):
        near = np.zeros_like(self.on)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            near |= np.roll(self.on, (dy, dx), (0, 1))
        near &= ~self.on
        self.rgb[near] = rim
        side = int(round(self.block * RES))
        whole = np.zeros((SIDE, SIDE, 4), np.float32)
        big = np.repeat(np.repeat(np.concatenate([self.rgb / 255.0, (self.on | near)[..., None]], -1), side, 0), side, 1)[:SIDE, :SIDE]
        whole[:big.shape[0], :big.shape[1]] = big
        part.under, part.img = whole, None
        return part


def coil(x, y, start, turns, inner, outer, count=26, power=1.0):
    """I punti di una spirale, dal centro in fuori; start in gradi, turns positivi = antiorario."""
    q = np.linspace(0, 1, count)
    a, r = np.radians(start + 360 * turns * q), inner + (outer - inner) * q ** power
    return list(zip(x + r * np.cos(a), y - r * np.sin(a)))


def trumpet(part, to):
    """Il vortice coricato: esce a punta (il perno) e si apre verso sinistra in una bocca tonda, con la spirale dentro."""
    g = Glow(to)
    x, y = g.x, g.y
    q = np.clip(-x / 118.0, 0, 1)
    half = 3 + 41 * q ** 1.25 + 2.6 * np.sin(q * 26.0) * q
    cone = (x <= 0) & (x > -118) & (np.abs(y) < half)
    band = -x * 0.115 + 0.9 * np.sqrt(np.maximum(1 - (y / np.maximum(half, 1)) ** 2, 0)) * (0.6 + 2.2 * q) + y * 0.055
    turn = band % 2.0
    g.put(cone, np.where(turn < 0.34, 0, np.where(turn < 0.9, 1, np.where(turn < 1.5, 2, 3))))
    mouth = ((x + 116) / 17.0) ** 2 + (y / 47.0) ** 2
    g.put(mouth < 1, 3).put((mouth < 1) & (mouth > 0.74), 1).put((mouth < 1.02) & (mouth > 0.82) & (x < -112), 0)
    r, a = np.sqrt(mouth), np.arctan2(y / 47.0, (x + 116) / 17.0)
    g.put((mouth < 0.7) & (((a / (2 * np.pi)) + r * 1.9) % 1.0 < 0.42), 2)
    # Due riccioli che scappano dall'orlo: niente bordi tagliati.
    for road, wide in (([(-96, -36), (-114, -50), (-134, -56), (-150, -48), (-150, -36), (-141, -34)], [16, 15, 12, 9, 6, 2]), ([(-100, 38), (-120, 51), (-142, 52), (-156, 42), (-152, 31), (-144, 32)], [16, 15, 12, 9, 6, 2])):
        g.ribbon(road, wide, side=1, streaks=False)
    return g.done(part)


def gem(part, to):
    """Una chiocciolina viola, appena posata: dorme."""
    g = Glow(to, 2.4, 1.0)
    x, y = g.x, g.y
    body = (x / 17.0) ** 2 + ((y + 13) / 14.0) ** 2 < 1
    body = (body | ((np.abs(x) < 19 - 0.4 * (y + 6)) & (y > -7) & (y < 0))) & (y < 0)
    g.put(body, np.where(y + 0.5 * x > 0, 3, 2)).put(body & (y < -21 + 0.2 * np.abs(x)), 1)
    return g.ribbon(coil(0, -12.5, 200, -1.35, 0.6, 10.5), [3, 5, 4.6, 4], side=1, streaks=False).done(part)


def disk(part, to):
    """La spirale che lanciano i riccioli della piccola: una girandola sola, grassa, con la coda che le resta dietro (a destra)."""
    g = Glow(to, 2.3)
    road = coil(0, 0, 120, -1.75, 3, 52, power=0.9)
    return g.ribbon(road, [9, 16, 19, 21, 23, 24, 22, 17, 9, 3], side=-1).done(part)


def kiss(part, to):
    """Un bacio a stella, appiccicato a terra: cinque puntine morbide."""
    g = Glow(to, 2.4, 1.0)
    x, y = g.x, (g.y + 9) * 1.35
    r, a = np.hypot(x, y), np.arctan2(-y, x)
    edge = 14.5 + 6.5 * np.cos(5 * (a - np.pi / 2))
    g.put(r < edge, 2).put((r < edge) & (y > 0.45 * edge * 0.8), 3).put(r < edge * 0.68, 1).put(np.hypot(x + 3, y + 4) < 4.4, 0)
    return g.done(part)


def breath(part, to):
    """Quello che soffiano le tre bocche insieme: una nube sola, un'onda grassa che si arriccia in avanti (a sinistra) e finisce a punta dietro."""
    g = Glow(to, 2.0)
    x, y = g.x, g.y
    for cx, cy, r, tone in ((-30, 4, 20, 3), (-60, 14, 32, 3), (-100, 20, 40, 3), (-62, -14, 30, 2), (-98, -12, 40, 2), (-34, -6, 18, 2), (-96, -24, 30, 1), (-60, -22, 20, 1)):
        g.put(np.hypot(x - cx, (y - cy) * 1.08) < r, tone)
    g.put((np.hypot(x + 96, (y + 27) * 1.08) < 30) & (np.hypot(x + 92, (y + 21) * 1.08) > 29), 0)
    g.ribbon([(4, 0), (-20, 0), (-44, 2)], [3, 14, 26], side=-1, streaks=False)
    g.ribbon([(-70, 50), (-108, 56), (-142, 36), (-150, 2), (-132, -26), (-106, -22), (-100, -2), (-114, 8), (-122, 0)], [6, 20, 28, 28, 24, 20, 15, 9, 3], side=-1)
    return g.ribbon([(-40, -28), (-62, -46), (-88, -50), (-100, -40), (-92, -32)], [8, 14, 12, 7, 2], side=1, streaks=False).done(part)


def egg(part, to):
    """Il seme che sputa: un occhio viola con la palpebra a meta', posato sulle radichette."""
    g = Glow(to, 2.0, 1.0)
    x, y = g.x, g.y
    ball = np.hypot(x, (y + 14) * 1.04) < 14
    for road in ([(-6, -4), (-14, -1), (-20, -3), (-22, -8)], [(6, -4), (14, -1), (20, -3), (22, -8)]):
        g.ribbon(road, [8, 6, 4, 2], streaks=False)
    g.put(ball, 2).put(ball & (np.hypot(x + 3, y + 16) < 12), 1)
    g.put(np.hypot(x + 2, (y + 13) * 1.3) < 8.6, 0).ink(np.hypot(x + 3, (y + 13) * 0.62) < 3.6)
    return g.put(ball & (y < -20 + 0.1 * x), 2).put(ball & (np.abs(y + 20 - 0.1 * x) < 1.0) & (np.abs(x) < 11), 3).done(part)


BLUE = [(92, 80, 138), (62, 58, 106), (44, 34, 76), (28, 20, 50)]      # la punta scura delle braccia, coi toni del disegno: luce, pelle, ombra, fondo
BONE, MAROON, BLOOD = (246, 242, 234), (52, 18, 44), (150, 52, 86)


def within(g, points, smooth=4):
    """I quadretti dentro una sagoma (coordinate del disegno finito)."""
    line = np.array(through(list(points) + [points[0]], smooth) if smooth else list(points) + [points[0]], float)
    mask = np.zeros(g.x.shape, bool)
    for (ax, ay), (bx, by) in zip(line[:-1], line[1:]):
        if ay != by:
            mask ^= ((ay > g.y) != (by > g.y)) & (g.x < (bx - ax) * (g.y - ay) / (by - ay) + ax)
    return mask


ORLO, PEARL = (150, 120, 214), (214, 188, 250)      # il filo di luce lilla: qui va dipinto, il duello non lo mette ai pezzi messi da parte
FLESH, CORE = (124, 52, 112), (196, 52, 128)


FINE = 4 / 3     # la grana delle bocche, quella del disegno: a caselle piu' grandi i denti si impastano


def maw_size(q):
    """Quanto e' larga e alta la gola, dove sta, e quanto escono i lembi, con q da 0 (chiusa) a 1 (spalancata)."""
    return 3.4 + 4.0 * q, 4.0 + 4.8 * q, -7.0 - 1.0 * q, 0.6 + 2.8 * q


def maw(part, to, q):
    """La punta del braccio che si apre in una bocca (va verso sinistra, il perno e' la cerniera): il collo si svasa senza bordo dietro, davanti c'e' un
    labbro carnoso con tre lembi (su, giu', di la'), dentro il giro di dentini e la gola magenta. Chiusa resta una punta tonda coi denti che si intravedono."""
    g = Glow(to, FINE, 1.0, BLUE)
    x, y = g.x, g.y
    rx, ry, cx, petal = maw_size(q)
    paint = lambda mask, tone: (g.rgb.__setitem__(mask, tone), g.on.__ior__(mask))
    for hook in ([(11, -7), (8, -12), (11, -16), (15, -16)], [(6, 7), (6, 13), (10, 17), (14, 15)]):     # le barbe, come quelle del braccio
        g.ribbon(hook, [7, 5, 4.2, 3.6], streaks=False)
    # Il collo.
    wide = ry + 2.4
    half = np.interp(x, [cx, cx + 6, 8, 20], [wide, wide + 0.5 * (9.0 - wide) * (1 - q), 9.0, 8.6])
    neck = (x > cx) & (x < 17 - 0.10 * y * y) & (np.abs(y) < half)
    v = y / half
    g.put(neck, 1).put(neck & (v > 0.30), 2).put(neck & (v < -0.55) & (x < 12 + y % 4), 0)
    paint(neck & (y > half - 2.2) & (x < 7), ORLO)
    # Il labbro: un anello attorno alla gola, con tre lembi.
    a = np.arctan2(-y / ry, (x - cx) / rx)
    bump = sum(np.exp(-(((a - np.radians(at) + np.pi) % (2 * np.pi) - np.pi) / 0.52) ** 2) * k for at, k in ((104, 1.0), (180, 0.8), (256, 1.0)))
    far = np.hypot(x - cx, y)
    hole = 1 / np.sqrt((np.cos(np.arctan2(-y, x - cx)) / rx) ** 2 + (np.sin(np.arctan2(-y, x - cx)) / ry) ** 2)       # il bordo della gola, in quella direzione
    lip = far < hole + 2.8 + petal * bump
    g.put(lip, 1).put(lip & (y > 0.35 * ry), 2).put(lip & (y < -0.55 * ry), 0)
    paint(lip & (far > hole + 1.8 + petal * bump) & (y > 0.3 * ry), ORLO)
    paint(lip & (far > hole + 1.8 + petal * bump) & (y > ry * 0.75) & (x < cx + 1), PEARL)
    if q > 0.3:
        paint(lip & (far < hole + 0.6 + 0.7 * petal * bump), FLESH)       # il dentro dei lembi
    gullet = far < hole
    paint(gullet, (20, 8, 24))
    paint(far < hole - 2.6, MAROON)
    if q > 0.3:
        paint(((x - cx) / (0.5 * rx)) ** 2 + ((y - 0.1 * ry) / (0.52 * ry)) ** 2 < 1, CORE)
    # Il giro di dentini: uno per casella, alla stessa distanza lungo il bordo, uguali sopra e sotto.
    turn = np.linspace(-np.pi, np.pi, 721)
    ex, ey = (rx - 0.7) * np.cos(turn), (ry - 0.7) * np.sin(turn)
    road = np.concatenate([[0], np.cumsum(np.hypot(np.diff(ex), np.diff(ey)))])
    many = 6 + 2 * round(3 * q)
    for go in (np.arange(many) + 0.5) / many * road[-1]:
        tx, ty = np.interp(go, road, ex), np.interp(go, road, ey)
        spot = np.unravel_index(np.hypot(x - cx - tx, y - ty).argmin(), x.shape)
        tooth = np.zeros(x.shape, bool)
        tooth[spot] = True
        if q > 0.7 and abs(ty) > 0.55 * ry:      # quelli sopra e sotto sono piu' lunghi
            tooth[spot[0] + (1 if ty < 0 else -1), spot[1]] = True
        paint(tooth, BONE)
    solid = g.on.copy()
    g.done(part, (12, 8, 22))
    back = np.repeat(np.repeat((x > 8) & ~solid & (np.abs(y) < 9.0), int(round(FINE * RES)), 0), int(round(FINE * RES)), 1)[:SIDE, :SIDE]
    part.under[..., 3][:back.shape[0], :back.shape[1]][back] = 0.0         # dietro non c'e' contorno: continua nel braccio
    return part
