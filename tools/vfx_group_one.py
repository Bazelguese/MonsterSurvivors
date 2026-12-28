"""I disegni dello scarabeo, del barracuda e della sfinge (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, join, lightning, oval, pop, spray
from vfx_duel_far import HOT, MUZZLE, Shot, coil, flame, mix, stream
from vfx_line_volumes import burst, dust_ring, part, stood
from vfx_lines import Effect, bolt, capsule, star, zigzag
from vfx_moves import Lasting, ground_lines, loop_times, span_volume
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


def crests(turn, seed, count, sharp=2.2):
    """Quanto è alta l'acqua in ogni direzione (0-1): creste disuguali, strette in punta."""
    turn = np.asarray(turn, dtype=float)
    wave = np.abs(np.cos(turn * count * 0.5 + seed + 0.35 * np.sin(turn * 2.0 + seed * 1.7))) ** sharp
    return wave * (0.72 + 0.28 * np.sin(turn * 3.0 + seed * 2.3))


def splash(frame, x, y, reach, seed, count, hollow=0.0, drop=0.0, squash=1.0, alpha=1.0):
    """Uno schizzo che si apre da un punto: un corpo solo con le creste a raggiera, scuro sul bordo e chiaro dentro. hollow: quanto si è svuotato in mezzo; drop: quanto è già ricaduto."""
    if reach < 2.0:
        return
    dx, dy = frame.px - x, (frame.py - y) / squash
    turn = np.arctan2(dy, dx)
    size = np.hypot(dx, dy - drop * (dx / reach) ** 2)
    edge = reach * (0.56 + 0.44 * crests(turn + 0.22 * np.sin(turn * 3.0 + seed), seed, count, 1.4))
    for share, step in ((1.0, 2), (0.86, 3), (0.7, 4), (0.5, 5), (0.22, 7)):
        frame.fill((size <= edge * share) & (size >= edge * hollow * (1.0 + (1.0 - share) * 0.5)), step, MAIN, alpha)


def crown(frame, x, y, reach, tall, seed, count, flare=0.45, alpha=1.0, squash=GROUND):
    """Una corona d'acqua: un velo che si alza tutto attorno, più largo in alto, con la schiuma sull'orlo. Prima il fianco dietro, poi quello davanti."""
    if tall < 2.0:
        return
    for turn in sorted(np.linspace(0.0, math.tau, int(reach * 5), endpoint=False), key=math.sin):
        c, s = math.cos(turn), math.sin(turn)
        top = tall * (0.42 + 0.58 * float(crests(turn, seed, count, 1.5))) * (1.0 if s < 0.0 else 0.8)
        streak = math.sin(turn * count * 1.5 + seed) > 0.25
        for h in range(int(top) + 1):
            k = h / max(tall, 1.0)
            wide = reach * (1.0 + flare * k * k)
            step = 7 if h >= top - 2.0 else (3 if s < 0.0 else 5) + (1 if streak else 0) - (1 if k < 0.2 else 0)
            for across, down in ((0, 0), (1, 0), (0, 1), (1, 1)):
                frame.put(x + c * wide + across, y + s * wide * squash - h + down, step, MAIN, alpha)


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


# ---------------------------------------------------------------------------
# Il barracuda nella partita
# ---------------------------------------------------------------------------

class CoilShot(Effect):
    """Coil Shot: tre bobine si accendono in fila davanti al muso, una scarica sottile le infila e corre dritta fino in fondo; dove passa restano anelli che si allargano."""

    RADIUS = 16.0
    WIDTH = 0.9
    SIZE = (int(RADIUS * PPU) + 32, 44)
    ORIGIN = (12, 22)
    SECONDS = 0.42
    RUN = 0.12
    FLAT = True
    PREVIEW = "lightning"
    COILS = (6, 16, 27)

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * clamp01(t / self.RUN)
        left = 1.0 - clamp01((t - self.RUN) / 0.2)
        # Il solco: largo quando passa, poi un filo che si spezza.
        if left > 0.0:
            thick = 3.4 * left + 0.5
            capsule(frame, 0, 0, max(head - 4, 1), 0, thick, 3, MAIN, 0.9 * left)
            capsule(frame, 0, 0, max(head - 4, 1), 0, thick * 0.62, 5, MAIN, left)
            capsule(frame, 0, 0, max(head - 2, 1), 0, thick * 0.3, 7, MAIN, left)
        beat = int(t * 30)
        if head > 20 and left > 0.15:
            bolt(frame, zigzag(1401 + beat, 0, 0, head, 0, 5.0, max(int(head / 11), 3)), 7, 5, MAIN, 0.9 * left, 0.9)
        # Gli anelli lasciati lungo la strada.
        for n in range(7):
            x = length * (0.18 + 0.13 * n)
            u = (t - self.RUN * x / length) / 0.24
            if 0.0 < u < 1.0:
                k = ease_out(u)
                oval(frame, x + 3 * k, 0, 1.5 + 3.0 * k, 4 + 11 * k, 1.9 * (1.0 - u) + 0.5, 6 - int(3 * u), MAIN, 1.0 - u * 0.7)
        # Le bobine: grosse e nette, strette attorno al colpo.
        for n, x in enumerate(self.COILS):
            lit = clamp01((t + 0.05 - 0.02 * n) / 0.05) * (1.0 - clamp01((t - 0.2) / 0.16))
            if lit > 0.0:
                oval(frame, x, 0, 3.6, 11 - 2 * n, 2.8, 4, MAIN, lit)
                oval(frame, x, 0, 3.6, 11 - 2 * n, 1.2, 7, MAIN, lit)
        if t < self.RUN + 0.05:
            star(frame, head, 0, 9, 7)
            frame.disc(head, 0, 3.0, 7)
            frame.glow(head, 0, 14.0, 0.6)
        frame.glow(12, 0, 18.0, 0.5 * left)


