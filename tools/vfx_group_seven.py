"""I disegni del ghepardo, della rana che medita, del gipeto e del bruco di ferro (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss. Bozzoli, fili, farfalle, ossa addosso e sonno li disegna tools/sign_sprites.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, join, lightning, oval, pop, spray
from vfx_group_five import _parts, blaze
from vfx_group_four import dashes, stroke, swirl
from vfx_duel_far import coil
from vfx_line_volumes import burst, dust_ring, grit_up
from vfx_lines import Effect, capsule, star, zigzag
from vfx_moves import Lasting, ground_lines, loop_times
from vfx_volume import Emitter, around


# ---------------------------------------------------------------------------
# Pezzi
# ---------------------------------------------------------------------------

def fang(frame, x, y, a, long, half, alpha=1.0, hot=0, curve=0.22):
    """Una zanna: larga dietro, ricurva, la punta in (x, y) rivolta verso a, col filo chiaro."""
    ca, sa = math.cos(a), math.sin(a)
    many = max(int(long / 1.2), 5)
    for grow, step in ((1.0, 1), (0.7, 5 + hot), (0.28, 7)):
        for k in range(many + 1):
            u = k / many
            side = curve * long * u * u
            r = max(half * grow * u ** 0.75, 0.45)
            frame.disc(x - ca * long * u - sa * side, y - sa * long * u + ca * side, r, step, MAIN, alpha)


def bite(frame, x, y, wide, back, long, alpha=1.0, hot=1, teeth=4):
    """Due file di zanne su gengive ad arco, una sopra e una sotto; back = quanto sono ancora aperte."""
    for way in (-1, 1):
        gum = [(x + wide * s, y - way * (back + long * (0.92 - 0.34 * s * s))) for s in np.linspace(-1.0, 1.0, 11)]
        stroke(frame, gum, long * 0.2, ((1.0, 1), (0.6, 3)), alpha)
        for n in range(teeth):
            s = -0.84 + 1.68 * n / (teeth - 1)
            tall = long * (1.15 if n in (0, teeth - 1) else 0.8)
            root = y - way * (back + long * (0.92 - 0.34 * s * s))
            fang(frame, x + wide * s, root + way * tall, way * math.pi / 2, tall, long * 0.2, alpha, hot, 0.12 * (1 if s * way > 0 else -1))


def skull(frame, x, y, a, long, half, alpha=1.0, open_=0.0, side=1):
    """La testa d'osso del gipeto, di profilo: becco a uncino, cranio tondo con l'orbita buia, e dietro il collare di penne
    che si sfa. (x, y) = la punta, rivolta verso a; side = da che parte piega l'uncino."""
    ca, sa = math.cos(a), math.sin(a)
    at = lambda u, v: (x - ca * long * u - sa * side * v, y - sa * long * u + ca * side * v)
    head, r = 0.82, half * 1.5
    for n in range(7):
        way = (n - 3) / 3.0
        root, end = at(head + 0.1, r * 0.75 * way), at(head + 0.62 - 0.14 * abs(way), r * 2.0 * way)
        wide = r * 0.3
        for grow, step in ((1.0, 2), (0.6, 4)):
            frame.tri(root[0] - sa * wide * grow, root[1] + ca * wide * grow, root[0] + sa * wide * grow, root[1] - ca * wide * grow,
                      root[0] + (end[0] - root[0]) * grow, root[1] + (end[1] - root[1]) * grow, step, MAIN, alpha)
    frame.disc(*at(head, 0), r + 1.2, 1, MAIN, alpha)
    frame.disc(*at(head, 0), r, 5, MAIN, alpha)
    # Le due meta' del becco: quella di sopra piega in punta, quella di sotto si apre.
    many = max(int(long / 0.9), 14)
    for grow, step in ((1.0, 1), (0.74, 7)):
        for k in range(many + 1):
            u = 0.74 * k / many
            if u > 0.16:
                frame.disc(*at(u, half * (0.55 + 2.1 * open_ * (0.74 - u))), max(half * 0.42 * grow * min((u - 0.1) * 3.0, 1.0), 0.4), step - (3 if step == 7 else 0), MAIN, alpha)
        for k in range(many + 1):
            u = 0.74 * k / many
            bend = half * 1.7 * max(0.24 - u, 0.0) / 0.24
            frame.disc(*at(u, bend - half * 0.4), max(half * grow * (0.14 + 0.72 * min(u * 2.4, 1.0) ** 0.8), 0.5), step, MAIN, alpha)
    frame.disc(*at(head - 0.04, -half * 0.35), r * 0.4, 1, MAIN, alpha)


def shred(frame, x, y, a, long, half, alpha=1.0):
    """Un brandello di nero strappato: due punte e la pancia, l'orlo acceso."""
    ca, sa = math.cos(a), math.sin(a)
    for grow, step in ((1.0, 5), (0.74, 1)):
        for way in (-1, 1):
            frame.tri(x - ca * long * grow, y - sa * long * grow, x - sa * half * way * grow, y + ca * half * way * grow, x + ca * long * 0.8 * grow, y + sa * long * 0.8 * grow, step, MAIN, alpha)


def bone(frame, x, y, a, long, half, alpha=1.0, crack=0.0):
    """Un osso lungo: l'asta e due teste a ogni capo; crack (0-1) lo spezza in due nel mezzo."""
    ca, sa = math.cos(a), math.sin(a)
    for side in (-1, 1):
        turn = a + side * crack * 0.7
        c, s = math.cos(turn), math.sin(turn)
        ox, oy = x + ca * side * crack * long * 0.3, y + sa * side * crack * long * 0.3 - 4 * crack * (1.0 - crack)
        ex, ey = ox + c * side * long * 0.5, oy + s * side * long * 0.5
        for grow, step in ((half + 1.1, 1), (half, 6)):
            capsule(frame, ox, oy, ex, ey, grow, step, GREY, alpha)
            for knob in (-1, 1):
                frame.disc(ex - s * knob * half * 1.1, ey + c * knob * half * 1.1, grow * 1.25, step, GREY, alpha)
        capsule(frame, ox + s * half * 0.4, oy - c * half * 0.4, ex + s * half * 0.4, ey - c * half * 0.4, 0.5, 7, GREY, alpha)


