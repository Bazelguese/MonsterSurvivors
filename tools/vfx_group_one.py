"""I disegni dello scarabeo, del barracuda e della sfinge (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, join, oval, pop, spray
from vfx_duel_far import HOT, Shot, flame, stream
from vfx_line_volumes import burst, dust_ring, part
from vfx_lines import Effect, capsule
from vfx_volume import Emitter, around


def petal(frame, x0, y0, x1, y1, wide, bands, alpha=1.0, ramp=MAIN, belly=0.42):
    """Un petalo da (x0, y0) a (x1, y1): stretto alla base, largo a belly, a punta in cima. bands: (parte della larghezza, gradino)."""
    dx, dy = x1 - x0, y1 - y0
    size = max(math.hypot(dx, dy), 0.1)
    u = ((frame.px - x0) * dx + (frame.py - y0) * dy) / (size * size)
    off = np.abs((frame.px - x0) * -dy + (frame.py - y0) * dx) / size
    v = np.clip(u, 0.0, 1.0)
    shape = np.where(v < belly, np.sin(v / belly * math.pi * 0.5), np.cos((v - belly) / (1.0 - belly) * math.pi * 0.5) ** 0.8)
    there = (u >= 0.0) & (u <= 1.0)
    for share, step in bands:
        frame.fill(there & (off <= wide * 0.5 * shape * share + (0.5 if share > 0.6 else 0.0)) & (v >= 1.0 - share - 0.25), step, ramp, alpha)


# ---------------------------------------------------------------------------
# Lo scarabeo nella partita
# ---------------------------------------------------------------------------

class HeatFlash(Effect):
    """Vampa: dal guscio esce una vampata bassa, tutta attorno: lingue corte piegate in fuori, che si staccano e si spengono."""

    RADIUS = 1.7
    SIZE = (76, 72)
    ORIGIN = (38, 46)
    SECONDS = 0.42
    COUNT = 10

    def draw(self, frame):
        t = self.t
        out = ease_out(clamp01(t / 0.16))
        gone = clamp01((t - 0.16) / 0.22)
        reach = self.RADIUS * PPU
        frame.ring(0, 0, reach * (0.35 + 0.62 * out), 2.6 * (1.0 - gone) + 0.6, 5, MAIN, 1.0 - gone)
        order = sorted(range(self.COUNT), key=lambda n: math.sin(math.tau * (n + 0.3) / self.COUNT))
        for n in order:
            turn = math.tau * (n + 0.3) / self.COUNT
            c, s = math.cos(turn), math.sin(turn) * GROUND
            near = reach * (0.2 + 0.4 * out + 0.12 * gone)
            size = (10 + 4 * math.sin(n * 2.7)) * math.sin(math.pi * clamp01(0.15 + t / 0.42 * 0.85))
            if size < 1.5:
                continue
            bx, by = c * near, s * near
            petal(frame, bx, by, bx + c * size * 0.75, by + s * size * 0.55 - size * 0.8, 7.5 * (1.0 - 0.5 * gone), ((1.0, 2), (0.72, 4), (0.42, 7)), 1.0)
        if t < 0.14:
            frame.disc(0, -6, 7 * (1.0 - t / 0.14), 7)
        frame.glow(0, -5, 26.0, 0.6 * (1.0 - gone))


class HeatFlash3D:
    """Vampa: le lingue in piedi, l'anello a terra, poche braci che scappano."""

    RADIUS = HeatFlash.RADIUS
    GROUND = "heat_flash3d_ground"
    BODY = "heat_flash3d_body"
    LIGHT = (0.7, 2.0, 0.04, 0.3)

    @staticmethod
    def particles():
        r = Rng(1301)
        out = Emitter()
        for _ in range(9):
            turn, push = around(r), r.range(40, 90)
            out.add(EMBER, (math.cos(turn) * 10, 8, math.sin(turn) * 10), (math.cos(turn) * push, r.range(20, 60), math.sin(turn) * push), r.range(0.2, 0.4), step=r.pick([5, 6, 7]), bounce=False)
        return out


