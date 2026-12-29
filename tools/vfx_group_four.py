"""I disegni del cavalluccio, del cervo, dello scoiattolo volante e del clamidosauro (tools/line_data.py), e di Hoist, per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, join, oval, pop, spray
from vfx_line_volumes import burst, cone_point, dust_ring, fan, part, stood
from vfx_lines import Effect, bolt, capsule, star, zigzag
from vfx_moves import Lasting, ground_lines, loop_times, span_volume
from vfx_volume import Emitter, around


# ---------------------------------------------------------------------------
# Pezzi
# ---------------------------------------------------------------------------

def stroke(frame, points, half, steps=((1.0, 1), (0.62, 4), (0.28, 6)), alpha=1.0, taper=0.0, ramp=MAIN):
    """Una linea spessa lungo i punti: bordo scuro, corpo, filo chiaro. taper = quanto si assottiglia verso la fine."""
    many = max(len(points) - 1, 1)
    for wide, step in steps:
        for k, ((x0, y0), (x1, y1)) in enumerate(zip(points, points[1:])):
            capsule(frame, x0, y0, x1, y1, max(half * (1.0 - taper * k / many) * wide, 0.45), step, ramp, alpha)


def antler(frame, x, y, size, side, grow=1.0, hot=0, alpha=1.0, turn=0.0):
    """Un corno di cervo: l'asta curva che sale in fuori e poi rientra, e quattro punte ricurve che salgono da lei. side = -1 o 1; grow = quanto è cresciuto; turn = quanto è girato tutto insieme."""
    c, s = math.cos(turn), math.sin(turn)

    def put(a, b):
        return x + (a * c - b * s) * size, y + (a * s + b * c) * size

    def shaft(u):
        return side * (0.62 * math.sin(u * 1.9) + 0.02), -(0.1 * u + 1.02 * u ** 1.25)

    beam = [put(*shaft(u * grow)) for u in np.linspace(0.0, 1.0, 13)]
    tines = []
    for u, tall, way in ((0.16, 0.3, -0.5), (0.4, 0.42, -0.35), (0.62, 0.38, -0.3), (0.8, 0.26, 0.55)):
        if grow <= u:
            continue
        k = clamp01((grow - u) / 0.2)
        ax, ay = shaft(u)
        tine = []
        for v in np.linspace(0.0, 1.0, 6):
            # Parte in fuori e si piega verso l'alto, come una punta vera.
            tine.append(put(ax + side * way * tall * k * math.sin(v * 1.6) * 0.8, ay - tall * k * v ** 1.4))
        tines.append(tine)
    base = max(size * 0.085, 1.1)
    for wide, step in ((1.0, 1), (0.62, 4 + hot), (0.28, min(6 + hot, 7))):
        for line, thick in [(beam, 1.0)] + [(tine, 0.72) for tine in tines]:
            many = len(line) - 1
            for n, ((x0, y0), (x1, y1)) in enumerate(zip(line, line[1:])):
                capsule(frame, x0, y0, x1, y1, max(base * thick * (1.0 - 0.6 * n / many) * wide, 0.45), step, MAIN, alpha)


def weed(frame, x, y, tall, sway, wide=2.0, alpha=1.0, hot=0, seed=0):
    """Un nastro d'alga: largo in basso e a punta in cima, ondeggia a esse; l'orlo ha una frangia corta."""
    points = []
    for k in range(14):
        u = k / 13
        points.append((x + math.sin(sway + u * 5.0 + seed) * tall * 0.2 * u ** 0.7, y - tall * u))
    for grow, step in ((1.0, 1), (0.66, 3 + hot), (0.2, 6)):
        for k, ((x0, y0), (x1, y1)) in enumerate(zip(points, points[1:])):
            u = k / 13
            half = wide * 1.7 * (0.55 + 1.1 * u * (1.0 - u) * 1.8) * (1.0 - u ** 3) * grow
            # L'orlo increspato: si stringe e si allarga lungo il nastro.
            capsule(frame, x0, y0, x1, y1, max(half * (1.0 + 0.22 * math.sin(k * 2.2 + seed)), 0.45), step, MAIN, alpha)


def swirl(frame, x, y, size, turn, sweep=4.4, half=1.6, alpha=1.0, squash=1.0, steps=((1.0, 3), (0.5, 6))):
    """Un ricciolo di vento: una spirale che si stringe."""
    points = []
    for k in range(16):
        u = k / 15
        a, r = turn + sweep * u, size * (1.0 - 0.78 * u)
        points.append((x + math.cos(a) * r, y + math.sin(a) * r * squash))
    stroke(frame, points, half, steps, alpha, 0.5)


def frill(frame, x, y, size, open_, alpha=1.0, hot=0, shake=0.0, facing=1.0, hollow=0.0):
    """Il collare che si spalanca: un ventaglio quasi tondo di stecche con la pelle in mezzo, l'orlo a denti. open_ = 0-1; hollow = quanta parte in mezzo resta vuota (lì c'è lui)."""
    if open_ <= 0.02:
        return
    ribs = 13
    spread = 2.35 * open_
    rim = []
    for k in range(ribs * 2 + 1):
        a = -math.pi / 2 + spread * (k / ribs - 1.0)
        r = size * (0.55 + 0.45 * open_) * (1.0 if k % 2 == 0 else 0.86) + shake * math.sin(k * 2.3)
        rim.append((x + math.cos(a) * r * facing, y + math.sin(a) * r))
    if hollow > 0.0:
        # Solo la fascia di fuori: due file di pelle fra le stecche, e in mezzo si vede il mostro.
        hole = [(x + (px - x) * hollow, y + (py - y) * hollow) for px, py in rim]
        for (a, b), (c, d) in zip(zip(rim, hole), zip(rim[1:], hole[1:])):
            frame.tri(*a, *b, *c, 3 + hot, MAIN, alpha * 0.7); frame.tri(*b, *c, *d, 2 + hot, MAIN, alpha * 0.7)
        for (px, py), (qx, qy) in list(zip(rim, hole))[::2]:
            capsule(frame, qx, qy, px, py, max(size * 0.022, 0.6), 5 + hot, MAIN, alpha)
        for (x0, y0), (x1, y1) in zip(rim, rim[1:]):
            capsule(frame, x0, y0, x1, y1, max(size * 0.034, 0.7), 6, MAIN, alpha)
        return
    for (x0, y0), (x1, y1) in zip(rim, rim[1:]):
        frame.tri(x, y, x0, y0, x1, y1, 2 + hot, MAIN, alpha)
    inner = [(x + (px - x) * 0.72, y + (py - y) * 0.72) for px, py in rim]
    for (x0, y0), (x1, y1) in zip(inner, inner[1:]):
        frame.tri(x, y, x0, y0, x1, y1, 3 + hot, MAIN, alpha)
    for px, py in rim[::2]:
        capsule(frame, x, y, px, py, max(size * 0.022, 0.6), 5 + hot, MAIN, alpha)
    for (x0, y0), (x1, y1) in zip(rim, rim[1:]):
        capsule(frame, x0, y0, x1, y1, max(size * 0.034, 0.7), 6, MAIN, alpha)


def dashes(frame, reach, count, step, alpha, turn=0.15):
    """Il bordo dell'area: un filo a trattini a terra."""
    lines = []
    for k in range(count):
        a, b = math.tau * (k + turn) / count, math.tau * (k + turn + 0.5) / count
        lines.append((math.cos(a) * reach, math.sin(a) * reach, math.cos(b) * reach, math.sin(b) * reach, step))
    ground_lines(frame, lines, MAIN, alpha)


# ---------------------------------------------------------------------------
# Il cavalluccio nella partita
# ---------------------------------------------------------------------------

