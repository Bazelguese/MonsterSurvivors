"""I disegni dello squalo, del lombrico, del coniglio e del leone (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, join, lightning, oval, pop, spray
from vfx_duel_far import MUZZLE, Shot, mix, stream
from vfx_group_one import chip, crown, facet, petal, splash
from vfx_line_volumes import burst, dust_ring, part, stood
from vfx_lines import Effect, bolt, capsule, star, zigzag
from vfx_moves import Lasting, ground_arc, ground_lines, loop_times, span_volume
from vfx_volume import Emitter, around


# ---------------------------------------------------------------------------
# Lo squalo nella partita
# ---------------------------------------------------------------------------

def plate(frame, x, y, wide, tall, turn, bright=0, alpha=1.0, ramp=MAIN):
    """Una lastra di metallo piegata: faccia, filo in luce e orlo scuro."""
    c, s = math.cos(turn), math.sin(turn)

    def at(px, py):
        return x + (px * c - py * s), y + (px * s + py * c)
    facet(frame, [at(-wide - 1, -tall - 1), at(wide * 0.8 + 1, -tall - 1), at(wide + 1.4, tall * 0.3), at(wide * 0.5, tall + 1.4), at(-wide - 1, tall + 0.6)], 1, ramp, alpha)
    facet(frame, [at(-wide, -tall), at(wide * 0.8, -tall), at(wide, tall * 0.3), at(wide * 0.5, tall), at(-wide, tall)], 3 + bright, ramp, alpha)
    facet(frame, [at(-wide, -tall), at(wide * 0.8, -tall), at(wide * 0.35, -tall * 0.2), at(-wide, tall * 0.1)], 5 + bright, ramp, alpha)


class Headbutt(Effect):
    """Testata: la testa a martello batte di piatto: due archi d'acciaio si aprono ai lati e una stella resta in mezzo."""

    RADIUS = 0.7
    SIZE = (60, 56)
    ORIGIN = (30, 36)
    SECONDS = 0.34
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        out = ease_out(clamp01(t / 0.12))
        gone = clamp01((t - 0.12) / 0.2)
        frame.ring(0, 0, 3 + 13 * out, 3.0 * (1.0 - gone) + 0.6, 4, MAIN, 1.0 - gone)
        for side in (-1, 1):
            x = side * (6 + 11 * out)
            for thick, step in ((5.0, 1), (3.6, 4), (1.6, 7)):
                for k in range(-6, 7):
                    a = k / 6 * 1.05
                    grow = math.cos(a) ** 0.6
                    frame.disc(x + side * (math.cos(a) - 1.0) * 12, -8 + math.sin(a) * 13, thick * 0.5 * grow * (1.0 - 0.7 * gone), step, MAIN, 1.0 - gone * 0.5)
        if t < 0.16:
            star(frame, 0, -8, 13 * (1.0 - t / 0.16), 7)
            frame.disc(0, -8, 5.5 * (1.0 - t / 0.16), 7)
        for n in range(5):
            a = -math.pi * (0.12 + 0.19 * n)
            far = 8 + 17 * out
            plate(frame, math.cos(a) * far, -7 + math.sin(a) * far * 0.85 + 26 * gone * gone, 2.4 * (1.0 - 0.6 * gone), 1.6 * (1.0 - 0.6 * gone), t * 22 + n, 1)
        frame.glow(0, -8, 16.0, 0.4 * (1.0 - gone))


class Headbutt3D:
    """Testata: gli archi in piedi, l'anello a terra, qualche scintilla di ferro."""

    RADIUS = Headbutt.RADIUS
    GROUND = "headbutt3d_ground"
    BODY = "headbutt3d_body"

    @staticmethod
    def particles():
        r = Rng(1601)
        out = Emitter()
        burst(out, r, SPARK, 14, 9, (60, 150), (0.12, 0.28))
        return out


PILE_PLATES = [(math.tau * (n + 0.35 * math.sin(n * 2.3)) / 9, 0.52 + 0.16 * abs(math.sin(n * 1.7)), 0.9 + 0.35 * abs(math.sin(n * 3.1))) for n in range(9)]


class PileDriver(Effect):
    """Pile Driver: il maglio pianta la testa: un'impronta a T affonda nel ferro, il terreno attorno si spezza in lastre che si alzano di taglio, e un cerchio corre fuori."""

    RADIUS = 2.0
    SIZE = (100, 112)
    ORIGIN = (50, 78)
    SECONDS = 0.8
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        slam = ease_out(clamp01(t / 0.1))
        gone = clamp01((t - 0.42) / 0.36)
        wave = ease_out(clamp01(t / 0.24))
        spent = clamp01((t - 0.12) / 0.26)
        # Il cerchio dell'urto, doppio e netto.
        frame.ring(0, 0, reach * (0.3 + 0.66 * wave), 4.6 * (1.0 - spent) + 0.6, 6, MAIN, 1.0 - spent)
        frame.ring(0, 0, reach * (0.22 + 0.5 * wave), 2.2 * (1.0 - spent) + 0.4, 3, MAIN, 1.0 - spent)
        # L'impronta della testa: larga di traverso, scura, col filo in luce.
        ground_lines(frame, [(-0.52 * reach * slam, dy, 0.52 * reach * slam, dy, 1) for dy in range(-5, 6)] + [(-0.52 * reach * slam, -6, 0.52 * reach * slam, -6, 6), (-0.52 * reach * slam, 6, 0.52 * reach * slam, 6, 4)], MAIN, 1.0 - gone)
        # Le crepe, dritte e a gomito come nel metallo.
        cracks = []
        for turn, far, _ in PILE_PLATES:
            grow = ease_out(clamp01(t / 0.12))
            mid, end = reach * 0.42 * grow, reach * 0.9 * grow
            bend = turn + 0.3 * math.sin(turn * 5)
            cracks += [(math.cos(turn) * reach * 0.2, math.sin(turn) * reach * 0.2, math.cos(turn) * mid, math.sin(turn) * mid, 1), (math.cos(turn) * mid, math.sin(turn) * mid, math.cos(bend) * end, math.sin(bend) * end, 2)]
        ground_lines(frame, cracks, MAIN, 1.0 - gone)
        # Le lastre: prima quelle dietro.
        for turn, far, size in sorted(PILE_PLATES, key=lambda p: math.sin(p[0])):
            up = clamp01((t - 0.03) / 0.1)
            down = clamp01((t - 0.3) / 0.3)
            if up <= 0.0:
                continue
            c, s = math.cos(turn), math.sin(turn) * GROUND
            x, y = c * reach * far, s * reach * far
            tall = 13 * size * ease_out(up) * (1.0 - 0.75 * down) * (1.0 - gone)
            wide = 5.5 * size * (1.0 - 0.3 * gone)
            lean = c * tall * 0.55
            if tall < 1.5:
                continue
            facet(frame, [(x - wide - 1, y + 1), (x + wide + 1, y + 1), (x + wide * 0.7 + lean + 1, y - tall - 1), (x - wide * 0.5 + lean - 1, y - tall * 0.8 - 1)], 1)
            facet(frame, [(x - wide, y), (x + wide, y), (x + wide * 0.7 + lean, y - tall), (x - wide * 0.5 + lean, y - tall * 0.8)], 3 if c > 0 else 4)
            facet(frame, [(x - wide * 0.5 + lean, y - tall * 0.8), (x + wide * 0.7 + lean, y - tall), (x + wide * 0.4 + lean * 0.7, y - tall * 0.62), (x - wide * 0.6 + lean * 0.7, y - tall * 0.5)], 6)
        if t < 0.12:
            left = 1.0 - t / 0.12
            for k in range(-3, 4):
                capsule(frame, k * 7, -8, k * 7, -8 - (46 - 7 * abs(k)) * left, 1.1 * left + 0.3, 6 if k % 2 else 4, MAIN, left)
            frame.disc(0, -6, 12 * left, 7)
        frame.glow(0, -8, 34.0, 0.5 * (1.0 - clamp01(t / 0.3)))


class PileDriver3D:
    """Pile Driver: lastre in piedi, crepe e impronta a terra, scaglie d'armatura che saltano e rimbalzano."""

    RADIUS = PileDriver.RADIUS
    GROUND = "pile_driver3d_ground"
    BODY = "pile_driver3d_body"
    LIGHT = (0.7, 2.4, 0.02, 0.25)

    @staticmethod
    def particles():
        r = Rng(1611)
        out = Emitter()
        dust_ring(out, r, 14, 10, (60, 120), (0.3, 0.55), (3, 5))
        burst(out, r, SPARK, 18, 6, (90, 200), (0.15, 0.35))
        for _ in range(16):
            turn, push = around(r), r.range(40, 110)
            out.add(GRIT, (math.cos(turn) * 12, 6, math.sin(turn) * 12), (math.cos(turn) * push, r.range(90, 200), math.sin(turn) * push), r.range(0.5, 0.8), r.pick([2, 2, 3]), step=r.pick([4, 5, 6]))
        return out


class FullThrottle(Effect):
    """Full Throttle: due getti d'acqua escono dai motori e si aprono all'indietro, tesi all'inizio e poi rotti in schiuma, con gli anelli della spinta alla bocca."""

    RADIUS = 4.5
    ANGLE = 60.0
    SIZE = (int(RADIUS * PPU) + 40, 124)
    ORIGIN = (16, 62)
    SECONDS = 0.95
    FLAT = True
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = ease_out(clamp01(t / 0.16))
        tail = clamp01((t - 0.55) / 0.36) ** 1.4
        for side in (-1, 1):
            a = side * math.radians(15.0)
            c, s = math.cos(a), math.sin(a)
            along = (frame.px * c + (frame.py - side * 5) * s) / length
            off = -frame.px * s + (frame.py - side * 5) * c
            u = np.clip(along, 0.0, 1.0)
            there = (along >= tail) & (along <= head)
            edge = 3.4 + 11.5 * u ** 1.25 + (1.0 + 2.6 * u) * np.sin(u * 26 - t * 46 + side) + 1.6 * u * np.sin(u * 53 + t * 38)
            edge = edge * np.sqrt(np.clip((head * (0.97 - 0.1 * np.abs(np.sin(off * 0.35 + t * 30))) - along) / 0.14, 0.0, 1.0))
            for share, step in ((1.0, 2), (0.8, 4), (0.5, 5)):
                frame.fill(there & (np.abs(off) <= edge * share), step)
            core = off + 1.8 * u * np.sin(u * 17 - t * 40)
            frame.fill(there & (np.abs(core) <= 1.7 * (1.0 - 0.6 * u)) & (np.sin(u * 34 - t * 60) > -0.55), 7)
            # La schiuma che si stacca in fondo.
            for n in range(9):
                v = 0.4 + 0.07 * n
                w = clamp01((t - 0.12 - 0.045 * n) / 0.36)
                if 0.0 < w < 1.0:
                    far = length * (v + 0.2 * w)
                    way = (1 if n % 2 else -1) * (5 + 13 * w)
                    frame.disc(far * c - way * s, side * 5 + far * s + way * c, 3.8 * (1.0 - w) + 0.6, 7 if n % 3 else 5)
            for n in range(3):
                k = ((t * 5.0 + n / 3.0) % 1.0)
                lit = (1.0 - k) * (1.0 - clamp01((t - 0.55) / 0.15))
                if lit > 0.05:
                    oval(frame, (4 + 24 * k) * c, side * 5 + (4 + 24 * k) * s, 2.5 + 2 * k, 6 + 5 * k, 1.8 * lit + 0.4, 7, MAIN, lit)
        frame.glow(8, 0, 20.0, 0.4 * (1.0 - clamp01((t - 0.4) / 0.4)))


