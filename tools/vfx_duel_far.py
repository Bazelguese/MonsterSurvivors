"""I colpi del duello che partono da lontano (gruppo A2) e lo sciame di Shadow
Brood. Stesse regole di tools/vfx_duel.py: in scala col boss e addosso a lui.

MUZZLE e' la bocca di chi lancia, vista sul piano del boss dall'inquadratura
"field" del duello: i getti partono da li' e salgono fino al petto.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, join, lightning, oval, pop, spray
from vfx_lines import capsule, star
from vfx_volume import Emitter

MUZZLE = (-76.0, -8.0)
HEART = (0.0, CHEST)
HOT = ((1.0, 2), (0.8, 4), (0.55, 5), (0.28, 7))
COOL = ((1.0, 2), (0.8, 3), (0.5, 5), (0.22, 7))


def mix(a, b, v):
    return (a[0] + (b[0] - a[0]) * v, a[1] + (b[1] - a[1]) * v)


def local(frame, x, y, turn):
    """Le coordinate dei pixel viste da un pezzo in (x, y) girato di turn."""
    dx, dy = frame.px - x, frame.py - y
    c, s = math.cos(turn), math.sin(turn)
    return dx * c + dy * s, dy * c - dx * s


def stream(frame, a, b, w0, w1, head, tail=0.0, bend=0.0, bands=HOT, wob=0.0, phase=0.0, alpha=1.0):
    """Un getto da a verso b: largo w0 all'inizio e w1 in fondo, col muso tondo."""
    if head - tail < 0.02:
        return
    dx, dy = b[0] - a[0], b[1] - a[1]
    size = math.hypot(dx, dy)
    u = ((frame.px - a[0]) * dx + (frame.py - a[1]) * dy) / (size * size)
    off = ((frame.py - a[1]) * dx - (frame.px - a[0]) * dy) / size - bend * 4.0 * u * (1.0 - u) - wob * np.sin(u * 11.0 - phase) * np.clip(u, 0, 1)
    half = 0.5 * (w0 + (w1 - w0) * np.clip(u, 0, 1))
    half = half * np.sqrt(np.clip((head - u) * size / np.maximum(half, 1.0), 0.0, 1.0)) * np.sqrt(np.clip((u - tail) / 0.12, 0.0, 1.0))
    for share, step in bands:
        frame.fill((u >= tail) & (u <= head) & (np.abs(off) <= half * share), step, MAIN, alpha)


def bow(frame, cx, cy, rx, ry, thick, alpha=1.0, turn=0.0, bands=COOL):
    """Un arco di vento in piedi, bombato verso destra e sottile alle punte."""
    lx, ly = local(frame, cx, cy, turn)
    dist = np.hypot(lx / rx, ly / ry)
    lean = np.clip(1.0 - np.abs(ly) / ry, 0.0, 1.0)
    for share, step in bands:
        band = thick * share / rx * lean ** 0.7
        frame.fill((lx > 0.0) & (dist <= 1.0) & (dist >= 1.0 - band), step, MAIN, alpha)


def puffs(frame, balls, steps=(1, 3, 4, 6), alpha=1.0, ramp=MAIN):
    """Una nuvola: prima tutti i bordi, poi i corpi, poi le luci in alto a sinistra."""
    for grow, shift, step in ((1.0, 0.0, steps[0]), (0.86, 0.04, steps[1]), (0.58, 0.24, steps[2]), (0.22, 0.42, steps[3])):
        for x, y, r in balls:
            if r > 1.0:
                frame.disc(x - r * shift, y - r * shift, max(r * grow, 0.8), step, ramp, alpha)


def flame(frame, x, y, wide, tall, clock, seed, alpha=1.0):
    """Una lingua di fuoco dritta in piedi."""
    if tall < 3.0:
        return
    v = (y - frame.py) / tall
    up = np.clip(v, 0.0, 1.0)
    sway = wide * 0.5 * up * np.sin(up * 6.0 - clock * 16.0 + seed)
    for share, step in ((1.0, 2), (0.8, 4), (0.56, 5), (0.28, 7)):
        half = wide * share * (1.0 - up / (0.42 + 0.58 * share)) ** 1.0 * (0.72 + 0.5 * np.sin(up * math.pi))
        frame.fill((v >= 0.0) & (up <= 0.42 + 0.58 * share) & (np.abs(frame.px - x - sway) <= half), step, MAIN, alpha)


def coil(frame, y, rx, ry, thick, turn, share, alpha=1.0, bands=COOL, tilt=0.12):
    """Una spira attorno al boss: davanti piena, dietro spenta. turn: dov'e' la testa (0-1)."""
    py = (frame.py - y - frame.px * tilt) / ry
    px = frame.px / rx
    dist = np.hypot(px, py)
    along = np.mod(turn - np.arctan2(py, px) / math.tau, 1.0) / share
    grow = np.clip(1.0 - along, 0.0, 1.0)
    behind = py < 0.0
    for part, step in bands:
        band = (along <= 1.0) & (dist <= 1.0) & (dist >= 1.0 - thick / rx * part * np.sin(np.pi * np.clip(grow, 0.03, 0.97)) ** 0.5)
        frame.fill(band & ~behind, step, MAIN, alpha)
        if part < 0.9:
            frame.fill(band & behind, max(step - 2, 1), MAIN, alpha * 0.6)


def tentacle(frame, y, rx, ry, half, share, tilt, alpha=1.0, shift=0.0, start=0.5):
    """Un giro di tentacolo attorno al boss: un tubo grosso, spento dietro e con le ventose davanti."""
    count = 40
    points = []
    for k in range(int(count * share) + 1):
        turn = math.tau * (start - k / count)
        x, z = math.cos(turn) * rx, math.sin(turn)
        points.append((x + shift, y + z * ry + x * tilt, z, half * (1.0 - 0.75 * max(k / count / max(share, 0.01) - 0.55, 0.0) / 0.45)))
    for front in (False, True):
        for less, step in ((0.0, 1), (0.22, 3), (0.52, 4), (0.76, 6)):
            if not front and less > 0.3:
                break
            for x, py, z, r in points:
                if (z >= -0.05) == front:
                    frame.disc(x, py - r * less * 0.55, max(r * (1.0 - less), 0.7), step if front else step - (step > 1), MAIN, alpha if front else alpha * 0.75)
        if front:
            for x, py, z, r in points[2::4]:
                if z > 0.1:
                    frame.disc(x, py + r * 0.45, r * 0.34, 7, MAIN, alpha)


def plume(frame, clock, last, count, seed, reach, spread, r0, r1, shades, alpha=1.0, seconds=0.3):
    """Un soffio: palle che escono dalla bocca, si allargano e si spengono. last: quando smette di uscire."""
    state = np.random.RandomState(seed)
    balls = []
    for k in range(count):
        born = k / count * seconds
        aside, quick, size = state.uniform(-1, 1), state.uniform(0.85, 1.15), state.uniform(0.8, 1.2)
        age = clock - born
        turns = math.floor(age / seconds) if age > 0 else 0
        if born + turns * seconds > last:
            turns = math.floor((last - born) / seconds)
        v = (age - turns * seconds) / seconds * quick
        if age < 0.0 or turns < 0 or v > 1.25:
            continue
        x, y = mix(MUZZLE, reach, min(v, 1.0) + max(v - 1.0, 0.0) * 0.4)
        balls.append((v, x, y + aside * spread * min(v, 1.0) - 10.0 * max(v - 0.8, 0.0), (r0 + (r1 - r0) * min(v, 1.0)) * size * (1.0 if v < 1.0 else 1.0 - (v - 1.0) * 3.0)))
    balls.sort(key=lambda ball: -ball[0])
    for part, less in ((1.0, 0), (0.72, 1), (0.42, 2)):
        for v, x, y, r in balls:
            shade = shades[min(int(v * len(shades)), len(shades) - 1)]
            frame.disc(x, y, max(r * part, 0.8), min(shade + less, 7), MAIN, alpha)


class Shot(Hit):
    """Base dei colpi da lontano: il getto parte quando il mostro lancia."""

    SIZE = (200, 136)
    ORIGIN = (100, 126)
    BITE = 0.17
    SECONDS = 0.8

    def flight(self):
        """0 alla bocca, 1 quando tocca il boss."""
        return clamp01(self.t / self.BITE)


# ---------------------------------------------------------------------------
# Aria
# ---------------------------------------------------------------------------