class TwinSquirt(Effect):
    """Due schizzi: uno spruzzo piccolo e tondo arriva di lato, fa una corona di gocce e un anello a terra."""

    RADIUS = 0.7
    SIZE = (56, 56)
    ORIGIN = (28, 42)
    SECONDS = 0.36
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        u = clamp01((t - 0.05) / 0.26)
        gone = clamp01((t - 0.2) / 0.16)
        frame.ring(0, 0, 3 + 9 * ease_out(u), 2.2 * (1.0 - u) + 0.5, 5, MAIN, 1.0 - gone)
        if t < 0.09:
            k = t / 0.09
            stroke(frame, [(-22 + 20 * k, -26 + 14 * k), (-10 + 10 * k, -19 + 9 * k), (0, -10)], 3.0, ((1.0, 2), (0.6, 5), (0.3, 7)), 1.0)
        for n in range(6):
            a = -math.pi / 2 + (n - 2.5) * 0.48
            far = 13 * ease_out(u)
            x, y = math.cos(a) * far, -9 + math.sin(a) * far + 12 * u * u
            stroke(frame, [(math.cos(a) * far * 0.5, -9 + math.sin(a) * far * 0.5), (x, y)], 2.2 * (1.0 - 0.6 * u), ((1.0, 3), (0.5, 6)), 1.0 - gone)
            frame.disc(x, y, 1.9 * (1.0 - 0.5 * u), 6, MAIN, 1.0 - gone)
        if t < 0.14:
            frame.disc(0, -10, 6 * (1.0 - t / 0.14), 7)
        frame.glow(0, -9, 14, 0.3 * (1.0 - gone))


class TwinSquirt3D:
    """Due schizzi: la corona in piedi, l'anello a terra, gocce che saltano."""

    RADIUS = TwinSquirt.RADIUS
    GROUND = "twin_squirt3d_ground"
    BODY = "twin_squirt3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(3001), SPARK, 9, 9, (30, 90), (0.18, 0.4))
        return out


class SnoutShot(Effect):
    """Snout Shot: un getto sottile che si avvita: due fili d'acqua si intrecciano attorno a un'anima chiara, e in testa c'è un ricciolo come la coda del cavalluccio."""

    RADIUS = 13.0
    WIDTH = 0.75
    SIZE = (int(RADIUS * PPU) + 32, 48)
    ORIGIN = (12, 24)
    SECONDS = 0.46
    RUN = 0.16
    FLAT = True
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * clamp01(t / self.RUN)
        gone = clamp01((t - 0.24) / 0.22)
        tail = length * clamp01((t - 0.2) / 0.24) * 0.9
        if head - tail > 4:
            capsule(frame, tail, 0, head, 0, 3.0 * (1.0 - gone) + 0.6, 3, MAIN, 1.0 - 0.6 * gone)
            capsule(frame, tail, 0, head, 0, 1.7 * (1.0 - gone) + 0.4, 6, MAIN, 1.0 - 0.6 * gone)
            for side in (0.0, math.pi):
                points = []
                for x in np.arange(tail, head, 4.0):
                    points.append((x, math.sin(x * 0.16 - t * 34 + side) * (6.0 + 2.5 * gone)))
                if len(points) > 1:
                    stroke(frame, points, 1.7, ((1.0, 4), (0.5, 7)), 1.0 - gone)
        if t < self.RUN + 0.1:
            swirl(frame, head, 0, 9.5, math.pi - t * 14, 4.6, 2.4, 1.0, 1.0, ((1.0, 2), (0.66, 5), (0.32, 7)))
        frame.glow(head, 0, 14, 0.3 * (1.0 - gone))


def snout_shot_bits():
    r = Rng(3011)
    out = Emitter()
    for _ in range(40):
        x = r.range(6, SnoutShot.RADIUS * PPU)
        out.add(SPARK, (x, r.range(8, 16), r.range(-5, 5)), (r.range(10, 60), r.range(20, 80), r.range(-50, 50)), r.range(0.2, 0.45), r.pick([1, 1, 2]), step=r.pick([5, 6, 7]), delay=x / (SnoutShot.RADIUS * PPU) * SnoutShot.RUN)
    return out


GARDEN = [(math.tau * (n * 0.618 % 1.0), 0.22 + 0.6 * math.sqrt((n + 0.5) / 9), 0.75 + 0.45 * abs(math.sin(n * 2.3))) for n in range(9)]


class DriftingGarden(Lasting):
    """Drifting Garden: un ciuffo di alghe cresce dal terreno e ondeggia tutto insieme come sott'acqua; ogni tanto sale una bollicina."""

    RADIUS = 1.7
    SIZE = (76, 84)
    ORIGIN = (38, 56)
    LOOP = 1.2
    SECONDS = 1.8
    PREVIEW = "nature"

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU
        grow = ease_out(clamp01(self.t / self.INTRO))
        alpha = 1.0 - gone
        dashes(frame, reach, 12, 4, alpha * grow * 0.9)
        for turn, far, size in sorted(GARDEN, key=lambda p: math.sin(p[0]) * p[1]):
            x, y = math.cos(turn) * reach * far, math.sin(turn) * reach * far * GROUND
            weed(frame, x, y, 16 * size * grow, math.tau * phase + turn * 0.4, 1.6, alpha, 1 if far > 0.6 else 0, int(turn * 3))


class DriftingGarden3D:
    """Drifting Garden: le alghe in piedi, il bordo a terra, le bollicine."""

    RADIUS = DriftingGarden.RADIUS
    GROUND = "drifting_garden3d_ground"
    BODY = "drifting_garden3d_body"
    REPEAT = DriftingGarden.LOOP

    @staticmethod
    def particles():
        r = Rng(3021)
        out = Emitter()
        for n in range(9):
            turn, far = around(r), r.range(4, 24)
            out.add(DUST, (math.cos(turn) * far, r.range(2, 12), math.sin(turn) * far), (r.range(-4, 4), r.range(18, 34), 0), r.range(0.5, 0.8), r.pick([1, 2]), step=r.pick([6, 7]), delay=DriftingGarden.LOOP * n / 9)
        return out


# ---------------------------------------------------------------------------
# Il cervo nella partita
# ---------------------------------------------------------------------------

class MossTuft(Effect):
    """Ciuffo di muschio: una pallina di muschio batte e si apre in riccioli e foglioline."""

    RADIUS = 0.75
    SIZE = (58, 56)
    ORIGIN = (29, 40)
    SECONDS = 0.4
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        u = clamp01((t - 0.06) / 0.28)
        gone = clamp01((t - 0.24) / 0.16)
        size = 8 * (1.0 - 0.5 * u)
        for n in range(7):
            a = math.tau * n / 7 + 0.5
            far = 4 + 13 * ease_out(u)
            swirl(frame, math.cos(a) * far, -9 + math.sin(a) * far * 0.8 + 5 * u * u, 4.6 * (1.0 - 0.3 * u), a + 3 * u, 4.0, 1.7, 1.0 - gone, 1.0, ((1.0, 2), (0.5, 5)))
        for k, (px, py) in enumerate(((0, 0), (-4, 2), (4, 1), (1, -4), (-2, -3))):
            frame.disc(px, -9 + py, size * (0.62 if k else 0.9), 1, MAIN, 1.0 - clamp01(u * 1.6))
        for k, (px, py) in enumerate(((0, 0), (-4, 2), (4, 1), (1, -4), (-2, -3))):
            frame.disc(px, -9 + py, size * (0.45 if k else 0.7), 4 + k % 2, MAIN, 1.0 - clamp01(u * 1.6))
        if t < 0.1:
            star(frame, 0, -9, 11 * (1.0 - t / 0.1), 7)


class MossTuft3D:
    """Ciuffo di muschio: riccioli in piedi, pezzetti che cadono."""

    RADIUS = MossTuft.RADIUS
    GROUND = None
    BODY = "moss_tuft3d_body"

    @staticmethod
    def particles():
        r = Rng(3101)
        out = Emitter()
        burst(out, r, GRIT, 10, 9, (25, 80), (0.25, 0.5))
        return out


RAGS = [(math.tau * n / 11 + 0.3 * math.sin(n * 3.1), 0.5 + 0.42 * abs(math.sin(n * 1.7))) for n in range(11)]


