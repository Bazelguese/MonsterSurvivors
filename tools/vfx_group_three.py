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
from vfx_line_volumes import burst, cone_point, dust_ring, fan, part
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


# ---------------------------------------------------------------------------
# Il pipistrello nella partita
# ---------------------------------------------------------------------------

def blade(frame, points, hot=0, alpha=1.0):
    """Una lama curva lungo i punti (x, y, metà larghezza): bordo scuro, acciaio, e il filo chiaro dalla parte di sopra."""
    for grow, step in ((1.3, 0), (0.0, 3 + hot)):
        for (x0, y0, h0), (x1, y1, h1) in zip(points, points[1:]):
            capsule(frame, x0, y0, x1, y1, (h0 + h1) / 2 + grow, step, MAIN, alpha)
    for (x0, y0, h0), (x1, y1, h1) in zip(points, points[1:]):
        half = (h0 + h1) / 2
        capsule(frame, x0, y0 - half * 0.35, x1, y1 - half * 0.35, half * 0.5, 5 + hot, MAIN, alpha)
    for (x0, y0, h0), (x1, y1, h1) in zip(points, points[1:]):
        half = (h0 + h1) / 2
        capsule(frame, x0, y0 - half * 0.75, x1, y1 - half * 0.75, max(half * 0.16, 0.4), 7, MAIN, alpha)


def talon(frame, x, y, size, side, turn=0.0, hot=0, alpha=1.0):
    """Una falce d'acciaio del pipistrello: sottile alla radice, larga in mezzo, la punta affilata che scende verso il centro. side = -1 o 1; turn = quanto è aperta."""
    points = []
    for k in range(17):
        u = k / 16
        a = -2.05 + 2.5 * u + turn * 0.5
        # Un quarto di giro attorno a un centro spostato verso l'interno: la curva sta fuori, la punta torna dentro.
        px, py = math.cos(a) * size * 0.72, math.sin(a) * size
        half = size * 0.17 * math.sin(math.pi * (0.12 + 0.88 * u)) ** 0.8 * (1.0 if u < 0.6 else 1.0 - 0.5 * (u - 0.6))
        points.append((x + side * (px - size * 0.3), y + py + size * 0.45, max(half, 0.35)))
    # Il manico: due nocche di ferro.
    blade(frame, points, hot, alpha)
    for n in range(2):
        kx, ky, _ = points[2 * n]
        frame.disc(kx, ky, size * 0.1 + 1.2, 0, MAIN, alpha)
        frame.disc(kx, ky, size * 0.1, 4 + hot, MAIN, alpha)


class SwoopClaw(Effect):
    """Graffio: due uncini calano incrociati e lasciano due tagli curvi, chiari in punta."""

    RADIUS = 0.6
    SIZE = (56, 60)
    ORIGIN = (28, 44)
    SECONDS = 0.3
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        cut = ease_out(clamp01(t / 0.1))
        gone = clamp01((t - 0.13) / 0.16)
        # Due tagli incrociati, a mezzaluna: ognuno corre dall'alto di fuori al basso di dentro.
        for side in (-1, 1):
            points = []
            for k in range(15):
                u = k / 14
                if u > cut or u < gone:
                    continue
                x = side * (17 - 32 * u)
                y = -34 + 36 * u - 9 * math.sin(math.pi * u)
                points.append((x, y, max(3.6 * math.sin(math.pi * u) * (1.0 - 0.6 * gone), 0.4)))
            if len(points) > 1:
                blade(frame, points, 1 if t < 0.12 else 0, 1.0 - gone)
        if t < 0.14:
            star(frame, 0, -8, 11 * (1.0 - t / 0.14), 7)
        ground_lines(frame, [(-7, -3, 9 * cut, 4 * cut, 4), (7, -3, -9 * cut, 4 * cut, 4)], MAIN, 1.0 - gone)


class SwoopClaw3D:
    """Graffio: i due tagli in piedi, qualche scintilla di ferro."""

    RADIUS = SwoopClaw.RADIUS
    GROUND = "swoop_claw3d_ground"
    BODY = "swoop_claw3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(2801), SPARK, 8, 10, (50, 130), (0.12, 0.28))
        return out


class TalonDrop(Effect):
    """Talon Drop: piomba giù coi due uncini avanti: si piantano incrociati, la terra si riga a mezzaluna da tutte e due le parti e il vento della picchiata corre fuori."""

    RADIUS = 1.9
    SIZE = (92, 104)
    ORIGIN = (46, 70)
    SECONDS = 0.7
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        wave = ease_out(clamp01((t - 0.05) / 0.22))
        gone = clamp01((t - 0.36) / 0.32)
        if t > 0.05:
            left = 1.0 - clamp01((t - 0.05) / 0.36)
            frame.ring(0, 0, reach * (0.3 + 0.7 * wave), 4.0 * left + 0.5, 6, MAIN, left)
            # I solchi degli artigli: due mezzelune da tre righe.
            grooves = []
            for side in (-1, 1):
                for n in range(3):
                    r = reach * (0.42 + 0.17 * n)
                    for k in range(6):
                        a0, a1 = -0.9 + 0.32 * k, -0.9 + 0.32 * (k + 1)
                        if k / 6.0 > wave:
                            continue
                        grooves.append((side * math.cos(a0) * r, math.sin(a0) * r, side * math.cos(a1) * r, math.sin(a1) * r, 7 if t < 0.16 else (4 if n == 1 else 2)))
            ground_lines(frame, grooves, MAIN, 1.0 - gone)
        # I due uncini.
        fall = clamp01(t / 0.07)
        opened = ease_out(clamp01((t - 0.18) / 0.2))
        alpha = 1.0 - clamp01((t - 0.24) / 0.2)
        if alpha > 0.0:
            for side in (-1, 1):
                talon(frame, side * (9 + 7 * opened), -19 - 30 * (1.0 - fall) - 6 * opened, 17.0, side, 0.5 * opened, 1 if t < 0.12 else 0, alpha)
        # Il vento della picchiata, a strisce.
        if t < 0.2:
            for n in range(5):
                x = (n - 2) * 9.0
                capsule(frame, x, -58 + 30 * fall, x * 0.8, -36 + 26 * fall, 0.8, 6, MAIN, 1.0 - t / 0.2)
        if 0.06 < t < 0.2:
            star(frame, 0, -4, 20 * (1.0 - (t - 0.06) / 0.14), 7)
        frame.glow(0, -6, 30.0, 0.3 * (1.0 - clamp01(t / 0.3)))