def moth(frame, x, y, size, beat, turn=0.0, alpha=1.0, hot=0):
    """Una farfalla di lama: due ali grandi e due piccole, a mezzaluna, col filo chiaro; beat (0-1) = quanto sono aperte."""
    ct, st = math.cos(turn), math.sin(turn)
    u = ((frame.px - x) * ct + (frame.py - y) * st) / size
    v = (-(frame.px - x) * st + (frame.py - y) * ct) / size
    wide = 0.22 + 0.78 * beat
    s = np.abs(u) / wide
    # Le ali grandi salgono e finiscono a punta, le piccole scendono con la coda.
    top = (s > 0.02) & (v < 0.12 - 0.1 * s) & (v > -0.2 - 0.95 * s) & (((s - 0.45) / 0.62) ** 2 + ((v + 0.42) / 0.6) ** 2 < 1.0)
    low = (s > 0.02) & (v >= 0.0) & (((s - 0.3) / 0.4) ** 2 + ((v - 0.3) / 0.46) ** 2 < 1.0)
    top_in = (s > 0.09) & (v < 0.05 - 0.1 * s) & (v > -0.1 - 0.86 * s) & (((s - 0.45) / 0.5) ** 2 + ((v + 0.4) / 0.47) ** 2 < 1.0)
    low_in = (s > 0.09) & (v >= 0.07) & (((s - 0.3) / 0.27) ** 2 + ((v - 0.3) / 0.33) ** 2 < 1.0)
    frame.fill(top | low, 1, MAIN, alpha)
    frame.fill(low_in, 3 + hot, MAIN, alpha)
    frame.fill(top_in, 4 + hot, MAIN, alpha)
    frame.fill(top & (np.abs(v + 0.1 + 0.86 * s) < 0.13), 7, MAIN, alpha)
    frame.fill(top_in & (np.abs(v + 0.62 * s) < 0.045), 7, MAIN, alpha)
    capsule(frame, x + st * size * 0.3, y - ct * size * 0.3, x - st * size * 0.4, y + ct * size * 0.4, max(size * 0.07, 0.8), 0, MAIN, alpha)


def silk(frame, points, alpha=1.0, thick=1.0):
    """Un filo di seta: chiaro, coll'orlo."""
    stroke(frame, points, 1.6 * thick, ((1.0, 2), (0.6, 6), (0.3, 7)), alpha)


# ---------------------------------------------------------------------------
# Il ghepardo nella partita
# ---------------------------------------------------------------------------

class HotHeel(Effect):
    """Falcata: due zanne si chiudono al volo e una riga di fuoco resta dove è passato."""

    RADIUS = 0.7
    SIZE = (64, 48)
    ORIGIN = (32, 34)
    SECONDS = 0.3
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        go = ease_out(clamp01(t / 0.09))
        gone = clamp01((t - 0.13) / 0.17)
        gash(frame, -26, -4, 26, -15, 10 * (1.0 - 0.6 * gone), 6, go, gone, 1.0 - gone, ((1.0, 2), (0.66, 4), (0.34, 7)))
        shut = clamp01((t - 0.02) / 0.06) ** 2
        bite(frame, 5, -9, 8, 10 * (1.0 - shut) - 5, 9, 1.0 - gone, 1, 3)
        pop(frame, 5, -9, t - 0.07, 11, 18.0, 0.09)


class HotHeel3D:
    """Falcata: le zanne in piedi, scintille lungo la corsa."""

    RADIUS = HotHeel.RADIUS
    GROUND = None
    BODY = "hot_heel3d_body"

    @staticmethod
    def particles():
        r = Rng(6001)
        out = Emitter()
        for _ in range(9):
            out.add(SPARK, (r.range(-14, 14), r.range(6, 14), 0), (r.range(40, 150), r.range(10, 80), r.sign() * r.range(5, 60)), r.range(0.14, 0.32), 1, step=r.pick([6, 7]), delay=0.05)
        return out


class HotPursuit(Effect):
    """Hot Pursuit, un morso: quattro zanne in fiamme si chiudono da sopra e da sotto, e il fuoco schizza dalla ferita."""

    RADIUS = 0.8
    SIZE = (76, 70)
    ORIGIN = (38, 50)
    SECONDS = 0.38
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        shut = clamp01((t - 0.02) / 0.07) ** 2
        gone = clamp01((t - 0.18) / 0.2)
        y = -13
        if t > 0.08:
            for n in range(5):
                a = math.radians(-160 + 35 * n)
                blaze(frame, math.cos(a) * 5, y + math.sin(a) * 5, a, 20 * (1.0 - 0.6 * gone), 4.0 * (1.0 - gone), t * 20 + n, n, 1.0 - gone)
        bite(frame, 0, y, 13, 15 * (1.0 - shut) - 6, 13, 1.0 - gone)
        pop(frame, 0, y, t - 0.09, 15, 24.0, 0.1)


class HotPursuit3D:
    """Hot Pursuit: il morso in piedi, le fiamme che saltano."""

    RADIUS = HotPursuit.RADIUS
    GROUND = None
    BODY = "hot_pursuit3d_body"
    LIGHT = (0.7, 1.4, 0.05, 0.2)

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(6011), SPARK, 14, 12, (50, 170), (0.16, 0.38), delay=0.08)
        return out


class Burnout(Effect):
    """Burnout: il ghepardo sfiatato scarica tutto: una corona di saette spezzate dal corpo al bordo, e il fumo che gli esce di dosso."""

    RADIUS = 2.3
    SIZE = (104, 100)
    ORIGIN = (52, 60)
    SECONDS = 0.6
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        beat = int(t / 0.05)
        gone = clamp01((t - 0.34) / 0.26)
        k = clamp01(t / 0.24)
        frame.ring(0, 0, 6 + (reach - 6) * ease_out(k), 4.0 * (1.0 - k) + 0.7, 6, MAIN, 1.0 - k ** 2)
        dashes(frame, reach, 14, 5, clamp01(t / 0.08) * (1.0 - gone))
        for n in sorted(range(9), key=lambda j: math.sin(math.tau * j / 9)):
            a = math.tau * n / 9 + 0.2 * (beat % 2)
            far = reach * (0.96 if n % 2 else 0.72) * ease_out(clamp01(t / 0.1))
            points = zigzag(6020 + beat * 9 + n, math.cos(a) * 5, -10 + math.sin(a) * 4, math.cos(a) * far, math.sin(a) * far * GROUND - 2, 6.0, 5)
            stroke(frame, points, 2.6 * (1.0 - gone) + 0.4, ((1.0, 2), (0.62, 5), (0.3, 7)), 1.0 - gone)
        star(frame, 0, -11, 15 * (1.0 - clamp01(t / 0.2)), 7)
        frame.glow(0, -10, 34, 0.7 * (1.0 - clamp01(t / 0.3)))