def coil_shot_bits():
    r = Rng(1402)
    out = Emitter()
    length = CoilShot.RADIUS * PPU
    for _ in range(26):
        x = r.range(10, length)
        out.add(SPARK, (x, 11, 0), (r.range(20, 110), r.range(-10, 70), r.sign() * r.range(30, 120)), r.range(0.1, 0.24), delay=x / length * CoilShot.RUN, bounce=False)
    return out


class TideCannon(Effect):
    """Tide Cannon: una palla d'acqua grossa e tesa attraversa il campo tirandosi dietro una coda che si sfilaccia in creste di schiuma."""

    RADIUS = 16.0
    WIDTH = 1.5
    SIZE = (int(RADIUS * PPU) + 40, 60)
    ORIGIN = (14, 30)
    SECONDS = 0.6
    RUN = 0.24
    FLAT = True
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        v = clamp01(t / self.RUN)
        head = length * v
        gone = clamp01((t - self.RUN) / 0.32)
        tail = length * clamp01((t - 0.12) / 0.42) ** 1.3
        # La coda: larga dietro la palla, il bordo mosso, due vene chiare dentro.
        if tail < head - 6:
            x = frame.px
            u = np.clip((x - tail) / max(head - tail, 1.0), 0.0, 1.0)
            edge = 11.5 * (0.35 + 0.65 * u) * (1.0 - 0.55 * gone) + 2.0 * np.sin(x * 0.23 - t * 34) + 1.2 * np.sin(x * 0.51 + t * 21)
            inside = (x >= tail) & (x <= head)
            for share, step in ((1.0, 2), (0.8, 4), (0.46, 5)):
                frame.fill(inside & (np.abs(frame.py) <= edge * share), step)
            for off, way in ((-0.42, 1.0), (0.3, -1.0)):
                vein = off * edge + way * 1.6 * np.sin(x * 0.17 - t * 26)
                frame.fill(inside & (np.abs(frame.py - vein) <= 1.0) & (np.sin(x * 0.12 + way * 2 - t * 18) > -0.3), 7)
            # Creste che si staccano dai fianchi.
            for n in range(9):
                at = length * (0.08 + 0.105 * n)
                w = (t - self.RUN * at / length) / 0.3
                if 0.0 < w < 1.0:
                    side = -1.0 if n % 2 else 1.0
                    y = side * (9 + 10 * ease_out(w))
                    petal(frame, at - 9 * w, side * 7, at - 14 - 6 * w, y + side * 4, 7.0 * (1.0 - w), ((1.0, 4), (0.6, 7)), 1.0)
        # La palla.
        if gone < 0.12:
            wide = 13.0 + 1.0 * math.sin(t * 50)
            frame.disc(head, 0, wide, 2)
            frame.disc(head, 0, wide - 1.6, 4)
            frame.disc(head + 2.5, 0, wide - 4.5, 5)
            frame.disc(head + 5.5, -2.5, wide * 0.42, 7)
            frame.ring(head, 0, wide + 1.0, 1.4, 7, MAIN, 1.0, 1.0, 1)
            frame.glow(head, 0, 24.0, 0.35)
        if t < 0.12:
            for n in range(5):
                k = clamp01(t / 0.1)
                oval(frame, 2 + 5 * n, 0, 3.0, (15 - 2 * n) * (0.6 + 0.4 * k), 1.8, 7 if n % 2 else 5, WARM, 1.0 - clamp01((t - 0.06) / 0.06))


def tide_cannon_bits():
    r = Rng(1412)
    out = Emitter()
    length = TideCannon.RADIUS * PPU
    for _ in range(46):
        x, side = r.range(6, length), r.sign()
        out.add(SPARK, (x, 12, side * 8), (r.range(-20, 70), r.range(30, 120), side * r.range(30, 110)), r.range(0.25, 0.5), r.pick([1, 1, 2]), delay=x / length * TideCannon.RUN, step=r.pick([5, 6, 7]))
    return out


