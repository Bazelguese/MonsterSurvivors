"""Gli effetti delle otto mosse a due scheletri (tools/mixed_moves.py), per il forno.

Stesse regole di tools/vfx_moves.py: niente di gigante, in proporzione ai mostri, su una
zona si segna il bordo e ci si mettono pochi accenti; a terra restano solo le onde, il
resto sta in piedi o vola. In fondo i colpi del duello, in scala col boss (vfx_duel.py).
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, join, lightning, oval, pop, spray
from vfx_duel_far import HOT, MUZZLE, Shot
from vfx_line_volumes import part, stood
from vfx_lines import Effect, arc, capsule, star, zigzag
from vfx_moves import Lasting, Snap, span_volume
from vfx_mixed_two import TWO_EXTRA_LIBRARY, TWO_HITS, TWO_LINKS, TWO_MOMENTS, TWO_SHEETS, TWO_VOLUMES
from vfx_new_lines import NEW_EXTRA_LIBRARY, NEW_HITS, NEW_LINKS, NEW_MOMENTS, NEW_SHEETS, NEW_VOLUMES
from vfx_volume import Emitter, around, loop_times


def plank(frame, x, y, turn, long, half, alpha, seed):
    """Un'asse spezzata: dritta, con le teste scheggiate e le venature."""
    c, s = math.cos(turn), math.sin(turn)
    along = (frame.px - x) * c + (frame.py - y) * s
    off = (frame.py - y) * c - (frame.px - x) * s
    end = long * (1.0 - 0.22 * np.abs(np.sin(off * 1.5 + seed * 2.0)))
    body = (np.abs(along) <= end) & (np.abs(off) <= half)
    frame.fill(body, 0, GREY, alpha)
    inner = (np.abs(along) <= end - 1.0) & (np.abs(off) <= half - 1.0)
    frame.fill(inner, 3, GREY, alpha)
    frame.fill(inner & (off * (1 if c >= 0 else -1) < -half * 0.25), 5, GREY, alpha)
    if half > 3.0:
        frame.fill(inner & (np.abs(np.sin(off * 1.3 + 0.12 * along + seed)) > 0.94), 2, GREY, alpha)


def tongue(frame, x, y, size, clock, alpha=1.0, lean=0.0):
    """Una fiammella a goccia, con la punta che ondeggia."""
    if size < 1.0:
        return
    for grow, step in ((1.0, 2), (0.8, 4), (0.56, 5), (0.3, 7)):
        r = size * 0.55 * grow
        tip = size * 1.75 * grow
        sway = size * 0.22 * math.sin(clock * 17.0) + lean
        frame.disc(x, y - r * 0.4, r, step, MAIN, alpha)
        frame.tri(x - r * 0.96, y - r * 0.6, x + r * 0.96, y - r * 0.6, x + sway, y - tip, step, MAIN, alpha)


# ---------------------------------------------------------------------------
# Nella partita
# ---------------------------------------------------------------------------

class TorchPass(Effect):
    """Pass the Torch: un colpo di fuoco corto e storto, e dalla botta si stacca una fiammella che sale e resta sospesa: e' per chi viene dopo."""

    RADIUS = 1.2
    SIZE = (72, 96)
    ORIGIN = (36, 78)
    SECONDS = 0.8
    HIT = 0.06
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        cx, cy = 0, -13
        u = t - self.HIT
        # Il colpo: una sferzata dal basso a sinistra, che si assottiglia.
        head, tail = ease_out(clamp01(t / 0.09)), clamp01((t - 0.12) / 0.14)
        gash(frame, cx - 21, cy + 13, cx + 19, cy - 13, 9.0, -7.0, head, tail)
        if 0.0 <= u < 0.1:
            star(frame, cx, cy, 9 - 70 * u)
            frame.glow(cx, cy, 20.0, 0.8 * (1.0 - u / 0.1))
        frame.ring(0, 0, 5 + 14 * ease_out(clamp01(u / 0.25)), 1.4, 4, MAIN, max(0.0, 0.9 - u / 0.3) if u > 0 else 0.0)
        # La fiammella che si passa.
        if u > 0.04:
            k = clamp01((u - 0.04) / 0.4)
            y = cy + 4 - 19 * ease_out(k)
            x = 5.0 * math.sin(k * 4.4)
            grown = min(1.0, (u - 0.04) / 0.1)
            alpha = 1.0 - clamp01((t - self.SECONDS + 0.14) / 0.13)
            for n in (3, 2, 1):
                late = clamp01(k - 0.09 * n)
                frame.disc(5.0 * math.sin(late * 4.4), cy + 4 - 19 * ease_out(late), 2.6 - 0.6 * n, 3 if n > 1 else 4, MAIN, 0.8 * (1.0 - k))
            tongue(frame, x, y, 9.0 * grown, t, alpha)
            frame.glow(x, y - 4, 16.0, 0.5 * alpha)


class TorchPass3D:
    """Pass the Torch: la sferzata e la fiammella in piedi, l'anello a terra e le braci."""

    RADIUS = TorchPass.RADIUS
    GROUND = "torch_pass3d_ground"
    BODY = "torch_pass3d_body"
    LIGHT = (0.7, 1.5, TorchPass.HIT, 0.6)

    @staticmethod
    def particles():
        r = Rng(801)
        out = Emitter()
        for _ in range(13):
            turn, push = around(r), r.range(50, 130)
            out.add(SPARK, (0, 12, 0), (math.cos(turn) * push, r.range(20, 110), math.sin(turn) * push), r.range(0.14, 0.3), delay=TorchPass.HIT)
        for _ in range(9):
            out.add(EMBER, (r.range(-5, 5), r.range(12, 26), r.range(-4, 4)), (r.range(-12, 12), r.range(30, 60), r.range(-12, 12)), r.range(0.35, 0.6), step=7, delay=r.range(0.12, 0.3), bounce=False)
        return out


class Whetstone(Effect):
    """Whetstone: una lama di luce fa un giro stretto attorno al mostro strisciando, e lascia un filo che brilla di scintille."""

    RADIUS = 2.6
    SIZE = (112, 100)
    ORIGIN = (56, 58)
    SECONDS = 0.6
    TURN = 0.3
    PREVIEW = "plain"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU * 0.94
        k = ease_out(clamp01(t / self.TURN))
        fade = 1.0 - clamp01((t - self.TURN - 0.05) / (self.SECONDS - self.TURN - 0.05))
        start = -2.5
        head = start + math.tau * k
        grounded = hasattr(frame, "begin_ground")
        if grounded:
            frame.begin_ground()
        # Il filo lasciato, sottile; davanti la striscia della lama, piu' larga.
        arc(frame, 0, 0, reach, start, max(math.tau * k - 0.01, 0.0), 1.4, 5, MAIN, 0.9 * fade, GROUND)
        for n in range(11):
            size = 1.0 - n / 11
            turn = head - 0.13 * n
            alpha = size * (1.0 if t < self.TURN else clamp01(1.0 - (t - self.TURN) / 0.1))
            arc(frame, 0, 0, reach - 3.5 * size, turn - 0.14, 0.15, 1.0 + 9.0 * size, 5 if n > 6 else 6 if n > 2 else 7, MAIN, alpha, GROUND)
            arc(frame, 0, 0, reach - 7.0 * size, turn - 0.14, 0.15, 1.0 + 2.4 * size, 3, MAIN, alpha, GROUND)
        if grounded:
            frame.end_ground()
        # Le strisciate: scintille lunghe che schizzano via dalla lama.
        for n in range(9):
            u = (t - n * self.TURN / 9) / 0.17
            if 0.0 <= u < 1.0:
                turn = start + math.tau * ease_out(n / 9)
                x, y = math.cos(turn) * reach, math.sin(turn) * reach * GROUND - 4
                dx, dy = -math.sin(turn), math.cos(turn) * GROUND
                far, near = 13 * ease_out(u), 13 * ease_out(max(u - 0.35, 0.0))
                capsule(frame, x + dx * near, y + dy * near - 5 * u, x + dx * far, y + dy * far - 7 * u, 0.9, 7, MAIN, 1.0 - u * 0.6)
        if self.TURN <= t < self.TURN + 0.16:
            # Il lampo del filo pronto.
            star(frame, math.cos(head) * reach, math.sin(head) * reach * GROUND - 5, 8 - 40 * (t - self.TURN))