class VelvetRub(Effect):
    """Velvet Rub: scuote le corna e il velluto si stacca a strisce arricciate, che volano in tondo; sotto corre una nuvola bassa di spore a palline."""

    RADIUS = 2.8
    SIZE = (116, 112)
    ORIGIN = (58, 66)
    SECONDS = 0.95
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        out = ease_out(clamp01(t / 0.45))
        gone = clamp01((t - 0.6) / 0.35)
        # Le spore: palline a grappoli sul bordo della nuvola, a terra.
        for n in range(20):
            a = math.tau * n / 20 + 0.1
            far = reach * (0.35 + 0.62 * out) * (1.0 - 0.1 * (n % 3))
            size = (3.6 - 0.8 * (n % 3)) * (1.0 - 0.5 * gone)
            frame.disc(math.cos(a) * far, math.sin(a) * far * GROUND, size, 3 + n % 2, MAIN, 0.95 * (1.0 - gone), GROUND)
            frame.disc(math.cos(a) * far - 0.8, math.sin(a) * far * GROUND - 0.8, size * 0.45, 6, MAIN, 1.0 - gone, GROUND)
        dashes(frame, reach, 16, 4, clamp01(t / 0.2) * (1.0 - gone))
        # Le strisce di velluto: si srotolano volando in fuori e ricadono.
        for n, (a, far) in enumerate(RAGS):
            u = clamp01((t - 0.03 * (n % 4)) / 0.55)
            if u <= 0.0:
                continue
            r = reach * far * ease_out(u)
            x, y = math.cos(a) * r, math.sin(a) * r * GROUND - 24 * (1.0 - u) - 22 * math.sin(math.pi * u)
            lean = a + 5 * u
            points = [(x + (k - 4) * 1.35 * math.cos(lean) - 0.13 * (k - 4) ** 2 * math.sin(lean), y + (k - 4) * 1.35 * math.sin(lean) + 0.13 * (k - 4) ** 2 * math.cos(lean)) for k in range(9)]
            stroke(frame, points, 2.0, ((1.0, 1), (0.66, 4), (0.26, 7)), 1.0 - gone, 0.4)


class VelvetRub3D:
    """Velvet Rub: le strisce in piedi, le spore a terra, polvere verde che sale."""

    RADIUS = VelvetRub.RADIUS
    GROUND = "velvet_rub3d_ground"
    BODY = "velvet_rub3d_body"

    @staticmethod
    def particles():
        r = Rng(3111)
        out = Emitter()
        dust_ring(out, r, 16, 14, (40, 90), (0.45, 0.8), (2, 4))
        burst(out, r, GRIT, 18, 26, (30, 100), (0.4, 0.8))
        return out


class SheddingBolt(Effect):
    """Shedding Bolt: un corno di luce cade storto, si pianta sul nemico e scoppia in fulmini, uno per punta."""

    RADIUS = 1.2
    SIZE = (76, 88)
    ORIGIN = (38, 70)
    SECONDS = 0.55
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t
        fall = clamp01(t / 0.09)
        gone = clamp01((t - 0.3) / 0.22)
        u = t - 0.09
        antler(frame, -3, 2 - 30 * (1.0 - fall ** 1.6), 26, 1, 1.0, 2 if u < 0.12 else 0, 1.0 - gone, 0.5 * (1.0 - fall) + 0.1)
        if u >= 0.0:
            k = clamp01(u / 0.25)
            frame.ring(0, 0, 4 + (self.RADIUS * PPU - 4) * ease_out(k), 2.4 * (1.0 - k) + 0.5, 6, MAIN, 1.0 - k)
            if u < 0.24:
                beat = int(t * 28)
                for n, (x, y) in enumerate(((-26, -22), (-14, -48), (22, -50), (30, -16))):
                    if (beat + n) % 3:
                        bolt(frame, zigzag(3121 + beat * 5 + n, 6, -18, x, y, 4.0, 4), 7, 5, MAIN, 1.0 - k * 0.5, 0.9)
            pop(frame, 4, -14, u, 16, 28.0, 0.12)


class SheddingBolt3D:
    """Shedding Bolt: il corno in piedi, l'anello a terra, scintille."""

    RADIUS = SheddingBolt.RADIUS
    GROUND = "shedding_bolt3d_ground"
    BODY = "shedding_bolt3d_body"
    LIGHT = (0.8, 2.6, 0.08, 0.3)

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(3131), SPARK, 16, 12, (60, 170), (0.15, 0.4), delay=0.09)
        return out


class Hoist(Effect):
    """Hoist: due corna spuntano da sotto e tirano su: la terra si apre a mezzaluna e tre frustate d'aria salgono dritte."""

    RADIUS = 2.0
    SIZE = (76, 72)
    ORIGIN = (38, 50)
    SECONDS = 0.6
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        up = ease_out(clamp01(t / 0.14))
        gone = clamp01((t - 0.3) / 0.28)
        lines = []
        for n in range(10):
            a = 0.2 + (math.pi - 0.4) * n / 9
            lines.append((math.cos(a) * 9, math.sin(a) * 9, math.cos(a) * (10 + 12 * up), math.sin(a) * (10 + 12 * up), 5 if n % 2 else 3))
        ground_lines(frame, lines, MAIN, 1.0 - gone)
        for side in (-1, 1):
            antler(frame, side * 4, 7 - 9 * up, 21, side, 0.35 + 0.65 * up, 1 if t < 0.16 else 0, 1.0 - gone)
        for n, x in enumerate((-11, 0, 11)):
            v = clamp01((t - 0.06 - 0.03 * abs(n - 1)) / 0.26)
            if 0.0 < v < 1.0:
                foot = -7 - 20 * v
                capsule(frame, x, foot, x, foot - 11 * (1.0 - v), 0.9 * (1.0 - v) + 0.5, 6, MAIN, 1.0 - v * 0.6)


class Hoist3D:
    """Hoist: corna e frustate in piedi, la terra smossa, zolle che saltano in alto."""

    RADIUS = Hoist.RADIUS
    GROUND = "hoist3d_ground"
    BODY = "hoist3d_body"

    @staticmethod
    def particles():
        r = Rng(3141)
        out = Emitter()
        dust_ring(out, r, 10, 10, (30, 70), (0.3, 0.55), (3, 4))
        for _ in range(12):
            turn, push = around(r), r.range(10, 45)
            out.add(GRIT, (math.cos(turn) * 8, 2, math.sin(turn) * 8), (math.cos(turn) * push, r.range(120, 230), math.sin(turn) * push), r.range(0.4, 0.7), r.pick([1, 2, 3]), step=r.pick([3, 4, 5]))
        return out


# ---------------------------------------------------------------------------
# Lo scoiattolo nella partita
# ---------------------------------------------------------------------------

class StaticSpark(Effect):
    """Scintilla: uno scatto secco: una scossa a gomito batte e lascia tre crocette che ballano."""

    RADIUS = 0.6
    SIZE = (48, 50)
    ORIGIN = (24, 38)
    SECONDS = 0.26
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t
        gone = clamp01((t - 0.12) / 0.14)
        beat = int(t * 34)
        if t < 0.13:
            bolt(frame, [(-16, -30), (-3, -20 + beat % 2 * 3), (-9, -15), (2, -8)], 7, 4, MAIN, 1.0, 1.4)
            star(frame, 1, -9, 12 * (1.0 - t / 0.13), 7)
        for n in range(4):
            a = math.tau * n / 4 + 0.6 + beat * 0.5
            far = 6 + 30 * t
            x, y = 1 + math.cos(a) * far, -9 + math.sin(a) * far
            capsule(frame, x - 2, y - 2, x + 2, y + 2, 0.7, 6, MAIN, 1.0 - gone)
            capsule(frame, x - 2, y + 2, x + 2, y - 2, 0.7, 6, MAIN, 1.0 - gone)
        frame.glow(1, -9, 13, 0.4 * (1.0 - gone))


class StaticSpark3D:
    """Scintilla: tutta in piedi, con quattro faville."""

    RADIUS = StaticSpark.RADIUS
    GROUND = None
    BODY = "static_spark3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(3201), SPARK, 6, 9, (50, 130), (0.1, 0.24))
        return out