class Burnout3D:
    """Burnout: le saette in piedi e il bordo a terra, scintille basse e uno sbuffo di fumo."""

    RADIUS = Burnout.RADIUS
    GROUND = "burnout3d_ground"
    BODY = "burnout3d_body"
    LIGHT = (1.0, 2.4, 0.0, 0.3)

    @staticmethod
    def particles():
        r = Rng(6021)
        out = Emitter()
        burst(out, r, SPARK, 26, 8, (80, 210), (0.16, 0.42))
        for _ in range(7):
            out.add(SMOKE, (r.range(-6, 6), r.range(12, 20), r.range(-4, 4)), (r.range(-14, 14), r.range(20, 46), r.range(-10, 10)), r.range(0.4, 0.7), r.range(3, 5), GREY, step=r.pick([2, 3]), delay=0.1)
        return out


# ---------------------------------------------------------------------------
# La rana che medita nella partita
# ---------------------------------------------------------------------------

class CalmRing(Effect):
    """Tonfo: la rana ricade e l'acqua si alza in una sola corona bassa che corre fino al bordo, liscia, e poi un cerchio più quieto."""

    RADIUS = 2.5
    SIZE = (112, 96)
    ORIGIN = (56, 54)
    SECONDS = 0.55
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        for late, thick, step in ((0.0, 5.0, 4), (0.12, 2.6, 6)):
            k = clamp01((t - late) / 0.36)
            if 0.0 < k < 1.0:
                far = 5 + (reach - 5) * ease_out(k)
                fade = 1.0 - k ** 2.2
                frame.ring(0, 0, far, thick * (1.0 - 0.6 * k) + 0.8, step, MAIN, fade)
                frame.ring(0, 0, far + thick * 0.4, 0.9, 7, MAIN, fade)
        # La cresta: piccole onde in piedi lungo il giro.
        k = clamp01(t / 0.32)
        if k < 1.0:
            far = 5 + (reach - 5) * ease_out(k)
            for n in sorted(range(16), key=lambda j: math.sin(math.tau * j / 16)):
                a = math.tau * n / 16 + 0.1
                x, y = math.cos(a) * far, math.sin(a) * far * GROUND
                tall = 8.0 * math.sin(math.pi * min(k * 1.15 + 0.1, 1.0))
                if tall > 0.8:
                    frame.tri(x - 4, y, x + 4, y, x + 3.0 * math.cos(a), y - tall, 5, MAIN, 1.0 - k)
                    capsule(frame, x - 1, y - tall * 0.3, x + 3.0 * math.cos(a), y - tall, 0.6, 7, MAIN, 1.0 - k)


class CalmRing3D:
    """Tonfo: i cerchi a terra e, lungo la corona, una fila di gocce alte che ricadono."""

    RADIUS = CalmRing.RADIUS
    GROUND = "calm_ring3d_ground"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(6101)
        out = Emitter()
        for n in range(30):
            # Partono con la corona e corrono alla sua velocita', un po' piu' in alto.
            a, push = math.tau * n / 30 + r.range(-0.06, 0.06), r.range(95, 150)
            out.add(SPARK, (math.cos(a) * 7, 2, math.sin(a) * 7), (math.cos(a) * push, r.range(50, 110), math.sin(a) * push), r.range(0.28, 0.46), r.pick([1, 2, 2]), step=r.pick([5, 6, 7]))
        return out


class DeepBreath(Effect):
    """Deep Breath: l'aria entra da ogni lato in spirali che si stringono attorno alla rana, si ferma un attimo, e poi esce in un cerchio solo, calmo."""

    RADIUS = 2.2
    SIZE = (100, 110)
    ORIGIN = (50, 72)
    SECONDS = 1.15
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        come = clamp01(t / 0.5)
        if come < 1.0:
            for n in range(6):
                a = math.tau * n / 6 + come * 2.2
                far = reach * (1.0 - ease_out(come) * 0.82)
                points = [(math.cos(a + 0.12 * k) * (far + 2.6 * k), -14 + math.sin(a + 0.12 * k) * (far + 2.6 * k) * 0.55) for k in range(8)]
                stroke(frame, points, 2.4 * math.sin(math.pi * min(come + 0.15, 1.0)) + 0.4, ((1.0, 3), (0.6, 5), (0.3, 7)), 1.0, 1.0)
        held = clamp01((t - 0.36) / 0.14) * (1.0 - clamp01((t - 0.66) / 0.12))
        if held > 0.0:
            oval(frame, 0, -14, 15 + 2 * math.sin(t * 14), 17 + 2 * math.sin(t * 14), 1.6, 6, MAIN, held)
            oval(frame, 0, -14, 11, 13, 0.9, 7, MAIN, held)
        out = clamp01((t - 0.64) / 0.46)
        if out > 0.0:
            far = 10 + (reach - 10) * ease_out(out)
            frame.ring(0, 0, far, 4.4 * (1.0 - out) + 0.8, 5, MAIN, 1.0 - out ** 2)
            frame.ring(0, 0, far * 0.86, 1.4 * (1.0 - out) + 0.4, 7, MAIN, 1.0 - out ** 2)
            for n in range(5):
                a = math.tau * n / 5 + 0.3
                swirl(frame, math.cos(a) * far * 0.8, -12 + math.sin(a) * far * 0.5 - 8 * out, 5, a + out * 4, 4.2, 1.5, 1.0 - out)


class DeepBreath3D:
    """Deep Breath: le spirali in piedi, il cerchio a terra, bollicine che salgono piano."""

    RADIUS = DeepBreath.RADIUS
    GROUND = "deep_breath3d_ground"
    BODY = "deep_breath3d_body"

    @staticmethod
    def particles():
        r = Rng(6111)
        out = Emitter()
        for _ in range(14):
            a = around(r)
            far = r.range(6, 26)
            out.add(SPARK, (math.cos(a) * far, 2, math.sin(a) * far), (r.range(-8, 8), r.range(24, 52), r.range(-8, 8)), r.range(0.5, 0.9), r.pick([1, 2]), step=r.pick([5, 6, 7]), delay=r.range(0.45, 0.75), bounce=False)
        return out


class EyeOfTheStorm(Lasting):
    """Eye of the Storm: un anello di vento largo gira attorno al domatore, con creste alte e strisce a terra; in mezzo non si muove una foglia."""

    RADIUS = 4.2
    SIZE = (184, 160)
    ORIGIN = (92, 94)
    LOOP = 0.6
    SECONDS = 1.3
    PREVIEW = "air"

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU * (0.55 + 0.45 * ease_out(clamp01(self.t / self.INTRO)))
        alpha = clamp01(self.t / 0.12) * (1.0 - gone)
        turn = phase / 3.0
        lines = []
        for n in range(18):
            size = reach * (0.62 + 0.36 * ((n * 0.618) % 1.0))
            start = math.tau * (turn + n / 18.0)
            for k in range(6):
                a, b = start + 0.055 * k, start + 0.055 * (k + 1)
                lines.append((math.cos(a) * size, math.sin(a) * size, math.cos(b) * size, math.sin(b) * size, 3 + (k + n) % 4))
        ground_lines(frame, lines, MAIN, alpha)
        for level, late, wide in ((-4, 0.0, 0.97), (-15, 0.17, 0.86), (-26, 0.05, 0.93)):
            for n in range(3):
                coil(frame, level, reach * wide, reach * wide * GROUND * 0.78, 7.0, turn + late + n / 3.0, 0.22, alpha, ((1.0, 2), (0.7, 5), (0.32, 7)), 0.1)
        # Il bordo della calma: un filo solo, fermo.
        frame.ring(0, 0, reach * 0.52, 1.0, 6, MAIN, alpha)