class Whetstone3D:
    """Whetstone: il giro della lama a terra, le strisciate in piedi e la pioggia di scintille."""

    RADIUS = Whetstone.RADIUS
    GROUND = "whetstone3d_ground"
    BODY = "whetstone3d_body"
    LIGHT = (0.5, 1.6, 0.05, 0.4)

    @staticmethod
    def particles():
        r = Rng(802)
        out = Emitter()
        reach = Whetstone.RADIUS * PPU * 0.94
        for n in range(44):
            k = n / 44
            turn = -2.5 + math.tau * ease_out(k)
            push = r.range(70, 170)
            out.add(SPARK, (math.cos(turn) * reach, r.range(3, 9), math.sin(turn) * reach), (-math.sin(turn) * push + math.cos(turn) * 30, r.range(20, 110), math.cos(turn) * push + math.sin(turn) * 30), r.range(0.16, 0.36), ramp=r.pick([GREY, MAIN]), delay=k * Whetstone.TURN)
        return out


class Stampede(Effect):
    """Stampede: zampate pesanti una dopo l'altra lungo la corsa, a due a due; ognuna alza una corona di zolle, e dietro resta il polverone."""

    RADIUS = 8.0
    WIDTH = 2.0
    SIZE = (int(RADIUS * PPU) + 40, 48)
    ORIGIN = (10, 34)
    SECONDS = 0.62
    RUN = 0.3
    COUNT = 7
    FLAT = True
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        for k in range(self.COUNT):
            x = 10 + k * (length - 16) / (self.COUNT - 1)
            y = 6 if k % 2 else -4
            u = (t - k / self.COUNT * self.RUN) / 0.26
            if not 0.0 <= u < 1.0:
                continue
            out, alpha = ease_out(u), min(1.0, (1.0 - u) * 2.2)
            # La corona di zolle: cinque punte storte, le esterne piu' coricate.
            for n in range(-2, 3):
                lean = n * 0.5
                tall = (17 - 3.5 * abs(n)) * (0.4 + 0.6 * math.sin(min(out * 1.5, 1.0) * math.pi * 0.5)) * (1.0 - 0.6 * max(u - 0.5, 0.0) * 2)
                bx = x + n * (3.4 + 2.2 * out)
                tx, ty = bx + math.sin(lean) * tall, y - math.cos(lean) * tall
                for wide, step in ((3.2, 2), (2.1, 4), (0.9, 6)):
                    frame.tri(bx - wide, y, bx + wide, y, bx + (tx - bx) * (0.72 + 0.09 * wide), y + (ty - y) * (0.72 + 0.09 * wide), step, MAIN, alpha)
            if u < 0.3:
                capsule(frame, x - 9, y + 1, x + 9, y + 1, 1.6, 7, MAIN, 1.0 - u * 2)
        # I fili della corsa.
        head = length * clamp01(t / self.RUN)
        if t < self.RUN + 0.1:
            for y, late in ((-13, 14), (-7, 4), (1, 18)):
                a, b = max(head - late - 26, 0), max(head - late, 0)
                if b > a + 2:
                    frame.line(a, y, b, y, lambda u: 3 + int(u * 3.9), MAIN, 0.8)


def stampede_bits():
    r = Rng(803)
    out = Emitter()
    length = Stampede.RADIUS * PPU
    for _ in range(26):
        x = r.range(6, length)
        side = r.sign()
        out.add(DUST, (x, 3, side * r.range(4, 12)), (r.range(10, 50), r.range(8, 24), side * r.range(15, 45)), r.range(0.35, 0.6), r.range(2.4, 4.2), GREY, delay=x / length * Stampede.RUN)
    for _ in range(16):
        x = r.range(10, length)
        out.add(GRIT, (x, 3, r.range(-10, 10)), (r.range(-20, 60), r.range(70, 160), r.range(-60, 60)), r.range(0.3, 0.55), r.pick([1, 2]), step=r.pick([2, 3, 4]), delay=x / length * Stampede.RUN, shadow=True)
    return out


def root(frame, points, wide, alpha=1.0, steps=(1, 3, 5)):
    """Una radice: grossa in basso, sottile in punta, con la luce da un lato."""
    count = len(points) - 1
    for less, shift, step in ((1.0, 0.0, steps[0]), (0.68, -0.18, steps[1]), (0.26, -0.42, steps[2])):
        for k in range(count):
            (ax, ay), (bx, by) = points[k], points[k + 1]
            half = wide * (1.0 - 0.82 * k / count)
            capsule(frame, ax + shift * half, ay, bx + shift * half, by, max(half * less, 0.5), step, MAIN, alpha)


def climb(x, y, tall, curl, turns, upto):
    """I punti di una radice che esce dritta e si arriccia in cima."""
    out = [(x, y)]
    for k in range(1, 15):
        u = k / 14
        if u > upto:
            break
        bend = curl * u ** 2.2
        out.append((x + math.sin(bend * turns) * tall * 0.36 * u, y - tall * u * (1.0 - 0.16 * u * abs(curl))))
    return out


