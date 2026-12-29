"""I disegni dell'elefante d'argilla, del pesce palla, dell'upupa e della formica corazzata (tools/line_data.py), e di Pinpoint, per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, join, oval, pop, spray
from vfx_group_four import dashes, stroke, swirl
from vfx_line_volumes import burst, dust_ring, grit_up, part
from vfx_lines import Effect, capsule, star
from vfx_moves import ground_lines
from vfx_volume import Emitter, around


# ---------------------------------------------------------------------------
# Pezzi
# ---------------------------------------------------------------------------

def footprint(frame, x, y, size, step, alpha=1.0, squash=GROUND, rim=6, nail=0.22):
    """L'impronta di un elefante: il cuscinetto grande e tondo, e davanti quattro unghie. rim = il gradino dell'orlo sollevato."""
    frame.disc(x, y, size, rim, MAIN, alpha, squash)
    frame.disc(x, y + size * 0.05, size * 0.86, step, MAIN, alpha, squash)
    for n in range(4):
        a = -math.pi / 2 + (n - 1.5) * 0.5
        px, py = x + math.cos(a) * size * (0.86 + nail), y + math.sin(a) * size * (0.86 + nail) * squash
        frame.disc(px, py, size * nail, rim, MAIN, alpha, squash)
        frame.disc(px, py + size * 0.05, size * nail * 0.6, step, MAIN, alpha, squash)


def spike(frame, x, y, a, long, wide, alpha=1.0, hot=0, squash=1.0):
    """Un aculeo del pesce palla: base larga e scura, punta sottile e chiara."""
    ca, sa = math.cos(a), math.sin(a) * squash
    nx, ny = -math.sin(a) * wide, math.cos(a) * wide * squash
    tip = (x + ca * long, y + sa * long)
    frame.tri(x + nx, y + ny, x - nx, y - ny, *tip, 1, MAIN, alpha)
    frame.tri(x + nx * 0.7, y + ny * 0.7, x - nx * 0.3, y - ny * 0.3, x + ca * long * 0.94, y + sa * long * 0.94, 4 + hot, MAIN, alpha)
    capsule(frame, x + ca * long * 0.6, y + sa * long * 0.6, *tip, max(wide * 0.18, 0.45), 7, MAIN, alpha)


def tuft(frame, x, y, size, open_, phase, alpha=1.0, count=7):
    """La cresta dell'upupa in fiamme: penne di fuoco a ventaglio, con la punta scura come le sue. open_ = 0-1."""
    if open_ <= 0.02:
        return
    for n in sorted(range(count), key=lambda k: -abs(k - (count - 1) / 2)):
        off = n / (count - 1) - 0.5
        a = -math.pi / 2 + off * 2.3 * open_
        long = size * (1.0 - 0.9 * off * off) * (0.4 + 0.6 * open_) * (0.86 + 0.14 * (n % 2)) * (1.0 + 0.1 * math.sin(phase * math.tau * 1.3 + n * 2.1))
        blaze(frame, x, y, a, long, size * 0.15, phase, n, alpha)


def blaze(frame, x, y, a, long, half, phase, seed=0, alpha=1.0):
    """Una lingua di fuoco che va in una direzione: larga in basso, a punta, serpeggia, chiara solo alla radice; dalla punta si stacca un pezzetto scuro."""
    points = []
    for k in range(10):
        v = k / 9
        off = half * 1.5 * math.sin(v * 5.2 - phase * math.tau * 1.6 + seed * 1.9) * v
        points.append((x + math.cos(a) * long * v - math.sin(a) * off, y + math.sin(a) * long * v + math.cos(a) * off))
    for wide, step, upto in ((1.0, 2, 9), (0.74, 4, 7), (0.46, 6, 5), (0.24, 7, 3)):
        for k in range(upto):
            v = k / upto
            capsule(frame, *points[k], *points[k + 1], max(half * wide * (0.62 + 1.5 * v * (1.0 - v)) * (1.0 - v ** 2.2 * 0.9), 0.45), step, MAIN, alpha)
    tip = points[-1]
    far = half * (0.9 + 0.7 * math.sin(phase * math.tau + seed))
    frame.disc(tip[0] + math.cos(a) * far, tip[1] + math.sin(a) * far, max(half * 0.26, 0.6), 1, MAIN, alpha)


def bloom(frame, x, y, size, open_, turn=0.0, alpha=1.0, squash=1.0, petals=11):
    """Il girasole dell'upupa: due giri di petali a punta e il cuore scuro coi semi. open_ = 0-1."""
    if open_ <= 0.02:
        return
    for ring, (far, step) in enumerate(((1.0, 4), (0.78, 6))):
        for n in range(petals):
            a = turn + math.tau * (n + 0.5 * ring) / petals
            long = size * far * (0.4 + 0.6 * open_)
            wide = size * 0.17 * open_ + 0.4
            mid = long * 0.62
            cx, cy = x + math.cos(a) * mid, y + math.sin(a) * mid * squash
            nx, ny = -math.sin(a) * wide, math.cos(a) * wide * squash
            tip = (x + math.cos(a) * long, y + math.sin(a) * long * squash)
            root = (x + math.cos(a) * size * 0.2, y + math.sin(a) * size * 0.2 * squash)
            frame.tri(cx + nx * 1.35, cy + ny * 1.35, cx - nx * 1.35, cy - ny * 1.35, *tip, 1, MAIN, alpha)
            frame.tri(cx + nx, cy + ny, cx - nx, cy - ny, *tip, step, MAIN, alpha)
            frame.tri(cx + nx, cy + ny, cx - nx, cy - ny, *root, step, MAIN, alpha)
            frame.line(*root, x + math.cos(a) * long * 0.7, y + math.sin(a) * long * 0.7 * squash, step + 1, MAIN, alpha)
    frame.disc(x, y, size * 0.34, 1, MAIN, alpha, squash)
    for n in range(9):
        a, r = n * 2.4, size * 0.09 * math.sqrt(n)
        frame.disc(x + math.cos(a) * r, y + math.sin(a) * r * squash, max(size * 0.045, 0.5), 6 if n % 2 else 3, MAIN, alpha, squash)


def ant(frame, x, y, size, a, beat, alpha=1.0, squash=1.0):
    """Una formichina vista dall'alto, girata di a: tre palline, sei zampe che si danno il cambio, due antenne."""
    ca, sa = math.cos(a), math.sin(a)

    def put(u, v):
        return x + (u * ca - v * sa) * size, y + (u * sa + v * ca) * size * squash

    thin = max(size * 0.09, 0.45)
    for n in range(3):
        for side in (-1, 1):
            swing = 0.3 * math.sin(beat * math.tau + (n + (side > 0)) * math.pi)
            capsule(frame, *put(0.3 - 0.35 * n, side * 0.15), *put(0.42 - 0.5 * n + swing, side * 0.95), thin, 2, MAIN, alpha)
    for side in (-1, 1):
        capsule(frame, *put(0.9, side * 0.15), *put(1.55, side * 0.5), thin, 2, MAIN, alpha)
    for u, r, step in ((-0.95, 0.56, 4), (-0.1, 0.36, 5), (0.75, 0.42, 6)):
        frame.disc(*put(u, 0), r * size + 0.5, 1, MAIN, alpha, squash)
        frame.disc(*put(u, 0), r * size, step, MAIN, alpha, squash)
    frame.disc(*put(-1.05, -0.12), 0.2 * size, 6, MAIN, alpha, squash)


def pincer(frame, x, y, size, way, open_, alpha=1.0, hot=0, facing=1.0):
    """Una tenaglia della formica: una falce grossa che parte da (x, y), curva e rientra, coi denti all'interno. way = -1 sopra, 1 sotto; open_ = di quanto è aperta (radianti)."""
    ca, sa = math.cos(open_ * way), math.sin(open_ * way)

    def put(u, v):
        # u in avanti, v dalla parte di fuori.
        px, py = u * size, v * size * way
        return x + (px * ca - py * sa) * facing, y + px * sa + py * ca

    spine = [put(k / 14, 0.3 * math.sin(math.pi * (k / 14) ** 0.8) - 0.03 * (k / 14)) for k in range(15)]
    for wide, step in ((1.0, 1), (0.74, 3 + hot), (0.3, 5 + hot)):
        for k, ((x0, y0), (x1, y1)) in enumerate(zip(spine, spine[1:])):
            v = k / 14
            capsule(frame, x0, y0, x1, y1, max(size * 0.15 * (1.0 - v ** 1.5 * 0.9) * wide, 0.45), step, MAIN, alpha)
    for k in range(5):
        u = 0.34 + 0.13 * k
        rise = 0.3 * math.sin(math.pi * u ** 0.8) - 0.03 * u - 0.1 * (1.0 - u)
        frame.tri(*put(u - 0.05, rise), *put(u + 0.05, rise), *put(u + 0.03, rise - 0.14), 6 + min(hot, 1), MAIN, alpha)


