"""I disegni del montone, dello scorpione, del pipistrello e dell'axolotl (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, join, oval, pop, spray
from vfx_group_one import facet
from vfx_line_volumes import burst, dust_ring, part
from vfx_lines import Effect, capsule, star
from vfx_moves import Lasting, ground_lines, loop_times
from vfx_volume import Emitter, around


# ---------------------------------------------------------------------------
# Il montone nella partita
# ---------------------------------------------------------------------------

def horn(frame, x, y, size, side, grow=1.0, hot=0, alpha=1.0, thick=0.34, turns=1.55):
    """Un corno d'ariete arrotolato: parte dalla fronte, gira in fuori e torna avanti, con gli anelli incisi. side = -1 o 1; grow = quanto è già srotolato."""
    marks = 30
    cx = x + side * size
    for outline in (True, False):
        for k in range(int(marks * grow) + 1):
            u = k / marks
            turn = math.pi + u * turns * math.pi
            r = size * (1.0 - 0.5 * u)
            half = size * thick * (1.0 - 0.78 * u)
            px, py = cx + side * math.cos(turn) * r, y + math.sin(turn) * r
            if outline:
                frame.disc(px, py, half + 1.1, 1, MAIN, alpha)
            else:
                frame.disc(px, py, half, (3 if k % 4 == 0 else 5) + hot, MAIN, alpha)
                frame.disc(px - 0.3, py - half * 0.4, half * 0.42, min(6 + hot, 7), MAIN, alpha)


class Butt(Effect):
    """Zuccata: la fronte arriva: due corni di brace si aprono di scatto attorno a una botta bianca, e qualche favilla salta in avanti."""

    RADIUS = 0.8
    SIZE = (62, 60)
    ORIGIN = (31, 42)
    SECONDS = 0.36
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        out = ease_out(clamp01(t / 0.12))
        gone = clamp01((t - 0.16) / 0.18)
        ground_lines(frame, [(math.cos(a) * 5, math.sin(a) * 5, math.cos(a) * (6 + 12 * out), math.sin(a) * (6 + 12 * out), 5 if n % 2 else 3) for n, a in enumerate((0.25, 0.75, 1.25, 1.9, 2.4, 2.9))], MAIN, 1.0 - gone)
        for side in (-1, 1):
            horn(frame, side * (3 + 2 * out), -13, 7.0 + 3.0 * out, side, clamp01(t / 0.1), 1 if t < 0.12 else 0, 1.0 - gone, 0.4, 1.35)
        # La fronte, fra i due corni.
        for half, step in ((7.0, 1), (5.8, 4), (3.6, 6)):
            frame.disc(0, -11 + 1.5 * out, half, step, MAIN, 1.0 - gone, 1.25)
        if t < 0.18:
            star(frame, 0, -11, 13 * (1.0 - t / 0.18), 7)
            frame.disc(0, -11, 5.5 * (1.0 - t / 0.18), 7)
        frame.glow(0, -10, 17.0, 0.45 * (1.0 - gone))


class Butt3D:
    """Zuccata: i corni in piedi, i solchi a terra, le faville e un po' di terra dagli zoccoli."""

    RADIUS = Butt.RADIUS
    GROUND = "butt3d_ground"
    BODY = "butt3d_body"

    @staticmethod
    def particles():
        r = Rng(2601)
        out = Emitter()
        burst(out, r, EMBER, 12, 9, (50, 140), (0.18, 0.4))
        dust_ring(out, r, 5, 8, (25, 60), (0.2, 0.4), (2, 3))
        return out


HOT_TONGUES = [(math.tau * (n + 0.3 * math.sin(n * 2.7)) / 11, 0.62 + 0.26 * abs(math.sin(n * 1.9)), 0.75 + 0.4 * abs(math.sin(n * 3.3))) for n in range(11)]


class HotheadBlast(Effect):
    """Hothead: la fronte batte e lo scoppio esce tutto in avanti e in tondo: due corni di fuoco grandi si srotolano dal centro, sotto un cerchio che corre fuori e lingue che restano un attimo."""

    RADIUS = 1.6
    SIZE = (92, 104)
    ORIGIN = (46, 72)
    SECONDS = 0.75
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        wave = ease_out(clamp01(t / 0.22))
        spent = clamp01((t - 0.1) / 0.24)
        gone = clamp01((t - 0.3) / 0.4)
        frame.ring(0, 0, reach * (0.25 + 0.75 * wave), 5.0 * (1.0 - spent) + 0.5, 6, MAIN, 1.0 - spent)
        frame.ring(0, 0, reach * (0.15 + 0.55 * wave), 2.4 * (1.0 - spent) + 0.4, 3, MAIN, 1.0 - spent)
        # Il terreno bruciato dove ha battuto la fronte.
        cracks = []
        for turn, far, _ in HOT_TONGUES[::2]:
            end = reach * 0.8 * wave
            cracks.append((math.cos(turn) * reach * 0.14, math.sin(turn) * reach * 0.14, math.cos(turn + 0.2) * end, math.sin(turn + 0.2) * end, 5 if t < 0.35 else 2))
        ground_lines(frame, cracks, MAIN, 1.0 - gone)
        for turn, far, size in sorted(HOT_TONGUES, key=lambda p: math.sin(p[0])):
            lit = ease_out(clamp01((t - 0.03) / 0.12)) * (1.0 - clamp01((t - 0.28 - 0.12 * size) / 0.26))
            if lit > 0.12:
                flame(frame, math.cos(turn) * reach * far * (0.5 + 0.5 * wave), math.sin(turn) * reach * far * GROUND * (0.5 + 0.5 * wave), 4.6 * size * lit, t * 3.1 + far * 5, 0.5 + 0.6 * lit)
        # I due corni, in piedi: si srotolano e si sfaldano.
        rise = ease_out(clamp01(t / 0.16))
        left = 1.0 - clamp01((t - 0.24) / 0.22)
        if left > 0.0:
            for side in (-1, 1):
                horn(frame, side * 5, -20 - 6 * rise, 9 + 8 * rise, side, clamp01(t / 0.14), 1 if t < 0.2 else 0, left, 0.36)
        if t < 0.16:
            star(frame, 0, -14, 28 * (1.0 - t / 0.16), 7)
            frame.disc(0, -14, 12 * (1.0 - t / 0.16), 7)
        frame.glow(0, -12, 40.0, 0.55 * (1.0 - clamp01(t / 0.4)))