def full_throttle_bits():
    r = Rng(1621)
    out = Emitter()
    for n in range(46):
        side = 1 if n % 2 else -1
        turn = side * math.radians(15.0) + r.range(-0.22, 0.22)
        push = r.range(150, 330)
        out.add(SPARK, (6, 10, side * 5), (math.cos(turn) * push, r.range(6, 80), math.sin(turn) * push), r.range(0.22, 0.42), r.pick([1, 1, 2]), step=r.pick([5, 6, 7]), delay=r.range(0.0, 0.5))
    return out


# ---------------------------------------------------------------------------
# Lo squalo nel duello, addosso al boss
# ---------------------------------------------------------------------------

class PileDriverHit(Hit):
    """Pile Driver: il maglio cade dall'alto: il boss viene schiacciato, la corazza gli si apre a lastre dalle spalle in giù e le lastre volano via una dopo l'altra."""

    PREVIEW = "metal"
    SIZE = (210, 190)
    ORIGIN = (105, 172)
    BITE = 0.16
    SECONDS = 1.2
    FADE = 0.25
    BEATS = (0.14,)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        top = -112
        if u < 0.0:
            k = clamp01(t / self.BITE)
            for n in range(7):
                x = -42 + 14 * n
                capsule(frame, x, top - 50 + 40 * k, x, top - 14 * (n % 3) + 10 * k, 2.4 * k + 0.4, 3 + n % 3, MAIN, 0.9)
            return
        # Il colpo di piatto sulla testa: una sbarra di luce larga come il martello.
        flat = clamp01(u / 0.16)
        if flat < 1.0:
            for half, step in ((9.0, 2), (6.4, 5), (3.0, 7)):
                capsule(frame, -46 - 26 * ease_out(flat), top, 46 + 26 * ease_out(flat), top, half * (1.0 - flat) + 0.5, step, MAIN, 1.0)
        # Gli urti che scendono lungo il corpo.
        for n in range(4):
            w = (u - 0.05 * n) / 0.24
            if 0.0 < w < 1.0:
                oval(frame, 0, top + 34 * n + 8, 22 + 46 * ease_out(w), 7 + 9 * ease_out(w), 4.6 * (1.0 - w) + 1.0, 7 - n, MAIN, 1.0 - w * 0.6)
        # La crepa che lo divide, dalla testa alla vita.
        state = np.random.RandomState(1631)
        x, y = 0.0, top + 6.0
        run = clamp01((u - 0.02) / 0.16)
        for n in range(9):
            nx, ny = state.uniform(-13, 13), y + 11.0
            if n / 9.0 < run:
                for half, step in ((3.6, 1), (1.8, 7 if u < 0.3 else 5)):
                    capsule(frame, x, y, nx, ny, half * (1.0 - n * 0.06), step, MAIN, alpha)
                if n % 2:
                    ex = nx + (26 if n % 4 == 1 else -26) * run
                    for half, step in ((2.6, 1), (1.1, 6)):
                        capsule(frame, nx, ny, ex, ny + state.uniform(2, 12), half, step, MAIN, alpha)
            x, y = nx, ny
        # Le lastre: si alzano di taglio, restano un attimo, poi volano.
        for n in range(8):
            side = -1 if n % 2 else 1
            row = n // 2
            open_ = ease_out(clamp01((u - 0.06 - 0.035 * n) / 0.1))
            fly = clamp01((u - 0.3 - 0.05 * n) / 0.5)
            if open_ <= 0.0 or fly >= 1.0:
                continue
            px = side * (20 + 5 * math.sin(n * 2.1) + 12 * open_ + 70 * fly)
            py = top + 20 + 25 * row - 7 * open_ - 40 * math.sin(math.pi * min(fly * 0.8, 1.0)) + 120 * fly * fly
            plate(frame, px, min(py, 6), 13 - row, 9 - row * 0.6, side * (0.2 + 0.55 * open_ + 5 * fly), 1 if row < 2 else 0, 1.0 if fly < 0.8 else (1.0 - fly) / 0.2)
        for n in range(3):
            w = (u - 0.08 - 0.09 * n) / 0.4
            if 0.0 < w < 1.0:
                oval(frame, 0, 2, 22 + 78 * ease_out(w), 5 + 12 * ease_out(w), 4.4 * (1.0 - w) + 0.8, 6 - n, MAIN, 1.0 - w)
        pop(frame, 0, top, u, 38, 74.0, 0.15)
        pop(frame, 0, CHEST, u - 0.14, 26, 50.0, 0.13)
        frame.glow(0, CHEST - 20, 70.0, 0.4 * alpha * (1.0 - clamp01(u / 0.4)))

    @staticmethod
    def particles():
        return join(spray(1641, 40, 0, 110, (60, 220), (-60, 140), 0.16, life=(0.2, 0.5), size=(1, 2)),
                    spray(1642, 26, 0, 80, (40, 150), (60, 170), 0.32, kind=GRIT, steps=(4, 5, 6), life=(0.5, 0.9), size=(2, 3)),
                    spray(1643, 18, 0, 4, (60, 170), (20, 70), 0.18, kind=GRIT, steps=(3, 4, 5), life=(0.3, 0.6), size=(2, 3)))


class FullThrottleHit(Shot):
    """Full Throttle: i due getti prendono il boss in pieno e lo spingono indietro: l'acqua gli si apre attorno e gli resta alle caviglie."""

    PREVIEW = "water"
    SIZE = (220, 160)
    ORIGIN = (110, 142)
    BITE = 0.16
    SECONDS = 1.25
    FADE = 0.3
    BEATS = (0.24,)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        head = clamp01(t / self.BITE)
        tail = clamp01((t - 0.62) / 0.3) ** 1.3
        for n, (off, aim) in enumerate(((-13, (-4, CHEST - 26)), (13, (2, CHEST + 22)))):
            start = (MUZZLE[0], MUZZLE[1] + off * 0.5)
            stream(frame, start, aim, 9, 26, head, tail, 2.0 - 4.0 * n, ((1.0, 2), (0.78, 4), (0.48, 5), (0.2, 7)), 3.0, t * 55 + n * 2, 1.0)
            if u >= 0.0 and tail < 1.0:
                left = 1.0 - tail
                splash(frame, aim[0] + 4, aim[1], 27 * left * ease_out(clamp01(u / 0.1)), 0.6 + n + int(t * 24) * 0.9, 7, 0.0, 6, 0.95)
        # L'acqua che scorre via dietro di lui, e quella che resta ai piedi.
        for n in range(12):
            v = clamp01((u - 0.05 - 0.045 * n) / 0.36)
            if 0.0 < v < 0.8:
                y = CHEST - 34 + 9 * (n * 5 % 9)
                x = 24 + 52 * ease_out(v)
                capsule(frame, x - 16 * (1.0 - v), y - 3, x, y + 20 * v * v, 3.4 * (1.0 - v) + 0.4, 5 if n % 2 else 7, MAIN, 1.0)
        low = clamp01((u - 0.12) / 0.2)
        if low > 0.0:
            sink = clamp01((u - 0.8) / 0.3)
            crown(frame, 0, 0, 40 + 12 * low, 20 * low * (1.0 - sink) * (0.8 + 0.2 * math.sin(t * 20)), 2.0 + t * 3, 13, 0.25, alpha, 0.26)
        for n in range(3):
            w = (u - 0.2 * n) / 0.42
            if 0.0 < w < 1.0:
                oval(frame, 0, 2, 26 + 64 * ease_out(w), 6 + 10 * ease_out(w), 3.4 * (1.0 - w) + 0.8, 7 - 2 * (n % 2), MAIN, 1.0 - w)
        pop(frame, 0, CHEST, u, 26, 60.0, 0.14)
        frame.glow(0, CHEST, 70, 0.35 * alpha * (1.0 - tail))

    @staticmethod
    def particles():
        return join(spray(1651, 60, 6, 60, (40, 200), (-10, 170), 0.18, side=70, steps=(5, 6, 7), size=(1, 1, 2), life=(0.3, 0.7)),
                    spray(1652, 34, 10, 50, (40, 160), (0, 120), 0.45, side=80, steps=(4, 6, 7), size=(1, 2), life=(0.3, 0.7)))


# ---------------------------------------------------------------------------
# Il lombrico nella partita
# ---------------------------------------------------------------------------

class GlassSpark(Effect):
    """Scossetta: una scintilla scocca fra due punte e si rompe in briciole di vetro."""

    RADIUS = 0.5
    SIZE = (48, 48)
    ORIGIN = (24, 32)
    SECONDS = 0.26
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t
        gone = clamp01((t - 0.1) / 0.14)
        tick = int(t * 30)
        if gone < 1.0:
            for n in range(3):
                a = -1.9 + 1.9 * n + 0.5 * math.sin(tick * 2.1 + n)
                far = 9 + 7 * ease_out(clamp01(t / 0.08))
                bolt(frame, zigzag(1700 + tick * 3 + n, 0, -8, math.cos(a) * far, -8 + math.sin(a) * far, 3.2, 4), 7, 4, MAIN, 1.0 - gone, 1.3 * (1.0 - gone) + 0.3)
        if t < 0.1:
            star(frame, 0, -8, 11 * (1.0 - t / 0.1), 7)
            frame.disc(0, -8, 3.6 * (1.0 - t / 0.1), 7)
        for n in range(4):
            a = -math.pi * (0.15 + 0.23 * n)
            far = 5 + 13 * ease_out(clamp01(t / 0.2))
            chip(frame, math.cos(a) * far, -7 + math.sin(a) * far + 18 * gone * gone, 2.2 * (1.0 - 0.6 * gone), t * 20 + n, MAIN, 1.0 - gone * 0.6)
        frame.glow(0, -8, 13.0, 0.45 * (1.0 - gone))


class GlassSpark3D:
    """Scossetta: la scintilla in piedi e qualche briciola che salta."""

    RADIUS = GlassSpark.RADIUS
    GROUND = None
    BODY = "glass_spark3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(1701), SPARK, 8, 8, (40, 110), (0.1, 0.22))
        return out