class Taproot(Effect):
    """Taproot: una radice grossa sbuca nel mezzo e altre cinque piccole sul bordo; lungo di loro sale una goccia di linfa chiara."""

    RADIUS = 2.2
    SIZE = (104, 108)
    ORIGIN = (52, 76)
    SECONDS = 0.95
    PREVIEW = "nature"
    SPOTS = ((0.86, 0.5, 10, 1.0), (0.84, 1.9, 9, -1.0), (0.88, 3.0, 11, -1.2), (0.85, 4.1, 8, 1.1), (0.87, 5.4, 10, 1.0))

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        sink = clamp01((t - 0.68) / 0.24)
        alpha = 1.0 - clamp01((t - 0.8) / 0.14)
        frame.ring(0, 0, reach * ease_out(clamp01(t / 0.18)), 1.6, 5, MAIN, 0.9 * (1.0 - clamp01((t - 0.3) / 0.4)))
        frame.disc(0, 0, 6 * ease_out(clamp01(t / 0.1)) * (1.0 - sink), 1, MAIN, 0.9, GROUND)
        roots = [(math.cos(turn) * far * reach, math.sin(turn) * far * reach * GROUND, tall, curl, 0.05 + 0.03 * n, 1.9) for n, (far, turn, tall, curl) in enumerate(self.SPOTS)]
        roots.append((0, 2, 24, 1.1, 0.0, 3.6))
        for x, y, tall, curl, late, wide in sorted(roots, key=lambda item: item[1]):
            up = ease_out(clamp01((t - late) / 0.13)) * (1.0 - sink)
            if up < 0.12:
                continue
            points = climb(x, y, tall * up, curl, 1.5, 1.0)
            root(frame, points, wide, alpha)
            # La linfa: una goccia chiara che sale lungo la radice.
            u = (t - late - 0.14) / 0.42
            if 0.0 <= u < 1.0:
                px, py = points[min(int(u * (len(points) - 1)), len(points) - 1)]
                frame.disc(px, py, wide * 0.5 + 0.8, 6, MAIN)
                frame.disc(px, py, wide * 0.26 + 0.4, 7, MAIN)
                frame.glow(px, py, 9.0 + wide, 0.4)


class Taproot3D:
    """Taproot: le radici in piedi, il bordo a terra, le zolle e la linfa che sale."""

    RADIUS = Taproot.RADIUS
    GROUND = "taproot3d_ground"
    BODY = "taproot3d_body"
    LIGHT = (0.4, 1.6, 0.15, 0.5)

    @staticmethod
    def particles():
        r = Rng(804)
        out = Emitter()
        for _ in range(16):
            turn = around(r)
            out.add(GRIT, (math.cos(turn) * 6, 2, math.sin(turn) * 6), (math.cos(turn) * r.range(30, 90), r.range(80, 180), math.sin(turn) * r.range(30, 90)), r.range(0.35, 0.6), r.pick([1, 2]), step=r.pick([2, 3]), shadow=True)
        for _ in range(12):
            turn, away = around(r), r.range(6, 30)
            out.add(EMBER, (math.cos(turn) * away, r.range(4, 20), math.sin(turn) * away), (-math.cos(turn) * 20, r.range(30, 70), -math.sin(turn) * 20), r.range(0.4, 0.7), step=7, delay=r.range(0.25, 0.5), bounce=False)
        return out


class Bloodletting(Effect):
    """Bloodletting: tre artigliate larghe si aprono ad arco e da ognuna il viola esce a gocce, che tornano verso chi graffia."""

    RADIUS = 3.2
    ANGLE = 120.0
    SIZE = (72, 112)
    ORIGIN = (8, 56)
    SECONDS = 0.62
    FLAT = True
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        half = math.radians(self.ANGLE / 2) * 0.92
        for n, share in enumerate((0.52, 0.74, 0.95)):
            u = t - 0.025 * n
            head, tail = ease_out(clamp01(u / 0.11)), clamp01((u - 0.16) / 0.2)
            if head <= tail or u <= 0:
                continue
            radius = reach * share
            for k in range(22):
                a, b = k / 22, (k + 1) / 22
                if a > head or b < tail:
                    continue
                turn = -half + 2 * half * a
                fat = (3.6 - 0.5 * n) * math.sin(math.pi * clamp01((a - tail) / max(head - tail, 0.05))) ** 0.7 + 0.4
                x, y = math.cos(turn) * radius, math.sin(turn) * radius
                frame.disc(x, y, fat, 2)
            for k in range(30):
                a = k / 30
                if a > head or a < tail:
                    continue
                turn = -half + 2 * half * a
                fat = (3.6 - 0.5 * n) * math.sin(math.pi * clamp01((a - tail) / max(head - tail, 0.05))) ** 0.7
                frame.disc(math.cos(turn) * (radius - 0.5), math.sin(turn) * (radius - 0.5), fat * 0.62, 5)
                frame.disc(math.cos(turn) * (radius - 0.8), math.sin(turn) * (radius - 0.8), fat * 0.26, 7)
        # Le gocce che tornano: partono dai tagli e accelerano verso il mostro.
        for n in range(8):
            u = (t - 0.14 - 0.018 * (n * 3 % 8)) / 0.4
            if not 0.0 <= u < 1.0:
                continue
            turn = -half * 0.85 + 1.7 * half * n / 7
            far = reach * (0.9 - 0.13 * (n % 3)) * (1.0 - u ** 1.8) + 3
            x, y = math.cos(turn) * far, math.sin(turn) * far * (1.0 - 0.5 * u)
            size = 2.4 * min(1.0, u * 6)
            capsule(frame, x, y, x + math.cos(turn) * (3 + 9 * u), y + math.sin(turn) * (3 + 9 * u), size * 0.6, 3)
            frame.disc(x, y, size, 5)
            frame.put(x - 0.5, y - 0.5, 7)
        if t > 0.4:
            k = clamp01((t - 0.4) / 0.2)
            frame.glow(4, 0, 15.0, 0.7 * math.sin(k * math.pi))


def bloodletting_bits():
    r = Rng(805)
    out = Emitter()
    for _ in range(18):
        a, far = r.range(-0.95, 0.95), r.range(24, 48)
        pull = r.range(70, 130)
        out.add(EMBER, (math.cos(a) * far, r.range(6, 16), math.sin(a) * far), (-math.cos(a) * pull, r.range(10, 50), -math.sin(a) * pull), r.range(0.25, 0.42), step=r.pick([5, 6, 7]), delay=r.range(0.1, 0.24), bounce=False)
    for _ in range(10):
        a = r.range(-0.95, 0.95)
        out.add(SPARK, (math.cos(a) * 38, 11, math.sin(a) * 38), (math.cos(a) * r.range(20, 80), r.range(10, 80), math.sin(a) * r.range(20, 80)), r.range(0.12, 0.24), delay=0.06)
    return out


def live_points(seed, x0, y0, x1, y1, beat, parts, jag):
    """Il filo: fermo agli estremi, trema a ogni battito."""
    still = zigzag(seed, x0, y0, x1, y1, jag, parts)
    moved = zigzag(seed + 31 * (beat % 4 + 1), x0, y0, x1, y1, jag * 0.55, parts)
    return [((ax * 2 + bx) / 3, (ay * 2 + by) / 3) for (ax, ay), (bx, by) in zip(still, moved)]


def live(frame, points, gone, burst):
    """Il filo acceso: alone scuro, corpo, anima bianca. burst (0-1): quanto e' grosso il colpo di lancio."""
    alpha = 1.0 - gone
    for half, step in ((1.7 + 2.4 * burst, 3), (0.9 + 1.5 * burst, 5)):
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            capsule(frame, ax, ay, bx, by, half, step, MAIN, alpha)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        frame.line(ax, ay, bx, by, 7, MAIN, alpha)