class TalonDrop3D:
    """Talon Drop: uncini in piedi, solchi e cerchio a terra, schegge e polvere che volano."""

    RADIUS = TalonDrop.RADIUS
    GROUND = "talon_drop3d_ground"
    BODY = "talon_drop3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        r = Rng(2811)
        burst(out, r, SPARK, 16, 6, (60, 170), (0.2, 0.45), delay=0.06)
        dust_ring(out, r, 12, 18, (40, 90), (0.3, 0.5), (2, 4), delay=0.06)
        return out


def grim_face(frame, y, wide, open_, alpha=1.0, hot=0, jaw=1.0):
    """La faccia di Facciala: due occhi storti a mandorla e una bocca larga a denti di sega, dentro due ali tese. wide = metà larghezza; open_ = quanto è aperta (0-1)."""
    if open_ <= 0.02:
        return
    w = wide * (0.5 + 0.5 * open_)
    h = wide * open_
    # Le ali tese attorno, a lembi.
    for side in (-1, 1):
        for n in range(4):
            u0, u1 = n / 4.0, (n + 1) / 4.0
            frame.tri(side * w * (0.5 + 0.55 * u0), y - h * (0.75 - 0.5 * u0), side * w * (0.5 + 0.55 * u1), y - h * (0.75 - 0.5 * u1), side * w * (0.75 + 0.6 * u1), y - h * (0.95 - 0.95 * u1), 1, MAIN, alpha)
            frame.tri(side * w * 0.35, y - h * 0.4, side * w * (0.55 + 0.5 * u1), y - h * (0.78 - 0.55 * u1), side * w * (0.55 + 0.42 * u1), y - h * (0.2 - 0.55 * u1), 2, MAIN, alpha)
        # L'occhio.
        for grow, step in ((1.25, 0), (1.0, 5 + hot), (0.55, 7)):
            cx, cy = side * w * 0.42, y - h * 0.36
            frame.tri(cx - side * w * 0.26 * grow, cy + h * 0.13 * grow, cx + side * w * 0.3 * grow, cy - h * 0.2 * grow, cx + side * w * 0.12 * grow, cy + h * 0.17 * grow, step, MAIN, alpha)
    # La bocca: buio dentro, denti sopra e sotto.
    m = h * 0.5 * jaw
    mouth = (np.abs(frame.px) <= w * 0.72) & (frame.py >= y + h * 0.04 - np.abs(frame.px) * 0.12) & (frame.py <= y + h * 0.04 + m * np.sqrt(np.clip(1 - (frame.px / (w * 0.74)) ** 2, 0, 1)))
    frame.fill(mouth, 0, MAIN, alpha)
    teeth = 7
    for n in range(teeth):
        x = (n - (teeth - 1) / 2) * w * 1.3 / teeth
        half = w * 0.085
        top = y + h * 0.04 - abs(x) * 0.12
        low = y + h * 0.04 + m * math.sqrt(max(1 - (x / (w * 0.74)) ** 2, 0.0))
        long = m * (0.42 if n % 2 else 0.3)
        frame.tri(x - half, top - 1, x + half, top - 1, x, top + long, 6 + (hot if n % 2 else 0), MAIN, alpha)
        if low - top > 5:
            frame.tri(x - half * 0.9, low + 1, x + half * 0.9, low + 1, x, low - long * 0.8, 5 + hot, MAIN, alpha)


class GrimVisageFace(Effect):
    """La faccia che si apre da dove sta lui, a mezz'aria: spalanca occhi e bocca, poi si richiude di scatto."""

    SIZE = (84, 72)
    ORIGIN = (42, 56)
    SECONDS = 0.55
    RADIUS = 6.0
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        open_ = ease_out(clamp01(t / 0.1)) * (1.0 - clamp01((t - 0.4) / 0.13))
        grim_face(frame, -24, 26.0, open_, 1.0, 1 if t < 0.16 else 0, 1.0 + 0.12 * math.sin(t * 50))
        frame.glow(0, -24, 26.0, 0.5 * open_)


class GrimVisageOne(Effect):
    """Un'onda di paura, rivolta a destra: un arco a denti di sega che trema. Si ripete."""

    SIZE = (40, 56)
    ORIGIN = (30, 28)
    SECONDS = 0.1
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "corruption"

    def draw(self, frame):
        n = int(self.t * self.FPS + 0.5) % 2
        points = []
        for k in range(11):
            a = -1.0 + 0.2 * k
            r = 19.0 + (3.4 if (k + n) % 2 else -1.4)
            points.append((math.cos(a) * r - 16, math.sin(a) * r))
        for half, step in ((2.0, 2), (1.0, 6)):
            for (x0, y0), (x1, y1) in zip(points, points[1:]):
                capsule(frame, x0, y0, x1, y1, half, step, MAIN)
        frame.glow(-2, 0, 8.0, 0.14)