class HeadwindHit(Shot):
    """Headwind: un muro di vento alto quanto il boss lo investe e lo porta indietro, a ondate."""

    PREVIEW = "water"
    BEATS = (0.13, 0.26)

    def draw(self, frame):
        for n in range(3):
            u = self.t - 0.13 * n
            if u < 0.0:
                continue
            v = u / self.BITE
            x = -74.0 + 74.0 * min(v, 1.0) + 62.0 * ease_out((v - 1.0) / 2.0) - 22
            tall = 14.0 + 40.0 * min(v, 1.0) + 4 * n
            fade = 1.0 - clamp01((v - 1.7) / 1.3)
            y = -10 - 42.0 * min(v, 1.0)
            bow(frame, x, y, 30.0, tall, 15.0, fade)
            bow(frame, x - 13, y + 5, 25.0, tall * 0.72, 7.0, fade * 0.8)
            pop(frame, 0, CHEST + (n - 1) * 20, self.after(0.13 * n), 16, 30.0)
        state = np.random.RandomState(601)
        for _ in range(26):
            y, late, quick = state.uniform(-98, -8), state.uniform(0, 0.45), state.uniform(420, 620)
            x = -86 + (self.t - late) * quick
            if self.t > late and x < 92:
                length = state.uniform(16, 40)
                frame.line(max(x - length, -86), y, x, y, lambda s: 3 + int(s * 4), MAIN, 0.9)

    @staticmethod
    def particles():
        return join(*[spray(602 + n, 12, 0, 54, (30, 90), (-30, 90), 0.17 + 0.13 * n, side=190, life=(0.2, 0.4)) for n in range(3)])


class SiroccoHit(Shot):
    """Sirocco: la folata si avvita in un vortice di sabbia piu' alto del boss, che lo inghiotte."""

    SIZE = (200, 160)
    ORIGIN = (100, 148)
    PREVIEW = "earth"
    SECONDS = 1.1
    BEATS = (0.2, 0.4)

    def draw(self, frame):
        alpha = self.shown()
        stream(frame, MUZZLE, (0, -20), 6, 22, self.flight(), clamp01((self.t - 0.16) / 0.2), 0.0, COOL, 3.0, self.t * 30)
        grown = ease_out((self.t - 0.1) / 0.22) if self.t > 0.1 else 0.0
        if grown <= 0.0:
            return
        for n in range(11):
            level = n / 10
            if level > grown:
                break
            y = 2 - 11.5 * n
            rx = (15 + 36 * level ** 1.2) * (0.8 + 0.2 * grown) + 3 * math.sin(self.t * 13 + n)
            sway = 5 * math.sin(self.t * 9 + n * 0.7)
            hold = frame.px
            frame.px = frame.px - sway
            coil(frame, y, rx, 8 + 7 * level, 26.0, self.t * 3.4 + n * 0.17, 0.78, alpha, ((1.0, 2), (0.74, 4), (0.42, 5), (0.16, 7)), 0.06)
            frame.px = hold
        state = np.random.RandomState(611)
        for _ in range(46):
            turn, level, quick = state.uniform(0, math.tau), state.uniform(0, 1), state.uniform(9, 15)
            if level > grown:
                continue
            wide = 24 + 42 * level
            where = turn + self.t * quick
            frame.put(math.cos(where) * wide, 0 - 116 * level + math.sin(where) * 7, 6 if math.sin(where) > 0 else 3, MAIN, alpha)
            frame.put(math.cos(where) * wide + 1, 0 - 116 * level + math.sin(where) * 7, 5 if math.sin(where) > 0 else 2, MAIN, alpha)
        pop(frame, 0, CHEST, self.after(), 20, 36.0)

    @staticmethod
    def particles():
        return join(spray(612, 26, 0, 16, (60, 160), (20, 190), 0.17, kind=GRIT, steps=(4, 5, 6), size=(1, 2), life=(0.4, 0.8)), spray(613, 20, 0, 70, (80, 170), (0, 130), 0.45, kind=GRIT, steps=(4, 5, 6), life=(0.4, 0.7)))


class ShearHit(Shot):
    """Wind Shear: due lame d'aria lunghe quanto il boss lo attraversano incrociandosi, e lasciano il taglio aperto."""

    PREVIEW = "water"
    BEATS = (0.13,)

    def draw(self, frame):
        for n, slope in enumerate((0.62, -0.5)):
            u = self.t - 0.13 * n
            if u < 0.0:
                continue
            v = u / self.BITE
            x, y = -76 + 76 * v, -8 - 44 * min(v, 1.0) - (8 if n else 0)
            size = 14 + 36 * min(v, 1.0)
            if v < 2.1:
                bow(frame, x - 20, y, 24.0, size, 14.0, 1.0 - clamp01((v - 1.5) / 0.6), slope, ((1.0, 3), (0.6, 5), (0.3, 7)))
            hit = self.after(0.13 * n)
            if hit > 0.0:
                left = 1.0 - clamp01((hit - 0.12) / 0.4)
                dx, dy = 48 * math.sin(slope), 48 * math.cos(slope)
                gash(frame, -dx * -1, CHEST - 4 * n - dy, -dx, CHEST - 4 * n + dy, 10.0 * left + 1.0, 0.0, 1.0, 0.0, min(1.0, left * 2), ((1.0, 5), (0.6, 7), (0.25, 0 if hit > 0.1 else 7)))
            pop(frame, 0, CHEST, hit, 24, 36.0)

    @staticmethod
    def particles():
        return join(spray(621, 20, 0, 54, (40, 130), (-50, 160), 0.17, side=120), spray(622, 20, 0, 58, (40, 130), (-50, 160), 0.3, side=120))


class BuffetHit(Shot):
    """Wing Buffet: due colpi d'ala: due ventagli di vento e piume che sbattono il boss da sotto e da sopra."""

    PREVIEW = "water"
    BEATS = (0.18,)

    def draw(self, frame):
        for n in range(2):
            u = self.t - 0.18 * n
            if u < 0.0:
                continue
            v = u / self.BITE
            x, y = mix(MUZZLE, (-14, -34 - 34 * n), min(v, 1.0))
            fade = 1.0 - clamp01((v - 1.5) / 1.2)
            for k in range(5):
                turn = (k - 2) * 0.33 + (0.3 if n == 0 else -0.35)
                reach = (12 + 46 * min(v, 1.0) + 16 * ease_out((v - 1) / 2))
                lx, ly = local(frame, x - 10, y, turn)
                s = lx / reach
                wide = 7.5 * np.sin(np.pi * np.clip(s, 0, 1)) ** 0.8 * (0.5 + 0.5 * min(v, 1))
                for share, step in ((1.0, 2), (0.76, 4), (0.45, 6), (0.16, 7)):
                    frame.fill((s >= 0) & (s <= 1) & (np.abs(ly) <= wide * share), step, MAIN, fade)
            pop(frame, 4, y, self.after(0.18 * n), 22, 36.0)

    @staticmethod
    def particles():
        return join(spray(631, 18, 0, 34, (40, 110), (40, 190), 0.17, side=130, life=(0.3, 0.6)), spray(632, 18, 0, 68, (40, 110), (-40, 130), 0.35, side=130, life=(0.3, 0.6)))


class FeatherHit(Shot):
    """Feather Dart: una piuma lunga come una lancia si pianta nel petto e resta a vibrare."""

    PREVIEW = "water"
    SECONDS = 0.9

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        base = math.atan2(CHEST - MUZZLE[1], -MUZZLE[0])
        x, y = mix(MUZZLE, (6, CHEST - 2), self.flight() ** 1.3)
        turn = base + (0.16 * math.sin(u * 75) * math.exp(-u * 7) if u > 0 else 0.0)
        self.feather(frame, x, y, turn, alpha)
        if u < 0.0:
            stream(frame, MUZZLE, (x, y), 2, 7, 0.8, 0.0, 0.0, ((1.0, 3), (0.4, 6)), alpha=0.7)
        elif u < 0.35:
            oval(frame, 4, CHEST, 6 + 60 * u, 14 + 110 * u, 3.0, 6, MAIN, 1.0 - u / 0.35)
        pop(frame, 6, CHEST - 2, u, 26, 40.0)

    @staticmethod
    def feather(frame, x, y, turn, alpha):
        """La piuma, con la punta in (x, y) rivolta verso turn."""
        lx, ly = local(frame, x, y, turn)
        s = -lx / 74.0                       # 0 in punta, 1 in fondo
        wide = 10.0 * np.sin(np.pi * np.clip((s - 0.12) / 0.88, 0, 1) ** 0.75) ** 0.75
        notch = np.mod(-lx - np.abs(ly) * 0.9, 9.0) < 1.4
        vane = (s >= 0.12) & (s <= 1.0) & (np.abs(ly) <= wide)
        frame.fill((s >= 0.1) & (s <= 1.02) & (np.abs(ly) <= wide + 1.3), 2, MAIN, alpha)
        frame.fill(vane, 5, MAIN, alpha)
        frame.fill(vane & (ly < 0), 6, MAIN, alpha)
        frame.fill(vane & (np.abs(ly) > wide * 0.72), 4, MAIN, alpha)
        frame.fill(vane & notch & (np.abs(ly) > 2.0), 3, MAIN, alpha)
        frame.fill((s >= 0.0) & (s <= 1.12) & (np.abs(ly) <= 1.4), 7, MAIN, alpha)

    @staticmethod
    def particles():
        return spray(641, 34, 4, 54, (40, 130), (-40, 160), 0.17, side=80)