def puff(frame, x, y, size, alpha=1.0, seed=0, ramp=MAIN, steps=(2, 4, 6)):
    """Una nuvoletta di vapore a palle."""
    for grow, off, step in ((1.0, 0.0, steps[0]), (0.78, 0.1, steps[1]), (0.4, 0.28, steps[2])):
        for n in range(5):
            a = math.tau * n / 5 + seed
            frame.disc(x + math.cos(a) * size * 0.5 - off * size * 0.5, y + math.sin(a) * size * 0.36 - off * size * 0.6, size * 0.55 * grow, step, ramp, alpha)


def beak(frame, tip_x, tip_y, a, long, wide, alpha=1.0, curve=0.3):
    """Un becco lungo e un po' curvo visto di fianco; la punta è in (tip_x, tip_y) e a dice da dove viene."""
    points = []
    for k in range(10):
        v = k / 9
        bend = curve * v * v
        points.append((tip_x + math.cos(a - bend) * long * v, tip_y + math.sin(a - bend) * long * v))
    for grow, step in ((1.0, 1), (0.7, 4), (0.28, 7)):
        for k, ((x0, y0), (x1, y1)) in enumerate(zip(points, points[1:])):
            capsule(frame, x0, y0, x1, y1, max(wide * (0.12 + 0.88 * (k / 9)) * grow, 0.45), step, MAIN, alpha)


# ---------------------------------------------------------------------------
# L'elefante nella partita
# ---------------------------------------------------------------------------

class MudSplat(Effect):
    """Palla di fango: si spiaccica: una frittella coi bordi a gocce, schizzi che saltano e la macchia che resta un attimo."""

    RADIUS = 1.3
    SIZE = (68, 60)
    ORIGIN = (34, 42)
    SECONDS = 0.48
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        u = ease_out(clamp01(t / 0.16))
        gone = clamp01((t - 0.28) / 0.2)
        for n in range(9):
            a = math.tau * n / 9 + 0.3 * math.sin(n * 2.7)
            far = (9 + 7 * abs(math.sin(n * 1.9))) * u
            frame.disc(math.cos(a) * far, math.sin(a) * far * GROUND, (4.6 - 1.6 * (n % 3)) * (1.0 - 0.4 * gone), 2, MAIN, 1.0 - gone, GROUND)
        frame.disc(0, 0, 11 * u, 2, MAIN, 1.0 - gone, GROUND)
        frame.disc(-1, -1, 8 * u, 4, MAIN, 1.0 - gone, GROUND)
        if t < 0.3:
            v = t / 0.3
            for n in range(7):
                a = -math.pi * (0.08 + 0.84 * n / 6)
                far = 20 * ease_out(v)
                x, y = math.cos(a) * far, -4 + math.sin(a) * far * 0.9 + 17 * v * v
                stroke(frame, [(math.cos(a) * far * 0.35, -3 + math.sin(a) * far * 0.3), (x, y)], 3.6 * (1.0 - v * 0.7), ((1.0, 1), (0.62, 4), (0.26, 6)), 1.0 - v * v)
        if t < 0.07:
            frame.disc(0, -7, 8 * (1.0 - t / 0.07) + 2, 6)


class MudSplat3D:
    """Palla di fango: gli schizzi in piedi, la frittella a terra, gocce pesanti."""

    RADIUS = MudSplat.RADIUS
    GROUND = "mud_splat3d_ground"
    BODY = "mud_splat3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        grit_up(out, Rng(4001), 12, 5, (50, 130), (0.3, 0.55))
        return out


class ClayCast(Effect):
    """Clay Cast: una palla d'argilla si schiaccia e ci resta stampata l'impronta di un elefante, con l'orlo alzato; poi l'argilla si secca e si crepa."""

    RADIUS = 2.4
    SIZE = (100, 84)
    ORIGIN = (50, 54)
    SECONDS = 0.95
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        u = ease_out(clamp01(t / 0.18))
        gone = clamp01((t - 0.68) / 0.27)
        dashes(frame, reach, 14, 4, u * (1.0 - gone))
        footprint(frame, 0, 3, 17 * u, 1 if t < 0.4 else 2, 1.0 - gone)
        if t > 0.36:
            dry = clamp01((t - 0.36) / 0.14)
            lines = []
            for n in range(7):
                a = math.tau * n / 7 + 0.4
                lines.append((math.cos(a) * 3, 4 + math.sin(a) * 3, math.cos(a + 0.2) * 15 * dry, 4 + math.sin(a + 0.2) * 15 * dry, 5))
            ground_lines(frame, lines, MAIN, 1.0 - gone)
        # L'orlo d'argilla che schizza su tutto attorno.
        v = clamp01(t / 0.34)
        if v < 1.0:
            for n in range(13):
                a = math.tau * n / 13
                far = 14 + 16 * ease_out(v)
                x, y = math.cos(a) * far, math.sin(a) * far * GROUND
                tall = (5 + 3 * (n % 3)) * math.sin(math.pi * v)
                stroke(frame, [(x * 0.8, y * 0.8), (x * 0.96, y - tall * 0.8), (x * 1.06, y - tall * 0.7)], 2.6 * (1.0 - 0.5 * v), ((1.0, 1), (0.64, 4), (0.26, 6)), 1.0 - v ** 3, 0.5)
        if t < 0.06:
            frame.disc(0, -9, 11, 5)


class ClayCast3D:
    """Clay Cast: l'orlo in piedi, l'impronta a terra, polvere e pezzetti."""

    RADIUS = ClayCast.RADIUS
    GROUND = "clay_cast3d_ground"
    BODY = "clay_cast3d_body"

    @staticmethod
    def particles():
        r = Rng(4011)
        out = Emitter()
        dust_ring(out, r, 14, 12, (40, 90), (0.35, 0.6), (3, 4))
        grit_up(out, r, 14, 10, (60, 150), (0.35, 0.65))
        return out


class MemoryLane(Effect):
    """Memory Lane: un'impronta piena d'acqua si illumina e ne sale una colonna, che in cima si apre a petali d'onda e ricade."""

    RADIUS = 1.2
    SIZE = (64, 92)
    ORIGIN = (32, 74)
    SECONDS = 0.72
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        full = ease_out(clamp01(t / 0.1))
        up = ease_out(clamp01((t - 0.06) / 0.16))
        fall = clamp01((t - 0.34) / 0.3)
        gone = clamp01((t - 0.5) / 0.22)
        footprint(frame, 0, 1, 12 * full, 4, 1.0 - gone, GROUND, 7)
        k = clamp01((t - 0.1) / 0.4)
        frame.ring(0, 0, 8 + 11 * ease_out(k), 2.2 * (1.0 - k) + 0.5, 6, MAIN, 1.0 - k)
        tall = 30 * up * (1.0 - fall ** 2)
        if tall > 3:
            for wide, step in ((1.0, 2), (0.7, 4), (0.32, 7)):
                for n in range(10):
                    v = n / 9
                    half = (5.6 - 1.9 * math.sin(math.pi * v * 0.85) + 1.0 * math.sin(v * 9 - t * 30)) * (1.0 - 0.4 * fall)
                    capsule(frame, 0, -tall * v, 0, -tall * min(v + 0.12, 1.0), max(half * wide, 0.5), step, MAIN, 1.0 - gone)
            swell = 1.0 - 0.5 * fall
            for grow, step in ((1.0, 2), (0.72, 5), (0.36, 7)):
                for n in range(7):
                    a = math.tau * n / 7 + t * 5
                    frame.disc(math.cos(a) * 6.5 * swell, -tall + math.sin(a) * 3.6 * swell, 4.6 * grow * swell, step, MAIN, 1.0 - gone)
            for n in range(8):
                v = (t - 0.18 - 0.03 * (n % 3)) / 0.36
                if 0.0 < v < 1.0:
                    side = 1 if n % 2 else -1
                    px, py = side * (7 + 2.2 * n * v), -30 + 28 * v * v - 7 * math.sin(math.pi * v)
                    capsule(frame, px, py - 3 * v, px, py, 1.2, 6, MAIN, 1.0 - v ** 3)
        frame.glow(0, -14, 16, 0.3 * (1.0 - gone))