class GrimVisage3D:
    """Grim Visage: la faccia si spalanca dove sta lui, e tre onde a denti di sega partono a ventaglio."""

    RADIUS = 6.0
    GROUND = None
    BODY = "grim_visage3d_face"
    FLIER = "grim_visage3d_one"
    FLIER_DRAG = 3.0
    FLIER_SHADOW = 7.0

    @staticmethod
    def fliers():
        r = Rng(2821)
        out = []
        for wave in range(3):
            late = 0.08 + wave * 0.11
            out += fan(r, GrimVisage3D.RADIUS * PPU, 80.0, 4, 0.42, GrimVisage3D.FLIER_DRAG, (12, 15), delay=(late, late), far=(0.95, 1.0))
        return out

    @staticmethod
    def particles():
        r = Rng(2822)
        out = Emitter()
        reach = GrimVisage3D.RADIUS * PPU
        for _ in range(12):
            dx, dz, away = cone_point(r, 80.0, reach, 0.3, 0.95)
            out.add(DUST, (dx * away, r.range(3, 10), dz * away), (dx * 20, r.range(14, 30), dz * 20), r.range(0.3, 0.5), r.range(1.5, 3), step=r.pick([2, 3]), delay=0.12 + away / reach * 0.3)
        return out


class GrimVisageFlat(Effect):
    """Grim Visage, il foglio piatto: la faccia, e tre archi a denti di sega sul terreno."""

    SIZE = (200, 200)
    ORIGIN = (100, 100)
    SECONDS = 0.6
    RADIUS = 6.0
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        lines = []
        for wave in range(3):
            v = (t - 0.08 - 0.11 * wave) / 0.36
            if not 0.0 < v < 1.0:
                continue
            r = self.RADIUS * PPU * ease_out(v)
            points = [(math.cos(a) * (r + (3 if k % 2 else -1)), math.sin(a) * (r + (3 if k % 2 else -1))) for k, a in enumerate(np.linspace(-0.7, 0.7, 13))]
            lines += [(x0, y0, x1, y1, 6 if v < 0.5 else 3) for (x0, y0), (x1, y1) in zip(points, points[1:])]
        ground_lines(frame, lines, MAIN, 1.0 - clamp01((t - 0.45) / 0.15))


class Shriek(Effect):
    """Shriek: tre anelli di grido corrono fuori uno dietro l'altro, a onde fitte; il bordo dell'area resta segnato un attimo."""

    RADIUS = 4.8
    SIZE = (176, 176)
    ORIGIN = (88, 88)
    SECONDS = 0.62
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        lines = []
        for wave in range(3):
            v = (t - 0.08 * wave) / 0.34
            if not 0.0 < v < 1.0:
                continue
            r = reach * ease_out(v)
            count = 48
            points = []
            for k in range(count + 1):
                a = math.tau * k / count
                points.append((math.cos(a) * (r + (2.2 if k % 2 else -1.2)), math.sin(a) * (r + (2.2 if k % 2 else -1.2))))
            lines += [(x0, y0, x1, y1, (7 if v < 0.45 else 5) if wave == 0 else 4) for (x0, y0), (x1, y1) in zip(points, points[1:])]
        ground_lines(frame, lines, MAIN, 1.0 - clamp01((t - 0.4) / 0.2))
        if t > 0.2:
            frame.ring(0, 0, reach, 1.0, 5, MAIN, 0.8 * (1.0 - clamp01((t - 0.36) / 0.24)))


class Shriek3D:
    """Shriek: gli anelli a terra, e dei trattini che partono in tondo a mezz'aria."""

    RADIUS = Shriek.RADIUS
    GROUND = "shriek"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(2831)
        out = Emitter()
        for n in range(18):
            turn = math.tau * n / 18 + r.range(-0.1, 0.1)
            push = r.range(170, 230)
            out.add(SPARK, (math.cos(turn) * 8, 14, math.sin(turn) * 8), (math.cos(turn) * push, r.range(-4, 12), math.sin(turn) * push), r.range(0.25, 0.36), 1, step=r.pick([6, 7]), delay=0.02 * (n % 3), bounce=False)
        return out


# ---------------------------------------------------------------------------
# Il pipistrello nel duello, addosso al boss
# ---------------------------------------------------------------------------