class FeatherBackHit(FeatherHit):
    """Feather Dart, il turno dopo: la piuma torna da dietro il boss, lo passa da parte a parte e vola via verso il mostro."""

    START = (92, -112)

    def draw(self, frame):
        u = self.after()
        heart = (0, CHEST)
        if u < 0:
            tail, x, y = self.START, *mix(self.START, heart, self.flight() ** 1.3)
        else:
            # Si ferma un attimo nel petto, poi riparte.
            v = clamp01((u - 0.12) / 0.2) ** 1.6
            tail, x, y = heart, *mix((-14, CHEST + 5), (MUZZLE[0] - 4, MUZZLE[1] - 8), v)
        turn = math.atan2(heart[1] - self.START[1], heart[0] - self.START[0]) if u < 0.12 else math.atan2(MUZZLE[1] - heart[1], MUZZLE[0] - heart[0])
        if u < 0 or u > 0.12:
            stream(frame, tail, (x, y), 2, 8, 0.9, 0.0, 0.0, ((1.0, 3), (0.4, 6)), alpha=0.7 * (1 - clamp01((u - 0.3) / 0.12)))
        self.feather(frame, x, y, turn + (0.12 * math.sin(u * 75) if 0 < u < 0.12 else 0), 1 - clamp01((u - 0.34) / 0.16))
        if 0 < u < 0.4:
            oval(frame, 0, CHEST, 6 + 60 * u, 14 + 120 * u, 3.0, 6, MAIN, 1.0 - u / 0.4)
        pop(frame, *heart, u, 28, 44.0)

    @staticmethod
    def particles():
        return spray(642, 34, 0, 54, (40, 130), (-40, 160), 0.17, side=-80)


# ---------------------------------------------------------------------------
# Corruzione
# ---------------------------------------------------------------------------

class ContagionHit(Shot):
    """Contagion: l'infezione salta addosso e poi da un punto all'altro del corpo; dove tocca si apre una macchia che pulsa."""

    SECONDS = 1.05
    BEATS = (0.09, 0.18, 0.27)
    SPOTS = ((-14, -34), (16, -52), (-12, -72), (12, -90), (18, -22))

    def draw(self, frame):
        alpha = self.shown()
        x, y = mix(MUZZLE, self.SPOTS[0], self.flight())
        if self.t < self.BITE:
            stream(frame, MUZZLE, (x, y), 3, 15, 1.0, 0.2, 0.0, ((1.0, 2), (0.7, 4), (0.35, 6)), 2.0, self.t * 40)
        for n, (cx, cy) in enumerate(self.SPOTS):
            u = self.after(0.09 * n)
            if u < 0.0:
                continue
            if n + 1 < len(self.SPOTS):
                ex, ey = mix((cx, cy), self.SPOTS[n + 1], clamp01(u / 0.08))
                lightning(frame, 650 + n + int(self.t * 15), cx, cy, ex, ey, 3.5, 6, 2.6, alpha)
            # Una chiazza storta che si allarga, con le vene che strisciano sul corpo.
            grown = ease_out(u / 0.14) * (1 + 0.1 * math.sin(self.t * 22 + n))
            state = np.random.RandomState(655 + n)
            for k in range(6):
                turn = math.tau * (k + state.uniform(-0.3, 0.3)) / 6
                x0, y0 = cx, cy
                for part in range(3):
                    turn += state.uniform(-0.7, 0.7)
                    far = state.uniform(6, 10) * grown
                    x1, y1 = x0 + math.cos(turn) * far, y0 + math.sin(turn) * far
                    capsule(frame, x0, y0, x1, y1, 2.6 - 0.8 * part, 3, MAIN, alpha)
                    capsule(frame, x0, y0, x1, y1, 1.3 - 0.4 * part, 6, MAIN, alpha)
                    x0, y0 = x1, y1
            around = np.arctan2(frame.py - cy, frame.px - cx)
            wavy = 1 + 0.2 * np.sin(around * 3 + n * 2 + self.t * 6) + 0.12 * np.sin(around * 5 - n)
            dist = np.hypot(frame.px - cx, frame.py - cy) / wavy
            for far, step in ((12.5, 5), (10.5, 1), (6.0, 3), (3.2, 7)):
                frame.fill(dist <= far * grown, step, MAIN, alpha)
            pop(frame, cx, cy, u, 17, 28.0)

    @staticmethod
    def particles():
        return join(*[spray(660 + n, 9, x, -y, (40, 120), (-20, 130), 0.17 + 0.09 * n, kind=EMBER, steps=(5, 6), life=(0.3, 0.6)) for n, (x, y) in enumerate(ContagionHit.SPOTS)])


class MiasmaHit(Shot):
    """Miasma: una nube malata sale dai piedi e copre il boss fin sopra la testa, ribollendo."""

    SECONDS = 1.2
    BEATS = (0.3,)

    def draw(self, frame):
        alpha = 1.0 - clamp01((self.t - 0.85) / 0.33)
        if self.t < 0.45:
            plume(frame, self.t, 0.2, 16, 671, (0, -24), 12, 4, 11, (4, 3, 2), 1.0, 0.24)
        balls = []
        state = np.random.RandomState(672)
        for k in range(30):
            level = k / 29
            u = self.t - self.BITE - level * 0.24
            x, size, beat = state.uniform(-32, 32) * (1 - 0.35 * level), state.uniform(11, 18), state.uniform(0, 6)
            if u > -0.06:
                balls.append((x + 3 * math.sin(self.t * 5 + beat), -8 - 90 * level - 10 * max(u, 0) + 2 * math.sin(self.t * 7 + beat), size * ease_out((u + 0.06) / 0.16) * (1 + 0.08 * math.sin(self.t * 11 + beat))))
        # La nube e' bucata: gli occhi e la sagoma si devono intravedere.
        puffs(frame, balls, (2, 1, 3, 5), alpha * 0.86)
        for k in range(9):
            x, y, late = state.uniform(-28, 28), state.uniform(-88, -12), 0.3 + state.uniform(0, 0.5)
            u = self.t - late
            if 0.0 < u < 0.2:
                frame.ring(x, y - 20 * u, 3 + 26 * u, 1.6, 6, MAIN, 1.0, 1.0)
        pop(frame, 0, -26, self.after(), 18, 32.0)

    @staticmethod
    def particles():
        r = Rng(673)
        out = Emitter()
        for _ in range(34):
            out.add(EMBER, (r.range(-34, 34), r.range(4, 90), 4), (r.range(-30, 30), r.range(20, 90), r.range(-20, 20)), r.range(0.5, 0.9), step=r.pick([5, 6]), bounce=False, delay=0.2 + r.range(0, 0.5))
        return out


class ThirdEyeHit(Shot):
    """Third Eye: davanti al boss si spalanca un occhio enorme che lo fissa; il terrore gli arriva addosso a onde."""

    SECONDS = 1.1
    BITE = 0.15
    BEATS = (0.2, 0.4)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        wide_open = ease_out((self.t - 0.03) / 0.13) if self.t > 0.03 else 0.0
        shut = clamp01((self.t - 0.92) / 0.14)
        lid = 25.0 * wide_open * (1.0 - shut) + 1.0
        y0 = CHEST - 4
        for n in range(3):
            w = u - 0.2 * n
            if 0.0 <= w < 0.4:
                oval(frame, 0, y0, 44 + 90 * w, 30 + 95 * w, 4.0 * (1 - w / 0.4) + 1, 5, MAIN, 1 - w / 0.4)
        across = np.clip(frame.px / 50.0, -1, 1)
        edge = lid * (1.0 - across ** 2) ** 0.85
        inside = np.abs(frame.px) <= 50
        far = np.abs(frame.py - y0)
        for k in range(-4, 5):
            for way in (-1, 1):
                x = k * 10.5
                root = lid * max(1 - (x / 50) ** 2, 0) ** 0.85
                frame.tri(x - 3.5, y0 + way * root, x + 3.5, y0 + way * root, x * 1.25, y0 + way * (root + 11 * wide_open * (1 - shut)), 4, MAIN, alpha)
        frame.fill(inside & (far <= edge + 3.5), 5, MAIN, alpha)
        frame.fill(inside & (far <= edge + 1.2), 1, MAIN, alpha)
        eye = inside & (far <= edge - 1.2)
        frame.fill(eye, 7, GREY, alpha)
        frame.fill(eye & (frame.py - y0 < -edge * 0.55), 5, GREY, alpha)
        look = 2.0 * math.sin(self.t * 60) if 0 < u < 0.15 else 0.0
        iris = np.hypot(frame.px - look, frame.py - y0)
        beat = 1 + 0.08 * math.sin(self.t * 26)
        frame.fill(eye & (iris <= 21 * beat), 2, MAIN, alpha)
        frame.fill(eye & (iris <= 19 * beat), 4, MAIN, alpha)
        spokes = np.sin(np.arctan2(frame.py - y0, frame.px - look) * 14) > 0.3
        frame.fill(eye & (iris <= 18 * beat) & spokes, 6, MAIN, alpha)
        slit = np.abs(frame.px - look) <= (4.5 + 3 * clamp01(1 - u / 0.3)) * np.sqrt(np.clip(1 - ((frame.py - y0) / 18.0) ** 2, 0, 1))
        frame.fill(eye & slit, 0, MAIN, alpha)
        frame.fill(eye & (np.hypot(frame.px + 9, frame.py - y0 + 9) <= 3.5), 7, GREY, alpha)
        if 0 <= u < 0.16:
            frame.glow(0, y0, 60, 0.8 * (1 - u / 0.16))

    @staticmethod
    def particles():
        return spray(681, 34, 0, 58, (60, 170), (-60, 130), 0.15, kind=EMBER, steps=(4, 5, 6), life=(0.4, 0.7))