class BuriedBolt(Effect):
    """Buried Bolt: il terreno si apre in una stella di crepe accese e da sotto sale di scatto un fulmine, che in cima si apre in tre rami; quando si spegne resta un attimo il tubo di vetro."""

    RADIUS = 1.0
    SIZE = (60, 92)
    ORIGIN = (30, 74)
    SECONDS = 0.62
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        crack = ease_out(clamp01(t / 0.07))
        up = ease_out(clamp01((t - 0.05) / 0.06))
        gone = clamp01((t - 0.24) / 0.14)
        end = clamp01((t - 0.36) / 0.24)
        lines = []
        for n in range(7):
            a = math.tau * (n + 0.3 * math.sin(n * 2.7)) / 7
            far = reach * (0.62 + 0.3 * abs(math.sin(n * 1.9))) * crack
            bend = a + 0.45 * math.sin(n * 4.1)
            mid = (math.cos(a) * far * 0.5, math.sin(a) * far * 0.5)
            lines += [(0, 0, *mid, 7 if t < 0.2 else 4), (*mid, math.cos(bend) * far, math.sin(bend) * far, 5 if t < 0.2 else 2)]
        ground_lines(frame, lines, MAIN, 1.0 - end)
        k = clamp01((t - 0.05) / 0.2)
        if 0.0 < k < 1.0:
            frame.ring(0, 0, 4 + (reach - 3) * ease_out(k), 2.6 * (1.0 - k) + 0.5, 5, MAIN, 1.0 - k)
        if up <= 0.0:
            return
        # Il tubo di vetro: vuoto, col filo in luce, si sbriciola dall'alto.
        glass = clamp01((t - 0.14) / 0.08) * (1.0 - end)
        if glass > 0.05:
            tall = 30 * (1.0 - 0.7 * end)
            for y in range(0, int(tall), 5):
                off = 2.2 * math.sin(y * 0.33)
                capsule(frame, off, -y, 2.2 * math.sin((y + 5) * 0.33), -y - 5, 3.4, 2, MAIN, glass)
            for y in range(0, int(tall), 5):
                off = 2.2 * math.sin(y * 0.33)
                frame.line(off - 1.6, -y, 2.2 * math.sin((y + 5) * 0.33) - 1.6, -y - 5, 6, MAIN, glass)
        if gone < 1.0:
            tick = int(t * 26)
            top = -44 * up
            trunk = zigzag(1710 + tick, 0, 0, 2 * math.sin(tick), top, 6.0, 6)
            for half, step in ((3.0 * (1.0 - gone) + 0.4, 3), (1.7 * (1.0 - gone) + 0.3, 5), (0.7, 7)):
                for (ax, ay), (bx, by) in zip(trunk, trunk[1:]):
                    capsule(frame, ax, ay, bx, by, half, step, MAIN, 1.0 - gone * 0.7)
            for n, (at, side) in enumerate(((2, -1), (3, 1), (5, -1))):
                x, y = trunk[at]
                bolt(frame, zigzag(1720 + tick + n, x, y, x + side * (11 + 3 * n) * up, y - 8 - 3 * n, 3.0, 3), 7, 4, MAIN, 1.0 - gone, 1.1)
            star(frame, 0, -2, 11 * (1.0 - gone), 7)
            frame.disc(0, -2, 3.4 * (1.0 - gone), 7)
        frame.glow(0, -20, 26.0, 0.5 * (1.0 - gone))


class BuriedBolt3D:
    """Buried Bolt: il fulmine e il vetro in piedi, le crepe a terra, zolle e scintille che saltano."""

    RADIUS = BuriedBolt.RADIUS
    GROUND = "buried_bolt3d_ground"
    BODY = "buried_bolt3d_body"
    LIGHT = (0.7, 2.2, 0.05, 0.22)

    @staticmethod
    def particles():
        r = Rng(1711)
        out = Emitter()
        burst(out, r, SPARK, 9, 6, (60, 150), (0.12, 0.3))
        for _ in range(7):
            turn, push = around(r), r.range(20, 70)
            out.add(GRIT, (math.cos(turn) * 4, 4, math.sin(turn) * 4), (math.cos(turn) * push, r.range(80, 170), math.sin(turn) * push), r.range(0.3, 0.5), r.pick([1, 2, 2]), ramp=GREY, step=r.pick([3, 4]), delay=0.05)
        return out


class GlassQuake(Effect):
    """Glass Quake: il lombrico cade lungo disteso: un'impronta lunga di traverso, e tre onde di terra che corrono fuori una dietro l'altra, coi cerchi spezzati dove il suolo si piega."""

    RADIUS = 3.0
    SIZE = (124, 124)
    ORIGIN = (62, 76)
    SECONDS = 0.95
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        slam = ease_out(clamp01(t / 0.08))
        gone = clamp01((t - 0.5) / 0.4)
        # L'impronta: lui ci è caduto sopra.
        ground_lines(frame, [(-0.42 * reach * slam, dy, 0.42 * reach * slam, dy * 0.6, 1 if abs(dy) < 4 else 3) for dy in range(-5, 6)], MAIN, 0.8 * (1.0 - gone))
        cracks = []
        for n in range(11):
            a = math.tau * (n + 0.35 * math.sin(n * 2.9)) / 11
            run = ease_out(clamp01((t - 0.02) / 0.3))
            x, y = math.cos(a) * reach * 0.2, math.sin(a) * reach * 0.2
            for k in range(1, 5):
                far = reach * (0.2 + 0.19 * k) * (0.86 + 0.14 * math.sin(n * 1.3))
                if (k - 1) / 4 > run:
                    break
                b = a + 0.16 * math.sin(n * 3.1 + k * 2.3)
                nx, ny = math.cos(b) * far, math.sin(b) * far
                cracks.append((x, y, nx, ny, 1 if k < 3 else 2))
                x, y = nx, ny
        ground_lines(frame, cracks, MAIN, 1.0 - gone)
        # Le onde: dossi in luce davanti e in ombra dietro, fatti a pezzi.
        for wave in range(3):
            w = clamp01((t - 0.03 - 0.12 * wave) / 0.46)
            if not 0.0 < w < 1.0:
                continue
            far = reach * (0.24 + 0.72 * ease_out(w))
            lift = (4.0 - 1.0 * wave) * math.sin(math.pi * min(1.0, 0.25 + w * 0.75))
            turn = np.arctan2(frame.py / GROUND, frame.px)
            # Dove il dosso si spezza, e dove è più alto.
            whole = np.sin(turn * 5 + wave * 1.7) + 0.6 * np.sin(turn * 11 + wave) > -0.7 + 1.2 * w
            bump = lift * (0.72 + 0.28 * np.sin(turn * 7 + wave * 2.1))
            for up, thick, step in ((-0.5, 1.2, 1), (0.1, 1.4, 2), (0.9, 0.9, 6 - wave)):
                off = np.abs(np.hypot(frame.px, (frame.py + bump * up) / GROUND) - far)
                frame.fill(whole & (off <= thick * (1.0 - 0.5 * w)), step, MAIN, 1.0 - w ** 3)
        if t < 0.12:
            left = 1.0 - t / 0.12
            capsule(frame, -reach * 0.4, -3, reach * 0.4, -3, 4.5 * left, 7, MAIN, left)
        frame.glow(0, -4, 34.0, 0.35 * (1.0 - clamp01(t / 0.25)))


class GlassQuake3D:
    """Glass Quake: onde in piedi, crepe e impronta a terra, polvere bassa e ghiaia che sobbalza."""

    RADIUS = GlassQuake.RADIUS
    GROUND = "glass_quake3d_ground"
    BODY = "glass_quake3d_body"
    LIGHT = (0.4, 2.4, 0.02, 0.2)

    @staticmethod
    def particles():
        r = Rng(1731)
        out = Emitter()
        dust_ring(out, r, 20, 16, (70, 150), (0.35, 0.65), (3, 5))
        for n in range(26):
            turn, far = around(r), r.range(8, 42)
            out.add(GRIT, (math.cos(turn) * far, 2, math.sin(turn) * far), (math.cos(turn) * 14, r.range(60, 130), math.sin(turn) * 14), r.range(0.3, 0.5), r.pick([1, 2, 2]), step=r.pick([3, 4, 5]), delay=far * 0.008)
        return out


class Bodyguard(Lasting):
    """Bodyguard: due mezze lune di polvere battuta attorno al domatore, che girano piano: chi lo copre si vede da sé."""

    RADIUS = 1.3
    SIZE = (64, 56)
    ORIGIN = (32, 34)
    PREVIEW = "plain"

    def draw(self, frame):
        t = self.t
        alpha = clamp01(t / 0.15) * (1.0 - clamp01((t - self.SECONDS + 0.25) / 0.22))
        turn = loop_turn(self)
        near = 1.0 + 0.6 * (1.0 - ease_out(clamp01(t / 0.2)))
        for n in range(2):
            for thick, step, far in ((3.4, 2, 20.0), (1.8, 6, 19.4)):
                ground_arc(frame, far * near, turn + math.pi * n - 0.9, 1.8, thick, step, MAIN, alpha * 0.9)
        for n in range(4):
            a = turn + math.pi * 0.5 * n
            frame.disc(math.cos(a) * 24 * near, math.sin(a) * 24 * near * GROUND, 1.3, 5, MAIN, alpha * 0.8)


def loop_turn(effect):
    """Mezzo giro a ogni ripetizione: due mezze lune uguali, quindi il giro si chiude."""
    return math.pi * ((effect.t - effect.INTRO) / effect.LOOP)


class Bodyguard3D:
    """Bodyguard: tutto a terra, con la polvere di quando arriva."""

    RADIUS = Bodyguard.RADIUS
    GROUND = "bodyguard3d_ground"
    BODY = None

    @staticmethod
    def particles():
        out = Emitter()
        dust_ring(out, Rng(1741), 10, 12, (30, 70), (0.25, 0.45), (2, 4))
        return out


# ---------------------------------------------------------------------------
# Il lombrico nel duello, addosso al boss
# ---------------------------------------------------------------------------

