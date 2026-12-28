"""Gli effetti della seconda serie di mosse a due scheletri (tools/mixed_moves.py), per il forno.

Stesse regole di tools/vfx_mixed.py, che in fondo prende le tabelle di qui: niente di
gigante, su una zona si segna il bordo e ci si mettono pochi accenti; a terra solo le
onde. Poi i colpi del duello, in scala col boss (vfx_duel.py), e le risposte corte.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, join, lightning, oval, pop, spray
from vfx_duel_far import COOL, HOT, MUZZLE, Shot, bow, coil, flame, puffs, stream
from vfx_duel_rest import rock
from vfx_line_volumes import part, stood
from vfx_lines import Effect, arc, capsule, star, zigzag
from vfx_moves import Lasting, Snap, span_volume
from vfx_volume import Emitter, around, loop_times


def shard(frame, x, y, tall, wide, turn, alpha=1.0, ramp=GREY):
    """Una scheggia di lamiera: un triangolo storto, una faccia in ombra e una in luce. (x, y) la base, turn il verso della punta."""
    c, s = math.cos(turn), math.sin(turn)
    tx, ty = x + c * tall, y + s * tall
    lx, ly, rx, ry = x - s * wide, y + c * wide, x + s * wide, y - c * wide
    ex, ey = c * 1.6, s * 1.6
    frame.tri(lx - s * 1.3 - ex, ly + c * 1.3 - ey, rx + s * 1.3 - ex, ry - c * 1.3 - ey, tx + ex, ty + ey, 0, ramp, alpha)
    frame.tri(lx, ly, rx, ry, tx, ty, 3, ramp, alpha)
    frame.tri(x + s * wide * 0.1, y - c * wide * 0.1, rx, ry, tx, ty, 6, ramp, alpha)


def clod(frame, x, y, r, seed, alpha=1.0):
    """Una manata di fango: molle, tonda di sotto, con un riflesso bagnato."""
    if r < 1.0:
        return
    lean = 0.4 * math.sin(seed * 2.1)
    for grow, step in ((1.0, 1), (0.8, 3), (0.5, 4)):
        frame.disc(x, y, r * grow, step, MAIN, alpha)
        frame.disc(x + r * lean, y + r * 0.35, r * 0.75 * grow, step, MAIN, alpha)
    frame.disc(x - r * 0.35, y - r * 0.4, max(r * 0.2, 0.7), 7, MAIN, alpha)


def splat(frame, x, y, r, seed, out=1.0, alpha=1.0):
    """Fango spiaccicato: una macchia sola a lobi, col bordo scuro, la luce in alto e il riflesso bagnato."""
    dist, turn = frame.polar(x, y, 0.9)
    lobes = 0.78 + 0.16 * np.sin(turn * 5 + seed) + 0.12 * np.sin(turn * 3 + seed * 2.3) + 0.06 * np.sin(turn * 8 + seed)
    edge = r * (0.6 + 0.4 * out) * lobes
    frame.fill(dist <= edge + 1.6, 1, MAIN, alpha)
    frame.fill(dist <= edge, 3, MAIN, alpha)
    lit = np.hypot(frame.px - x + r * 0.16, frame.py - y + r * 0.2)
    frame.fill((dist <= edge * 0.86) & (lit <= edge * 0.66), 4, MAIN, alpha)
    frame.disc(x - r * 0.32, y - r * 0.34, max(r * 0.12, 0.8), 7, MAIN, alpha)
    frame.disc(x - r * 0.08, y - r * 0.46, max(r * 0.07, 0.6), 6, MAIN, alpha)


# ---------------------------------------------------------------------------
# Nella partita
# ---------------------------------------------------------------------------

class Backdraft(Effect):
    """Backdraft: l'aria viene risucchiata: un filo di fuoco si stringe dal bordo verso il mostro, e dietro gli corrono lingue sdraiate, tutte puntate al centro."""

    RADIUS = 5.5
    SIZE = (200, 180)
    ORIGIN = (100, 94)
    SECONDS = 0.7
    SHUT = 0.42
    COUNT = 11
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU * 0.96
        k = clamp01(t / self.SHUT)
        near = 1.0 - 0.86 * k ** 1.7
        fade = 1.0 - clamp01((t - self.SHUT) / 0.2)
        # Fin dove arriva: un filo sottile, che si spegne subito.
        frame.ring(0, 0, reach, 1.3, 4, MAIN, 0.8 * (1.0 - clamp01(t / 0.3)))
        frame.ring(0, 0, reach * near, 1.6, 6, MAIN, 0.9 * fade)
        for n in range(self.COUNT):
            turn = math.tau * (n + 0.35 * math.sin(n * 2.3)) / self.COUNT
            late = 0.05 * (n % 3)
            v = clamp01((t - late) / self.SHUT)
            if v <= 0.0 or fade <= 0.0:
                continue
            head = reach * (1.0 - 0.86 * v ** 1.7)
            tail = min(head + 11 + 15 * math.sin(math.pi * min(v, 0.95)), reach)
            c, s = math.cos(turn), math.sin(turn) * GROUND
            wave = 2.2 * math.sin(t * 26 + n * 1.7)
            hx, hy, bx, by = c * head, s * head - 4, c * tail - s * wave, s * tail - 6 + c * wave
            for wide, less, step in ((4.2, 0.0, 2), (3.1, 0.12, 4), (1.9, 0.24, 5), (0.9, 0.34, 7)):
                frame.disc(hx, hy, wide, step, MAIN, fade)
                nx, ny = -(by - hy), bx - hx
                size = max(math.hypot(nx, ny), 0.1)
                nx, ny = nx / size * wide, ny / size * wide
                frame.tri(hx + nx, hy + ny, hx - nx, hy - ny, bx + (hx - bx) * less, by + (hy - by) * less, step, MAIN, fade)
        u = t - self.SHUT
        if u > 0.0:
            # Tutto quel fuoco arriva insieme: una fiammata corta in su.
            out = clamp01(u / 0.1)
            flame(frame, 0, 2, 8 * out, 26 * out * (1.0 - 0.6 * clamp01((u - 0.1) / 0.16)), t, 1, 1.0 - clamp01((u - 0.14) / 0.12))
            frame.glow(0, -8, 24.0, 0.7 * (1.0 - clamp01(u / 0.26)))


class Backdraft3D:
    """Backdraft: le lingue sdraiate e la fiammata in piedi, il filo a terra, le braci risucchiate."""

    RADIUS = Backdraft.RADIUS
    GROUND = "backdraft3d_ground"
    BODY = "backdraft3d_body"
    LIGHT = (0.6, 2.4, 0.3, 0.35)

    @staticmethod
    def particles():
        r = Rng(901)
        out = Emitter()
        reach = Backdraft.RADIUS * PPU
        for _ in range(46):
            turn, away = around(r), reach * r.range(0.45, 0.98)
            seconds = r.range(0.26, 0.42)
            pull = away * 0.9 / seconds
            out.add(EMBER, (math.cos(turn) * away, r.range(3, 12), math.sin(turn) * away), (-math.cos(turn) * pull, r.range(4, 26), -math.sin(turn) * pull), seconds, step=r.pick([5, 6, 7]), delay=r.range(0.0, 0.12), bounce=False)
        for _ in range(12):
            turn, push = around(r), r.range(10, 40)
            out.add(SPARK, (0, 8, 0), (math.cos(turn) * push, r.range(70, 150), math.sin(turn) * push), r.range(0.2, 0.36), delay=Backdraft.SHUT)
        return out