# ---------------------------------------------------------------------------
# Natura
# ---------------------------------------------------------------------------

class SporeHit(Shot):
    """Spore Burst: baccelli grossi colpiscono il boss dappertutto e scoppiano in sbuffi di spore, uno dopo l'altro."""

    PREVIEW = "nature"
    SECONDS = 1.05
    SPOTS = ((-10, -48, 0.0), (16, -70, 0.05), (-18, -78, 0.1), (14, -28, 0.14), (-14, -20, 0.19), (4, -92, 0.23), (22, -50, 0.27))
    BEATS = (0.1, 0.19, 0.27)

    def draw(self, frame):
        for n, (cx, cy, late) in enumerate(self.SPOTS):
            u = self.after(late)
            if u < 0.0:
                v = 1.0 + u / self.BITE
                if v > 0.0:
                    x, y = mix(MUZZLE, (cx, cy), v)
                    y -= 14 * math.sin(v * math.pi)
                    frame.disc(x, y, 6.5, 2)
                    frame.disc(x, y, 5.2, 4)
                    frame.disc(x - 1.5, y - 1.5, 2.2, 6)
                continue
            fade = 1.0 - clamp01((u - 0.34) / 0.3)
            state = np.random.RandomState(691 + n)
            grown = ease_out(u / 0.2)
            balls = [(cx, cy, 13 * grown)]
            for k in range(7):
                turn = math.tau * k / 7 + state.uniform(-0.3, 0.3)
                far = state.uniform(11, 19) * grown
                balls.append((cx + math.cos(turn) * far, cy + math.sin(turn) * far - 14 * u, state.uniform(5, 9) * grown * (1 - 0.4 * clamp01(u / 0.6))))
            puffs(frame, balls, (2, 4, 5, 7), fade)
            pop(frame, cx, cy, u, 16, 28.0)

    @staticmethod
    def particles():
        return join(*[spray(700 + n, 10, x, -y, (30, 90), (10, 110), 0.17 + late, kind=EMBER, steps=(6, 7), life=(0.5, 0.9)) for n, (x, y, late) in enumerate(SporeHit.SPOTS)])


class ThornHit(Shot):
    """Thorn Volley: cinque spine grosse come zanne si piantano nel boss, dalle gambe alla testa."""

    PREVIEW = "nature"
    SECONDS = 0.95
    AIMS = ((-8, -46), (10, -70), (6, -24), (-6, -86), (16, -54))
    BEATS = (0.06, 0.12, 0.18, 0.24)

    def draw(self, frame):
        alpha = self.shown()
        for n, aim in enumerate(self.AIMS):
            u = self.after(0.06 * n)
            v = clamp01(1.0 + u / self.BITE)
            if v <= 0.0:
                continue
            turn = math.atan2(aim[1] - MUZZLE[1], aim[0] - MUZZLE[0])
            x, y = mix(MUZZLE, aim, v)
            shiver = 0.12 * math.sin(u * 80) * math.exp(-u * 10) if u > 0 else 0
            lx, ly = local(frame, x, y, turn + shiver)
            s = -lx / 46.0
            wide = 7.5 * np.clip(s, 0, 1) ** 0.75
            thorn = (s >= 0) & (s <= 1)
            curve = ly - 5 * np.clip(s, 0, 1) ** 2
            frame.fill((s >= -0.03) & (s <= 1.03) & (np.abs(curve) <= wide + 1.3), 1, MAIN, alpha)
            frame.fill(thorn & (np.abs(curve) <= wide), 4, MAIN, alpha)
            frame.fill(thorn & (curve < -wide * 0.1) & (curve > -wide * 0.75), 6, MAIN, alpha)
            frame.fill(thorn & (s < 0.3) & (np.abs(curve) <= wide), 7, MAIN, alpha)
            if u < 0:
                frame.line(x - 60 * math.cos(turn), y - 60 * math.sin(turn), x - 40 * math.cos(turn), y - 40 * math.sin(turn), 5, MAIN, 0.7)
            pop(frame, aim[0], aim[1], u, 18, 28.0)

    @staticmethod
    def particles():
        return join(*[spray(711 + n, 9, x, -y, (30, 110), (-20, 140), 0.17 + 0.06 * n, side=30) for n, (x, y) in enumerate(ThornHit.AIMS)])


class FrondHit(Shot):
    """Frond Fan: cinque foglie affilate girano come seghe, tagliano il boss da parte a parte e gli lasciano i segni."""

    PREVIEW = "nature"
    SECONDS = 0.95
    AIMS = (-26, -44, -60, -76, -92)
    ORDER = (2, 0, 4, 1, 3)
    BEATS = (0.06, 0.12, 0.18, 0.24)

    def draw(self, frame):
        for n, y1 in enumerate(self.AIMS):
            late = 0.06 * self.ORDER[n]
            u = self.after(late)
            v = 1.0 + u / self.BITE
            if v <= 0.0:
                continue
            if u > 0.0:
                left = 1.0 - clamp01((u - 0.12) / 0.4)
                gash(frame, -34, y1 + 10, 34, y1 - 10, 7.5 * left + 0.5, 4.0, clamp01(u / 0.05), 0.0, min(1, left * 2), ((1.0, 4), (0.65, 6), (0.3, 7 if u < 0.1 else 0)))
            if v < 2.1:
                x = MUZZLE[0] - MUZZLE[0] * v
                y = MUZZLE[1] + (y1 - MUZZLE[1]) * min(v, 1.0) - 12 * max(v - 1, 0)
                lx, ly = local(frame, x, y, self.t * 34 + n)
                s = lx / 21.0
                for grow, step in ((1.4, 1), (0.0, 4)):
                    frame.fill(np.abs(ly) <= (8.0 * (1 - np.clip(np.abs(s), 0, 1) ** 1.6) + grow) * (np.abs(s) <= 1.05), step, MAIN, 1 - clamp01((v - 1.7) / 0.4))
                frame.fill((np.abs(ly) <= 4.5 * (1 - np.clip(np.abs(s), 0, 1))) & (ly < 0.5), 6)
                frame.fill((np.abs(ly) <= 0.7) & (np.abs(s) <= 0.95), 7)
            pop(frame, 0, y1, u, 16, 28.0, 0.09)

    @staticmethod
    def particles():
        return join(*[spray(721 + n, 9, 6, -y, (30, 100), (-20, 120), 0.17 + 0.06 * FrondHit.ORDER[n], side=110) for n, y in enumerate(FrondHit.AIMS)])


# ---------------------------------------------------------------------------
# Fuoco
# ---------------------------------------------------------------------------

class FanFlamesHit(Shot):
    """Fan the Flames: il soffio arriva sul boss e il fuoco gli divampa addosso, dalle gambe fin sopra la testa."""

    SIZE = (200, 170)
    ORIGIN = (100, 158)
    SECONDS = 1.05
    BEATS = (0.2,)
    ROOTS = ((-30, 2, 15, 66), (30, 2, 15, 70), (-16, -4, 17, 98), (17, -2, 17, 104), (0, 0, 21, 128), (-24, -34, 10, 58), (25, -38, 10, 54))

    def draw(self, frame):
        for n in range(4):
            u = self.t - 0.03 * n
            if 0.0 < u < 0.3:
                v = u / self.BITE
                bow(frame, -96 + 80 * v, -10 - 32 * min(v, 1), 22, 10 + 30 * min(v, 1), 6.0, 1 - clamp01((v - 1) / 0.7), 0.0, ((1.0, 3), (0.5, 6)))
        u = self.after()
        if u > -0.08:
            # Prima una fiammella, poi il doppio.
            power = 0.35 * ease_out((u + 0.08) / 0.08) + 0.65 * ease_out((u - 0.03) / 0.16)
            power *= 1.0 - clamp01((u - 0.55) / 0.33) ** 1.5
            for n, (x, y, wide, tall) in enumerate(self.ROOTS):
                flicker = 0.9 + 0.14 * math.sin(self.t * 31 + n * 2.1)
                flame(frame, x, y, wide * (0.6 + 0.4 * power), tall * power * flicker, self.t, n * 1.7)
            if 0 <= u < 0.3:
                frame.glow(0, CHEST, 64, 0.75 * (1 - u / 0.3))
        pop(frame, 0, CHEST, u, 26, 44.0)

    @staticmethod
    def particles():
        r = Rng(731)
        out = Emitter()
        for _ in range(60):
            out.add(EMBER, (r.range(-34, 34), r.range(4, 90), 4), (r.range(-60, 60), r.range(80, 230), r.range(-30, 30)), r.range(0.4, 0.8), step=r.pick([5, 6, 7]), bounce=False, delay=0.17 + r.range(0, 0.45))
        return out