class HotheadBlast3D:
    """Hothead: corni e lingue in piedi, cerchio e bruciature a terra, brace e zolle che volano."""

    RADIUS = HotheadBlast.RADIUS
    GROUND = "hothead3d_ground"
    BODY = "hothead3d_body"
    LIGHT = (0.9, 2.8, 0.02, 0.35)

    @staticmethod
    def particles():
        r = Rng(2611)
        out = Emitter()
        dust_ring(out, r, 12, 10, (60, 120), (0.3, 0.55), (3, 5))
        burst(out, r, EMBER, 26, 8, (70, 190), (0.25, 0.6))
        for _ in range(10):
            turn, push = around(r), r.range(40, 100)
            out.add(GRIT, (math.cos(turn) * 8, 5, math.sin(turn) * 8), (math.cos(turn) * push, r.range(80, 170), math.sin(turn) * push), r.range(0.4, 0.7), r.pick([1, 2, 2]), step=r.pick([2, 3]))
        return out


WALL_STONES = [(math.tau * n / 12 + 0.12 * math.sin(n * 3.7), 0.8 + 0.12 * abs(math.sin(n * 2.1)), 0.75 + 0.45 * abs(math.sin(n * 1.7))) for n in range(12)]


class Hardheaded(Lasting):
    """Hardheaded: si pianta: attorno agli zoccoli la terra si spacca e si alza un giro basso di pietre, che dura finché fa da muro."""

    RADIUS = 1.8
    SIZE = (76, 72)
    ORIGIN = (38, 44)
    PREVIEW = "earth"

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU
        up = ease_out(clamp01(self.t / 0.18)) * (1.0 - gone)
        alpha = 1.0 - gone
        cracks = []
        for n in range(9):
            turn = math.tau * n / 9 + 0.3 * math.sin(n * 2.3)
            mid, end = reach * 0.45, reach * (0.74 + 0.16 * math.sin(n * 1.3))
            bend = turn + 0.24 * math.sin(n * 5.1)
            cracks += [(math.cos(turn) * reach * 0.2, math.sin(turn) * reach * 0.2, math.cos(turn) * mid, math.sin(turn) * mid, 1), (math.cos(turn) * mid, math.sin(turn) * mid, math.cos(bend) * end, math.sin(bend) * end, 2)]
        ground_lines(frame, cracks, MAIN, alpha * min(self.t / 0.12, 1.0))
        for n, (turn, far, size) in sorted(enumerate(WALL_STONES), key=lambda p: math.sin(p[1][0])):
            x, y = math.cos(turn) * reach * far, math.sin(turn) * reach * far * GROUND
            # Un tremito che gira: la terra spinge ancora.
            tall = (8.5 * size + 0.9 * math.sin(phase * math.tau + n * 1.1)) * up
            wide = 3.8 * size
            if tall < 1.0:
                continue
            lean = math.cos(turn) * 2.2
            facet(frame, [(x - wide - 1, y + 1), (x + wide + 1, y + 1), (x + wide * 0.6 + lean + 1, y - tall - 1), (x - wide * 0.4 + lean - 1, y - tall * 0.8 - 1)], 1, MAIN, alpha)
            facet(frame, [(x - wide, y), (x + wide, y), (x + wide * 0.6 + lean, y - tall), (x - wide * 0.4 + lean, y - tall * 0.8)], 3, MAIN, alpha)
            facet(frame, [(x - wide, y), (x - wide * 0.1, y), (x + wide * 0.1 + lean, y - tall * 0.92), (x - wide * 0.4 + lean, y - tall * 0.8)], 5, MAIN, alpha)


class Hardheaded3D:
    """Hardheaded: le crepe a terra, le pietre in piedi, la polvere di quando si pianta."""

    RADIUS = Hardheaded.RADIUS
    GROUND = "hardheaded3d_ground"
    BODY = "hardheaded3d_body"

    @staticmethod
    def particles():
        r = Rng(2621)
        out = Emitter()
        dust_ring(out, r, 16, 18, (40, 90), (0.3, 0.6), (3, 5))
        for _ in range(12):
            turn, push = around(r), r.range(20, 60)
            out.add(GRIT, (math.cos(turn) * 18, 3, math.sin(turn) * 18), (math.cos(turn) * push, r.range(60, 130), math.sin(turn) * push), r.range(0.3, 0.55), r.pick([1, 2, 2]), step=r.pick([3, 4, 5]))
        return out