class LiveWire(Lasting):
    """Live Wire: una saetta corre dritta e resta accesa per terra: un filo sottile che trema, con una scintilla che lo percorre."""

    RADIUS = 8.0
    WIDTH = 0.7
    SIZE = (int(RADIUS * PPU) + 24, 40)
    ORIGIN = (10, 26)
    INTRO = 0.2
    LOOP = 0.8
    SECONDS = 1.25
    FLAT = True
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        _, phase, gone = loop_times(self)
        burst = clamp01(1.0 - t / 0.16)
        beat = int(phase * 8) if t >= self.INTRO else int(t * 24)
        points = live_points(41, 0, 0, length, 0, beat, 15, 4.5)
        head = length * clamp01(t / 0.07)
        points = [p for p in points if p[0] <= head + 1]
        if len(points) < 2:
            return
        live(frame, points, gone, burst)
        # La scintilla che corre avanti e indietro, e le scariche corte verso l'alto.
        if t >= self.INTRO and gone <= 0.0:
            at = 1.0 - abs(2.0 * phase - 1.0)
            x, y = points[min(int(at * (len(points) - 1)), len(points) - 1)]
            star(frame, x, y, 4)
            frame.glow(x, y, 9.0, 0.5)
        for n in range(5):
            if (beat + n * 3) % 5 == 0:
                x, y = points[(n * 3 + beat) % len(points)]
                tip = zigzag(60 + n + beat, x, y, x + (4 if n % 2 else -4), y - 11, 2.5, 3)
                for (ax, ay), (bx, by) in zip(tip, tip[1:]):
                    frame.line(ax, ay, bx, by, 6, MAIN, 1.0 - gone)


def live_wire_bits():
    r = Rng(806)
    out = Emitter()
    length = LiveWire.RADIUS * PPU
    for _ in range(9):
        x = r.range(4, length)
        out.add(SPARK, (x, 3, 0), (r.range(-40, 40), r.range(30, 90), r.range(-40, 40)), r.range(0.1, 0.22), delay=r.range(0.0, 0.7))
    return out


class LiveRing(Lasting):
    """Live Wire in cerchio: lo stesso filo sottile chiuso attorno al mostro."""

    RADIUS = 3.0
    SIZE = (124, 112)
    ORIGIN = (62, 60)
    INTRO = 0.2
    LOOP = 0.8
    SECONDS = 1.25
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        _, phase, gone = loop_times(self)
        burst = clamp01(1.0 - t / 0.16)
        beat = int(phase * 8) if t >= self.INTRO else int(t * 24)
        reach = self.RADIUS * PPU * 0.97 * (0.4 + 0.6 * ease_out(clamp01(t / 0.12)))
        still, state = np.random.RandomState(47), np.random.RandomState(50 + beat % 4)
        points = []
        for k in range(26):
            far = reach + still.uniform(-2.6, 2.6) + state.uniform(-1.4, 1.4)
            turn = math.tau * k / 26
            points.append((math.cos(turn) * far, math.sin(turn) * far * GROUND))
        points.append(points[0])
        if hasattr(frame, "begin_ground"):
            frame.begin_ground()
        live_flat = [(x, y) for x, y in points]
        for half, step in ((1.6 + 2.0 * burst, 3), (0.9 + 1.2 * burst, 5)):
            for (ax, ay), (bx, by) in zip(live_flat, live_flat[1:]):
                squash = GROUND if hasattr(frame, "begin_ground") and frame.part == "ground" else 1.0
                capsule(frame, ax, ay / squash, bx, by / squash, half, step, MAIN, 1.0 - gone)
        for (ax, ay), (bx, by) in zip(live_flat, live_flat[1:]):
            frame.line(ax, ay, bx, by, 7, MAIN, 1.0 - gone)
        if hasattr(frame, "end_ground"):
            frame.end_ground()
        for n in range(3):
            x, y = points[(int(phase * 26) + n * 9) % 26]
            if t >= self.INTRO and gone <= 0.0:
                star(frame, x, y - 2, 4)
                tip = zigzag(70 + n + beat, x, y - 2, x + (3 if n % 2 else -3), y - 13, 2.5, 3)
                for (ax, ay), (bx, by) in zip(tip, tip[1:]):
                    frame.line(ax, ay, bx, by, 6, MAIN)


class LiveRing3D:
    """Live Wire in cerchio: il filo a terra, le scariche in piedi e le scintille, a ogni giro."""

    RADIUS = LiveRing.RADIUS
    GROUND = "live_ring3d_ground"
    BODY = "live_ring3d_body"
    REPEAT = LiveRing.LOOP

    @staticmethod
    def particles():
        r = Rng(807)
        out = Emitter()
        for _ in range(9):
            turn = around(r)
            out.add(SPARK, (math.cos(turn) * 46, 3, math.sin(turn) * 46), (r.range(-40, 40), r.range(30, 90), r.range(-40, 40)), r.range(0.1, 0.22), delay=r.range(0.0, 0.7))
        return out


class Flotsam(Effect):
    """Flotsam: un'onda larga e bassa corre fino in fondo con la cresta di schiuma, e in mezzo rotolano pezzi di legno e foglie."""

    RADIUS = 8.0
    WIDTH = 3.0
    SIZE = (int(RADIUS * PPU) + 40, 64)
    ORIGIN = (14, 32)
    SECONDS = 0.8
    RUN = 0.5
    FLAT = True
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        half = self.WIDTH * PPU * 0.5
        k = clamp01(t / self.RUN)
        head = 10 + (length - 10) * (1.0 - (1.0 - k) ** 1.6)
        fade = 1.0 - clamp01((t - self.RUN) / (self.SECONDS - self.RUN))
        x, y = frame.px, frame.py
        # Il fronte e' un po' bombato; dietro l'acqua si assottiglia a strisce.
        front = head - 9.0 * (np.abs(y) / half) ** 2
        behind = front - x
        across = np.abs(y) <= half * np.clip(1.05 - 0.1 * np.sin(x * 0.17 + t * 9), 0, 1)
        long = 46.0
        water = across & (behind >= 0) & (behind <= long)
        ripple = np.sin(behind * 0.42 - np.abs(y) * 0.16 + t * 5)
        frame.fill(water & (behind < 26), 3, MAIN, 0.85 * fade)
        frame.fill(water & (behind >= 26), 2, MAIN, 0.42 * fade)
        frame.fill(water & (ripple > 0.62) & (behind > 9), 5, MAIN, fade)
        frame.fill(water & (behind < 9), 5, MAIN, fade)
        frame.fill(water & (behind < 5.5 + 1.6 * np.sin(y * 0.7 + t * 16)), 7, MAIN, fade)
        for n in range(9):
            fy = -half + 2 * half * (n + 0.5) / 9
            fx = head - 9.0 * (abs(fy) / half) ** 2 + 1.0 + 1.5 * math.sin(t * 15 + n * 2)
            frame.disc(fx, fy, 2.0 + 1.0 * abs(math.sin(n * 1.7 + t * 9)), 7, MAIN, fade)
        # I relitti: assi e foglie che girano con la corrente.
        for n, (by, back, size) in enumerate(((-13, 15, 6), (3, 21, 7), (13, 12, 5), (-4, 30, 5))):
            turn = n * 1.3 + t * (5 if n % 2 else -4)
            px, py = head - back, by + 2 * math.sin(t * 11 + n)
            if px < 4:
                continue
            plank(frame, px, py, turn, size, 2.4, fade, n)