class TalonDropHit(Hit):
    """Talon Drop: le schegge di corazza gli grandinano addosso dall'alto, poi due uncini enormi si chiudono sul petto e la corazza si spacca a croce."""

    PREVIEW = "metal"
    SIZE = (220, 214)
    ORIGIN = (110, 192)
    BITE = 0.34
    SECONDS = 1.2
    FADE = 0.26
    BEATS = (0.12, 0.22)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        # Le schegge: piastre storte che piovono.
        r = Rng(2841)
        for n in range(11):
            x0, late, size, spin = r.range(-58, 58), 0.025 * n, r.range(7, 12), r.range(-5, 5)
            v = (t - late) / 0.17
            if v < 0.0:
                continue
            x, y = x0, CHEST + r.range(-34, 30)
            if v < 1.0:
                y -= 120 * (1.0 - v)
                capsule(frame, x, y - 26, x, y - 6, 1.6, 5, MAIN, 0.8)
            else:
                w = (t - late - 0.17)
                x += x0 * 1.5 * w
                y += -60 * w + 330 * w * w
            fade = alpha * (1.0 - clamp01((v - 3.0) / 1.6))
            if fade <= 0.0:
                continue
            turn = spin * t
            c, s_ = math.cos(turn), math.sin(turn)
            shape = ([(-1.3, -0.3), (0.1, -0.8), (1.2, -0.2), (0.3, 0.5)], [(-0.6, -1.1), (0.7, -0.6), (0.4, 1.2), (-0.5, 0.4)], [(-1.0, 0.5), (-0.1, -1.2), (0.9, 0.7)])[n % 3]
            for grow, step in ((1.22, 0), (1.0, 3), (0.62, 6)):
                facet(frame, [(x + (px * c - py * s_) * size * grow, y + (px * s_ + py * c) * size * grow) for px, py in shape], step, MAIN, fade)
        # I due uncini: arrivano dall'alto, larghi, e si chiudono.
        come = clamp01((t - self.BITE + 0.16) / 0.16)
        left = 1.0 - clamp01((u - 0.3) / 0.3)
        if come > 0.0 and left > 0.0:
            for side in (-1, 1):
                talon(frame, side * (58 - 26 * come ** 3), CHEST - 52 * (1.0 - come ** 2) - 34, 54.0, side, 0.7 * (1.0 - come ** 3), 1 if 0.0 < u < 0.1 else 0, alpha * left)
        # La corazza si spacca a croce.
        if u > 0.0:
            long = 52 * ease_out(clamp01(u / 0.1))
            fade = alpha * (1.0 - clamp01((u - 0.45) / 0.3))
            for side in (-1, 1):
                points = [(side * (k - 3) * long / 3 + 3 * math.sin(k * 2.9), CHEST + (k - 3) * long / 3.4 + 3 * math.cos(k * 3.7)) for k in range(7)]
                for half, step in ((4.0, 0), (2.4, 5), (1.2, 7)):
                    for (x0, y0), (x1, y1) in zip(points, points[1:]):
                        capsule(frame, x0, y0, x1, y1, half * (1.0 - 0.6 * clamp01(u / 0.6)), step, MAIN, fade)
        pop(frame, 0, CHEST, u, 40, 88.0, 0.14)
        frame.glow(0, CHEST, 74.0, 0.4 * alpha * (1.0 - clamp01(max(u, 0.0) / 0.4)))

    @staticmethod
    def particles():
        return join(spray(2842, 34, 0, 64, (70, 220), (10, 170), 0.36, kind=SPARK, steps=(5, 6, 7), life=(0.3, 0.7), size=(1, 2)),
                    spray(2843, 16, 0, 60, (40, 120), (0, 90), 0.14, kind=SPARK, steps=(6, 7), life=(0.2, 0.4), size=(1, 2)))


class GrimVisageHit(Hit):
    """Grim Visage: alle spalle del boss si apre una faccia più grande di lui, occhi e bocca di sega; lo fissa, trema, e gli si chiude addosso con un morso."""

    PREVIEW = "corruption"
    SIZE = (240, 210)
    ORIGIN = (120, 190)
    BITE = 0.2
    SECONDS = 1.4
    FADE = 0.2
    BEATS = (0.55,)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        open_ = ease_out(clamp01(t / 0.2))
        snap = clamp01((u - 0.47) / 0.08)
        after = clamp01((u - 0.55) / 0.4)
        shake = 1.6 * math.sin(t * 70) if 0.0 < u < 0.45 else 0.0
        # La paura esce a onde a denti di sega.
        for n in range(3):
            v = (u - 0.02 - 0.13 * n) / 0.36
            if 0.0 < v < 1.0:
                points = []
                for k in range(33):
                    a = math.tau * k / 32
                    r = 40 + 62 * v + (5 if k % 2 else -2)
                    points.append((math.cos(a) * r, CHEST + math.sin(a) * r * 0.8))
                for (x0, y0), (x1, y1) in zip(points, points[1:]):
                    capsule(frame, x0, y0, x1, y1, 1.8 * (1.0 - v) + 0.4, 5, MAIN, (1.0 - v) * 0.9)
        if after < 1.0:
            grim_face(frame, CHEST - 6 + shake + 10 * snap, 74.0 * (1.0 - 0.18 * snap), open_ * (1.0 - after), alpha, 1 if snap >= 1.0 and after < 0.3 else 0, (1.25 + 0.06 * math.sin(t * 40)) * (1.0 - 0.75 * snap))
        pop(frame, 0, CHEST + 14, u - 0.55, 36, 84.0, 0.14)
        frame.glow(0, CHEST, 86.0, 0.36 * alpha * (1.0 - 0.6 * snap))

    @staticmethod
    def particles():
        return join(spray(2851, 26, 0, 56, (40, 150), (20, 120), 0.74, kind=DUST, steps=(2, 3, 4), life=(0.4, 0.8), size=(2, 4)),
                    spray(2852, 16, 0, 70, (60, 170), (0, 110), 0.76, kind=SPARK, steps=(5, 6, 7), life=(0.25, 0.5), size=(1, 2)))


class ShriekHit(Hit):
    """Shriek: il grido arriva da sinistra a strati, archi fitti che gli sbattono addosso uno dietro l'altro; attorno alla testa gli girano le stelle."""

    PREVIEW = "metal"
    SIZE = (240, 200)
    ORIGIN = (140, 180)
    BITE = 0.18
    SECONDS = 1.2
    FADE = 0.3
    BEATS = (0.14, 0.28)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n in range(4):
            v = (t - 0.14 * n) / 0.22
            if not 0.0 < v < 1.5:
                continue
            x = -132 + 128 * min(v, 1.0)
            tall = 20 + 44 * min(v, 1.0)
            fade = 1.0 - clamp01((v - 1.0) / 0.5)
            points = []
            for k in range(17):
                a = -1.05 + 2.1 * k / 16
                bump = 4.0 if k % 2 else -2.0
                points.append((x + math.cos(a) * (26 + bump) - 20, CHEST + math.sin(a) * tall))
            for half, step in ((3.6, 1), (2.2, 5), (1.0, 7)):
                for (x0, y0), (x1, y1) in zip(points, points[1:]):
                    capsule(frame, x0, y0, x1, y1, half, step, MAIN, alpha * fade)
            pop(frame, 0, CHEST, t - 0.14 * n - 0.22, 22, 46.0, 0.12)
        # Le stelle attorno alla testa.
        if u > 0.2:
            for n in range(5):
                a = math.tau * n / 5 + u * 5.0
                size = 9 + 4 * math.sin(a)
                star(frame, math.cos(a) * 42, CHEST - 62 + math.sin(a) * 11, size * min((u - 0.2) * 6, 1.0), 7 if math.sin(a) > 0 else 5)
        frame.glow(0, CHEST, 60.0, 0.25 * alpha * (1.0 - clamp01(max(u, 0.0) / 0.5)))

    @staticmethod
    def particles():
        return spray(2861, 26, 0, 62, (60, 200), (0, 110), 0.22, side=70, kind=SPARK, steps=(6, 7), life=(0.2, 0.5), size=(1, 2))