class MemoryLane3D:
    """Memory Lane: la colonna in piedi, l'impronta a terra, gocce che ricadono."""

    RADIUS = MemoryLane.RADIUS
    GROUND = "memory_lane3d_ground"
    BODY = "memory_lane3d_body"

    @staticmethod
    def particles():
        r = Rng(4021)
        out = Emitter()
        for _ in range(14):
            turn, push = around(r), r.range(15, 60)
            out.add(SPARK, (0, 24, 0), (math.cos(turn) * push, r.range(30, 90), math.sin(turn) * push), r.range(0.35, 0.65), r.pick([1, 2]), step=r.pick([5, 6, 7]), delay=0.16)
        return out


# ---------------------------------------------------------------------------
# Il pesce palla nella partita
# ---------------------------------------------------------------------------

class SpineBurst(Effect):
    """Aculei: si gonfia di scatto e gli aculei escono tutto attorno, bassi, poi rientrano."""

    RADIUS = 1.7
    SIZE = (76, 62)
    ORIGIN = (38, 40)
    SECONDS = 0.36
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        out = ease_out(clamp01(t / 0.09)) * (1.0 - clamp01((t - 0.2) / 0.14))
        gone = clamp01((t - 0.24) / 0.12)
        reach = self.RADIUS * PPU
        k = clamp01(t / 0.28)
        frame.ring(0, 0, 9 + (reach - 9) * ease_out(k), 2.4 * (1.0 - k) + 0.5, 5, MAIN, 1.0 - k)
        for n in sorted(range(12), key=lambda j: math.sin(math.tau * j / 12)):
            a = math.tau * n / 12 + 0.13
            x, y = math.cos(a) * 9, -6 + math.sin(a) * 9 * GROUND
            spike(frame, x, y, a, (12 + 4 * (n % 2)) * out, 2.7, 1.0 - gone, 1 if t < 0.12 else 0, 0.75)


class SpineBurst3D:
    """Aculei: in piedi, con l'anello a terra."""

    RADIUS = SpineBurst.RADIUS
    GROUND = "spine_burst3d_ground"
    BODY = "spine_burst3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(4101), SPARK, 8, 7, (50, 120), (0.15, 0.32))
        return out


class PuffUp(Effect):
    """Puff Up: si gonfia fino a riempire il cerchio: una bolla tesa piena di aculei che spinge un'onda bassa, e trema prima di restare lì."""

    RADIUS = 3.0
    SIZE = (124, 112)
    ORIGIN = (62, 68)
    SECONDS = 0.8
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        swell = ease_out(clamp01(t / 0.16)) + 0.06 * math.sin(clamp01((t - 0.16) / 0.3) * math.tau * 2) * (1.0 - clamp01((t - 0.16) / 0.3))
        gone = clamp01((t - 0.5) / 0.3)
        k = clamp01((t - 0.06) / 0.4)
        frame.ring(0, 0, 14 + (reach - 14) * ease_out(k), 4.0 * (1.0 - k) + 0.8, 5, MAIN, 1.0 - k ** 2)
        dashes(frame, reach, 16, 4, clamp01(t / 0.15) * (1.0 - gone))
        size = 21 * swell
        cy = -17
        for n in sorted(range(16), key=lambda j: math.sin(math.tau * j / 16)):
            a = math.tau * n / 16 + 0.1
            if math.sin(a) < 0.45:
                spike(frame, math.cos(a) * size * 0.94, cy + math.sin(a) * size * 0.84, a, (13 + 5 * (n % 2)) * swell, 3.2, 1.0 - gone, 1 if t < 0.2 else 0)
        # La pelle tesa della bolla: solo l'orlo e due riflessi, dentro c'è lui.
        oval(frame, 0, cy, size, size * 0.9, 3.2, 2, MAIN, 1.0 - gone)
        oval(frame, 0, cy, size - 1.2, size * 0.9 - 1.2, 1.4, 6, MAIN, 1.0 - gone)
        points = [(math.cos(a) * size * 0.72, cy + math.sin(a) * size * 0.62) for a in np.linspace(-2.7, -1.8, 6)]
        stroke(frame, points, 1.8, ((1.0, 7),), 1.0 - gone, 0.4)


class PuffUp3D:
    """Puff Up: la bolla con gli aculei in piedi, l'onda a terra, spruzzi in tondo."""

    RADIUS = PuffUp.RADIUS
    GROUND = "puff_up3d_ground"
    BODY = "puff_up3d_body"
    BEHIND = True

    @staticmethod
    def particles():
        r = Rng(4111)
        out = Emitter()
        for n in range(22):
            a = math.tau * n / 22
            push = r.range(80, 150)
            out.add(SPARK, (math.cos(a) * 14, 4, math.sin(a) * 14), (math.cos(a) * push, r.range(20, 60), math.sin(a) * push), r.range(0.25, 0.45), r.pick([1, 2]), step=r.pick([5, 6]), delay=0.06)
        return out


class HotAir(Effect):
    """Hot Air: ogni volta che rimbalza su qualcuno: una pernacchia d'aria bollente a nuvolette, col cerchio della botta e due aculei che saltano via."""

    RADIUS = 0.9
    SIZE = (52, 54)
    ORIGIN = (26, 38)
    SECONDS = 0.3
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        u = ease_out(clamp01(t / 0.2))
        gone = clamp01((t - 0.08) / 0.2)
        frame.ring(0, 0, 4 + 10 * u, 2.2 * (1.0 - u) + 0.5, 5, MAIN, 1.0 - gone)
        for n in range(5):
            a = math.tau * n / 5 + 0.4
            far = 3 + 7 * u
            puff(frame, math.cos(a) * far, -9 + math.sin(a) * far * 0.7 - 4 * u, 5.0 * (1.0 - 0.6 * gone), 1.0 - gone, n)
        pop(frame, 0, -9, t, 10, 16.0, 0.08)


class HotAir3D:
    """Hot Air: le nuvolette in piedi, il cerchio a terra, brace."""

    RADIUS = HotAir.RADIUS
    GROUND = "hot_air3d_ground"
    BODY = "hot_air3d_body"
    LIGHT = (0.6, 1.8, 0.0, 0.2)

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(4121), EMBER, 7, 11, (40, 110), (0.2, 0.45))
        return out


# ---------------------------------------------------------------------------
# L'upupa nella partita
# ---------------------------------------------------------------------------

class EmberPop(Effect):
    """Brace: un tizzone scoppia: tre penne di fuoco a ventaglio, piccole, e la cenere che cade."""

    RADIUS = 0.9
    SIZE = (48, 52)
    ORIGIN = (24, 38)
    SECONDS = 0.34
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        open_ = ease_out(clamp01(t / 0.1)) * (1.0 - clamp01((t - 0.18) / 0.16))
        gone = clamp01((t - 0.2) / 0.14)
        tuft(frame, 0, -3, 23, open_, t * 3.0, 1.0 - gone, 5)
        k = clamp01(t / 0.24)
        frame.ring(0, 0, 3 + 9 * ease_out(k), 1.8 * (1.0 - k) + 0.5, 4, MAIN, 1.0 - k)
        pop(frame, 0, -6, t, 9, 18.0, 0.08)
        frame.glow(0, -8, 14, 0.3 * (1.0 - gone))


class EmberPop3D:
    """Brace: le penne in piedi, il cerchietto a terra, quattro faville."""

    RADIUS = EmberPop.RADIUS
    GROUND = "ember_pop3d_ground"
    BODY = "ember_pop3d_body"
    LIGHT = (0.5, 1.6, 0.0, 0.2)

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(4201), EMBER, 6, 8, (40, 100), (0.2, 0.4))
        return out