class BuriedBoltHit(Hit):
    """Buried Bolt: la terra si accende sotto il boss e i fulmini gli salgono addosso dal basso, ognuno da un punto diverso, fino a chiudersi sul petto; ai piedi restano i tubi di vetro."""

    PREVIEW = "lightning"
    SIZE = (200, 190)
    ORIGIN = (100, 172)
    BITE = 0.14
    SECONDS = 1.15
    FADE = 0.25
    BEATS = (0.12, 0.24)
    ROOTS = ((-46, 0), (38, 1), (-14, 2), (58, 0), (10, 1))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        lit = clamp01(t / self.BITE)
        cracks = []
        for x, _ in self.ROOTS:
            for n in range(5):
                a = math.tau * n / 5 + x
                far = 19 * lit
                cracks.append((x, 2, x + math.cos(a) * far, 2 + math.sin(a) * far * 0.5, 7 if u < 0.35 else 4))
        for x0, y0, x1, y1, step in cracks:
            frame.line(x0, y0, x1, y1, step, MAIN, alpha)
        oval(frame, 0, 2, 74 * lit, 15 * lit, 2.6, 4, MAIN, alpha * 0.9)
        for n, (x, beat) in enumerate(self.ROOTS):
            w = u - 0.12 * beat
            if w < 0.0:
                continue
            # Il vetro che resta piantato.
            glass = clamp01((w - 0.08) / 0.08) * alpha
            if glass > 0.05:
                tall = 34 + 9 * math.sin(n * 2.2)
                for half, step, off in ((4.4, 1, 0.0), (3.2, 3, 0.0), (1.1, 6, -1.4)):
                    for y in range(0, int(tall), 6):
                        capsule(frame, x + 3 * math.sin(y * 0.2 + n) + off, -y, x + 3 * math.sin((y + 6) * 0.2 + n) + off, -y - 6, half * (1.0 - y / tall * 0.4), step, MAIN, glass)
            left = 1.0 - clamp01((w - 0.16) / 0.16)
            if left > 0.0:
                tick = int(t * 26)
                end = (x * 0.12 + 4 * math.sin(n + tick), CHEST - 14 + 10 * math.sin(n * 1.7))
                lightning(frame, 1750 + tick * 7 + n, x, 0, *end, 13, 9, 4.4 * left + 0.6, 1.0)
                side = 1 if x > 0 else -1
                lightning(frame, 1790 + tick * 5 + n, x * 0.6, end[1] * 0.45, x * 0.6 + side * 34, end[1] * 0.45 - 16, 8, 4, 2.6 * left + 0.4, left)
                pop(frame, x, -3, w, 18, 40.0, 0.12)
        for beat in range(3):
            pop(frame, 0, CHEST - 10, u - 0.12 * beat, 34 - 5 * beat, 66.0, 0.12)
        # Le scosse che gli restano addosso.
        if u > 0.34:
            tick = int(t * 15)
            for n in range(4):
                a = tick * 1.9 + n * 1.6
                x, y = 26 * math.cos(a), CHEST + 34 * math.sin(a * 1.3)
                lightning(frame, 1830 + tick * 3 + n, x, y, x + 15 * math.cos(a * 2.1), y + 15 * math.sin(a * 1.7), 5, 4, 1.7, alpha)
        frame.glow(0, CHEST + 20, 74.0, 0.45 * alpha * (1.0 - clamp01((u - 0.2) / 0.4)))

    @staticmethod
    def particles():
        return join(spray(1761, 26, -40, 4, (40, 120), (90, 220), 0.14), spray(1762, 26, 38, 4, (40, 120), (90, 220), 0.26),
                    spray(1763, 30, 0, 90, (60, 200), (-20, 150), 0.2, life=(0.2, 0.5)),
                    spray(1764, 18, 0, 4, (50, 140), (60, 150), 0.16, kind=GRIT, ramp=GREY, steps=(3, 4), life=(0.4, 0.7), size=(2, 3)))


class GlassQuakeHit(Hit):
    """Glass Quake: la terra ondeggia sotto il boss: tre dossi gli passano fra i piedi, il suolo si spacca e la polvere gli sale lungo le gambe mentre perde l'equilibrio."""

    PREVIEW = "earth"
    SIZE = (250, 150)
    ORIGIN = (125, 118)
    BITE = 0.12
    SECONDS = 1.3
    FADE = 0.3
    BEATS = (0.18, 0.38)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        if u < 0.0:
            oval(frame, 0, 4, 100 * (1.0 - t / self.BITE) + 10, 18, 2.4, 5, MAIN, t / self.BITE)
            return
        # La spaccatura, da una parte all'altra.
        state = np.random.RandomState(1771)
        for side in (-1, 1):
            x, y = 0.0, 6.0
            for n in range(9):
                nx, ny = x + side * 12.0, 6.0 + state.uniform(-7, 7)
                if n / 9.0 < clamp01(u / 0.2):
                    for half, step in ((5.2 - n * 0.42, 1), (2.2 - n * 0.18, 0)):
                        capsule(frame, x, y, nx, ny, max(half, 0.5), step, MAIN, alpha)
                    frame.line(x, y - 4, nx, ny - 4 + n * 0.3, 6, MAIN, alpha)
                x, y = nx, ny
        # I dossi: arrivano da sinistra e gli passano sotto.
        for wave in range(3):
            w = clamp01((u - 0.19 * wave) / 0.5)
            if not 0.0 < w < 1.0:
                continue
            mid = -104 + 208 * w
            tall = 30 * math.sin(math.pi * w) ** 0.8 * (1.0 - 0.14 * wave)
            for row, (deep, step, back) in enumerate(((10, 2, 0.0), (4, 3, 0.4), (-2, 4, 0.7))):
                points = [(mid + k * 7.5 - 10 * back, k) for k in range(-6, 7)]
                for (ax, ak), (bx, bk) in zip(points, points[1:]):
                    a, b = (math.cos(k / 6 * math.pi * 0.5) ** 1.4 for k in (ak, bk))
                    low = 9 - row
                    facet(frame, [(ax, low + 4 * a), (bx, low + 4 * b), (bx, low - tall * b * (1.0 - 0.3 * row)), (ax, low - tall * a * (1.0 - 0.3 * row))], step if bk <= 0 else max(step - 1, 1), MAIN, 1.0)
                    if row == 0:
                        frame.line(ax, low - tall * a, bx, low - tall * b, 7 if bk <= 0 else 5, MAIN, 1.0)
        # La polvere che sale.
        for n in range(14):
            v = clamp01((u - 0.05 - 0.05 * (n % 7)) / 0.7)
            if 0.0 < v < 1.0:
                x = -70 + 10.8 * n
                frame.disc(x + 6 * math.sin(n + v * 4), 2 - (34 + 14 * (n % 3)) * ease_out(v), (7.5 - (n % 3)) * math.sin(math.pi * min(v + 0.15, 1.0)), 3 + n % 3, GREY if n % 2 else MAIN, 0.8 * (1.0 - v))
        for n in range(3):
            w = (u - 0.19 * n) / 0.45
            if 0.0 < w < 1.0:
                oval(frame, 0, 6, 30 + 84 * ease_out(w), 7 + 13 * ease_out(w), 4.2 * (1.0 - w) + 0.8, 6 - n, MAIN, 1.0 - w)
        frame.glow(0, 0, 70.0, 0.3 * (1.0 - clamp01(u / 0.3)))

    @staticmethod
    def particles():
        return join(spray(1781, 40, 0, 4, (60, 190), (60, 190), 0.12, kind=GRIT, steps=(3, 4, 5), life=(0.4, 0.8), size=(2, 3)),
                    spray(1782, 26, 0, 4, (60, 200), (50, 150), 0.32, kind=GRIT, steps=(4, 5, 6), life=(0.4, 0.8), size=(1, 2)))


# ---------------------------------------------------------------------------
# Il coniglio: nella partita, poi nel duello
# ---------------------------------------------------------------------------

def leaf(frame, x, y, long, wide, turn, alpha=1.0, bright=0):
    """Una foglia (l'orecchio del coniglio) che parte da x,y e punta verso turn: orlo, lama, nervatura."""
    c, s = math.cos(turn), math.sin(turn)
    for grow, step in ((1.0, 1), (0.8, 3 + bright), (0.52, 5 + bright)):
        slices = max(int(long / 0.9), 8)
        for k in range(slices + 1):
            u = k / slices
            half = wide * grow * math.sin(math.pi * u ** 0.75) ** 0.8
            px, py = x + c * long * u, y + s * long * u
            capsule(frame, px + s * half, py - c * half, px - s * half, py + c * half, 0.8, step, MAIN, alpha)
    capsule(frame, x, y, x + c * long * 0.92, y + s * long * 0.92, 0.6, 7, MAIN, alpha)


class EarThorn(Effect):
    """Spina: una spina lunga e storta cala di sbieco, si pianta, trema e si spezza."""

    RADIUS = 0.4
    SIZE = (44, 52)
    ORIGIN = (22, 40)
    SECONDS = 0.34
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        fall = ease_out(clamp01(t / 0.06))
        gone = clamp01((t - 0.2) / 0.13)
        shake = math.sin(t * 90) * 1.6 * (1.0 - clamp01((t - 0.06) / 0.12)) if t > 0.06 else 0.0
        tip = (0.0, -1.0 - 20 * (1.0 - fall))
        root = (tip[0] + 9 + shake, tip[1] - 24)
        for half, step in ((3.4, 1), (2.2, 4), (0.9, 7)):
            for k in range(13):
                u = k / 12
                x = tip[0] + (root[0] - tip[0]) * u + 3.0 * math.sin(math.pi * u)
                y = tip[1] + (root[1] - tip[1]) * u + 14 * gone * u
                frame.disc(x, y, half * u ** 0.7 + 0.3, step, MAIN, 1.0 - gone)
        if t > 0.05:
            k = clamp01((t - 0.05) / 0.14)
            frame.ring(0, 0, 3 + 8 * ease_out(k), 2.0 * (1.0 - k) + 0.4, 6, MAIN, 1.0 - k)
            for n in range(4):
                a = -math.pi * (0.14 + 0.24 * n)
                far = 4 + 11 * ease_out(k)
                chip(frame, math.cos(a) * far, math.sin(a) * far * 0.9 + 14 * k * k, 2.2 * (1.0 - 0.6 * k), n + t * 16, MAIN, 1.0 - 0.7 * k)
        frame.glow(0, -8, 12.0, 0.35 * (1.0 - gone))


class EarThorn3D:
    """Spina: la spina in piedi, il cerchietto a terra, due foglioline."""

    RADIUS = EarThorn.RADIUS
    GROUND = "ear_thorn3d_ground"
    BODY = "ear_thorn3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(1741), SPARK, 6, 6, (30, 90), (0.1, 0.24))
        return out


class Peekaboo(Effect):
    """Peekaboo: attorno al domatore si alzano foglie chiuse come mani davanti agli occhi; restano un attimo, poi si spalancano tutte insieme e un cerchio chiaro corre fuori."""

    RADIUS = 2.0
    SIZE = (112, 104)
    ORIGIN = (56, 66)
    SECONDS = 0.8
    PREVIEW = "nature"
    LEAVES = 12
    OPENS = 0.24

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        rise = ease_out(clamp01(t / 0.12))
        open_ = ease_out(clamp01((t - self.OPENS) / 0.1))
        gone = clamp01((t - 0.5) / 0.28)
        frame.ring(0, 0, reach * 0.92 * rise, 1.3, 4, MAIN, (1.0 - open_) * rise)
        k = clamp01((t - self.OPENS) / 0.22)
        if 0.0 < k < 1.0:
            frame.ring(0, 0, reach * (0.55 + 0.42 * ease_out(k)), 4.0 * (1.0 - k) + 0.6, 7, MAIN, 1.0 - k * 0.7)
        for n in sorted(range(self.LEAVES), key=lambda n: math.sin(math.tau * (n + 0.5) / self.LEAVES)):
            a = math.tau * (n + 0.5) / self.LEAVES
            c, s = math.cos(a), math.sin(a)
            x, y = c * reach * 0.78, s * reach * 0.78 * GROUND
            # Chiusa sta dritta; aperta cade in fuori, a coppie una di qua e una di là.
            lean = (c * 0.95 + (0.3 if n % 2 else -0.3)) * open_
            tall = (10 + 1.5 * (n % 3)) * rise * (1.0 - 0.35 * open_)
            leaf(frame, x, y, tall, 3.0 * (1.0 - 0.25 * open_), -math.pi / 2 + lean, 1.0 - gone, 1 if open_ > 0.5 and t < 0.42 else 0)
        frame.glow(0, -10, 40.0, 0.35 * open_ * (1.0 - gone))


