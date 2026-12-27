"""I colpi del duello delle mosse comuni (docs/PIANO_NUOVO_SISTEMA.md, passo N6), per il forno.

Come tools/vfx_duel.py: in piedi, in scala col boss, (0, 0) fra i suoi piedi.
Assalto e Stuzzica prendono il colore dell'elemento, Spallata e Buca sono color crema.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, join, oval, pop, spray
from vfx_lines import capsule
from vfx_moves import Snap
from vfx_volume import Emitter, around


class AssaultHit(Hit):
    """Assalto: tre strisce di spinta entrano nel petto del boss e la botta esplode in una stella a punte grosse e storte."""

    BITE = 0.1
    SECONDS = 0.6

    def draw(self, frame):
        u = self.after()
        x, y = -8, CHEST + 6
        if u < 0.06:
            k = clamp01(self.t / self.BITE)
            for turn, far in ((-2.9, 74), (3.14, 82), (2.85, 74)):
                near = far * (1 - k) + 6
                tail = near + 26 * (1 - 0.6 * k)
                ends = (x + math.cos(turn) * near, y + math.sin(turn) * near, x + math.cos(turn) * tail, y + math.sin(turn) * tail)
                capsule(frame, *ends, 4.0, 3)
                capsule(frame, *ends, 2.6, 5)
                capsule(frame, *ends, 1.0, 7)
        if u < 0:
            return
        k = clamp01(u / (self.SECONDS - self.BITE))
        out, alpha = ease_out(clamp01(k * 2.4)), min(1.0, (1 - k) * 2.2)
        for n in range(9):
            turn = n * math.tau / 9 + (0.15, 0.32, 0.0, -0.1)[n % 4]
            tall = (44, 20, 34, 26)[n % 4] * (0.4 + 0.6 * out)
            start, wide = 4 + 14 * k, 0.55 * (1 - 0.5 * k)
            for grow, step in ((1.0, 3), (0.74, 5), (0.46, 7)):
                frame.tri(x + math.cos(turn - wide) * start, y + math.sin(turn - wide) * start,
                          x + math.cos(turn + wide) * start, y + math.sin(turn + wide) * start,
                          x + math.cos(turn) * (start + tall * grow), y + math.sin(turn) * (start + tall * grow), step, MAIN, alpha)
        if k < 0.3:
            oval(frame, x, y, 12 + 30 * out, 13 + 34 * out, 5.0 * (1 - k * 3), 5, MAIN, 1 - k * 3)
        pop(frame, x, y, u, 26, 44.0)

    @staticmethod
    def particles():
        return join(spray(701, 26, -8, 46, (70, 190), (-20, 150), 0.1, side=50), spray(702, 10, -8, 40, (40, 110), (20, 120), 0.12, EMBER, side=30, size=(1, 2)))


class TeaseHit(Hit):
    """Stuzzica: sei schiocchi saltano addosso al boss uno dopo l'altro, dalle gambe al muso, e dove scoppiano resta una scintilla."""

    BITE = 0.06
    SECONDS = 0.85
    SPOTS = ((-20, -20), (16, -34), (-24, -50), (20, -62), (-10, -76), (10, -48))

    def draw(self, frame):
        for n, (x, y) in enumerate(self.SPOTS):
            u = (self.t - self.BITE - 0.07 * n) / 0.34
            if not 0.0 <= u < 1.0:
                continue
            show = min(1.0, (1 - u) * 2.2)
            near, far = 4 + 7 * ease_out(u), 11 + 9 * ease_out(u)
            for k in range(5):
                turn = -math.pi / 2 + (k - 2) * 0.62 + (0.25 if n % 2 else -0.25)
                ends = (x + math.cos(turn) * near, y + math.sin(turn) * near, x + math.cos(turn) * far, y + math.sin(turn) * far)
                capsule(frame, *ends, 2.2 * (1 - 0.5 * u), 4, MAIN, show)
                capsule(frame, *ends, 1.0, 7, MAIN, show)
            frame.disc(x, y, 3.6 * (1 - u), 7, MAIN, show)
            frame.glow(x, y, 16.0, 0.45 * (1 - u))

    @staticmethod
    def particles():
        return join(*[spray(710 + n, 6, x, -y, (20, 70), (20, 90), 0.06 + 0.07 * n, EMBER, life=(0.3, 0.6)) for n, (x, y) in enumerate(TeaseHit.SPOTS)])