class HairTrigger(Effect):
    """Hair Trigger: la scarica di pelo ritto: una palla di aghi chiari si apre di colpo sul nemico, e un arco corto salta giù a terra."""

    RADIUS = 0.9
    SIZE = (64, 70)
    ORIGIN = (32, 52)
    SECONDS = 0.42
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t
        out = ease_out(clamp01(t / 0.07))
        gone = clamp01((t - 0.16) / 0.24)
        for n in range(17):
            a = math.tau * n / 17 + 0.12
            near, far = 5 + 8 * gone, (13 + 9 * (n % 3)) * out * (1.0 - 0.3 * gone)
            if far > near:
                x0, y0, x1, y1 = math.cos(a) * near, -14 + math.sin(a) * near, math.cos(a) * far, -14 + math.sin(a) * far
                stroke(frame, [(x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2), (x1, y1)], 2.0, ((1.0, 2), (0.6, 5), (0.3, 7)), 1.0 - gone, 0.75)
        if t < 0.2:
            beat = int(t * 30)
            bolt(frame, zigzag(3211 + beat, 0, -14, 8 - 16 * (beat % 2), 0, 3.0, 3), 7, 5, MAIN, 1.0, 1.0)
        k = clamp01(t / 0.22)
        frame.ring(0, 0, 3 + 11 * ease_out(k), 2.0 * (1.0 - k) + 0.4, 5, MAIN, 1.0 - k)
        pop(frame, 0, -14, t, 15, 24.0, 0.1)


class HairTrigger3D:
    """Hair Trigger: gli aghi in piedi, il cerchietto a terra, faville svelte."""

    RADIUS = HairTrigger.RADIUS
    GROUND = "hair_trigger3d_ground"
    BODY = "hair_trigger3d_body"
    LIGHT = (0.7, 2.0, 0.0, 0.2)

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(3221), SPARK, 9, 14, (70, 180), (0.1, 0.28))
        return out


class UpdraftGlide(Effect):
    """Updraft Glide: due scie morbide, una per ala, si aprono dietro di lui e a ogni tratto si arricciano verso l'alto."""

    RADIUS = 11.0
    WIDTH = 2.2
    SIZE = (int(RADIUS * PPU) + 32, 64)
    ORIGIN = (12, 34)
    SECONDS = 0.95
    RUN = 0.6
    FLAT = True
    PREVIEW = "air"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * clamp01(t / self.RUN)
        gone = clamp01((t - 0.68) / 0.27)
        tail = max(0.0, head - 92)
        for side in (-1, 1):
            points = [(x, side * (4 + 9 * math.sin(math.pi * clamp01((x - tail) / max(head - tail, 1)) * 0.5)) + 1.5 * math.sin(x * 0.12 + t * 9)) for x in np.arange(tail, head, 5.0)]
            if len(points) > 1:
                stroke(frame, points, 1.8, ((1.0, 4), (0.5, 7)), 1.0 - gone)
        for n in range(5):
            x = length * (0.12 + 0.19 * n)
            u = (t - self.RUN * x / length) / 0.42
            if 0.0 < u < 1.0:
                side = 1 if n % 2 else -1
                swirl(frame, x, side * 10 - 10 * u, 5 + 6 * ease_out(u), 1.4 * side + 4 * u, 4.6 * side, 1.9 * (1.0 - 0.5 * u), 1.0 - u * u, 0.85)


def updraft_glide_bits():
    r = Rng(3231)
    out = Emitter()
    for _ in range(34):
        x = r.range(6, UpdraftGlide.RADIUS * PPU)
        out.add(DUST, (x, r.range(2, 8), r.range(-18, 18)), (r.range(0, 25), r.range(40, 90), r.range(-10, 10)), r.range(0.35, 0.65), r.pick([1, 2, 2]), step=r.pick([5, 6, 7]), delay=x / (UpdraftGlide.RADIUS * PPU) * UpdraftGlide.RUN)
    return out


# ---------------------------------------------------------------------------
# Il clamidosauro nella partita
# ---------------------------------------------------------------------------

class FrillGustOne(Effect):
    """Una folata del Soffio, rivolta a destra: una mezzaluna morbida con due fili dietro. Si ripete."""

    SIZE = (34, 34)
    ORIGIN = (24, 17)
    SECONDS = 0.1
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "air"

    def draw(self, frame):
        n = int(self.t * self.FPS + 0.5) % 2
        points = [(math.cos(a) * 12 - 8, math.sin(a) * 12) for a in np.linspace(-1.1, 1.1, 9)]
        stroke(frame, points, 2.2, ((1.0, 3), (0.6, 5), (0.3, 7)), 1.0)
        for side in (-1, 1):
            capsule(frame, -11 + 2 * n, side * 6, -4, side * 6, 0.45, 5)


class FrillGust(Effect):
    """Soffio, il foglio piatto: tre archi di vento corti e stretti."""

    FLAT = True
    RADIUS = 2.6
    ANGLE = 40.0
    SIZE = (60, 60)
    ORIGIN = (8, 30)
    SECONDS = 0.34
    PREVIEW = "air"

    def draw(self, frame):
        lines = []
        for wave in range(2):
            v = (self.t - 0.06 * wave) / 0.24
            if 0.0 < v < 1.0:
                r = self.RADIUS * PPU * ease_out(v)
                points = [(math.cos(a) * r, math.sin(a) * r) for a in np.linspace(-0.45, 0.45, 8)]
                lines += [(x0, y0, x1, y1, 6 if v < 0.5 else 4) for (x0, y0), (x1, y1) in zip(points, points[1:])]
        ground_lines(frame, lines, MAIN, 1.0 - clamp01((self.t - 0.24) / 0.1))


class FrillGust3D:
    """Soffio: due folate a ventaglio, a mezz'aria, con la loro ombra."""

    RADIUS = 2.6
    GROUND = None
    BODY = None
    FLIER = "frill_gust3d_one"
    FLIER_DRAG = 3.0
    FLIER_SHADOW = 5.0

    @staticmethod
    def fliers():
        r = Rng(3301)
        out = []
        for wave in range(2):
            out += fan(r, FrillGust3D.RADIUS * PPU, 40.0, 2 + wave, 0.26, FrillGust3D.FLIER_DRAG, (9, 12), delay=(0.06 * wave, 0.06 * wave), far=(0.9, 1.0), size=(0.7, 0.85))
        return out

    @staticmethod
    def particles():
        r = Rng(3302)
        out = Emitter()
        for _ in range(5):
            dx, dz, away = cone_point(r, 40.0, 40, 0.3, 0.9)
            out.add(DUST, (dx * away, r.range(2, 8), dz * away), (dx * 60, r.range(10, 25), dz * 60), r.range(0.2, 0.35), r.pick([1, 2]), step=r.pick([5, 6]))
        return out


class FrillFace(Effect):
    """Il collare che si spalanca attorno a lui: resta un attimo aperto e trema, poi si richiude."""

    SIZE = (96, 88)
    ORIGIN = (48, 62)
    SECONDS = 0.6
    RADIUS = 5.5
    PREVIEW = "air"

    def draw(self, frame):
        t = self.t
        open_ = ease_out(clamp01(t / 0.08)) * (1.0 - clamp01((t - 0.42) / 0.16))
        frill(frame, 0, -21, 28, open_, 1.0, 1 if t < 0.14 else 0, 1.4 * math.sin(t * 60) if t < 0.35 else 0.0, 1.0, 0.62)


class FrillFrightFlat(Effect):
    """Frill Fright, il foglio piatto: onde larghe di vento a denti tondi."""

    FLAT = True
    RADIUS = 5.5
    ANGLE = 100.0
    SIZE = (112, 176)
    ORIGIN = (12, 88)
    SECONDS = 0.6
    PREVIEW = "air"

    def draw(self, frame):
        lines = []
        for wave in range(3):
            v = (self.t - 0.06 - 0.09 * wave) / 0.36
            if 0.0 < v < 1.0:
                r = self.RADIUS * PPU * ease_out(v)
                points = [(math.cos(a) * (r + 3 * math.sin(k * 1.6)), math.sin(a) * (r + 3 * math.sin(k * 1.6))) for k, a in enumerate(np.linspace(-0.87, 0.87, 19))]
                lines += [(x0, y0, x1, y1, 6 if v < 0.5 else 4) for (x0, y0), (x1, y1) in zip(points, points[1:])]
        ground_lines(frame, lines, MAIN, 1.0 - clamp01((self.t - 0.45) / 0.15))