class FlashFlood(Lasting):
    """Flash Flood: l'onda corre fino in fondo e non se ne va: resta una lama d'acqua bassa, con la riva che va e viene e i cerchi delle gocce."""

    RADIUS = 6.5
    WIDTH = 3.4
    SIZE = (int(RADIUS * PPU) + 40, 72)
    ORIGIN = (16, 36)
    INTRO = 0.45
    LOOP = 0.8
    SECONDS = 1.6
    FLAT = True
    PREVIEW = "water"
    DROPS = ((20, -12, 0.0), (44, 10, 0.4), (66, -6, 0.15), (84, 14, 0.65), (34, 2, 0.8), (92, -16, 0.5))

    def draw(self, frame):
        t = self.t
        _show, phase, gone = loop_times(self)
        length, half = self.RADIUS * PPU, self.WIDTH * PPU * 0.5
        run = 1.0 - (1.0 - clamp01(t / 0.34)) ** 1.6
        head = 4 + (length - 2) * run
        fade = 1.0 - gone
        x, y = frame.px, frame.py
        turn = np.arctan2(y / half, (x - length * 0.5) / (length * 0.5))
        # La riva: storta ma ferma, e respira piano.
        shore = 0.93 + 0.045 * np.sin(turn * 5 + 1.0) + 0.03 * np.sin(turn * 9 + 2.0) + 0.014 * math.sin(phase * math.tau) * np.sin(turn * 3)
        far = (np.abs((x - length * 0.5) / (length * 0.52)) ** 3 + np.abs(y / half) ** 3) ** (1.0 / 3.0) / shore
        wet = (far <= 1.0) & (x <= head)
        frame.fill(wet, 2, MAIN, 0.5 * fade)
        frame.fill(wet & (far <= 0.9), 3, MAIN, 0.55 * fade)
        frame.fill(wet & (far > 0.95), 5, MAIN, 0.9 * fade)
        # Le increspature: strisce corte che scorrono.
        ripple = np.sin(x * 0.22 - phase * math.tau) * np.sin(y * 0.5 + x * 0.05)
        frame.fill(wet & (far < 0.86) & (ripple > 0.84), 5, MAIN, 0.85 * fade)
        for dx, dy, when in self.DROPS:
            v = (phase - when) % 1.0
            if t > self.INTRO and v < 0.7 and dx < head:
                frame.ring(dx, dy, 1 + 7 * v, 1.0, 6, MAIN, (1.0 - v / 0.7) * fade, 0.8)
        crest = 1.0 - clamp01((t - 0.32) / 0.16)
        if crest > 0.0:
            behind = head - 7.0 * (np.abs(y) / half) ** 2 - x
            wave = (np.abs(y) <= half * 0.94) & (behind >= 0) & (behind < 15) & (x > -4)
            frame.fill(wave, 5, MAIN, crest)
            frame.fill(wave & (behind < 6 + 1.6 * np.sin(y * 0.7 + t * 18)), 7, MAIN, crest)
            for n in range(9):
                fy = -half * 0.9 + 1.8 * half * n / 8
                frame.disc(head - 7.0 * (abs(fy) / half) ** 2, fy, 2.4 + abs(math.sin(n * 1.7 + t * 9)), 7, MAIN, crest)


class FlashFlood3D:
    """Flash Flood: l'acqua a terra, e gli spruzzi che ne saltano a ogni giro."""

    RADIUS = FlashFlood.RADIUS
    GROUND = "flash_flood"
    BODY = None
    REPEAT = FlashFlood.LOOP

    @staticmethod
    def particles():
        r = Rng(902)
        out = Emitter()
        for _ in range(12):
            k = r.range(0.08, 0.95)
            out.add(GRIT, (k * FlashFlood.RADIUS * PPU, 2, r.range(-22, 22)), (r.range(-10, 30), r.range(40, 95), r.range(-16, 16)), r.range(0.22, 0.38), 1, step=r.pick([5, 6, 7]), delay=k * 0.34 + r.range(0.0, 0.3), bounce=False)
        return out


class MudPack(Effect):
    """Mud Pack: manate di fango saltano su da terra e si spalmano addosso a chi va protetto, dai piedi alle spalle; il volto resta fuori, poi la crosta si asciuga e si crepa."""

    RADIUS = 1.3
    SIZE = (76, 88)
    ORIGIN = (38, 68)
    SECONDS = 1.05
    PREVIEW = "earth"
    THROWS = ((-14, -2), (13, -3), (0, 3), (-19, -14), (19, -15), (-14, -25), (14, -26))

    def draw(self, frame):
        t = self.t
        fade = 1.0 - clamp01((t - 0.82) / 0.2)
        frame.ring(0, 0, 21 * ease_out(clamp01(t / 0.14)), 1.5, 3, MAIN, 0.8 * (1.0 - clamp01((t - 0.3) / 0.3)))
        # La crosta: una fascia sola, grossa ai piedi e sottile alle spalle, coi bordi a grumi.
        up = clamp01((t - 0.12) / 0.34)
        if up > 0.0:
            dx, dy = frame.px / 1.12, frame.py + 14
            dist, turn = np.hypot(dx, dy), np.arctan2(dx, dy)
            side = np.abs(turn)
            half = 7.6 - 1.7 * side
            lumps = 1.3 * np.sin(turn * 7 + 0.6) + 0.8 * np.sin(turn * 12 + 2.0)
            out, into = 18 + half + lumps, 18 - half + 0.8 * np.sin(turn * 9 + 1.0)
            there = side <= 2.35 * up + 0.12 * np.sin(dist * 0.9)
            frame.fill(there & (dist <= out + 1.3) & (dist >= into - 1.3), 1, MAIN, fade)
            body = there & (dist <= out) & (dist >= into) & (side <= 2.28 * up)
            frame.fill(body, 3, MAIN, fade)
            frame.fill(body & (dist >= into + 0.8) & (dist <= 18 + 0.5 * lumps), 4, MAIN, fade)
            dry = clamp01((t - 0.55) / 0.15)
            frame.fill(body & (dist >= into + 1.2) & (dist <= into + 3.2) & (np.sin(turn * 5) > 0.35), 6, MAIN, fade * (1.0 - dry))
            if dry > 0.0:
                for n in range(8):
                    way = (n - 3.5) * 0.56
                    c, s = math.cos(way), math.sin(way)
                    near, far = 18 - (6.4 - 1.5 * abs(way)), 18 + (7.0 - 1.6 * abs(way))
                    line = zigzag(910 + n, s * near * 1.12, c * near - 14, s * far * 1.12 + 2, c * far - 14, 2.2, 4)
                    for (ax, ay), (bx, by) in zip(line, line[1:]):
                        frame.line(ax, ay, bx, by, 1, MAIN, fade * dry)
        for n, (x, y) in enumerate(self.THROWS):
            v = (t - 0.045 * n) / 0.16
            if 0.0 <= v < 1.0:
                clod(frame, x * (1.5 - 0.5 * v), 3 + (y - 3) * v - 12 * math.sin(math.pi * v), 4.4, n)


class MudPack3D:
    """Mud Pack: il fango in piedi, l'anello a terra, gli schizzi e le briciole della crosta."""

    RADIUS = MudPack.RADIUS
    GROUND = "mud_pack3d_ground"
    BODY = "mud_pack3d_body"

    @staticmethod
    def particles():
        r = Rng(903)
        out = Emitter()
        for _ in range(16):
            turn = around(r)
            out.add(GRIT, (math.cos(turn) * 17, r.range(3, 26), math.sin(turn) * 11), (math.cos(turn) * r.range(20, 70), r.range(30, 90), math.sin(turn) * r.range(20, 50)), r.range(0.3, 0.5), r.pick([1, 2]), step=r.pick([2, 3, 4]), delay=r.range(0.12, 0.45), shadow=True)
        return out