class TideBurst(Effect):
    """Lo scoppio in fondo a Tide Cannon: la palla si schianta, l'acqua si alza a corona e ricade in un cerchio di schiuma."""

    RADIUS = 2.25
    SIZE = (104, 100)
    ORIGIN = (52, 66)
    SECONDS = 0.7
    PREVIEW = "water"
    COUNT = 11

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        wave = ease_out(clamp01(t / 0.24))
        gone = clamp01((t - 0.28) / 0.34)
        for size, thick, step in ((0.96, 5.0, 4), (0.93, 2.2, 7), (0.6, 2.0, 5)):
            frame.ring(0, 0, reach * size * (0.25 + 0.75 * wave), thick * (1.0 - gone) + 0.5, step, MAIN, 1.0 - gone)
        rise = math.sin(math.pi * clamp01(t / 0.54)) ** 0.75 if t < 0.54 else 0.0
        crown(frame, 0, 0, reach * (0.2 + 0.46 * wave), 27 * rise, 1.1 + 2.0 * t, 11)
        if t < 0.16:
            frame.disc(0, -8, 15 * (1.0 - t / 0.16), 7)
        frame.glow(0, -6, 34.0, 0.45 * (1.0 - gone))


class TideBurst3D:
    """Lo scoppio di Tide Cannon: la corona in piedi, la schiuma a terra, gli schizzi che volano e ricadono."""

    RADIUS = TideBurst.RADIUS
    GROUND = "tide_burst3d_ground"
    BODY = "tide_burst3d_body"
    LIGHT = (0.7, 2.6, 0.03, 0.35)

    @staticmethod
    def particles():
        r = Rng(1421)
        out = Emitter()
        for _ in range(38):
            turn, push = around(r), r.range(40, 130)
            out.add(SPARK, (math.cos(turn) * 8, 8, math.sin(turn) * 8), (math.cos(turn) * push, r.range(70, 190), math.sin(turn) * push), r.range(0.35, 0.65), r.pick([1, 2, 2]), step=r.pick([5, 6, 7]))
        dust_ring(out, r, 12, 10, (40, 80), (0.3, 0.5), (3, 4))
        return out


# ---------------------------------------------------------------------------
# La sfinge nella partita
# ---------------------------------------------------------------------------

def facet(frame, points, step, ramp=MAIN, alpha=1.0):
    """Una faccia di pietra: un poligono convesso d'un tono solo."""
    for k in range(1, len(points) - 1):
        frame.tri(*points[0], *points[k], *points[k + 1], step, ramp, alpha)


def chip(frame, x, y, size, turn, ramp=MAIN, alpha=1.0):
    """Un pezzo d'arenaria: due facce, una in luce e una in ombra, col bordo scuro."""
    def at(angle, far):
        return x + math.cos(turn + angle) * size * far, y + math.sin(turn + angle) * size * far
    tip, low, back, high = at(0.0, 1.25), at(1.5, 0.62), at(3.0, 0.8), at(-1.4, 0.7)
    facet(frame, [at(0.0, 1.5), at(1.5, 0.86), at(3.0, 1.05), at(-1.4, 0.95)], 1, ramp, alpha)
    facet(frame, [tip, low, back], 4, ramp, alpha)
    facet(frame, [tip, back, high], 6, ramp, alpha)


class SandSplinter(Effect):
    """Scheggia d'arenaria: un cuneo di pietra cade di punta sul nemico, si pianta e va in pezzi in uno sbuffo di sabbia."""

    RADIUS = 0.8
    SIZE = (64, 84)
    ORIGIN = (32, 66)
    SECONDS = 0.44
    PREVIEW = "earth"
    FALL = 0.11

    def draw(self, frame):
        t = self.t
        u = t - self.FALL
        if u < 0.06:
            v = clamp01(t / self.FALL)
            y = -52 * (1.0 - v * v)
            x = 13 * (1.0 - v * v)
            for n, (wide, step) in enumerate(((8.0, 1), (6.2, 4), (3.0, 6))):
                shift = 0.0 if n < 2 else -1.6
                facet(frame, [(x + shift, y), (x - wide * 0.6 + shift + 3, y - 20), (x + 6 + shift, y - 27), (x + wide + 4 + shift, y - 18)], step)
            if v < 1.0:
                for n in range(3):
                    capsule(frame, x + 3 + 4 * n, y - 30 - 3 * n, x + 7 + 4 * n, y - 42 - 4 * n, 0.8, 6, MAIN, 0.8)
        if u >= 0.0:
            gone = clamp01((u - 0.12) / 0.2)
            out = ease_out(clamp01(u / 0.14))
            frame.ring(0, 0, 4 + 11 * out, 3.0 * (1.0 - gone) + 0.6, 5, MAIN, 1.0 - gone)
            for n, (turn, far, size) in enumerate(((-2.6, 13, 5.0), (-1.9, 17, 4.0), (-1.1, 16, 4.4), (-0.4, 13, 5.2))):
                x = math.cos(turn) * far * out
                y = math.sin(turn) * far * out * 1.1 + 46 * clamp01(u / 0.33) ** 2
                chip(frame, x, min(y, 1.0), size * (1.0 - 0.7 * gone), turn + 5 * u * (1 if n % 2 else -1))
            for n in range(6):
                turn = math.tau * n / 6 + 0.4
                frame.disc(math.cos(turn) * 13 * out, math.sin(turn) * 8 * out - 2 - 6 * out, 3.8 * (1.0 - gone), 5 if n % 2 else 4)