class FrillFright3D:
    """Frill Fright: il collare si apre dove sta lui, e tre onde di folate partono a ventaglio largo."""

    RADIUS = 5.5
    GROUND = None
    BODY = "frill_fright3d_face"
    BEHIND = True
    SPOTS = [(0.0, 0.0, 0.8, 0.0, 0.0)]
    FLIER = "frill_gust3d_one"
    FLIER_DRAG = 2.8
    FLIER_SHADOW = 7.0

    @staticmethod
    def fliers():
        r = Rng(3311)
        out = []
        for wave in range(3):
            late = 0.06 + wave * 0.09
            out += fan(r, FrillFright3D.RADIUS * PPU, 100.0, 5, 0.42, FrillFright3D.FLIER_DRAG, (11, 15), delay=(late, late), far=(0.94, 1.0), size=(1.1, 1.3))
        return out

    @staticmethod
    def particles():
        r = Rng(3312)
        out = Emitter()
        reach = FrillFright3D.RADIUS * PPU
        for _ in range(22):
            dx, dz, away = cone_point(r, 100.0, reach, 0.2, 0.9)
            out.add(DUST, (dx * away, r.range(1, 8), dz * away), (dx * 90, r.range(14, 40), dz * 90), r.range(0.3, 0.55), r.range(1.5, 3), step=r.pick([4, 5, 6]), delay=0.06 + away / reach * 0.25)
        return out


class CoronaDash(Lasting):
    """Corona Dash: un anello di fuoco attorno al domatore: fiammelle basse tutto in giro, e una testa di fuoco che corre lungo il cerchio e le riaccende. In mezzo niente."""

    RADIUS = 2.9
    SIZE = (132, 132)
    ORIGIN = (66, 76)
    LOOP = 0.8
    SECONDS = 1.5
    PREVIEW = "fire"
    TONGUES = 24

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        grow = ease_out(clamp01(self.t / self.INTRO))
        alpha = 1.0 - gone
        reach = self.RADIUS * PPU * 0.86
        # Due cerchi bruciati a terra: il limite di dentro e quello di fuori.
        for far, step in ((0.76, 2), (1.14, 3)):
            lines = []
            for k in range(36):
                a, b = math.tau * k / 36, math.tau * (k + 0.8) / 36
                if k / 36 <= grow:
                    lines.append((math.cos(a) * reach * far, math.sin(a) * reach * far, math.cos(b) * reach * far, math.sin(b) * reach * far, step))
            ground_lines(frame, lines, MAIN, alpha)
        spots = sorted(range(self.TONGUES), key=lambda n: math.sin(math.tau * n / self.TONGUES))
        for n in spots:
            share = n / self.TONGUES
            if share > grow:
                continue
            behind = (phase - share) % 1.0
            size = (1.7 + 2.2 * (1.0 - behind)) * (1.0 - gone)
            a = math.tau * share
            flame(frame, math.cos(a) * reach, math.sin(a) * reach * GROUND, size, phase * 2 + share * 3, 0.95)
        a = math.tau * phase
        frame.glow(math.cos(a) * reach, math.sin(a) * reach * GROUND - 6, 14, 0.4 * alpha)


class CoronaDash3D:
    """Corona Dash: le fiamme in piedi, i cerchi a terra, brace che gira."""

    RADIUS = CoronaDash.RADIUS
    GROUND = "corona_dash3d_ground"
    BODY = "corona_dash3d_body"
    REPEAT = CoronaDash.LOOP
    LIGHT = (0.7, 3.6, 0.2, 0.9)

    @staticmethod
    def particles():
        r = Rng(3321)
        out = Emitter()
        reach = CoronaDash.RADIUS * PPU * 0.86
        for n in range(30):
            a = math.tau * n / 30
            out.add(EMBER, (math.cos(a) * reach, r.range(4, 14), math.sin(a) * reach), (-math.sin(a) * 60, r.range(24, 60), math.cos(a) * 60), r.range(0.25, 0.5), 1, step=r.pick([5, 6, 7]), delay=CoronaDash.LOOP * n / 30)
        return out


# ---------------------------------------------------------------------------
# Nel duello, addosso al boss
# ---------------------------------------------------------------------------

class SnoutShotHit(Hit):
    """Snout Shot: due getti avvitati arrivano da sinistra uno sopra l'altro: il primo scoppia sul petto, il secondo si avvolge alla zampa e la inzuppa."""

    PREVIEW = "water"
    SIZE = (270, 200)
    ORIGIN = (165, 180)
    BITE = 0.16
    SECONDS = 1.1
    FADE = 0.25
    BEATS = (0.2,)

    def jet(self, frame, u, y0, x1, y1, wide, alpha):
        run = clamp01((u + self.BITE) / self.BITE)
        left = 1.0 - clamp01((u - 0.18) / 0.2)
        if run <= 0.0 or left <= 0.0:
            return
        def at(k):
            return -158 + (x1 + 158) * k, y0 + (y1 - y0) * k - 16 * math.sin(math.pi * k)
        core = [at(k) for k in np.linspace((1.0 - left) * 0.9, run, 16)]
        stroke(frame, core, wide * left + 0.6, ((1.0, 2), (0.66, 4), (0.32, 7)), alpha)
        for side in (0.0, math.pi):
            strand = []
            for k in np.linspace((1.0 - left) * 0.9, run, 40):
                x, y = at(k)
                strand.append((x, y + math.sin(k * 26 - self.t * 30 + side) * wide * 1.9))
            stroke(frame, strand, wide * 0.42, ((1.0, 5), (0.5, 7)), alpha * left)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        self.jet(frame, u, CHEST - 6, 0, CHEST, 7.0, alpha)
        self.jet(frame, u - 0.2, -34, -14, -16, 6.0, alpha)
        # Lo scoppio sul petto: una corona di lingue d'acqua che ricade.
        v = clamp01(u / 0.45)
        if 0.0 < v < 1.0:
            for n in range(9):
                a = -math.pi * (0.02 + 0.96 * n / 8)
                far = 54 * ease_out(v)
                x, y = math.cos(a) * far, CHEST + math.sin(a) * far * 0.85 + 46 * v * v
                stroke(frame, [(math.cos(a) * far * 0.45, CHEST + math.sin(a) * far * 0.4), (x * 0.8, y - 6 * (1 - v)), (x, y)], 5.5 * (1.0 - 0.7 * v), ((1.0, 2), (0.6, 5), (0.28, 7)), alpha * (1.0 - v * v))
        # Il secondo si avvolge alla zampa: tre giri che scivolano giù.
        w = u - 0.2
        if w > 0.0:
            slide = clamp01((w - 0.25) / 0.45)
            for n in range(3):
                y = -30 + 11 * n + 16 * slide
                oval(frame, -14, min(y, 2), (27 - 3 * n) * ease_out(clamp01(w / 0.12)), 6.5, 3.8 * (1.0 - 0.5 * slide), 3, MAIN, alpha * (1.0 - slide * 0.7))
                oval(frame, -14, min(y, 2) - 1, (27 - 3 * n) * ease_out(clamp01(w / 0.12)), 6.5, 1.5, 6, MAIN, alpha * (1.0 - slide * 0.7))
            oval(frame, -10, 3, 24 + 34 * ease_out(clamp01(w / 0.6)), 5 + 5 * clamp01(w / 0.6), 2.6 * (1.0 - slide) + 0.8, 5, MAIN, alpha)
        pop(frame, 0, CHEST, u, 28, 60.0, 0.13)
        pop(frame, -14, -18, w, 22, 46.0, 0.12)

    @staticmethod
    def particles():
        return join(spray(3401, 30, 0, 66, (40, 170), (10, 150), 0.17, kind=SPARK, steps=(5, 6, 7), life=(0.3, 0.7), size=(1, 2, 2)),
                    spray(3402, 22, -14, 16, (40, 140), (20, 120), 0.37, kind=SPARK, steps=(5, 6, 7), life=(0.3, 0.6), size=(1, 2)))