class NectarTheft(Effect):
    """Nectar Theft: cinque viticci scattano a ventaglio con un bocciolo in punta, si attaccano, e lungo di loro le gocce di nettare tornano indietro."""

    RADIUS = 4.5
    ANGLE = 90.0
    SIZE = (96, 124)
    ORIGIN = (10, 62)
    SECONDS = 0.8
    FLAT = True
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU * 0.93
        half = math.radians(self.ANGLE * 0.5) * 0.84
        back = clamp01((t - 0.5) / 0.26)
        order = (0, 4, 1, 3, 2)
        for n in order:
            aim = -half + 2 * half * n / 4
            late = 0.02 * abs(n - 2)
            far = reach * (1.0 - 0.1 * (n % 2)) * ease_out(clamp01((t - late) / 0.13)) * (1.0 - back ** 2)
            if far < 5:
                continue
            sway = (3.0 + 3.0 * math.sin(t * 22 + n)) * (1 if n % 2 else -1)
            points = []
            for k in range(15):
                u = k / 14
                bend = sway * math.sin(u * math.pi * 1.6)
                points.append((math.cos(aim) * far * u - math.sin(aim) * bend, math.sin(aim) * far * u + math.cos(aim) * bend))
            for wide, step in ((1.9, 1), (1.1, 3)):
                for k, ((ax, ay), (bx, by)) in enumerate(zip(points, points[1:])):
                    capsule(frame, ax, ay, bx, by, wide * (1.0 - 0.45 * k / 14), step)
            for (ax, ay), (bx, by) in zip(points, points[1:]):
                frame.line(ax, ay, bx, by, 5)
            x, y = points[-1]
            open_ = clamp01((t - late - 0.12) / 0.08)
            # Il bocciolo: tre petali che si chiudono sulla preda.
            for lean in (-0.75, 0.75, 0.0):
                turn = aim + lean * (1.25 - 0.55 * open_)
                px, py = x + math.cos(turn) * 6, y + math.sin(turn) * 6
                capsule(frame, x, y, px, py, 2.9, 2)
                capsule(frame, x, y, px, py, 1.9, 5)
                frame.put(px, py, 7)
            for drop in range(3):
                v = (t - 0.2 - late - 0.09 * drop) / 0.26
                if 0.0 <= v < 1.0:
                    dx, dy = points[int((1.0 - v) * 14)]
                    frame.disc(dx, dy, 3.1, 4)
                    frame.disc(dx, dy, 2.1, 6)
                    frame.disc(dx - 0.6, dy - 0.6, 0.9, 7)
                    frame.glow(dx, dy, 8.0, 0.3)
        if t > 0.42:
            frame.glow(3, 0, 16.0, 0.7 * math.sin(clamp01((t - 0.42) / 0.34) * math.pi))


def nectar_bits():
    r = Rng(904)
    out = Emitter()
    for _ in range(18):
        a, far = r.range(-0.7, 0.7), r.range(30, 66)
        pull = far / r.range(0.4, 0.55)
        out.add(EMBER, (math.cos(a) * far, r.range(8, 18), math.sin(a) * far), (-math.cos(a) * pull, r.range(-6, 24), -math.sin(a) * pull), r.range(0.3, 0.42), step=r.pick([6, 7]), delay=r.range(0.18, 0.34), bounce=False)
    for _ in range(9):
        a = r.range(-0.7, 0.7)
        out.add(GRIT, (math.cos(a) * 62, 10, math.sin(a) * 62), (r.range(-30, 40), r.range(30, 80), r.range(-40, 40)), r.range(0.25, 0.45), 1, step=r.pick([3, 4]), delay=0.13)
    return out


class Crosswind(Effect):
    """Crosswind: due venti si incrociano attorno a chi va protetto: due spire inclinate, una per verso, che girandogli attorno si stringono."""

    RADIUS = 1.4
    SIZE = (88, 92)
    ORIGIN = (44, 68)
    SECONDS = 0.95
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        come = ease_out(clamp01(t / 0.16))
        fade = 1.0 - clamp01((t - 0.68) / 0.24)
        frame.ring(0, 0, 25 - 4 * come, 1.2, 4, MAIN, 0.8 * fade * come)
        bands = ((1.0, 3), (0.72, 5), (0.36, 7))
        for n, way in enumerate((1, -1)):
            for level, late in ((-9, 0.0), (-22, 0.33)):
                turn = t * 2.7 + late + 0.21 * n
                rx = (26 - 0.12 * abs(level + 9)) * (1.35 - 0.35 * come)
                hold = frame.px
                # L'altro vento e' lo stesso allo specchio: gira al contrario.
                frame.px = frame.px * way
                coil(frame, level, rx, 8.5, 6.0, turn, 0.62, come * fade, bands, 0.34)
                frame.px = hold
        for n in range(5):
            v = (t * 1.7 + n * 0.2) % 1.0
            way = 1 if n % 2 else -1
            turn = way * v * math.tau + n
            if math.sin(turn) > -0.2:
                x, y = math.cos(turn) * 28, -6 - 24 * v + math.sin(turn) * 7
                capsule(frame, x - 3 * way, y + 1, x + 3 * way, y - 1, 1.0, 7, MAIN, fade * come)


class Crosswind3D:
    """Crosswind: le due spire in piedi, l'anello a terra, foglie e fili d'aria che girano via."""

    RADIUS = Crosswind.RADIUS
    GROUND = "crosswind3d_ground"
    BODY = "crosswind3d_body"

    @staticmethod
    def particles():
        r = Rng(905)
        out = Emitter()
        for n in range(20):
            turn, way = around(r), 1 if n % 2 else -1
            push = r.range(50, 110) * way
            out.add(SPARK, (math.cos(turn) * 22, r.range(3, 30), math.sin(turn) * 22), (-math.sin(turn) * push, r.range(6, 40), math.cos(turn) * push), r.range(0.2, 0.4), delay=r.range(0.05, 0.6))
        return out


class JumpStart(Effect):
    """Jump Start: due morsetti si attaccano ai fianchi di chi va svegliato, la scossa gli salta da uno all'altro ad arco e gli riparte un battito: tre anelli e le crocette della cura."""

    RADIUS = 1.4
    SIZE = (88, 96)
    ORIGIN = (44, 74)
    SECONDS = 0.95
    CLAMP = 0.14
    PREVIEW = "fire"

    @staticmethod
    def jaw(frame, x, y, side, open_, alpha):
        """Un morsetto coi denti, con un pezzo di cavo che se ne va in basso."""
        cable = [(x + side * 5, y), (x + side * 12, y + 3), (x + side * 16, y + 11), (x + side * 23, y + 15)]
        for (ax, ay), (bx, by) in zip(cable, cable[1:]):
            capsule(frame, ax, ay, bx, by, 1.7, 1, GREY, alpha)
            frame.line(ax, ay, bx, by, 4, GREY, alpha)
        for way in (-1, 1):
            tip = y + way * (1.5 + 5 * open_)
            capsule(frame, x + side * 7, y, x, y + way * (2.5 + 5.5 * open_), 2.6, 1, MAIN, alpha)
            capsule(frame, x + side * 7, y, x, y + way * (2.5 + 5.5 * open_), 1.6, 5, MAIN, alpha)
            frame.put(x - side, tip, 7, MAIN, alpha)

    def draw(self, frame):
        t = self.t
        u = t - self.CLAMP
        come = clamp01(t / self.CLAMP) ** 2
        fade = 1.0 - clamp01((t - 0.66) / 0.14)
        for side in (-1, 1):
            self.jaw(frame, side * (17 + 13 * (1.0 - come)), -14, side, 1.0 if u < 0 else max(0.0, 0.25 - u * 2), fade)
        if u < 0.0:
            return
        beat = int(t * 24)
        for n, (start, long) in enumerate(((0.0, 0.16), (0.2, 0.16), (0.4, 0.12))):
            v = (u - start) / long
            if 0.0 <= v < 1.0:
                arched = [(-15, -14), (-9, -26), (0, -31), (9, -26), (15, -14)]
                for k, (a, b) in enumerate(zip(arched, arched[1:])):
                    lightning(frame, 920 + 7 * beat + k, *a, *b, 4.0, 3, 2.0, 1.0 - 0.5 * v)
                lightning(frame, 960 + beat, -15, -13, 15, -13, 5.0, 5, 1.5, 1.0 - 0.5 * v)
                frame.glow(0, -16, 24.0, 0.7 * (1.0 - v))
            w = (u - start) / 0.3
            if 0.0 <= w < 1.0:
                frame.ring(0, 0, 8 + 14 * ease_out(w), 1.8 * (1 - w) + 0.6, 6, MAIN, 1.0 - w)
        for n, x in enumerate((-10, 9, -1)):
            v = (u - 0.3 - 0.09 * n) / 0.38
            if 0.0 <= v < 1.0:
                y = -24 - 15 * ease_out(v)
                for ends in ((x - 3, y, x + 3, y), (x, y - 3, x, y + 3)):
                    capsule(frame, *ends, 1.7, 3, MAIN, 1.0 - v ** 2)
                for ends in ((x - 3, y, x + 3, y), (x, y - 3, x, y + 3)):
                    capsule(frame, *ends, 0.8, 7, MAIN, 1.0 - v ** 2)