# ---------------------------------------------------------------------------
# L'axolotl nella partita
# ---------------------------------------------------------------------------

def tuft(frame, x, y, size, lean=0.0, sway=0.0, spread=1.0, hot=0, alpha=1.0, pairs=7):
    """Un ciuffo di branchie: uno stelo grosso e curvo, e le frange a pettine che si aprono ai lati, chiare in punta. (x, y) = la radice; lean = quanto pende di lato; spread = quanto le frange sono aperte."""
    stem = []
    for k in range(13):
        u = k / 12
        stem.append((x + size * (lean * u + sway * 0.16 * math.sin(u * 2.6)), y - size * (u - 0.14 * abs(lean) * u * u)))
    fringes = []
    for n in range(pairs):
        u = 0.2 + 0.8 * n / (pairs - 1)
        px, py = stem[round(u * 12)]
        reach = size * 0.46 * math.sin(math.pi * (0.22 + 0.62 * u)) * spread
        for side in (-1, 1):
            a = -math.pi / 2 + side * (1.25 - 0.75 * u) * spread + lean * 0.5 + 0.18 * sway * math.sin(n * 1.7)
            fringes.append((px, py, px + math.cos(a) * reach, py + math.sin(a) * reach + reach * 0.1))
    fat = max(size * 0.045, 0.6) if size < 40 else size * 0.024
    for (x0, y0), (x1, y1) in zip(stem, stem[1:]):
        capsule(frame, x0, y0, x1, y1, fat * 1.7 + 1.0, 1, MAIN, alpha)
    if size < 40:
        for x0, y0, x1, y1 in fringes:
            capsule(frame, x0, y0, x1, y1, fat + 1.0, 1, MAIN, alpha)
    # Dall'alto in basso: da grande ogni frangia ha il suo orlo scuro, e si conta.
    for x0, y0, x1, y1 in reversed(fringes):
        if size >= 40:
            capsule(frame, x0, y0, x1, y1, fat + 1.3, 1, MAIN, alpha)
        capsule(frame, x0, y0, x1, y1, fat, 4 + hot, MAIN, alpha)
        capsule(frame, x0 + (x1 - x0) * 0.7, y0 + (y1 - y0) * 0.7, x1, y1, fat * 0.9, 6, MAIN, alpha)
    for k, ((x0, y0), (x1, y1)) in enumerate(zip(stem, stem[1:])):
        capsule(frame, x0, y0, x1, y1, fat * (1.7 - 0.07 * k), 3 + hot, MAIN, alpha)
        capsule(frame, x0 - fat * 0.5, y0, x1 - fat * 0.5, y1, fat * 0.5, 5, MAIN, alpha)


class Gulp(Effect):
    """Risucchio: l'aria si stringe a ventaglio verso il punto e due labbra larghe si chiudono, con uno schiocco e tre bollicine."""

    RADIUS = 0.7
    SIZE = (60, 56)
    ORIGIN = (30, 40)
    SECONDS = 0.34
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        shut = ease_out(clamp01((t - 0.03) / 0.12))
        gone = clamp01((t - 0.2) / 0.13)
        y = -11
        # L'aria che entra: trattini che corrono dentro.
        for n in range(10):
            a = math.tau * n / 10 + 0.3
            u = clamp01((t - 0.008 * (n % 3)) / 0.13)
            far, near = 25 * (1.0 - u * 0.8), 25 * (1.0 - min(u * 1.25, 1.0) * 0.85)
            if u < 1.0:
                capsule(frame, math.cos(a) * far, y + math.sin(a) * far * 0.8, math.cos(a) * near, y + math.sin(a) * near * 0.8, 0.8, 5 if n % 2 else 6)
        # Le due labbra: un arco sopra e uno sotto che si chiudono.
        for side in (-1, 1):
            points = []
            for k in range(17):
                v = k / 16 * 2 - 1
                points.append((17 * v, y + side * (13 * (1.0 - shut) + 0.8) * (1.0 - v * v) ** 0.6 + side * 0.6))
            for half, step in ((3.0, 1), (1.9, 4), (0.8, 7)):
                for (x0, y0), (x1, y1) in zip(points, points[1:]):
                    capsule(frame, x0, y0, x1, y1, half * (1.0 - 0.5 * gone), step, MAIN, 1.0 - gone)
        if 0.12 < t < 0.22:
            star(frame, 0, y, 10 * (1.0 - (t - 0.12) / 0.1), 7)
        ground_lines(frame, [(-12 * (1 - shut) - 4, 0, -4, 0, 4), (12 * (1 - shut) + 4, 0, 4, 0, 4)], MAIN, 1.0 - gone)


class Gulp3D:
    """Risucchio: la bocca in piedi; tre bollicine che salgono."""

    RADIUS = Gulp.RADIUS
    GROUND = "gulp3d_ground"
    BODY = "gulp3d_body"

    @staticmethod
    def particles():
        r = Rng(2901)
        out = Emitter()
        for n in range(8):
            turn, far = around(r), r.range(14, 20)
            life = r.range(0.12, 0.2)
            speed = (far - 3) / life
            out.add(SPARK, (math.cos(turn) * far, r.range(6, 18), math.sin(turn) * far), (-math.cos(turn) * speed, r.range(-10, 10), -math.sin(turn) * speed), life, 1, step=r.pick([5, 6, 7]), bounce=False)
        return out