class EyeOfTheStorm3D:
    """Eye of the Storm: le creste in piedi, le strisce e il filo della calma a terra, foglie che corrono in tondo."""

    RADIUS = EyeOfTheStorm.RADIUS
    GROUND = "eye_of_the_storm3d_ground"
    BODY = "eye_of_the_storm3d_body"
    REPEAT = EyeOfTheStorm.LOOP

    @staticmethod
    def particles():
        r = Rng(6121)
        out = Emitter()
        reach = EyeOfTheStorm.RADIUS * PPU
        for n in range(34):
            turn, far, push = around(r), r.range(0.64, 0.98), r.range(180, 280)
            out.add(DUST if n % 3 == 0 else SPARK, (math.cos(turn) * reach * far, r.range(2, 30), math.sin(turn) * reach * far), (-math.sin(turn) * push, r.range(0, 24), math.cos(turn) * push), r.range(0.14, 0.26), r.pick([1, 1, 2]), step=r.pick([4, 5, 6, 7]), delay=r.range(0.0, 0.55))
        return out


# ---------------------------------------------------------------------------
# Il gipeto nella partita
# ---------------------------------------------------------------------------

class BoneCrack(Effect):
    """Osso in testa: l'osso batte, si spezza in due e i pezzi saltano via; sotto un cerchio di botta."""

    RADIUS = 1.0
    SIZE = (74, 66)
    ORIGIN = (37, 48)
    SECONDS = 0.42
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        gone = clamp01((t - 0.24) / 0.18)
        k = clamp01(t / 0.26)
        frame.ring(0, 0, 4 + (self.RADIUS * PPU - 2) * ease_out(k), 3.0 * (1.0 - k) + 0.6, 5, MAIN, 1.0 - k ** 2)
        bone(frame, 0, -12 - 9 * math.sin(math.pi * clamp01(t / 0.36)), 0.35 + t * 3.0, 24, 2.3, 1.0 - gone, ease_out(clamp01(t / 0.2)))
        for n in range(6):
            a = math.radians(-165 + 30 * n)
            far = 8 + 15 * ease_out(clamp01(t / 0.16))
            capsule(frame, math.cos(a) * far * 0.55, -9 + math.sin(a) * far * 0.55, math.cos(a) * far, -9 + math.sin(a) * far, 1.0, 6, MAIN, 1.0 - clamp01(t / 0.22))
        pop(frame, 0, -9, t, 14, 24.0, 0.1)


class BoneCrack3D:
    """Osso in testa: l'osso spezzato in piedi, il cerchio a terra, schegge."""

    RADIUS = BoneCrack.RADIUS
    GROUND = "bone_crack3d_ground"
    BODY = "bone_crack3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(6201), GRIT, 11, 10, (40, 130), (0.25, 0.5), ramp=GREY)
        return out


class BoneToPick(Effect):
    """Bone to Pick: un becco adunco cala di sbieco dall'alto, con la testa d'osso dietro, si pianta, strappa; dal foro esce il nero."""

    RADIUS = 0.8
    SIZE = (80, 96)
    ORIGIN = (40, 74)
    SECONDS = 0.55
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        down = clamp01(t / 0.07) ** 2
        up = ease_out(clamp01((t - 0.2) / 0.2))
        gone = clamp01((t - 0.3) / 0.16)
        tip = -8 - 34 * (1.0 - down) - 26 * up
        if t > 0.06:
            for n in range(7):
                a = math.radians(-170 + 26.5 * n)
                v = clamp01((t - 0.06 - 0.008 * n) / 0.3)
                far = 6 + 22 * ease_out(v)
                shred(frame, math.cos(a) * far, -8 + math.sin(a) * far * 0.8, a + v * 2, 7.5 * (1.0 - 0.5 * v), 3.2, 1.0 - v ** 2)
        lean = math.radians(58)
        back = -8 - tip
        tx, ty = -math.cos(lean) * back, tip
        skull(frame, tx, ty, lean, 36, 6.6, 1.0 - gone, 1.0 - down)
        if t > 0.18:
            points = [(tx - 4 + 1.6 * k, ty + 2 - 0.5 * k + (k % 2)) for k in range(6)]
            stroke(frame, points, 1.8, ((1.0, 3), (0.5, 7)), 1.0 - gone)
        k = clamp01((t - 0.06) / 0.28)
        if k > 0.0:
            frame.ring(0, 0, 3 + 13 * ease_out(k), 2.6 * (1.0 - k) + 0.5, 6, MAIN, 1.0 - k ** 2)
        pop(frame, 0, -8, t - 0.07, 17, 28.0, 0.11)


class BoneToPick3D:
    """Bone to Pick: il becco in piedi, il cerchio a terra, brandelli che saltano."""

    RADIUS = BoneToPick.RADIUS
    GROUND = "bone_to_pick3d_ground"
    BODY = "bone_to_pick3d_body"

    @staticmethod
    def particles():
        r = Rng(6211)
        out = Emitter()
        burst(out, r, DUST, 12, 9, (50, 150), (0.25, 0.55), delay=0.07)
        burst(out, r, GRIT, 7, 9, (40, 110), (0.25, 0.5), delay=0.07, ramp=GREY)
        return out


class BareBones(Effect):
    """Bare Bones: un osso scende girando su chi lo riceve e gli si ferma davanti; un giro di luce lo chiude addosso."""

    RADIUS = 1.0
    SIZE = (74, 80)
    ORIGIN = (37, 58)
    SECONDS = 0.8
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        come = ease_out(clamp01(t / 0.26))
        gone = clamp01((t - 0.56) / 0.24)
        bone(frame, 0, -14 - 26 * (1.0 - come), 0.5 + 6.3 * (1.0 - come), 24, 2.5, 1.0 - gone)
        k = clamp01((t - 0.22) / 0.34)
        if 0.0 < k < 1.0:
            for n in range(2):
                start = -2.6 + math.pi * n + 3.2 * ease_out(k)
                points = [(math.cos(start + 0.14 * j) * 19, -14 + math.sin(start + 0.14 * j) * 17) for j in range(12)]
                stroke(frame, points, 2.6 * (1.0 - k) + 0.6, ((1.0, 2), (0.6, 5), (0.3, 7)), 1.0 - k ** 3, 1.0)
        star(frame, 6, -20, 10 * math.sin(math.pi * clamp01((t - 0.24) / 0.24)), 7)