class WhipHit(Shot):
    """Whiplash: una frusta di fuoco si srotola e schiocca sul petto; poi torna indietro e lo sferza di nuovo."""

    BEATS = (0.24,)
    SECONDS = 0.85

    def draw(self, frame):
        for late, aim, way in ((0.0, (6, -58), 1.0), (0.24, (8, -40), -1.0)):
            u = self.after(late)
            if u < -self.BITE or (late == 0.0 and u > 0.15):
                continue
            v = clamp01(1.0 + u / self.BITE)
            loose = (1.0 - v) * 40 + 9 + 9 * clamp01(u / 0.2)
            fade = 1.0 - clamp01((u - (0.06 if late == 0.0 else 0.2)) / 0.12)
            points = []
            for k in range(25):
                s = k / 24
                x, y = mix(MUZZLE, aim, s * (0.45 + 0.55 * v))
                points.append((x, y - way * loose * math.sin(s * 5.2 + v * 2.5) * s ** 0.6))
            for grow, step in ((1.6, 2), (0.0, 4), (-1.6, 6), (-2.8, 7)):
                for k in range(24):
                    half = 6.6 * (1 - k / 27) + grow
                    if half > 0.3:
                        capsule(frame, *points[k], *points[k + 1], half, step, MAIN, fade)
            if u >= 0.0:
                left = 1 - clamp01(u / 0.38)
                gash(frame, aim[0] - 30, aim[1] - way * 32, aim[0] + 26, aim[1] + way * 32, 15 * left, 6, 1.0, 0.0, left, ((1.0, 4), (0.6, 5), (0.3, 7)))
                oval(frame, *aim, 8 + 90 * u, 10 + 100 * u, 3.5 * left + 0.5, 6, MAIN, left)
            pop(frame, *aim, u, 28, 42.0)

    @staticmethod
    def particles():
        return join(spray(741, 28, 6, 58, (60, 170), (-60, 180), 0.17, kind=EMBER, steps=(5, 6, 7)), spray(742, 28, 8, 40, (60, 170), (-40, 190), 0.41, kind=EMBER, steps=(5, 6, 7)))


class FlameLanceHit(Shot):
    """Flame Lance: una lancia di fuoco passa il boss da parte a parte ed esplode in fiamme dietro la schiena."""

    SECONDS = 0.8

    def draw(self, frame):
        u = self.after()
        end = (74, -98)
        head = 0.5 * self.flight() ** 1.2 if u < 0 else 0.5 + 0.5 * ease_out(u / 0.08)
        tail = clamp01((u - 0.12) / 0.3) * 0.95
        fade = 1 - clamp01((u - 0.3) / 0.25)
        stream(frame, MUZZLE, end, 13, 17, head, tail, 0.0, ((1.0, 2), (0.82, 4), (0.55, 5), (0.26, 7)), 2.5, self.t * 50, fade)
        x, y = mix(MUZZLE, end, head)
        turn = math.atan2(end[1] - MUZZLE[1], end[0] - MUZZLE[0])
        lx, ly = local(frame, x, y, turn)
        s = -lx / 40.0
        for grow, step in ((1.0, 2), (0.76, 4), (0.5, 6), (0.24, 7)):
            frame.fill((s >= (1 - grow) * 0.3 - 0.25) & (s <= 0.75) & (np.abs(ly) <= 17 * grow * np.sin(np.pi * np.clip((s + 0.25) / 1.0, 0, 1)) ** 1.2), step, MAIN, fade)
        if u >= 0:
            left = 1 - clamp01(u / 0.45)
            for grow, step in ((1.0, 2), (0.78, 4), (0.52, 5), (0.27, 7)):
                # Lo scoppio di fuoco dall'altra parte: una corona di lingue larghe.
                lx, ly = local(frame, 12, CHEST - 8, turn)
                around = np.arctan2(ly, lx)
                far = 50 * ease_out(u / 0.14) * grow * (0.35 + 0.65 * left) * (0.55 + 0.45 * np.abs(np.cos(around * 3.5 + self.t * 6))) * np.clip(1.25 - np.abs(around) / 1.25, 0, 1)
                frame.fill(np.hypot(lx, ly) <= far, step, MAIN, min(1, left * 2))
            oval(frame, -4, CHEST + 2, 6 + 34 * (1 - left), 12 + 40 * (1 - left), 4 * left + 1, 6, MAIN, left)
        pop(frame, 0, CHEST, u, 28, 46.0)

    @staticmethod
    def particles():
        return spray(751, 46, 16, 62, (30, 120), (0, 190), 0.17, side=140, kind=EMBER, steps=(5, 6, 7), life=(0.3, 0.6))


class HotBreathHit(Shot):
    """Hot Breath: un soffio di fuoco si allarga dalla bocca e avvolge tutto il boss."""

    SECONDS = 1.0
    BEATS = (0.14, 0.28)

    def draw(self, frame):
        plume(frame, self.t, 0.5, 46, 761, (12, CHEST), 44, 4, 19, (5, 5, 4, 4, 3, 2), 1.0, 0.34)
        u = self.after()
        if u > 0:
            power = ease_out(u / 0.2) * (1 - clamp01((u - 0.45) / 0.35))
            for n, (x, y, wide, tall) in enumerate(((-22, 0, 12, 46), (22, 0, 12, 52), (0, 0, 15, 66))):
                flame(frame, x, y, wide, tall * power, self.t, n * 2.3)
            if u < 0.4:
                frame.glow(0, CHEST, 58, 0.55 * (1 - u / 0.4))

    @staticmethod
    def particles():
        r = Rng(762)
        out = Emitter()
        for _ in range(54):
            out.add(EMBER, (r.range(-26, 30), r.range(6, 92), 4), (r.range(20, 150), r.range(10, 150), r.range(-40, 40)), r.range(0.3, 0.7), step=r.pick([5, 6, 7]), bounce=False, delay=0.17 + r.range(0, 0.4))
        return out


class LavaHit(Shot):
    """Lava Flow: la lava arriva, si arrampica sulle gambe del boss fino al petto e gli cola addosso ribollendo."""

    SECONDS = 1.2
    BEATS = (0.25,)
    RIVER = True
    TONGUES = ((-2, 15, 62), (-20, 12, 40), (15, 13, 80), (28, 11, 34), (4, 34, 26), (-32, 10, 20))

    def draw(self, frame):
        t = self.t
        alpha = 1 - clamp01((t - 0.98) / 0.2)
        front = -76 + 76 * clamp01(t / self.BITE)
        climb = ease_out((t - 0.12) / 0.32) if t > 0.12 else 0.0
        sink = 1 - 0.45 * clamp01((t - 0.65) / 0.5)
        x = frame.px
        # Lingue tonde e grosse che si arrampicano, ognuna alla sua altezza.
        body = np.zeros_like(x)
        for k, (at, wide, tall) in enumerate(self.TONGUES):
            grown = clamp01((climb - 0.07 * k) / 0.65) * sink * (1 + 0.05 * math.sin(t * 9 + k * 1.9))
            lean = np.clip(1 - ((x - at - 2 * math.sin(t * 5 + k)) / wide) ** 2, 0, 1)
            body = np.maximum(body, np.where(lean > 0, (tall * grown - wide * 0.9 * (1 - np.sqrt(lean))) * (grown > 0), 0))
        river = self.RIVER * np.where((x > -78) & (x < front + 6 + 40 * climb), 10 + 3 * np.sin(x * 0.2 - t * 14), 0) * np.where(x < -30, 1 - clamp01((t - 0.45) / 0.3), 1)
        top = np.maximum(body, river)
        deep = frame.py + top
        inside = (deep >= 0) & (frame.py <= 6) & (top > 1)
        frame.fill(inside, 5, MAIN, alpha)
        flow = 1.3 * np.sin(x * 0.36 + 0.8 * np.sin(deep * 0.09 - t * 5) + 0.6 * np.sin(x * 0.11)) + 0.8 * np.sin(deep * 0.2 - t * 12 + 2.5 * np.sin(x * 0.3))
        frame.fill(inside & (flow < -0.35) & (deep > 5), 3, MAIN, alpha)
        frame.fill(inside & (flow < -0.95) & (deep > 6), 1, MAIN, alpha)
        frame.fill(inside & (flow > 1.0), 6, MAIN, alpha)
        frame.fill(inside & (deep <= 3.4), 7, MAIN, alpha)
        state = np.random.RandomState(771)
        for _ in range(12):
            bx, late, size = state.uniform(-30, 30), state.uniform(0.2, 0.85), state.uniform(4, 8)
            u = t - late
            if 0 < u < 0.22:
                h = 60 * climb * sink * (1 - (bx / 42) ** 2) * state.uniform(0.3, 0.9)
                r = size * ease_out(u / 0.16)
                if u < 0.16:
                    frame.disc(bx, -h, r, 4, MAIN, alpha)
                    frame.disc(bx - 1, -h - 1, r * 0.6, 7, MAIN, alpha)
                else:
                    frame.ring(bx, -h, r * 1.5, 2, 7, MAIN, alpha, 1.0)
        if 0 < self.after() < 0.4:
            frame.glow(0, -34, 56, 0.6 * (1 - self.after() / 0.4))
        pop(frame, -4, -30, self.after(), 22, 40.0)

    @staticmethod
    def particles():
        return join(spray(772, 26, -6, 26, (40, 130), (70, 240), 0.17, kind=EMBER, steps=(5, 6, 7), size=(1, 2), life=(0.4, 0.8)), spray(773, 22, 0, 60, (30, 110), (60, 200), 0.42, kind=EMBER, steps=(5, 6, 7), size=(1, 2), life=(0.4, 0.8)))