class JumpStart3D:
    """Jump Start: morsetti e scossa in piedi, i battiti a terra, le scintille."""

    RADIUS = JumpStart.RADIUS
    GROUND = "jump_start3d_ground"
    BODY = "jump_start3d_body"
    LIGHT = (0.8, 1.7, JumpStart.CLAMP, 0.5)

    @staticmethod
    def particles():
        r = Rng(906)
        out = Emitter()
        for late in (0.0, 0.2, 0.4):
            for _ in range(8):
                side = r.sign()
                out.add(SPARK, (side * 15, 14, r.range(-3, 3)), (side * r.range(10, 90), r.range(20, 110), r.range(-60, 60)), r.range(0.12, 0.28), delay=JumpStart.CLAMP + late)
        return out


class ChargeTaken(Effect):
    """La carica che un nemico perde: uno schiocco, e la scintilla se ne va in alto."""

    RADIUS = 0.7
    SIZE = (40, 56)
    ORIGIN = (20, 44)
    SECONDS = 0.45
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        left = 1.0 - clamp01(t / 0.16)
        star(frame, 0, -11, 9 * left)
        frame.ring(0, 0, 4 + 9 * ease_out(clamp01(t / 0.25)), 1.1, 5, MAIN, 1.0 - clamp01(t / 0.3))
        v = clamp01((t - 0.05) / 0.36)
        y = -11 - 22 * v * v
        alpha = 1.0 - clamp01((v - 0.7) / 0.3)
        bolt = zigzag(930 + int(t * 24), 0, y + 7, 0, y - 6, 3.0, 4)
        for wide, step in ((1.9, 3), (1.0, 6)):
            for (ax, ay), (bx, by) in zip(bolt, bolt[1:]):
                capsule(frame, ax, ay, bx, by, wide, step, MAIN, alpha)
        frame.glow(0, y, 11.0, 0.6 * alpha)


class ChargeTaken3D:
    """La carica che un nemico perde."""

    RADIUS = ChargeTaken.RADIUS
    GROUND = "charge_taken3d_ground"
    BODY = "charge_taken3d_body"

    @staticmethod
    def particles():
        r = Rng(907)
        out = Emitter()
        for _ in range(7):
            turn = around(r)
            out.add(SPARK, (0, 11, 0), (math.cos(turn) * r.range(20, 70), r.range(20, 90), math.sin(turn) * 50), r.range(0.1, 0.22))
        return out


class Shrapnel(Effect):
    """Shrapnel: un barattolo di ferro cade, si gonfia e scoppia: la lamiera si apre a raggiera in schegge storte, grandi e piccole."""

    RADIUS = 2.0
    SIZE = (100, 108)
    ORIGIN = (50, 72)
    SECONDS = 0.7
    BURST = 0.12
    PREVIEW = "plain"

    def draw(self, frame):
        t = self.t
        u = t - self.BURST
        reach = self.RADIUS * PPU * 0.94
        if u < 0.0:
            v = t / self.BURST
            y = -30 * (1.0 - v) - 7
            swell = 1.0 + 0.25 * v
            for grow, step in ((1.2, 0), (1.0, 3)):
                capsule(frame, -3.5 * swell, y, 3.5 * swell, y, 5.2 * grow * swell, step, GREY)
            capsule(frame, -2.5, y - 2.4, 2.5, y - 2.4, 1.3, 6, GREY)
            frame.line(0, y - 5, 0, y + 5, 1, GREY)
            return
        out = ease_out(clamp01(u / 0.16))
        fade = 1.0 - clamp01((u - 0.36) / 0.2)
        frame.ring(0, 0, reach * out, 1.6, 6, GREY, 0.95 * (1.0 - clamp01((u - 0.1) / 0.3)))
        # La fiammata dello scoppio, corta, dietro alle schegge.
        glow = 1.0 - clamp01(u / 0.14)
        for grow, step in ((1.0, 3), (0.7, 5), (0.4, 7)):
            frame.disc(0, -8, 13 * grow * glow, step, WARM, 1.0)
        frame.glow(0, -8, 28.0, 0.9 * glow)
        pieces = []
        for n in range(13):
            turn = math.tau * (n + 0.3 * math.sin(n * 3.1)) / 13
            far = reach * (0.86 if n % 2 else 0.6) * out
            x, y = math.cos(turn) * far, math.sin(turn) * far * GROUND
            high = 13 * math.sin(math.pi * clamp01(u / 0.34)) * (1.4 if n % 3 == 0 else 0.8)
            aim = math.atan2(math.sin(turn) * GROUND - 0.55 * (1.0 - clamp01(u / 0.3)), math.cos(turn))
            pieces.append((y, x, y - high - 3, (11, 7.5, 9)[n % 3], (3.0, 2.2, 2.6)[n % 3], aim))
        for _y, x, y, tall, wide, aim in sorted(pieces):
            shard(frame, x, y, tall, wide, aim, fade)


class Shrapnel3D:
    """Shrapnel: lo scoppio in piedi, l'anello a terra, schegge e fumo."""

    RADIUS = Shrapnel.RADIUS
    GROUND = "shrapnel3d_ground"
    BODY = "shrapnel3d_body"
    LIGHT = (0.8, 1.8, Shrapnel.BURST, 0.2)

    @staticmethod
    def particles():
        r = Rng(908)
        out = Emitter()
        for _ in range(26):
            turn, push = around(r), r.range(60, 170)
            out.add(GRIT, (0, 7, 0), (math.cos(turn) * push, r.range(30, 170), math.sin(turn) * push), r.range(0.3, 0.6), r.pick([1, 2]), GREY, step=r.pick([4, 5, 7]), delay=Shrapnel.BURST, shadow=True)
        for _ in range(12):
            turn, push = around(r), r.range(60, 160)
            out.add(SPARK, (0, 9, 0), (math.cos(turn) * push, r.range(10, 120), math.sin(turn) * push), r.range(0.1, 0.24), ramp=WARM, delay=Shrapnel.BURST)
        return out