class Rekindle(Effect):
    """Rekindle: dal mucchietto di cenere si riaccende di colpo la cresta dell'upupa, spalancata, e la brace corre sul bordo."""

    RADIUS = 1.5
    SIZE = (84, 80)
    ORIGIN = (42, 58)
    SECONDS = 0.62
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        open_ = ease_out(clamp01(t / 0.13)) * (1.0 - 0.6 * clamp01((t - 0.32) / 0.3))
        gone = clamp01((t - 0.36) / 0.26)
        reach = self.RADIUS * PPU
        # La cenere grigia, che si accende.
        for n in range(7):
            a = math.tau * n / 7
            frame.disc(math.cos(a) * 7, math.sin(a) * 7 * GROUND, 3.6, 5 if t > 0.05 else 3, MAIN if t > 0.05 else GREY, 1.0 - gone, GROUND)
        k = clamp01((t - 0.04) / 0.3)
        frame.ring(0, 0, 6 + (reach - 6) * ease_out(k), 3.0 * (1.0 - k) + 0.6, 6, MAIN, 1.0 - k)
        tuft(frame, 0, -1, 29, open_, t * 2.6, 1.0 - gone, 7)
        frame.glow(0, -11, 20, 0.4 * (1.0 - gone))


class Rekindle3D:
    """Rekindle: la cresta in piedi, la cenere accesa a terra, brace che sale."""

    RADIUS = Rekindle.RADIUS
    GROUND = "rekindle3d_ground"
    BODY = "rekindle3d_body"
    LIGHT = (0.9, 2.8, 0.0, 0.4)

    @staticmethod
    def particles():
        r = Rng(4211)
        out = Emitter()
        burst(out, r, EMBER, 14, 12, (50, 150), (0.3, 0.6))
        for _ in range(8):
            turn = around(r)
            out.add(SMOKE, (math.cos(turn) * 8, 4, math.sin(turn) * 8), (math.cos(turn) * 12, r.range(30, 60), math.sin(turn) * 12), r.range(0.4, 0.7), r.range(2, 4), GREY, step=r.pick([2, 3]), delay=0.18)
        return out


class FullBloom(Effect):
    """Full Bloom: dalla cenere spunta uno stelo che si apre in un girasole, largo quanto il cerchio, e fa cadere polline."""

    RADIUS = 1.8
    SIZE = (80, 84)
    ORIGIN = (40, 58)
    SECONDS = 0.9
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        grow = ease_out(clamp01(t / 0.2))
        open_ = ease_out(clamp01((t - 0.12) / 0.24))
        gone = clamp01((t - 0.62) / 0.28)
        reach = self.RADIUS * PPU
        dashes(frame, reach, 12, 5, grow * (1.0 - gone))
        lines = []
        for n in range(6):
            a = math.tau * n / 6 + 0.3
            lines.append((math.cos(a) * 3, math.sin(a) * 3, math.cos(a + 0.3) * 13 * grow, math.sin(a + 0.3) * 13 * grow, 3))
        ground_lines(frame, lines, MAIN, 1.0 - gone)
        head = -15 * grow
        stroke(frame, [(0, 0), (2.5 * math.sin(t * 5), head * 0.5), (0, head)], 2.4, ((1.0, 1), (0.55, 4)), 1.0 - gone)
        for side in (-1, 1):
            leaf = 6 * open_
            frame.tri(0, head * 0.35, side * leaf, head * 0.35 - 5 * open_, side * leaf * 0.55, head * 0.35 + 2, 2, MAIN, 1.0 - gone)
        bloom(frame, 0, head - 2, 12, open_, 0.5 * t, 1.0 - gone, 0.92)
        if open_ > 0.5:
            k = clamp01((t - 0.24) / 0.4)
            frame.ring(0, 0, 8 + (reach - 8) * ease_out(k), 2.0 * (1.0 - k) + 0.5, 6, MAIN, 1.0 - k)


class FullBloom3D:
    """Full Bloom: il girasole in piedi, le foglie a terra, il polline che scende."""

    RADIUS = FullBloom.RADIUS
    GROUND = "full_bloom3d_ground"
    BODY = "full_bloom3d_body"

    @staticmethod
    def particles():
        r = Rng(4221)
        out = Emitter()
        for _ in range(18):
            turn, push = around(r), r.range(12, 46)
            out.add(DUST, (math.cos(turn) * 6, r.range(14, 20), math.sin(turn) * 6), (math.cos(turn) * push, r.range(10, 40), math.sin(turn) * push), r.range(0.5, 0.9), r.pick([1, 2]), step=r.pick([6, 7]), delay=r.range(0.2, 0.36))
        return out


# ---------------------------------------------------------------------------
# La formica nella partita
# ---------------------------------------------------------------------------

class PincerSnap(Effect):
    """Tenaglie: due falci coi denti si chiudono di scatto."""

    RADIUS = 0.5
    SIZE = (52, 48)
    ORIGIN = (24, 34)
    SECONDS = 0.28
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        shut = clamp01((t - 0.02) / 0.07) ** 2
        gone = clamp01((t - 0.16) / 0.12)
        for way in (-1, 1):
            pincer(frame, -15, -9 + way * 1.5, 25, way, 0.62 * (1.0 - shut), 1.0 - gone, 1 if 0.08 < t < 0.14 else 0)
        if t > 0.09:
            pop(frame, 5, -9, t - 0.09, 10, 16.0, 0.09)


class PincerSnap3D:
    """Tenaglie: tutte in piedi, con qualche scheggia."""

    RADIUS = PincerSnap.RADIUS
    GROUND = None
    BODY = "pincer_snap3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(4301), GRIT, 6, 9, (50, 120), (0.15, 0.32), delay=0.09)
        return out


class FollowTheLeader(Effect):
    """Follow the Leader: la scia di odore si stringe a spirale sulla preda, e cinque formichine ci corrono sopra fino ad arrivarle addosso."""

    RADIUS = 1.4
    SIZE = (72, 60)
    ORIGIN = (36, 36)
    SECONDS = 1.1
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        grow = ease_out(clamp01(t / 0.25))
        gone = clamp01((t - 0.8) / 0.3)

        def at(u):
            # Da fuori a dentro: un giro e mezzo che si stringe.
            a, r = 0.6 + u * 9.0, reach * (1.12 - 0.82 * u)
            return math.cos(a) * r, math.sin(a) * r * GROUND, a

        for k in range(30):
            u = k / 30
            if u > grow:
                break
            x, y, _ = at(u)
            frame.disc(x, y, 1.5 if k % 2 else 1.0, 6 if k % 2 else 4, MAIN, 1.0 - gone, GROUND)
        frame.ring(0, 0, reach * 0.24 + 1.5 * math.sin(t * 14), 1.8, 7, MAIN, (1.0 - gone) * clamp01(t / 0.2))
        if hasattr(frame, "begin_ground"):
            frame.begin_ground()
        for n in range(5):
            u = clamp01(t * 1.1 - 0.17 * n)
            if 0.02 < u < 0.97:
                x, y, a = at(u)
                ant(frame, x, y, 4.4, a + 1.75, t * 9 + n * 0.3, 1.0 - gone, GROUND)
        if hasattr(frame, "end_ground"):
            frame.end_ground()


class FollowTheLeader3D:
    """Follow the Leader: tutto a terra, con uno sbuffo d'odore che sale."""

    RADIUS = FollowTheLeader.RADIUS
    GROUND = "follow_the_leader3d_ground"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(4311)
        out = Emitter()
        for n in range(12):
            turn, far = around(r), r.range(4, 18)
            out.add(DUST, (math.cos(turn) * far, 2, math.sin(turn) * far), (-math.cos(turn) * 10, r.range(18, 40), -math.sin(turn) * 10), r.range(0.4, 0.8), r.pick([1, 2]), step=r.pick([5, 6]), delay=0.05 * n)
        return out