class SandSplinter3D:
    """La scheggia della sfinge: il cuneo in piedi, l'anello a terra, granelli che schizzano."""

    RADIUS = SandSplinter.RADIUS
    GROUND = "sand_splinter3d_ground"
    BODY = "sand_splinter3d_body"

    @staticmethod
    def particles():
        r = Rng(1501)
        out = Emitter()
        for _ in range(14):
            turn, push = around(r), r.range(40, 100)
            out.add(GRIT, (math.cos(turn) * 3, 4, math.sin(turn) * 3), (math.cos(turn) * push, r.range(50, 120), math.sin(turn) * push), r.range(0.25, 0.4), r.pick([1, 1, 2]), step=r.pick([4, 5, 6]), delay=SandSplinter.FALL)
        return out


def glyph_eye(frame, x, y, wide, lid, look, alpha=1.0):
    """L'occhio della sfinge inciso a terra: una mandorla, la pupilla che guarda in fuori, la coda del trucco. lid: quanto e' aperto."""
    tall = wide * 0.5 * lid
    for k in range(int(wide * 2) + 1):
        s = k / (wide * 2) * 2 - 1
        arc = tall * math.cos(s * math.pi * 0.5) * GROUND
        for side in (-1, 1):
            frame.put(x + s * wide, y + side * arc, 7, MAIN, alpha)
            frame.put(x + s * wide, y + side * arc + 1, 5, MAIN, alpha)
    if lid > 0.4:
        frame.disc(x + look[0] * wide * 0.28, y + look[1] * tall * 0.3, wide * 0.32, 7, MAIN, alpha, GROUND)


class Gatekeeper(Lasting):
    """Gatekeeper: la soglia: un cerchio inciso attorno al domatore, con gli occhi della guardiana che si aprono uno dopo l'altro e guardano in fuori."""

    RADIUS = 2.6
    SIZE = (112, 96)
    ORIGIN = (56, 48)
    LOOP = 1.2
    SECONDS = 1.9
    PREVIEW = "earth"
    EYES = 6

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU
        alpha = 1.0 - gone
        drawn = ease_out(clamp01(self.t / self.INTRO))
        # Il cerchio si incide, da due parti insieme: fuori grosso, dentro un filo.
        for size, thick, step in ((0.97, 2.6, 2), (0.95, 1.2, 6), (0.7, 0.9, 5)):
            frame.ring(0, 0, reach * size * (0.4 + 0.6 * drawn), thick, step, MAIN, alpha * drawn)
        # Tacche fra i due cerchi, come su una meridiana.
        marks = []
        for n in range(self.EYES * 4):
            if n % 4 == 0:
                continue
            a = math.tau * n / (self.EYES * 4)
            near, far = (0.8, 0.9) if n % 4 == 2 else (0.84, 0.9)
            marks.append((math.cos(a) * reach * near, math.sin(a) * reach * near, math.cos(a) * reach * far, math.sin(a) * reach * far, 5))
        if drawn > 0.7:
            ground_lines(frame, marks, MAIN, alpha)
        for n in range(self.EYES):
            a = math.tau * n / self.EYES
            # Un battito di ciglia che gira tutto attorno.
            wink = abs(((phase - n / self.EYES + 0.5) % 1.0) - 0.5)
            lid = clamp01((self.t - 0.1 - 0.03 * n) / 0.14) * (0.25 + 0.75 * clamp01(wink / 0.07)) * (1.0 - gone)
            glyph_eye(frame, math.cos(a) * reach * 0.83, math.sin(a) * reach * 0.83 * GROUND, 6.0, lid, (math.cos(a), math.sin(a)), alpha)


class Gatekeeper3D:
    """Gatekeeper: tutto inciso a terra; dal bordo salgono granelli di sabbia, a ogni giro."""

    RADIUS = Gatekeeper.RADIUS
    GROUND = "gatekeeper3d_ground"
    BODY = None
    REPEAT = Gatekeeper.LOOP

    @staticmethod
    def particles():
        r = Rng(1511)
        out = Emitter()
        reach = Gatekeeper.RADIUS * PPU
        for _ in range(16):
            turn = around(r)
            out.add(SPARK, (math.cos(turn) * reach * 0.96, 1, math.sin(turn) * reach * 0.96), (0, r.range(14, 34), 0), r.range(0.5, 0.9), r.pick([1, 1, 2]), step=r.pick([5, 6, 7]), delay=r.range(0.0, 1.1))
        return out