class Splinters(Lasting):
    """Un mucchio di schegge: lame storte piantate a terra, e ogni tanto una luccica."""

    RADIUS = 0.9
    SIZE = (44, 44)
    ORIGIN = (22, 30)
    INTRO = 0.16
    LOOP = 0.8
    SECONDS = 1.2
    PREVIEW = "plain"
    BITS = ((-9, -3, 8, 2.0, -2.0), (7, -5, 9, 2.2, -1.1), (-2, 0, 11, 2.6, -1.75), (10, 3, 7, 1.9, -1.2), (-8, 5, 7, 2.0, -2.2), (2, 6, 8, 2.1, -1.4))

    def draw(self, frame):
        _show, phase, gone = loop_times(self)
        up = ease_out(clamp01(self.t / self.INTRO))
        fade = 1.0 - gone
        frame.ring(0, 0, self.RADIUS * PPU * 0.95, 0.9, 4, GREY, 0.55 * fade)
        for n, (x, y, tall, wide, turn) in enumerate(self.BITS):
            shard(frame, x, y, tall * up, wide, turn, fade)
            lit = (phase * 6 - n) % 6
            if lit < 0.8 and self.t > self.INTRO:
                star(frame, x + math.cos(turn) * tall * 0.7, y + math.sin(turn) * tall * 0.7, 3 * (1 - lit), 7, GREY, fade)


class Splinters3D:
    """Un mucchio di schegge: le lame in piedi, il bordo a terra."""

    RADIUS = Splinters.RADIUS
    GROUND = "splinters3d_ground"
    BODY = "splinters3d_body"
    REPEAT = Splinters.LOOP

    @staticmethod
    def particles():
        r = Rng(909)
        out = Emitter()
        for _ in range(4):
            out.add(SPARK, (r.range(-9, 9), 5, r.range(-7, 7)), (r.range(-20, 20), r.range(20, 60), r.range(-20, 20)), r.range(0.1, 0.2), ramp=GREY, delay=r.range(0.0, 0.7))
        return out


class Scapegoat(Effect):
    """Scapegoat: due corna ritorte crescono sopra a chi viene incolpato, e da tutto intorno quattro punte si girano verso di lui."""

    RADIUS = 1.5
    SIZE = (88, 100)
    ORIGIN = (44, 76)
    SECONDS = 1.0
    PREVIEW = "nature"

    @staticmethod
    def horns(frame, x, y, size, grown, alpha=1.0):
        """Due corna di capra: escono dalla fronte, si allargano e si riavvolgono in fuori."""
        for side in (-1, 1):
            points = []
            for k in range(int(20 * grown) + 1):
                u = k / 20
                turn = -math.pi - 0.5 + 5.0 * u
                far = size * (0.6 - 0.38 * u)
                points.append((x + side * (size * 0.74 + math.cos(turn) * far), y - size * 0.3 + math.sin(turn) * far * 1.1, size * 0.18 * (1.0 - 0.78 * u)))
            for less, shift, step in ((1.0, 0.0, 1), (0.72, 0.16, 3), (0.34, 0.4, 6)):
                for px, py, r in points:
                    frame.disc(px - r * shift, py - r * shift, max(r * less, 0.6), step, MAIN, alpha)
            for k, (px, py, r) in enumerate(points):
                if k % 4 == 2:
                    frame.line(px - r * 0.8, py - r * 0.3, px + r * 0.8, py + r * 0.3, 1, MAIN, alpha)

    def draw(self, frame):
        t = self.t
        fade = 1.0 - clamp01((t - 0.78) / 0.2)
        frame.ring(0, 0, 23 - 9 * ease_out(clamp01((t - 0.12) / 0.2)), 1.6, 5, MAIN, fade * clamp01(t / 0.06))
        for n in range(4):
            turn = math.tau * n / 4 + 0.6
            v = clamp01((t - 0.1 - 0.03 * n) / 0.16)
            far = 34 - 14 * v ** 2 + 2 * math.sin(t * 16 + n) * (v >= 1.0)
            x, y = math.cos(turn) * far, math.sin(turn) * far * GROUND - 3
            c, s = -math.cos(turn), -math.sin(turn) * GROUND
            for grow, step in ((1.0, 1), (0.72, 4), (0.36, 7)):
                long, wide = 8 * grow, 4.4 * grow
                frame.tri(x - s * wide, y + c * wide, x + s * wide, y - c * wide, x + c * long, y + s * long, step, MAIN, fade * clamp01(v * 4))
        drop = 9 * (1.0 - ease_out(clamp01(t / 0.2)))
        self.horns(frame, 0, -25 - drop, 19, ease_out(clamp01(t / 0.32)), fade)
        if 0.3 < t < 0.42:
            star(frame, 0, -30, 9 - 70 * (t - 0.3))
            frame.glow(0, -28, 22.0, 0.7)


class Scapegoat3D:
    """Scapegoat: corna e punte in piedi, l'anello a terra, il viola che cola."""

    RADIUS = Scapegoat.RADIUS
    GROUND = "scapegoat3d_ground"
    BODY = "scapegoat3d_body"

    @staticmethod
    def particles():
        r = Rng(910)
        out = Emitter()
        for _ in range(14):
            out.add(EMBER, (r.range(-14, 14), r.range(24, 38), r.range(-5, 5)), (r.range(-14, 14), r.range(-30, 10), r.range(-14, 14)), r.range(0.35, 0.6), step=r.pick([4, 5, 6]), delay=r.range(0.15, 0.5), bounce=False)
        return out


TWO_SHEETS = {}
TWO_VOLUMES = {}
for _name, _sheet, _volume in (("backdraft", Backdraft, Backdraft3D), ("mud_pack", MudPack, MudPack3D), ("crosswind", Crosswind, Crosswind3D),
                               ("jump_start", JumpStart, JumpStart3D), ("charge_taken", ChargeTaken, ChargeTaken3D), ("shrapnel", Shrapnel, Shrapnel3D),
                               ("splinters", Splinters, Splinters3D), ("scapegoat", Scapegoat, Scapegoat3D)):
    TWO_SHEETS[_name] = _sheet
    TWO_SHEETS[_name + "3d_ground"] = part(_sheet, "ground")
    TWO_SHEETS[_name + "3d_body"] = part(_sheet, "body")
    TWO_VOLUMES[_name + "3d"] = _volume
TWO_SHEETS["flash_flood"] = FlashFlood
TWO_VOLUMES["flash_flood3d"] = FlashFlood3D
TWO_SHEETS["nectar_theft"] = NectarTheft
TWO_SHEETS["nectar_theft3d_one"] = stood(NectarTheft)
TWO_VOLUMES["nectar_theft3d"] = span_volume("NectarTheft3D", NectarTheft.__doc__, "nectar_theft3d_one", NectarTheft.RADIUS, 11, 4.0, nectar_bits, None)

TWO_LINKS = {
    "fire/backdraft": "backdraft", "water/flash_flood": "flash_flood", "earth/mud_pack": "mud_pack", "nature/nectar_theft": "nectar_theft",
    "air/crosswind": "crosswind", "lightning/jump_start": "jump_start", "metal/shrapnel": "shrapnel", "corruption/scapegoat": "scapegoat",
}
# Le schegge a terra e la carica tolta: campo shed_sheet delle due mosse.
TWO_SHED = {"metal/shrapnel": "splinters", "lightning/jump_start": "charge_taken"}
TWO_EXTRA_LIBRARY = list(TWO_SHED.values())


# ---------------------------------------------------------------------------
# Nel duello, addosso al boss
# ---------------------------------------------------------------------------