class Flotsam3D:
    """Flotsam: l'onda a terra, e gli spruzzi che saltano dalla cresta mentre corre."""

    RADIUS = Flotsam.RADIUS
    GROUND = "flotsam"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(808)
        out = Emitter()
        length = Flotsam.RADIUS * PPU
        for _ in range(44):
            k = r.range(0.05, 1.0)
            x = 10 + (length - 10) * (1.0 - (1.0 - k) ** 1.6)
            out.add(GRIT, (x, 3, r.range(-22, 22)), (r.range(40, 120), r.range(50, 130), r.range(-25, 25)), r.range(0.25, 0.45), r.pick([1, 1, 2]), step=r.pick([5, 6, 7]), delay=k * Flotsam.RUN, bounce=False)
        return out


class HitAndRun(Effect):
    """Hit and Run: due tagli secchi a croce, uno per andata e uno per ritorno, e una scia curva che se ne va da dove e' venuta."""

    RADIUS = 1.5
    SIZE = (96, 80)
    ORIGIN = (52, 56)
    SECONDS = 0.55
    BACK = 0.12
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        cx, cy = 0, -13
        thin = ((1.0, 3), (0.66, 5), (0.3, 7))
        gash(frame, cx - 24, cy - 13, cx + 22, cy + 12, 8.0, 5.0, ease_out(clamp01(t / 0.07)), clamp01((t - 0.12) / 0.14), 1.0, thin)
        u = t - self.BACK
        if u > 0:
            gash(frame, cx + 21, cy - 14, cx - 25, cy + 12, 8.0, -5.0, ease_out(clamp01(u / 0.07)), clamp01((u - 0.1) / 0.16), 1.0, thin)
        for late in (0.05, self.BACK + 0.05):
            v = t - late
            if 0.0 <= v < 0.09:
                star(frame, cx, cy, 10 - 80 * v)
                frame.glow(cx, cy, 18.0, 0.7 * (1.0 - v / 0.09))
        # La ritirata: tre fili bassi che scappano a sinistra, e i loro sbuffi.
        if u > 0.04:
            k = clamp01((u - 0.04) / 0.28)
            for n, y in enumerate((-20, -11, -3)):
                far, near = 12 + 34 * ease_out(k), 8 + 34 * ease_out(max(k - 0.35, 0.0))
                if far > near + 1:
                    capsule(frame, -near, y, -far, y - 1, 1.0, 6 if n == 1 else 4, MAIN, 1.0 - k * 0.7)
        frame.ring(0, 0, 6 + 14 * ease_out(clamp01(t / 0.3)), 1.3, 4, MAIN, 0.8 * max(0.0, 1.0 - t / 0.35))


class HitAndRun3D:
    """Hit and Run: i due tagli in piedi, l'anello corto a terra, le schegge e la polvere della ritirata."""

    RADIUS = HitAndRun.RADIUS
    GROUND = "hit_and_run3d_ground"
    BODY = "hit_and_run3d_body"
    LIGHT = (0.45, 1.2, 0.05, 0.25)

    @staticmethod
    def particles():
        r = Rng(809)
        out = Emitter()
        for late in (0.05, HitAndRun.BACK + 0.05):
            for _ in range(9):
                turn, push = around(r), r.range(60, 150)
                out.add(SPARK, (0, 13, 0), (math.cos(turn) * push, r.range(10, 100), math.sin(turn) * push), r.range(0.12, 0.26), delay=late)
        for _ in range(8):
            out.add(DUST, (r.range(-14, 0), 2, r.range(-5, 5)), (-r.range(30, 80), r.range(4, 14), r.range(-15, 15)), r.range(0.25, 0.42), r.range(1.8, 2.8), GREY, delay=HitAndRun.BACK + 0.06)
        return out


MIXED_SHEETS = {}
MIXED_VOLUMES = {}
for _name, _sheet, _volume in (("torch_pass", TorchPass, TorchPass3D), ("whetstone", Whetstone, Whetstone3D), ("taproot", Taproot, Taproot3D),
                               ("hit_and_run", HitAndRun, HitAndRun3D), ("live_ring", LiveRing, LiveRing3D)):
    MIXED_SHEETS[_name] = _sheet
    MIXED_SHEETS[_name + "3d_ground"] = part(_sheet, "ground")
    MIXED_SHEETS[_name + "3d_body"] = part(_sheet, "body")
    MIXED_VOLUMES[_name + "3d"] = _volume
for _name, _sheet, _lift, _shadow, _bits, _light in (("stampede", Stampede, 8, 4.0, stampede_bits, None),
                                                     ("bloodletting", Bloodletting, 11, 5.0, bloodletting_bits, None),
                                                     ("live_wire", LiveWire, 2, 0.0, live_wire_bits, None)):
    MIXED_SHEETS[_name] = _sheet
    MIXED_SHEETS[_name + "3d_one"] = stood(_sheet)
    MIXED_VOLUMES[_name + "3d"] = span_volume(_sheet.__name__ + "3D", _sheet.__doc__, _name + "3d_one", _sheet.RADIUS, _lift, _shadow, _bits, _light)
MIXED_VOLUMES["live_wire3d"].REPEAT = LiveWire.LOOP
MIXED_SHEETS["flotsam"] = Flotsam
MIXED_VOLUMES["flotsam3d"] = Flotsam3D

MIXED_LINKS = {
    "fire/pass_the_torch": "torch_pass", "metal/whetstone": "whetstone", "body/stampede": "stampede", "nature/taproot": "taproot",
    "corruption/bloodletting": "bloodletting", "lightning/live_wire": "live_wire", "water/flotsam": "flotsam", "body/hit_and_run": "hit_and_run",
}
# Non sono di una mossa sola: il filo in cerchio lo mette l'alterazione di Live Wire.
MIXED_EXTRA_LIBRARY = ["live_ring"]


# ---------------------------------------------------------------------------
# Nel duello, addosso al boss
# ---------------------------------------------------------------------------

class TorchHit(Hit):
    """Pass the Torch: una sferzata di fuoco attraversa il petto del boss, e dalla botta si alza una fiaccola che resta accesa, in attesa."""

    BITE = 0.1
    SECONDS = 1.0

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head, tail = ease_out(clamp01(self.t / 0.14)), clamp01((self.t - 0.2) / 0.2)
        gash(frame, -58, CHEST + 40, 50, CHEST - 34, 24.0, -18.0, head, tail, 1.0, HOT)
        pop(frame, 0, CHEST + 2, u, 28, 46.0)
        if u > 0.05:
            k = clamp01((u - 0.05) / 0.45)
            x, y = -26 + 8 * math.sin(k * 4.0), CHEST + 6 - 38 * ease_out(k)
            grown = clamp01((u - 0.05) / 0.12)
            tongue(frame, x - 9 * grown, y + 8, 13 * grown, self.t + 0.13, alpha, -3.0)
            tongue(frame, x + 9 * grown, y + 9, 12 * grown, self.t + 0.21, alpha, 3.0)
            tongue(frame, x, y + 11, 27 * grown, self.t, alpha)
            frame.glow(x, y - 8, 34.0, 0.55 * alpha)

    @staticmethod
    def particles():
        return join(spray(811, 30, 0, 50, (60, 170), (-20, 170), 0.1, side=60), spray(812, 16, -26, 70, (8, 30), (40, 100), 0.3, EMBER, steps=(6, 7), life=(0.4, 0.8), size=(1, 2)))