class CrunchTime(Effect):
    """Crunch Time: due tenaglie più grosse di lei arrivano dai lati, si chiudono, stringono due volte, e la terra sotto si spacca."""

    RADIUS = 0.6
    SIZE = (76, 64)
    ORIGIN = (38, 46)
    SECONDS = 0.58
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        shut = clamp01((t - 0.03) / 0.09) ** 2
        squeeze = 0.12 * abs(math.sin(clamp01((t - 0.16) / 0.2) * math.tau))
        gone = clamp01((t - 0.36) / 0.2)
        if t > 0.1:
            k = clamp01((t - 0.1) / 0.12)
            lines = []
            for n in range(8):
                a = math.tau * n / 8 + 0.25
                lines.append((math.cos(a) * 4, math.sin(a) * 4, math.cos(a + 0.15) * (8 + 12 * k), math.sin(a + 0.15) * (8 + 12 * k), 1 if n % 2 else 5))
            ground_lines(frame, lines, MAIN, 1.0 - gone)
        for way in (-1, 1):
            pincer(frame, -25, -13 + way * 2.5, 40, way, 0.75 * (1.0 - shut) + squeeze, 1.0 - gone, 1 if 0.1 < t < 0.2 else 0)
        for late in (0.11, 0.23, 0.33):
            pop(frame, 7, -13, t - late, 15 - 14 * (late - 0.11), 24.0, 0.1)


class CrunchTime3D:
    """Crunch Time: le tenaglie in piedi, le crepe a terra, zolle che saltano."""

    RADIUS = CrunchTime.RADIUS
    GROUND = "crunch_time3d_ground"
    BODY = "crunch_time3d_body"

    @staticmethod
    def particles():
        r = Rng(4321)
        out = Emitter()
        grit_up(out, r, 14, 8, (70, 170), (0.3, 0.6), 0.1)
        return out


class Pinpoint(Effect):
    """Pinpoint: un becco lungo e sottile cala in un punto solo: un buco piccolo, un cerchietto preciso e quattro righe che lo indicano."""

    RADIUS = 1.2
    SIZE = (60, 76)
    ORIGIN = (30, 58)
    SECONDS = 0.4
    PREVIEW = "plain"

    def draw(self, frame):
        t = self.t
        down = clamp01(t / 0.06) ** 2
        back = clamp01((t - 0.14) / 0.12)
        gone = clamp01((t - 0.2) / 0.18)
        far = 22 * (1.0 - down) + 18 * back
        beak(frame, 2 + 0.55 * far, -8 - 0.83 * far, -0.98, 38, 4.4, 1.0 - clamp01((t - 0.16) / 0.12))
        if t > 0.05:
            k = clamp01((t - 0.05) / 0.2)
            frame.ring(0, 0, 3 + 7 * ease_out(k), 1.6 * (1.0 - k) + 0.5, 6, MAIN, 1.0 - gone)
            for n in range(4):
                a = math.tau * n / 4 + math.pi / 4
                near, long = 6 + 6 * k, 6 * (1.0 - k)
                capsule(frame, 2 + math.cos(a) * near, -8 + math.sin(a) * near, 2 + math.cos(a) * (near + long), -8 + math.sin(a) * (near + long), 0.8, 7, MAIN, 1.0 - gone)
            frame.disc(2, -8, 2.0, 0, MAIN, 1.0 - gone)
            pop(frame, 2, -8, t - 0.05, 14, 18.0, 0.09)


class Pinpoint3D:
    """Pinpoint: becco e righe in piedi, il cerchietto a terra."""

    RADIUS = Pinpoint.RADIUS
    GROUND = "pinpoint3d_ground"
    BODY = "pinpoint3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(4331), SPARK, 7, 8, (60, 150), (0.12, 0.28), delay=0.05)
        return out


# ---------------------------------------------------------------------------
# Nel duello, addosso al boss
# ---------------------------------------------------------------------------

class ClayCastHit(Hit):
    """Clay Cast: un blocco d'argilla grande quanto il busto gli arriva addosso, si spiaccica e gli lascia stampata sul petto un'impronta enorme; poi si secca, si crepa e cade a pezzi."""

    PREVIEW = "earth"
    SIZE = (240, 210)
    ORIGIN = (140, 188)
    BITE = 0.2
    SECONDS = 1.35
    FADE = 0.28

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        if u < 0.0:
            k = clamp01(t / self.BITE)
            x, y = -122 * (1.0 - k), CHEST - 40 * math.sin(math.pi * k) * 0.8 + 10 * (1.0 - k)
            for n in range(6):
                a = t * 14 + n * 1.05
                frame.disc(x + math.cos(a) * 9, y + math.sin(a) * 8, 13, 1)
            for n in range(6):
                a = t * 14 + n * 1.05
                frame.disc(x + math.cos(a) * 8 - 2, y + math.sin(a) * 7 - 2, 10, 3 + n % 2)
            return
        out = ease_out(clamp01(u / 0.12))
        dry = clamp01((u - 0.4) / 0.15)
        fall = clamp01((u - 0.72) / 0.35)
        # La frittella col bordo a colature.
        for n in range(15):
            a = math.tau * n / 15
            far = (46 + 9 * math.sin(n * 2.6)) * out
            drip = (10 + 16 * abs(math.sin(n * 1.7))) * clamp01(u / 0.5) if math.sin(a) > 0.1 else 0.0
            x, y = math.cos(a) * far, CHEST + math.sin(a) * far * 0.92 + 70 * fall * fall * (1 + n % 3) * 0.6
            capsule(frame, x, y, x, y + drip, 9.0 - 2.0 * (n % 2), 1, MAIN, alpha * (1.0 - fall))
            capsule(frame, x, y - 1, x, y - 1 + drip * 0.9, 6.6 - 2.0 * (n % 2), 3, MAIN, alpha * (1.0 - fall))
        frame.disc(0, CHEST + 50 * fall * fall, 47 * out, 3 if dry < 0.5 else 4, MAIN, alpha * (1.0 - fall))
        footprint(frame, 0, CHEST + 9 + 50 * fall * fall, 28 * out, 1 if dry < 0.5 else 2, alpha * (1.0 - fall), 0.86, 6, 0.27)
        if dry > 0.0:
            for n in range(9):
                a = math.tau * n / 9 + 0.2
                bend = 0.35 * math.sin(n * 3.0)
                points = [(math.cos(a + bend * v) * 44 * v * dry, CHEST + 5 + math.sin(a + bend * v) * 42 * v * dry + 50 * fall * fall) for v in (0.74, 0.88, 1.05)]
                stroke(frame, points, 1.7, ((1.0, 0),), alpha * (1.0 - fall))
        w = clamp01(u / 0.4)
        if w < 1.0:
            for n in range(11):
                a = -math.pi * (0.0 + n / 10)
                far = 40 + 46 * ease_out(w)
                x, y = math.cos(a) * far, CHEST + math.sin(a) * far * 0.9 + 50 * w * w
                stroke(frame, [(x * 0.72, CHEST + (y - CHEST) * 0.72), (x, y)], 6.0 * (1.0 - 0.6 * w), ((1.0, 1), (0.6, 4), (0.24, 6)), alpha * (1.0 - w ** 3), 0.4)
        pop(frame, 0, CHEST, u, 34, 70.0, 0.12)

    @staticmethod
    def particles():
        return join(spray(4401, 30, 0, 60, (40, 170), (20, 170), 0.21, kind=GRIT, steps=(2, 3, 4), life=(0.4, 0.9), size=(2, 3)),
                    spray(4402, 26, 0, 50, (20, 80), (0, 50), 0.95, kind=GRIT, steps=(3, 4), life=(0.4, 0.8), size=(2, 3, 4)))