class BackdraftHit(Shot):
    """Backdraft: il fuoco nasce alle spalle del boss, gli passa addosso piegato all'indietro e viene risucchiato verso chi l'ha chiamato; lui resta acceso."""

    SIZE = (210, 150)
    ORIGIN = (110, 138)
    BITE = 0.2
    SECONDS = 1.1

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        # Il risucchio: fili d'aria dritti verso la bocca.
        for n in range(9):
            y = -10 - 10 * n
            v = (t - 0.015 * (n * 4 % 9)) / 0.22
            if 0.0 < v < 1.4:
                x0 = 84 - 150 * v
                frame.line(min(x0 + 46, 88), y, max(x0, -88), y + (MUZZLE[1] - y) * clamp01(v) * 0.4, lambda s: 3 + int(s * 3), MAIN, 0.8 * (1.0 - v / 1.4))
        k = ease_out(clamp01(t / self.BITE))
        pull = clamp01((u - 0.16) / 0.3)
        # Le lingue che lo scavalcano da destra a sinistra.
        for n, (y0, y1, wide, late) in enumerate(((-24, -20, 19, 0.0), (-84, -30, 17, 0.03), (-54, -16, 24, 0.015))):
            v = clamp01((t - late) / (self.BITE + 0.04))
            stream(frame, (66 - 8 * n, y0), (-74, y1), wide, wide * 0.4, v, pull, 9.0 * (n - 1), HOT, 5.0, t * 22 + n, 1.0)
        if u > 0.0:
            burn = 1.0 - clamp01((u - 0.55) / 0.3)
            for n, (x, y, tall) in enumerate(((0, -72, 34), (14, -52, 40), (-14, -46, 38), (2, -30, 40), (-24, 2, 40), (22, 2, 46), (0, 4, 36))):
                for r, step in ((6.4, 2), (4.8, 4), (3.0, 5)):
                    frame.disc(x, y - 1, r * (0.4 + 0.6 * burn), step, MAIN, alpha if y < 0 else 0.0)
                flame(frame, x, y, 11, tall * ease_out(clamp01((u - 0.02 * n) / 0.12)) * (0.4 + 0.6 * burn), t, n * 1.3, alpha)
        pop(frame, 0, CHEST, u, 26, 46.0)
        frame.glow(0, CHEST, 50.0, 0.35 * k * alpha)

    @staticmethod
    def particles():
        return join(spray(921, 40, 30, 46, (30, 110), (-10, 110), 0.12, EMBER, side=-190, steps=(5, 6, 7), life=(0.3, 0.55), size=(1, 2)), spray(922, 20, 0, 50, (10, 50), (50, 130), 0.4, EMBER, steps=(6, 7), life=(0.4, 0.8), size=(1, 2)))


class FlashFloodHit(Shot):
    """Flash Flood: un muro d'acqua stretto gli piomba sulle gambe, si alza a ventaglio e ricade; attorno ai piedi l'acqua non se ne va."""

    SIZE = (230, 150)
    ORIGIN = (115, 132)
    BITE = 0.15
    SECONDS = 1.2
    FADE = 0.3
    PREVIEW = "water"

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        x, y = frame.px, frame.py
        # La pozza che resta: larga, bassa, con la riva chiara.
        grown = ease_out(clamp01((t - 0.08) / 0.3))
        if grown > 0.05:
            turn = np.arctan2((y - 3) / 15, x / 88)
            far = (np.abs(x / (90 * grown)) ** 2.6 + np.abs((y - 3) / (15 * grown)) ** 2.6) ** (1 / 2.6) / (0.95 + 0.035 * np.sin(turn * 5 + 1) + 0.02 * np.sin(turn * 3 + t * 5))
            frame.fill(far <= 1.0, 3, MAIN, 0.95 * alpha)
            frame.fill((far <= 1.0) & (far > 0.9), 6, MAIN, alpha)
            frame.fill((far <= 0.86) & (np.sin(x * 0.16 + t * 7) * np.sin((y - 2) * 0.9) > 0.6), 5, MAIN, alpha)
            for n, (dx, when) in enumerate(((-52, 0.3), (44, 0.42), (8, 0.55), (-20, 0.7), (62, 0.78))):
                v = (t - when) / 0.34
                if 0.0 < v < 1.0:
                    oval(frame, dx, 3, 3 + 17 * v, 1 + 4.5 * v, 1.2, 7, MAIN, (1 - v) * alpha)
        if u < 0.02:
            stream(frame, (MUZZLE[0] - 10, -4), (0, -18), 16, 46, clamp01(t / self.BITE), clamp01((t - 0.1) / 0.3), 0.0, COOL, 3.0, t * 30)
        elif u < 0.6:
            # Il ventaglio: getti che si aprono e ricadono di lato.
            fall = clamp01(u / 0.55)
            state = np.random.RandomState(927)
            for n in range(11):
                s = (n - 5) / 5 + state.uniform(-0.09, 0.09)
                high = (84 - 46 * abs(s)) * state.uniform(0.6, 1.1) * math.sin(math.pi * (0.18 + 0.82 * fall)) / 0.95
                tip = (s * (34 + 48 * fall), -high)
                base = (s * 26, 0)
                wide = state.uniform(9, 17) * (1.0 - 0.6 * fall)
                stream(frame, base, tip, wide * 0.7, wide, 1.0, 0.75 * fall, 5.0 * s, COOL, 1.5, t * 20 + n, 1.0 - clamp01((fall - 0.8) / 0.2))
                if fall < 0.9:
                    frame.disc(*tip, 3.4 * (1.0 - 0.5 * fall), 7, MAIN)
        pop(frame, 0, -26, u, 24, 42.0)

    @staticmethod
    def particles():
        return join(spray(923, 44, 0, 14, (40, 130), (70, 230), 0.15, side=20, steps=(5, 6, 7), size=(1, 2), life=(0.4, 0.8)), spray(924, 16, 0, 4, (30, 90), (30, 80), 0.6, steps=(6, 7), life=(0.2, 0.4)))


