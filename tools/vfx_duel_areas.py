"""I colpi del duello delle mosse ad area (gruppo A3) e lo sciame di
Sproutlings. In partita sono disegni stesi a terra; nel duello la camera e'
rasoterra, quindi l'area si alza attorno al boss: lo inghiotte, lo avvolge o
gli cade addosso. Stesse regole di tools/vfx_duel.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, join, lightning, oval, pop, spray
from vfx_duel_far import COOL, HOT, MUZZLE, BroodHit, Shot, coil, flame, local, mix, puffs, stream
from vfx_lines import capsule, star
from vfx_volume import Emitter


def limbs(frame, parts, passes, alpha=1.0):
    """Pezzi tondi (x0, y0, x1, y1, raggio) con un bordo solo attorno a tutti. passes: (quanto in piu', tono)."""
    for grow, step in passes:
        for x0, y0, x1, y1, r in parts:
            if r + grow > 0.4:
                capsule(frame, x0, y0, x1, y1, r + grow, step, MAIN, alpha)


def chain(points, r0, r1):
    """I pezzi di un ramo che si assottiglia lungo questi punti."""
    last = max(len(points) - 2, 1)
    return [(*points[k], *points[k + 1], r0 + (r1 - r0) * k / last) for k in range(len(points) - 1)]


def slab(frame, x, y, wide, tall, lean, alpha=1.0, ramp=MAIN):
    """Una lastra di roccia a punta che esce da terra: faccia in luce a sinistra, in ombra a destra."""
    if tall < 2.0:
        return
    tip = (x + lean, y - tall)
    frame.tri(x - wide - 1.6, y + 1, x + wide + 1.6, y + 1, tip[0], tip[1] - 2.2, 1, ramp, alpha)
    frame.tri(x - wide, y, x + wide, y, *tip, 3, ramp, alpha)
    ridge = x + wide * 0.15
    frame.tri(x - wide, y, ridge, y, *tip, 5, ramp, alpha)
    frame.tri(x - wide, y, x - wide * 0.55, y, *tip, 6, ramp, alpha)
    frame.line(ridge + wide * 0.4, y - tall * 0.1, x + lean * 0.5 + wide * 0.2, y - tall * 0.5, 2, ramp, alpha)


def crystal(frame, x, y, turn, size, wide, alpha=1.0):
    """Un cristallo lungo con la punta in (x, y), che arriva dal verso turn."""
    lx, ly = local(frame, x, y, turn)
    s = -lx / size
    half = wide * np.clip(np.minimum(s / 0.32, (1.0 - s) / 0.16), 0, 1)
    body = (s >= 0) & (s <= 1)
    frame.fill((s >= -0.03) & (s <= 1.03) & (np.abs(ly) <= half + 1.5), 1, MAIN, alpha)
    frame.fill(body & (np.abs(ly) <= half), 4, MAIN, alpha)
    frame.fill(body & (ly < -half * 0.2) & (np.abs(ly) <= half), 6, MAIN, alpha)
    frame.fill(body & (ly < -half * 0.2) & (ly > -half * 0.55), 7, MAIN, alpha)
    frame.fill(body & (ly > half * 0.55) & (np.abs(ly) <= half), 3, MAIN, alpha)


def ellipse(frame, x, y, rx, ry, step, alpha=1.0, ramp=MAIN):
    frame.fill(np.hypot((frame.px - x) / max(rx, 0.1), (frame.py - y) / max(ry, 0.1)) <= 1.0, step, ramp, alpha)


class Area(Hit):
    """Base delle aree: niente viaggio dal mostro, nasce sotto o sopra il boss."""

    SIZE = (200, 144)
    ORIGIN = (100, 130)
    BITE = 0.12
    SECONDS = 1.1


# ---------------------------------------------------------------------------
# Terra
# ---------------------------------------------------------------------------

class SinkholeHit(Area):
    """Sinkhole: il terreno cede sotto il boss, le lastre si alzano e gli si chiudono sulle gambe come denti."""

    PREVIEW = "earth"
    BEATS = (0.22,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        wide = ease_out((self.t + 0.02) / 0.16)
        ellipse(frame, 0, 0, 64 * wide, 13 * wide, 2, alpha)
        ellipse(frame, 0, 0, 58 * wide, 10.5 * wide, 0, alpha, GREY)
        for n in range(4):
            # La sabbia che gira e cola nel buco.
            coil(frame, 0, (54 - 11 * n) * wide, (9.5 - 1.8 * n) * wide, 7.0, self.t * 2.6 + n * 0.23, 0.6, alpha, ((1.0, 3), (0.5, 5)), 0.0)
        close = ease_out(u / 0.1) if u > 0 else 0.0
        bite = ease_out((u - 0.2) / 0.07) if u > 0.2 else 0.0
        for k, (x, w, h) in enumerate(((-58, 11, 34), (-43, 12, 50), (-27, 10, 38), (58, 11, 36), (43, 12, 54), (27, 10, 40), (-12, 9, 27), (12, 9, 29))):
            side = -1 if x < 0 else 1
            slab(frame, x - side * 7 * bite, 7 - 0.07 * abs(x), w, 1.25 * h * close * (1 + 0.12 * bite), -side * (4 + 18 * bite), alpha)
        for late in (0.0, 0.22):
            pop(frame, 0, -22, u - late, 24, 42.0)

    @staticmethod
    def particles():
        return join(spray(951, 40, 0, 6, (40, 150), (60, 220), 0.12, kind=GRIT, steps=(3, 4, 5, 6), size=(1, 2), life=(0.4, 0.8)), spray(952, 34, 0, 26, (50, 160), (40, 200), 0.34, kind=GRIT, steps=(3, 4, 5, 6), size=(1, 2), life=(0.4, 0.8)))


class TremorHit(Area):
    """Tremor: tre onde di roccia passano sotto il boss, una piu' alta dell'altra, e lo sbalzano."""

    PREVIEW = "earth"
    BEATS = (0.15, 0.3)

    def draw(self, frame):
        for n in range(3):
            u = self.t - 0.15 * n
            if u < 0:
                continue
            state = np.random.RandomState(960 + n)
            high = 30 + 17 * n
            for k in range(13):
                # La cresta corre da sinistra a destra.
                x = -78 + 13 * k + state.uniform(-3, 3)
                w = u - 0.02 - (x + 78) / 156 * 0.2
                if w < 0 or w > 0.34:
                    continue
                rise = math.sin(clamp01(w / 0.34) * math.pi) ** 0.6
                near = math.exp(-(x / 46) ** 2)
                slab(frame, x, 6 - 2 * (2 - n), state.uniform(7, 10), (12 + high * near) * rise * state.uniform(0.75, 1.1), state.uniform(-7, 9))
            pop(frame, 0, -14 - 8 * n, self.after(0.15 * n), 22 + 4 * n, 38.0)

    @staticmethod
    def particles():
        return join(*[spray(963 + n, 26, 0, 8, (40, 150), (70 + 40 * n, 200 + 50 * n), 0.12 + 0.15 * n, kind=GRIT, steps=(3, 4, 5, 6), size=(1, 2), life=(0.4, 0.8)) for n in range(3)])


class CrystalHit(Area):
    """Crystal Shower: quattro cristalli grandi come zanne cadono dal cielo e restano conficcati nel boss."""

    SIZE = (200, 196)
    ORIGIN = (100, 184)
    PREVIEW = "earth"
    SECONDS = 1.15
    BEATS = (0.11, 0.22, 0.33)
    AIMS = ((-14, -46, 0.62), (13, -34, 2.42), (-12, -70, 0.95), (15, -62, 2.05))

    def draw(self, frame):
        alpha = self.shown()
        for n, (x, y, turn) in enumerate(self.AIMS):
            u = self.after(0.11 * n)
            v = clamp01(1 + u / 0.12)
            if v <= 0:
                continue
            far = 130 * (1 - v)
            shiver = 0.07 * math.sin(u * 80) * math.exp(-u * 10) if u > 0 else 0
            cx, cy = x - math.cos(turn) * far, y - math.sin(turn) * far
            crystal(frame, cx, cy, turn + shiver, 50, 9.0, alpha)
            if v < 1:
                for aside in (-6, 0, 6):
                    frame.line(cx - math.cos(turn) * 60 + aside, cy - math.sin(turn) * 60, cx - math.cos(turn) * 84 + aside, cy - math.sin(turn) * 84, 6, MAIN, 0.8)
            elif u > 0.12:
                # Il luccichio che dice che sono ancora li'.
                shine = (self.t * 2.2 + n * 0.27) % 1
                if shine < 0.3:
                    star(frame, x - math.cos(turn) * 34, y - math.sin(turn) * 34, 9 * math.sin(shine / 0.3 * math.pi), 7, MAIN, alpha)
            pop(frame, x, y, u, 22, 36.0)

    @staticmethod
    def particles():
        return join(*[spray(971 + n, 14, x, -y, (50, 140), (20, 190), 0.12 + 0.11 * n, kind=GRIT, steps=(5, 6, 7), size=(1, 2), life=(0.35, 0.7)) for n, (x, y, _t) in enumerate(CrystalHit.AIMS)])


# ---------------------------------------------------------------------------
# Fulmine
# ---------------------------------------------------------------------------

class PulseHit(Area):
    """Static Pulse: tre anelli di scariche salgono dai piedi alla testa e chiudono il boss in una gabbia elettrica."""

    BITE = 0.08
    BEATS = (0.12, 0.24)
    SECONDS = 1.0

    def draw(self, frame):
        beat = int(self.t * 30) // 2
        fade = 1 - clamp01((self.t - 0.72) / 0.24)
        for n in range(3):
            u = self.t - 0.12 * n
            if u < 0:
                continue
            high = (-16 - 33 * n)
            y = high * ease_out(u / 0.12)
            rx = 26 + 20 * ease_out(u / 0.12) + 2 * (beat % 2)
            state = np.random.RandomState(980 + n * 9 + beat)
            for back in (True, False):
                points = []
                for k in range(13):
                    turn = math.pi * k / 12 + (math.pi if back else 0)
                    rough = state.uniform(-4.5, 4.5) if 0 < k < 12 else 0
                    points.append((math.cos(turn) * (rx + rough * 0.4), y + math.sin(turn) * 9 + rough))
                parts = chain(points, 1.6 if back else 2.4, 1.6 if back else 2.4)
                limbs(frame, parts, ((0.0, 3),) if back else ((1.6, 3), (0.0, 5), (-1.2, 7)), fade * (0.7 if back else 1))
            if n:
                for k in range(3):
                    # Le scariche che legano un anello all'altro.
                    side = state.uniform(-0.95, 0.95)
                    lightning(frame, 990 + n * 7 + k + beat * 3, side * rx, y + 6, side * rx * 0.9 + state.uniform(-8, 8), y + 40, 5.0, 5, 1.5, fade)
            pop(frame, 0, y, self.after(0.12 * n), 24, 40.0)

    @staticmethod
    def particles():
        return join(*[spray(996 + n, 18, 0, 16 + 33 * n, (90, 190), (-40, 130), 0.08 + 0.12 * n, side=0, life=(0.15, 0.35)) for n in range(3)])


def bolt(frame, seed, x, top, y, u, wide=1.0):
    """Un fulmine grosso dal cielo: pieno appena cade, poi trema e si spegne."""
    if u < 0 or u > 0.3:
        return
    beat = int(u * 30) // 2
    fade = 1 - clamp01((u - 0.16) / 0.14)
    state = np.random.RandomState(seed + beat)
    count = 9
    points = [(x + (state.uniform(-9, 9) if 0 < k < count else 0) + (1 - k / count) * 10, top + (y - top) * k / count) for k in range(count + 1)]
    thick = 5.4 * wide if u < 0.07 else 3.2 * wide
    limbs(frame, chain(points, thick, thick * 0.8), ((2.4, 3), (0.0, 5), (-thick * 0.45, 7)), fade)
    for k in (3, 5, 7):
        px, py = points[k]
        side = 1 if state.uniform() > 0.5 else -1
        lightning(frame, seed * 3 + k + beat, px, py, px + side * state.uniform(16, 30), py + state.uniform(12, 26), 4.0, 4, 1.4, fade)


class ThunderheadHit(Area):
    """Thunderhead: una nube nera si gonfia sopra la testa del boss e gli scarica addosso tre fulmini."""

    SIZE = (200, 196)
    ORIGIN = (100, 184)
    BITE = 0.18
    SECONDS = 1.15
    BEATS = (0.17, 0.34)
    AIMS = ((-10, -56), (14, -40), (0, -66))

    def draw(self, frame):
        for n, (x, y) in enumerate(self.AIMS):
            u = self.after(0.17 * n)
            bolt(frame, 1000 + n * 11, x, -100, y, u, 1.0 + 0.25 * (n == 2))
            if 0 <= u < 0.3:
                bolt(frame, 1040 + n * 11, x * 0.6, y, -4, u, 0.5)
                star(frame, x, y, 22 * (1 - u / 0.3), 7)
            pop(frame, x, y, u, 28, 46.0)
        grown = ease_out((self.t + 0.03) / 0.2)
        fade = 1 - clamp01((self.t - 0.86) / 0.24)
        flash = any(0 <= self.after(0.17 * n) < 0.07 for n in range(3))
        state = np.random.RandomState(1007)
        balls = []
        for k in range(15):
            x = -58 + 116 * k / 14
            balls.append((x * grown + 2 * math.sin(self.t * 4 + k), -104 - 9 * math.sin(math.pi * k / 14) * state.uniform(0.6, 1.3), state.uniform(10, 14) * grown * (0.7 + 0.45 * math.sin(math.pi * k / 14))))
        puffs(frame, balls, (4, 6, 7, 7) if flash else (3, 1, 2, 4), fade, GREY)
        if flash:
            frame.glow(0, -100, 64, 0.7)

    @staticmethod
    def particles():
        return join(*[spray(1011 + n, 20, x, -y, (70, 190), (0, 190), 0.18 + 0.17 * n, life=(0.2, 0.45)) for n, (x, y) in enumerate(ThunderheadHit.AIMS)])


class StormcatcherHit(Area):
    """Stormcatcher: due fulmini giganti colpiscono il boss, e la corrente torna al mostro lungo un arco."""

    SIZE = (200, 196)
    ORIGIN = (100, 184)
    BITE = 0.08
    SECONDS = 1.0
    BEATS = (0.2,)

    def draw(self, frame):
        for n, (x, y) in enumerate(((-9, -52), (10, -62))):
            u = self.after(0.2 * n)
            bolt(frame, 1020 + n * 13, x, -176, y, u, 1.7)
            bolt(frame, 1060 + n * 13, x, y, -2, u, 0.9)
            if 0 <= u < 0.3:
                star(frame, x, y, 32 * (1 - u / 0.3), 7)
                oval(frame, 0, -2, 20 + 180 * u, 4 + 30 * u, 3.0, 6, MAIN, 1 - u / 0.3)
            pop(frame, x, y, u, 34, 56.0)
        # Il ritorno: palle di corrente che corrono verso la batteria.
        for k in range(4):
            v = (self.t - 0.42 - 0.07 * k) / 0.24
            if 0 < v < 1:
                x, y = mix((0, CHEST), MUZZLE, v)
                y -= 34 * math.sin(v * math.pi)
                bx, by = mix((0, CHEST), MUZZLE, max(v - 0.22, 0))
                by -= 34 * math.sin(max(v - 0.22, 0) * math.pi)
                lightning(frame, 1090 + k + int(self.t * 20), bx, by, x, y, 3.0, 4, 1.6)
                star(frame, x, y, 9, 7)
                frame.disc(x, y, 3.4, 7)

    @staticmethod
    def particles():
        return join(spray(1031, 34, -9, 52, (70, 200), (0, 200), 0.08, life=(0.2, 0.45)), spray(1032, 34, 10, 62, (70, 200), (0, 200), 0.28, life=(0.2, 0.45)))


# ---------------------------------------------------------------------------
# Acqua
# ---------------------------------------------------------------------------

class DownpourHit(Area):
    """Downpour: pioggia a scrosci e due gocce enormi che si schiantano sulla testa del boss."""

    SIZE = (200, 196)
    ORIGIN = (100, 184)
    PREVIEW = "water"
    BITE = 0.18
    BEATS = (0.24,)

    def draw(self, frame):
        rain = clamp01(self.t / 0.08) * (1 - clamp01((self.t - 0.7) / 0.3))
        state = np.random.RandomState(1101)
        for _ in range(int(54 * rain)):
            x, late, size = state.uniform(-62, 66), state.uniform(0, 1), state.uniform(12, 24)
            v = (self.t * 3.2 + late) % 1
            y = -184 + 188 * v
            frame.line(x - 0.16 * y, y - size, x - 0.16 * (y + size), y, lambda s: 3 + int(s * 3), MAIN, 0.9)
            if v > 0.93:
                frame.disc(x, 2, 2.2, 7)
        for n, (x, y) in enumerate(((-12, -74), (6, -70))):
            u = self.after(0.24 * n)
            v = 1 + u / 0.18
            if 0 < v < 1:
                cy = -190 + (y + 190) * v ** 1.6
                r = 15.0
                for grow, step in ((1.5, 1), (0.0, 4), (-3.5, 5)):
                    frame.disc(x, cy - r, r + grow, step)
                    frame.tri(x - (r + grow) * 0.86, cy - r * 1.5, x + (r + grow) * 0.86, cy - r * 1.5, x, cy - r * 3.6 - grow * 2, step)
                frame.disc(x - 5, cy - r - 4, 4.0, 7)
            elif 0 <= u < 0.55:
                # Lo schianto: la corona d'acqua che si apre e ricade ai lati.
                left = 1 - u / 0.55
                rx, ry = 12 + 36 * ease_out(u / 0.25), 9 + 15 * ease_out(u / 0.2)
                cy = y + 8 + 120 * u * u
                dist = np.hypot((frame.px - x) / rx, (frame.py - cy) / ry)
                ripple = 1 + 0.12 * np.sin((frame.px - x) * 0.5 + self.t * 20)
                above = frame.py <= cy + 26 * clamp01(u / 0.3) * np.clip(np.abs(frame.px - x) / rx, 0, 1) ** 3
                shell = above & (np.abs(frame.px - x) <= rx) & ((dist <= 1) | (frame.py > cy)) & ((dist >= 1 - 0.5 * left * ripple) | (np.abs(frame.px - x) > rx * (1 - 0.3 * left)))
                show = min(1, left * 2.2)
                frame.fill(shell, 4, MAIN, show)
                frame.fill(shell & (dist >= 1 - 0.3 * left * ripple), 5, MAIN, show)
                frame.fill(shell & (dist >= 1 - 0.13 * left), 7, MAIN, show)
                scatter = np.random.RandomState(1105 + n)
                for k in range(16):
                    # Gli spruzzi che saltano via, ognuno con la sua coda.
                    turn, quick, r = scatter.uniform(-2.9, -0.24), scatter.uniform(110, 210), scatter.uniform(2.2, 4.2)
                    ax, ay = x + math.cos(turn) * quick * u, y + math.sin(turn) * quick * u * 0.7 + 260 * u * u
                    w = max(u - 0.045, 0)
                    bx, by = x + math.cos(turn) * quick * w, y + math.sin(turn) * quick * w * 0.7 + 260 * w * w
                    limbs(frame, [(bx, by, ax, ay, r * 0.6 * left + 0.4)], ((1.0, 3), (0.0, 5)), show)
                    frame.disc(ax, ay, r * left + 0.4, 7, MAIN, show)
                for k in range(9):
                    # L'acqua che gli scorre addosso, a rivoli di lunghezza diversa.
                    dx = -30 + 7.5 * k + scatter.uniform(-2, 2)
                    start = y + 6 + 0.012 * dx * dx
                    reach = start + scatter.uniform(34, 70) * ease_out(u / 0.32)
                    begin = start + (reach - start) * clamp01((u - 0.22) / 0.3)
                    r = scatter.uniform(1.8, 3.6) * min(1, left * 1.8)
                    limbs(frame, [(x + dx * 0.8, begin, x + dx, min(reach, 2), r)], ((1.0, 3), (0.0, 5), (-1.5, 7)), show)
                    frame.disc(x + dx, min(reach, 2), r + 1.0, 7, MAIN, show)
            pop(frame, x, y, u, 28, 46.0)

    @staticmethod
    def particles():
        return join(*[spray(1111 + n, 40, x, -y, (70, 190), (20, 190), 0.18 + 0.24 * n, steps=(5, 6, 7), size=(1, 2), life=(0.4, 0.8)) for n, (x, y) in enumerate(((-12, -74), (6, -70)))])


class MaelstromHit(Area):
    """Maelstrom: il gorgo si apre sotto il boss e si alza in un muro d'acqua che gira e si stringe su di lui."""

    SIZE = (220, 160)
    ORIGIN = (110, 142)
    PREVIEW = "water"
    SECONDS = 1.2
    BEATS = (0.2, 0.4)

    def draw(self, frame):
        t = self.t
        fade = 1 - clamp01((t - 0.95) / 0.22)
        wide = ease_out((t + 0.03) / 0.18)
        ellipse(frame, 0, 0, 84 * wide, 15 * wide, 3, fade)
        ellipse(frame, 0, 0, 76 * wide, 12 * wide, 2, fade)
        for n in range(4):
            coil(frame, 0, (80 - 14 * n) * wide, (14 - 2.4 * n) * wide, 9.0, t * 2.3 + n * 0.27, 0.62, fade, ((1.0, 4), (0.55, 6), (0.25, 7)), 0.0)
        rise = ease_out((t - 0.06) / 0.26) if t > 0.06 else 0
        climb = np.clip(-(frame.py - 2) / 108, 0, 1)
        hull = (62 - 34 * climb ** 0.8) * (1 - 0.14 * clamp01((t - 0.35) / 0.2)) + 2.5 * np.sin(climb * 20 - t * 14)
        body = (frame.py <= 4) & (climb <= rise) & (climb < 1) & (np.abs(frame.px) <= hull)
        frame.fill(body, 2, MAIN, fade * 0.62)
        frame.fill(body & (np.abs(frame.px) > hull - 3), 4, MAIN, fade)
        for n in range(9):
            level = n / 8
            if level > rise:
                break
            # Largo in basso, stretto in alto: il contrario di una tromba d'aria.
            rx = (62 - 34 * level ** 0.8) * (1 - 0.14 * clamp01((t - 0.35) / 0.2)) + 3 * math.sin(t * 12 + n)
            y = -7 - 12 * n
            coil(frame, y, rx, 9 - 3 * level, 30.0, t * 2.7 + n * 0.14, 0.8, fade, ((1.0, 2), (0.76, 4), (0.44, 5), (0.18, 7)), 0.05)
            turn = -(t * 2.7 + n * 0.14) * math.tau
            for k in range(3):
                a = -turn - k * 0.22
                if math.sin(a) > -0.2:
                    frame.disc(math.cos(a) * rx, y + math.sin(a) * 7, 4.2 - k, 7, MAIN, fade)
        for late in (0.0, 0.2, 0.4):
            pop(frame, 0, -20 - 90 * late, self.after(late), 22, 40.0)

    @staticmethod
    def particles():
        return join(*[spray(1121 + n, 26, 0, 10 + 34 * n, (90, 190), (30, 190), 0.12 + 0.2 * n, steps=(5, 6, 7), size=(1, 2), life=(0.35, 0.7)) for n in range(3)])


class RippleHit(Area):
    """Ripple: un anello d'acqua si alza a corona attorno al boss, si richiude e gli sbatte addosso."""

    PREVIEW = "water"
    BITE = 0.1
    SECONDS = 1.0
    BEATS = (0.26,)

    def draw(self, frame):
        t = self.t
        # Prima si apre, poi torna indietro stringendosi, piu' alto.
        out = ease_out(t / 0.18)
        back = clamp01((t - 0.2) / 0.16)
        rx = 16 + 58 * out - 48 * back ** 1.5
        high = (26 * math.sin(clamp01(t / 0.3) * math.pi * 0.6) + 66 * back) * (1 - clamp01((t - 0.42) / 0.34) ** 1.5)
        fade = 1 - clamp01((t - 0.72) / 0.24)
        ellipse(frame, 0, 0, rx + 7, (rx + 7) * 0.17, 3, fade)
        ellipse(frame, 0, 0, max(rx - 2, 1), max(rx - 2, 1) * 0.15, 1, fade * 0.6)
        x, y = frame.px, frame.py
        for depth, steps in ((-1, (1, 2, 3, 5)), (1, (3, 4, 5, 7))):
            # Il muro dietro il boss, piu' scuro, e quello davanti.
            round_ = np.sqrt(np.clip(1 - (x / max(rx, 1)) ** 2, 0, 1))
            foot = depth * round_ * rx * 0.17
            wave = 0.82 + 0.1 * np.sin(x * 0.21 + t * 13 + depth) + 0.08 * np.sin(x * 0.47 - t * 17)
            top = foot - high * wave * (0.55 if depth < 0 else 0.4 + 0.6 * back)
            if depth < 0:
                top = foot - high * wave
            wall = (np.abs(x) <= rx) & (y <= foot + 2) & (y >= top) & (high > 2)
            deep = y - top
            frame.fill(wall, steps[1], MAIN, fade)
            ribs = np.sin(x * 0.5 + 1.5 * np.sin(deep * 0.12 - t * 9))
            frame.fill(wall & (ribs > 0.45), steps[2], MAIN, fade)
            frame.fill(wall & (ribs < -0.8), steps[0], MAIN, fade)
            frame.fill(wall & (deep < 5), steps[2], MAIN, fade)
            frame.fill(wall & (deep < 2.6), steps[3], MAIN, fade)
            if high > 4:
                for k in range(12):
                    fx = rx * math.cos(math.pi * (k + 0.5) / 12)
                    column = int(round(fx + self.ORIGIN[0]))
                    line = (top[:, column] if top.ndim == 2 else top)[0]
                    frame.disc(fx, line - 1 - 3 * abs(math.sin(t * 15 + k * 1.7)), 2.0 + 1.6 * abs(math.sin(k * 2.1 + t * 8)), steps[3], MAIN, fade)
        pop(frame, 0, -14, self.after(), 22, 38.0)
        pop(frame, 0, CHEST, self.after(0.26), 30, 50.0)

    @staticmethod
    def particles():
        return join(spray(1131, 30, 0, 6, (80, 170), (50, 160), 0.1, steps=(5, 6, 7), size=(1, 2), life=(0.3, 0.6)), spray(1132, 46, 0, 50, (50, 160), (60, 230), 0.36, steps=(5, 6, 7), size=(1, 2), life=(0.4, 0.8)))


# ---------------------------------------------------------------------------
# Aria
# ---------------------------------------------------------------------------

class DustDevilHit(Shot):
    """Dust Devil: il mulinello parte piccolo dal mostro, cresce correndo e passa sopra al boss coi sassi che gli girano attorno."""

    SIZE = (210, 160)
    ORIGIN = (105, 146)
    PREVIEW = "water"
    SECONDS = 1.15
    BEATS = (0.16, 0.32)

    def draw(self, frame):
        t = self.t
        fade = 1 - clamp01((t - 0.86) / 0.26)
        v = self.flight()
        x0 = MUZZLE[0] * (1 - v) + 9 * math.sin(max(t - self.BITE, 0) * 9)
        size = 0.25 + 0.75 * v
        tall = 122 * size
        up = np.clip((4 - frame.py) / tall, 0, 1)
        middle = x0 + 10 * size * np.sin(up * 5 - t * 12) * up
        half = (6 + 50 * up ** 1.3) * size
        across = (frame.px - middle) / half
        inside = (frame.py <= 4) & (frame.py >= 4 - tall + 9 * size * (1 - np.sqrt(np.clip(1 - across ** 2, 0, 1))))
        # Un imbuto pieno di polvere, con le righe che salgono girando.
        frame.fill(inside & (np.abs(across) <= 1), 2, MAIN, fade * 0.55)
        rows = np.mod(up * 7.5 + 0.35 * across + 0.3 * across ** 2 - t * 4.2, 1.0)
        curve = np.clip(1 - np.abs(across), 0, 1) ** 0.4
        frame.fill(inside & (np.abs(across) <= 1) & (rows < 0.5 * curve), 4, MAIN, fade)
        frame.fill(inside & (np.abs(across) <= 1) & (rows < 0.27 * curve), 6, MAIN, fade)
        frame.fill(inside & (np.abs(across) <= 0.8) & (rows < 0.1 * curve), 7, MAIN, fade)
        state = np.random.RandomState(1141)
        for k in range(16):
            level, turn, quick, r = state.uniform(0.1, 0.95), state.uniform(0, math.tau), state.uniform(9, 13), state.uniform(2.5, 5.5)
            a = turn + t * quick
            if math.sin(a) < -0.3:
                continue
            wide = (12 + 56 * level ** 1.3) * size
            sx, sy = x0 + math.cos(a) * wide, 4 - tall * level + math.sin(a) * 6
            frame.disc(sx, sy, r * size + 1, 1, GREY, fade)
            frame.disc(sx, sy, r * size, 4, GREY, fade)
            frame.disc(sx - 1, sy - 1, r * size * 0.5, 6, GREY, fade)
        for late in (0.0, 0.16, 0.32):
            pop(frame, 14 - 90 * late, CHEST - 20 + 100 * late, self.after(late), 20, 34.0)

    @staticmethod
    def particles():
        return join(spray(1142, 30, 0, 6, (60, 170), (20, 130), 0.17, kind=GRIT, ramp=GREY, steps=(3, 4, 5), life=(0.4, 0.8)), spray(1143, 26, 0, 60, (80, 190), (0, 150), 0.4, kind=GRIT, ramp=GREY, steps=(4, 5, 6), life=(0.4, 0.7)))


class NeedlestormHit(Shot):
    """Needlestorm: una ventata porta sei aghi lunghi attorno al boss; restano sospesi un attimo e lo trafiggono uno alla volta."""

    SIZE = (210, 160)
    ORIGIN = (105, 146)
    PREVIEW = "water"
    BITE = 0.24
    SECONDS = 1.15
    BEATS = (0.09, 0.18, 0.27, 0.36, 0.45)
    ORDER = (0, 3, 1, 4, 2, 5)

    def draw(self, frame):
        t = self.t
        fade = self.shown()
        for n in range(6):
            turn = math.radians(-172 + 164 * n / 5)
            late = 0.09 * self.ORDER[n]
            aim = (4 * math.cos(turn), CHEST + 2 + 12 * math.sin(turn + n))
            hover = (aim[0] + math.cos(turn) * 62, aim[1] + math.sin(turn) * 54 + 1.5 * math.sin(t * 20 + n))
            u = self.after(late)
            if u < -0.04:
                # Dal mostro al suo posto nel ventaglio.
                v = ease_out(t / 0.15)
                x, y = mix(MUZZLE, hover, v)
                y -= 20 * math.sin(v * math.pi)
            else:
                x, y = mix(hover, aim, clamp01(1 + u / 0.04) ** 2)
            point = math.atan2(aim[1] - y, aim[0] - x) if u < -0.005 else turn + math.pi
            shiver = 0.1 * math.sin(u * 90) * math.exp(-u * 12) if u > 0 else 0
            lx, ly = local(frame, x, y, point + shiver)
            s = -lx / 50.0
            wide = 3.8 * np.clip(s / 0.5, 0, 1) * (1 - 0.35 * np.clip((s - 0.6) / 0.4, 0, 1))
            body = (s >= 0) & (s <= 1)
            frame.fill((s >= -0.03) & (s <= 1.03) & (np.abs(ly) <= wide + 1.4), 2, MAIN, fade)
            frame.fill(body & (np.abs(ly) <= wide), 5, MAIN, fade)
            frame.fill(body & (np.abs(ly + 0.6) <= wide * 0.5), 7, MAIN, fade)
            if -0.05 < u < 0.05:
                frame.line(*hover, *aim, 7, MAIN, 0.9)
            pop(frame, *aim, u, 20, 32.0)
        if t < 0.34:
            for k in range(3):
                oval(frame, 0, CHEST, 54 + 5 * k + 30 * t, 48 + 5 * k, 1.6, 5 - k, MAIN, 1 - t / 0.34)

    @staticmethod
    def particles():
        return join(*[spray(1151 + n, 9, 0, 52, (40, 130), (-40, 150), 0.24 + 0.09 * n, life=(0.2, 0.4)) for n in range(6)])


# ---------------------------------------------------------------------------
# Fuoco e corruzione
# ---------------------------------------------------------------------------

class WildfireHit(Area):
    """Wildfire: l'incendio corre a terra dai due lati, si alza in un muro di fiamme e il fumo copre la testa del boss."""

    SIZE = (220, 180)
    ORIGIN = (110, 166)
    SECONDS = 1.2
    BEATS = (0.2, 0.4)

    def draw(self, frame):
        t = self.t
        end = 1 - clamp01((t - 0.85) / 0.33) ** 1.4
        state = np.random.RandomState(1161)
        smoke = []
        for k in range(16):
            late, x, r = 0.2 + state.uniform(0, 0.55), state.uniform(-40, 40), state.uniform(6, 11)
            u = t - late
            if 0 < u < 0.42:
                smoke.append((x + 12 * u, -62 - 150 * u, r * math.sin(clamp01(u / 0.42) * math.pi) ** 0.5))
        puffs(frame, smoke, (0, 1, 2, 3), 0.9, GREY)
        for row, (y, high, wide) in enumerate(((-3, 1.0, 12), (4, 0.62, 10))):
            count = 13 if row == 0 else 15
            for k in range(count):
                x = -84 + 168 * k / (count - 1) + state.uniform(-3, 3)
                # Le fiamme arrivano dai bordi verso il centro.
                u = t - 0.13 * (1 - abs(x) / 84)
                near = math.exp(-(x / 38) ** 2)
                tall = (22 + 92 * near) * high * ease_out(u / 0.14) * end * (0.85 + 0.2 * math.sin(t * 27 + k * 2.3 + row)) if u > 0 else 0
                flame(frame, x, y, wide * (0.8 + 0.5 * near), tall, t, k * 1.9 + row)
        if 0 < self.after() < 0.35:
            frame.glow(0, -34, 72, 0.6 * (1 - self.after() / 0.35))
        pop(frame, 0, CHEST, self.after(), 24, 44.0)

    @staticmethod
    def particles():
        r = Rng(1162)
        out = Emitter()
        for _ in range(70):
            out.add(EMBER, (r.range(-80, 80), r.range(4, 50), 4), (r.range(-40, 40), r.range(80, 230), r.range(-30, 30)), r.range(0.4, 0.8), step=r.pick([5, 6, 7]), bounce=False, delay=0.1 + r.range(0, 0.6))
        return out


class BlightHit(Area):
    """Blight: dal marciume escono mani nere che afferrano il boss per le gambe, i fianchi e il petto."""

    SECONDS = 1.2
    BEATS = (0.12, 0.26)
    HANDS = ((-50, -20, -30, 0.0, 1.0), (50, 20, -36, 0.05, 1.0), (-34, -15, -68, 0.12, 1.1), (36, 16, -74, 0.18, 1.1), (6, 2, -46, 0.26, 1.2))

    def draw(self, frame):
        t, fade = self.t, self.shown()
        wide = ease_out((t + 0.03) / 0.16)
        for grow, step in ((0, 4), (-3, 1)):
            for x, r in ((0, 46), (-40, 24), (42, 26), (-20, 32), (24, 30)):
                ellipse(frame, x * wide, 2, (r + grow) * wide, (r * 0.22 + grow * 0.5) * wide, step, fade)
        state = np.random.RandomState(1171)
        for _ in range(12):
            x, late, r = state.uniform(-60, 60), state.uniform(0, 0.8), state.uniform(3, 6)
            u = t - late
            if 0 < u < 0.22:
                frame.disc(x, -r * 0.4, r * ease_out(u / 0.16), 5, MAIN, fade)
                frame.disc(x, -r * 0.4, r * ease_out(u / 0.16) - 1.4, 2, MAIN, fade)
        for n, (root, x, y, late, size) in enumerate(self.HANDS):
            u = self.after(late)
            come = ease_out((u + 0.1) / 0.12) if u > -0.1 else 0
            if come <= 0:
                continue
            grip = clamp01(u / 0.05)
            tug = 2.5 * math.sin(t * 24 + n) * (u > 0.05)
            side = 1 if root < 0 else -1
            wrist = (root + (x - side * 7 - root) * come, 2 + (y + 9 - 2) * come + tug)
            elbow = ((root + wrist[0]) / 2 - side * 8 * come, wrist[1] * 0.45)
            parts = [(root, 4, *elbow, 4.4 * size), (*elbow, *wrist, 3.2 * size), (*wrist, wrist[0] + side * 4, wrist[1] - 4, 5.4 * size)]
            palm = (wrist[0] + side * 4, wrist[1] - 5)
            for k in range(4):
                # Le dita: aperte mentre arriva, ad artiglio quando stringe.
                spread = -1.95 + 0.62 * k if side > 0 else math.pi + 1.95 - 0.62 * k
                bend = side * (0.3 + 1.0 * grip)
                k1 = (palm[0] + math.cos(spread) * 10 * size, palm[1] + math.sin(spread) * 10 * size)
                k2 = (k1[0] + math.cos(spread + bend) * 10 * size, k1[1] + math.sin(spread + bend) * 10 * size)
                parts += [(*palm, *k1, 2.2 * size), (*k1, *k2, 1.5 * size)]
            limbs(frame, parts, ((1.4, 5), (0.0, 0), (-2.0, 1)), fade)
            pop(frame, x, y, u, 15, 26.0)

    @staticmethod
    def particles():
        return join(*[spray(1181 + n, 8, x, -y, (30, 110), (0, 130), 0.12 + late, kind=EMBER, steps=(4, 5, 6), life=(0.3, 0.6)) for n, (_r, x, y, late, _s) in enumerate(BlightHit.HANDS)])


# ---------------------------------------------------------------------------
# Natura
# ---------------------------------------------------------------------------

class BrambleHit(Area):
    """Bramble Patch: rami di rovo grossi come braccia escono da terra, si incrociano sul boss e stringono le spine."""

    PREVIEW = "nature"
    SECONDS = 1.2
    BEATS = (0.14, 0.32)
    VINES = ((-52, 40, 66, 0.0), (54, -36, 78, 0.04), (-34, 50, 40, 0.09), (36, -48, 48, 0.13), (-60, 22, 92, 0.18), (58, -14, 98, 0.22))

    def draw(self, frame):
        t, fade = self.t, self.shown()
        tight = clamp01((self.after() - 0.3) / 0.06)
        for n, (x0, x1, high, late) in enumerate(self.VINES):
            grown = ease_out((t - late) / 0.22) if t > late else 0
            if grown <= 0:
                continue
            points = []
            for k in range(int(26 * grown) + 1):
                s = k / 26
                squeeze = 1 - 0.13 * tight
                points.append(((x0 + (x1 - x0) * s ** 0.85) * squeeze + 3 * math.sin(s * 9 + n), 4 - high * math.sin(min(s * 0.62, 1) * math.pi) ** 0.9 + 3 * math.sin(s * 14 + n * 2)))
            if len(points) < 3:
                continue
            size = 5.4 if n < 4 else 4.4
            for k in range(1, len(points) - 1, 2):
                # Le spine, una per parte.
                (ax, ay), (bx, by) = points[k - 1], points[k + 1]
                length = max(math.hypot(bx - ax, by - ay), 0.1)
                way = 1 if (k // 2) % 2 else -1
                nx, ny = -(by - ay) / length * way, (bx - ax) / length * way
                cx, cy = points[k]
                r = size * (1 - 0.6 * k / 26)
                frame.tri(cx - ny * 4, cy + nx * 4, cx + ny * 4, cy - nx * 4, cx + nx * (r + 9), cy + ny * (r + 9), 1, MAIN, fade)
                frame.tri(cx - ny * 2.6, cy + nx * 2.6, cx + ny * 2.6, cy - nx * 2.6, cx + nx * (r + 7), cy + ny * (r + 7), 7, MAIN, fade)
            limbs(frame, chain(points, size, size * 0.4), ((1.5, 1), (0.0, 3), (-1.8, 4), (-3.4, 6)), fade)
        for late, y in ((0.0, -30), (0.14, -60), (0.32, CHEST)):
            pop(frame, 0, y, self.after(late), 22, 38.0)

    @staticmethod
    def particles():
        return join(spray(1191, 26, 0, 8, (40, 140), (50, 190), 0.12, kind=GRIT, steps=(3, 4, 5), life=(0.4, 0.7)), spray(1192, 30, 0, 54, (50, 140), (0, 160), 0.44, steps=(5, 6, 7), life=(0.3, 0.6)))


class FairyRingHit(Area):
    """Fairy Ring: funghi giganti spuntano a cerchio attorno al boss e gli soffiano addosso colonne di spore."""

    PREVIEW = "nature"
    SECONDS = 1.25
    BEATS = (0.2, 0.42)
    CAPS = ((-60, -2, 32, 0.0), (-36, 5, 44, 0.05), (-11, 8, 27, 0.1), (15, 8, 34, 0.14), (40, 5, 48, 0.08), (62, -2, 30, 0.03))

    def draw(self, frame):
        t, fade = self.t, self.shown()
        state = np.random.RandomState(1201)
        glow = []
        for k in range(44):
            x, late, r, quick = state.uniform(-44, 44), 0.14 + state.uniform(0, 0.6), state.uniform(3.0, 7.0), state.uniform(120, 190)
            u = t - late
            if 0 < u < 0.55:
                glow.append((x * (1 - 0.5 * u) + 5 * math.sin(u * 14 + k), -22 - quick * u, r * math.sin(clamp01(u / 0.55) * math.pi) ** 0.5))
        puffs(frame, glow, (4, 5, 6, 7), fade)
        for x, y, high, late in self.CAPS:
            u = t - late
            if u < 0:
                continue
            # Spunta, si schiaccia e torna dritto, soffiando.
            up = ease_out(u / 0.12) * (1 + 0.2 * math.sin(u * 26) * math.exp(-u * 7))
            puff = max(math.sin((u - 0.1) * 15), 0) * (u < 0.7)
            tall, wide = high * up * (1 - 0.1 * puff), high * 0.52 * up * (1 + 0.14 * puff)
            lean = x * 0.05
            limbs(frame, [(x, y, x + lean, y - tall * 0.7, high * 0.13)], ((1.4, 2), (0.0, 6), (-2.2, 7)), fade)
            cx, cy = x + lean, y - tall * 0.62
            above = frame.py <= cy + 1.5
            dist = np.hypot((frame.px - cx) / max(wide, 0.1), (frame.py - cy) / max(tall * 0.46, 0.1))
            edge = 1.5 / max(wide, 1)
            frame.fill(above & (dist <= 1 + edge), 1, MAIN, fade)
            frame.fill(above & (dist <= 1), 3, MAIN, fade)
            frame.fill(above & (np.hypot((frame.px - cx + wide * 0.2) / max(wide, 0.1), (frame.py - cy) / max(tall * 0.46, 0.1)) <= 0.74), 4, MAIN, fade)
            for sx, sy, r in ((-0.45, -0.3, 0.17), (0.08, -0.62, 0.2), (0.5, -0.26, 0.15), (-0.05, -0.2, 0.12)):
                frame.disc(cx + sx * wide, cy + sy * tall * 0.46, r * wide, 7, MAIN, fade)
        for late, y in ((0.0, -20), (0.2, -44), (0.42, -72)):
            pop(frame, 0, y, self.after(late), 18, 38.0)

    @staticmethod
    def particles():
        r = Rng(1202)
        out = Emitter()
        for _ in range(54):
            out.add(EMBER, (r.range(-46, 46), r.range(16, 44), 4), (r.range(-20, 20), r.range(60, 170), r.range(-20, 20)), r.range(0.5, 0.9), step=r.pick([6, 7]), bounce=False, delay=0.15 + r.range(0, 0.55))
        return out


class UnfurlHit(Shot):
    """Unfurl: felci enormi arrotolate spuntano attorno al boss, si srotolano di colpo e gli strappano via i rovi."""

    SIZE = (220, 170)
    ORIGIN = (110, 154)
    PREVIEW = "nature"
    BITE = 0.26
    SECONDS = 1.15
    BEATS = (0.1,)
    FRONDS = ((-14, 104, -1, 0.0), (16, 110, 1, 0.03), (-26, 82, -1, 0.06), (28, 86, 1, 0.08), (0, 92, 1, 0.1))

    def draw(self, frame):
        t, fade = self.t, self.shown()
        for x0, high, way, late in self.FRONDS:
            grown = ease_out(t / 0.18)
            u = self.after(late)
            curl = 1 - ease_out((u + 0.05) / 0.12) if u > -0.05 else 1.0
            whip = 0.25 * math.sin(max(u - 0.05, 0) * 22) * math.exp(-max(u, 0) * 6)
            points, head = [(x0, 4.0)], 0.05 * way
            count = 34
            pace = high * 1.25 / count * grown
            for k in range(count):
                s = k / count
                head += way * (0.055 * (1 - curl) * (0.4 + s) + curl * 0.62 * max(s - 0.42, 0) ** 0.75 + whip * 0.05)
                points.append((points[-1][0] + math.sin(head) * pace, points[-1][1] - math.cos(head) * pace))
            size = 4.6
            opened = 1 - curl
            for k in range(6, count, 2):
                (ax, ay), (bx, by) = points[k - 1], points[k + 1]
                length = max(math.hypot(bx - ax, by - ay), 0.1)
                dx, dy = (bx - ax) / length, (by - ay) / length
                leaf = 21 * math.sin(math.pi * clamp01((k / count - 0.1) / 0.95)) ** 0.7 * (0.12 + 0.88 * opened) * grown
                for side in (-1, 1):
                    tip = (points[k][0] + (-dy * side + dx * 0.55) * leaf, points[k][1] + (dx * side + dy * 0.55) * leaf)
                    limbs(frame, [(*points[k], *mix(points[k], tip, 0.6), 2.4), (*mix(points[k], tip, 0.6), *tip, 1.3)], ((1.1, 1), (0.0, 4 if side > 0 else 5)), fade)
            limbs(frame, chain(points, size * grown, 1.6), ((1.4, 1), (0.0, 5), (-1.8, 7)), fade)
        u = self.after()
        if 0 < u < 0.5:
            state = np.random.RandomState(1211)
            for _ in range(14):
                # I pezzi di rovo strappati che volano via.
                turn, quick, spin = state.uniform(-math.pi, 0), state.uniform(110, 230), state.uniform(-14, 14)
                x, y = math.cos(turn) * quick * u, CHEST + 14 + math.sin(turn) * quick * u * 0.8 + 170 * u * u
                a = spin * u + turn
                c, s = math.cos(a) * 7, math.sin(a) * 7
                limbs(frame, [(x - c, y - s, x + c, y + s, 1.8)], ((1.0, 1), (0.0, 3)), 1 - clamp01((u - 0.3) / 0.2))
                frame.tri(x - s * 0.3, y + c * 0.3, x + s * 0.3, y - c * 0.3, x - s, y + c, 7, MAIN, 1 - clamp01((u - 0.3) / 0.2))
        pop(frame, 0, CHEST, u, 32, 54.0)
        if 0 < u < 0.3:
            oval(frame, 0, CHEST, 16 + 230 * u, 20 + 200 * u, 4 * (1 - u / 0.3) + 0.6, 6, MAIN, 1 - u / 0.3)

    @staticmethod
    def particles():
        return join(spray(1212, 20, 0, 6, (40, 120), (40, 150), 0.05, kind=GRIT, steps=(3, 4), life=(0.3, 0.6)), spray(1213, 46, 0, 54, (70, 190), (-20, 200), 0.26, steps=(5, 6, 7), size=(1, 2), life=(0.35, 0.7)))


class SproutHit(BroodHit):
    """Sproutlings: uno sciame di germogli carnivori salta su da terra e morde il boss dappertutto, dai piedi alla testa."""

    PREVIEW = "nature"
    COUNT = 40

    def draw(self, frame):
        for x, y, late, turn, size, side in self.bites():
            u = self.after(late)
            size *= 0.92
            if u < -0.12 or u > 0.32:
                continue
            come = clamp01(1 + u / 0.12)
            if come < 1:
                # Salta da terra ad arco, col gambo che gli sventola dietro.
                root = (x + 40 * math.cos(side), 2)
                cx, cy = mix(root, (x, y), come)
                cy -= 26 * math.sin(come * math.pi)
                tail = mix(root, (x, y), max(come - 0.3, 0))
                tail = (tail[0], tail[1] - 26 * math.sin(max(come - 0.3, 0) * math.pi))
            else:
                cx, cy = x + 1.6 * math.sin(u * 90) * (u < 0.14), y
                tail = (cx + 13 * math.cos(side), cy + 13 + 4 * math.sin(u * 40))
            fade = 1 - clamp01((u - 0.18) / 0.13)
            limbs(frame, [(*tail, cx, cy, size * 0.17)], ((1.2, 1), (0.0, 4)), fade)
            gape = (1 - clamp01((u + 0.03) / 0.045)) * size * 0.6
            lx, ly = local(frame, cx, cy, turn)
            for way in (-1, 1):
                # Le due foglioline in cima, come orecchie.
                hx, hy = lx - way * size * 0.55, ly + gape + size * 0.95
                a = way * 0.7
                ex, ey = hx * math.cos(a) + hy * math.sin(a), hy * math.cos(a) - hx * math.sin(a)
                for grow, step in ((1.3, 1), (0.0, 5), (-size * 0.13, 7)):
                    frame.fill(np.hypot(ex / (size * 0.27 + grow), ey / (size * 0.52 + grow)) <= 1, step, MAIN, fade)
            across = np.clip(lx / size, -1, 1)
            inside = np.abs(lx) <= size
            for way in (-1, 1):
                far = ly * way - gape - size * 0.3 * (1 - across ** 2)
                band = size * 0.5 * np.sqrt(1 - across ** 2) + 0.8
                frame.fill(inside & (far >= -1.0) & (far <= band + 1.4), 1, MAIN, fade)
                frame.fill(inside & (far >= 0.0) & (far <= band), 4 if way > 0 else 5, MAIN, fade)
                saw = np.abs(np.mod(lx / (size * 0.44) + (0.5 if way > 0 else 0), 1.0) * 2 - 1)
                fang = far + size * 0.5 * saw * np.sqrt(1 - across ** 2)
                frame.fill(inside & (far < 0.0) & (fang >= 0.0), 7, GREY, fade)
            pop(frame, x, y, u, 9, 16.0, 0.08)

    @staticmethod
    def particles():
        return join(*[spray(1300 + k, 3, x, -y, (30, 110), (0, 130), 0.12 + late, steps=(5, 6, 7), life=(0.25, 0.5)) for k, (x, y, late, _turn, _size, _side) in enumerate(SproutHit.bites())])


AREA_HITS = {
    "earth/sinkhole": ("sinkhole_hit", SinkholeHit, "PRESS"),
    "earth/tremor": ("tremor_hit", TremorHit, "TRIP"),
    "earth/crystal_shower": ("crystal_hit", CrystalHit, "PRESS"),
    "lightning/static_pulse": ("pulse_hit", PulseHit, "SHOCK"),
    "lightning/thunderhead": ("thunderhead_hit", ThunderheadHit, "SHOCK"),
    "signatures/stormcatcher": ("stormcatcher_hit", StormcatcherHit, "SHOCK"),
    "water/downpour": ("downpour_hit", DownpourHit, "PRESS"),
    "signatures/maelstrom": ("maelstrom_hit", MaelstromHit, "TWIST"),
    "water/ripple": ("ripple_hit", RippleHit, "SQUEEZE"),
    "air/dust_devil": ("dust_devil_hit", DustDevilHit, "TWIST"),
    "air/needlestorm": ("needlestorm_hit", NeedlestormHit, "SHOCK"),
    "fire/wildfire": ("wildfire_hit", WildfireHit, "SHOCK"),
    "corruption/blight": ("blight_hit", BlightHit, "PRESS"),
    "nature/bramble_patch": ("bramble_hit", BrambleHit, "SQUEEZE"),
    "nature/fairy_ring": ("fairy_ring_hit", FairyRingHit, "TWIST"),
    "signatures/unfurl": ("unfurl_hit", UnfurlHit, "SQUEEZE"),
    "nature/sproutlings": ("sprout_hit", SproutHit, "SHOCK"),
}