class MemoryLaneHit(Hit):
    """Memory Lane: impronte piene d'acqua gli si accendono attorno ai piedi, una dopo l'altra, e da ognuna sale una colonna che gli si incurva addosso."""

    PREVIEW = "water"
    SIZE = (260, 220)
    ORIGIN = (130, 190)
    BITE = 0.24
    SECONDS = 1.55
    FADE = 0.3
    BEATS = (0.18, 0.36)

    SPOTS = ((-74, 2, 0.0), (76, 4, 0.18), (-34, 14, 0.36), (40, 15, 0.36))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for x, y, late in self.SPOTS:
            v = t - late
            if v <= 0.0:
                continue
            footprint(frame, x, y, 20 * ease_out(clamp01(v / 0.12)), 4, alpha, 0.34, 7)
        for x, y, late in self.SPOTS:
            v = u - late + 0.1
            if v <= 0.0:
                continue
            up = ease_out(clamp01(v / 0.14))
            fall = clamp01((v - 0.42) / 0.4)
            if fall >= 1.0:
                continue
            side = -1 if x < 0 else 1
            top = (x * 0.1, CHEST - 26 * (abs(x) > 50))
            points = []
            for k in range(16):
                w = k / 15
                bend = w ** 2.2
                points.append((x + (top[0] - x) * bend + 3.0 * math.sin(w * 9 - t * 26), y + (top[1] - y) * (1.0 - (1.0 - w) ** 1.6) - 22 * math.sin(math.pi * w)))
            shown = points[int(15 * fall * 0.9):int(1 + 15 * up)]
            if len(shown) > 1:
                stroke(frame, shown, 9.5 * (1.0 - 0.5 * fall), ((1.0, 1), (0.74, 3), (0.42, 5), (0.18, 7)), alpha * (1.0 - fall))
                hx, hy = shown[-1]
                if up > 0.9:
                    swirl(frame, hx - side * 2, hy, 17, math.pi * (side > 0) + t * 9, 4.6, 4.0, alpha * (1.0 - fall), 1.0, ((1.0, 2), (0.6, 6)))
            k = clamp01(v / 0.4)
            oval(frame, x, y, 16 + 22 * ease_out(k), 5 + 7 * ease_out(k), 2.8 * (1.0 - k) + 0.6, 6, MAIN, alpha * (1.0 - k))
        for late in (0.0,) + self.BEATS:
            w = clamp01((u - late) / 0.4)
            if 0.0 < w < 1.0:
                for n in range(8):
                    a = -math.pi * n / 7
                    far = 46 * ease_out(w)
                    x, y = math.cos(a) * far, CHEST + math.sin(a) * far * 0.8 + 40 * w * w
                    stroke(frame, [(x * 0.5, CHEST + (y - CHEST) * 0.5), (x, y)], 4.6 * (1.0 - 0.7 * w), ((1.0, 2), (0.6, 5), (0.26, 7)), alpha * (1.0 - w * w))
            pop(frame, 0, CHEST, u - late, 26, 60.0, 0.12)

    @staticmethod
    def particles():
        return join(*[spray(4411 + n, 20, 0, 60, (40, 150), (20, 150), 0.25 + late, kind=SPARK, steps=(5, 6, 7), life=(0.3, 0.7), size=(1, 2, 2)) for n, late in enumerate((0.0, 0.18, 0.36))])


class PuffUpHit(Hit):
    """Puff Up: il pesce palla gli si gonfia davanti fino a coprirgli il busto: una palla tesa piena di aculei lunghi che lo spinge via, e un'onda gli passa sui piedi."""

    PREVIEW = "water"
    SIZE = (280, 210)
    ORIGIN = (165, 186)
    BITE = 0.22
    SECONDS = 0.8
    FADE = 0.24

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        grow = clamp01(t / self.BITE) ** 1.6
        wobble = 0.07 * math.sin(clamp01(u / 0.35) * math.tau * 2) * (1.0 - clamp01(u / 0.35)) if u > 0.0 else 0.0
        size = 50 * (0.25 + 0.75 * grow + wobble)
        x, y = -58 + 10 * grow, CHEST + 10
        w = clamp01((u + 0.04) / 0.5)
        if 0.0 < w < 1.0:
            oval(frame, x + 20, 4, 40 + 82 * ease_out(w), 8 + 13 * ease_out(w), 6.0 * (1.0 - w) + 0.8, 3, MAIN, alpha * (1.0 - w))
            oval(frame, x + 20, 3, 40 + 80 * ease_out(w), 8 + 12 * ease_out(w), 2.4 * (1.0 - w) + 0.6, 7, MAIN, alpha * (1.0 - w))
        for n in sorted(range(20), key=lambda j: -abs(math.cos(math.tau * j / 20))):
            a = math.tau * n / 20 + 0.08
            long = (24 + 12 * (n % 2)) * grow * (1.3 if math.cos(a) > 0.5 and 0.0 <= u < 0.18 else 1.0)
            spike(frame, x + math.cos(a) * size * 0.93, y + math.sin(a) * size * 0.88, a, long, 6.0, alpha, 1 if 0.0 <= u < 0.14 else 0)
        oval(frame, x, y, size, size * 0.94, 5.0, 1, MAIN, alpha)
        oval(frame, x, y, size - 2, size * 0.94 - 2, 2.6, 5, MAIN, alpha)
        for start, end, far in ((-2.8, -1.7, 0.78), (0.5, 1.2, 0.8)):
            points = [(x + math.cos(a) * size * far, y + math.sin(a) * size * far * 0.92) for a in np.linspace(start, end, 8)]
            stroke(frame, points, 3.2, ((1.0, 6), (0.5, 7)), alpha, 0.5)
        pop(frame, 6, CHEST + 4, u, 32, 70.0, 0.13)

    @staticmethod
    def particles():
        return join(spray(4421, 34, 0, 50, (50, 190), (10, 130), 0.23, kind=SPARK, steps=(5, 6, 7), side=60.0, life=(0.3, 0.6), size=(1, 2)),
                    spray(4422, 22, -40, 4, (90, 220), (10, 50), 0.2, kind=SPARK, steps=(4, 5, 6), life=(0.3, 0.6), size=(1, 2)))


class HotAirHit(Hit):
    """Hot Air: il pesce palla gli rimbalza addosso come un palloncino sgonfio: una scia di sbuffi bollenti fa zig-zag fra petto, fianco e testa, e a ogni botta una vampata a palle."""

    PREVIEW = "fire"
    SIZE = (270, 220)
    ORIGIN = (150, 196)
    BITE = 0.14
    SECONDS = 1.15
    FADE = 0.28
    BEATS = (0.16, 0.32)

    STOPS = ((-146, -30, -0.14), (-14, CHEST, 0.0), (52, -104, 0.12), (12, -26, 0.16), (-62, -96, 0.28), (4, CHEST - 24, 0.32), (96, -132, 0.5))

    def where(self, u):
        for (x0, y0, a), (x1, y1, b) in zip(self.STOPS, self.STOPS[1:]):
            if u <= b:
                v = clamp01((u - a) / (b - a))
                return x0 + (x1 - x0) * v, y0 + (y1 - y0) * v
        return self.STOPS[-1][:2]

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        now = min(u, 0.5)
        for n in range(34):
            born = -0.14 + 0.64 * n / 33
            age = u - born
            if age <= 0.0:
                continue
            fade = clamp01(age / 0.42)
            if fade >= 1.0:
                continue
            x, y = self.where(born)
            puff(frame, x + 4 * math.sin(n * 2.4), y - 14 * fade, (8.0 + 9.0 * fade) * (1.0 - 0.45 * fade ** 2), alpha * (1.0 - fade ** 2), n, MAIN if fade < 0.55 else GREY, (2, 4, 6) if fade < 0.55 else (2, 3, 4))
        if u < 0.5:
            x, y = self.where(now)
            for n in range(10):
                a = math.tau * n / 10 + t * 22
                spike(frame, x + math.cos(a) * 9, y + math.sin(a) * 9, a, 13, 3.4, alpha, 1)
            frame.disc(x, y, 12, 1); frame.disc(x - 1, y - 1, 9.6, 4); frame.disc(x - 3, y - 4, 4, 7)
        for late, (x, y) in ((0.0, (0, CHEST)), (0.16, (12, -26)), (0.32, (4, CHEST - 24))):
            w = clamp01((u - late) / 0.26)
            if 0.0 < w < 1.0:
                for n in range(7):
                    a = math.tau * n / 7 + late * 9
                    far = 12 + 30 * ease_out(w)
                    puff(frame, x + math.cos(a) * far, y + math.sin(a) * far * 0.85, 11 * (1.0 - 0.6 * w), alpha * (1.0 - w ** 2), n)
            pop(frame, x, y, u - late, 30, 64.0, 0.11)

    @staticmethod
    def particles():
        return join(*[spray(4431 + n, 18, x, up, (50, 180), (20, 160), 0.15 + late, kind=EMBER, steps=(5, 6, 7), life=(0.3, 0.6), size=(1, 2)) for n, (late, x, up) in enumerate(((0.0, 0, 56), (0.16, 12, 28), (0.32, 4, 78)))])