class BareBones3D:
    """Bare Bones: l'osso in piedi, qualche granello."""

    RADIUS = BareBones.RADIUS
    GROUND = None
    BODY = "bare_bones3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        grit_up(out, Rng(6221), 8, 10, (20, 60), (0.3, 0.6), delay=0.24)
        return out


# ---------------------------------------------------------------------------
# Il bruco di ferro nella partita
# ---------------------------------------------------------------------------

class SilkThread(Effect):
    """Filo di seta: il filo si incolla e fa due giri stretti attorno a chi prende."""

    RADIUS = 0.6
    SIZE = (54, 56)
    ORIGIN = (27, 40)
    SECONDS = 0.34
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        run = ease_out(clamp01(t / 0.18))
        gone = clamp01((t - 0.2) / 0.14)
        for n in range(2):
            y = -7 - 9 * n
            points = [(math.cos(a) * 13, y + math.sin(a) * 4.0) for a in np.linspace(-0.4 + 2.2 * n, -0.4 + 2.2 * n + math.tau * run, 18)]
            silk(frame, points, 1.0 - gone, 0.9)
        for n in range(5):
            a = math.tau * n / 5 + 0.4
            capsule(frame, math.cos(a) * 5, -12 + math.sin(a) * 5, math.cos(a) * (6 + 9 * run), -12 + math.sin(a) * (6 + 9 * run), 0.8, 7, MAIN, 1.0 - clamp01(t / 0.16))


class SilkThread3D:
    """Filo di seta: i giri in piedi."""

    RADIUS = SilkThread.RADIUS
    GROUND = None
    BODY = "silk_thread3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(6301), DUST, 4, 9, (15, 45), (0.2, 0.35))
        return out


class AllWrappedUp(Effect):
    """All Wrapped Up: una rete di seta si apre in aria, larga quanto il cerchio, cade piatta e si stringe."""

    RADIUS = 2.6
    SIZE = (112, 120)
    ORIGIN = (56, 76)
    SECONDS = 0.72
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        open_ = ease_out(clamp01(t / 0.16))
        fall = clamp01((t - 0.1) / 0.16) ** 2
        tight = clamp01((t - 0.32) / 0.2)
        gone = clamp01((t - 0.5) / 0.22)
        high = -40 * (1.0 - fall)
        far = reach * open_ * (1.0 - 0.14 * tight)
        ring = lambda share, a: (math.cos(a) * far * share, high * (1.0 - share * 0.35 * (1.0 - fall)) + math.sin(a) * far * share * GROUND)
        for n in range(10):
            a = math.tau * n / 10
            silk(frame, [ring(s, a) for s in np.linspace(0.05, 1.0, 6)], 1.0 - gone, 0.8)
        for share in (0.34, 0.68, 1.0):
            # Fra un raggio e l'altro il filo fa la pancia, come una ragnatela.
            points = []
            for n in range(41):
                a = math.tau * n / 40
                points.append(ring(share * (1.0 - 0.07 * abs(math.sin(a * 5))), a))
            silk(frame, points, 1.0 - gone, 1.0 if share == 1.0 else 0.75)
        for n in range(10):
            star(frame, *ring(1.0, math.tau * n / 10), 5 * math.sin(math.pi * clamp01((t - 0.24) / 0.2)), 7)


class AllWrappedUp3D:
    """All Wrapped Up: la rete in piedi, il bordo a terra, fiocchi di seta."""

    RADIUS = AllWrappedUp.RADIUS
    GROUND = None
    BODY = "all_wrapped_up3d_body"

    @staticmethod
    def particles():
        r = Rng(6311)
        out = Emitter()
        dust_ring(out, r, 14, AllWrappedUp.RADIUS * PPU * 0.7, (10, 34), (0.3, 0.55), (1, 3), delay=0.26)
        return out


class CuttingEdge(Effect):
    """Cutting Edge: due falci si incrociano sul bozzolo e lo aprono; i gusci cadono di lato."""

    RADIUS = 0.8
    SIZE = (84, 80)
    ORIGIN = (42, 58)
    SECONDS = 0.46
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        for n, way in enumerate((-1, 1)):
            v = t - 0.05 * n
            if v <= 0.0:
                continue
            gone = clamp01((v - 0.12) / 0.22)
            gash(frame, way * 30, -46, -way * 24, 4, 11 * (1.0 - 0.6 * gone), way * 13, clamp01(v / 0.06), gone * 0.8, 1.0 - gone, ((1.0, 1), (0.72, 4), (0.4, 7)))
        k = clamp01((t - 0.08) / 0.32)
        if k > 0.0:
            for way in (-1, 1):
                x, y = way * (6 + 13 * ease_out(k)), -14 + 14 * k * k
                for grow, step in ((1.0, 1), (0.8, 5)):
                    frame.fill(((frame.px - x) / (5.5 * grow)) ** 2 + ((frame.py - y) / (11 * grow)) ** 2 <= 1.0, step, GREY, 1.0 - k ** 2)
                capsule(frame, x - 3, y - 4, x + 3, y - 2, 0.6, 7, GREY, 1.0 - k ** 2)
                capsule(frame, x - 4, y + 2, x + 4, y + 4, 0.6, 7, GREY, 1.0 - k ** 2)
        pop(frame, 0, -16, t - 0.06, 18, 28.0, 0.1)


class CuttingEdge3D:
    """Cutting Edge: le falci in piedi, scintille."""

    RADIUS = CuttingEdge.RADIUS
    GROUND = None
    BODY = "cutting_edge3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(6321), SPARK, 14, 12, (60, 180), (0.14, 0.34), delay=0.06)
        return out


# ---------------------------------------------------------------------------
# Il ghepardo nel duello, addosso al boss
# ---------------------------------------------------------------------------

