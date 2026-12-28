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
from vfx_moves import Lasting, ground_lines, loop_times, span_volume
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


TWO_SHEETS = {"headbutt": Headbutt, "headbutt3d_ground": part(Headbutt, "ground"), "headbutt3d_body": part(Headbutt, "body"),
              "pile_driver": PileDriver, "pile_driver3d_ground": part(PileDriver, "ground"), "pile_driver3d_body": part(PileDriver, "body"),
              "full_throttle": FullThrottle, "full_throttle3d_one": stood(FullThrottle)}
TWO_VOLUMES = {"headbutt3d": Headbutt3D, "pile_driver3d": PileDriver3D,
               "full_throttle3d": span_volume("FullThrottle3D", FullThrottle.__doc__, "full_throttle3d_one", FullThrottle.RADIUS, 11, 14.0, full_throttle_bits)}
TWO_LINKS = {"signatures/pile_driver": "pile_driver", "signatures/full_throttle": "full_throttle"}
TWO_EXTRA_LIBRARY = ["headbutt"]
TWO_HITS = {
    "signatures/pile_driver": ("pile_driver_hit", PileDriverHit, "PUSH"),
    "signatures/full_throttle": ("full_throttle_hit", FullThrottleHit, "PUSH"),
}
TWO_MOMENTS = {}