class Khamsin(Lasting):
    """Khamsin: il vento del deserto gira attorno al domatore: spire di sabbia alte come lui sul bordo, strisce basse che corrono a terra, e in mezzo la calma."""

    RADIUS = 4.4
    SIZE = (192, 168)
    ORIGIN = (96, 98)
    LOOP = 0.6
    SECONDS = 1.3
    PREVIEW = "water"

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU * (0.5 + 0.5 * ease_out(clamp01(self.t / self.INTRO)))
        alpha = clamp01(self.t / 0.12) * (1.0 - gone)
        turn = phase / 3.0
        # La sabbia che corre a terra: archi spezzati, ognuno alla sua distanza.
        air, sand = [], []
        for n in range(16):
            size = reach * (0.66 + 0.3 * ((n * 0.618) % 1.0))
            start = math.tau * (turn + n / 16.0)
            for k in range(5):
                a, b = start + 0.06 * k, start + 0.06 * (k + 1)
                (sand if n % 2 else air).append((math.cos(a) * size, math.sin(a) * size, math.cos(b) * size, math.sin(b) * size, 7 if n % 2 else 3 + k // 2))
        ground_lines(frame, air, MAIN, alpha)
        ground_lines(frame, sand, WARM, alpha)
        # Le spire in piedi: tre lingue di vento per giro, a due altezze.
        for level, late, wide in ((-5, 0.0, 0.98), (-17, 0.17, 0.92)):
            for n in range(3):
                coil(frame, level, reach * wide, reach * wide * GROUND * 0.98, 6.5, turn + late + n / 3.0, 0.24, alpha, ((1.0, 3), (0.7, 5), (0.34, 7)), 0.1)


class Khamsin3D:
    """Khamsin: le spire in piedi, le strisce a terra, e la sabbia che gira tutto attorno."""

    RADIUS = Khamsin.RADIUS
    GROUND = "khamsin3d_ground"
    BODY = "khamsin3d_body"
    REPEAT = Khamsin.LOOP

    @staticmethod
    def particles():
        r = Rng(1521)
        out = Emitter()
        reach = Khamsin.RADIUS * PPU
        for n in range(44):
            turn, far, push = around(r), r.range(0.78, 1.0), r.range(170, 260)
            out.add(GRIT if n % 3 == 0 else SPARK, (math.cos(turn) * reach * far, r.range(2, 26), math.sin(turn) * reach * far), (-math.sin(turn) * push, r.range(4, 26), math.cos(turn) * push), r.range(0.14, 0.26), r.pick([1, 1, 2]), WARM if n % 2 else MAIN, step=7 if n % 2 else r.pick([4, 5, 6]), delay=r.range(0.0, 0.55))
        return out


ONE_SHEETS = {"heat_flash": HeatFlash, "heat_flash3d_ground": part(HeatFlash, "ground"), "heat_flash3d_body": part(HeatFlash, "body"),
              "heatseeker": Heatseeker, "heatseeker3d_ground": part(Heatseeker, "ground"), "heatseeker3d_body": part(Heatseeker, "body"),
              "fire_lily": FireLily, "fire_lily3d_ground": part(FireLily, "ground"), "fire_lily3d_one": LilyOne,
              "coil_shot": CoilShot, "coil_shot3d_one": stood(CoilShot), "tide_cannon": TideCannon, "tide_cannon3d_one": stood(TideCannon),
              "tide_burst": TideBurst, "tide_burst3d_ground": part(TideBurst, "ground"), "tide_burst3d_body": part(TideBurst, "body"),
              "sand_splinter": SandSplinter, "sand_splinter3d_ground": part(SandSplinter, "ground"), "sand_splinter3d_body": part(SandSplinter, "body"),
              "gatekeeper": Gatekeeper, "gatekeeper3d_ground": part(Gatekeeper, "ground"),
              "khamsin": Khamsin, "khamsin3d_ground": part(Khamsin, "ground"), "khamsin3d_body": part(Khamsin, "body")}
ONE_VOLUMES = {"heat_flash3d": HeatFlash3D, "heatseeker3d": Heatseeker3D, "fire_lily3d": FireLily3D,
               "coil_shot3d": span_volume("CoilShot3D", CoilShot.__doc__, "coil_shot3d_one", CoilShot.RADIUS, 11, 3.0, coil_shot_bits, (0.8, 1.4, 0.0, 0.25)),
               "tide_cannon3d": span_volume("TideCannon3D", TideCannon.__doc__, "tide_cannon3d_one", TideCannon.RADIUS, 13, 14.0, tide_cannon_bits),
               "tide_burst3d": TideBurst3D, "sand_splinter3d": SandSplinter3D, "gatekeeper3d": Gatekeeper3D, "khamsin3d": Khamsin3D}
ONE_LINKS = {"signatures/heatseeker": "heatseeker", "signatures/fire_lily": "fire_lily", "signatures/coil_shot": "coil_shot", "signatures/tide_cannon": "tide_cannon",
             "signatures/gatekeeper": "gatekeeper", "signatures/khamsin": "khamsin"}
ONE_EXTRA_LIBRARY = ["heat_flash", "tide_burst", "sand_splinter"]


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


class CoilShotHit(Shot):
    """Coil Shot: la scarica infila tre bobine sempre più larghe, buca il petto del boss e gli resta addosso: archi che gli girano attorno."""

    PREVIEW = "lightning"
    BITE = 0.07
    SECONDS = 0.95
    BEATS = (0.16,)

    def draw(self, frame):
        t, u = self.t, self.after()
        aim, end = (0, CHEST), (64, CHEST - 34)
        beat = int(t * 30) // 2
        head = clamp01(t / self.BITE)
        left = 1.0 - clamp01((u - 0.04) / 0.26)
        turn = math.atan2(aim[1] - MUZZLE[1], aim[0] - MUZZLE[0])
        if left > 0.0:
            stream(frame, MUZZLE, end if u > 0.0 else aim, 9 * left + 1, 13 * left + 1, head + 0.01, 0.0, 0.0, ((1.0, 2), (0.7, 5), (0.36, 7)), alpha=min(1.0, left * 2))
            lightning(frame, 1430 + beat, *MUZZLE, *mix(MUZZLE, aim, head), 8.0, 7, 2.4, left)
        # Le bobine sulla strada.
        for n, v in enumerate((0.12, 0.36, 0.62)):
            lit = clamp01((t - 0.012 * n) / 0.03) * (1.0 - clamp01((t - 0.24 - 0.05 * n) / 0.2))
            if lit > 0.0:
                x, y = mix(MUZZLE, aim, v)
                wide = 1.0 + 0.25 * clamp01(t / 0.3)
                for thick, step in ((4.6, 3), (3.0, 5), (1.4, 7)):
                    oval(frame, x, y, (4.5 + 2.5 * n) * wide, (13 + 7 * n) * wide, thick, step, MAIN, lit)
        if u >= 0.0:
            fade = self.shown()
            burst_left = 1.0 - clamp01(u / 0.26)
            for k in range(8):
                spread = turn + (k - 3.5) * 0.24
                near, far = 12 + 40 * (1.0 - burst_left), 26 + 54 * (1.0 - burst_left)
                capsule(frame, near * math.cos(spread), CHEST + near * math.sin(spread), far * math.cos(spread), CHEST + far * math.sin(spread), 2.4 * burst_left, 7, MAIN, burst_left)
            # La carica che resta: archi attorno al corpo, da un punto all'altro.
            for n in range(4):
                w = u - 0.1 - 0.05 * n
                if w > 0.0:
                    state = np.random.RandomState(1440 + n + beat // 2 * 11)
                    y, wide = -18 - 23 * n + state.uniform(-4, 4), (30, 38, 36, 24)[n]
                    tilt, sag = state.uniform(-12, 12), 13
                    points = [(math.sin(a) * wide, y + tilt * math.sin(a) + sag * math.cos(a) + state.uniform(-3.5, 3.5)) for a in np.linspace(-1.75, 1.75, 9)]
                    bolt(frame, points, 7, 5, MAIN, fade, 1.9)
                    star(frame, *points[int(state.randint(2, 7))], 6, 7, MAIN, fade)
        pop(frame, 0, CHEST, u, 30, 50.0, 0.14)
        pop(frame, 0, CHEST + 14, u - 0.16, 22, 44.0, 0.14)
        frame.glow(0, CHEST, 60, 0.55 * self.shown())

    @staticmethod
    def particles():
        return join(spray(1461, 34, 4, 54, (50, 180), (-20, 170), 0.07, side=90, life=(0.15, 0.4)), spray(1462, 22, 0, 40, (40, 120), (-20, 130), 0.23, life=(0.15, 0.4)))


class TideCannonHit(Shot):
    """Tide Cannon: una palla d'acqua alta quasi quanto il boss gli finisce addosso, si schiaccia sul petto e lo avvolge in una corona che ricade a scroscio."""

    PREVIEW = "water"
    SIZE = (230, 170)
    ORIGIN = (115, 152)
    BITE = 0.2
    SECONDS = 1.35
    FADE = 0.3
    BEATS = (0.16, 0.32)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        aim = (-6, CHEST)
        if u < 0.0:
            v = clamp01(t / self.BITE)
            v = v * v * (0.4 + 0.6 * v)
            x, y = mix(MUZZLE, aim, v)
            size = 9 + 27 * v
            stream(frame, MUZZLE, (x, y), 8, size * 1.7, 1.0, max(0.0, v - 0.75), 0.0, ((1.0, 2), (0.8, 4), (0.5, 5)), 2.0, t * 60, 0.95)
            for grow, step, shift in ((1.0, 2, 0.0), (0.88, 4, 0.02), (0.66, 5, 0.14), (0.3, 7, 0.42)):
                frame.disc(x + size * shift, y - size * shift * 0.8, size * grow, step)
            oval(frame, x, y, size * 0.96, size * 0.96, 2.0, 7)
            for n in range(3):
                oval(frame, MUZZLE[0] + 6 + 9 * n, MUZZLE[1] - 5 * n, 4 + n, 14 + 3 * n, 2.4, 7 if n != 1 else 5, WARM, 1.0 - clamp01(t / 0.16))
            return
        # Lo schianto: la palla si apre in uno schizzo solo, largo più del boss; poi si svuota e ricade.
        out = ease_out(clamp01(u / 0.16))
        fall = clamp01((u - 0.2) / 0.42)
        if fall < 1.0:
            splash(frame, aim[0], CHEST + 26 * fall * fall, 38 + 50 * out + 8 * fall, 0.6, 10, 0.92 * fall, 40 * fall * fall, 0.86, 1.0 - 0.8 * clamp01((fall - 0.55) / 0.45))
        for n in range(16):
            turn = -math.pi * 0.5 + (n - 7.5) / 7.5 * 2.3 + 0.2 * math.sin(n * 4.1)
            far = (58 + 44 * abs(math.sin(n * 2.7))) * ease_out(clamp01(u / 0.3))
            if u > 0.06 and fall < 1.0:
                frame.disc(aim[0] + math.cos(turn) * far * 1.1, min(CHEST + math.sin(turn) * far + 110 * fall * fall, 6), 4.2 * (1.0 - 0.5 * fall), 4)
                frame.disc(aim[0] + math.cos(turn) * far * 1.1 - 0.8, min(CHEST + math.sin(turn) * far + 110 * fall * fall, 6) - 0.8, 2.4 * (1.0 - 0.5 * fall), 7)
        # L'acqua che ricade rimbalza in una corona attorno alle gambe.
        up = clamp01((u - 0.3) / 0.62)
        if 0.0 < up < 1.0:
            crown(frame, 0, 0, 44 + 26 * ease_out(up), 48 * math.sin(math.pi * up) ** 0.8, 2.0 + u, 13, 0.3, 1.0, 0.26)
        # Lo scroscio ai piedi.
        for n in range(3):
            w = (u - 0.26 - 0.12 * n) / 0.42
            if 0.0 < w < 1.0:
                oval(frame, 0, 2, 18 + 80 * ease_out(w), 4 + 11 * ease_out(w), 4.0 * (1.0 - w) + 0.8, 7 - 2 * (n % 2), MAIN, 1.0 - w)
        pop(frame, *aim, u, 36, 70.0, 0.16)
        frame.glow(0, CHEST, 80, 0.4 * alpha * (1.0 - fall))

    @staticmethod
    def particles():
        return join(spray(1471, 60, -4, 54, (60, 210), (10, 230), 0.2, steps=(5, 6, 7), size=(1, 2, 2), life=(0.4, 0.8)),
                    spray(1472, 34, 0, 60, (30, 120), (40, 170), 0.4, steps=(4, 6, 7), size=(1, 2), life=(0.4, 0.8)))


class KhamsinHit(Shot):
    """Khamsin: una tromba di sabbia si alza sotto il boss e lo ingoia: giri di vento sempre più larghi verso l'alto, coi granelli che gli frustano la faccia, poi si apre e lo lascia stordito."""

    PREVIEW = "water"
    SIZE = (230, 180)
    ORIGIN = (115, 160)
    BITE = 0.26
    SECONDS = 1.6
    FADE = 0.35
    BEATS = (0.3, 0.6)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        rise = ease_out(clamp01(t / self.BITE))
        out = clamp01((u - 0.72) / 0.5)
        bands = ((1.0, 3), (0.7, 5), (0.34, 7))
        levels = 7
        # Da sotto in su: ogni giro è più largo, e gira un po' più piano.
        for n in range(levels):
            v = n / (levels - 1)
            if v > rise + 0.05:
                continue
            y = 0 - 132 * v
            wide = (26 + 58 * v ** 1.2) * (1.0 + 0.5 * out) + 3 * math.sin(t * 9 + n * 1.7)
            lean = 8 * math.sin(t * 6 + n * 0.8) * v
            hold = frame.px
            frame.px = frame.px - lean
            turn = t * (2.4 - 0.7 * v) + n * 0.23
            for k in range(2):
                coil(frame, y, wide, wide * 0.26, 19 - 3 * v, turn + 0.5 * k, 0.47, alpha * (1.0 - out), bands, 0.1)
            frame.px = hold
        # Il velo di polvere dentro la tromba: a quadretti, si vede il boss.
        up = np.clip(-frame.py / 132.0, 0.0, 1.0)
        inside = (np.abs(frame.px) < (20 + 54 * up ** 1.2) * (1.0 + 0.5 * out)) & (frame.py < 2) & (frame.py > -132 * rise)
        streak = np.sin(frame.py * 0.42 + frame.px * 0.05 - t * 30 + 2.0 * np.sin(frame.px * 0.06 + t * 8))
        frame.fill(inside & (streak > 0.1), 3, MAIN, 0.42 * alpha * (1.0 - out))
        # La sabbia: strisce chiare che corrono sul davanti.
        for n in range(26):
            v = ((n * 0.618) % 1.0)
            if v > rise:
                continue
            a = (t * (2.1 - 0.5 * v) + n * 0.377) % 1.0
            x = math.cos(a * math.tau) * (24 + 60 * v) * (1.0 + 0.6 * out)
            if math.sin(a * math.tau) > -0.15:
                y = -132 * v + math.sin(a * math.tau) * 14
                long = 7 + 6 * ((n * 0.37) % 1.0)
                way = 1.0 if math.sin(a * math.tau) > 0 else -1.0
                capsule(frame, x + long * way, y, x - long * way, y + 1.5, 1.2, 7, WARM, alpha * (1.0 - out))
        for n in range(3):
            w = (u - 0.24 * n) / 0.45
            if 0.0 < w < 1.0:
                oval(frame, 0, 2, 26 + 70 * ease_out(w), 6 + 12 * ease_out(w), 3.4 * (1.0 - w) + 0.8, 6, MAIN, 1.0 - w)
        frame.glow(0, CHEST, 80, 0.3 * alpha * (1.0 - out))

    @staticmethod
    def particles():
        return join(spray(1531, 46, 0, 40, (60, 200), (20, 200), 0.3, kind=GRIT, steps=(4, 5, 6), life=(0.4, 0.8), size=(1, 2)),
                    spray(1532, 40, 0, 80, (60, 220), (-20, 140), 0.75, steps=(5, 6, 7), life=(0.3, 0.7), size=(1, 2)))


class StoneSnap(Shot):
    """Gatekeeper in difesa: due occhi si aprono davanti al boss, e la pietra gli sale addosso a lastre finché resta fermo a metà del colpo; poi si sbriciola."""

    PREVIEW = "earth"
    SIZE = (200, 180)
    ORIGIN = (100, 160)
    BITE = 0.24
    SECONDS = 1.35
    FADE = 0.2

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        state = np.random.RandomState(1541)
        broke = clamp01((u - 0.62) / 0.42)
        for row in range(6):
            for n in range(5):
                x = (n - 2) * 15.5 + (7 if row % 2 else -3) + state.uniform(-2.5, 2.5)
                y = -8 - 19 * row + state.uniform(-3, 3)
                late, wide, tilt = state.uniform(0, 0.05), state.uniform(8.5, 11.5), state.uniform(-0.3, 0.3)
                if abs(x) > (38, 36, 34, 33, 30, 19)[row]:
                    continue
                k = clamp01((t - 0.035 * row - late) / 0.07)
                if k <= 0.0:
                    continue
                grow = 0.4 + 0.6 * ease_out(k)
                bx = x * (1.0 + 1.3 * broke)
                by = min(y - 26 * math.sin(math.pi * min(broke * 0.7, 1.0)) * (0.4 + 0.1 * row) + 150 * broke ** 2, 4)
                size = wide * grow * (1.0 - 0.55 * broke)
                turn = tilt + 3.0 * broke * (1 if n % 2 else -1)
                def at(px, py):
                    return bx + (px * math.cos(turn) - py * math.sin(turn)) * size, by + (px * math.sin(turn) + py * math.cos(turn)) * size
                for shape, step in (((( -1.12, -0.7), (-0.4, -1.22), (0.95, -0.95), (1.15, 0.4), (0.3, 1.18), (-0.98, 0.8)), 1),
                                    (((-0.92, -0.55), (-0.32, -1.0), (0.76, -0.76), (0.94, 0.3), (0.24, 0.96), (-0.8, 0.62)), 3 + (row + n) % 2),
                                    (((-0.92, -0.55), (-0.32, -1.0), (0.76, -0.76), (-0.1, -0.1)), 6)):
                    facet(frame, [at(px, py) for px, py in shape], 7 if k < 0.6 else step, MAIN, 1.0 if broke < 0.8 else 1.0 - (broke - 0.8) / 0.2)
        # Gli occhi della guardiana, davanti a tutto, che si aprono e si chiudono.
        lid = clamp01(t / 0.1) * (1.0 - clamp01((t - 0.42) / 0.14))
        if lid > 0.02:
            for side in (-1, 1):
                x, y = side * 27, CHEST - 6
                for grow, step in ((1.0, 1), (0.84, 7)):
                    for k in range(45):
                        s = k / 44 * 2 - 1
                        tall = 11 * lid * grow * math.cos(s * math.pi * 0.5)
                        capsule(frame, x + s * 21 * grow, y - tall, x + s * 21 * grow, y + tall, 0.8, step)
                frame.disc(x, y, 7 * lid, 1)
                frame.disc(x - 2, y - 2, 2.2 * lid, 7)
                capsule(frame, x + side * 20, y, x + side * 32, y + 6, 1.8 * lid, 7)
                capsule(frame, x - side * 4, y + 9 * lid, x - side * 9, y + 23 * lid, 1.5 * lid, 7)
        pop(frame, 0, CHEST, u, 22, 60.0, 0.14)
        frame.glow(0, CHEST, 70, 0.3 * alpha)

    @staticmethod
    def particles():
        return join(spray(1551, 24, 0, 30, (30, 110), (40, 150), 0.24, kind=GRIT, steps=(4, 5, 6), life=(0.4, 0.7), size=(1, 2)),
                    spray(1552, 40, 0, 60, (40, 130), (10, 120), 0.9, kind=GRIT, steps=(3, 5, 6), life=(0.4, 0.7), size=(2, 3)))


ONE_HITS = {
    "signatures/heatseeker": ("heatseeker_hit", HeatseekerHit, "PUSH"),
    "signatures/fire_lily": ("fire_lily_hit", FireLilyHit, "SQUEEZE"),
    "signatures/coil_shot": ("coil_shot_hit", CoilShotHit, "SHOCK"),
    "signatures/tide_cannon": ("tide_cannon_hit", TideCannonHit, "PUSH"),
    "signatures/khamsin": ("khamsin_hit", KhamsinHit, "TWIST"),
}
ONE_MOMENTS = {"trigger_sheet": {"signatures/gatekeeper": ("stone_snap", StoneSnap, None)}}