class HotPursuitHit(Hit):
    """Hot Pursuit: una scia di fuoco gli gira attorno, sempre più stretta e più svelta, e a ogni giro due file di zanne gli si chiudono addosso in un punto diverso."""

    PREVIEW = "fire"
    SIZE = (250, 200)
    ORIGIN = (125, 176)
    BITE = 0.14
    SECONDS = 1.35
    FADE = 0.26
    BEATS = (0.24, 0.45, 0.63)
    BITES = ((-24, -34, 0.0), (24, -66, 0.24), (-16, -84, 0.45), (8, -48, 0.63))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        end = self.BEATS[-1]
        if u < end + 0.12:
            # La corsa: un giro per morso.
            spin = t * (7.0 + 9.0 * clamp01(u / end))
            for lane in range(3):
                points = []
                for k in range(16):
                    a = spin - 0.11 * k
                    points.append((math.cos(a) * (84 - 6 * lane), CHEST + 22 + math.sin(a) * (24 - 3 * lane) - 8 * lane))
                stroke(frame, points, 6.0 - 1.5 * lane, ((1.0, 2), (0.6, 4), (0.26, 7)), alpha, 1.0)
        for n, (x, y, late) in enumerate(self.BITES):
            v = u - late
            if v < -0.1:
                continue
            shut = clamp01((v + 0.1) / 0.1) ** 2
            gone = clamp01((v - 0.1) / 0.16)
            big = 1.25 if n == 3 else 1.0
            bite(frame, x, y, 31 * big, 36 * (1.0 - shut) - 13 * big, 27 * big, alpha * (1.0 - gone), 1, 5)
            pop(frame, x, y, v, 34 * big, 62.0, 0.11)
            if v > 0.0:
                w = clamp01(v / 0.55)
                for j in range(4):
                    a = -math.pi / 2 + 0.5 * (j - 1.5)
                    blaze(frame, x + 7 * (j - 1.5), y + 4, a, 34 * (1.0 - 0.5 * w), 6.5 * (1.0 - w), t * 18 + j, j + 5 * n, alpha * (1.0 - w))

    @staticmethod
    def particles():
        return join(*[spray(6401 + n, 14, x, -y, (50, 170), (20, 160), 0.14 + late, kind=SPARK, steps=(5, 6, 7), life=(0.25, 0.6), size=(1, 2)) for n, (x, y, late) in enumerate(HotPursuitHit.BITES)])


class BurnoutHit(Hit):
    """Burnout: tutta la corrente che gli è rimasta gli esce di colpo: una colonna di saette larga quanto il boss, e altre che corrono via a terra; poi fumo."""

    PREVIEW = "lightning"
    SIZE = (250, 220)
    ORIGIN = (125, 192)
    BITE = 0.16
    SECONDS = 1.0
    FADE = 0.26
    BEATS = (0.12, 0.24)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        beat = int(t / 0.05)
        if u < 0.0:
            # Si raccoglie: scintille corte che vanno dentro.
            k = clamp01(t / self.BITE)
            for n in range(9):
                a = math.tau * n / 9 + beat * 0.4
                far = 100 * (1.0 - k) + 26
                stroke(frame, zigzag(6410 + beat * 9 + n, math.cos(a) * far, CHEST + math.sin(a) * far * 0.7, math.cos(a) * (far - 24), CHEST + math.sin(a) * (far - 24) * 0.7, 6, 4), 2.6, ((1.0, 3), (0.5, 7)), alpha)
            frame.disc(0, CHEST, 13 * k, 5, MAIN, alpha); frame.disc(0, CHEST, 8 * k, 7, MAIN, alpha)
            return
        for wave, late in enumerate((0.0,) + self.BEATS):
            v = u - late
            if v < 0.0:
                continue
            left = 1.0 - clamp01((v - 0.04) / 0.26)
            if left > 0.0:
                for n in range(5 - wave):
                    a = -math.pi / 2 + (n - 2 + 0.5 * wave) * 0.62 + 0.1 * (wave - 1)
                    long = (112, 92, 104)[wave] * (0.8 + 0.2 * (n % 2))
                    lightning(frame, 6430 + beat * 13 + n + 40 * wave, math.cos(a) * 8, CHEST + math.sin(a) * 8, math.cos(a) * long, CHEST + math.sin(a) * long * 0.94, 13, 7, 4.2 * left + 0.8, alpha * min(left * 3.0, 1.0))
                for side in (-1, 1):
                    stroke(frame, zigzag(6480 + beat * 7 + side + wave, side * 10, 2, side * 108, 5, 9, 7), 3.6 * left + 0.4, ((1.0, 3), (0.5, 7)), alpha * left)
            pop(frame, 0, CHEST, v, 46 - 6 * wave, 84.0, 0.11)
            w = clamp01(v / 0.36)
            oval(frame, 0, 4, 22 + 84 * ease_out(w), 6 + 15 * ease_out(w), 5.0 * (1.0 - w) + 0.5, 6, MAIN, alpha * (1.0 - w))
        frame.glow(0, CHEST, 96, 0.5 * (1.0 - clamp01(u / 0.45)))

    @staticmethod
    def particles():
        return join(spray(6411, 44, 0, 48, (60, 210), (20, 200), 0.16, kind=SPARK, steps=(6, 7), life=(0.25, 0.7), size=(1, 2, 2)),
                    spray(6412, 16, 0, 50, (10, 50), (40, 90), 0.45, kind=SMOKE, ramp=GREY, steps=(2, 3), life=(0.5, 0.9), size=(4, 6)))


# ---------------------------------------------------------------------------
# La rana nel duello
# ---------------------------------------------------------------------------

class EyeOfTheStormHit(Hit):
    """Eye of the Storm: un vortice alto quanto il boss gli gira attorno e lo tiene in mezzo; a ogni folata una lama d'aria lo attraversa."""

    PREVIEW = "air"
    SIZE = (260, 220)
    ORIGIN = (130, 192)
    BITE = 0.24
    SECONDS = 1.4
    FADE = 0.32
    BEATS = (0.22, 0.44, 0.66)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        rise = ease_out(clamp01(t / 0.26))
        leave = clamp01((u - 0.8) / 0.3)
        for level in range(6):
            grown = clamp01(rise * 1.6 - 0.12 * level)
            if grown <= 0.0:
                continue
            y = 6 - 25 * level
            wide = (52 + 9 * level) * (0.6 + 0.4 * grown) * (1.0 + 0.3 * leave)
            for n in range(2):
                coil(frame, y, wide, wide * 0.27, 12.0 - level * 0.6, t * 1.35 + 0.17 * level + n / 2.0, 0.34, alpha * grown * (1.0 - leave), ((1.0, 2), (0.7, 4), (0.36, 7)), 0.1)
        cuts = ((-96, -20, 92, -78, 10), (98, -36, -90, -58, -10), (-92, -84, 96, -28, -8), (94, -92, -94, -20, 12))
        for n, late in enumerate((0.0,) + self.BEATS):
            v = u - late
            if v <= -0.04:
                continue
            gone = clamp01((v - 0.08) / 0.22)
            x0, y0, x1, y1, bend = cuts[n]
            gash(frame, x0, y0, x1, y1, 17 * (1.0 - 0.6 * gone), bend, clamp01((v + 0.04) / 0.08), gone * 0.8, alpha * (1.0 - gone), ((1.0, 3), (0.66, 5), (0.34, 7)))
            pop(frame, 0, CHEST, v, 32, 60.0, 0.1)

    @staticmethod
    def particles():
        return join(*[spray(6421 + n, 14, 0, 50, (90, 210), (0, 120), 0.24 + late, kind=DUST if n % 2 else SPARK, steps=(5, 6, 7), side=(130.0, -130.0)[n % 2], life=(0.25, 0.55), size=(1, 2)) for n, late in enumerate((0.0, 0.22, 0.44, 0.66))])