class HeadOn(Effect):
    """Head-On: due fronti che si scontrano: due mezze lune si schiacciano una contro l'altra, e l'urto schizza via dritto in su e in giù, come una riga."""

    RADIUS = 1.0
    SIZE = (76, 88)
    ORIGIN = (38, 60)
    SECONDS = 0.42
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        shut = ease_out(clamp01(t / 0.08))
        gone = clamp01((t - 0.16) / 0.24)
        wave = ease_out(clamp01((t - 0.05) / 0.2))
        mid = -15
        for side in (-1, 1):
            # La fronte: un arco spesso, col corno arrotolato dietro.
            x = side * (15 - 11 * shut + 5 * gone)
            for thick, step in ((6.4, 1), (4.8, 4), (2.2, 6)):
                for k in range(-6, 7):
                    a = k / 6 * 0.95
                    frame.disc(x + side * (1.0 - math.cos(a)) * 14, mid + math.sin(a) * 13, thick * 0.5 * math.cos(a) ** 0.5, step, MAIN, 1.0 - gone)
            horn(frame, x + side * 3, mid - 6, 6.0, side, 1.0, 0, 1.0 - gone, 0.36)
        if t > 0.05:
            left = 1.0 - clamp01((t - 0.05) / 0.2)
            for way in (-1, 1):
                for n in range(-2, 3):
                    a = way * math.pi / 2 + n * 0.17
                    near, far = 4 + 14 * wave, 9 + (30 - 5 * abs(n)) * wave
                    capsule(frame, math.cos(a) * near, mid + math.sin(a) * near * 0.8, math.cos(a) * far, mid + math.sin(a) * far * 0.8, 1.5 * left + 0.2, 7 if n % 2 == 0 else 5, MAIN, left)
            star(frame, 0, mid, 20 * left, 7)
            frame.ring(0, 0, 5 + 13 * wave, 3.0 * left + 0.4, 5, MAIN, left)
        frame.glow(0, mid, 24.0, 0.5 * (1.0 - clamp01(t / 0.3)))


class HeadOn3D:
    """Head-On: le due fronti in piedi, l'anello a terra, scintille ai lati."""

    RADIUS = HeadOn.RADIUS
    GROUND = "head_on3d_ground"
    BODY = "head_on3d_body"

    @staticmethod
    def particles():
        r = Rng(2631)
        out = Emitter()
        burst(out, r, SPARK, 18, 14, (80, 190), (0.14, 0.32))
        dust_ring(out, r, 7, 8, (40, 90), (0.25, 0.45), (2, 4))
        return out


# ---------------------------------------------------------------------------
# Il montone nel duello, addosso al boss
# ---------------------------------------------------------------------------

class HotheadHit(Hit):
    """Hothead: la fronte lo prende in pieno petto: i due corni di fuoco gli si srotolano addosso, uno per lato, lo stringono, e poi scoppiano verso l'alto."""

    PREVIEW = "fire"
    SIZE = (210, 190)
    ORIGIN = (105, 172)
    BITE = 0.14
    SECONDS = 1.15
    FADE = 0.28
    BEATS = (0.18,)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        if u < 0.0:
            k = clamp01(t / self.BITE)
            for n in range(6):
                y = CHEST - 22 + 9 * n
                capsule(frame, -84 + 40 * k - 6 * (n % 2), y, -20 + 16 * k, y + (CHEST - y) * 0.4 * k, 2.6 * k + 0.4, 4 + n % 3, MAIN, 0.9)
            return
        for n in range(3):
            w = (u - 0.09 * n) / 0.36
            if 0.0 < w < 1.0:
                oval(frame, 0, CHEST, 20 + 60 * ease_out(w), 22 + 48 * ease_out(w), 5.0 * (1.0 - w) + 0.8, 7 - n, MAIN, 1.0 - w)
        # I corni: si srotolano, si stringono, poi si sfaldano verso l'alto.
        roll = clamp01(u / 0.16)
        squeeze = ease_out(clamp01((u - 0.14) / 0.1))
        apart = clamp01((u - 0.34) / 0.3)
        if apart < 1.0:
            for side in (-1, 1):
                horn(frame, side * (10 - 5 * squeeze), CHEST - 16 - 34 * apart, 25 + 9 * roll - 5 * squeeze, side, roll, 1 if 0.14 < u < 0.26 else 0, (1.0 - apart) * alpha, 0.33)
        # Lo scoppio: lingue che salgono dal petto e dai fianchi.
        for n in range(11):
            v = (u - 0.2 - 0.02 * (n % 4)) / 0.62
            if 0.0 < v < 1.0:
                a = -math.pi * (0.04 + 0.092 * n)
                far = 16 + 46 * ease_out(v)
                flame(frame, math.cos(a) * far, CHEST + 16 + math.sin(a) * far * 0.9 - 14 * v, 9.0 * (1.0 - v) + 1.0, t * 2.7 + n * 0.31, 1.0 - 0.45 * v)
        for n in range(2):
            w = (u - 0.05 - 0.16 * n) / 0.4
            if 0.0 < w < 1.0:
                oval(frame, 0, 2, 22 + 66 * ease_out(w), 5 + 11 * ease_out(w), 4.0 * (1.0 - w) + 0.8, 6 - 2 * n, MAIN, 1.0 - w)
        pop(frame, 0, CHEST, u, 34, 74.0, 0.14)
        pop(frame, 0, CHEST - 12, u - 0.18, 28, 58.0, 0.14)
        frame.glow(0, CHEST, 80.0, 0.5 * alpha * (1.0 - clamp01(u / 0.6)))

    @staticmethod
    def particles():
        return join(spray(2641, 44, 0, 60, (60, 230), (-20, 200), 0.14, kind=EMBER, steps=(5, 6, 7), life=(0.3, 0.8), size=(1, 2, 2)),
                    spray(2642, 26, 0, 76, (40, 170), (60, 230), 0.32, kind=EMBER, steps=(4, 5, 6), life=(0.4, 0.9), size=(2, 3)),
                    spray(2643, 14, 0, 4, (60, 150), (20, 80), 0.16, kind=GRIT, steps=(2, 3), life=(0.3, 0.6), size=(2, 3)))