class DriftingGardenHit(Hit):
    """Drifting Garden: due ciuffi d'alghe altissime gli crescono ai lati, ondeggiano, poi si chiudono e gli si avvolgono alle zampe a spirale."""

    PREVIEW = "nature"
    SIZE = (240, 190)
    ORIGIN = (120, 172)
    BITE = 0.28
    SECONDS = 1.7
    FADE = 0.35
    BEATS = (0.3,)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        grow = ease_out(clamp01(t / self.BITE))
        shut = ease_out(clamp01(u / 0.3))
        for n in range(5):
            v = n / 4
            oval(frame, 0, 3, (84 - 9 * n) * grow, (15 - 2 * n) * grow, 2.2, 3 + n % 2, MAIN, alpha * 0.8)
        for side in (-1, 1):
            for n in range(6):
                foot = side * (76 - 9 * n) * (1.0 - 0.12 * shut)
                tall = (118 - 20 * abs(n - 2)) * grow
                points = []
                for k in range(14):
                    v = k / 13
                    lean = -side * shut * (52 + 7 * n) * v ** 1.5
                    points.append((foot + lean + math.sin(t * 5 + v * 5 + n * 1.3) * 9 * v, 3 - tall * (v - 0.35 * shut * v * v)))
                for wide, step in ((1.0, 1), (0.7, 3 + n % 2), (0.22, 6)):
                    for k, ((x0, y0), (x1, y1)) in enumerate(zip(points, points[1:])):
                        v = k / 13
                        # Il nastro: stretto al piede, largo a metà, a punta in cima, con l'orlo increspato.
                        half = 7.4 * (0.5 + 2.2 * v * (1.0 - v)) * (1.0 - v ** 4) * (1.0 + 0.2 * math.sin(k * 2.4 + n))
                        capsule(frame, x0, y0, x1, y1, max(half * wide, 0.6), step, MAIN, alpha)
        # Le spire attorno alle zampe, davanti.
        for n in range(4):
            w = clamp01((u - 0.12 - 0.07 * n) / 0.2)
            if w > 0.0:
                y = -4 - 15 * n
                rx = 52 - 5 * n - 5 * math.sin(math.pi * clamp01((u - 0.3) / 0.2))
                points = [(math.cos(a) * rx, y + math.sin(a) * 9 - 5 * a / math.pi) for a in np.linspace(0.0, math.pi * w, 18)]
                stroke(frame, points, 5.0, ((1.0, 1), (0.66, 4), (0.26, 7)), alpha)
        pop(frame, 0, -34, u - 0.3, 24, 60.0, 0.12)

    @staticmethod
    def particles():
        return join(spray(3411, 18, -60, 60, (10, 50), (20, 70), 0.3, kind=DUST, steps=(5, 6, 7), life=(0.6, 1.0), size=(2, 3)),
                    spray(3412, 18, 60, 60, (10, 50), (20, 70), 0.45, kind=DUST, steps=(5, 6, 7), life=(0.6, 1.0), size=(2, 3)))


class VelvetRubHit(Hit):
    """Velvet Rub: strisce di velluto e una nuvola di spore gli arrivano in faccia: le strisce gli si appiccicano addosso penzoloni, le spore gli si gonfiano attorno alla testa."""

    PREVIEW = "nature"
    SIZE = (250, 220)
    ORIGIN = (140, 200)
    BITE = 0.24
    SECONDS = 1.5
    FADE = 0.35

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        top = CHEST - 16
        swell = ease_out(clamp01((u + 0.05) / 0.3))
        # Le spore: grappoli di palline che girano piano attorno alla testa.
        if swell > 0.0:
            for n in sorted(range(18), key=lambda k: math.sin(math.tau * k / 18 + t * 1.6)):
                a = math.tau * n / 18 + t * 1.6
                far = (32 + 13 * (n % 3)) * swell
                x, y = math.cos(a) * far * 1.35, top + math.sin(a) * far * 0.62
                size = (9.0 - 1.9 * (n % 3)) * swell * (1.0 - 0.25 * clamp01((u - 0.8) / 0.4))
                frame.disc(x, y, size, 1, MAIN, alpha)
                frame.disc(x, y, size - 1.6, 3 + n % 2, MAIN, alpha)
                frame.disc(x - size * 0.3, y - size * 0.3, size * 0.42, 6, MAIN, alpha)
        # Le strisce: arrivano da sinistra a riccioli, poi restano appese e dondolano.
        for n in range(7):
            come = ease_out(clamp01((t - 0.02 * n) / self.BITE))
            hang = clamp01((u - 0.02 * n) / 0.25)
            x1, y1 = -36 + 12 * n, top + 2 + 11 * ((n * 2) % 3)
            x, y = -130 + (x1 + 130) * come, y1 - 26 * math.sin(math.pi * come)
            long = 42 + 9 * (n % 3)
            points = []
            for k in range(11):
                v = k / 10
                flat = (x - long * v, y + 6 * math.sin(v * 9 - t * 20))
                drop = (x + 5 * math.sin(v * 5 + t * 4 + n) * v, y + long * v)
                points.append((flat[0] + (drop[0] - flat[0]) * hang, flat[1] + (drop[1] - flat[1]) * hang))
            stroke(frame, points, 7.0, ((1.0, 1), (0.7, 4), (0.26, 7)), alpha, 0.45)
        pop(frame, 0, top + 16, u, 26, 60.0, 0.13)

    @staticmethod
    def particles():
        return join(spray(3421, 34, 0, 86, (30, 130), (0, 90), 0.25, kind=GRIT, steps=(4, 5, 6), life=(0.5, 1.0), size=(1, 2)),
                    spray(3422, 16, 0, 86, (20, 70), (10, 50), 0.4, kind=DUST, steps=(4, 5), life=(0.6, 1.0), size=(3, 5)))