# ---------------------------------------------------------------------------
# Il gipeto nel duello
# ---------------------------------------------------------------------------

class BoneToPickHit(Hit):
    """Bone to Pick: un becco adunco lungo quanto il busto cala in picchiata, si pianta, e strappa una striscia di nero; un colpo dopo l'altro."""

    PREVIEW = "corruption"
    SIZE = (240, 240)
    ORIGIN = (120, 214)
    BITE = 0.14
    SECONDS = 1.2
    FADE = 0.26
    BEATS = (0.24, 0.48)
    PECKS = ((-14, -26, -0.72, 0.0), (18, -40, 0.72, 0.24), (4, -30, -0.62, 0.48))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n, (x, y, lean, late) in enumerate(self.PECKS):
            v = u - late
            if v > 0.0:
                w = clamp01(v / 0.5)
                for j in range(8):
                    a = -math.pi + math.pi * (j + 0.5) / 8
                    far = 14 + 58 * ease_out(w) * (0.8 + 0.2 * (j % 2))
                    shred(frame, x + math.cos(a) * far, y + math.sin(a) * far * 0.8 + 24 * w * w, a + w * 2.4 * (-1) ** j, 22 * (1.0 - 0.5 * w), 4.6, alpha * (1.0 - w ** 2))
        for n, (x, y, lean, late) in enumerate(self.PECKS):
            v = u - late
            if v < -0.12 or v > 0.24:
                continue
            down = clamp01((v + 0.12) / 0.12) ** 2
            up = ease_out(clamp01((v - 0.08) / 0.14))
            gone = clamp01((v - 0.12) / 0.12)
            back = 60 * (1.0 - down) + 30 * up
            a = math.pi / 2 + lean
            tx, ty = x - math.cos(a) * back, y - math.sin(a) * back
            skull(frame, tx, ty, a, 64, 12.5, alpha * (1.0 - gone), 1.0 - down, -1 if n == 1 else 1)
            if up > 0.0:
                points = [(tx + (x - tx) * k / 5 + 5 * math.sin(k * 2.0 + n), ty + (y - ty) * k / 5) for k in range(6)]
                stroke(frame, points, 5.0 * (1.0 - up) + 1.5, ((1.0, 1), (0.6, 3), (0.3, 6)), alpha * (1.0 - gone))
            pop(frame, x, y, v, 40, 70.0, 0.11)

    @staticmethod
    def particles():
        return join(*[spray(6431 + n, 16, x, -y, (50, 170), (10, 140), 0.14 + late, kind=DUST if n != 1 else GRIT, ramp=MAIN if n != 1 else GREY, steps=(3, 5, 6), life=(0.35, 0.8), size=(1, 2, 3)) for n, (x, y, _, late) in enumerate(BoneToPickHit.PECKS)])


# ---------------------------------------------------------------------------
# Il bruco nel duello
# ---------------------------------------------------------------------------

class AllWrappedUpHit(Hit):
    """All Wrapped Up: tre fasce di seta gli girano attorno alle gambe e al petto e si stringono di colpo; i capi restano tesi a terra."""

    PREVIEW = "nature"
    SIZE = (230, 190)
    ORIGIN = (115, 168)
    BITE = 0.3
    SECONDS = 1.25
    FADE = 0.3

    BANDS = ((-10, 58, 0.0), (-34, 50, 0.07), (-62, 47, 0.14))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n, (y, wide, late) in enumerate(self.BANDS):
            run = ease_out(clamp01((t - late) / 0.2))
            if run <= 0.0:
                continue
            pull = clamp01(u / 0.06)
            span = wide * (1.55 - 0.55 * pull) + 1.6 * math.sin(u * 60) * (1.0 - clamp01(u / 0.25)) * (u > 0)
            for lap in range(3):
                start = 2.6 + lap * 0.5 + n
                points = [(math.cos(a) * span, y - 5 * lap + math.sin(a) * span * 0.2) for a in np.linspace(start, start + math.tau * run, 26)]
                silk(frame, points, alpha, 2.1)
        if u > 0.0:
            for side in (-1, 1):
                for n in range(2):
                    far = 92 - 20 * n
                    silk(frame, [(side * 46, -16 - 18 * n), (side * (46 + far) * 0.5 + side * 8, -4 - 4 * n), (side * far, 6)], alpha * clamp01(u / 0.08), 1.6)
                    pop(frame, side * far, 6, u - 0.03, 12, 24.0, 0.09)
            for n, (y, wide, _) in enumerate(self.BANDS):
                w = clamp01((u - 0.02 * n) / 0.3)
                oval(frame, 0, y, wide + 34 * ease_out(w), wide * 0.24 + 12 * ease_out(w), 3.0 * (1.0 - w) + 0.4, 6, MAIN, alpha * (1.0 - w))
        pop(frame, 0, CHEST, u, 26, 56.0, 0.1)

    @staticmethod
    def particles():
        return spray(6441, 26, 0, 46, (30, 110), (10, 90), 0.3, kind=DUST, steps=(5, 6, 7), side=40.0, life=(0.4, 0.8), size=(1, 2, 2))


def _swarm(frame, u, alpha, count, seed, late=0.0):
    """Farfalle di lama che partono dal petto, gli girano attorno e ci ripassano tagliando."""
    for n in range(count):
        v = u - late - 0.05 * n
        if v <= 0.0:
            continue
        a = math.tau * ((n * 0.618 + seed) % 1.0)
        out = ease_out(clamp01(v / 0.22))
        back = clamp01((v - 0.34) / 0.16) ** 2
        gone = clamp01((v - 0.52) / 0.18)
        swing = a + 1.8 * v
        far = 74 * out * (1.0 - 1.7 * back)
        x, y = math.cos(swing) * far, CHEST - 8 + math.sin(swing) * far * 0.62 - 26 * gone
        moth(frame, x, y, 25 + 5 * (n % 2), abs(math.sin(v * 22 + n)), 0.35 * math.sin(swing), alpha * (1.0 - gone), 1)
        if 0.36 < v < 0.52:
            w = clamp01((v - 0.36) / 0.16)
            cx, cy = math.cos(swing), math.sin(swing) * 0.62
            gash(frame, cx * 60, CHEST - 8 + cy * 60, -cx * 60, CHEST - 8 - cy * 60, 8 * (1.0 - w), 5 if n % 2 else -5, clamp01(w * 2.5), w * 0.7, alpha * (1.0 - w))