class WhetstoneHit(Hit):
    """Whetstone: una lama lunga striscia sul fianco del boss dall'alto in basso e poi risale, tirando due file di scintille."""

    BITE = 0.1
    SECONDS = 0.8
    BEATS = (0.2,)
    PREVIEW = "plain"

    def draw(self, frame):
        for late, (x0, y0, x1, y1), bend in ((0.0, (-44, CHEST - 40, 30, CHEST + 38), 12.0), (0.2, (34, CHEST + 34, -34, CHEST - 44), 12.0)):
            u = self.t - late
            if u <= 0.0:
                continue
            head, tail = clamp01(u / 0.16), clamp01((u - 0.16) / 0.24)
            gash(frame, x0, y0, x1, y1, 15.0, bend, ease_out(head), tail, 1.0, ((1.0, 2), (0.7, 5), (0.34, 7)))
            # Dove passa la lama, le strisciate lunghe.
            for n in range(9):
                v = (u - 0.02 - n * 0.016) / 0.2
                if 0.0 <= v < 1.0:
                    s = (n + 0.5) / 9
                    sx, sy = x0 + (x1 - x0) * s, y0 + (y1 - y0) * s
                    dx, dy = (x1 - x0) / 108.0, (y1 - y0) / 108.0
                    far, near = 34 * ease_out(v), 34 * ease_out(max(v - 0.4, 0.0))
                    fan = (n % 3 - 1) * 0.35
                    capsule(frame, sx + (dx - dy * fan) * near, sy + (dy + dx * fan) * near, sx + (dx - dy * fan) * far, sy + (dy + dx * fan) * far, 1.5, 6, MAIN, 1.0 - v * 0.6)
            pop(frame, (x0 + x1) / 2, (y0 + y1) / 2, u - self.BITE, 22, 38.0)

    @staticmethod
    def particles():
        return join(spray(813, 30, 0, 50, (60, 150), (-120, 40), 0.1, ramp=GREY, side=60), spray(814, 30, 0, 54, (60, 150), (40, 190), 0.3, ramp=GREY, side=-40))


class StampedeHit(Hit):
    """Stampede: quattro zampate pesanti salgono addosso al boss, una piu' in alto dell'altra; ognuna lo ammacca, lo crepa e fa saltare una corona di zolle."""

    BITE = 0.08
    SECONDS = 0.95
    BEATS = (0.11, 0.22, 0.34)
    PREVIEW = "earth"
    STEPS = ((-22, -18, 17.0), (15, -38, 19.0), (-15, -60, 20.0), (8, -80, 26.0))

    def draw(self, frame):
        for n, (x, y, size) in enumerate(self.STEPS):
            u = self.t - self.BITE - (0.0 if n == 0 else self.BEATS[n - 1])
            if u < 0.0:
                continue
            k, alpha = ease_out(clamp01(u / 0.14)), 1.0 - clamp01((u - 0.26) / 0.18)
            if alpha <= 0.0:
                continue
            state = np.random.RandomState(815 + n)
            # Le crepe, poi l'ammaccatura col bordo sbeccato.
            for m in range(8):
                turn = math.tau * (m + state.uniform(-0.3, 0.3)) / 8
                far = size * (1.0 + 0.75 * k * state.uniform(0.6, 1.2))
                line = zigzag(830 + n * 9 + m, x + math.cos(turn) * size * 0.4, y + math.sin(turn) * size * 0.33, x + math.cos(turn) * far, y + math.sin(turn) * far * 0.8, 3.0, 4)
                for (ax, ay), (bx, by) in zip(line, line[1:]):
                    capsule(frame, ax, ay, bx, by, 1.6, 1, MAIN, alpha)
                    frame.line(ax, ay - 1, bx, by - 1, 5, MAIN, alpha)
            dist, angle = frame.polar(x, y, 0.8)
            rough = 1.0 + 0.1 * np.sin(angle * 5 + n) + 0.07 * np.sin(angle * 11 + 2 * n)
            for share, step in ((0.72, 5), (0.6, 2), (0.42, 1)):
                frame.fill(dist <= size * share * k * rough, step, MAIN, alpha)
            # La corona di zolle appuntite, che si apre e ricade.
            for m in range(9):
                turn = -math.pi * (m + 0.5) / 9
                near, far = size * (0.7 + 0.25 * k), size * (0.95 + (0.75 + 0.25 * (m % 2)) * k)
                wide = 4.2 * (1.0 - 0.5 * clamp01(u / 0.3))
                cx, cy, sx, sy = math.cos(turn), math.sin(turn) * 0.95, -math.sin(turn) * wide, math.cos(turn) * wide
                bx, by, tx, ty = x + cx * near, y + cy * near, x + cx * far, y + cy * far
                frame.tri(bx - sx, by - sy, bx + sx, by + sy, tx, ty, 2, MAIN, alpha)
                frame.tri(bx - sx * 0.5, by - sy * 0.5, bx + sx * 0.6, by + sy * 0.6, bx + (tx - bx) * 0.8, by + (ty - by) * 0.8, 5, MAIN, alpha)
            pop(frame, x, y, u, 26 if n == 3 else 16, 36.0)

    @staticmethod
    def particles():
        beats = (0.0,) + StampedeHit.BEATS
        return join(*[spray(820 + n, 16, x, -y, (50, 140), (10, 170), StampedeHit.BITE + beats[n], GRIT, steps=(2, 3, 4), life=(0.35, 0.7), size=(1, 2, 3)) for n, (x, y, _s) in enumerate(StampedeHit.STEPS)])