class SheddingBoltHit(Hit):
    """Shedding Bolt: due corna enormi di luce gli cadono ai lati e si piantano; poi ogni punta spara un fulmine, uno dopo l'altro, tutti sul petto."""

    PREVIEW = "lightning"
    SIZE = (250, 230)
    ORIGIN = (125, 212)
    BITE = 0.18
    SECONDS = 1.3
    FADE = 0.25
    BEATS = (0.14, 0.28, 0.42)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        fall = clamp01(t / (self.BITE - 0.04))
        drop = -110 * (1.0 - fall ** 1.7)
        for side in (-1, 1):
            lit = 2 if u < 0.5 and int(t * 24) % 2 else 1
            antler(frame, side * 52, 4 + drop, 118, side, 1.0, lit if u < 0.5 else 0, alpha, side * (0.05 - 0.6 * (1.0 - fall)))
        if u > -0.04:
            for side in (-1, 1):
                w = clamp01((u + 0.04) / 0.3)
                oval(frame, side * 52, 4, 10 + 26 * ease_out(w), 3 + 6 * ease_out(w), 3.2 * (1.0 - w) + 0.6, 6, MAIN, 1.0 - w)
        tips = ((-112, -116), (112, -116), (-92, -134), (92, -134), (-86, -98), (86, -98), (-62, -54), (62, -54))
        beat = int(t * 30)
        for n, (x, y) in enumerate(tips):
            w = u - 0.14 * (n // 2)
            if 0.0 <= w < 0.2:
                bolt(frame, zigzag(3431 + beat * 3 + n, x, y, 0, CHEST, 11.0, 7), 7, 4, MAIN, alpha * (1.0 - w / 0.25), 2.8)
        for late in (0.0,) + self.BEATS:
            pop(frame, 0, CHEST, u - late, 32, 74.0, 0.12)

    @staticmethod
    def particles():
        return join(spray(3441, 20, -58, 4, (30, 120), (30, 130), 0.16, kind=GRIT, steps=(3, 4), life=(0.3, 0.6), size=(2, 3)),
                    spray(3442, 20, 58, 4, (30, 120), (30, 130), 0.16, kind=GRIT, steps=(3, 4), life=(0.3, 0.6), size=(2, 3)),
                    spray(3443, 44, 0, 66, (60, 220), (10, 180), 0.34, kind=SPARK, steps=(5, 6, 7), life=(0.2, 0.55), size=(1, 2)))


class HoistHit(Hit):
    """Hoist: due corna grosse gli entrano da sotto, si incastrano ai fianchi e lo tirano su di peso: la terra si alza con lui e poi ricade."""

    PREVIEW = "plain"
    SIZE = (240, 210)
    ORIGIN = (120, 184)
    BITE = 0.18
    SECONDS = 1.25
    FADE = 0.28

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        up = ease_out(clamp01(t / self.BITE))
        lift = math.sin(math.pi * clamp01(u / 0.7)) * 26
        # Le lastre di terra che si alzano.
        for n in range(8):
            x = -78 + 22 * n
            w = clamp01((t - 0.02 * abs(n - 3.5)) / 0.3)
            y = 4 - (26 + 9 * (n % 3)) * math.sin(math.pi * w * 0.9)
            fade = alpha * (1.0 - clamp01((t - 0.55) / 0.3))
            tall, lean = 17 + 7 * (n * 5 % 3), (n - 3.5) * (1.5 + 2.5 * w)
            for grow, step in ((1.0, 1), (0.74, 3 + n % 2)):
                left, right = (x - 13 * grow, y + 7 * grow), (x + 13 * grow, y + 5 * grow)
                peak, notch = (x + lean - 5 * grow, y - tall * grow), (x + lean + 6 * grow, y - tall * 0.8 * grow)
                frame.tri(*left, *peak, *right, step, MAIN, fade)
                frame.tri(*peak, *notch, *right, step, MAIN, fade)
        for side in (-1, 1):
            antler(frame, side * 18, 34 - 44 * up - lift, 100, side, 0.4 + 0.6 * up, 1 if u < 0.12 else 0, alpha, -side * 0.12)
        # Le frustate d'aria verso l'alto.
        for n, x in enumerate((-62, -34, 34, 62)):
            w = clamp01((u - 0.03 * n) / 0.4)
            if 0.0 < w < 1.0:
                foot = -20 - 110 * ease_out(w)
                capsule(frame, x, foot, x, foot - 40 * (1.0 - w), 3.4 * (1.0 - w) + 0.6, 6, MAIN, alpha * (1.0 - w * 0.5))
        w = clamp01(u / 0.5)
        if 0.0 < w < 1.0:
            oval(frame, 0, 4, 40 + 60 * ease_out(w), 8 + 11 * ease_out(w), 4.4 * (1.0 - w) + 0.7, 5, MAIN, 1.0 - w)
        pop(frame, 0, -40, u, 32, 66.0, 0.14)

    @staticmethod
    def particles():
        return join(spray(3451, 34, 0, 6, (30, 130), (90, 260), 0.14, kind=GRIT, steps=(3, 4, 5), life=(0.5, 1.0), size=(2, 3)),
                    spray(3452, 16, 0, 4, (60, 170), (10, 60), 0.16, kind=SMOKE, steps=(2, 3), life=(0.5, 0.9), size=(4, 6)))


class HairTriggerHit(Hit):
    """Hair Trigger: una palla di pelo ritto gli si appoggia al petto e scarica: aghi di luce lunghi in ogni direzione, archi che gli corrono addosso, poi il fumo dalle punte."""

    PREVIEW = "lightning"
    SIZE = (240, 210)
    ORIGIN = (120, 184)
    BITE = 0.14
    SECONDS = 1.0
    FADE = 0.25
    BEATS = (0.1, 0.2)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        puff = clamp01(t / self.BITE)
        out = ease_out(clamp01(u / 0.09))
        gone = clamp01((u - 0.3) / 0.35)
        x = -34 * (1.0 - puff)
        for n in range(30):
            a = math.tau * n / 30 + 0.07 * math.sin(n * 5)
            long = 20 + 6 * (n % 3) + (44 + 26 * ((n * 7) % 4) / 3) * out * (1.0 - 0.5 * gone)
            near = 9 + 26 * gone
            jag = 3 * math.sin(n * 3 + int(t * 30) * 2)
            points = [(x + math.cos(a) * near, CHEST + math.sin(a) * near), (x + math.cos(a) * long * 0.6 - math.sin(a) * jag, CHEST + math.sin(a) * long * 0.6 + math.cos(a) * jag), (x + math.cos(a) * long, CHEST + math.sin(a) * long)]
            stroke(frame, points, 4.4, ((1.0, 2), (0.62, 5), (0.3, 7)), alpha * (1.0 - gone * 0.8), 0.7)
        if u < 0.0:
            frame.disc(x, CHEST, 13, 3)
            frame.disc(x - 2, CHEST - 2, 9, 5)
        beat = int(t * 30)
        for n, (x1, y1) in enumerate(((-54, -8), (58, -14), (-46, -138), (50, -132), (6, 2))):
            if 0.0 <= u < 0.42 and (beat + n) % 3:
                bolt(frame, zigzag(3461 + beat * 7 + n, 0, CHEST, x1, y1, 9.0, 6), 7, 4, MAIN, alpha, 2.0)
        for late in (0.0,) + self.BEATS:
            pop(frame, 0, CHEST, u - late, 36 - 60 * late, 80.0, 0.11)

    @staticmethod
    def particles():
        return join(spray(3471, 60, 0, 66, (80, 260), (0, 200), 0.15, kind=SPARK, steps=(5, 6, 7), life=(0.15, 0.45), size=(1, 2)),
                    spray(3472, 12, 0, 80, (10, 50), (20, 60), 0.5, kind=SMOKE, steps=(2, 3), life=(0.4, 0.7), size=(3, 5)))


class UpdraftGlideHit(Hit):
    """Updraft Glide: due scie gli passano sopra la testa da sinistra a destra, dietro le ali, e sotto di loro il vento sale a riccioli che gli girano attorno alla faccia."""

    PREVIEW = "air"
    SIZE = (280, 230)
    ORIGIN = (140, 204)
    BITE = 0.3
    SECONDS = 1.45
    FADE = 0.3

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        run = clamp01(t / 0.62)
        x = -128 + 256 * run
        y = -168 + 34 * math.cos(run * math.pi * 2) * 0.4
        # Le scie dietro le ali.
        for side in (-1, 1):
            tail = max(-128.0, x - 120)
            points = [(px, y + 6 + side * 7 + 4 * math.sin(px * 0.07 + t * 8)) for px in np.arange(tail, x, 8.0)]
            if len(points) > 1:
                stroke(frame, points, 2.6, ((1.0, 4), (0.5, 7)), alpha * (1.0 - clamp01((t - 0.6) / 0.3)))
        # I riccioli che salgono.
        for n in range(7):
            w = (u + 0.12 - 0.07 * n) / 0.7
            if 0.0 < w < 1.0:
                side = 1 if n % 2 else -1
                px = side * (62 - 9 * n) * (1.0 - 0.35 * w)
                swirl(frame, px, -10 - 92 * ease_out(w), 17 + 13 * w, 1.2 * side + 6 * w, 4.8 * side, 5.0 * (1.0 - 0.5 * w), alpha * (1.0 - w * w), 0.85, ((1.0, 2), (0.66, 4), (0.32, 7)))
        # Attorno alla testa, tre giri storti.
        spin = clamp01(u / 0.2) * (1.0 - clamp01((u - 0.75) / 0.3))
        for n in range(3):
            a = t * 9 + n * 2.1
            points = [(math.cos(a + k * 0.16) * (50 + 5 * n), CHEST - 22 + 11 * n + math.sin(a + k * 0.16) * 13) for k in range(13)]
            stroke(frame, points, 3.6 * spin, ((1.0, 3), (0.5, 7)), alpha * spin, 0.6)
        pop(frame, 0, CHEST - 10, u, 20, 50.0, 0.12)

    @staticmethod
    def particles():
        return spray(3481, 34, 0, 10, (20, 90), (90, 230), 0.32, kind=DUST, steps=(5, 6, 7), life=(0.5, 0.9), size=(1, 2, 3))


class FrillFrightHit(Hit):
    """Frill Fright: tre collari di vento, ognuno più grande di quello prima, gli si spalancano davanti e lo attraversano spingendolo indietro."""

    PREVIEW = "air"
    SIZE = (290, 230)
    ORIGIN = (170, 204)
    BITE = 0.2
    SECONDS = 1.3
    FADE = 0.28
    BEATS = (0.14, 0.28)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for wave in range(3):
            v = (u + 0.14 - 0.14 * wave) / 0.5
            if not 0.0 < v < 1.0:
                continue
            x = -104 + 176 * ease_out(v)
            size = (52 + 14 * wave) * (0.55 + 0.6 * ease_out(v))
            # Il collare visto di tre quarti: una fascia a denti con le stecche, che si apre mentre avanza.
            frill(frame, x, CHEST + 26, size * 1.25, clamp01(0.25 + v * 2.2), alpha * (1.0 - v ** 3), 1 if v < 0.45 else 0, 1.6 * math.sin(t * 50 + wave), 0.5, 0.66)
            for n in range(5):
                y = CHEST + 22 + (n - 2) * size * 0.38
                capsule(frame, x - 60 * (1.0 - v), y, x - 14, y, 1.6 * (1.0 - v) + 0.4, 6, MAIN, alpha * (1.0 - v))
        for late in (0.0,) + self.BEATS:
            pop(frame, 0, CHEST, u - late, 26, 60.0, 0.11)

    @staticmethod
    def particles():
        return join(spray(3491, 26, 10, 60, (60, 220), (0, 100), 0.21, kind=DUST, steps=(4, 5, 6), side=0.8, life=(0.4, 0.8), size=(2, 3)),
                    spray(3492, 22, 10, 10, (60, 200), (10, 60), 0.36, kind=SMOKE, steps=(3, 4), side=0.8, life=(0.4, 0.8), size=(3, 5)))


class CoronaDashRing(Hit):
    """Corona Dash: il boss avanza nel cerchio di fuoco: le fiamme gli si alzano attorno, una cometa gli fa il giro ai piedi e l'anello gli si chiude addosso."""

    PREVIEW = "fire"
    SIZE = (240, 190)
    ORIGIN = (120, 166)
    BITE = 0.22
    SECONDS = 1.16
    FADE = 0.28

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        shut = 1.0 - 0.34 * ease_out(clamp01((u + 0.06) / 0.2))
        size = ease_out(clamp01(t / 0.12)) * alpha
        rx, ry = 92 * shut, 22 * shut
        oval(frame, 0, 2, rx, ry, 4.6, 2, MAIN, alpha)
        oval(frame, 0, 2, rx, ry, 1.8, 5, MAIN, alpha)
        lead = t * 7.5
        for n in sorted(range(16), key=lambda k: math.sin(math.tau * k / 16)):
            a = math.tau * n / 16
            behind = ((lead - a) % math.tau) / math.tau
            tall = (5.5 + 9 * (1.0 - behind) ** 2 + 3 * clamp01(1.0 - abs(u) / 0.2)) * size
            if tall > 1.0:
                flame(frame, math.cos(a) * rx, 2 + math.sin(a) * ry, tall, t * 2.6 + n * 0.37, 1.0)
        frame.disc(math.cos(lead) * rx, -6 + math.sin(lead) * ry, 9 * size, 7, MAIN, alpha)
        pop(frame, 0, -40, u, 26, 60.0, 0.12)
        frame.glow(0, -30, 80, 0.2 * alpha * size)

    @staticmethod
    def particles():
        return join(spray(3501, 40, 0, 10, (50, 170), (60, 210), 0.23, kind=EMBER, steps=(5, 6, 7), life=(0.4, 0.8), size=(1, 2)),
                    spray(3502, 10, 0, 20, (20, 80), (40, 90), 0.46, kind=SMOKE, steps=(1, 2), life=(0.5, 0.9), size=(4, 6)))


FOUR_SHEETS = {"twin_squirt": TwinSquirt, "twin_squirt3d_ground": part(TwinSquirt, "ground"), "twin_squirt3d_body": part(TwinSquirt, "body"),
               "snout_shot": SnoutShot, "snout_shot3d_one": stood(SnoutShot),
               "drifting_garden": DriftingGarden, "drifting_garden3d_ground": part(DriftingGarden, "ground"), "drifting_garden3d_body": part(DriftingGarden, "body"),
               "moss_tuft": MossTuft, "moss_tuft3d_body": part(MossTuft, "body"),
               "velvet_rub": VelvetRub, "velvet_rub3d_ground": part(VelvetRub, "ground"), "velvet_rub3d_body": part(VelvetRub, "body"),
               "shedding_bolt": SheddingBolt, "shedding_bolt3d_ground": part(SheddingBolt, "ground"), "shedding_bolt3d_body": part(SheddingBolt, "body"),
               "hoist": Hoist, "hoist3d_ground": part(Hoist, "ground"), "hoist3d_body": part(Hoist, "body"),
               "static_spark": StaticSpark, "static_spark3d_body": part(StaticSpark, "body"),
               "hair_trigger": HairTrigger, "hair_trigger3d_ground": part(HairTrigger, "ground"), "hair_trigger3d_body": part(HairTrigger, "body"),
               "updraft_glide": UpdraftGlide, "updraft_glide3d_one": stood(UpdraftGlide),
               "frill_gust": FrillGust, "frill_gust3d_one": FrillGustOne,
               "frill_fright": FrillFrightFlat, "frill_fright3d_face": FrillFace,
               "corona_dash": CoronaDash, "corona_dash3d_ground": part(CoronaDash, "ground"), "corona_dash3d_body": part(CoronaDash, "body")}
FOUR_VOLUMES = {"twin_squirt3d": TwinSquirt3D,
                "snout_shot3d": span_volume("SnoutShot3D", SnoutShot.__doc__, "snout_shot3d_one", SnoutShot.RADIUS, 11, 4.0, snout_shot_bits),
                "drifting_garden3d": DriftingGarden3D, "moss_tuft3d": MossTuft3D, "velvet_rub3d": VelvetRub3D, "shedding_bolt3d": SheddingBolt3D, "hoist3d": Hoist3D,
                "static_spark3d": StaticSpark3D, "hair_trigger3d": HairTrigger3D,
                "updraft_glide3d": span_volume("UpdraftGlide3D", UpdraftGlide.__doc__, "updraft_glide3d_one", UpdraftGlide.RADIUS, 16, 9.0, updraft_glide_bits),
                "frill_gust3d": FrillGust3D, "frill_fright3d": FrillFright3D, "corona_dash3d": CoronaDash3D}
FOUR_LINKS = {"signatures/snout_shot": "snout_shot", "signatures/drifting_garden": "drifting_garden", "signatures/velvet_rub": "velvet_rub", "signatures/shedding_bolt": "shedding_bolt",
              "signatures/hair_trigger": "hair_trigger", "signatures/updraft_glide": "updraft_glide", "signatures/frill_fright": "frill_fright", "signatures/corona_dash": "corona_dash",
              "body/hoist": "hoist"}
FOUR_EXTRA_LIBRARY = ["twin_squirt", "moss_tuft", "static_spark", "frill_gust"]
FOUR_HITS = {
    "signatures/snout_shot": ("snout_shot_hit", SnoutShotHit, "PUSH"),
    "signatures/drifting_garden": ("drifting_garden_hit", DriftingGardenHit, "TRIP"),
    "signatures/velvet_rub": ("velvet_rub_hit", VelvetRubHit, "TWIST"),
    "signatures/shedding_bolt": ("shedding_bolt_hit", SheddingBoltHit, "SHOCK"),
    "signatures/hair_trigger": ("hair_trigger_hit", HairTriggerHit, "SHOCK"),
    "signatures/updraft_glide": ("updraft_glide_hit", UpdraftGlideHit, "TWIST"),
    "signatures/frill_fright": ("frill_fright_hit", FrillFrightHit, "PUSH"),
    "body/hoist": ("hoist_hit", HoistHit, "TRIP"),
}
FOUR_MOMENTS = {"trigger_sheet": {"signatures/corona_dash": ("corona_dash_ring", CoronaDashRing, None)}}