class SpareGill(Lasting):
    """Spare Gill: il ciuffo staccato corre in tondo attorno al domatore a balzelli, e dietro lascia qualche goccia. Un filo a terra dice fin dove arriva."""

    RADIUS = 3.4
    SIZE = (142, 130)
    ORIGIN = (71, 74)
    LOOP = 1.2
    SECONDS = 1.7
    PREVIEW = "corruption"

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        alpha = 1.0 - gone
        grow = ease_out(clamp01(self.t / self.INTRO))
        reach = self.RADIUS * PPU
        # Il bordo: un filo a trattini.
        for k in range(18):
            a = math.tau * (k + 0.15) / 18
            b = a + math.tau * 0.5 / 18
            ground_lines(frame, [(math.cos(a) * reach, math.sin(a) * reach, math.cos(b) * reach, math.sin(b) * reach, 4)], MAIN, alpha * 0.75 * grow)
        a = math.tau * phase + 0.6
        far = 25.0
        hop = abs(math.sin(math.tau * phase * 3.0))
        x, y = math.cos(a) * far, math.sin(a) * far * GROUND
        for n in range(1, 5):
            b = a - 0.34 * n
            ground_lines(frame, [(math.cos(b) * far - 1.4, math.sin(b) * far, math.cos(b) * far + 1.4, math.sin(b) * far, 5 if n < 3 else 3)], MAIN, alpha * (1.0 - n / 5))
        way = -math.sin(a)
        tuft(frame, x, y - 1 - 7 * hop, 17 * grow, lean=0.42 * way, sway=math.sin(math.tau * phase * 6), spread=0.75 + 0.3 * hop, hot=0, alpha=alpha)
        # Due piedini sotto la radice.
        for side in (-1, 1):
            capsule(frame, x + side * 2.4, y - 1 - 6 * hop, x + side * (3.2 + 1.4 * hop), y - 5 * hop, 1.0, 5, MAIN, alpha * grow)


class SpareGill3D:
    """Spare Gill: il bordo a terra e il ciuffo in piedi."""

    RADIUS = SpareGill.RADIUS
    GROUND = "spare_gill3d_ground"
    BODY = "spare_gill3d_body"
    REPEAT = SpareGill.LOOP

    @staticmethod
    def particles():
        r = Rng(2911)
        out = Emitter()
        for n in range(10):
            a = math.tau * n / 10 + 0.6
            out.add(SPARK, (math.cos(a) * 25, 4, math.sin(a) * 25), (r.range(-14, 14), r.range(26, 52), r.range(-14, 14)), r.range(0.3, 0.5), 1, step=r.pick([5, 6]), delay=SpareGill.LOOP * n / 10)
        return out


class GillBite(Effect):
    """Il morso del ciuffo: le frange si chiudono sul nemico come una bocca a pettine, e schizzano via."""

    RADIUS = 0.6
    SIZE = (56, 60)
    ORIGIN = (28, 46)
    SECONDS = 0.36
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        shut = ease_out(clamp01((t - 0.02) / 0.1))
        gone = clamp01((t - 0.22) / 0.13)
        y = -13
        for side in (-1, 1):
            # Una mascella di frange per parte.
            root = side * (22 - 9 * shut)
            for n in range(6):
                v = n / 5 * 2 - 1
                x0, y0 = root + side * 3 * (1 - v * v), y + 14 * v
                x1, y1 = side * (13 * (1.0 - shut) + 0.5 + 2.5 * (n % 2)), y + 9.5 * v
                capsule(frame, x0, y0, x1, y1, 2.0, 1, MAIN, 1.0 - gone)
                capsule(frame, x0, y0, x1, y1, 1.0, 4, MAIN, 1.0 - gone)
                capsule(frame, x0 + (x1 - x0) * 0.6, y0 + (y1 - y0) * 0.6, x1, y1, 0.9, 7 if t < 0.16 else 6, MAIN, 1.0 - gone)
        if 0.09 < t < 0.2:
            star(frame, 0, y, 12 * (1.0 - (t - 0.09) / 0.11), 7)


class GillBite3D:
    RADIUS = GillBite.RADIUS
    GROUND = None
    BODY = "gill_bite"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(2921), SPARK, 9, 12, (40, 110), (0.14, 0.32))
        return out


class GillTide(Effect):
    """Gill Tide: un'onda bassa si allarga dal domatore, con la cresta a frange come le sue branchie; dietro resta un velo d'acqua che si ritira."""

    RADIUS = 3.6
    SIZE = (172, 172)
    ORIGIN = (86, 86)
    SECONDS = 0.95
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        out = ease_out(clamp01(t / 0.5))
        gone = clamp01((t - 0.55) / 0.38)
        r = max(reach * (0.12 + 0.86 * out), 2.0)
        # Il velo: due anelli sottili dentro.
        for n, share in enumerate((0.72, 0.46)):
            frame.ring(0, 0, r * share, 1.2, 4 - n, MAIN, (1.0 - gone) * 0.8)
        frame.ring(0, 0, r, 3.4, 3, MAIN, 1.0 - gone)
        frame.ring(0, 0, r + 1.0, 1.2, 6, MAIN, 1.0 - gone)
        # La cresta: frange stese in fuori come le sue branchie, uno stelo e tre denti per lato.
        long_ = 11.0 * math.sin(math.pi * clamp01(t / 0.8)) ** 0.6
        lines = []
        for n in range(18):
            a = math.tau * n / 18 + 0.08 * math.sin(t * 12 + n)
            size = long_ * (1.0 if n % 2 == 0 else 0.62)
            if size < 2.0:
                continue
            c, k = math.cos(a), math.sin(a)
            lines.append((c * r, k * r, c * (r + size), k * (r + size), 7 if n % 2 == 0 else 6))
            for m in range(3):
                at = r + size * (0.2 + 0.28 * m)
                far = size * (0.42 - 0.08 * m)
                for side in (-1, 1):
                    b = a + side * 0.75
                    lines.append((c * at, k * at, c * at + math.cos(b) * far, k * at + math.sin(b) * far, 5 if m == 0 else 6))
        ground_lines(frame, lines, MAIN, 1.0 - gone)