class RekindleHit(Hit):
    """Rekindle: la cenere ai suoi piedi si riaccende: una cresta di fuoco enorme gli si spalanca attorno, dietro e davanti, e le punte gli si chiudono addosso."""

    PREVIEW = "fire"
    SIZE = (260, 230)
    ORIGIN = (130, 200)
    BITE = 0.2
    SECONDS = 1.35
    FADE = 0.32

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        lit = clamp01(t / 0.1)
        for n in range(15):
            a = math.tau * n / 15
            frame.disc(math.cos(a) * (44 + 12 * (n % 3)), 4 + math.sin(a) * 9, 9 - 2 * (n % 3), 5 if lit > n / 15 else 3, MAIN if lit > n / 15 else GREY, alpha)
        open_ = ease_out(clamp01((t - 0.06) / 0.18)) * (1.0 - 0.45 * clamp01((u - 0.5) / 0.5))
        close = ease_out(clamp01((u - 0.12) / 0.3))
        burn = alpha * (1.0 - clamp01((u - 0.78) / 0.3))
        for n in sorted(range(11), key=lambda k: -abs(k - 5)):
            off = (n - 5) / 5
            long = (142 - 58 * off * off) * open_ * (1.0 + 0.05 * math.sin(t * 18 + n * 2))
            foot = off * 54
            blaze(frame, foot, 6, -math.pi / 2 + off * (0.62 - 0.95 * close), long, 15, t * 1.4, n, burn)
        w = clamp01(u / 0.45)
        if 0.0 < w < 1.0:
            oval(frame, 0, 4, 50 + 62 * ease_out(w), 10 + 11 * ease_out(w), 5.0 * (1.0 - w) + 0.8, 6, MAIN, 1.0 - w)
        pop(frame, 0, -40, u, 34, 80.0, 0.13)
        frame.glow(0, -50, 90, 0.3 * alpha * open_)

    @staticmethod
    def particles():
        return join(spray(4441, 44, 0, 20, (40, 150), (90, 280), 0.2, kind=EMBER, steps=(5, 6, 7), life=(0.5, 1.0), size=(1, 2, 3)),
                    spray(4442, 14, 0, 40, (20, 70), (50, 110), 0.7, kind=SMOKE, ramp=GREY, steps=(2, 3), life=(0.5, 0.9), size=(4, 7)))


class FullBloomHit(Hit):
    """Full Bloom: la cenere gli fiorisce ai piedi: tre girasoli più alti del suo petto si aprono, si voltano verso di lui e gli soffiano addosso il polline."""

    PREVIEW = "nature"
    SIZE = (270, 210)
    ORIGIN = (135, 184)
    BITE = 0.3
    SECONDS = 1.7
    FADE = 0.34

    STEMS = ((-80, 84, 34, 0.0), (84, 72, 30, 0.06), (-36, 34, 23, 0.12), (44, 30, 21, 0.16))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for x, tall, size, late in self.STEMS:
            grow = ease_out(clamp01((t - late) / 0.24))
            open_ = ease_out(clamp01((t - late - 0.14) / 0.24))
            if grow <= 0.0:
                continue
            side = -1 if x < 0 else 1
            lean = -side * 12 * clamp01((u - 0.05) / 0.3) + 3 * math.sin(t * 4 + x)
            top = (x + lean, 4 - tall * grow)
            stem = [(x + lean * v * v, 6 + (top[1] - 6) * v) for v in np.linspace(0.0, 1.0, 8)]
            stroke(frame, stem, 4.2, ((1.0, 1), (0.6, 3), (0.24, 5)), alpha)
            for way in (-1, 1):
                foot = stem[3 if way > 0 else 4]
                leaf = [(foot[0] + way * 22 * open_ * v, foot[1] - 9 * open_ * math.sin(math.pi * v * 0.8) + 3 * v) for v in np.linspace(0.0, 1.0, 7)]
                for wide, step in ((1.0, 1), (0.66, 4)):
                    for k, ((x0, y0), (x1, y1)) in enumerate(zip(leaf, leaf[1:])):
                        capsule(frame, x0, y0, x1, y1, max(5.5 * math.sin(math.pi * (k + 0.6) / 6.6) * wide, 0.5), step, MAIN, alpha)
            bloom(frame, *top, size, open_, 0.25 * math.sin(t * 3 + x), alpha, 0.96, 13)
        # Il polline: due nuvole che vanno dai fiori alla sua faccia.
        for n in range(26):
            v = (u - 0.1 - 0.018 * n) / 0.6
            if 0.0 < v < 1.0:
                side = -1 if n % 2 else 1
                x = side * 78 * (1.0 - v) + 20 * math.sin(n * 2.2) * v
                y = -80 - 24 * math.sin(math.pi * v) + (CHEST - 20 + 80) * v + 9 * math.sin(n * 1.7)
                size = 4.6 * math.sin(math.pi * v) ** 0.6
                frame.disc(x, y, size, 4, MAIN, alpha * (1.0 - v ** 4)); frame.disc(x - 1, y - 1, size * 0.6, 7, MAIN, alpha * (1.0 - v ** 4))
        pop(frame, 0, CHEST - 18, u - 0.3, 22, 60.0, 0.13)

    @staticmethod
    def particles():
        return join(spray(4451, 18, -80, 82, (10, 60), (10, 60), 0.4, kind=DUST, steps=(6, 7), side=40.0, life=(0.6, 1.0), size=(1, 2)),
                    spray(4452, 18, 82, 72, (10, 60), (10, 60), 0.44, kind=DUST, steps=(6, 7), side=-40.0, life=(0.6, 1.0), size=(1, 2)))


class FollowTheLeaderHit(Hit):
    """Follow the Leader: una fila di formiche gli arriva ai piedi seguendo una scia di puntini, gli sale addosso girandogli attorno, e in petto disegna il segno: due antenne in un cerchio."""

    PREVIEW = "nature"
    SIZE = (270, 200)
    ORIGIN = (160, 180)
    BITE = 0.3
    SECONDS = 1.7
    FADE = 0.3

    @staticmethod
    def path(v):
        """La strada: a terra da sinistra, poi due giri e mezzo a salire."""
        if v < 0.34:
            k = v / 0.34
            return -152 + 116 * k, 6 - 5 * math.sin(k * 6.0), 0.0, True
        k = (v - 0.34) / 0.66
        a = math.pi - k * math.tau * 2.6
        rx = 40 - 10 * k
        return math.cos(a) * rx, 2 + (CHEST - 2) * k + math.sin(a) * 8, a, math.sin(a) > -0.1

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        head = clamp01(t / 0.95)
        for k in range(64):
            v = k / 63
            if v > head:
                break
            x, y, _, front = self.path(v)
            if front:
                frame.disc(x, y, 2.6 if k % 2 else 1.7, 6 if k % 2 else 4, MAIN, alpha)
        for n in range(11):
            v = head * 1.12 - 0.085 * n
            if not 0.01 < v < 0.96:
                continue
            x, y, _, front = self.path(v)
            x1, y1, _, _ = self.path(min(v + 0.012, 1.0))
            if front:
                ant(frame, x, y - 3, 7.0, math.atan2(y1 - y, x1 - x), t * 8 + n * 0.37, alpha)
        # Il segno sul petto.
        w = ease_out(clamp01((u - 0.45) / 0.18))
        if w > 0.0:
            beat = 1.0 + 0.07 * math.sin(t * 16)
            size = (25 + 16 * (1.0 - w)) * beat
            for thick, step in ((6.0, 1), (3.4, 6)):
                oval(frame, 0, CHEST, size, size, thick, step, MAIN, alpha * w)
            for side in (-1, 1):
                points = [(side * (3 + 13 * v), CHEST + 11 - 26 * v + 5 * v * v) for v in np.linspace(0.0, 1.0, 7)]
                stroke(frame, points, 3.6, ((1.0, 1), (0.62, 7)), alpha * w)
                frame.disc(*points[-1], 4.4, 1, MAIN, alpha * w); frame.disc(*points[-1], 3.0, 7, MAIN, alpha * w)
        pop(frame, 0, CHEST, u - 0.5, 24, 60.0, 0.12)

    @staticmethod
    def particles():
        return spray(4461, 22, 0, 40, (10, 60), (20, 80), 0.75, kind=DUST, steps=(5, 6), life=(0.5, 0.9), size=(1, 2, 3))