# ---------------------------------------------------------------------------
# Acqua
# ---------------------------------------------------------------------------

class TangleHit(Shot):
    """Tangle: i tentacoli salgono attorno al boss, giro dopo giro, e poi stringono tutti insieme."""

    PREVIEW = "water"
    SECONDS = 1.15
    BEATS = (0.3, 0.5)

    def draw(self, frame):
        alpha = self.shown()
        u = self.after()
        stream(frame, MUZZLE, (-20, -20), 10, 15, clamp01(self.t / 0.14), clamp01((self.t - 0.5) / 0.3), 6, ((1.0, 1), (0.82, 3), (0.4, 5)), 4.0, self.t * 14, alpha)
        tight = clamp01((u - 0.24) / 0.08)
        throb = 0.05 * math.sin(u * 30) if u > 0.3 else 0
        for n in range(5):
            v = self.t - 0.1 - 0.05 * n
            if v < 0:
                continue
            rx = 47 - 15 * tight * (1 + throb) - 3 * abs(n - 2)
            y = -14 - 17 * n
            grown = ease_out(v / 0.17)
            tentacle(frame, y, rx - 5, 7, 6.2 + 0.8 * tight, 0.04 + 0.92 * grown, 0.17 if n % 2 else -0.13, alpha, 0.0, 0.5 if n % 2 == 0 else 0.55)
        for late in (0.0, 0.3):
            pop(frame, 0, CHEST, u - late, 22, 38.0)

    @staticmethod
    def particles():
        return join(spray(781, 18, 0, 40, (50, 130), (0, 150), 0.17), spray(782, 30, 0, 52, (70, 170), (-20, 170), 0.47))