class Heatseeker(Effect):
    """Heatseeker: il guscio cade di peso, un cerchio d'acciaio scatta in fuori, e tutto il fuoco attorno gli corre dentro e sparisce."""

    RADIUS = 2.6
    SIZE = (112, 100)
    ORIGIN = (56, 60)
    SECONDS = 0.75
    PREVIEW = "metal"
    COUNT = 11

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        slam = clamp01(t / 0.13)
        gone = clamp01((t - 0.13) / 0.2)
        # L'urto: due bordi netti d'acciaio.
        frame.ring(0, 0, reach * (0.3 + 0.68 * ease_out(slam)), 4.0 * (1.0 - gone) + 0.8, 6, MAIN, 1.0 - gone)
        frame.ring(0, 0, reach * (0.2 + 0.5 * ease_out(slam)), 2.2 * (1.0 - gone), 4, MAIN, 1.0 - gone)
        # Il fuoco dei nemici: lingue sdraiate che dal bordo entrano nel guscio.
        for n in range(self.COUNT):
            turn = math.tau * (n + 0.4 * math.sin(n * 1.9)) / self.COUNT
            v = clamp01((t - 0.12 - 0.045 * (n % 4)) / 0.34)
            if not 0.0 < v < 1.0:
                continue
            c, s = math.cos(turn), math.sin(turn) * GROUND
            head = reach * 0.92 * (1.0 - v ** 1.5)
            tail = min(head + 10 + 15 * math.sin(math.pi * v), reach * 0.97)
            lift = 7 * math.sin(math.pi * v)
            petal(frame, c * tail, s * tail - 3 - lift * 0.6, c * head, s * head - 5 - lift, 10.0 * (1.0 - 0.5 * v), ((1.0, 2), (0.7, 4), (0.4, 7)), 1.0, WARM, 0.7)
        # Il guscio si accende quando li ha bevuti.
        u = t - 0.42
        if u > 0.0:
            left = 1.0 - clamp01(u / 0.3)
            frame.disc(0, -7, 11 * left, 5, WARM, 1.0, 1.4)
            frame.disc(0, -7, 6.5 * left, 7, WARM, 1.0, 1.4)
        frame.glow(0, -6, 34.0, 0.55 * math.sin(math.pi * clamp01(t / 0.75)))


class Heatseeker3D:
    """Heatseeker: il cerchio a terra, le lingue in piedi risucchiate, schegge d'acciaio e polvere all'urto."""

    RADIUS = Heatseeker.RADIUS
    GROUND = "heatseeker3d_ground"
    BODY = "heatseeker3d_body"
    LIGHT = (0.8, 2.6, 0.4, 0.35)

    @staticmethod
    def particles():
        r = Rng(1302)
        out = Emitter()
        dust_ring(out, r, 14, 8, (60, 110), (0.25, 0.45), (3, 5))
        burst(out, r, SPARK, 16, 6, (90, 190), (0.15, 0.32))
        reach = Heatseeker.RADIUS * PPU
        for _ in range(26):
            turn, away = around(r), reach * r.range(0.5, 0.95)
            seconds = r.range(0.22, 0.36)
            pull = away * 0.92 / seconds
            out.add(EMBER, (math.cos(turn) * away, r.range(4, 16), math.sin(turn) * away), (-math.cos(turn) * pull, r.range(-6, 14), -math.sin(turn) * pull), seconds, ramp=WARM, step=r.pick([5, 6, 7]), delay=0.12 + r.range(0.0, 0.16), bounce=False)
        return out