class HardheadedHit(Hit):
    """Hardheaded: davanti a chi è protetto si alza una fronte di pietra coi due corni: il colpo ci batte contro, le crepe si accendono e le schegge tornano indietro."""

    PREVIEW = "earth"
    SIZE = (200, 180)
    ORIGIN = (100, 162)
    BITE = 0.14
    SECONDS = 1.2
    FADE = 0.3
    BEATS = (0.2,)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        up = ease_out(clamp01(t / self.BITE))
        sink = clamp01((u - 0.72) / 0.32) ** 1.6
        shake = 2.4 * math.sin(u * 90) * (1.0 - clamp01((u - 0.2) / 0.16)) if u > 0.2 else 0.0
        base = 6 + 70 * (1.0 - up) + 60 * sink
        # I corni, dietro la fronte.
        for side in (-1, 1):
            horn(frame, side * 20 + shake, base - 70, 25, side, up, 0, alpha, 0.4, 1.7)
        # La fronte: un muso d'ariete sfaccettato, largo in alto e stretto in fondo.
        front = [(-13, 0), (13, 0), (19, -30), (35, -56), (27, -86), (-27, -86), (-35, -56), (-19, -30)]
        facet(frame, [(x * 1.06 + shake, base + y * 1.02 + 1) for x, y in front], 1, MAIN, alpha)
        facet(frame, [(x + shake, base + y) for x, y in front], 3, MAIN, alpha)
        for side in (-1, 1):
            facet(frame, [(side * x + shake, base + y) for x, y in ((9, -60), (35, -56), (27, -86), (10, -80))], 4 if side < 0 else 3, MAIN, alpha)
            # L'occhio: una fessura scura sotto l'arcata, accesa quando il colpo arriva.
            facet(frame, [(side * x + shake, base + y) for x, y in ((11, -50), (27, -56), (25, -48), (14, -44))], 7 if 0.2 < u < 0.42 else 0, MAIN, alpha)
        facet(frame, [(x + shake, base + y) for x, y in ((-10, -86), (10, -86), (9, -52), (11, -12), (-11, -12), (-9, -52))], 5, MAIN, alpha)
        for side in (-1, 1):
            facet(frame, [(side * x + shake, base + y) for x, y in ((2, -9), (9, -12), (7, -4))], 1, MAIN, alpha)
        # Il colpo ci batte: crepe accese dal centro.
        if u > 0.2:
            run = clamp01((u - 0.2) / 0.1)
            state = np.random.RandomState(2651)
            for n in range(7):
                a = math.tau * n / 7 + state.uniform(-0.3, 0.3)
                x, y = shake, base - 48
                for k in range(3):
                    nx = x + math.cos(a + state.uniform(-0.5, 0.5)) * 9 * run
                    ny = y + math.sin(a + state.uniform(-0.5, 0.5)) * 10 * run
                    capsule(frame, x, y, nx, ny, 1.6 - 0.4 * k, 7 if u < 0.4 else 1, MAIN, alpha)
                    x, y = nx, ny
            pop(frame, 0, base - 48, u - 0.2, 32, 66.0, 0.15)
        for n in range(3):
            w = (u - 0.02 - 0.2 * (n > 0) - 0.08 * n) / 0.4
            if 0.0 < w < 1.0:
                oval(frame, 0, 3, 30 + 56 * ease_out(w), 6 + 10 * ease_out(w), 4.0 * (1.0 - w) + 0.8, 5 - n, MAIN, 1.0 - w)
        frame.glow(0, base - 48, 60.0, 0.3 * alpha * (1.0 - clamp01((u - 0.2) / 0.3)) if u > 0.2 else 0.0)

    @staticmethod
    def particles():
        return join(spray(2661, 26, 0, 4, (50, 150), (30, 130), 0.12, kind=GRIT, steps=(3, 4, 5), life=(0.3, 0.6), size=(2, 3)),
                    spray(2662, 34, 0, 50, (70, 210), (10, 170), 0.34, kind=GRIT, steps=(4, 5, 6), life=(0.35, 0.8), size=(1, 2, 3)))


class HeadOnHit(Hit):
    """Head-On: una testata sola, secca, di lato: la fronte di fuoco gli si schiaccia contro il petto e l'urto lo attraversa dritto, uscendo dietro."""

    PREVIEW = "fire"
    SIZE = (230, 180)
    ORIGIN = (115, 162)
    BITE = 0.12
    SECONDS = 0.85
    FADE = 0.24

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        near = clamp01(t / self.BITE)
        back = ease_out(clamp01((u - 0.12) / 0.3))
        x = -64 + 50 * near ** 2 - 22 * back
        shown = alpha * (1.0 - clamp01((u - 0.24) / 0.2))
        if shown > 0.0:
            head = [(8, -22), (15, -6), (10, 12), (18, 30), (10, 40), (-6, 30), (-20, 10), (-26, -14), (-10, -28)]
            for grow, step in ((1.1, 1), (1.0, 4)):
                facet(frame, [(x + px * grow, CHEST + py * grow) for px, py in head], step, MAIN, shown)
            facet(frame, [(x + px, CHEST + py) for px, py in ((8, -22), (15, -6), (10, 12), (-2, 4), (-6, -20))], 6 if u < 0.0 else 7, MAIN, shown)
            facet(frame, [(x + px, CHEST + py) for px, py in ((-4, 6), (4, 9), (-2, 12))], 1, MAIN, shown)
            horn(frame, x - 6, CHEST - 12, 17, -1, 1.0, 1 if 0.0 <= u < 0.1 else 0, shown, 0.42, 1.7)
        if u >= 0.0:
            # L'urto passa e gli esce dalla schiena.
            for n in range(4):
                w = (u - 0.035 * n) / 0.3
                if 0.0 < w < 1.0:
                    oval(frame, 6 + 18 * n + 10 * ease_out(w), CHEST, 6 + 5 * n * ease_out(w), 18 + (13 + 7 * n) * ease_out(w), 4.4 * (1.0 - w) + 0.8, 7 - n, MAIN, 1.0 - w)
            for n in range(-3, 4):
                w = clamp01((u - 0.02) / 0.26)
                if w < 1.0:
                    a = n * 0.2
                    capsule(frame, 14 + 40 * w, CHEST + math.sin(a) * (20 + 50 * w), 22 + 62 * ease_out(w), CHEST + math.sin(a) * (24 + 76 * ease_out(w)), 2.6 * (1.0 - w) + 0.3, 6 if n % 2 else 7, MAIN, 1.0 - w)
            pop(frame, 0, CHEST, u, 34, 72.0, 0.15)
            w = u / 0.36
            if w < 1.0:
                oval(frame, 0, 2, 20 + 50 * ease_out(w), 5 + 9 * ease_out(w), 3.6 * (1.0 - w) + 0.7, 5, MAIN, 1.0 - w)
        frame.glow(0, CHEST, 66.0, 0.45 * alpha * (1.0 - clamp01(u / 0.35)))

    @staticmethod
    def particles():
        return join(spray(2671, 30, 6, 60, (90, 260), (-30, 130), 0.12, side=80, kind=EMBER, steps=(5, 6, 7), life=(0.25, 0.6), size=(1, 2)),
                    spray(2672, 10, 0, 4, (40, 120), (20, 70), 0.14, kind=GRIT, steps=(2, 3), life=(0.3, 0.5), size=(2, 3)))