class TaprootHit(Hit):
    """Taproot: tre radici grosse escono ai piedi del boss, gli si avvolgono addosso e la linfa chiara scende a bere dal petto fino a terra."""

    SIZE = (176, 144)
    ORIGIN = (88, 132)
    BITE = 0.16
    SECONDS = 1.1
    PREVIEW = "nature"

    def draw(self, frame):
        t, alpha = self.t, self.shown()
        paths, pieces = [], []
        for n, (start, turns, tall, late, wide) in enumerate(((0.55, 1.35, 88, 0.0, 8.5), (0.02, -1.2, 70, 0.03, 7.5), (0.3, 0.8, 44, 0.06, 6.0))):
            up = ease_out(clamp01((t - late) / 0.18))
            points = []
            for k in range(int(130 * up) + 1):
                u = k / 130
                # Escono larghe da terra e salgono girandogli attorno: davanti piene, dietro spente.
                turn = math.tau * (start + turns * u)
                rx = 46 - 16 * u
                points.append((math.cos(turn) * rx, 6 - tall * u ** 0.85 + math.sin(turn) * 9, math.sin(turn), wide * (1.0 - 0.8 * u)))
            if len(points) > 2:
                paths.append(([(x, y) for x, y, _z, _r in points], wide))
                pieces += [(front, points) for front in (False, True)]
        for front, points in sorted(pieces, key=lambda item: item[0]):
            for less, shift, step in ((1.0, 0.0, 1), (0.7, 0.2, 3 if front else 2), (0.28, 0.45, 5 if front else 3)):
                for x, y, z, r in points:
                    if (z >= -0.1) == front:
                        frame.disc(x, y - r * shift, max(r * less, 0.7), step, MAIN, alpha if front else alpha * 0.8)
        u = self.after()
        pop(frame, 0, CHEST, u, 24, 42.0)
        if u > 0.08:
            for n, (points, wide) in enumerate(paths):
                for drop in range(3):
                    v = (u - 0.08 - 0.13 * drop - 0.04 * n) / 0.42
                    if 0.0 <= v < 1.0:
                        x, y = points[int((1.0 - v) * (len(points) - 1))]
                        frame.disc(x, y, wide * 0.62, 6, MAIN, alpha)
                        frame.disc(x, y, wide * 0.36, 7, MAIN, alpha)
                        frame.glow(x, y, 16.0, 0.35 * alpha)

    @staticmethod
    def particles():
        return join(spray(831, 26, 0, 6, (40, 110), (90, 220), 0.02, GRIT, steps=(2, 3), life=(0.4, 0.7), size=(1, 2, 3)), spray(832, 18, 0, 50, (20, 70), (-20, 60), 0.24, EMBER, steps=(6, 7), life=(0.4, 0.8), size=(1, 2)))


class BloodlettingHit(Hit):
    """Bloodletting: tre artigliate profonde aprono il petto del boss, e il viola ne esce a fiotti che piegano verso chi ha graffiato."""

    BITE = 0.1
    SECONDS = 1.05
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        for n in range(3):
            shift = -20 + 20 * n
            head, tail = ease_out(clamp01((t - 0.02 * n) / 0.12)), clamp01((t - 0.5 - 0.03 * n) / 0.3)
            gash(frame, 18 + shift, CHEST - 42, -20 + shift, CHEST + 34, 11.0, 8.0, head, tail, 1.0, ((1.0, 1), (0.7, 4), (0.32, 7)))
        u = self.after()
        pop(frame, 0, CHEST, u, 26, 44.0)
        for n in range(11):
            v = (u - 0.08 - 0.035 * n) / 0.44
            if not 0.0 <= v < 1.0:
                continue
            x0, y0 = -18 + 18 * (n % 3), CHEST - 22 + 11 * (n % 5)
            k = v ** 1.5
            x = x0 + (MUZZLE[0] - x0) * k
            y = y0 + (MUZZLE[1] - 14 - y0) * k - 26 * math.sin(math.pi * k)
            back = max(k - 0.1, 0.0)
            bx = x0 + (MUZZLE[0] - x0) * back
            by = y0 + (MUZZLE[1] - 14 - y0) * back - 26 * math.sin(math.pi * back)
            size = (5.0 if n % 2 else 3.8) * min(1.0, v * 6, (1.0 - v) * 5 + 0.4)
            capsule(frame, bx, by, x, y, size * 0.62, 3)
            frame.disc(x, y, size, 2)
            frame.disc(x, y, size * 0.78, 4)
            frame.disc(x - size * 0.25, y - size * 0.25, size * 0.34, 7)

    @staticmethod
    def particles():
        return join(spray(841, 26, 0, 52, (50, 140), (-20, 140), 0.1, side=30), spray(842, 18, -8, 50, (10, 50), (10, 90), 0.22, EMBER, steps=(4, 5, 6), side=-90, life=(0.35, 0.6), size=(1, 2)))


class LiveWireHit(Shot):
    """Live Wire: la saetta corre rasoterra, prende il boss alle caviglie e gli si arrampica addosso; per terra il filo resta acceso."""

    BITE = 0.08
    SECONDS = 0.95
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        beat = int(t * 24)
        fade = 1.0 - clamp01((t - 0.7) / 0.22)
        points = live_points(43, MUZZLE[0] - 10, 2, 78, 4, beat, 17, 5.0)
        head = -90 + 176 * clamp01(t / 0.1)
        points = [p for p in points if p[0] <= head]
        if len(points) > 1:
            live(frame, points, 1.0 - fade, 0.5 + 0.7 * clamp01(1.0 - t / 0.2))
        u = self.after()
        if 0.0 <= u < 0.42:
            show = 1.0 - clamp01((u - 0.2) / 0.2)
            top = -90 * ease_out(clamp01(u / 0.14))
            for n, x in enumerate((-20, 16)):
                lightning(frame, 850 + n + beat * 3, x, 0, x * 0.3, top, 11.0, 8, 3.0 - n * 0.6, show)
        pop(frame, -4, -10, u, 22, 40.0)

    @staticmethod
    def particles():
        return join(spray(851, 26, 0, 8, (60, 170), (20, 170), 0.08, side=40), spray(852, 16, 0, 50, (40, 120), (-30, 120), 0.2, life=(0.15, 0.35)))


class LiveWireSnap(Snap):
    """Il filo che il boss ritocca: sotto il suo piede la corrente gli risale le gambe a spirale."""

    SIZE = (176, 128)
    ORIGIN = (88, 116)
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        beat = int(t * 24)
        out, _shut, alpha = self.times()
        u = t - self.BITE
        wide = 82 * out
        live(frame, live_points(45, -wide, 2, wide, 3, beat, 17, 4.5), 1.0 - alpha, 0.15 + (0.9 * clamp01(1.0 - u / 0.2) if u > 0 else 0.0))
        if 0.0 <= u < 0.6:
            show = 1.0 - clamp01((u - 0.35) / 0.24)
            top = -84 * ease_out(clamp01(u / 0.16))
            for n, x in enumerate((-22, 0, 20)):
                lightning(frame, 860 + n * 5 + beat * 3, x, 0, x * 0.4 + 8 * math.sin(beat + n), top * (1.0 - 0.15 * (n % 2)), 12.0, 8, 3.2 - 0.6 * n, show)
            pop(frame, 0, -14, u, 28, 50.0)

    @staticmethod
    def particles():
        return join(spray(861, 34, 0, 8, (70, 190), (30, 200), Snap.BITE), spray(862, 14, 0, 56, (40, 130), (-30, 120), Snap.BITE + 0.14, life=(0.15, 0.35)))