def lily(frame, x, y, t, size=1.0, alpha=1.0):
    """Un giglio di fuoco: spunta chiuso, si apre in cinque petali, si stacca e sale. t: secondi da quando spunta."""
    up = ease_out(clamp01(t / 0.14))
    opened = ease_out(clamp01((t - 0.1) / 0.16))
    gone = clamp01((t - 0.42) / 0.26)
    if t <= 0.0 or gone >= 1.0:
        return
    base = y - 5 * gone * size
    for lean, tall, wide in ((-1.0, 0.72, 0.8), (1.0, 0.72, 0.8), (-0.52, 0.95, 0.95), (0.52, 0.95, 0.95), (0.0, 1.0, 1.05)):
        high = 17.0 * size * tall * up * (1.0 - 0.3 * opened * abs(lean))
        side = lean * size * (2.0 + 12.0 * opened) + 0.8 * math.sin(t * 26 + lean * 5)
        start = gone * 0.55
        petal(frame, x + side * start, base - high * start, x + side, base - high, 8.5 * size * wide * (1.0 - 0.6 * gone), ((1.0, 2), (0.76, 4), (0.5, 5), (0.26, 7)), alpha)


LILY_SPOTS = [(0.0, 0.0, 1.15, 0.0, 0.0)] + [
    (math.cos(math.tau * (n + 0.25) / 6) * 0.46, math.sin(math.tau * (n + 0.25) / 6) * 0.46, 0.95, 0.07 + 0.012 * (n * 5 % 6), 0.0) for n in range(6)] + [
    (math.cos(math.tau * (n + 0.6) / 10) * 0.86, math.sin(math.tau * (n + 0.6) / 10) * 0.86, 0.8, 0.16 + 0.012 * (n * 7 % 10), 0.0) for n in range(10)]


class FireLily(Effect):
    """Fire Lily: dal fiore sulla schiena l'onda corre in fuori e dove passa sbocciano piccoli gigli di fuoco, dal centro al bordo, che si staccano in braci."""

    RADIUS = 2.6
    SIZE = (124, 112)
    ORIGIN = (62, 72)
    SECONDS = 1.0

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        wave = ease_out(clamp01(t / 0.3))
        gone = clamp01((t - 0.34) / 0.4)
        frame.ring(0, 0, reach * (0.12 + 0.86 * wave), 2.6 * (1.0 - gone) + 0.6, 5, MAIN, 1.0 - gone)
        frame.ring(0, 0, reach * (0.05 + 0.72 * wave), 1.2, 3, MAIN, 0.8 * (1.0 - clamp01((t - 0.2) / 0.25)))
        for x, z, size, late, _ in sorted(LILY_SPOTS, key=lambda s: s[1]):
            lily(frame, x * reach, z * reach * GROUND, t - late, size)
        frame.glow(0, -6, 44.0, 0.5 * (1.0 - clamp01((t - 0.3) / 0.5)))


class LilyOne(Effect):
    """Un giglio di fuoco solo: Fire Lily lo mette al suo posto tante volte."""

    RADIUS = 1.0
    SIZE = (40, 34)
    ORIGIN = (20, 28)
    SECONDS = 0.7

    def draw(self, frame):
        lily(frame, 0, 0, self.t + 0.01)
        frame.glow(0, -8, 15.0, 0.5 * (1.0 - clamp01((self.t - 0.3) / 0.35)))


class FireLily3D:
    """Fire Lily: i gigli in piedi, ognuno al suo posto, l'onda a terra, le braci che salgono."""

    RADIUS = FireLily.RADIUS
    GROUND = "fire_lily3d_ground"
    BODY = "fire_lily3d_one"
    SPOTS = [(x * FireLily.RADIUS * PPU, z * FireLily.RADIUS * PPU, size, late, shift) for x, z, size, late, shift in LILY_SPOTS]
    MOST = 1.25
    LIGHT = (1.1, 3.0, 0.1, 0.6)

    @staticmethod
    def particles():
        r = Rng(1303)
        out = Emitter()
        reach = FireLily.RADIUS * PPU
        for _ in range(16):
            turn, push = around(r), r.range(60, 140)
            out.add(EMBER, (math.cos(turn) * 6, 8, math.sin(turn) * 6), (math.cos(turn) * push, r.range(30, 90), math.sin(turn) * push), r.range(0.35, 0.6), step=r.pick([5, 6, 7]), delay=r.range(0.0, 0.1), bounce=False)
        for x, z, _, late, _ in LILY_SPOTS:
            for _ in range(2):
                out.add(EMBER, (x * reach + r.range(-4, 4), r.range(6, 14), z * reach + r.range(-4, 4)), (r.range(-8, 8), r.range(24, 56), r.range(-8, 8)), r.range(0.4, 0.7), step=r.pick([4, 5, 6]), delay=late + r.range(0.4, 0.5), bounce=False)
        return out