# ---------------------------------------------------------------------------
# Lo scorpione nella partita
# ---------------------------------------------------------------------------

def block(frame, x, y, size, turn=0.0, material=MAIN, hot=0, alpha=1.0):
    """Un cubo di magnetite visto di tre quarti: sopra chiaro, due fianchi, lo spigolo acceso."""
    c, s = math.cos(turn), math.sin(turn)
    top = [(0.0, -1.0), (0.9, -0.46), (0.0, 0.05), (-0.9, -0.46)]
    left = [(-0.9, -0.46), (0.0, 0.05), (0.0, 1.0), (-0.9, 0.5)]
    right = [(0.0, 0.05), (0.9, -0.46), (0.9, 0.5), (0.0, 1.0)]

    def put(points, grow=1.0):
        return [(x + (px * c - py * s) * size * grow, y + (px * s + py * c) * size * grow) for px, py in points]

    ring = [(0.0, -1.0), (0.9, -0.46), (0.9, 0.5), (0.0, 1.0), (-0.9, 0.5), (-0.9, -0.46)]
    facet(frame, put(ring, 1.0 + 1.1 / size), 0, material, alpha)
    for points, step in ((right, 2), (left, 3), (top, 5)):
        facet(frame, put(points), min(step + hot, 7), material, alpha)
    (ax, ay), (bx, by), (cx, cy) = put([top[3], top[2], top[1]])
    if size > 3.0:
        capsule(frame, ax, ay, bx, by, 0.7, min(6 + hot, 7), material, alpha)
        capsule(frame, bx, by, cx, cy, 0.7, min(6 + hot, 7), material, alpha)


def boulder(frame, x, y, size, seed, material=MAIN, hot=0, alpha=1.0):
    """Un sasso sfaccettato."""
    r = np.random.RandomState(seed)
    ring = [(math.cos(a) * size * f, math.sin(a) * size * f * 0.9) for a, f in ((math.tau * n / 7 + r.uniform(-0.2, 0.2), r.uniform(0.82, 1.08)) for n in range(7))]
    facet(frame, [(x + px * (1 + 1.2 / size), y + py * (1 + 1.2 / size)) for px, py in ring], 0, material, alpha)
    facet(frame, [(x + px, y + py) for px, py in ring], 3 + hot, material, alpha)
    facet(frame, [(x + px * 0.66 - size * 0.16, y + py * 0.62 - size * 0.24) for px, py in ring], 5 + hot, material, alpha)


class TailDrop(Effect):
    """Colpo di coda: la coda disegna un arco dall'alto, e dove batte la terra si apre a spicchi col pungiglione piantato in mezzo."""

    RADIUS = 0.95
    SIZE = (64, 88)
    ORIGIN = (32, 66)
    SECONDS = 0.48
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        fall = clamp01(t / 0.1)
        gone = clamp01((t - 0.24) / 0.22)
        if fall >= 1.0:
            open_ = ease_out(clamp01((t - 0.1) / 0.08))
            cracks = []
            for n in range(8):
                a = math.tau * n / 8 + 0.35 * math.sin(n * 2.9)
                far = reach * (0.75 + 0.3 * abs(math.sin(n * 1.7))) * open_
                bend = a + 0.3 * math.sin(n * 4.1)
                cracks += [(math.cos(a) * 3, math.sin(a) * 3, math.cos(a) * far * 0.55, math.sin(a) * far * 0.55, 6 if t < 0.2 else 2),
                           (math.cos(a) * far * 0.55, math.sin(a) * far * 0.55, math.cos(bend) * far, math.sin(bend) * far, 5 if t < 0.2 else 2)]
            ground_lines(frame, cracks, MAIN, 1.0 - gone)
            # Le zolle che si sollevano attorno al colpo.
            for n in range(7):
                a = math.tau * n / 7 + 0.4
                up = math.sin(math.pi * clamp01((t - 0.1) / 0.3)) * (6 + 3 * (n % 3))
                boulder(frame, math.cos(a) * reach * 0.62 * open_, math.sin(a) * reach * 0.62 * GROUND * open_ - up, 2.8 + (n % 3) * 0.7, 40 + n, alpha=1.0 - gone)
        # La coda: anelli in fila lungo l'arco, col pungiglione in punta.
        lift = 1.0 - clamp01((t - 0.2) / 0.2)
        alpha = 1.0 - clamp01((t - 0.26) / 0.18)
        if alpha > 0.0:
            swing = 1.5 * (1.0 - fall ** 2)
            points = []
            for k in range(8):
                u = k / 7
                a = -0.35 + 2.3 * u - swing
                r = 40 * (1 - u) ** 0.8
                points.append((24 * math.sin(1.75 * (1 - u) + swing * 0.5), -4 - 42 * math.sin((1 - u) * 1.5) - 22 * swing * (1 - 0.3 * u) - 6 * (1.0 - lift)))
            for (x, y), k in zip(points, range(8)):
                size = 5.4 - 0.32 * k
                frame.disc(x, y, size + 1.1, 0, MAIN, alpha)
                frame.disc(x, y, size, 3, MAIN, alpha)
                frame.disc(x - 1.2, y - 1.4, size * 0.55, 5, MAIN, alpha)
            x, y = points[-1]
            facet(frame, [(x - 4.4, y - 3), (x + 4.4, y - 3), (x, y + 8)], 0, MAIN, alpha)
            facet(frame, [(x - 3.0, y - 3), (x + 3.0, y - 3), (x, y + 6)], 7, MAIN, alpha)
        if 0.09 < t < 0.24:
            star(frame, 0, -1, 15 * (1.0 - (t - 0.09) / 0.15), 7)