class GillTide3D:
    """Gill Tide: l'onda a terra, gocce che saltano dal bordo."""

    RADIUS = GillTide.RADIUS
    GROUND = "gill_tide3d_ground"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(2931)
        out = Emitter()
        for n in range(26):
            turn, push = around(r), r.range(60, 130)
            out.add(SPARK, (math.cos(turn) * 10, 4, math.sin(turn) * 10), (math.cos(turn) * push, r.range(60, 130), math.sin(turn) * push), r.range(0.35, 0.65), r.pick([1, 1, 2]), step=r.pick([5, 6, 7]), delay=r.range(0.0, 0.2))
        return out


# ---------------------------------------------------------------------------
# L'axolotl nel duello, addosso al boss
# ---------------------------------------------------------------------------

class SpareGillHit(Hit):
    """Spare Gill: il ciuffo arriva saltando da sinistra, gli si attacca al petto con la radice e gli chiude addosso le frange, due volte; poi resta lì, che respira."""

    PREVIEW = "corruption"
    SIZE = (250, 210)
    ORIGIN = (150, 190)
    BITE = 0.26
    SECONDS = 1.3
    FADE = 0.2
    BEATS = (0.3,)
    ARRIVES = True

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        rides = clamp01(t / self.BITE) if self.ARRIVES else 1.0
        x = -128 * (1.0 - rides) - 6
        y = CHEST + 34 - 50 * math.sin(math.pi * rides) * (1.0 if rides < 1 else 0)
        beat = 0.0
        for at in (0.0,) + self.BEATS:
            v = u - at
            if 0.0 <= v < 0.22:
                beat = max(beat, math.sin(math.pi * v / 0.22))
        breathe = math.sin(max(u, 0.0) * 9.0)
        # Le frange che si chiudono: due pettini, uno per parte.
        if u > -0.06:
            for side in (-1, 1):
                open_ = 1.0 - beat
                for n in range(8):
                    v = n / 7 * 2 - 1
                    x0, y0 = -6 + side * (42 - 11 * beat), CHEST + 7 + 28 * v
                    x1, y1 = -6 + side * (28 * open_ + 3 + 4 * (n % 2)), CHEST + 7 + 20 * v
                    if beat > 0.02:
                        for half, step in ((3.4, 1), (2.1, 4), (1.0, 7)):
                            capsule(frame, x0, y0, x1, y1, half, step, MAIN, alpha * min(beat * 2, 1.0))
        tuft(frame, x, y, 58 + 4 * breathe, lean=0.5 * (1.0 - rides) - 0.1, sway=math.sin(t * 16) * (1.4 - rides), spread=0.92 + 0.08 * breathe - 0.35 * beat, hot=1 if beat > 0.5 else 0, alpha=alpha, pairs=13)
        for at in (0.0,) + self.BEATS:
            pop(frame, -6, CHEST, u - at, 30, 60.0, 0.12)
        if u > 0.0:
            frame.glow(-6, CHEST, 60.0, 0.22 * alpha * (1.0 - clamp01(u / 0.6)))

    @staticmethod
    def particles():
        return join(spray(2941, 22, -6, 62, (50, 170), (0, 120), 0.27, kind=SPARK, steps=(5, 6, 7), life=(0.25, 0.55), size=(1, 2)),
                    spray(2942, 14, -6, 62, (40, 140), (0, 100), 0.57, kind=SPARK, steps=(5, 6), life=(0.2, 0.45), size=(1, 2)))


class SpareGillAgain(SpareGillHit):
    """Il ciuffo, già attaccato, morde di nuovo."""

    BITE = 0.18
    SECONDS = 0.95
    BEATS = ()
    ARRIVES = False

    @staticmethod
    def particles():
        return spray(2951, 18, -6, 62, (50, 160), (0, 110), 0.19, kind=SPARK, steps=(5, 6, 7), life=(0.2, 0.5), size=(1, 2))


class GillTideHit(Hit):
    """Gill Tide: l'onda gli arriva ai piedi da sinistra, gli sale attorno alle gambe a ciuffi e lo tiene lì, pesante; poi scola giù."""

    PREVIEW = "water"
    SIZE = (270, 180)
    ORIGIN = (150, 160)
    BITE = 0.24
    SECONDS = 1.35
    FADE = 0.3

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        come = ease_out(clamp01(t / self.BITE))
        rise = ease_out(clamp01((u + 0.04) / 0.22)) * (1.0 - 0.75 * clamp01((u - 0.6) / 0.45))
        # L'onda che corre a terra.
        head = -140 + 140 * come
        if u < 0.25:
            fade = 1.0 - clamp01(u / 0.25)
            for n in range(6):
                x = head - 17 * n
                tuft(frame, x, 2, (34 - 4 * n) * min(come * 2, 1.0), lean=0.75, sway=math.sin(t * 18 + n), spread=0.9, hot=1 if n == 0 else 0, alpha=alpha * fade, pairs=6)
        # L'acqua attorno alle gambe: tre giri, e i ciuffi che si alzano, dietro e davanti.
        if rise > 0.02:
            # La colonna d'acqua: larga ai piedi, stretta alle ginocchia, a fasce.
            top = 24 * rise
            for n in range(24):
                v = n / 23
                half = 60 - 10 * v + 2.0 * math.sin(v * 7 + u * 10)
                step = 2 if v < 0.25 else 3 if v < 0.7 else 4
                capsule(frame, -half, 2 - top * v, half, 2 - top * v, 1.1, step, MAIN, alpha * 0.9)
            for n in range(5):
                v = 0.12 + 0.2 * n
                shift = 60 * math.sin(u * 6 + n * 2.1)
                half = 52 - 10 * v
                capsule(frame, max(shift - 22, -half), 2 - top * v, min(shift + 22, half), 2 - top * v - 2, 1.3, 6, MAIN, alpha)
            # La cresta: le frange che si rovesciano in fuori, e la schiuma.
            for n in range(9):
                v = n / 8 * 2 - 1
                tuft(frame, 50 * v, 4 - top - 4 * (1 - v * v), (19 if n % 2 == 0 else 13) * rise, lean=0.65 * v, sway=math.sin(u * 9 + n), spread=0.95, hot=1, alpha=alpha, pairs=6)
            oval(frame, 0, 2 - top, 51, 9, 1.1, 6, MAIN, alpha)
            oval(frame, 0, 3, 63, 11, 1.1, 5, MAIN, alpha)
        pop(frame, 0, -24, u, 26, 56.0, 0.12)

    @staticmethod
    def particles():
        return join(spray(2961, 28, 0, 14, (50, 170), (60, 190), 0.25, kind=SPARK, steps=(5, 6, 7), life=(0.35, 0.7), size=(1, 2, 2)),
                    spray(2962, 14, 0, 30, (30, 90), (20, 80), 0.5, kind=SPARK, steps=(5, 6), life=(0.3, 0.6), size=(1, 2)))