class FlotsamHit(Shot):
    """Flotsam: una mareggiata bassa e larga travolge il boss fino alla vita e gli scaraventa addosso tutto quello che porta: assi, pietre, foglie."""

    SIZE = (230, 150)
    ORIGIN = (115, 138)
    BITE = 0.16
    SECONDS = 1.05
    BEATS = (0.13, 0.26)
    PREVIEW = "water"
    WRECKS = ((-10, -44, 0.0, 15), (12, -66, 0.13, 17), (-6, -84, 0.26, 14), (20, -34, 0.07, 11), (-24, -62, 0.2, 12))

    def draw(self, frame):
        t, u = self.t, self.after()
        fade = 1.0 - clamp01((t - 0.72) / 0.3)
        crest = -96 + 96 * clamp01(t / self.BITE) + 70 * ease_out(clamp01(u / 0.6)) * (u > 0)
        high = 58 * ease_out(clamp01(t / 0.14)) * (1.0 - 0.72 * clamp01((u - 0.12) / 0.5))
        x, y = frame.px, frame.py
        back = np.clip((crest - x) / 120.0, 0, 1)
        top = high * (1 - back) ** 0.7 * np.where(x > crest, np.clip(1 - (x - crest) / 16, 0, 1) ** 0.5, 1) * (0.92 + 0.08 * np.sin(x * 0.16 - t * 15))
        deep = y + top
        water = (deep >= 0) & (y <= 2 + 2.5 * np.sin(x * 0.2 + t * 9) + 1.5 * np.sin(x * 0.47)) & (top > 2)
        frame.fill(water, 3, MAIN, fade)
        ribs = np.sin((x - crest) * 0.13 + deep * 0.3 - t * 9)
        frame.fill(water & (ribs > 0.4), 4, MAIN, fade)
        frame.fill(water & (ribs < -0.78), 2, MAIN, fade)
        frame.fill(water & (deep < 7), 5, MAIN, fade)
        frame.fill(water & (deep < 3.4), 7, MAIN, fade)
        state = np.random.RandomState(871)
        for k in range(20):
            s = k / 19
            fx = crest + 12 - 60 * s
            h = high * (max(1 - max(crest - fx, 0) / 120, 0) ** 0.7)
            frame.disc(fx, -h + state.uniform(-3, 4) + (9 if fx > crest else 0), state.uniform(2.5, 5.0) * (1 - 0.5 * s), 7 if k % 3 else 6, MAIN, fade)
        # La spuma ai piedi: l'acqua si apre a terra, non finisce con un taglio dritto.
        for k in range(22):
            fx = crest + 8 - 118 * (k + state.uniform(-0.4, 0.4)) / 21
            big = state.uniform(2.5, 5.5) * clamp01(high / 20) * (0.75 + 0.25 * math.sin(t * 14 + k))
            fy = 3 + state.uniform(-1.5, 4)
            frame.disc(fx, fy, big * 1.25, 4, MAIN, fade, 0.6)
            frame.disc(fx, fy - 1, big, 6 if k % 3 else 7, MAIN, fade, 0.6)
        # Quello che porta: vola dall'onda addosso al boss, batte e rimbalza.
        for n, (tx, ty, late, size) in enumerate(self.WRECKS):
            v = t - self.BITE - late
            come = clamp01((v + 0.16) / 0.16)
            if v < -0.16:
                continue
            fly = clamp01(v / 0.34)
            px = -78 + (tx + 78) * come - 34 * ease_out(fly) * (1 if n % 2 else 0.6)
            py = -34 + (ty + 34) * come + 60 * fly * fly - 12 * math.sin(math.pi * min(fly, 1.0))
            turn = n * 1.1 + come * 4 - fly * 5
            show = 1.0 - clamp01((v - 0.24) / 0.12)
            plank(frame, px, py, turn, size, 5.0, show, n)
        for (tx, ty, _l, _s), beat in zip(self.WRECKS, (0.0,) + self.BEATS):
            pop(frame, tx, ty, u - beat, 20, 34.0)

    @staticmethod
    def particles():
        return join(spray(872, 40, 0, 40, (60, 170), (0, 210), 0.16, side=90, steps=(5, 6, 7), size=(1, 2), life=(0.4, 0.8)), spray(873, 18, 0, 60, (50, 130), (20, 160), 0.3, GRIT, GREY, (3, 4, 5), side=20, life=(0.4, 0.7), size=(1, 2, 3)))


class HitRunHit(Hit):
    """Hit and Run: un taglio all'andata e uno al ritorno, a croce sul petto del boss, e la scia che schizza via verso la squadra."""

    BITE = 0.08
    SECONDS = 0.75
    BEATS = (0.16,)

    def draw(self, frame):
        for late, ends, bend in ((0.0, (-52, CHEST - 32, 48, CHEST + 30), 12.0), (0.16, (46, CHEST - 34, -56, CHEST + 34), -12.0)):
            u = self.t - late
            gash(frame, *ends, 19.0, bend, ease_out(clamp01(u / 0.1)), clamp01((u - 0.16) / 0.2), 1.0, ((1.0, 2), (0.7, 5), (0.34, 7)))
            pop(frame, 0, CHEST, u - self.BITE, 28 if late else 20, 44.0)
        u = self.after(0.18)
        if u > 0.0:
            k = clamp01(u / 0.3)
            for n, (y, lean) in enumerate(((-66, 8), (-48, 14), (-30, 10))):
                far, near = 14 + 74 * ease_out(k), 10 + 74 * ease_out(max(k - 0.4, 0.0))
                if far > near + 2:
                    capsule(frame, -near, y + lean * near / 80, -far, y + lean * far / 80, 2.8 - 0.8 * (n != 1), 4, MAIN, 1.0 - 0.6 * k)
                    capsule(frame, -near, y + lean * near / 80, -far, y + lean * far / 80, 1.1, 7, MAIN, 1.0 - 0.6 * k)

    @staticmethod
    def particles():
        return join(spray(881, 22, 0, 52, (60, 160), (-20, 150), 0.08, side=60), spray(882, 26, 0, 50, (60, 160), (-20, 150), 0.24, side=-70))


MIXED_HITS = {
    "fire/pass_the_torch": ("torch_hit", TorchHit, "PUSH"),
    "metal/whetstone": ("whetstone_hit", WhetstoneHit, "TWIST"),
    "body/stampede": ("stampede_hit", StampedeHit, "PRESS"),
    "nature/taproot": ("taproot_hit", TaprootHit, "SQUEEZE"),
    "corruption/bloodletting": ("bloodletting_hit", BloodlettingHit, "PULL"),
    "lightning/live_wire": ("live_wire_hit", LiveWireHit, "SHOCK"),
    "water/flotsam": ("flotsam_hit", FlotsamHit, "PUSH"),
    "body/hit_and_run": ("hit_run_hit", HitRunHit, "TWIST"),
}
MIXED_MOMENTS = {"trigger_sheet": {"lightning/live_wire": ("live_wire_snap", LiveWireSnap, None)}}

# La seconda serie (vfx_mixed_two.py) e le linee nuove (vfx_new_lines.py).
for _sheets, _volumes, _links, _extra, _hits, _moments in ((TWO_SHEETS, TWO_VOLUMES, TWO_LINKS, TWO_EXTRA_LIBRARY, TWO_HITS, TWO_MOMENTS),
                                                           (NEW_SHEETS, NEW_VOLUMES, NEW_LINKS, NEW_EXTRA_LIBRARY, NEW_HITS, NEW_MOMENTS)):
    MIXED_SHEETS.update(_sheets)
    MIXED_VOLUMES.update(_volumes)
    MIXED_LINKS.update(_links)
    MIXED_EXTRA_LIBRARY += _extra
    MIXED_HITS.update(_hits)
    for _field, _moves in _moments.items():
        MIXED_MOMENTS.setdefault(_field, {}).update(_moves)