class TailDrop3D:
    """Colpo di coda: la coda e le zolle in piedi, le crepe a terra, i sassi che saltano."""

    RADIUS = TailDrop.RADIUS
    GROUND = "tail_drop3d_ground"
    BODY = "tail_drop3d_body"

    @staticmethod
    def particles():
        r = Rng(2701)
        out = Emitter()
        for _ in range(10):
            turn, push = around(r), r.range(30, 80)
            out.add(GRIT, (math.cos(turn) * 5, 3, math.sin(turn) * 5), (math.cos(turn) * push, r.range(70, 150), math.sin(turn) * push), r.range(0.3, 0.55), r.pick([1, 2, 2]), step=r.pick([3, 4, 5]), delay=0.1)
        return out


LOAD = [(0.0, 0.0, 6.6, 0.0), (-0.5, -0.14, 5.0, 0.03), (0.54, -0.3, 5.2, 0.05), (0.2, 0.6, 5.4, 0.02), (-0.4, 0.56, 4.4, 0.07), (0.84, 0.26, 4.2, 0.08), (-0.88, 0.2, 4.0, 0.09), (-0.28, -0.72, 4.4, 0.06), (0.3, -0.84, 3.8, 0.1), (0.62, 0.7, 3.6, 0.11), (-0.8, -0.44, 3.4, 0.12)]


class BallastDrop(Effect):
    """Ballast Drop: la zavorra gli piomba giù tutta insieme: sassi e cubi cadono uno dietro l'altro, rimbalzano una volta e il terreno si apre in un cratere."""

    RADIUS = 1.8
    SIZE = (88, 116)
    ORIGIN = (44, 82)
    SECONDS = 0.8
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        gone = clamp01((t - 0.52) / 0.26)
        wave = ease_out(clamp01((t - 0.06) / 0.24))
        if t > 0.06:
            left = 1.0 - clamp01((t - 0.06) / 0.34)
            frame.ring(0, 0, reach * (0.3 + 0.7 * wave), 5.0 * left + 0.5, 6, MAIN, left)
            frame.ring(0, 0, reach * (0.2 + 0.5 * wave), 3.0 * left + 0.5, 3, MAIN, left)
            cracks = []
            for n in range(10):
                a = math.tau * n / 10 + 0.25 * math.sin(n * 3.1)
                far = reach * (0.7 + 0.28 * abs(math.sin(n * 1.9))) * wave
                bend = a + 0.24 * math.sin(n * 5.3)
                cracks += [(math.cos(a) * reach * 0.12, math.sin(a) * reach * 0.12, math.cos(a) * far * 0.55, math.sin(a) * far * 0.55, 1), (math.cos(a) * far * 0.55, math.sin(a) * far * 0.55, math.cos(bend) * far, math.sin(bend) * far, 6 if t < 0.2 else 2)]
            ground_lines(frame, cracks, MAIN, 1.0 - gone)
        for n, (px, py, size, late) in sorted(enumerate(LOAD), key=lambda p: p[1][1]):
            v = (t - late) / 0.1
            if v < 0.0:
                continue
            x, y = px * reach * 0.82, py * reach * 0.82 * GROUND
            if v < 1.0:
                y -= 62 * (1.0 - v ** 2)
                capsule(frame, x, y - 15 * v, x, y - 3, size * 0.5, 5, MAIN, 0.7)
            else:
                hop = max(math.sin(math.pi * clamp01((t - late - 0.1) / 0.2)), 0.0) * 7
                y -= hop
            y -= size * 0.6
            if n % 2 == 0:
                block(frame, x, y, size, 0.18 * math.sin(n * 2.7), hot=1 if v < 1.3 else 0, alpha=1.0 - gone)
            else:
                boulder(frame, x, y, size * 0.86, 60 + n, hot=1 if v < 1.3 else 0, alpha=1.0 - gone)
        if 0.07 < t < 0.24:
            star(frame, 0, -8, 30 * (1.0 - (t - 0.07) / 0.17), 7)


class BallastDrop3D:
    """Ballast Drop: i pezzi in piedi, cratere e cerchio a terra, polvere bassa e schegge."""

    RADIUS = BallastDrop.RADIUS
    GROUND = "ballast_drop3d_ground"
    BODY = "ballast_drop3d_body"

    @staticmethod
    def particles():
        r = Rng(2711)
        out = Emitter()
        dust_ring(out, r, 18, 12, (70, 140), (0.35, 0.65), (3, 6))
        for _ in range(20):
            turn, push = around(r), r.range(50, 130)
            out.add(GRIT, (math.cos(turn) * 10, 4, math.sin(turn) * 10), (math.cos(turn) * push, r.range(90, 200), math.sin(turn) * push), r.range(0.4, 0.75), r.pick([1, 2, 2]), step=r.pick([2, 3, 5]), delay=0.08)
        return out


