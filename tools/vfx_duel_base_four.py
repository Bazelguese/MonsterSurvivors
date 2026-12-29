"""L'attacco base nel duello degli ultimi quattro mostri: montone, scorpione, pipistrello, axolotl. Per
ognuno il colpo addosso al boss e il raggio di Susinferno, con le regole di vfx_duel_base.py, che li
unisce agli altri.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, clamp01, join, oval, pop, spray
from vfx_duel_base_parts import Base, BaseBeam
from vfx_duel_far import bow, mix
from vfx_fruits_four import maw, ram_brow, ram_horn, scythe, stinger
from vfx_lines import capsule


class BrowHit(Base):
    """Montone: la fronte rovente coi due corni gli sbatte in pieno petto, si schiaccia e rimbalza indietro."""

    PREVIEW = "fire"
    SECONDS = 0.55
    BITE = 0.1

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE) ** 1.4
        back = 20.0 * ease_out(clamp01((u - 0.06) / 0.3)) if u > 0.0 else 0.0
        x, y = mix((-74, CHEST + 8), (0, CHEST), head)
        if u >= 0.0:
            # L'urto che esce dall'altra parte, a strappi.
            wave = ease_out(clamp01(u / 0.26))
            for k in range(7):
                a = (k - 3) * 0.36
                near, far = 13.0 + 13.0 * wave, 20.0 + 27.0 * wave
                wide = 6.0 * (1.0 - wave) + 0.4
                c, s = math.cos(a), math.sin(a)
                for share, step in ((1.0, 2), (0.66, 5), (0.3, 7)):
                    frame.tri(c * near - s * wide * share, CHEST + s * near + c * wide * share, c * near + s * wide * share, CHEST + s * near - c * wide * share, c * far, CHEST + s * far, step, MAIN, alpha)
        for k in range(5):
            long = (22.0 + 9.0 * (k % 2) + 4.0 * math.sin(self.t * 50.0 + k)) * (1.0 if u < 0.0 else 1.0 - clamp01(u / 0.2))
            if long > 2.0:
                frame.tri(x - 12 - back, y - 13 + k * 5, x - 12 - back, y - 6 + k * 5, x - 16 - back - long, y - 8 + k * 4, 3 + k % 3, MAIN, alpha)
        ram_brow(frame, x + 3 - back, y, 15.0, alpha)
        pop(frame, 12, CHEST, u, 17, 30.0)

    @staticmethod
    def particles():
        return spray(2301, 24, 8, 52, (50, 160), (-10, 130), BrowHit.BITE, side=50, steps=(5, 6, 7), size=(1, 2))


class StingerHit(Base):
    """Scorpione: la coda di sassi cala ad arco dall'alto, e il pungiglione gli si pianta nel petto e ci resta un attimo."""

    PREVIEW = "earth"
    BITE = 0.12
    SECONDS = 0.62

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        fall = clamp01(self.t / self.BITE) ** 2
        lift = ease_out(clamp01((u - 0.2) / 0.22))
        jolt = 3.0 * math.exp(-u * 16.0) * math.sin(u * 70.0) if u > 0.0 else 0.0
        points = []
        for k in range(9):
            v = k / 8
            # Un arco: sale dietro la spalla e ricade di punta.
            a = math.pi * (1.02 - 1.0 * v)
            px = -25 + 27 * math.cos(a) * 1.05
            py = CHEST + 2 - 44 * max(math.sin(a), 0.0) ** 0.8 + 16 * (1.0 - v)
            swing = (1.0 - fall) * v
            points.append((px - 26 * swing, py - 40 * swing * v - 26 * lift * v + jolt))
        tx, ty = points[-1]
        points.append((tx + 5.0 - 8.0 * (1.0 - fall), ty + 22.0))
        if u >= 0.0:
            wave = ease_out(clamp01(u / 0.3))
            for way in (-1, 1):
                bow(frame, 4 + way * 2, CHEST + 16, 17 + 20 * wave, 10 + 9 * wave, 8.0 * (1.0 - wave) + 0.5, alpha, 0.0 if way > 0 else math.pi)
        stinger(frame, points, 9.5, alpha)
        pop(frame, 6, CHEST + 16, u, 15, 28.0)

    @staticmethod
    def particles():
        return spray(2302, 22, 4, 38, (40, 140), (20, 140), StingerHit.BITE, kind=GRIT, steps=(3, 5, 6), size=(1, 2))