class CuttingEdgeHit(Hit):
    """Cutting Edge: due falci lunghe quanto lui tagliano la seta che lo stringe, e da ogni filo si alza una farfalla di lama che gli gira attorno e ci ripassa in mezzo."""

    PREVIEW = "metal"
    SIZE = (250, 220)
    ORIGIN = (125, 192)
    BITE = 0.16
    SECONDS = 1.45
    FADE = 0.28
    BEATS = (0.1, 0.5)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        bound = 1.0 - clamp01(u / 0.05)
        if bound > 0.0:
            for n, y in enumerate((-14, -40, -64)):
                points = [(math.cos(a) * 48, y + math.sin(a) * 9) for a in np.linspace(0, math.tau, 26)]
                silk(frame, points, alpha * clamp01(t / 0.05) * bound, 1.8)
        for n, way in enumerate((-1, 1)):
            v = u - 0.1 * n + 0.04
            if v <= 0.0:
                continue
            gone = clamp01((v - 0.12) / 0.26)
            gash(frame, way * 86, CHEST - 66, -way * 74, CHEST + 42, 27 * (1.0 - 0.6 * gone), way * 34, clamp01(v / 0.07), gone * 0.8, alpha * (1.0 - gone), ((1.0, 1), (0.74, 4), (0.4, 7)))
            pop(frame, 0, CHEST - 8, v - 0.04, 38, 70.0, 0.1)
        for n in range(6):
            v = clamp01((u - 0.02) / 0.5)
            if 0.0 < v < 1.0:
                way = -1 if n % 2 else 1
                x, y = way * (40 + 46 * v), -14 - 25 * (n // 2) + 70 * v * v
                silk(frame, [(x - 11, y + 5 * math.sin(v * 9 + n)), (x, y - 5), (x + 11, y + 5 * math.sin(v * 9 + n + 2))], alpha * (1.0 - v), 1.6)
        _swarm(frame, u, alpha, 6, 0.1, 0.1)

    @staticmethod
    def particles():
        return join(spray(6451, 26, 0, 58, (60, 190), (10, 140), 0.16, kind=SPARK, steps=(6, 7), life=(0.2, 0.5), size=(1, 2)),
                    spray(6452, 22, 0, 58, (60, 190), (10, 140), 0.66, kind=SPARK, steps=(6, 7), life=(0.2, 0.5), size=(1, 2)))


class CuttingEdgeAgain(Hit):
    """Cutting Edge, il giro dopo: le farfalle tornano tutte insieme e gli passano attraverso."""

    PREVIEW = "metal"
    SIZE = (230, 190)
    ORIGIN = (115, 168)
    BITE = 0.3
    SECONDS = 0.95
    FADE = 0.24

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n in range(5):
            a = math.tau * ((n * 0.618 + 0.3) % 1.0)
            v = clamp01((t - 0.03 * n) / 0.24)
            far = 104 * (1.0 - v ** 1.6)
            through = clamp01((u - 0.02 * n) / 0.3)
            x = math.cos(a) * far - math.cos(a) * 92 * ease_out(through)
            y = CHEST - 8 + (math.sin(a) * far - math.sin(a) * 92 * ease_out(through)) * 0.62
            moth(frame, x, y, 27, abs(math.sin(t * 22 + n)), 0.3 * math.cos(a), alpha * clamp01(t / 0.06) * (1.0 - clamp01((through - 0.6) / 0.4)), 1)
            if u > 0.02 * n:
                w = clamp01((u - 0.02 * n) / 0.26)
                cx, cy = math.cos(a), math.sin(a) * 0.62
                gash(frame, cx * 66, CHEST - 8 + cy * 66, -cx * 66, CHEST - 8 - cy * 66, 13 * (1.0 - w), 7 if n % 2 else -7, clamp01(w * 3), w * 0.7, alpha * (1.0 - w))
        pop(frame, 0, CHEST - 8, u, 40, 72.0, 0.11)

    @staticmethod
    def particles():
        return spray(6461, 34, 0, 58, (60, 200), (10, 140), 0.3, kind=SPARK, steps=(6, 7), life=(0.2, 0.55), size=(1, 2))


SEVEN_SHEETS = (_parts("hot_heel", HotHeel, False) | _parts("hot_pursuit", HotPursuit, False) | _parts("burnout", Burnout)
                | _parts("calm_ring", CalmRing, True, False) | _parts("deep_breath", DeepBreath) | _parts("eye_of_the_storm", EyeOfTheStorm)
                | _parts("bone_crack", BoneCrack) | _parts("bone_to_pick", BoneToPick) | _parts("bare_bones", BareBones, False)
                | _parts("silk_thread", SilkThread, False) | _parts("all_wrapped_up", AllWrappedUp, False) | _parts("cutting_edge", CuttingEdge, False))
SEVEN_VOLUMES = {"hot_heel3d": HotHeel3D, "hot_pursuit3d": HotPursuit3D, "burnout3d": Burnout3D, "calm_ring3d": CalmRing3D, "deep_breath3d": DeepBreath3D,
                 "eye_of_the_storm3d": EyeOfTheStorm3D, "bone_crack3d": BoneCrack3D, "bone_to_pick3d": BoneToPick3D, "bare_bones3d": BareBones3D,
                 "silk_thread3d": SilkThread3D, "all_wrapped_up3d": AllWrappedUp3D, "cutting_edge3d": CuttingEdge3D}
SEVEN_LINKS = {"signatures/%s" % name: name for name in ("hot_pursuit", "burnout", "deep_breath", "eye_of_the_storm", "bone_to_pick", "bare_bones", "all_wrapped_up", "cutting_edge")}
SEVEN_EXTRA_LIBRARY = ["hot_heel", "calm_ring", "bone_crack", "silk_thread"]
SEVEN_HITS = {
    "signatures/hot_pursuit": ("hot_pursuit_hit", HotPursuitHit, "TWIST"),
    "signatures/burnout": ("burnout_hit", BurnoutHit, "SHOCK"),
    "signatures/eye_of_the_storm": ("eye_of_the_storm_hit", EyeOfTheStormHit, "TWIST"),
    "signatures/bone_to_pick": ("bone_to_pick_hit", BoneToPickHit, "PUSH"),
    "signatures/all_wrapped_up": ("all_wrapped_up_hit", AllWrappedUpHit, "SQUEEZE"),
    "signatures/cutting_edge": ("cutting_edge_hit", CuttingEdgeHit, "TWIST"),
}
SEVEN_MOMENTS = {"again_sheet": {"signatures/cutting_edge": ("cutting_edge_again", CuttingEdgeAgain, None)}}