ONE_SHEETS = {"heat_flash": HeatFlash, "heat_flash3d_ground": part(HeatFlash, "ground"), "heat_flash3d_body": part(HeatFlash, "body"),
              "heatseeker": Heatseeker, "heatseeker3d_ground": part(Heatseeker, "ground"), "heatseeker3d_body": part(Heatseeker, "body"),
              "fire_lily": FireLily, "fire_lily3d_ground": part(FireLily, "ground"), "fire_lily3d_one": LilyOne}
ONE_VOLUMES = {"heat_flash3d": HeatFlash3D, "heatseeker3d": Heatseeker3D, "fire_lily3d": FireLily3D}
ONE_LINKS = {"signatures/heatseeker": "heatseeker", "signatures/fire_lily": "fire_lily"}
ONE_EXTRA_LIBRARY = ["heat_flash"]


# ---------------------------------------------------------------------------
# Lo scarabeo nel duello, addosso al boss
# ---------------------------------------------------------------------------

class HeatseekerHit(Hit):
    """Heatseeker: la testata: due mezzi gusci d'acciaio si chiudono sul petto del boss e lo ammaccano; il suo fuoco viene bevuto dal punto dell'urto."""

    PREVIEW = "metal"
    SIZE = (190, 150)
    ORIGIN = (95, 138)
    BITE = 0.12
    SECONDS = 1.0

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        if u < 0.0:
            # Lo scarabeo arriva di persona: qui solo l'aria che gli si stringe davanti.
            k = clamp01(t / self.BITE)
            for n in range(5):
                y = CHEST - 24 + 12 * n
                frame.line(-86 + 40 * k, y, -40 + 34 * k, y + (CHEST - y) * 0.5 * k, lambda s: 3 + int(s * 3), MAIN, 0.8)
            return
        # L'urto: cerchi netti e l'armatura che si crepa a stella.
        for n, late in enumerate((0.0, 0.07)):
            w = (u - late) / 0.26
            if 0.0 <= w < 1.0:
                oval(frame, 0, CHEST, 12 + 66 * ease_out(w), 10 + 48 * ease_out(w), 5.0 * (1.0 - w) + 1.0, 6 - 2 * n, MAIN, 1.0 - w * 0.6)
        state = np.random.RandomState(1311)
        for n in range(9):
            turn = math.tau * n / 9 + state.uniform(-0.2, 0.2)
            size = state.uniform(24, 44) * ease_out(clamp01(u / 0.09))
            bend = state.uniform(-0.35, 0.35)
            mx, my = math.cos(turn) * size * 0.55, CHEST + math.sin(turn) * size * 0.5
            ex, ey = math.cos(turn + bend) * size, CHEST + math.sin(turn + bend) * size * 0.9
            for half, step in ((3.4, 1), (1.7, 7 if u < 0.12 else 5)):
                capsule(frame, 0, CHEST, mx, my, half, step, MAIN, alpha)
                capsule(frame, mx, my, ex, ey, half * 0.7, step, MAIN, alpha)
        # Il fuoco addosso al boss corre nel punto dell'urto.
        for n, (x, y) in enumerate(((-44, -14), (40, -20), (-38, -88), (36, -96), (4, -122), (-60, -52), (58, -58), (10, -6))):
            v = clamp01((u - 0.12 - 0.035 * (n % 4)) / 0.32)
            if 0.0 < v < 1.0:
                head = 1.0 - v ** 1.4
                tail = min(head + 0.62 * math.sin(math.pi * v) + 0.16, 1.15)
                petal(frame, x * tail, CHEST + (y - CHEST) * tail, x * head, CHEST + (y - CHEST) * head, 25 * (1.0 - 0.4 * v), ((1.0, 2), (0.7, 4), (0.4, 7)), 1.0, WARM, 0.7)
        drunk = u - 0.44
        if 0.0 < drunk < 0.3:
            left = 1.0 - drunk / 0.3
            frame.disc(0, CHEST, 27 * left, 5, WARM)
            frame.disc(0, CHEST, 17 * left, 7, WARM)
        pop(frame, 0, CHEST, u, 30, 56.0)
        frame.glow(0, CHEST, 60.0, 0.4 * alpha)

    @staticmethod
    def particles():
        return join(spray(1312, 30, 0, 52, (60, 190), (-20, 140), 0.12, life=(0.2, 0.45), size=(1, 2)), spray(1313, 12, 0, 52, (30, 90), (40, 120), 0.12, kind=GRIT, steps=(4, 5, 6), life=(0.5, 0.8), size=(2, 3)))