class ScythesHit(Base):
    """Pipistrello: due falci si incrociano sul petto, tirano, e gli strappano via le scintille."""

    PREVIEW = "metal"
    BITE = 0.08
    SECONDS = 0.5

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = ease_out(clamp01(self.t / self.BITE))
        pull = ease_out(clamp01((u - 0.05) / 0.2)) if u > 0.0 else 0.0
        # I due tagli che restano: una X, piu' larga in mezzo.
        gone = clamp01((u - 0.1) / 0.24)
        if u >= 0.0 and gone < 1.0:
            for way in (-1, 1):
                across = (frame.px - 2) * 0.72 + way * (frame.py - CHEST) * 0.72
                along = (frame.px - 2) * 0.72 - way * (frame.py - CHEST) * 0.72
                room = np.clip(1.0 - np.abs(along) / 33.0, 0.0, 1.0)
                off = np.abs(across - way * 4.0 * room)
                for half, step in ((5.4, 1), (3.8, 4), (1.7, 7)):
                    frame.fill((room > 0) & (off <= half * room ** 0.6 * (1.0 - gone)), step, MAIN, alpha)
        # Le due falci: lunghe e sottili, una dall'alto e una dal basso, si incrociano oltre il petto.
        left = alpha * (1.0 - clamp01((u - 0.18) / 0.12))
        for way in (-1, 1):
            hx = -44 + 14 * head - 20 * pull
            hy = CHEST + way * (44 - 16 * head)
            aim = math.atan2(CHEST - way * 24 - hy, 28 - hx)
            scythe(frame, hx, hy, 76.0, aim - way * 0.34 * head, left, 1, 0.07, way * 0.62)
        pop(frame, 3, CHEST, u, 14, 28.0)

    @staticmethod
    def particles():
        return spray(2303, 26, 4, 52, (60, 190), (-40, 130), ScythesHit.BITE, side=-60, kind=SPARK, steps=(6, 7), size=(1, 2))


class MawHit(Base):
    """Axolotl: una bocca d'acqua scura gli si apre sul petto, col gorgo dentro, si chiude di colpo e tira indietro."""

    PREVIEW = "corruption"
    BITE = 0.14
    SECONDS = 0.62

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        grow = ease_out(clamp01(self.t / 0.07))
        shut = clamp01((self.t - 0.05) / (self.BITE - 0.05)) ** 1.6
        tug = 17.0 * ease_out(clamp01((u - 0.03) / 0.28)) if u > 0.0 else 0.0
        # L'aria che gli viene strappata di dosso, tutta verso sinistra.
        for k in range(12):
            a = math.tau * k / 12 + 0.2
            run = clamp01(self.t / self.BITE - 0.1 * (k % 3))
            far, near = 50.0 * (1.0 - 0.72 * run), 50.0 * (1.0 - 0.72 * min(run + 0.24, 1.0))
            if 0.0 < run < 1.0:
                capsule(frame, math.cos(a) * far, CHEST + math.sin(a) * far * 0.8, math.cos(a) * near, CHEST + math.sin(a) * near * 0.8, 1.4, 5 if k % 2 else 6, MAIN, alpha)
        size = 27.0 * grow * (1.0 - 0.35 * clamp01(u / 0.34))
        if size > 3.0:
            maw(frame, 6.0 - tug * 1.3, CHEST, size, 1.0 - 1.02 * shut, self.t * 1.6, alpha)
        if u >= 0.0:
            ring = ease_out(clamp01(u / 0.26))
            oval(frame, -tug, CHEST, 22.0 + 24.0 * ring, 10.0 + 18.0 * ring, 3.0 * (1.0 - ring), 5, MAIN, 1.0 - ring)
        pop(frame, -tug, CHEST, u, 12, 26.0)

    @staticmethod
    def particles():
        return spray(2304, 18, -4, 52, (30, 110), (10, 120), MawHit.BITE, side=-90, steps=(4, 5, 6), size=(1, 2))


# ---------------------------------------------------------------------------
# I raggi (Susinferno)
# ---------------------------------------------------------------------------

class CurlsHit(BaseBeam):
    """Montone: una mandria di corni di brace che gli rotola addosso, sempre piu' grossi."""

    PREVIEW = "fire"

    def draw(self, frame):
        inside, left = self.lit(frame)
        half = (9.0 + 1.6 * np.sin(frame.px / 5.0 - self.t * 40.0)) * left * self.tail(frame)
        for share, step in ((1.0, 1), (0.8, 2)):
            frame.fill(inside & (np.abs(frame.py - CHEST) <= half * share), step)
        span = self.TO - self.FROM
        for k in range(7):
            x = self.FROM + (k * span / 7 + self.t * 180.0) % span
            size = 13.0 * clamp01((x - self.FROM) / 46.0) * left
            if self.t <= self.BITE or size < 2.0:
                continue
            way = 1 if k % 2 else -1
            frame.tri(x - size, CHEST + way * 1.0, x - size, CHEST + way * size * 1.4, x - size * 2.8, CHEST + way * size * 0.6, 2)
            frame.tri(x - size, CHEST + way * size * 0.3, x - size, CHEST + way * size * 1.1, x - size * 2.2, CHEST + way * size * 0.65, 4)
            ram_horn(frame, x + size * 0.6, CHEST + way * size * 0.1, size, way)
        frame.glow(self.TO, CHEST, 28.0, 0.4 * left)
        self.tip(frame)