class Lodestone(Lasting):
    """Lodestone: lui è la calamita: le linee del campo si stringono verso il centro a ogni battito, e sul terreno lame di ferro si girano tutte verso di lui."""

    RADIUS = 4.0
    SIZE = (140, 120)
    ORIGIN = (70, 60)
    PREVIEW = "metal"

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU
        alpha = (1.0 - gone) * min(self.t / 0.15, 1.0)
        # Il bordo: un filo solo.
        frame.ring(0, 0, reach - 1.0, 1.3, 4, MAIN, alpha * 0.85)
        # Tre anelli che si stringono, uno dietro l'altro.
        for n in range(3):
            u = (phase + n / 3.0) % 1.0
            r = reach * (1.0 - 0.84 * u)
            frame.ring(0, 0, r, 1.0 + 1.6 * u, 3 + int(3 * u), MAIN, alpha * min(u * 4, 1.0) * (1.0 - clamp01((u - 0.85) / 0.15)))
        # Aghi di limatura, girati verso il centro, che scivolano dentro.
        for n in range(26):
            a = math.tau * n / 26 + 0.19 * math.sin(n * 3.3)
            u = (phase + (n * 0.379) % 1.0) % 1.0
            r = reach * (0.94 - 0.74 * u)
            size = 2.0 + 3.6 * u
            x, y = math.cos(a) * r, math.sin(a) * r * GROUND
            dx, dy = math.cos(a) * size, math.sin(a) * size * GROUND
            shade = alpha * min(u * 5, 1.0) * (1.0 - clamp01((u - 0.88) / 0.12))
            capsule(frame, x - dx, y - dy, x + dx, y + dy, 1.1, 6 if n % 3 == 0 else 4, MAIN, shade)


class Lodestone3D:
    """Lodestone: è tutta a terra; in aria qualche scheggia che gli vola addosso."""

    RADIUS = Lodestone.RADIUS
    GROUND = "lodestone3d_ground"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(2721)
        out = Emitter()
        for _ in range(16):
            turn, far = around(r), r.range(34, 58)
            life = r.range(0.5, 0.8)
            speed = (far - 6) / life
            out.add(GRIT, (math.cos(turn) * far, r.range(3, 12), math.sin(turn) * far), (-math.cos(turn) * speed, r.range(8, 22), -math.sin(turn) * speed), life, r.pick([1, 1, 2]), step=r.pick([5, 6, 7]), delay=r.range(0.0, 0.5))
        return out


# ---------------------------------------------------------------------------
# Lo scorpione nel duello, addosso al boss
# ---------------------------------------------------------------------------

HAIL = [(-34, 0.0, 15), (22, 0.05, 17), (-6, 0.1, 20), (40, 0.16, 13), (-46, 0.2, 14), (8, 0.25, 22), (-22, 0.3, 16), (32, 0.34, 18)]


class BallastDropHit(Hit):
    """Ballast Drop: gli cade addosso tutto il ferrovecchio: massi e cubi gli sbattono su spalle e testa uno dopo l'altro, rimbalzano via, e l'ultimo, il più grosso, lo schiaccia."""

    PREVIEW = "earth"
    SIZE = (210, 210)
    ORIGIN = (105, 192)
    BITE = 0.12
    SECONDS = 1.35
    FADE = 0.3
    BEATS = (0.1, 0.2, 0.3)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n in range(4):
            w = (u - (0.0, 0.12, 0.25, 0.36)[n]) / 0.4
            if 0.0 < w < 1.0:
                oval(frame, 0, 3, 22 + (44 + 12 * n) * ease_out(w), 5 + (8 + 2 * n) * ease_out(w), 4.6 * (1.0 - w) + 0.8, 6 - n, MAIN, 1.0 - w)
        for n, (x, late, size) in enumerate(HAIL):
            v = (t - late) / self.BITE
            if v < 0.0:
                continue
            hit = -96 + abs(x) * 0.75
            if v < 1.0:
                y = -196 + (hit + 196) * v ** 1.7
                px = x * (1.15 - 0.15 * v)
                for k in (-1, 0, 1):
                    capsule(frame, px + k * size * 0.5, y - size - 30 * v, px + k * size * 0.5, y - size * 0.7, 1.6, 5, MAIN, 0.6)
                spin = 0.6 * (1.0 - v)
            else:
                # Rimbalza via, di lato, e finisce a terra.
                w = (t - late - self.BITE) / 0.5
                side = 1 if x >= 0 else -1
                px = x + side * 46 * min(w, 1.2)
                y = min(hit - 58 * w + 190 * w * w, 2 - size * 0.6)
                spin = side * 1.4 * min(w, 1.0)
                if w < 0.22:
                    pop(frame, x, hit + size * 0.5, t - late - self.BITE, 14 + size * 0.5, 34.0, 0.1)
            shown = alpha * (1.0 - clamp01((t - late - 0.75) / 0.25))
            if shown <= 0.0:
                continue
            if n % 2:
                block(frame, px, y, size, spin, hot=1 if 1.0 <= v < 1.5 else 0, alpha=shown)
            else:
                boulder(frame, px, y, size * 0.9, 80 + n, hot=1 if 1.0 <= v < 1.5 else 0, alpha=shown)
        pop(frame, 0, -86, u - 0.25, 36, 78.0, 0.15)
        frame.glow(0, -84, 70.0, 0.35 * alpha * (1.0 - clamp01(abs(u - 0.25) / 0.25)))

    @staticmethod
    def particles():
        return join(spray(2731, 26, 0, 80, (50, 190), (10, 170), 0.14, kind=GRIT, steps=(3, 4, 5), life=(0.4, 0.9), size=(1, 2, 3)),
                    spray(2732, 34, 0, 70, (60, 220), (20, 200), 0.38, kind=GRIT, steps=(3, 5, 6), life=(0.4, 0.9), size=(2, 3)),
                    spray(2733, 16, 0, 4, (60, 160), (10, 60), 0.4, kind=SMOKE, steps=(2, 3), life=(0.5, 0.9), size=(4, 6)))