class Peekaboo3D:
    """Peekaboo: le foglie in piedi, i cerchi a terra, qualche fogliolina che vola quando si aprono."""

    RADIUS = Peekaboo.RADIUS
    GROUND = "peekaboo3d_ground"
    BODY = "peekaboo3d_body"
    LIGHT = (0.5, 2.2, 0.24, 0.25)

    @staticmethod
    def particles():
        r = Rng(1751)
        out = Emitter()
        reach = Peekaboo.RADIUS * PPU
        for _ in range(16):
            turn, push = around(r), r.range(20, 70)
            out.add(GRIT, (math.cos(turn) * reach * 0.8, r.range(6, 14), math.sin(turn) * reach * 0.8), (math.cos(turn) * push, r.range(50, 120), math.sin(turn) * push), r.range(0.35, 0.6), r.pick([1, 2, 2]), step=r.pick([4, 5, 6]), delay=Peekaboo.OPENS)
        return out


class LastLaugh(Lasting):
    """Last Laugh: attorno al domatore il bordo è un sorriso: due file di denti che si aprono e si chiudono piano, spezzate in tre bocche, con la punta agli angoli."""

    RADIUS = 3.6
    SIZE = (150, 128)
    ORIGIN = (75, 64)
    LOOP = 1.0
    SECONDS = 1.6
    PREVIEW = "corruption"
    GRINS = 3
    TEETH = 9

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU
        alpha = 1.0 - gone
        drawn = ease_out(clamp01(self.t / self.INTRO))
        gape = 0.6 + 0.4 * math.cos(math.tau * phase)
        turn = math.pi / 2
        grounded = hasattr(frame, "begin_ground")
        if grounded:
            frame.begin_ground()
        for g in range(self.GRINS):
            middle = turn + math.tau * g / self.GRINS
            half = 0.8 * drawn
            steps = self.TEETH * 6
            outer, inner = [], []
            for k in range(steps + 1):
                u = k / steps * 2.0 - 1.0
                a = middle + half * u
                # La bocca si stringe agli angoli e si apre in mezzo.
                wide = (1.0 - abs(u) ** 2.2) * 0.1 * (0.5 + 0.5 * gape)
                c, s = math.cos(a), math.sin(a)
                outer.append((c * reach * (0.88 + wide), s * reach * (0.88 + wide)))
                inner.append((c * reach * (0.88 - wide), s * reach * (0.88 - wide)))
            for (ox, oy), (ix, iy) in zip(outer, inner):
                capsule(frame, ox, oy * GROUND, ix, iy * GROUND, 1.0, 1, MAIN, alpha * 0.85)
            # I denti: uno su, uno giù, larghi alla gengiva e a punta.
            for k in range(3, steps - 3):
                at = k % 6
                deep = max(0.0, 1.0 - abs(at - 3) / 2.2) * 0.86
                if deep <= 0.0:
                    continue
                roots, ends = (outer, inner) if (k // 6) % 2 else (inner, outer)
                (rx, ry), (ex, ey) = roots[k], ends[k]
                capsule(frame, rx, ry * GROUND, rx + (ex - rx) * deep, (ry + (ey - ry) * deep) * GROUND, 0.8, 7, MAIN, alpha)
            for path in (outer, inner):
                for p, q in zip(path, path[1:]):
                    capsule(frame, p[0], p[1] * GROUND, q[0], q[1] * GROUND, 0.7, 5, MAIN, alpha)
        if grounded:
            frame.end_ground()


class LastLaugh3D:
    """Last Laugh: il sorriso inciso a terra; dagli angoli delle bocche sale qualche scintilla rosa."""

    RADIUS = LastLaugh.RADIUS
    GROUND = "last_laugh3d_ground"
    BODY = None
    REPEAT = LastLaugh.LOOP

    @staticmethod
    def particles():
        r = Rng(1761)
        out = Emitter()
        reach = LastLaugh.RADIUS * PPU
        for n in range(12):
            turn = math.pi / 2 + math.tau * (n % 3) / 3 + (0.86 if n % 2 else -0.86)
            out.add(EMBER, (math.cos(turn) * reach * 0.9, 1, math.sin(turn) * reach * 0.9), (r.range(-6, 6), r.range(16, 34), r.range(-6, 6)), r.range(0.4, 0.7), step=r.pick([5, 6]), delay=r.range(0.0, 0.9), bounce=False)
        return out


def tail(frame, points, bone, alpha=1.0):
    """La coda d'osso: una vertebra per punto, con la sua spina, più sottile verso il pungiglione."""
    count = len(points)
    for half, step in ((0.62, 1), (0.34, 4)):
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            capsule(frame, ax, ay, bx, by, bone * half, step, GREY, alpha)
    for n, (x, y) in enumerate(points):
        u = n / (count - 1)
        size = bone * (1.0 - 0.45 * u)
        px, py = points[min(n + 1, count - 1)]
        qx, qy = points[max(n - 1, 0)]
        c, s = join_way(qx, qy, px, py)
        for side in (-1, 1):
            capsule(frame, x, y, x - side * s * size * 2.0 - c * size * 0.8, y + side * c * size * 2.0 - s * size * 0.8, 0.8, 4, GREY, alpha)
        frame.disc(x, y, size + 0.9, 1, GREY, alpha)
        frame.disc(x, y, size, 5, GREY, alpha)
        frame.disc(x - size * 0.3, y - size * 0.3, size * 0.45, 7, GREY, alpha)


def spaced(points, count):
    """La stessa strada, con count punti a distanza uguale."""
    run = [0.0]
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        run.append(run[-1] + math.hypot(bx - ax, by - ay))
    out = []
    for n in range(count):
        want = run[-1] * n / (count - 1)
        k = min(max(sum(1 for r in run if r < want), 1), len(points) - 1)
        u = (want - run[k - 1]) / ((run[k] - run[k - 1]) or 1.0)
        out.append((points[k - 1][0] + (points[k][0] - points[k - 1][0]) * u, points[k - 1][1] + (points[k][1] - points[k - 1][1]) * u))
    return out


def join_way(ax, ay, bx, by):
    far = math.hypot(bx - ax, by - ay) or 1.0
    return (bx - ax) / far, (by - ay) / far


def stinger(frame, x, y, size, turn, alpha=1.0, hot=False):
    """Il pungiglione: una falce che finisce in x,y e arriva da turn."""
    for grow, step in ((1.0, 1), (0.76, 7 if hot else 4), (0.4, 7 if hot else 6)):
        for k in range(15):
            u = k / 14
            a = turn + 0.9 * (u - 0.2)
            px, py = x + math.cos(a) * size * u, y + math.sin(a) * size * u
            frame.disc(px, py, size * 0.27 * grow * math.sin(math.pi * min(u * 0.9 + 0.06, 1.0)) ** 0.7 + 0.3, step, MAIN, alpha)


class TailSting(Effect):
    """La puntura di Last Laugh: la coda d'osso scende ad arco, il pungiglione rosa affonda, e la coda si ritira di scatto."""

    RADIUS = 0.7
    SIZE = (72, 84)
    ORIGIN = (36, 66)
    SECONDS = 0.36
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        down = ease_out(clamp01(t / 0.07))
        back = clamp01((t - 0.18) / 0.16)
        alpha = 1.0 - back ** 2
        tip = (0.0, -2 - 30 * (1.0 - down) - 26 * back)
        points = []
        for n in range(8):
            u = n / 7
            points.append((22 * (1 - u) ** 1.6 - 9 * math.sin(math.pi * u) + 4 * u, tip[1] - 9 - 44 * (1 - u) ** 0.8))
        tail(frame, points, 2.9, alpha)
        stinger(frame, tip[0], tip[1], 15, -1.5, alpha, 0.05 < t < 0.12)
        k = clamp01((t - 0.06) / 0.2)
        if 0.0 < k < 1.0:
            frame.ring(0, 0, 4 + 11 * ease_out(k), 2.6 * (1.0 - k) + 0.4, 6, MAIN, 1.0 - k)
            for n in range(5):
                a = -math.pi * (0.12 + 0.19 * n)
                far = 4 + 16 * ease_out(k)
                frame.disc(math.cos(a) * far, math.sin(a) * far * 0.9 + 14 * k * k, 1.9 * (1.0 - k) + 0.4, 5, MAIN, 1.0 - 0.5 * k)
        frame.glow(0, -8, 16.0, 0.45 * (1.0 - k))


class TailSting3D:
    """La puntura: la coda in piedi, il cerchio a terra, gocce rosa."""

    RADIUS = TailSting.RADIUS
    GROUND = "tail_sting3d_ground"
    BODY = "tail_sting3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(1771), SPARK, 9, 6, (50, 120), (0.12, 0.3), )
        return out


class PeekabooHit(Hit):
    """Peekaboo nel duello: due foglie grandi si chiudono davanti alla faccia del boss, un attimo di niente, poi si spalancano in un lampo di petali e trattini di stupore."""

    PREVIEW = "nature"
    SIZE = (220, 190)
    ORIGIN = (110, 172)
    BITE = 0.34
    SECONDS = 1.25
    FADE = 0.25

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        close = ease_out(clamp01(t / 0.14))
        open_ = ease_out(clamp01(u / 0.12)) if u > 0.0 else 0.0
        shiver = math.sin(t * 60) * 1.5 if 0.16 < t < self.BITE else 0.0
        if u > 0.0:
            for n in range(16):
                a = math.tau * (n + 0.5 * (n % 2)) / 16
                near = 26 + 50 * ease_out(clamp01(u / 0.3))
                far = near + (26 if n % 2 else 16) * (1.0 - clamp01(u / 0.45))
                if far - near > 1.0:
                    for half, step in ((2.6, 3), (1.3, 7)):
                        capsule(frame, math.cos(a) * near, CHEST - 26 + math.sin(a) * near, math.cos(a) * far, CHEST - 26 + math.sin(a) * far, half * (1.0 - clamp01(u / 0.45)), step)
        for side in (-1, 1):
            # Chiuse stanno una sull'altra davanti alla faccia; aperte cadono ai lati.
            root = (side * (30 + 34 * open_ + 40 * (1.0 - close)), CHEST + 34 + 18 * open_)
            turn = -math.pi / 2 - side * (0.42 * close - 1.25 * open_)
            leaf(frame, root[0] + shiver * side, root[1], 104 * (0.5 + 0.5 * close) * (1.0 - 0.18 * open_), 27 * (1.0 - 0.3 * open_), turn, alpha, 1 if 0.0 < u < 0.2 else 0)
        if u > 0.0:
            for n in range(3):
                x = (n - 1) * 34
                up = 12 * ease_out(clamp01((u - 0.05 * n) / 0.16))
                y = CHEST - 82 - (10 if n == 1 else 0) - up
                if u > 0.05 * n:
                    for grow, step in ((1.0, 1), (0.62, 7)):
                        capsule(frame, x, y - 20, x, y - 5, 4.6 * grow, step, MAIN, alpha)
                        frame.disc(x, y + 6, 4.6 * grow, step, MAIN, alpha)
        pop(frame, 0, CHEST - 26, u, 30, 70.0, 0.14)
        frame.glow(0, CHEST - 20, 80.0, 0.4 * alpha * open_)

    @staticmethod
    def particles():
        return join(spray(1781, 30, 0, 80, (50, 180), (0, 150), 0.34, kind=GRIT, steps=(4, 5, 6), life=(0.5, 0.9), size=(2, 3)),
                    spray(1782, 18, 0, 90, (40, 140), (20, 120), 0.35, life=(0.2, 0.5), size=(1, 2)))


class LastLaughSting(Shot):
    """Last Laugh nel duello: la coda d'osso scende da dietro, ad arco sopra il boss, e il pungiglione gli affonda nel petto; dalla ferita si apre un sorriso rosa."""

    PREVIEW = "corruption"
    SIZE = (230, 210)
    ORIGIN = (115, 190)
    BITE = 0.2
    SECONDS = 1.15
    FADE = 0.2

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        down = clamp01(t / self.BITE) ** 2
        back = ease_out(clamp01((u - 0.42) / 0.3))
        tip = (4 + 26 * (1.0 - down) + 30 * back, CHEST - 58 * (1.0 - down) - 66 * back)
        points = []
        for n in range(40):
            v = n / 39
            x = 96 * (1 - v) ** 1.3 + (tip[0] + 12) * v - 26 * math.sin(math.pi * v)
            y = -14 * (1 - v) ** 3 + (tip[1] - 34) * v - 118 * math.sin(math.pi * v ** 0.8) * (1 - v * 0.62)
            points.append((x, max(y, -182)))
        points = spaced(points, 13)
        # Il sorriso che si apre dal colpo, dietro la coda.
        wide = ease_out(clamp01(u / 0.18)) if u > 0.0 else 0.0
        shut = clamp01((u - 0.55) / 0.3)
        if wide > 0.02:
            path = []
            for k in range(25):
                s = k / 24 * 2 - 1
                x = 58 * wide * s
                low = CHEST + 4 + 20 * (1.0 - s * s) * wide - 16 * abs(s) ** 3 * wide
                path.append((x, low, 15 * (1.0 - s ** 4) * wide * (1.0 - shut)))
            for x, y, half in path:
                capsule(frame, x, y - half, x, y + half, 3.2, 1, MAIN, alpha)
            for k, (x, y, half) in enumerate(path[1:-1]):
                tooth = 0.9 if k % 2 else 0.15
                capsule(frame, x, y - half, x, y - half + half * tooth, 1.9, 7, MAIN, alpha)
                capsule(frame, x + 2, y + half, x + 2, y + half - half * (1.05 - tooth), 1.9, 6, MAIN, alpha)
            for (ax, ay, ah), (bx, by, bh) in zip(path, path[1:]):
                for sign in (-1, 1):
                    capsule(frame, ax, ay + sign * ah, bx, by + sign * bh, 1.7, 5, MAIN, alpha)
        tail(frame, points, 6.4, alpha)
        stinger(frame, tip[0], tip[1], 40, -1.25, alpha, 0.0 < u < 0.07)
        pop(frame, 0, CHEST, u, 28, 62.0, 0.13)
        frame.glow(0, CHEST, 70.0, 0.4 * alpha * (1.0 - clamp01(u / 0.5)))

    @staticmethod
    def particles():
        return join(spray(1791, 30, 0, 60, (50, 200), (-20, 130), 0.2, life=(0.2, 0.5), size=(1, 2)),
                    spray(1792, 14, 0, 56, (30, 100), (40, 120), 0.22, kind=GRIT, steps=(4, 5, 6), life=(0.4, 0.8), size=(2, 3)))


# ---------------------------------------------------------------------------
# Il leone nella partita: semi, denti di leone, foglie coi denti
# ---------------------------------------------------------------------------

def clock_head(frame, x, y, size, alpha=1.0, full=1.0, lean=0.0):
    """La testa di un soffione: raggi sottili coi loro ciuffi, attorno a un cuore scuro. full: quanti ne restano."""
    frame.disc(x, y, size * 1.02, 2, GREY, alpha * 0.85 * full)
    rays = max(int(size * 1.7), 9)
    for ring_, step in ((1.0, 5), (0.62, 7)):
        for n in range(rays):
            if n / rays > full:
                break
            a = math.tau * (n * 0.618 % 1.0) + lean
            px, py = x + math.cos(a) * size * ring_, y + math.sin(a) * size * ring_
            if size > 9:
                capsule(frame, x, y, px, py, 0.5, step - 1, GREY, alpha)
            frame.disc(px, py, max(size * 0.14, 0.7), 7 if ring_ < 1.0 or n % 2 else 6, GREY, alpha)
    frame.disc(x, y, max(size * 0.24, 0.9), 2, MAIN, alpha)


def parachute(frame, x, y, size, turn=0.0, alpha=1.0):
    """Un seme col suo paracadute: il ciuffo in alto, il filo, il chicco in fondo."""
    c, s = math.sin(turn), -math.cos(turn)
    top = (x + c * size, y + s * size)
    capsule(frame, x, y, *top, 0.6 if size < 12 else 1.0, 6, GREY, alpha)
    for n in range(5):
        a = turn - math.pi / 2 + (n - 2) * 0.5
        end = (top[0] + math.cos(a) * size * 0.72, top[1] + math.sin(a) * size * 0.72)
        capsule(frame, *top, *end, 0.55 if size < 12 else 0.95, 7, GREY, alpha)
        if size > 8:
            frame.disc(*end, size * 0.09, 7, GREY, alpha)
    frame.disc(x, y, max(size * 0.17, 0.9), 1, MAIN, alpha)
    frame.disc(x, y, max(size * 0.1, 0.6), 4, MAIN, alpha)


def fang_leaf(frame, x, y, long, wide, turn, alpha=1.0, bright=0, inner=1):
    """Una foglia di dente di leone: la nervatura curva e, dal lato inner, i denti a punta rivolti indietro."""
    c, s = math.cos(turn), math.sin(turn)

    def at(u, v):
        bend = inner * math.sin(math.pi * u * 0.5) ** 2 * long * 0.2
        return x + c * long * u - s * (v + bend), y + s * long * u + c * (v + bend)
    teeth = 5
    for grow, step in ((1.35, 1), (1.0, 3 + bright)):
        for k in range(teeth):
            u = (k + 0.4) / (teeth + 0.4)
            deep = wide * (1.0 - 0.55 * u) * grow
            for side, share in ((inner, 1.0), (-inner, 0.42)):
                a, b, d = at(u - 0.11 * grow, 0), at(u + 0.13 * grow, 0), at(u - 0.05, side * deep * share)
                frame.tri(*a, *b, *d, step, MAIN, alpha)
        for k in range(12):
            u = k / 12
            capsule(frame, *at(u, 0), *at(u + 1 / 12, 0), (wide * 0.2 * (1.0 - u * 0.7) + 0.5) * grow, step + (1 if grow == 1.0 else 0), MAIN, alpha)
    for k in range(teeth):
        u = (k + 0.4) / (teeth + 0.4)
        capsule(frame, *at(u + 0.02, 0), *at(u - 0.03, inner * wide * (1.0 - 0.55 * u) * 0.8), 0.6, 6 + min(bright, 1), MAIN, alpha)


def leaf_jaw(frame, x, y, wide, gape, alpha=1.0, bright=0):
    """Una bocca fatta di due foglie di dente di leone: una sopra coi denti in giù, una sotto coi denti in su. gape: quanto è aperta (0 = chiusa)."""
    teeth = max(int(wide / 7), 5)
    band = wide * 0.13 + 1.8
    for side in (-1, 1):
        def edge(v, out=0.0):
            # v da -1 a 1: l'arco si stringe agli angoli.
            arch = 1.0 - v * v
            return x + v * wide, y + side * (gape * (0.35 + 0.65 * arch) + arch * band * 0.8 + out)
        for grow, step in ((1.0, 1), (0.0, 3 + bright)):
            for k in range(teeth):
                v = (k + 0.5) / teeth * 2.0 - 1.0
                half = 1.0 / teeth * (1.0 + 0.25 * grow)
                deep = band * (2.5 - 1.3 * abs(v)) + 1.4 * grow
                frame.tri(*edge(v - half), *edge(v + half), *edge(v * 0.97, -deep), step, MAIN, alpha)
                # Fuori le punte sono corte: è il bordo della foglia.
                frame.tri(*edge(v - half), *edge(v + half), *edge(v + half * 0.7, band * 0.75 + grow), step, MAIN, alpha)
            for k in range(22):
                a, b = k / 22 * 2.0 - 1.0, (k + 1) / 22 * 2.0 - 1.0
                capsule(frame, *edge(a), *edge(b), band * 0.32 * (1.0 - 0.6 * abs(a)) + 0.5 + grow, step + (0 if grow else 1), MAIN, alpha)
        for k in range(teeth):
            v = (k + 0.5) / teeth * 2.0 - 1.0
            capsule(frame, *edge(v), *edge(v * 0.97, -band * (2.0 - 1.0 * abs(v))), max(wide / 60, 0.5), 6 + min(bright, 1), MAIN, alpha)


class LionPuff(Effect):
    """Folata: una boccata di fiato arriva addosso, si arriccia in due riccioli e si apre."""

    RADIUS = 0.6
    SIZE = (60, 48)
    ORIGIN = (30, 34)
    SECONDS = 0.36
    PREVIEW = "air"

    def draw(self, frame):
        t = self.t
        k = ease_out(clamp01(t / 0.2))
        gone = clamp01((t - 0.18) / 0.17)
        for n, (side, size, lift) in enumerate(((1, 10.0, -12), (-1, 8.0, -6), (1, 6.0, -19))):
            path = []
            for q in range(20):
                u = q / 19 * clamp01(k * 1.3 - 0.12 * n)
                a = -1.2 + u * 4.6
                r = size * (1.15 - 0.75 * u)
                path.append((side * (4 + 6 * k + math.cos(a) * r), lift + math.sin(a) * r * 0.8))
            for thick, step in ((2.9, 2), (1.7, 5), (0.7, 7)):
                for m, (p, q) in enumerate(zip(path, path[1:])):
                    capsule(frame, *p, *q, thick * (0.45 + 0.55 * m / 19) * (1.0 - 0.6 * gone), step, MAIN, 1.0 - gone)
        frame.ring(0, 0, 3 + 8 * k, 2.0 * (1.0 - k) + 0.5, 5, MAIN, 1.0 - gone)
        frame.glow(0, -10, 13.0, 0.3 * (1.0 - gone))


class LionPuff3D:
    """Folata: i riccioli in piedi, il cerchietto a terra."""

    RADIUS = LionPuff.RADIUS
    GROUND = "lion_puff3d_ground"
    BODY = "lion_puff3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(1801), GRIT, 5, 8, (20, 60), (0.18, 0.32), size=1, step=7)
        return out


class Dandelion(Lasting):
    """Un dente di leone: spunta dal terreno, dondola piano col suo soffione bianco sopra le foglie coi denti."""

    RADIUS = 0.45
    SIZE = (44, 52)
    ORIGIN = (22, 44)
    LOOP = 1.6
    SECONDS = 2.4
    PREVIEW = "nature"

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        up = ease_out(clamp01(self.t / self.INTRO))
        alpha = 1.0 - gone
        sway = math.sin(math.tau * phase) * 1.6
        frame.disc(0, 0, 7 * up, 1, GREY, 0.35 * alpha, GROUND)
        for side, turn, long in ((-1, -2.75, 12), (1, -0.4, 12), (-1, -2.25, 8), (1, -0.9, 8)):
            fang_leaf(frame, side * 1.5, -1, long * up, 3.6 * up, turn, alpha, 0, -side)
        top = (sway, -21 * up)
        for half, step in ((1.5, 1), (0.8, 5)):
            capsule(frame, 0, -1, top[0] * 0.4, top[1] * 0.55, half, step, MAIN, alpha)
            capsule(frame, top[0] * 0.4, top[1] * 0.55, *top, half, step, MAIN, alpha)
        clock_head(frame, top[0], top[1] - 4 * up, 7.4 * up, alpha, 1.0, sway * 0.05)


class Dandelion3D:
    """Un dente di leone: in piedi al suo posto, l'ombra tonda sotto; ogni tanto un chicco si stacca."""

    RADIUS = Dandelion.RADIUS
    GROUND = "dandelion3d_ground"
    BODY = "dandelion3d_body"
    REPEAT = Dandelion.LOOP

    @staticmethod
    def particles():
        r = Rng(1811)
        out = Emitter()
        for n in range(2):
            out.add(GRIT, (r.range(-3, 3), 24, 0), (r.range(-14, 14), r.range(4, 12), r.range(-8, 8)), 0.9, 1, step=7, delay=0.3 + 0.7 * n, bounce=False)
        return out


class DandelionBlow(Effect):
    """Il soffione si apre: i semi coi loro paracadute se ne vanno in tutte le direzioni."""

    RADIUS = 1.8
    SIZE = (96, 88)
    ORIGIN = (48, 56)
    SECONDS = 0.7
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        k = ease_out(clamp01(t / 0.5))
        gone = clamp01((t - 0.42) / 0.28)
        if t < 0.12:
            clock_head(frame, 0, -24, 8 + 20 * t, 1.0 - t / 0.12, 1.0)
        for n in range(9):
            a = math.tau * n / 9 + 0.3
            far = 7 + (24 + 6 * (n % 3)) * k
            x, y = math.cos(a) * far, -24 + math.sin(a) * far * 0.62 - 7 * k + 9 * k * k * (n % 2)
            parachute(frame, x, y, 6.5, math.cos(a) * 0.7 + math.sin(t * 9 + n) * 0.2, 1.0 - gone)
        c = clamp01(t / 0.3)
        frame.ring(0, 0, 5 + 18 * ease_out(c), 1.6 * (1.0 - c) + 0.4, 6, MAIN, 1.0 - c)


class DandelionBlow3D:
    """Il soffio: i semi in piedi, l'anello d'aria a terra."""

    RADIUS = DandelionBlow.RADIUS
    GROUND = "dandelion_blow3d_ground"
    BODY = "dandelion_blow3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(1821), GRIT, 22, 8, (16, 50), (0.3, 0.6), size=1, step=7)
        return out


class MakeAWish(Effect):
    """Make a Wish: il seme scende dondolando, si posa sulla testa di chi l'ha preso e si apre in un ciuffo; una stellina fa il giro."""

    RADIUS = 1.0
    SIZE = (56, 84)
    ORIGIN = (28, 68)
    SECONDS = 0.9
    PREVIEW = "air"

    def draw(self, frame):
        t = self.t
        fall = clamp01(t / 0.34)
        gone = clamp01((t - 0.66) / 0.24)
        x = math.sin(fall * 6.0) * 7 * (1.0 - fall)
        y = -20 - 34 * (1.0 - fall ** 1.4)
        parachute(frame, x, y, 12, math.cos(fall * 6.0) * 0.4 * (1.0 - fall), 1.0 - gone)
        u = clamp01((t - 0.34) / 0.3)
        if u > 0.0:
            frame.ring(0, 0, 5 + 11 * ease_out(u), 2.0 * (1.0 - u) + 0.5, 6, MAIN, 1.0 - u)
            for n in range(3):
                a = math.tau * (n / 3 + u * 0.8)
                star(frame, math.cos(a) * 13, -22 + math.sin(a) * 5, 3.6 * math.sin(math.pi * clamp01(u * 0.9 + 0.1)), 7)
        frame.glow(0, -20, 15.0, 0.4 * math.sin(math.pi * clamp01((t - 0.25) / 0.5)))


class MakeAWish3D:
    """Make a Wish: il seme in piedi sopra il nemico, l'anello ai suoi piedi, i chicchi che si spargono."""

    RADIUS = MakeAWish.RADIUS
    GROUND = "make_a_wish3d_ground"
    BODY = "make_a_wish3d_body"

    @staticmethod
    def particles():
        r = Rng(1831)
        out = Emitter()
        for _ in range(6):
            turn = around(r)
            out.add(GRIT, (0, 20, 0), (math.cos(turn) * 34, r.range(10, 40), math.sin(turn) * 34), r.range(0.3, 0.5), 1, step=7, delay=0.34)
        return out


class LionsTooth(Effect):
    """Lion's Tooth: attorno al soffione si apre una bocca di foglie coi denti, sopra e sotto; si chiude di scatto, e il soffione scoppia."""

    RADIUS = 1.4
    SIZE = (84, 88)
    ORIGIN = (42, 60)
    SECONDS = 0.72
    PREVIEW = "nature"
    SNAP = 0.18

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        rise = ease_out(clamp01(t / 0.12))
        shut = clamp01((t - self.SNAP) / 0.05) ** 2
        gone = clamp01((t - 0.46) / 0.26)
        frame.ring(0, 0, reach * rise, 1.6, 5, MAIN, 1.0 - clamp01((t - 0.3) / 0.25))
        k = clamp01((t - self.SNAP - 0.04) / 0.22)
        if t < self.SNAP + 0.05:
            for half, step in ((1.5, 1), (0.8, 5)):
                capsule(frame, 0, 0, 0, -18 * rise, half, step, MAIN)
            clock_head(frame, 0, -20, 7.5 * rise, 1.0)
        if 0.0 < k < 1.0:
            for n in range(8):
                a = -math.pi * (0.06 + 0.126 * n)
                parachute(frame, math.cos(a) * (12 + 16 * k), -20 + math.sin(a) * (10 + 16 * k), 4.6, math.cos(a) * 0.6, 1.0 - k)
        again = 0.18 * math.sin(math.pi * clamp01((t - 0.3) / 0.12))
        leaf_jaw(frame, 0, -16, 19 * rise, 15 * rise * (1.0 - shut) + 15 * again, 1.0 - gone, 2 if 0.0 < k < 0.35 else 0)
        if 0.0 < k < 1.0:
            star(frame, 0, -16, 16 * (1.0 - k), 7)
        frame.glow(0, -14, 24.0, 0.45 * (1.0 - gone) * shut)


class LionsTooth3D:
    """Lion's Tooth: le foglie coi denti in piedi, il cerchio a terra, pezzetti di foglia e di soffione che saltano."""

    RADIUS = LionsTooth.RADIUS
    GROUND = "lions_tooth3d_ground"
    BODY = "lions_tooth3d_body"
    LIGHT = (0.5, 1.8, 0.2, 0.2)

    @staticmethod
    def particles():
        r = Rng(1841)
        out = Emitter()
        for _ in range(12):
            turn, push = around(r), r.range(20, 64)
            out.add(GRIT, (0, r.range(6, 16), 0), (math.cos(turn) * push, r.range(40, 110), math.sin(turn) * push), r.range(0.3, 0.5), r.pick([1, 2]), step=r.pick([4, 5, 7]), delay=LionsTooth.SNAP + 0.04)
        return out


# ---------------------------------------------------------------------------
# Il leone nel duello, addosso al boss
# ---------------------------------------------------------------------------

class MakeAWishHit(Shot):
    """Make a Wish nel duello: la criniera intera arriva in un soffio, una nuvola di semi coi paracadute che gli gira davanti agli occhi; poi si posano, uno qua e uno là, su spalle e petto."""

    PREVIEW = "air"
    SIZE = (240, 190)
    ORIGIN = (120, 172)
    BITE = 0.3
    SECONDS = 1.5
    FADE = 0.3
    SEEDS = 17
    SEATS = [((n % 6) / 2.5 - 1.0 + 0.13 * ((n * 7) % 3 - 1), (n // 6) / 3.0 + 0.11 * ((n * 5) % 4)) for n in range(17)]

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        face = CHEST - 34
        came = clamp01(t / self.BITE)
        # Il soffio: tre onde d'aria che portano i semi.
        for n in range(3):
            path = []
            for k in range(26):
                v = k / 25 * ease_out(came)
                path.append((-112 + 112 * v, face + 44 * (1 - v) + math.sin(v * 7 + n * 2.1 + t * 6) * (15 - 5 * n) + (n - 1) * 12))
            fade = clamp01((u - 0.02) / 0.26) if u > 0.0 else 0.0
            for thick, step in ((3.6, 2), (1.9, 6)):
                for m, (p, q) in enumerate(zip(path, path[1:])):
                    capsule(frame, *p, *q, thick * (m / 25) ** 0.6 * (1.0 - fade), step, MAIN, (1.0 - fade) * alpha)
        whirl = ease_out(clamp01(u / 0.62)) if u > 0.0 else 0.0
        for n in range(self.SEEDS):
            seat = self.SEATS[n]
            a = math.tau * (n * 0.618) + t * 5.5
            if u <= 0.0:
                v = clamp01(came * 1.25 - 0.25 * (n / self.SEEDS))
                x, y = -112 + 112 * v + math.cos(a) * 16 * v, face + 44 * (1 - v) + math.sin(a) * 16
            else:
                orbit = 48 - 8 * (n % 3)
                ox, oy = math.cos(a) * orbit, face + math.sin(a) * orbit * 0.42
                rest = clamp01((whirl - 0.55 - 0.02 * (n % 9)) / 0.28)
                sx, sy = seat[0] * 54, face + 26 + seat[1] * 60
                x, y = ox + (sx - ox) * rest, oy + (sy - oy) * rest
            parachute(frame, x, y, 15 - 2 * (n % 3), math.cos(a) * 0.5, alpha)
        if u > 0.0:
            for n in range(3):
                a = math.tau * (n / 3) - t * 4.0
                star(frame, math.cos(a) * 46, face - 22 + math.sin(a) * 11, 10 * math.sin(math.pi * clamp01(u / 0.8)), 7)
        pop(frame, 0, face, u, 24, 56.0, 0.14)
        frame.glow(0, face, 70.0, 0.35 * alpha * clamp01(u / 0.1))

    @staticmethod
    def particles():
        return join(spray(1851, 26, 0, 86, (30, 130), (0, 90), 0.3, kind=GRIT, steps=(6, 7), life=(0.5, 1.1), size=(1, 2)))


class LionsToothHit(Hit):
    """Lion's Tooth nel duello: dai soffioni ai piedi del boss si aprono tre bocche di foglie coi denti, una più grande dell'altra, che lo mordono dal basso in alto; a ogni morso un soffione scoppia."""

    PREVIEW = "nature"
    SIZE = (236, 196)
    ORIGIN = (118, 178)
    BITE = 0.2
    SECONDS = 1.35
    FADE = 0.25
    BEATS = (0.18, 0.36)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        up = ease_out(clamp01(t / 0.16))
        for n, (spot, size) in enumerate(((-84, 12), (80, 13), (-52, 9), (54, 9))):
            burst_ = clamp01((u - 0.09 * n) / 0.3) if u > 0.0 else 0.0
            if burst_ < 1.0:
                top = -40 - 10 * (n % 2)
                capsule(frame, spot, 0, spot, top * up, 1.6, 4, MAIN, alpha * (1.0 - burst_))
                if burst_ <= 0.0:
                    clock_head(frame, spot, top * up, size * up, alpha)
                for k in range(6 if burst_ > 0.0 else 0):
                    a = -math.pi * (0.1 + 0.16 * k)
                    parachute(frame, spot + math.cos(a) * 34 * burst_, top + math.sin(a) * 34 * burst_, 10, math.cos(a) * 0.6, alpha * (1.0 - burst_))
        bites = ((0.0, -26, CHEST + 46, 46), (self.BEATS[0], 26, CHEST + 14, 52), (self.BEATS[1], 0, CHEST - 22, 64))
        for n, (beat, x, y, wide) in enumerate(bites):
            v = u - beat
            shut = clamp01((v + 0.06) / 0.06) ** 2
            rise = ease_out(clamp01((v + 0.19) / 0.13))
            gone = clamp01((v - 0.26) / 0.26)
            if rise > 0.02 and gone < 1.0:
                leaf_jaw(frame, x, y, wide * rise, 38 * rise * (1.0 - shut), alpha * (1.0 - gone), 2 if 0.0 < v < 0.08 else 0)
            pop(frame, x, y, v, 20 + 4 * n, 50.0 + 8 * n, 0.12)
        frame.glow(0, CHEST, 80.0, 0.4 * alpha * clamp01(u / 0.06) * (1.0 - clamp01((u - 0.5) / 0.4)))

    @staticmethod
    def particles():
        return join(spray(1861, 26, 0, 40, (50, 170), (10, 150), 0.2, kind=GRIT, steps=(4, 5, 6), life=(0.4, 0.9), size=(2, 3)),
                    spray(1862, 26, 0, 80, (50, 180), (0, 150), 0.52, kind=GRIT, steps=(5, 6, 7), life=(0.4, 0.9), size=(1, 3)))


class SeedSprout(Hit):
    """I semi germogliano addosso al boss: tre denti di leone gli spuntano di colpo da spalla, petto e fianco, e i soffioni si aprono."""

    PREVIEW = "nature"
    SIZE = (200, 180)
    ORIGIN = (100, 166)
    BITE = 0.12
    SECONDS = 1.0
    FADE = 0.25
    SPOTS = ((-34, 4, -0.5, 0.0), (30, -26, 0.55, 0.05), (4, 34, 0.1, 0.1))

    def draw(self, frame):
        t, alpha = self.t, self.shown()
        for x, dy, lean, wait in self.SPOTS:
            v = t - self.BITE - wait + 0.06
            if v <= 0.0:
                continue
            up = ease_out(clamp01(v / 0.12)) * (1.0 + 0.16 * math.sin(clamp01(v / 0.3) * math.pi))
            y = CHEST + dy
            top = (x + math.sin(lean) * 40 * up, y - math.cos(lean) * 40 * up)
            for side in (-1, 1):
                fang_leaf(frame, x, y, 26 * up, 9 * up, -math.pi / 2 + lean + side * 1.05, alpha, 0, -side)
            for half, step in ((3.0, 1), (1.7, 5)):
                capsule(frame, x, y, *top, half, step, MAIN, alpha)
            clock_head(frame, *top, 14 * up, alpha, 1.0, v)
            pop(frame, x, y, v - 0.06, 16, 38.0, 0.12)

    @staticmethod
    def particles():
        return join(spray(1871, 30, 0, 66, (40, 150), (10, 130), 0.14, kind=GRIT, steps=(5, 6, 7), life=(0.4, 0.8), size=(1, 3)))


TWO_SHEETS = {"headbutt": Headbutt, "headbutt3d_ground": part(Headbutt, "ground"), "headbutt3d_body": part(Headbutt, "body"),
              "pile_driver": PileDriver, "pile_driver3d_ground": part(PileDriver, "ground"), "pile_driver3d_body": part(PileDriver, "body"),
              "full_throttle": FullThrottle, "full_throttle3d_one": stood(FullThrottle),
              "glass_spark": GlassSpark, "glass_spark3d_body": part(GlassSpark, "body"),
              "buried_bolt": BuriedBolt, "buried_bolt3d_ground": part(BuriedBolt, "ground"), "buried_bolt3d_body": part(BuriedBolt, "body"),
              "glass_quake": GlassQuake, "glass_quake3d_ground": part(GlassQuake, "ground"), "glass_quake3d_body": part(GlassQuake, "body"),
              "bodyguard": Bodyguard, "bodyguard3d_ground": part(Bodyguard, "ground"),
              "ear_thorn": EarThorn, "ear_thorn3d_ground": part(EarThorn, "ground"), "ear_thorn3d_body": part(EarThorn, "body"),
              "peekaboo": Peekaboo, "peekaboo3d_ground": part(Peekaboo, "ground"), "peekaboo3d_body": part(Peekaboo, "body"),
              "last_laugh": LastLaugh, "last_laugh3d_ground": part(LastLaugh, "ground"),
              "tail_sting": TailSting, "tail_sting3d_ground": part(TailSting, "ground"), "tail_sting3d_body": part(TailSting, "body"),
              "lion_puff": LionPuff, "lion_puff3d_ground": part(LionPuff, "ground"), "lion_puff3d_body": part(LionPuff, "body"),
              "dandelion": Dandelion, "dandelion3d_ground": part(Dandelion, "ground"), "dandelion3d_body": part(Dandelion, "body"),
              "dandelion_blow": DandelionBlow, "dandelion_blow3d_ground": part(DandelionBlow, "ground"), "dandelion_blow3d_body": part(DandelionBlow, "body"),
              "make_a_wish": MakeAWish, "make_a_wish3d_ground": part(MakeAWish, "ground"), "make_a_wish3d_body": part(MakeAWish, "body"),
              "lions_tooth": LionsTooth, "lions_tooth3d_ground": part(LionsTooth, "ground"), "lions_tooth3d_body": part(LionsTooth, "body")}
TWO_VOLUMES = {"headbutt3d": Headbutt3D, "pile_driver3d": PileDriver3D,
               "full_throttle3d": span_volume("FullThrottle3D", FullThrottle.__doc__, "full_throttle3d_one", FullThrottle.RADIUS, 11, 14.0, full_throttle_bits),
               "glass_spark3d": GlassSpark3D, "buried_bolt3d": BuriedBolt3D, "glass_quake3d": GlassQuake3D, "bodyguard3d": Bodyguard3D,
               "ear_thorn3d": EarThorn3D, "peekaboo3d": Peekaboo3D, "last_laugh3d": LastLaugh3D, "tail_sting3d": TailSting3D,
               "lion_puff3d": LionPuff3D, "dandelion3d": Dandelion3D, "dandelion_blow3d": DandelionBlow3D, "make_a_wish3d": MakeAWish3D, "lions_tooth3d": LionsTooth3D}
TWO_LINKS = {"signatures/pile_driver": "pile_driver", "signatures/full_throttle": "full_throttle",
             "signatures/buried_bolt": "buried_bolt", "signatures/glass_quake": "glass_quake", "body/bodyguard": "bodyguard",
             "signatures/peekaboo": "peekaboo", "signatures/last_laugh": "last_laugh",
             "signatures/make_a_wish": "make_a_wish", "signatures/lions_tooth": "lions_tooth"}
TWO_EXTRA_LIBRARY = ["headbutt", "glass_spark", "ear_thorn", "tail_sting", "lion_puff", "dandelion", "dandelion_blow"]
TWO_HITS = {
    "signatures/pile_driver": ("pile_driver_hit", PileDriverHit, "PUSH"),
    "signatures/full_throttle": ("full_throttle_hit", FullThrottleHit, "PUSH"),
    "signatures/buried_bolt": ("buried_bolt_hit", BuriedBoltHit, "SHOCK"),
    "signatures/glass_quake": ("glass_quake_hit", GlassQuakeHit, "TRIP"),
    "signatures/peekaboo": ("peekaboo_hit", PeekabooHit, "TWIST"),
    "signatures/make_a_wish": ("make_a_wish_hit", MakeAWishHit, "TWIST"),
    "signatures/lions_tooth": ("lions_tooth_hit", LionsToothHit, "SHOCK"),
    # I semi che germogliano al giro dopo non sono una mossa: la loro versione sta in data/duel/.
    "../duel/semi_versione": ("seed_sprout", SeedSprout, "PUSH"),
}
TWO_MOMENTS = {"trigger_sheet": {"signatures/last_laugh": ("last_laugh_sting", LastLaughSting, None)},
               "answer_sheet": {"../duel/semi_versione": ("seed_sprout", SeedSprout, None)}}