class TailHit(BaseBeam):
    """Scorpione: una coda di sassi lunghissima che gli sega il petto, con gli spuntoni di fianco."""

    PREVIEW = "earth"

    def draw(self, frame):
        inside, left = self.lit(frame)
        span = self.TO - self.FROM
        spots = sorted(self.FROM + (k * span / 8 + self.t * 150.0) % span for k in range(8))
        if self.t > self.BITE:
            for x in spots:
                size = 12.5 * clamp01((x - self.FROM) / 46.0) * left
                if size < 1.5:
                    continue
                for way in (-1, 1):
                    frame.tri(x - size * 0.6, CHEST + way * size * 0.6, x + size * 0.5, CHEST + way * size * 0.6, x + size * 0.95, CHEST + way * size * 1.75, 0)
                    frame.tri(x - size * 0.4, CHEST + way * size * 0.6, x + size * 0.34, CHEST + way * size * 0.6, x + size * 0.8, CHEST + way * size * 1.56, 6 if way < 0 else 4)
            for x in reversed(spots):
                size = 12.5 * clamp01((x - self.FROM) / 46.0) * left
                if size < 1.5:
                    continue
                frame.disc(x, CHEST, size + 1.6, 0)
                frame.disc(x, CHEST, size, 2)
                frame.disc(x - size * 0.08, CHEST - size * 0.14, size * 0.8, 4)
                frame.disc(x - size * 0.2, CHEST - size * 0.38, size * 0.4, 6)
        else:
            frame.fill(inside & (np.abs(frame.py - CHEST) <= 6.0 * self.tail(frame)), 3)
        self.tip(frame)


class SlashesHit(BaseBeam):
    """Pipistrello: artigliate in fila, una su e una giu', che gli arrivano addosso senza fermarsi."""

    PREVIEW = "metal"

    def draw(self, frame):
        inside, left = self.lit(frame)
        frame.fill(inside & (np.abs(frame.py - CHEST) <= 1.8 * left * self.tail(frame)), 2)
        span = self.TO - self.FROM
        for k in range(6):
            x = self.FROM + (k * span / 6 + self.t * 300.0) % span
            size = clamp01((x - self.FROM) / 46.0) * left
            if self.t <= self.BITE or size < 0.2:
                continue
            way = 1 if k % 2 else -1
            tall = 25.0 * size
            y = frame.py - CHEST
            room = np.clip(1.0 - np.abs(y) / tall, 0.0, 1.0)
            off = frame.px - x + way * y * 0.42 - 9.0 * size * (1.0 - (y / tall) ** 2)
            thick = 6.2 * size * room
            frame.fill((room > 0) & (np.abs(off) <= thick + 1.4), 1)
            frame.fill((room > 0) & (np.abs(off) <= thick), 4)
            frame.fill((room > 0) & (off >= 0) & (off <= thick * 0.8), 7)
        self.tip(frame)


class SiphonHit(BaseBeam):
    """Axolotl: un risucchio: gli anelli d'acqua scura partono dal petto del boss e corrono indietro."""

    PREVIEW = "corruption"

    def draw(self, frame):
        inside, left = self.lit(frame)
        wide = 21.0 * self.tail(frame) * left
        high = np.abs(frame.py - CHEST)
        frame.fill(inside & (high <= wide) & (frame.bayer < 0.5), 1)
        for lane in range(5):
            y = (lane - 2) * 0.38
            off = np.mod(frame.px + self.t * 420.0 + lane * 13.0, 34.0)
            frame.fill(inside & (np.abs(frame.py - CHEST - y * wide) <= 1.1) & (off < 15.0), 5)
        span = self.TO - self.FROM
        for k in range(5):
            x = self.TO - (k * span / 5 + self.t * 190.0) % span
            size = clamp01((x - self.FROM) / 46.0) * left
            if self.t <= self.BITE or size < 0.25:
                continue
            oval(frame, x, CHEST, 8.0 * size + 1, 22.0 * size + 1, 5.2, 1)
            oval(frame, x, CHEST, 8.0 * size + 1, 22.0 * size + 1, 3.4, 4)
            oval(frame, x, CHEST, 8.0 * size + 1, 22.0 * size + 1, 1.4, 7)
        self.tip(frame)


FOUR_HITS = {
    "agnello": (("base_brow_hit", BrowHit, "PUSH"), ("base_curls_hit", CurlsHit)),
    "scorpione": (("base_stinger_hit", StingerHit, "PRESS"), ("base_tail_hit", TailHit)),
    "pipistrello": (("base_scythes_hit", ScythesHit, "TWIST"), ("base_slashes_hit", SlashesHit)),
    "axolotl": (("base_maw_hit", MawHit, "PULL"), ("base_siphon_hit", SiphonHit)),
}