class LodestoneHit(Hit):
    """Lodestone: due ganasce di calamita gli si aprono ai lati, le linee del campo gli si stringono addosso, e le piastre dell'armatura gli si staccano e volano via verso lo scorpione."""

    PREVIEW = "metal"
    SIZE = (230, 190)
    ORIGIN = (125, 172)
    BITE = 0.2
    SECONDS = 1.35
    FADE = 0.3
    BEATS = (0.3,)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        come = ease_out(clamp01(t / self.BITE))
        # Le linee del campo: archi che passano dietro e davanti, sempre più stretti.
        for n in range(6):
            w = ((t * 1.7 + n / 6.0) % 1.0)
            if t < 0.02 or u > 0.85:
                continue
            wide, tall = 96 - 66 * w, 74 - 40 * w
            oval(frame, -4, CHEST, wide, tall, 1.2 + 2.0 * w, 3 + int(3.4 * w), MAIN, alpha * min(w * 3, 1.0) * come * 0.9)
        # Le piastre dell'armatura: tre file da tre sul petto, coi loro chiodi. Si scollano una alla
        # volta, dal bordo verso il centro, e volano a sinistra.
        for n in (4, 1, 7, 3, 5, 0, 2, 6, 8):
            row, col = n // 3, n % 3
            late = 0.2 + 0.05 * ((2 - col) + abs(row - 1) + (n % 2))
            go = clamp01((u - late) / 0.42)
            if go >= 1.0 or u < -0.05:
                continue
            x0, y0 = (col - 1) * 25.0, CHEST + (row - 1) * 24.0
            x = x0 + (-118 - x0) * go ** 2.2
            y = y0 + (CHEST + 8 - y0) * go ** 1.4 - 26 * math.sin(math.pi * go)
            size = 1.0 - 0.45 * go
            turn = 0.12 * math.sin(n * 2.3) + 4.6 * go * (1 if n % 2 else -1)
            c, s_ = math.cos(turn), math.sin(turn)

            def at(px, py):
                return (x + (px * c - py * s_) * size, y + (px * s_ + py * c) * size)

            shape = [(-12, -11), (9, -12), (13, -8), (12, 9), (8, 12), (-10, 11), (-13, 6)]
            shaking = 0.0 < u - late + 0.12 < 0.12
            facet(frame, [at(px * 1.12, py * 1.12) for px, py in shape], 0, MAIN, alpha * come)
            facet(frame, [at(px, py) for px, py in shape], 5 if shaking else 2, MAIN, alpha * come)
            facet(frame, [at(px * 0.8 - 1, py * 0.8 - 1.4) for px, py in shape], 6 if shaking else 3, MAIN, alpha * come)
            facet(frame, [at(-10, -9), at(7, -10), at(2, -4), at(-9, -2)], 7 if shaking else 5, MAIN, alpha * come)
            for px, py in ((-9, -8), (9, -8), (9, 8), (-9, 8)):
                rx, ry = at(px, py)
                frame.disc(rx, ry, 1.5, 6, MAIN, alpha * come)
            if go > 0.0:
                capsule(frame, x + 10, y, x + 10 + 26 * go, y - 3, 1.4 * (1.0 - go) + 0.3, 6, MAIN, alpha * 0.8)
        pop(frame, 0, CHEST, u - 0.02, 26, 52.0, 0.12)
        pop(frame, -6, CHEST, u - 0.3, 32, 68.0, 0.14)
        for n in range(2):
            w = (u - 0.3 * n) / 0.4
            if 0.0 < w < 1.0:
                oval(frame, 0, 2, 74 - 50 * ease_out(w), 14 - 8 * ease_out(w), 3.6 * (1.0 - w) + 0.8, 5, MAIN, 1.0 - w)
        frame.glow(0, CHEST, 64.0, 0.3 * alpha * (1.0 - clamp01(u / 0.5)))

    @staticmethod
    def particles():
        return join(spray(2741, 30, -6, 62, (70, 230), (-20, 130), 0.5, side=-80, kind=SPARK, steps=(5, 6, 7), life=(0.3, 0.7), size=(1, 2)),
                    spray(2742, 14, 0, 60, (40, 120), (0, 90), 0.22, kind=SPARK, steps=(6, 7), life=(0.2, 0.45), size=(1, 2)))


THREE_SHEETS = {"butt": Butt, "butt3d_ground": part(Butt, "ground"), "butt3d_body": part(Butt, "body"),
                "hothead": HotheadBlast, "hothead3d_ground": part(HotheadBlast, "ground"), "hothead3d_body": part(HotheadBlast, "body"),
                "hardheaded": Hardheaded, "hardheaded3d_ground": part(Hardheaded, "ground"), "hardheaded3d_body": part(Hardheaded, "body"),
                "head_on": HeadOn, "head_on3d_ground": part(HeadOn, "ground"), "head_on3d_body": part(HeadOn, "body"),
                "tail_drop": TailDrop, "tail_drop3d_ground": part(TailDrop, "ground"), "tail_drop3d_body": part(TailDrop, "body"),
                "ballast_drop": BallastDrop, "ballast_drop3d_ground": part(BallastDrop, "ground"), "ballast_drop3d_body": part(BallastDrop, "body"),
                "lodestone": Lodestone, "lodestone3d_ground": part(Lodestone, "ground")}
THREE_VOLUMES = {"butt3d": Butt3D, "hothead3d": HotheadBlast3D, "hardheaded3d": Hardheaded3D, "head_on3d": HeadOn3D, "tail_drop3d": TailDrop3D, "ballast_drop3d": BallastDrop3D, "lodestone3d": Lodestone3D}
THREE_LINKS = {"signatures/hothead": "hothead", "signatures/hardheaded": "hardheaded", "body/head_on": "head_on", "signatures/ballast_drop": "ballast_drop", "signatures/lodestone": "lodestone"}
THREE_EXTRA_LIBRARY = ["butt", "tail_drop"]
THREE_HITS = {
    "signatures/hothead": ("hothead_hit", HotheadHit, "PUSH"),
    "signatures/hardheaded": ("hardheaded_hit", HardheadedHit, "PUSH"),
    "body/head_on": ("head_on_hit", HeadOnHit, "PUSH"),
    "signatures/ballast_drop": ("ballast_drop_hit", BallastDropHit, "PUSH"),
    "signatures/lodestone": ("lodestone_hit", LodestoneHit, "PUSH"),
}
THREE_MOMENTS = {}