class NectarHit(Hit):
    """Nectar Theft: tre viticci gli si piantano nel petto coi boccioli aperti e bevono: grosse gocce lucide gli escono e scendono lungo i gambi."""

    BITE = 0.12
    SECONDS = 1.05
    PREVIEW = "nature"
    ENDS = ((-6, -74), (10, -50), (-4, -28))

    def draw(self, frame):
        t, u = self.t, self.after()
        back = clamp01((t - 0.82) / 0.2) ** 2
        for n, (ex, ey) in enumerate(self.ENDS):
            head = ease_out(clamp01((t - 0.015 * n) / self.BITE)) * (1.0 - back)
            sx, sy = MUZZLE[0] - 6, MUZZLE[1] - 6 + 6 * n
            points = []
            for k in range(int(30 * head) + 1):
                v = k / 30
                bend = (16 - 14 * n) * math.sin(math.pi * v) + 3.5 * math.sin(v * 9 - t * 12 + n)
                points.append((sx + (ex - sx) * v, sy + (ey - sy) * v - bend))
            if len(points) < 3:
                continue
            for less, shift, step in ((1.0, 0.0, 1), (0.68, 0.15, 3), (0.28, 0.45, 5)):
                for k, (x, y) in enumerate(points):
                    r = 4.6 - 1.6 * k / 30
                    frame.disc(x, y - r * shift, max(r * less, 0.8), step)
            for k in range(5, len(points) - 3, 8):
                # Le foglioline.
                x, y = points[k]
                way = -1 if (k // 8) % 2 else 1
                frame.tri(x - 4, y, x + 4, y, x + 3, y + way * 10, 2)
                frame.tri(x - 2, y, x + 3, y, x + 3, y + way * 7, 5)
            x, y = points[-1]
            if u > 0.0:
                gulp = 1.0 + 0.14 * math.sin(u * 26 + n)
                for m in range(6):
                    turn = math.tau * m / 6 + 0.4 * n
                    px, py = x + math.cos(turn) * 9 * gulp, y + math.sin(turn) * 9 * gulp
                    for less, step in ((1.0, 1), (0.76, 4), (0.42, 6)):
                        capsule(frame, x, y, px, py, 5.6 * less, step)
                frame.disc(x, y, 5.0, 2)
                frame.disc(x, y, 3.4 * gulp, 7)
            for drop in range(4):
                v = (u - 0.08 - 0.13 * drop - 0.03 * n) / 0.3
                if 0.0 <= v < 1.0:
                    dx, dy = points[int((1.0 - v) * (len(points) - 1))]
                    for r, step in ((6.4, 2), (5.0, 5), (3.2, 6)):
                        frame.disc(dx, dy, r, step)
                    frame.disc(dx - 1.6, dy - 1.8, 1.7, 7)
                    frame.glow(dx, dy, 15.0, 0.35)
        pop(frame, 0, CHEST, u, 20, 38.0)

    @staticmethod
    def particles():
        return join(spray(925, 20, 0, 52, (40, 110), (-20, 120), 0.12, GRIT, steps=(2, 3, 5), size=(1, 2), life=(0.3, 0.6)), spray(926, 22, -10, 46, (10, 50), (-10, 50), 0.3, EMBER, steps=(6, 7), side=-80, life=(0.3, 0.55), size=(1, 2)))


class ShrapnelHit(Shot):
    """Shrapnel: il barattolo di ferro vola addosso al boss e gli scoppia sul petto: la lamiera si apre a raggiera e le schegge piovono a terra."""

    SIZE = (210, 176)
    ORIGIN = (105, 160)
    BITE = 0.18
    SECONDS = 1.15
    PREVIEW = "plain"
    AT = (-6, CHEST - 2)

    def draw(self, frame):
        u = self.after()
        x0, y0 = self.AT
        if u < 0.0:
            v = self.flight()
            x = MUZZLE[0] + (x0 - 14 - MUZZLE[0]) * v
            y = MUZZLE[1] - 8 + (y0 - MUZZLE[1] + 8) * v - 22 * math.sin(math.pi * v)
            turn = self.t * 16
            c, s = math.cos(turn), math.sin(turn)
            for wide, step in ((10.5, 0), (8.8, 3)):
                capsule(frame, x - c * 7, y - s * 7, x + c * 7, y + s * 7, wide, step, GREY)
            capsule(frame, x - c * 6 + s * 4, y - s * 6 - c * 4, x + c * 6 + s * 4, y + s * 6 - c * 4, 2.0, 6, GREY)
            for k in (-4, 4):
                frame.line(x + c * k - s * 8, y + s * k + c * 8, x + c * k + s * 8, y + s * k - c * 8, 1, GREY)
            return
        fade = 1.0 - clamp01((u - 0.72) / 0.22)
        glow = 1.0 - clamp01(u / 0.2)
        for grow, step in ((1.0, 3), (0.72, 5), (0.42, 7)):
            frame.disc(x0, y0, 34 * grow * glow ** 0.7 * min(1.0, 0.5 + u * 12), step, WARM)
        if u < 0.32:
            left = 1.0 - u / 0.32
            oval(frame, x0, y0, 20 + 62 * (1 - left), 22 + 62 * (1 - left), 5 * left + 1, 6, GREY, left)
        state = np.random.RandomState(931)
        for n in range(17):
            turn = math.tau * (n + state.uniform(-0.3, 0.3)) / 17
            force, tall, wide = state.uniform(120, 230), state.uniform(16, 29), state.uniform(4.5, 7.5)
            v = min(u, 0.75)
            x = x0 + math.cos(turn) * (10 + force * (1 - math.exp(-5 * v)) / 3.4)
            y = y0 + math.sin(turn) * (10 + force * (1 - math.exp(-5 * v)) / 3.4) + 190 * v * v
            aim = turn + state.uniform(-2, 2) * v * 2
            floor = -2 + state.uniform(-3, 5)
            if y > floor:
                # Piantate a terra.
                y, aim = floor, -math.pi / 2 + state.uniform(-0.5, 0.5)
            shard(frame, x, y, tall, wide, aim, fade)
        frame.glow(x0, y0, 60.0, 0.8 * glow)
        pop(frame, x0, y0, u, 32, 54.0)

    @staticmethod
    def particles():
        return join(spray(932, 40, -6, 54, (70, 200), (-40, 190), 0.18, GRIT, GREY, (4, 5, 7), size=(1, 2, 2), life=(0.4, 0.8)), spray(933, 26, -6, 54, (80, 210), (-40, 170), 0.18, ramp=WARM, life=(0.15, 0.32)))


class SplinterSnap(Snap):
    """Le schegge a terra: il boss ci mette il piede, le lame gli entrano da tutte le parti e saltano via."""

    SIZE = (150, 100)
    ORIGIN = (75, 86)
    PREVIEW = "plain"

    def draw(self, frame):
        out, _shut, alpha = self.times()
        u = self.t - self.BITE
        state = np.random.RandomState(941)
        for n in range(15):
            s = (n * 7 % 15) / 14 * 2 - 1
            tall, wide = state.uniform(15, 27), state.uniform(3.6, 5.6)
            x, y, turn = s * 56 + state.uniform(-3, 3), state.uniform(-3, 7), -math.pi / 2 + state.uniform(-0.55, 0.55)
            if u > 0.0 and abs(s) < 0.62:
                # Sotto il piede: scattano in su, storte, verso la gamba.
                v = clamp01(u / 0.12)
                turn += (-s * 0.9 - (turn + math.pi / 2)) * v
                x *= 1.0 - 0.32 * v
                y -= 9 * math.sin(math.pi * clamp01(u / 0.3))
            shard(frame, x, y, tall * out, wide, turn, alpha)
            if u < 0.0 and (self.t * 9 + n * 2) % 15 < 1:
                star(frame, x + math.cos(turn) * tall * 0.7, y + math.sin(turn) * tall * 0.7, 6, 7, GREY)
        for n, (x, y) in enumerate(((-12, -20), (13, -26), (0, -38))):
            w = u - 0.03 * n
            gash(frame, x - 14, y + 9, x + 14, y - 9, 6.0, 2.0, clamp01(w / 0.06), clamp01((w - 0.12) / 0.2), alpha, ((1.0, 4), (0.5, 7)))
            pop(frame, x, y, w, 18, 30.0)

    @staticmethod
    def particles():
        return join(spray(942, 26, 0, 12, (50, 150), (50, 180), Snap.BITE, GRIT, GREY, (4, 5, 7), size=(1, 2), life=(0.35, 0.7)), spray(943, 14, 0, 20, (50, 140), (10, 130), Snap.BITE, ramp=GREY))


class BoulderSnap(Snap):
    """Il masso rimasto li': il boss ci sbatte la gamba, il masso rotola via di un giro e lui perde l'appoggio."""

    SIZE = (180, 110)
    ORIGIN = (90, 92)
    PREVIEW = "earth"

    def draw(self, frame):
        out, _shut, alpha = self.times()
        u = self.t - self.BITE
        roll = ease_out(clamp01(u / 0.5)) if u > 0 else 0.0
        shake = 2.0 * math.sin(self.t * 70) if 0.0 < u < 0.12 else 0.0
        x = -10 + 52 * roll + shake
        y = -21 * out - 9 * math.sin(math.pi * clamp01(u / 0.26)) + 2
        frame.fill(np.hypot((frame.px - x) / 30, (frame.py - 3) / 6) <= 1.0, 1, MAIN, 0.7 * alpha)
        rock(frame, x, y, 23 * out, 0.4 + 2.4 * roll, 951, alpha)
        for n in range(3):
            # Il solco che si lascia dietro.
            sx = -22 + 16 * n
            if u > 0.05 * n and sx < x - 12:
                capsule(frame, sx - 6, 4, sx + 6, 5, 2.4, 1, MAIN, alpha)
                capsule(frame, sx - 5, 3, sx + 5, 3.4, 1.0, 5, MAIN, alpha)
        if u > 0.0:
            left = 1.0 - clamp01(u / 0.3)
            oval(frame, -14, -26, 14 + 34 * (1 - left), 10 + 24 * (1 - left), 4 * left + 1, 6, MAIN, left)
        pop(frame, -16, -30, u, 28, 44.0)

    @staticmethod
    def particles():
        return join(spray(952, 30, -8, 14, (50, 150), (30, 170), Snap.BITE, GRIT, steps=(2, 3, 5), side=50, size=(1, 2, 3), life=(0.4, 0.8)), spray(953, 12, 10, 4, (20, 60), (10, 40), Snap.BITE + 0.15, DUST, GREY, (3, 4), side=30, size=(3, 4), life=(0.4, 0.7)))


# Le risposte corte, mentre il boss e' ancora li' che attacca: niente rincorsa.

class MudAnswer(Hit):
    """Mud Pack: la crosta si rompe e gli finisce tutta addosso: cinque manate che si spiaccicano e colano."""

    BITE = 0.03
    SECONDS = 0.75
    PREVIEW = "earth"
    PATS = ((-14, -62, 15), (15, -74, 12), (6, -44, 16), (-20, -36, 11), (22, -28, 10))

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        for n, (x, y, r) in enumerate(self.PATS):
            w = u - 0.025 * n
            if w < 0.0:
                continue
            slide = 16 * clamp01((w - 0.08) / 0.5)
            for grow, step in ((1.5, 1), (1.0, 3)):
                for m, dx in enumerate((-0.4, 0.35)):
                    capsule(frame, x + r * dx, y, x + r * dx, y + r * 0.7 + slide * (1.0 - 0.45 * m), (3.0 - m) * grow, step, MAIN, alpha)
            splat(frame, x, y, r * 1.35, n * 1.9, ease_out(clamp01(w / 0.08)), alpha)

    @staticmethod
    def particles():
        return spray(961, 30, 0, 52, (50, 150), (0, 150), 0.03, GRIT, steps=(1, 2, 3), size=(1, 2, 3), life=(0.35, 0.7))


class WindAnswer(Hit):
    """Crosswind: i due venti gli si chiudono sulla testa, uno per verso, e lo fanno girare."""

    BITE = 0.04
    SECONDS = 0.8
    PREVIEW = "water"

    def draw(self, frame):
        t, alpha = self.t, self.shown()
        come = ease_out(clamp01(t / 0.12))
        for n, (level, rx, way) in enumerate(((-86, 32, 1), (-68, 38, -1), (-48, 34, 1))):
            hold = frame.px
            frame.px = frame.px * way
            coil(frame, level, rx * (1.5 - 0.5 * come), 10, 10.0, t * 3.2 + n * 0.3, 0.7, alpha * come, COOL, 0.22)
            frame.px = hold
        for n in range(4):
            turn = t * 9 + math.tau * n / 4
            x, y = math.cos(turn) * 27, -100 + math.sin(turn) * 7
            if math.sin(turn) > -0.6:
                star(frame, x, y, 6, 7, MAIN, alpha)

    @staticmethod
    def particles():
        return join(spray(962, 16, 0, 80, (50, 130), (-10, 60), 0.04, side=90, life=(0.2, 0.4)), spray(963, 16, 0, 64, (50, 130), (-10, 60), 0.12, side=-90, life=(0.2, 0.4)))


class ChargeAnswer(Hit):
    """Jump Start: la corrente si stacca dal boss: tre saette gli escono dal petto e corrono via verso la squadra."""

    BITE = 0.03
    SECONDS = 0.6

    def draw(self, frame):
        t, u = self.t, self.after()
        beat = int(t * 24)
        for n, (x, y) in enumerate(((-4, -80), (12, -56), (-8, -32))):
            head, tail = clamp01((u - 0.04 * n) / 0.1), clamp01((u - 0.16 - 0.04 * n) / 0.22)
            if head <= tail:
                continue
            ax, ay = x + (MUZZLE[0] - x) * tail, y + (MUZZLE[1] - 14 - y) * tail
            bx, by = x + (MUZZLE[0] - x) * head, y + (MUZZLE[1] - 14 - y) * head
            lightning(frame, 970 + n * 9 + beat, ax, ay, bx, by, 9.0, 6, 3.2)
            frame.disc(bx, by, 5.0, 5)
            frame.disc(bx, by, 3.0, 7)
            frame.glow(bx, by, 20.0, 0.6)
            pop(frame, x, y, u - 0.04 * n, 20, 32.0)

    @staticmethod
    def particles():
        return spray(971, 26, 0, 52, (40, 130), (-20, 120), 0.03, side=-70, life=(0.15, 0.35))


class GoatAnswer(Hit):
    """Scapegoat: la colpa gli torna addosso: le corna gli spuntano sopra la testa e il viola gli cola sulle spalle."""

    BITE = 0.05
    SECONDS = 0.95
    FADE = 0.28
    PREVIEW = "nature"
    SIZE = (176, 160)
    ORIGIN = (88, 150)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        k = ease_out(clamp01(self.t / 0.24))
        drips = []
        for n, (x, late, long, wide) in enumerate(((-24, 0.0, 44, 5.0), (-9, 0.06, 64, 6.0), (8, 0.02, 52, 5.5), (24, 0.09, 40, 4.5))):
            run = ease_out(clamp01((u - late) / 0.42))
            if run <= 0.0:
                continue
            drips.append((x, -84 + 5 * abs(n - 1.5), long * run, wide))
        # Una colata sola: larga in alto, a gocce in fondo.
        for less, step in ((1.0, 1), (0.7, 3), (0.3, 5)):
            if drips and step < 5:
                for k in range(25):
                    s = k / 12 - 1
                    frame.disc(27 * s, -83 + 9 * s * s, (7.5 - 2.5 * abs(s)) * less, step, MAIN, alpha)
            for x, y0, long, wide in drips:
                for m in range(int(long / 2) + 1):
                    v = m * 2 / max(long, 1.0)
                    frame.disc(x + 1.6 * math.sin(m * 0.35 + x), y0 + m * 2, wide * less * (1.0 - 0.5 * math.sin(math.pi * v * 0.8)), step, MAIN, alpha)
                frame.disc(x, y0 + long, wide * 1.3 * less, step, MAIN, alpha)
        Scapegoat.horns(frame, 0, -88, 38, k, alpha)
        pop(frame, 0, -88, u, 22, 40.0)

    @staticmethod
    def particles():
        return spray(981, 26, 0, 78, (20, 70), (-60, 30), 0.1, EMBER, steps=(4, 5, 6), size=(1, 2), life=(0.35, 0.7))


TWO_HITS = {
    "fire/backdraft": ("backdraft_hit", BackdraftHit, "PULL"),
    "water/flash_flood": ("flash_flood_hit", FlashFloodHit, "TRIP"),
    "nature/nectar_theft": ("nectar_hit", NectarHit, "SQUEEZE"),
    "metal/shrapnel": ("shrapnel_hit", ShrapnelHit, "PUSH"),
}
TWO_MOMENTS = {
    "trigger_sheet": {"metal/shrapnel": ("splinter_snap", SplinterSnap, None), "earth/boulder_toss": ("boulder_snap", BoulderSnap, None)},
    "answer_sheet": {"earth/mud_pack": ("mud_answer", MudAnswer, None), "air/crosswind": ("wind_answer", WindAnswer, None),
                     "lightning/jump_start": ("charge_answer", ChargeAnswer, None), "corruption/scapegoat": ("goat_answer", GoatAnswer, None)},
}