THREE_SHEETS = {"butt": Butt, "butt3d_ground": part(Butt, "ground"), "butt3d_body": part(Butt, "body"),
                "hothead": HotheadBlast, "hothead3d_ground": part(HotheadBlast, "ground"), "hothead3d_body": part(HotheadBlast, "body"),
                "hardheaded": Hardheaded, "hardheaded3d_ground": part(Hardheaded, "ground"), "hardheaded3d_body": part(Hardheaded, "body"),
                "head_on": HeadOn, "head_on3d_ground": part(HeadOn, "ground"), "head_on3d_body": part(HeadOn, "body"),
                "tail_drop": TailDrop, "tail_drop3d_ground": part(TailDrop, "ground"), "tail_drop3d_body": part(TailDrop, "body"),
                "ballast_drop": BallastDrop, "ballast_drop3d_ground": part(BallastDrop, "ground"), "ballast_drop3d_body": part(BallastDrop, "body"),
                "lodestone": Lodestone, "lodestone3d_ground": part(Lodestone, "ground"),
                "swoop_claw": SwoopClaw, "swoop_claw3d_ground": part(SwoopClaw, "ground"), "swoop_claw3d_body": part(SwoopClaw, "body"),
                "talon_drop": TalonDrop, "talon_drop3d_ground": part(TalonDrop, "ground"), "talon_drop3d_body": part(TalonDrop, "body"),
                "grim_visage": GrimVisageFlat, "grim_visage3d_face": GrimVisageFace, "grim_visage3d_one": GrimVisageOne,
                "shriek": Shriek,
                "gulp": Gulp, "gulp3d_ground": part(Gulp, "ground"), "gulp3d_body": part(Gulp, "body"),
                "spare_gill": SpareGill, "spare_gill3d_ground": part(SpareGill, "ground"), "spare_gill3d_body": part(SpareGill, "body"), "gill_bite": GillBite,
                "gill_tide": GillTide, "gill_tide3d_ground": part(GillTide, "ground")}
THREE_VOLUMES = {"butt3d": Butt3D, "hothead3d": HotheadBlast3D, "hardheaded3d": Hardheaded3D, "head_on3d": HeadOn3D, "tail_drop3d": TailDrop3D, "ballast_drop3d": BallastDrop3D, "lodestone3d": Lodestone3D,
                 "swoop_claw3d": SwoopClaw3D, "talon_drop3d": TalonDrop3D, "grim_visage3d": GrimVisage3D, "shriek3d": Shriek3D,
                 "gulp3d": Gulp3D, "spare_gill3d": SpareGill3D, "gill_bite3d": GillBite3D, "gill_tide3d": GillTide3D}
THREE_LINKS = {"signatures/hothead": "hothead", "signatures/hardheaded": "hardheaded", "body/head_on": "head_on", "signatures/ballast_drop": "ballast_drop", "signatures/lodestone": "lodestone",
               "signatures/talon_drop": "talon_drop", "signatures/grim_visage": "grim_visage", "body/shriek": "shriek",
               "signatures/spare_gill": "spare_gill", "signatures/gill_tide": "gill_tide"}
THREE_EXTRA_LIBRARY = ["butt", "tail_drop", "swoop_claw", "gulp", "gill_bite"]
THREE_HITS = {
    "signatures/hothead": ("hothead_hit", HotheadHit, "PUSH"),
    "signatures/hardheaded": ("hardheaded_hit", HardheadedHit, "PUSH"),
    "body/head_on": ("head_on_hit", HeadOnHit, "PUSH"),
    "signatures/ballast_drop": ("ballast_drop_hit", BallastDropHit, "PUSH"),
    "signatures/lodestone": ("lodestone_hit", LodestoneHit, "PUSH"),
    "signatures/talon_drop": ("talon_drop_hit", TalonDropHit, "PRESS"),
    "signatures/grim_visage": ("grim_visage_hit", GrimVisageHit, "PUSH"),
    "body/shriek": ("shriek_hit", ShriekHit, "PUSH"),
    "signatures/spare_gill": ("spare_gill_hit", SpareGillHit, "TWIST"),
    "signatures/gill_tide": ("gill_tide_hit", GillTideHit, "TRIP"),
}
THREE_MOMENTS = {"again_sheet": {"signatures/spare_gill": ("spare_gill_again", SpareGillAgain, None)}}