class GrappleHit(Shot):
    """Grapple: un tentacolo grosso come una gamba afferra il boss per il petto, si avvolge e lo tira verso la squadra."""

    PREVIEW = "water"
    SECONDS = 1.05
    BEATS = (0.22,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        haul = -11 * math.sin(clamp01((u - 0.18) / 0.4) * math.pi)
        aim = (-22 + haul, CHEST + 2)
        stiff = clamp01((u - 0.16) / 0.06)
        stream(frame, MUZZLE, aim, 14, 17, self.flight(), 0.0, 16 * (1 - stiff), ((1.0, 1), (0.84, 3), (0.5, 4), (0.18, 6)), 4 * (1 - stiff), self.t * 22, alpha)
        if u > -0.02:
            grown = ease_out((u + 0.02) / 0.14)
            for n, y in enumerate((CHEST + 13, CHEST - 3, CHEST - 18)):
                tentacle(frame, y, 31 - 4 * stiff - 2 * n, 7, 7.4 - 0.7 * n, 0.04 + 0.92 * clamp01(grown * 1.5 - 0.25 * n), 0.1, alpha, haul)
        if 0.18 < u < 0.42:
            for k in range(5):
                y = CHEST - 30 + 15 * k
                frame.line(44 + haul, y, 66 + haul, y, lambda s: 6 - int(s * 4), MAIN, 1 - (u - 0.18) / 0.24)
        pop(frame, *aim, u, 22, 36.0)
        pop(frame, 0, CHEST, u - 0.2, 26, 40.0)

    @staticmethod
    def particles():
        return join(spray(791, 22, -10, 50, (50, 140), (-10, 160), 0.17), spray(792, 24, 0, 52, (40, 120), (0, 150), 0.37, side=-110))


class WaveHit(Shot):
    """Rogue Wave: un'onda piu' alta del boss si arriccia, gli crolla addosso e lo travolge."""

    SIZE = (230, 170)
    ORIGIN = (115, 158)
    PREVIEW = "water"
    SECONDS = 1.05
    BEATS = (0.12,)

    def draw(self, frame):
        t = self.t
        u = self.after()
        crest = -84 + 78 * clamp01(t / self.BITE) + 60 * ease_out(u / 0.5) * (u > 0)
        high = 40 + 78 * ease_out(t / 0.16)
        fall = clamp01((u - 0.02) / 0.42)
        high *= 1 - fall ** 1.4
        fade = 1 - clamp01((t - 0.75) / 0.28)
        x, y = frame.px, frame.py
        back = np.clip((crest - x) / 74.0, 0, 1)
        top = high * (1 - back) ** 0.8 * np.where(x > crest, np.clip(1 - (x - crest) / (9 + 46 * fall), 0, 1) ** 0.6, 1)
        # La faccia dell'onda e' scavata: sotto la cresta rientra.
        hollow = (x > crest - 26 + 26 * fall) & (np.hypot((x - crest - 6) / 24, (y + high * 0.42) / max(high * 0.36, 1)) < 1 - fall)
        deep = y + top
        water = (deep >= 0) & (y <= 5) & (top > 2) & ~hollow
        frame.fill(water, 3, MAIN, fade)
        ribs = np.sin((x - crest) * 0.16 + deep * 0.24 - t * 10)
        frame.fill(water & (ribs > 0.35), 4, MAIN, fade)
        frame.fill(water & (ribs < -0.75), 2, MAIN, fade)
        frame.fill(water & (deep < 9), 5, MAIN, fade)
        frame.fill(water & (deep < 4), 7, MAIN, fade)
        # Il ricciolo e la schiuma.
        if fall < 0.7:
            size = 17 * (1 - fall)
            cx, cy = crest + 9, -high + size * 0.95
            lx, ly = x - cx, y - cy
            dist = np.hypot(lx, ly)
            hook = (dist <= size) & (dist >= size * 0.5) & ~((lx < 0) & (ly > size * 0.2))
            frame.fill(hook, 5, MAIN, fade)
            frame.fill(hook & (dist >= size * 0.78), 7, MAIN, fade)
        state = np.random.RandomState(801)
        for k in range(24):
            s = k / 23
            fx = crest + 24 - 62 * s + state.uniform(-3, 3)
            h = high * (max(1 - max(crest - fx, 0) / 74, 0) ** 0.8)
            frame.disc(fx, -h + state.uniform(-3, 5) + (12 if fx > crest else 0), state.uniform(2.5, 5.5) * (1 - 0.5 * s), 7 if k % 3 else 6, MAIN, fade)
        if u > 0:
            # La spuma che ribolle ai piedi.
            for k in range(26):
                fx = state.uniform(-58, 74) * (0.5 + 0.5 * ease_out(u / 0.25))
                r = state.uniform(3, 9) * clamp01(u / 0.1) * (1 - clamp01((u - 0.35) / 0.4))
                if r > 1:
                    fy = -state.uniform(0, 16) - 26 * math.sin(clamp01(u / 0.4) * math.pi) * state.uniform(0, 1)
                    frame.disc(fx, fy, r, 5, MAIN, fade)
                    frame.disc(fx - 1, fy - 1, r * 0.7, 7, MAIN, fade)
        pop(frame, 0, CHEST, u, 30, 50.0)

    @staticmethod
    def particles():
        return join(spray(802, 46, 0, 70, (60, 180), (-20, 220), 0.17, side=110, steps=(5, 6, 7), size=(1, 2), life=(0.4, 0.8)), spray(803, 34, 10, 10, (80, 200), (80, 260), 0.32, side=60, steps=(5, 6, 7), size=(1, 2), life=(0.4, 0.8)))


class SprayHit(Shot):
    """Sea Spray: una raffica di gocce grosse e schiuma sbatte sul boss da capo a piedi, a ondate."""

    PREVIEW = "water"
    BEATS = (0.1, 0.2, 0.3)
    SECONDS = 0.95

    def draw(self, frame):
        state = np.random.RandomState(811)
        for k in range(44):
            aim = (state.uniform(-22, 24), state.uniform(-94, -8))
            late, size = state.uniform(0, 0.34), state.uniform(2.6, 5.5)
            u = self.t - late
            if u < 0:
                continue
            v = u / self.BITE
            if v < 1:
                x, y = mix(MUZZLE, aim, v)
                y -= 10 * math.sin(v * math.pi)
                bx, by = mix(MUZZLE, aim, max(v - 0.16, 0))
                by -= 10 * math.sin(max(v - 0.16, 0) * math.pi)
                capsule(frame, bx, by, x, y, size * 0.6, 3)
                frame.disc(x, y, size, 4)
                frame.disc(x + 0.5, y - 0.5, size * 0.6, 7)
            elif v < 2.6:
                # Lo schizzo: una corona di gocce piene che si apre e ricade.
                w = (v - 1) / 1.6
                left = 1 - w ** 2
                if w < 0.35:
                    frame.disc(*aim, size * 1.7, 5)
                    frame.disc(*aim, size * 1.1, 7)
                for j in range(6):
                    turn = -2.8 + j * 0.5
                    far = size * (1.2 + 2.6 * ease_out(w))
                    x, y = aim[0] + math.cos(turn) * far, aim[1] + math.sin(turn) * far + 16 * w * w
                    frame.disc(x, y, size * 0.5 * left + 0.7, 4)
                    frame.disc(x - 0.5, y - 0.5, size * 0.28 * left + 0.4, 7)
        for late in (0.0, 0.1, 0.2, 0.3):
            pop(frame, -6 + 60 * late, CHEST + 26 - 160 * late, self.after(late), 16, 32.0)

    @staticmethod
    def particles():
        return join(*[spray(812 + n, 15, 0, 26 + 18 * n, (40, 130), (0, 180), 0.17 + 0.1 * n, side=40, steps=(5, 6, 7), size=(1, 2), life=(0.3, 0.6)) for n in range(4)])


class TransfixHit(Shot):
    """Transfix: lo sguardo lo raggiunge ad anelli, poi otto lance di luce lo inchiodano da ogni parte e resta fermo."""

    PREVIEW = "water"
    SECONDS = 1.15
    BEATS = (0.12,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        for n in range(4):
            v = (self.t - 0.035 * n) / self.BITE
            if 0 < v < 1:
                x, y = mix(MUZZLE, HEART, v)
                oval(frame, x, y, 3 + 11 * v, 5 + 23 * v, 3.0, 5 + n % 2, MAIN, 1.0)
        y0 = CHEST - 2
        come = ease_out((u + 0.03) / 0.13) if u > -0.03 else 0.0
        if come > 0:
            for k in range(8):
                turn = math.tau * (k + 0.5) / 8
                c, s = math.cos(turn), math.sin(turn)
                near = (12 + 62 * (1 - come))
                tip = (c * near * 0.8, y0 + s * near)
                end = (c * (near + 40) * 0.95, y0 + s * (near + 38))
                nx, ny = -s, c
                for wide, step in ((5.5, 2), (4.2, 5), (1.8, 7)):
                    mid = mix(tip, end, 0.62)
                    frame.tri(*tip, mid[0] + nx * wide, mid[1] + ny * wide, mid[0] - nx * wide, mid[1] - ny * wide, step, MAIN, alpha)
                    frame.tri(*end, mid[0] + nx * wide, mid[1] + ny * wide, mid[0] - nx * wide, mid[1] - ny * wide, step, MAIN, alpha)
        if u > 0.1:
            # Il cerchio che lo chiude, che gira piano a scatti.
            grown = ease_out((u - 0.1) / 0.1)
            oval(frame, 0, y0, 40 + 30 * (1 - grown), 48 + 30 * (1 - grown), 3.4, 3, MAIN, alpha * grown)
            oval(frame, 0, y0, 40 + 30 * (1 - grown), 48 + 30 * (1 - grown), 1.5, 7, MAIN, alpha * grown)
        for k in range(2):
            pop(frame, 0, y0, u - 0.1 * k, 24 + 6 * k, 40.0)

    @staticmethod
    def particles():
        return join(spray(821, 18, 0, 54, (30, 90), (-20, 90), 0.17), spray(822, 26, 0, 54, (70, 160), (-60, 130), 0.29))


class WaterJetHit(Shot):
    """Water Jet: un getto continuo centra il petto e si apre in una corona d'acqua che gli schizza attorno."""

    PREVIEW = "water"
    SECONDS = 0.95
    BEATS = (0.12, 0.24, 0.36)

    def draw(self, frame):
        t, u = self.t, self.after()
        tail = clamp01((u - 0.36) / 0.16)
        aim = (-4, CHEST)
        stream(frame, MUZZLE, aim, 11, 19, self.flight(), tail, 0.0, ((1.0, 2), (0.84, 4), (0.56, 5), (0.24, 7)), 1.6, t * 70)
        if tail < 0.9 and self.flight() >= 1:
            for k in range(5):
                v = (t * 5 + k / 5) % 1
                if v > tail:
                    x, y = mix(MUZZLE, aim, v)
                    oval(frame, x, y, 3.5, 7 + 5 * v, 1.8, 7, MAIN, 0.9)
        if u >= 0:
            strong = ease_out(u / 0.08) * (1 - clamp01((u - 0.42) / 0.3))
            state = np.random.RandomState(831)
            for k in range(18):
                turn = math.tau * k / 18 + state.uniform(-0.12, 0.12)
                far = state.uniform(26, 48) * strong * (0.85 + 0.15 * math.sin(t * 45 + k * 2))
                ex, ey = aim[0] + math.cos(turn) * far * 0.85 - 5, aim[1] + math.sin(turn) * far
                stream(frame, aim, (ex, ey), 11 * strong + 0.5, 3, 1.0, 0.0, 0.0, ((1.0, 3), (0.7, 5), (0.35, 7)))
                frame.disc(ex, ey, 2.6 * strong + 0.3, 7)
            frame.disc(*aim, 13 * strong, 6)
            frame.disc(*aim, 9 * strong, 7)
            if u < 0.4:
                frame.glow(*aim, 44, 0.5)
        pop(frame, *aim, u, 26, 42.0)

    @staticmethod
    def particles():
        return join(*[spray(832 + n, 16, -4, 52, (70, 180), (-20, 190), 0.17 + 0.1 * n, side=-40, steps=(5, 6, 7), size=(1, 2), life=(0.3, 0.7)) for n in range(4)])


class EyeBeamHit(Shot):
    """Eye Beam: il raggio parte dalle gambe e sale fino alla testa, lasciandosi dietro una riga che brucia."""

    PREVIEW = "water"
    SECONDS = 0.95
    BEATS = (0.12, 0.24, 0.36)
    BITE = 0.12

    def draw(self, frame):
        t, u = self.t, self.after()
        climb = clamp01(u / 0.4)
        climb = climb * climb * (3 - 2 * climb)
        aim = (4 - 6 * climb, -10 - 70 * climb)
        gone = clamp01((u - 0.42) / 0.08)
        beat = 1 + 0.18 * math.sin(t * 70)
        if u > 0:
            fade = 1 - clamp01((u - 0.5) / 0.3)
            for half, step in ((5.0, 2), (3.4, 5), (1.6, 7)):
                capsule(frame, 4, -10, *aim, half, step, MAIN, fade)
        if gone < 1:
            stream(frame, MUZZLE, aim, 7 * (1 - gone) + 0.5, 14 * beat * (1 - gone) + 0.5, clamp01(t / self.BITE), 0.0, 0.0, ((1.0, 2), (0.8, 4), (0.55, 6), (0.32, 7)))
            star(frame, *MUZZLE, 9 * beat * (1 - gone), 7)
            if u > 0:
                frame.disc(*aim, 11 * beat, 5)
                frame.disc(*aim, 7 * beat, 7)
                star(frame, *aim, 22 * beat, 7)
                frame.glow(*aim, 40, 0.7)
        pop(frame, *aim, u, 26, 40.0)

    @staticmethod
    def particles():
        r = Rng(841)
        out = Emitter()
        for k in range(60):
            v = k / 60
            s = v * v * (3 - 2 * v)
            out.add(SPARK, (2, 10 + 70 * s, 3), (r.range(-150, 110), r.range(-10, 150), r.range(-60, 60)), r.range(0.2, 0.45), step=7, delay=0.12 + 0.4 * v)
        return out


# ---------------------------------------------------------------------------
# Fulmine e metallo
# ---------------------------------------------------------------------------

class ForkedHit(Shot):
    """Forked Lightning: un fulmine parte dal mostro, si dirama in sei rami e morde il boss dalla testa ai piedi."""

    SECONDS = 0.85
    BITE = 0.08
    BEATS = (0.09, 0.18, 0.27)
    ENDS = ((20, -92), (-14, -84), (24, -62), (22, -36), (-12, -26), (16, -8))

    def draw(self, frame):
        u = self.after()
        fork = (-32, -40)
        beat = int(self.t * 30) // 2
        head = clamp01(self.t / 0.06)
        fade = 1 - clamp01((u - 0.4) / 0.2)
        if fade <= 0:
            return
        lightning(frame, 850 + beat, *MUZZLE, *mix(MUZZLE, fork, head), 7.0, 8, 3.6, fade)
        if self.t > 0.05:
            for n, end in enumerate(self.ENDS):
                v = clamp01((self.t - 0.05 - 0.045 * n) / 0.04)
                if v <= 0:
                    continue
                tip = mix(fork, end, v)
                lightning(frame, 860 + beat * 7 + n, *fork, *tip, 6.0, 7, 2.6, fade)
                if v >= 1:
                    away = (end[0] + (14 if end[0] > 0 else -14), end[1] + 9)
                    lightning(frame, 900 + beat * 5 + n, *end, *away, 4.0, 4, 1.2, fade)
                    star(frame, *end, 8 + (beat + n) % 3 * 3, 7, MAIN, fade)
                    pop(frame, *end, self.t - 0.09 - 0.045 * n, 17, 30.0)
        star(frame, *fork, 10 + beat % 2 * 4, 7, MAIN, fade)
        if 0 <= u < 0.3:
            frame.glow(0, CHEST, 60, 0.6 * (1 - u / 0.3))

    @staticmethod
    def particles():
        return join(*[spray(870 + n, 9, x, -y, (60, 170), (-40, 170), 0.09 + 0.045 * n, life=(0.15, 0.35)) for n, (x, y) in enumerate(ForkedHit.ENDS)])


class RailHit(Shot):
    """Railshot: un proiettile velocissimo buca il boss: una riga di luce da parte a parte, gli anelli dell'aria e il foro."""

    PREVIEW = "water"
    BITE = 0.05
    SECONDS = 0.8

    def draw(self, frame):
        u = self.after()
        end = (92, -112)
        head = clamp01(self.t / 0.07)
        left = 1 - clamp01((u - 0.05) / 0.35)
        if self.t < 0.12:
            star(frame, *MUZZLE, 22 * (1 - self.t / 0.12), 7)
        if left > 0:
            stream(frame, MUZZLE, end, 15 * left + 1, 15 * left + 1, head + 0.01, 0.0, 0.0, ((1.0, 2), (0.66, 5), (0.36, 7)), alpha=min(1, left * 2))
        turn = math.atan2(end[1] - MUZZLE[1], end[0] - MUZZLE[0])
        for n in range(6):
            v = 0.12 + 0.16 * n
            w = self.t - 0.07 * v
            if 0 < w < 0.42 and not 0.4 < v < 0.5:
                x, y = mix(MUZZLE, end, v)
                lx, ly = local(frame, x, y, turn)
                k = ease_out(w / 0.42)
                ry = 7 + 25 * k
                dist = np.hypot(lx / (ry * 0.36), ly / ry)
                frame.fill(np.abs(dist - 1) * ry * 0.36 <= 1.4 * (1 - k) + 0.5, 6, MAIN, 1 - w / 0.42)
        if u >= 0:
            # Il foro, e le schegge di lamiera che escono dalla schiena.
            fade = self.shown()
            frame.disc(0, CHEST - 1, 12, 5, MAIN, fade)
            frame.disc(0, CHEST - 1, 9.5, 7, MAIN, fade)
            frame.disc(0, CHEST - 1, 7.0 * clamp01(u / 0.12), 0, GREY, fade)
            burst = 1 - clamp01(u / 0.32)
            for k in range(9):
                spread = turn + (k - 4) * 0.17
                near, far = 14 + 46 * (1 - burst), 32 + 62 * (1 - burst)
                capsule(frame, near * math.cos(spread), CHEST + near * math.sin(spread), far * math.cos(spread), CHEST + far * math.sin(spread), 2.4 * burst, 7, MAIN, burst)
        pop(frame, 0, CHEST, u, 32, 52.0, 0.16)

    @staticmethod
    def particles():
        return spray(881, 50, 12, 60, (30, 120), (30, 210), 0.05, side=190, ramp=GREY, steps=(5, 6, 7), size=(1, 2), life=(0.3, 0.6))


# ---------------------------------------------------------------------------
# Shadow Brood
# ---------------------------------------------------------------------------

class BroodHit(Hit):
    """Shadow Brood: uno sciame di bocche d'ombra piomba sul boss e lo morde dappertutto, dalla testa ai piedi."""

    SIZE = (200, 140)
    ORIGIN = (100, 130)
    BITE = 0.12
    SECONDS = 1.15
    BEATS = (0.12, 0.24, 0.36, 0.48, 0.6)
    COUNT = 48

    @classmethod
    def bites(cls):
        """Dove e quando morde ognuna: a scacchiera su tutta la figura, in ordine sparso."""
        state = np.random.RandomState(891)
        spots = []
        for k in range(cls.COUNT):
            level = (k * 0.754878 + 0.3) % 1.0
            half = 30 - 14 * abs(level - 0.42)
            x = (((k * 0.569840 + 0.2) % 1.0) * 2 - 1) * half
            spots.append((x, -7 - 88 * level, 0.66 * k / cls.COUNT, state.uniform(-0.7, 0.7), state.uniform(9, 15.5), state.uniform(0, math.tau)))
        return spots

    def draw(self, frame):
        for x, y, late, turn, size, side in self.bites():
            u = self.after(late)
            if u < -0.12 or u > 0.3:
                continue
            come = clamp01(1 + u / 0.12)
            if come < 1:
                # Arriva di corsa da fuori: una scia d'ombra con la bocca aperta davanti.
                fx, fy = x + math.cos(side) * 62, y + math.sin(side) * 36
                cx, cy = mix((fx, fy), (x, y), ease_out(come))
                tx, ty = mix((fx, fy), (x, y), ease_out(max(come - 0.45, 0)))
                for half, step in ((size * 0.5, 3), (size * 0.32, 1)):
                    capsule(frame, tx, ty, cx, cy, half, step)
            else:
                cx, cy = x + 1.6 * math.sin(u * 90) * (u < 0.14), y
            fade = 1 - clamp01((u - 0.16) / 0.13)
            gape = (1 - clamp01((u + 0.03) / 0.045)) * size * 0.62 * ease_out(come * 1.6)
            lx, ly = local(frame, cx, cy, turn)
            across = np.clip(lx / size, -1, 1)
            inside = np.abs(lx) <= size
            for way in (-1, 1):
                far = ly * way - gape - size * 0.34 * (1 - across ** 2)
                band = size * 0.34 * np.sqrt(1 - across ** 2) + 0.8
                frame.fill(inside & (far >= -1.0) & (far <= band + 1.2), 5, MAIN, fade)
                frame.fill(inside & (far >= 0.0) & (far <= band), 1, MAIN, fade)
                # I denti: una sega bianca lungo la gengiva.
                saw = np.abs(np.mod(lx / (size * 0.44) + (0.5 if way > 0 else 0), 1.0) * 2 - 1)
                fang = far + size * 0.62 * saw * np.sqrt(1 - across ** 2)
                frame.fill(inside & (far < 0.0) & (fang >= 0.0), 7, GREY, fade)
            pop(frame, x, y, u, 9, 17.0, 0.08)

    @staticmethod
    def particles():
        return join(*[spray(900 + k, 3, x, -y, (30, 110), (-20, 110), 0.12 + late, kind=EMBER, steps=(4, 5, 6), life=(0.25, 0.5)) for k, (x, y, late, _turn, _size, _side) in enumerate(BroodHit.bites())])


class LavaAgainHit(LavaHit):
    """Lava Flow, i turni dopo: la pozza ribolle e la lava risale addosso al boss da terra."""

    RIVER = False
    SECONDS = 1.1
    BITE = 0.2
    TONGUES = ((-6, 14, 78), (16, 13, 58), (-24, 12, 46), (30, 11, 30), (2, 38, 22), (-38, 10, 16))


# I disegni dei turni dopo il lancio, dove rivedere il primo non va bene: chi
# lancia non c'e' piu', quindi niente parte dalla sua bocca.
AGAIN_HITS = {
    "body/feather_dart": ("feather_back_hit", FeatherBackHit, None),
    "fire/lava_flow": ("lava_again_hit", LavaAgainHit, None),
}

FAR_HITS = {
    "air/headwind": ("headwind_hit", HeadwindHit, "PUSH"),
    "air/sirocco": ("sirocco_hit", SiroccoHit, "TWIST"),
    "air/wind_shear": ("shear_hit", ShearHit, "TWIST"),
    "body/wing_buffet": ("buffet_hit", BuffetHit, "PUSH"),
    "body/feather_dart": ("feather_hit", FeatherHit, "PUSH"),
    "corruption/contagion": ("contagion_hit", ContagionHit, "SHOCK"),
    "corruption/miasma": ("miasma_hit", MiasmaHit, "PRESS"),
    "signatures/third_eye": ("third_eye_hit", ThirdEyeHit, "PRESS"),
    "nature/spore_burst": ("spore_hit", SporeHit, "TWIST"),
    "nature/thorn_volley": ("thorn_hit", ThornHit, "PUSH"),
    "signatures/frond_fan": ("frond_hit", FrondHit, "TWIST"),
    "fire/fan_the_flames": ("fan_flames_hit", FanFlamesHit, "SHOCK"),
    "body/whiplash": ("whip_hit", WhipHit, "TWIST"),
    "fire/flame_lance": ("flame_lance_hit", FlameLanceHit, "PUSH"),
    "fire/hot_breath": ("hot_breath_hit", HotBreathHit, "PUSH"),
    "fire/lava_flow": ("lava_hit", LavaHit, "PRESS"),
    "body/tangle": ("tangle_hit", TangleHit, "SQUEEZE"),
    "body/grapple": ("grapple_hit", GrappleHit, "PULL"),
    "water/rogue_wave": ("wave_hit", WaveHit, "PUSH"),
    "water/sea_spray": ("spray_hit", SprayHit, "SHOCK"),
    "signatures/transfix": ("transfix_hit", TransfixHit, "SQUEEZE"),
    "water/water_jet": ("water_jet_hit", WaterJetHit, "PUSH"),
    "body/eye_beam": ("eye_beam_hit", EyeBeamHit, "TWIST"),
    "lightning/forked_lightning": ("forked_hit", ForkedHit, "SHOCK"),
    "metal/railshot": ("rail_hit", RailHit, "PUSH"),
    "corruption/shadow_brood": ("brood_hit", BroodHit, "SHOCK"),
}