class ShoveHit(Hit):
    """Spallata: tre archi larghi di spinta premono sul fianco del boss e lo attraversano, sollevando la polvere ai suoi piedi."""

    BITE = 0.12
    SECONDS = 0.65

    def draw(self, frame):
        for n in range(3):
            u = (self.t - 0.045 * n) / 0.42
            if not 0.0 <= u < 1.0:
                continue
            x = -64 + 92 * ease_out(u)
            tall = (24 + 20 * u) * (1.0 - 0.16 * n)
            alpha = min(1.0, (1 - u) * 2.4) * (1.0 - 0.2 * n)
            thick = 11.0 * (1 - 0.6 * u) * (1.0 - 0.25 * n)
            # Un arco aperto a sinistra: il fronte della spinta.
            dist = np.hypot((frame.px - x) / 0.55, frame.py - (CHEST + 12))
            front = frame.px > x
            for share, step in ((1.0, 3), (0.62, 5), (0.26, 7)):
                frame.fill(front & (np.abs(dist - tall) <= thick * 0.5 * share), step, MAIN, alpha)
        u = self.after()
        pop(frame, -12, CHEST + 12, u, 20, 40.0)

    @staticmethod
    def particles():
        return join(spray(720, 22, -6, 6, (50, 130), (6, 50), 0.12, DUST, GREY, (4, 5, 6), side=60, life=(0.35, 0.65), size=(3, 4, 5)), spray(721, 14, -10, 40, (60, 140), (0, 110), 0.12, side=80))


class PitSnap(Snap):
    """Buca: sotto il piede del boss la terra cede, si apre un buco e le zolle saltano; il bordo si sbriciola."""

    SIZE = (160, 96)
    ORIGIN = (80, 70)
    PREVIEW = "plain"

    def draw(self, frame):
        out, shut, alpha = self.times()
        # Prima un velo di frasche che copre il buco, poi il vuoto.
        wide = 34.0
        high = -9.0  # sotto i piedi del boss, non davanti
        dist = np.hypot(frame.px / wide, (frame.py - high) / (wide * 0.3))
        turn = np.arctan2((frame.py - high) * 3.3, frame.px)
        rough = 1.0 + 0.07 * np.sin(turn * 7.0) + 0.05 * np.sin(turn * 12.0 + 1.0)
        if shut <= 0.0:
            frame.fill(dist <= rough * out, 1, MAIN, 0.9)
            for k in range(9):
                x = -27 + 6.7 * k
                capsule(frame, x * out, high + 5, (x + (7 if k % 2 else -6)) * out, high - 5, 1.3, 3 if k % 3 else 4)
            return
        reach = 1.0 + 0.35 * ease_out(clamp01((self.t - self.BITE) / 0.1))
        frame.fill(dist <= reach * rough * 1.1, 3, MAIN, alpha)
        frame.fill(dist <= reach * rough, 1, MAIN, alpha)
        frame.fill(dist <= reach * rough * 0.84, 0, MAIN, alpha)
        # Le zolle del bordo, alte da un lato e dall'altro.
        for k, (x, tall) in enumerate(((-46, 11), (-34, 17), (36, 15), (47, 10))):
            up = tall * ease_out(clamp01((self.t - self.BITE) / 0.12))
            lean = -5 if x < 0 else 5
            frame.tri(x - 7, high + 3, x + 7, high + 3, x + lean, high + 3 - up, 1, MAIN, alpha)
            frame.tri(x - 4, high + 2, x + 4, high + 2, x + lean, high + 3 - up * 0.8, 3 + k % 2, MAIN, alpha)
        u = self.t - self.BITE
        if 0.0 <= u < 0.14:
            frame.glow(0, -10, 40.0, 0.6 * (1.0 - u / 0.14))

    @staticmethod
    def particles():
        r = Rng(730)
        out = Emitter()
        for _ in range(34):
            turn, push = around(r), r.range(30, 110)
            out.add(GRIT, (math.cos(turn) * 30, 2, math.sin(turn) * 12), (math.cos(turn) * push, r.range(90, 230), math.sin(turn) * push * 0.6), r.range(0.45, 0.85), r.pick([1, 2, 3]), step=r.pick([2, 3, 4, 5]), delay=Snap.BITE + r.range(0, 0.05))
        for _ in range(14):
            turn = around(r)
            out.add(DUST, (math.cos(turn) * 32, 3, math.sin(turn) * 10), (math.cos(turn) * 50, r.range(14, 46), math.sin(turn) * 30), r.range(0.45, 0.8), r.range(3.5, 6.0), GREY, step=r.pick([4, 5]), delay=Snap.BITE + r.range(0, 0.08))
        return out


COMMON_HITS = {
    "common/assalto": ("assault_hit", AssaultHit, "PUSH"),
    "common/stuzzica": ("tease_hit", TeaseHit, "TWIST"),
    "common/spallata": ("shove_hit", ShoveHit, "PUSH"),
}
COMMON_MOMENTS = {"trigger_sheet": {"common/buca": ("pit_snap", PitSnap, None)}}