class FireLilyHit(Shot):
    """Fire Lily: sotto il boss sboccia un giglio di fuoco più largo di lui: i petali si alzano attorno, si chiudono addosso e poi si aprono di colpo."""

    SIZE = (230, 176)
    ORIGIN = (115, 158)
    BITE = 0.3
    SECONDS = 1.4
    FADE = 0.3
    BEATS = (0.34,)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        grow = ease_out(clamp01(t / self.BITE))
        bloom = ease_out(clamp01((u - 0.3) / 0.16))
        fade = clamp01((u - 0.62) / 0.4)
        for row, (count, tall, wide) in enumerate(((5, 122, 40), (4, 96, 34))):
            for n in range(count):
                s = (n - (count - 1) / 2) / ((count - 1) / 2)
                # Prima chiusi a punta sopra la testa, poi spalancati.
                lean = s * (26 + 74 * bloom) + 2.5 * math.sin(t * 20 + n * 2 + row)
                high = tall * grow * (1.0 - 0.34 * bloom * abs(s)) * (1.0 - 0.5 * fade)
                base = s * 40 + s * 14 * bloom
                petal(frame, base, 4 - 10 * fade, base + lean, 4 - high, wide * (0.6 + 0.4 * bloom) * (1.0 - 0.6 * fade), ((1.0, 2), (0.8, 4), (0.55, 5), (0.28, 7)), alpha)
        for n in range(3):
            w = (u - 0.3 - 0.06 * n) / 0.3
            if 0.0 < w < 1.0:
                oval(frame, 0, 2, 20 + 84 * ease_out(w), 5 + 12 * ease_out(w), 3.0 * (1.0 - w) + 0.8, 6, MAIN, 1.0 - w)
        pop(frame, 0, CHEST, u, 24, 50.0)
        pop(frame, 0, CHEST + 6, u - 0.32, 34, 80.0, 0.16)
        if fade > 0.0:
            for n, (x, tall) in enumerate(((-30, 46), (0, 60), (28, 48))):
                flame(frame, x, 2, 13, tall, t, n, alpha)
        frame.glow(0, CHEST, 92.0, (0.3 + 0.5 * bloom) * alpha)

    @staticmethod
    def particles():
        return join(spray(1321, 26, 0, 20, (20, 90), (80, 210), 0.2, kind=EMBER, steps=(5, 6, 7), life=(0.4, 0.8)),
                    spray(1322, 46, 0, 56, (60, 200), (20, 190), 0.6, kind=EMBER, steps=(5, 6, 7), life=(0.4, 0.8), size=(1, 2)))


ONE_HITS = {
    "signatures/heatseeker": ("heatseeker_hit", HeatseekerHit, "PUSH"),
    "signatures/fire_lily": ("fire_lily_hit", FireLilyHit, "SQUEEZE"),
}
ONE_MOMENTS = {}