class CrunchTimeHit(Hit):
    """Crunch Time: due tenaglie lunghe quanto il boss arrivano da sinistra, gli si chiudono attorno al busto e stringono tre volte: a ogni stretta volano pezzi e la terra si spacca."""

    PREVIEW = "earth"
    SIZE = (290, 230)
    ORIGIN = (180, 200)
    BITE = 0.2
    SECONDS = 1.25
    FADE = 0.28
    BEATS = (0.2, 0.4)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        come = ease_out(clamp01(t / 0.12))
        shut = clamp01((t - 0.09) / (self.BITE - 0.09)) ** 2
        grip = 0.0
        for late in self.BEATS:
            grip = max(grip, math.sin(clamp01((u - late + 0.1) / 0.13) * math.pi) * 0.2)
        leave = clamp01((u - 0.75) / 0.3)
        x = -160 + 62 * come - 30 * leave
        for n in range(9):
            k = clamp01((u - 0.02) / 0.15)
            if k > 0.0:
                a = math.pi * (0.05 + 0.9 * n / 8)
                points = [(math.cos(a) * r, 5 + math.sin(a) * r * 0.2 + 2 * math.sin(n * 3 + r)) for r in np.linspace(8, 22 + (50 + 14 * (n % 3)) * k, 6)]
                stroke(frame, points, 2.6, ((1.0, 0), (0.4, 4)), alpha, 0.6)
        tremble = 1.6 * math.sin(t * 90) if 0.0 < u < 0.6 else 0.0
        for way in (-1, 1):
            pincer(frame, x, CHEST + 6 + way * 9 + tremble, 146, way, 0.62 * (1.0 - shut) + grip + 0.55 * leave, alpha, 1 if 0.0 <= u < 0.12 else 0)
        frame.disc(x - 2, CHEST + 6 + tremble, 20, 1, MAIN, alpha); frame.disc(x - 4, CHEST + 4 + tremble, 16, 3, MAIN, alpha); frame.disc(x - 9, CHEST - 2 + tremble, 7, 5, MAIN, alpha)
        for late in (0.0,) + self.BEATS:
            w = clamp01((u - late) / 0.3)
            if 0.0 < w < 1.0:
                for n in range(8):
                    a = math.tau * n / 8 + late * 5
                    near, far = 18 + 34 * ease_out(w), 30 + 48 * ease_out(w)
                    capsule(frame, math.cos(a) * near, CHEST + 4 + math.sin(a) * near * 0.8, math.cos(a) * far, CHEST + 4 + math.sin(a) * far * 0.8, 2.6 * (1.0 - w) + 0.5, 6, MAIN, alpha * (1.0 - w))
            pop(frame, 0, CHEST + 4, u - late, 36 - 14 * late, 74.0, 0.12)

    @staticmethod
    def particles():
        return join(*[spray(4471 + n, 22, 0, 52, (50, 180), (30, 170), 0.2 + late, kind=GRIT, steps=(3, 4, 5), life=(0.35, 0.8), size=(1, 2, 3)) for n, late in enumerate((0.0, 0.2, 0.4))])


class PinpointHit(Hit):
    """Pinpoint: un becco lunghissimo parte da sinistra, trova un punto solo del petto e ci entra: un buco nero con quattro righe che lo indicano, e le crepe che partono da lì."""

    PREVIEW = "plain"
    SIZE = (270, 200)
    ORIGIN = (175, 176)
    BITE = 0.16
    SECONDS = 0.95
    FADE = 0.24

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        y = CHEST - 6
        aim = clamp01(t / 0.1)
        if u < 0.1:
            # Il punto scelto, prima del colpo: quattro righe che si stringono.
            for n in range(4):
                a = math.tau * n / 4 + math.pi / 4
                near = 10 + 40 * (1.0 - aim)
                capsule(frame, math.cos(a) * near, y + math.sin(a) * near, math.cos(a) * (near + 15), y + math.sin(a) * (near + 15), 2.0, 6, MAIN, aim)
        dash = clamp01((t - 0.08) / (self.BITE - 0.08)) ** 2
        back = ease_out(clamp01((u - 0.16) / 0.25))
        far = 90 * (1.0 - dash) + 80 * back
        beak(frame, 3 - far * 0.98, y - far * 0.12, math.pi + 0.05, 128, 13, alpha * (1.0 - clamp01((u - 0.3) / 0.15)), -0.32)
        if u > 0.0:
            k = ease_out(clamp01(u / 0.14))
            for n in range(9):
                a = math.tau * n / 9 + 0.3
                points = []
                for v in np.linspace(0.12, 1.0, 5):
                    bend = 0.3 * math.sin(n * 2.7 + v * 7)
                    points.append((math.cos(a + bend) * (26 + 11 * (n % 3)) * v * k, y + math.sin(a + bend) * (26 + 11 * (n % 3)) * v * k))
                stroke(frame, points, 2.6, ((1.0, 0), (0.42, 6)), alpha, 0.7)
            frame.disc(0, y, 7.5, 7, MAIN, alpha); frame.disc(0, y, 5.6, 0, MAIN, alpha)
            w = clamp01(u / 0.35)
            oval(frame, 0, y, 10 + 42 * ease_out(w), 10 + 38 * ease_out(w), 3.6 * (1.0 - w) + 0.5, 6, MAIN, alpha * (1.0 - w))
        pop(frame, 0, y, u, 42, 70.0, 0.12)

    @staticmethod
    def particles():
        return spray(4481, 30, 0, 60, (40, 160), (10, 130), 0.17, kind=GRIT, steps=(5, 6, 7), side=50.0, life=(0.25, 0.6), size=(1, 2))


def _parts(name, base, ground=True, body=True):
    """Le due parti di un disegno in piedi: quella a terra e quella rivolta alla camera."""
    out = {name: base}
    if ground:
        out[name + "3d_ground"] = part(base, "ground")
    if body:
        out[name + "3d_body"] = part(base, "body")
    return out


FIVE_SHEETS = (_parts("mud_splat", MudSplat) | _parts("clay_cast", ClayCast) | _parts("memory_lane", MemoryLane)
               | _parts("spine_burst", SpineBurst) | _parts("puff_up", PuffUp) | _parts("hot_air", HotAir)
               | _parts("ember_pop", EmberPop) | _parts("rekindle", Rekindle) | _parts("full_bloom", FullBloom)
               | _parts("pincer_snap", PincerSnap, False) | _parts("follow_the_leader", FollowTheLeader, True, False) | _parts("crunch_time", CrunchTime)
               | _parts("pinpoint", Pinpoint))
FIVE_VOLUMES = {"mud_splat3d": MudSplat3D, "clay_cast3d": ClayCast3D, "memory_lane3d": MemoryLane3D, "spine_burst3d": SpineBurst3D, "puff_up3d": PuffUp3D, "hot_air3d": HotAir3D,
                "ember_pop3d": EmberPop3D, "rekindle3d": Rekindle3D, "full_bloom3d": FullBloom3D, "pincer_snap3d": PincerSnap3D, "follow_the_leader3d": FollowTheLeader3D,
                "crunch_time3d": CrunchTime3D, "pinpoint3d": Pinpoint3D}
FIVE_LINKS = {"signatures/clay_cast": "clay_cast", "signatures/memory_lane": "memory_lane", "signatures/puff_up": "puff_up", "signatures/hot_air": "hot_air",
              "signatures/rekindle": "rekindle", "signatures/full_bloom": "full_bloom", "signatures/follow_the_leader": "follow_the_leader", "signatures/crunch_time": "crunch_time",
              "body/pinpoint": "pinpoint"}
FIVE_EXTRA_LIBRARY = ["mud_splat", "spine_burst", "ember_pop", "pincer_snap"]
FIVE_HITS = {
    "signatures/clay_cast": ("clay_cast_hit", ClayCastHit, "PUSH"),
    "signatures/memory_lane": ("memory_lane_hit", MemoryLaneHit, "TWIST"),
    "signatures/puff_up": ("puff_up_hit", PuffUpHit, "PUSH"),
    "signatures/hot_air": ("hot_air_hit", HotAirHit, "TWIST"),
    "signatures/rekindle": ("rekindle_hit", RekindleHit, "SHOCK"),
    "signatures/full_bloom": ("full_bloom_hit", FullBloomHit, "TWIST"),
    "signatures/follow_the_leader": ("follow_the_leader_hit", FollowTheLeaderHit, "TWIST"),
    "signatures/crunch_time": ("crunch_time_hit", CrunchTimeHit, "SQUEEZE"),
    "body/pinpoint": ("pinpoint_hit", PinpointHit, "PUSH"),
}
