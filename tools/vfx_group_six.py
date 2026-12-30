"""I disegni del cuculo, del martin pescatore, dell'istrice e della lucciola (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss. I segni che restano sopra i nemici li disegna tools/sign_sprites.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, join, lightning, oval, pop, spray
from vfx_group_five import _parts, puff
from vfx_group_four import dashes, stroke, swirl
from vfx_line_volumes import burst, cone_point, dust_ring, fan, grit_up, stood
from vfx_lines import Effect, capsule, star, zigzag
from vfx_moves import span_volume
from vfx_volume import Emitter, around


# ---------------------------------------------------------------------------
# Pezzi
# ---------------------------------------------------------------------------

def gape(frame, x, y, size, open_, alpha=1.0, hot=0, lean=0.0):
    """Il becco spalancato di un pulcino visto di fronte: un rombo dagli angoli molli, con l'orlo chiaro, la gola scura e la lingua. open_ = 0-1."""
    if open_ <= 0.03:
        return
    wide, tall = size * (0.72 + 0.28 * open_), size * 1.05 * open_
    u, v = (frame.px - x - lean * (frame.py - y)) / wide, (frame.py - y) / tall
    dist = np.abs(u) ** 1.25 + np.abs(v) ** 1.25
    for limit, step in ((1.22, 1), (1.0, 5 + hot), (0.72, 3), (0.5, 1), (0.3, 0)):
        frame.fill(dist <= limit, step, MAIN, alpha)
    # La lingua, in basso.
    frame.fill((u / 0.3) ** 2 + ((v - 0.34) / 0.2) ** 2 <= 1.0, 5 + hot, MAIN, alpha)
    frame.fill((u / 0.16) ** 2 + ((v - 0.29) / 0.09) ** 2 <= 1.0, 7, MAIN, alpha)
    # Il riflesso sul bordo di sopra.
    frame.fill((np.abs(dist - 0.9) < 0.07) & (v < -0.1) & (u < 0.05), 7, MAIN, alpha)


def plume(frame, x, y, a, long, wide, alpha=1.0, hot=0, squash=1.0):
    """Una penna: la punta in (x, y), rivolta verso a. Il rachide chiaro e due barbe tagliate."""
    ca, sa = math.cos(a), math.sin(a) * squash
    many = max(int(long / 1.1), 6)
    for grow, step in ((1.0, 1), (0.72, 4 + hot)):
        for k in range(many + 1):
            u = k / many
            half = wide * grow * math.sin(math.pi * min(0.08 + 0.92 * u, 1.0) ** 0.7) ** 0.7
            if k % 5 == 3:
                half *= 0.62
            px, py = x - ca * long * u, y - sa * long * u
            capsule(frame, px + sa * half, py - ca * half * squash, px - sa * half, py + ca * half * squash, 0.8, step, MAIN, alpha)
    capsule(frame, x, y, x - ca * long * 1.12, y - sa * long * 1.12, 0.6, 7, MAIN, alpha)


def quill(frame, x, y, a, long, half, alpha=1.0, hot=0, squash=1.0):
    """Un aculeo d'istrice: sottile, a fasce chiare e scure, la punta in (x, y) rivolta verso a."""
    ca, sa = math.cos(a), math.sin(a) * squash
    back = (x - ca * long, y - sa * long)
    capsule(frame, *back, x, y, half + 0.8, 1, MAIN, alpha)
    for n in range(4):
        u, v = 0.1 + 0.23 * n, 0.1 + 0.23 * n + 0.13
        capsule(frame, x - ca * long * u, y - sa * long * u, x - ca * long * v, y - sa * long * v, half * (0.45 + 0.55 * v), 6 + (hot if n == 0 else 0), MAIN, alpha)
    frame.put(x, y, 7, MAIN, alpha)


def mirror(frame, x, y, wide, tall, shine, alpha=1.0, turn=0.0):
    """Una penna d'acciaio piantata, lucida come uno specchio: dritta, col taglio obliquo in cima; dentro ci si riflettono fasce chiare e scure. shine = 0-1 dove passa la luce; turn = quanto è girata di taglio."""
    wide = max(wide * abs(math.cos(turn)), 1.6)
    off, up = frame.px - x, (y - frame.py) / tall
    side = off / wide
    top = 0.86 + 0.14 * side
    foot = np.clip(up / 0.12, 0.35, 1.0)

    def body(grow):
        return (up >= -0.01) & (up <= top + grow / tall) & (np.abs(off) <= wide * foot + grow)

    inside = body(0.0)
    frame.fill(body(1.3), 1, MAIN, alpha)
    frame.fill(inside, 3, MAIN, alpha)
    slant = up + side * 0.16
    for low, high, step in ((0.1, 0.3, 5), (0.3, 0.36, 2), (0.5, 0.76, 5), (0.56, 0.68, 6)):
        frame.fill(inside & (slant > low) & (slant < high), step, MAIN, alpha)
    frame.fill(inside & (np.abs(slant - (shine * 1.5 - 0.25)) < 0.09), 7, MAIN, alpha)
    frame.fill(inside & (off < -wide * foot + 1.1), 7, MAIN, alpha)


def sheet(frame, x, y, inner, outer, tall, turn, squash, alpha=1.0, peaks=9, grown=1.0):
    """Una corona d'acqua (o d'aria) che si alza tutta intera: una parete che si apre verso l'alto, con le punte. Prima la parte dietro, scura, poi quella davanti, chiara."""
    slices = peaks * (6 if outer < 40 else 16)
    order = sorted(range(slices), key=lambda k: math.sin(math.tau * (k + 0.5) / slices))
    for k in order:
        a = math.tau * k / slices
        wave = 0.5 + 0.5 * math.cos(a * peaks + turn)
        c, s = math.cos(a), math.sin(a)
        # Davanti è più bassa: si deve vedere chi c'è dentro.
        high = tall * (0.42 + 0.58 * wave ** 1.6) * (1.0 if s < 0.25 or outer < 40 else 0.62)
        front = s > 0.0
        foot = (x + c * inner, y + s * inner * squash)
        lip = (x + c * (inner + (outer - inner) * (0.6 + 0.4 * wave)), y + s * outer * squash - high)
        half = math.pi * outer / slices * 1.25
        capsule(frame, *foot, *lip, half, (3 if front else 1) + (1 if wave > 0.55 else 0), MAIN, alpha)
        mid = (foot[0] + (lip[0] - foot[0]) * 0.55, foot[1] + (lip[1] - foot[1]) * 0.55)
        if wave > 0.4:
            capsule(frame, *mid, *lip, half * 0.7, 5 if front else 3, MAIN, alpha)
        capsule(frame, lip[0], lip[1], lip[0], lip[1] + 1.4, max(half * 0.55, 0.8), 7, MAIN, alpha * grown)


def flare(frame, x, y, size, turn, count=8, alpha=1.0, core=0.22):
    """Il lampo di una lanterna: un nocciolo tondo e raggi a punta, uno lungo e uno corto."""
    for n in range(count):
        a = turn + math.tau * n / count
        long = size * (1.0 if n % 2 == 0 else 0.58)
        nx, ny = -math.sin(a), math.cos(a)
        for half, step in ((size * 0.13, 4), (size * 0.075, 6)):
            frame.tri(x + nx * half, y + ny * half, x - nx * half, y - ny * half, x + math.cos(a) * long, y + math.sin(a) * long, step, MAIN, alpha)
    frame.disc(x, y, size * (core + 0.07), 5, MAIN, alpha)
    frame.disc(x, y, size * core, 7, MAIN, alpha)


def eyes(frame, x, y, gap, size, alpha=1.0):
    """Due occhi accesi nel buio, obliqui."""
    for side in (-1, 1):
        capsule(frame, x + side * gap, y - size * 0.35, x + side * (gap - size * 1.1), y + size * 0.35, size * 0.55, 5, MAIN, alpha)
        capsule(frame, x + side * (gap - size * 0.2), y - size * 0.2, x + side * (gap - size * 0.8), y + size * 0.2, size * 0.28, 7, MAIN, alpha)


# ---------------------------------------------------------------------------
# Il cuculo nella partita
# ---------------------------------------------------------------------------

class MawSnap(Effect):
    """Boccata: il becco spalancato si butta avanti e si chiude di scatto sul boccone; volano due piumini."""

    RADIUS = 2.4
    ANGLE = 80.0
    SIZE = (58, 60)
    ORIGIN = (8, 30)
    SECONDS = 0.34
    FLAT = True
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        shut = clamp01((t - 0.05) / 0.07) ** 2
        go = ease_out(clamp01(t / 0.1))
        gone = clamp01((t - 0.2) / 0.14)
        hinge = 2 + 8 * go
        long = self.RADIUS * PPU - hinge - 1
        for way in (-1, 1):
            a = way * 0.62 * (1.0 - shut)
            tip = (hinge + math.cos(a) * long, math.sin(a) * long + way * 1.0)
            for half, step in ((8.6, 1), (6.4, 4), (3.0, 6)):
                nx, ny = -math.sin(a) * half, math.cos(a) * half
                frame.tri(hinge + (nx if way > 0 else 0), ny if way > 0 else 0, hinge - (nx if way < 0 else 0), -ny if way < 0 else 0, *tip, step, MAIN, 1.0 - gone)
            capsule(frame, hinge + 5, way * 1.2, *tip, 0.8, 7, MAIN, 1.0 - gone)
        if shut < 1.0:
            frame.disc(hinge + 5, 0, 5 * (1.0 - shut), 0)
        if t > 0.11:
            pop(frame, hinge + long * 0.8, 0, t - 0.11, 11, 18.0, 0.09)


def maw_snap_bits():
    r = Rng(5001)
    out = Emitter()
    for _ in range(9):
        out.add(DUST, (26, r.range(8, 13), r.range(-5, 5)), (r.range(10, 80), r.range(20, 70), r.sign() * r.range(20, 80)), r.range(0.25, 0.45), r.pick([1, 2]), step=r.pick([5, 6]), delay=0.11)
    return out


class BigMouth(Effect):
    """Big Mouth: la bocca di un pulcino enorme si spalanca, trema e urla tre volte; a ogni grido un'onda va fino al bordo."""

    RADIUS = 5.0
    SIZE = (180, 150)
    ORIGIN = (90, 80)
    SECONDS = 1.0
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        gone = clamp01((t - 0.74) / 0.26)
        dashes(frame, reach, 22, 4, clamp01(t / 0.15) * (1.0 - gone))
        for wave in range(3):
            k = clamp01((t - 0.1 - 0.19 * wave) / 0.42)
            if 0.0 < k < 1.0:
                frame.ring(0, 0, 12 + (reach - 12) * ease_out(k), 3.4 * (1.0 - k) + 0.7, 5 if wave != 1 else 6, MAIN, 1.0 - k ** 2)
        cry = 0.0
        for wave in range(3):
            cry = max(cry, math.sin(clamp01((t - 0.06 - 0.19 * wave) / 0.17) * math.pi))
        open_ = ease_out(clamp01(t / 0.12)) * (0.72 + 0.28 * cry) * (1.0 - clamp01((t - 0.78) / 0.14))
        shake = 0.8 * math.sin(t * 95) * cry
        gape(frame, shake, -20, 14.5, open_, 1.0 - gone, 1 if cry > 0.6 else 0)
        for side in (-1, 1):
            for n in range(3):
                a = -math.pi / 2 + side * (0.62 + 0.42 * n)
                near = 21 + 5 * cry
                capsule(frame, math.cos(a) * near, -20 + math.sin(a) * near, math.cos(a) * (near + 7 * cry), -20 + math.sin(a) * (near + 7 * cry), 1.1, 6, MAIN, cry * (1.0 - gone))


class BigMouth3D:
    """Big Mouth: la bocca in piedi, le onde e il bordo a terra, piumini che volano via."""

    RADIUS = BigMouth.RADIUS
    GROUND = "big_mouth3d_ground"
    BODY = "big_mouth3d_body"
    LIGHT = (0.5, 2.6, 0.0, 0.6)

    @staticmethod
    def particles():
        r = Rng(5011)
        out = Emitter()
        for n in range(24):
            a, push = around(r), r.range(40, 120)
            out.add(DUST, (0, 24, 0), (math.cos(a) * push, r.range(10, 60), math.sin(a) * push), r.range(0.45, 0.85), r.pick([1, 2, 2]), step=r.pick([4, 5, 6]), delay=0.1 + 0.19 * (n % 3))
        return out


class NestGustOne(Effect):
    """Una folata di Empty Nest, rivolta a destra: una penna da rapace che taglia l'aria, con due fili dietro. Si ripete."""

    SIZE = (62, 26)
    ORIGIN = (46, 13)
    SECONDS = 0.1
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "corruption"

    def draw(self, frame):
        n = int(self.t * self.FPS + 0.5) % 2
        plume(frame, 12, 0, 0.0, 34, 5.2, 1.0, 1)
        for side in (-1, 1):
            capsule(frame, -40 + 3 * n, side * 8, -24 + 3 * n, side * 8, 0.6, 5)


class EmptyNestFlat(Effect):
    """Empty Nest, il foglio piatto: il cono con le strisce della folata."""

    FLAT = True
    RADIUS = 9.0
    ANGLE = 70.0
    SIZE = (160, 180)
    ORIGIN = (8, 90)
    SECONDS = 0.5
    PREVIEW = "corruption"

    def draw(self, frame):
        reach = self.RADIUS * PPU
        for wave in range(3):
            v = (self.t - 0.05 * wave) / 0.36
            if 0.0 < v < 1.0:
                for n in range(5):
                    a = math.radians(-29 + 14.5 * n)
                    r = reach * ease_out(v)
                    plume(frame, math.cos(a) * r, math.sin(a) * r, a, 16, 2.6, 1.0 - v ** 3)


class EmptyNest3D:
    """Empty Nest: penne da rapace a ventaglio in due ondate, coi rametti del nido e la polvere che si porta dietro."""

    RADIUS = 9.0
    GROUND = None
    BODY = None
    FLIER = "nest_gust3d_one"
    FLIER_DRAG = 3.4
    FLIER_SHADOW = 9.0

    @staticmethod
    def fliers():
        r = Rng(5021)
        out = []
        for count, late, size in ((6, 0.0, (1.0, 1.15)), (5, 0.09, (0.8, 0.95))):
            out += fan(r, EmptyNest3D.RADIUS * PPU, 66.0, count, 0.46, EmptyNest3D.FLIER_DRAG, (11, 17), delay=(late, late + 0.03), far=(0.92, 1.0), size=size)
        return out

    @staticmethod
    def particles():
        r = Rng(5022)
        out = Emitter()
        reach = EmptyNest3D.RADIUS * PPU
        for _ in range(26):
            dx, dz, _ = cone_point(r, 70.0, reach)
            push = r.range(170, 380)
            out.add(GRIT, (4, r.range(6, 16), 0), (dx * push, r.range(20, 90), dz * push), r.range(0.3, 0.6), r.pick([1, 2]), GREY, step=r.pick([3, 4, 5]), delay=r.range(0, 0.1))
        for _ in range(16):
            dx, dz, away = cone_point(r, 70.0, reach, 0.2)
            out.add(DUST, (dx * away, 3, dz * away), (dx * 60, r.range(6, 20), dz * 60), r.range(0.3, 0.55), r.range(2.5, 4), MAIN, step=r.pick([2, 3]), delay=away / reach * 0.3)
        return out


# ---------------------------------------------------------------------------
# Il martin pescatore nella partita
# ---------------------------------------------------------------------------

class AirLance(Effect):
    """Fiocinata: un becco d'aria lungo e dritto parte in un lampo, e dietro restano due fili che si aprono."""

    RADIUS = 11.0
    WIDTH = 0.7
    SIZE = (int(RADIUS * PPU) + 32, 36)
    ORIGIN = (12, 18)
    SECONDS = 0.34
    RUN = 0.12
    FLAT = True
    PREVIEW = "air"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * clamp01(t / self.RUN)
        gone = clamp01((t - 0.15) / 0.19)
        tail = max(length * clamp01((t - 0.08) / 0.2), 0.0)
        if head - tail > 6:
            for side in (-1, 1):
                points = [(x, side * (1.5 + 4.5 * clamp01((head - x) / 90) * (0.4 + gone))) for x in np.arange(tail, head - 14, 6.0)]
                if len(points) > 1:
                    stroke(frame, points, 1.0, ((1.0, 4),), 1.0 - gone)
        point = max(head, 24.0)
        long = min(58.0, point)
        shown = 1.0 - gone
        for half, step in ((5.4, 2), (3.8, 4), (1.9, 7)):
            frame.tri(point - long, 0, point - long * 0.42, -half, point, 0, step, MAIN, shown)
            frame.tri(point - long, 0, point - long * 0.42, half, point, 0, step, MAIN, shown)
        capsule(frame, point - long * 0.7, 0, point, 0, 0.5, 0 if t < 0.02 else 7, MAIN, shown)
        if t > self.RUN:
            pop(frame, length - 2, 0, t - self.RUN, 9, 14.0, 0.09)


def air_lance_bits():
    r = Rng(5101)
    out = Emitter()
    for _ in range(18):
        x = r.range(10, AirLance.RADIUS * PPU)
        out.add(SPARK, (x, r.range(9, 13), r.range(-3, 3)), (r.range(40, 140), r.range(0, 40), r.sign() * r.range(20, 70)), r.range(0.12, 0.28), 1, step=r.pick([5, 6, 7]), delay=x / (AirLance.RADIUS * PPU) * AirLance.RUN)
    return out


class DeepDive(Effect):
    """Deep Dive: un becco cala dritto dall'alto come in uno stagno: l'aria si alza a corona, con le punte che ricadono, e tre cerchi corrono via."""

    RADIUS = 2.0
    SIZE = (92, 112)
    ORIGIN = (46, 88)
    SECONDS = 0.62
    PREVIEW = "air"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        gone = clamp01((t - 0.4) / 0.22)
        down = clamp01(t / 0.06)
        if t < 0.16:
            v = clamp01((t - 0.06) / 0.1)
            tip, long = -46 * (1.0 - down), 44
            for half, step in ((5.6, 2), (3.6, 5), (1.6, 7)):
                frame.tri(-half, tip - long * 0.45, half, tip - long * 0.45, 0, tip, step, MAIN, 1.0 - v)
                frame.tri(-half, tip - long * 0.45, half, tip - long * 0.45, 0, tip - long, step, MAIN, 1.0 - v)
        u = t - 0.05
        if u <= 0.0:
            return
        for wave in range(3):
            k = clamp01((u - 0.07 * wave) / 0.38)
            if 0.0 < k < 1.0:
                frame.ring(0, 0, 4 + (reach - 4) * ease_out(k), 2.6 * (1.0 - k) + 0.6, 6 - wave, MAIN, 1.0 - k ** 2)
        rise = ease_out(clamp01(u / 0.13))
        fall = clamp01((u - 0.16) / 0.3)
        tall = 27 * rise * (1.0 - fall ** 1.6)
        if tall > 1.5:
            sheet(frame, 0, 0, 8 + 4 * rise + 8 * fall, 14 + 9 * rise + 7 * fall, tall, 0.4, GROUND, 1.0 - gone, 9)
        for n in range(9):
            v = clamp01((u - 0.12) / 0.34)
            if 0.0 < v < 1.0:
                a = math.tau * n / 9 - 0.04
                far = 24 + 11 * v
                frame.disc(math.cos(a) * far, math.sin(a) * far * GROUND - 27 * (1.0 - v * v) - 5 * math.sin(math.pi * v), 1.7, 7)
        column = rise * (1.0 - clamp01((u - 0.12) / 0.2))
        for half, step in ((4.6, 3), (2.6, 6)):
            frame.tri(-half * column, 0, half * column, 0, 0, -34 * column, step, MAIN, 1.0 - gone)
        pop(frame, 0, -4, u, 15, 26.0, 0.09)


class DeepDive3D:
    """Deep Dive: becco e corona in piedi, i cerchi a terra, gocce d'aria che ricadono."""

    RADIUS = DeepDive.RADIUS
    GROUND = "deep_dive3d_ground"
    BODY = "deep_dive3d_body"

    @staticmethod
    def particles():
        r = Rng(5111)
        out = Emitter()
        for n in range(26):
            a, push = math.tau * n / 26, r.range(40, 120)
            out.add(SPARK, (math.cos(a) * 9, 5, math.sin(a) * 9), (math.cos(a) * push, r.range(90, 190), math.sin(a) * push), r.range(0.35, 0.65), r.pick([1, 1, 2]), step=r.pick([5, 6, 7]), delay=0.06)
        dust_ring(out, r, 10, 8, (50, 100), (0.3, 0.5), (2.5, 4), 0.06)
        return out


class HallOfMirrors(Effect):
    """Hall of Mirrors: otto penne di metallo cadono in tondo e si piantano una dopo l'altra; poi una luce sola fa il giro, da specchio a specchio."""

    RADIUS = 2.0
    SIZE = (96, 104)
    ORIGIN = (48, 74)
    SECONDS = 0.95
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        gone = clamp01((t - 0.72) / 0.23)
        k = clamp01((t - 0.1) / 0.4)
        if k > 0.0:
            frame.ring(0, 0, reach * ease_out(k), 2.0 * (1.0 - k) + 0.7, 6, MAIN, 1.0 - gone)
        run = (t - 0.34) / 0.4
        for n in sorted(range(8), key=lambda j: math.sin(math.tau * j / 8)):
            a = math.tau * n / 8 + 0.2
            v = clamp01((t - 0.028 * n) / 0.1)
            if v <= 0.0:
                continue
            x, y = math.cos(a) * reach, math.sin(a) * reach * GROUND
            lit = clamp01(1.0 - abs(run * 8 - n) / 1.4) if 0.0 < run < 1.2 else 0.0
            mirror(frame, x, y - 40 * (1.0 - v) ** 2, 5.4, 23, 1.0 - lit if lit > 0.0 else 1.4, 1.0 - gone, 0.5 * math.cos(a))
            if v >= 1.0:
                hit = t - 0.028 * n - 0.1
                pop(frame, x, y - 1, hit, 6, 10.0, 0.07)
            if lit > 0.55:
                star(frame, x - 1, y - 17, 7 * lit, 7, MAIN, 1.0 - gone)
        if 0.0 < run < 1.0:
            # Il raggio che salta da uno specchio all'altro.
            hop = int(run * 8)
            p = [(math.cos(math.tau * m / 8 + 0.2) * reach, math.sin(math.tau * m / 8 + 0.2) * reach * GROUND - 13) for m in (hop * 3, hop * 3 + 3)]
            stroke(frame, p, 1.5, ((1.0, 5), (0.5, 7)), 0.9)


class HallOfMirrors3D:
    """Hall of Mirrors: gli specchi in piedi, il cerchio a terra, scintille dove si piantano."""

    RADIUS = HallOfMirrors.RADIUS
    GROUND = "hall_of_mirrors3d_ground"
    BODY = "hall_of_mirrors3d_body"
    LIGHT = (0.4, 2.2, 0.3, 0.7)

    @staticmethod
    def particles():
        r = Rng(5121)
        out = Emitter()
        reach = HallOfMirrors.RADIUS * PPU
        for n in range(24):
            a = math.tau * (n % 8) / 8 + 0.2
            out.add(SPARK, (math.cos(a) * reach, 3, math.sin(a) * reach), (r.range(-60, 60), r.range(50, 130), r.range(-60, 60)), r.range(0.2, 0.42), 1, step=r.pick([6, 7]), delay=0.1 + 0.028 * (n % 8))
        return out


# ---------------------------------------------------------------------------
# L'istrice nella partita
# ---------------------------------------------------------------------------

class SteelQuill(Effect):
    """Spillo: un aculeo a fasce si pianta di sbieco e vibra; un cerchietto dove è entrato."""

    RADIUS = 0.6
    SIZE = (50, 50)
    ORIGIN = (28, 36)
    SECONDS = 0.32
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        come = clamp01(t / 0.05)
        gone = clamp01((t - 0.2) / 0.12)
        hum = 0.16 * math.sin(t * 95) * (1.0 - clamp01((t - 0.05) / 0.16)) if t > 0.05 else 0.0
        far = 14 * (1.0 - come)
        quill(frame, 1 - far, -9 - far * 0.5, 0.52 + hum, 23, 1.6, 1.0 - gone)
        if t > 0.04:
            k = clamp01((t - 0.04) / 0.2)
            oval(frame, 1, -9, 2 + 8 * ease_out(k), 2 + 8 * ease_out(k), 1.6 * (1.0 - k) + 0.4, 6, MAIN, 1.0 - k)
            pop(frame, 1, -9, t - 0.04, 10, 15.0, 0.08)


class SteelQuill3D:
    """Spillo: l'aculeo in piedi, qualche scintilla."""

    RADIUS = SteelQuill.RADIUS
    GROUND = None
    BODY = "steel_quill3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(5201), SPARK, 6, 9, (50, 130), (0.12, 0.28), delay=0.04)
        return out


class PinsAndNeedles(Effect):
    """Pins and Needles: gli aculei partono tutti insieme da ogni lato, bassi, e dove arrivano si piantano a testa in giù."""

    RADIUS = 3.4
    SIZE = (140, 122)
    ORIGIN = (70, 72)
    SECONDS = 0.62
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        gone = clamp01((t - 0.42) / 0.2)
        k = clamp01(t / 0.3)
        frame.ring(0, 0, 6 + (reach - 6) * ease_out(k), 3.0 * (1.0 - k) + 0.6, 5, MAIN, 1.0 - k ** 2)
        dashes(frame, reach, 18, 4, clamp01(t / 0.12) * (1.0 - gone))
        for n in sorted(range(20), key=lambda j: math.sin(math.tau * j / 20)):
            a = math.tau * n / 20 + 0.09
            stop = reach * (0.96 if n % 2 else 0.66)
            v = clamp01(t / (0.17 if n % 2 else 0.13))
            far = 8 + (stop - 8) * ease_out(v)
            x, y = math.cos(a) * far, math.sin(a) * far * GROUND
            high = 9 * (1.0 - v) + 5 * math.sin(math.pi * v)
            if v < 1.0:
                quill(frame, x, y - 3 - high, a, 20, 1.6, 1.0, 1, 0.8)
            else:
                # Piantati: si drizzano verso chi li ha lanciati e tremano.
                late = t - (0.17 if n % 2 else 0.13)
                hum = 0.2 * math.sin(late * 80 + n) * (1.0 - clamp01(late / 0.18))
                lean = math.pi / 2 - 0.5 * math.cos(a) + hum
                quill(frame, x, y, lean, 16, 1.7, 1.0 - gone)
        pop(frame, 0, -9, t, 13, 26.0, 0.08)


class PinsAndNeedles3D:
    """Pins and Needles: gli aculei in piedi, l'anello e il bordo a terra, scintille lungo il giro."""

    RADIUS = PinsAndNeedles.RADIUS
    GROUND = "pins_and_needles3d_ground"
    BODY = "pins_and_needles3d_body"

    @staticmethod
    def particles():
        r = Rng(5211)
        out = Emitter()
        for n in range(20):
            a = math.tau * n / 20 + 0.09
            far = PinsAndNeedles.RADIUS * PPU * (0.96 if n % 2 else 0.66)
            out.add(SPARK, (math.cos(a) * far, 2, math.sin(a) * far), (math.cos(a) * r.range(20, 60), r.range(30, 90), math.sin(a) * r.range(20, 60)), r.range(0.18, 0.36), 1, step=r.pick([6, 7]), delay=0.14)
        return out


class BoltFromTheBlue(Effect):
    """Bolt from the Blue: l'aculeo piantato si accende e chiama: la saetta gli cade in punta, si divide a terra e lascia l'aculeo che fuma."""

    RADIUS = 1.1
    SIZE = (76, 104)
    ORIGIN = (38, 84)
    SECONDS = 0.55
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t
        gone = clamp01((t - 0.36) / 0.19)
        call = clamp01(t / 0.07)
        quill(frame, 0, 0, math.pi / 2 + 0.12, 21, 1.7, 1.0 - gone, 1)
        frame.disc(2.5, -21, 3.0 * call, 7, MAIN, 1.0 - gone)
        u = t - 0.07
        if u <= 0.0:
            for n in range(4):
                a = math.tau * n / 4 + t * 20
                frame.put(2.5 + math.cos(a) * 9 * (1.0 - call), -21 + math.sin(a) * 9 * (1.0 - call), 7)
            return
        beat = int(u / 0.045)
        left = 1.0 - clamp01(u / 0.24)
        if left > 0.0:
            lightning(frame, 5220 + beat, 9 - 6 * (beat % 3), -82, 2.5, -21, 7.0, 6, 2.5 * left + 0.5, 1.0)
            for n in range(2):
                side = 1 if n else -1
                y = -40 - 20 * n
                lightning(frame, 5240 + beat * 3 + n, side * 3, y, side * 15, y + 15, 4.0, 4, 1.6 * left + 0.4, left)
        k = clamp01(u / 0.3)
        frame.ring(0, 0, 4 + 15 * ease_out(k), 2.6 * (1.0 - k) + 0.6, 6, MAIN, 1.0 - k)
        for n in range(6):
            a = math.tau * n / 6 + 0.3 + beat * 0.4
            w = clamp01(1.0 - u / 0.22)
            if w > 0.0:
                points = zigzag(5260 + beat * 7 + n, math.cos(a) * 3, math.sin(a) * 3 * GROUND, math.cos(a) * 17, math.sin(a) * 17 * GROUND, 3.0, 4)
                stroke(frame, points, 1.4 * w + 0.4, ((1.0, 4), (0.5, 7)), w)
        pop(frame, 2, -20, u, 17, 34.0, 0.1)
        frame.glow(0, -14, 26, 0.4 * left)


class BoltFromTheBlue3D:
    """Bolt from the Blue: saetta e aculeo in piedi, le scariche a terra, scintille e un filo di fumo."""

    RADIUS = BoltFromTheBlue.RADIUS
    GROUND = "bolt_from_the_blue3d_ground"
    BODY = "bolt_from_the_blue3d_body"
    LIGHT = (1.0, 2.6, 0.06, 0.26)

    @staticmethod
    def particles():
        r = Rng(5221)
        out = Emitter()
        burst(out, r, SPARK, 14, 18, (60, 170), (0.18, 0.4), delay=0.08)
        for _ in range(5):
            out.add(SMOKE, (r.range(-3, 3), 18, r.range(-2, 2)), (r.range(-8, 8), r.range(25, 50), 0), r.range(0.4, 0.7), r.range(2, 3.5), GREY, step=3, delay=0.2)
        return out


# ---------------------------------------------------------------------------
# La lucciola nella partita
# ---------------------------------------------------------------------------

class LampSpark(Effect):
    """Lampo: una lanterna si accende per un istante: il nocciolo, otto raggi e due archi che saltano."""

    RADIUS = 1.1
    SIZE = (58, 60)
    ORIGIN = (29, 38)
    SECONDS = 0.3
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t
        out = ease_out(clamp01(t / 0.06))
        gone = clamp01((t - 0.12) / 0.18)
        flare(frame, 0, -9, 18 * out * (1.0 - 0.5 * gone), 0.2, 8, 1.0 - gone)
        k = clamp01(t / 0.26)
        frame.ring(0, 0, 4 + 13 * ease_out(k), 2.0 * (1.0 - k) + 0.5, 5, MAIN, 1.0 - k)
        beat = int(t / 0.05)
        for n in range(3):
            a = math.tau * n / 3 + beat * 1.1
            if t < 0.2:
                points = zigzag(5300 + beat * 5 + n, math.cos(a) * 7, -9 + math.sin(a) * 7, math.cos(a) * 19, -9 + math.sin(a) * 15, 3.0, 4)
                stroke(frame, points, 1.2, ((1.0, 5), (0.5, 7)), 1.0 - gone)
        frame.glow(0, -9, 22, 0.4 * (1.0 - gone))


class LampSpark3D:
    """Lampo: il lampo in piedi, il cerchio a terra, scintille."""

    RADIUS = LampSpark.RADIUS
    GROUND = "lamp_spark3d_ground"
    BODY = "lamp_spark3d_body"
    LIGHT = (0.7, 2.0, 0.0, 0.16)

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(5301), SPARK, 8, 10, (50, 130), (0.14, 0.32))
        return out


class Spotlight(Effect):
    """Spotlight: un cono di luce si stampa a terra, un occhio di bue; in mezzo il lampo, che resta negli occhi a cerchi."""

    RADIUS = 2.4
    SIZE = (104, 108)
    ORIGIN = (52, 74)
    SECONDS = 0.7
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        on = ease_out(clamp01(t / 0.05))
        gone = clamp01((t - 0.42) / 0.28)
        # La macchia di luce: chiara, a cerchi, con l'orlo netto.
        dist, angle = frame.polar(0, 0, GROUND)
        checks = (np.floor(frame.px) + np.floor(frame.py)) % 2 == 0
        frame.begin_ground() if hasattr(frame, "begin_ground") else None
        frame.fill((dist <= reach * on) & checks, 5, MAIN, (1.0 - gone) * 0.8)
        frame.fill((dist <= reach * 0.6 * on) & ~checks, 6, MAIN, (1.0 - gone) * 0.8)
        frame.end_ground() if hasattr(frame, "end_ground") else None
        frame.ring(0, 0, reach * on, 2.6, 6, MAIN, 1.0 - gone)
        frame.ring(0, 0, reach * 0.8 * on, 1.0, 7, MAIN, 1.0 - gone)
        flash = 1.0 - clamp01((t - 0.04) / 0.2)
        if flash > 0.0:
            flare(frame, 0, -15, (18 + 20 * on) * (0.4 + 0.6 * flash), 0.0, 8, 1.0, 0.24)
        for n in range(2):
            # L'immagine che resta quando si chiudono gli occhi.
            k = clamp01((t - 0.14 - 0.12 * n) / 0.36)
            if 0.0 < k < 1.0:
                oval(frame, 0, -15, 8 + 17 * k, 8 + 17 * k, 2.2 * (1.0 - k) + 0.6, 5 + n, MAIN, 1.0 - k)
        frame.glow(0, -14, 40, 0.5 * flash)


class Spotlight3D:
    """Spotlight: il lampo in piedi, l'occhio di bue a terra, pulviscolo nella luce."""

    RADIUS = Spotlight.RADIUS
    GROUND = "spotlight3d_ground"
    BODY = "spotlight3d_body"
    LIGHT = (1.2, 3.4, 0.0, 0.4)

    @staticmethod
    def particles():
        r = Rng(5311)
        out = Emitter()
        burst(out, r, SPARK, 14, 15, (70, 190), (0.18, 0.4))
        for _ in range(16):
            a, far = around(r), r.range(4, 34)
            out.add(DUST, (math.cos(a) * far, r.range(4, 26), math.sin(a) * far), (r.range(-8, 8), r.range(8, 24), r.range(-8, 8)), r.range(0.4, 0.7), 1, step=7, delay=0.05)
        return out


class LightsOut(Effect):
    """Lights Out: si fa buio in un cerchio, si accendono due occhi, e tre artigliate lo tagliano da parte a parte."""

    RADIUS = 0.9
    SIZE = (64, 66)
    ORIGIN = (32, 46)
    SECONDS = 0.46
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        dark = ease_out(clamp01(t / 0.07)) * (1.0 - clamp01((t - 0.3) / 0.16))
        frame.disc(0, 0, 17 * dark, 0, MAIN, 1.0, GROUND)
        for n in range(7):
            a = math.tau * n / 7 + t * 2
            frame.disc(math.cos(a) * 9 * dark, -12 + math.sin(a) * 8 * dark, 8.5 * dark, 0)
        look = 1.0 - clamp01((t - 0.12) / 0.06)
        if t > 0.04 and look > 0.0:
            eyes(frame, 0, -17, 9.5, 4.4, look)
        for n in range(3):
            u = t - 0.11 - 0.022 * n
            if u > 0.0:
                gone = clamp01((u - 0.1) / 0.18)
                off = (n - 1) * 7.5
                gash(frame, -17 + off, -29 - off * 0.2, 11 + off, 5 - off * 0.2, 6.6 * (1.0 - 0.6 * gone), 4.0, clamp01(u / 0.05), gone * 0.8, 1.0 - gone, ((1.0, 3), (0.66, 5), (0.34, 7)))


class LightsOut3D:
    """Lights Out: buio e artigli in piedi, l'ombra a terra, qualche scheggia di luce."""

    RADIUS = LightsOut.RADIUS
    GROUND = "lights_out3d_ground"
    BODY = "lights_out3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(5321), SPARK, 9, 14, (60, 160), (0.14, 0.32), delay=0.13)
        return out


# ---------------------------------------------------------------------------
# Nel duello, addosso al boss
# ---------------------------------------------------------------------------

class BigMouthHit(Hit):
    """Big Mouth: davanti al boss si spalanca la bocca di un pulcino grande quanto lui, e urla tre volte: le onde lo prendono in pieno e lo fanno piegare."""

    PREVIEW = "corruption"
    SIZE = (260, 210)
    ORIGIN = (150, 184)
    BITE = 0.2
    SECONDS = 1.3
    FADE = 0.28
    BEATS = (0.24, 0.48)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        x, y = -80, CHEST + 14
        cry = 0.0
        for late in (0.0,) + self.BEATS:
            cry = max(cry, math.sin(clamp01((u - late + 0.06) / 0.2) * math.pi))
        open_ = ease_out(clamp01(t / 0.16)) * (0.7 + 0.3 * cry) * (1.0 - clamp01((u - 0.82) / 0.2))
        for late in (0.0,) + self.BEATS:
            w = clamp01((u - late + 0.03) / 0.42)
            if 0.0 < w < 1.0:
                far = 34 + 104 * ease_out(w)
                points = [(x + math.cos(a) * far, y + math.sin(a) * far * 0.9) for a in np.linspace(-0.85, 0.85, 13)]
                stroke(frame, points, 6.5 * (1.0 - 0.7 * w), ((1.0, 2), (0.6, 5), (0.26, 7)), alpha * (1.0 - w ** 2))
        gape(frame, x + 1.5 * math.sin(t * 95) * cry, y, 38, open_, alpha, 1 if cry > 0.6 else 0)
        for late in (0.0,) + self.BEATS:
            pop(frame, 0, CHEST, u - late, 28, 60.0, 0.11)
        for n in range(7):
            v = clamp01((u - 0.05 * n) / 0.6)
            if 0.0 < v < 1.0:
                px, py = -40 + 22 * n, CHEST - 40 * math.sin(v * math.pi) + 20 * math.sin(n * 2.1)
                swirl(frame, px, py, 9, n + t * 6, 4.4, 2.0, alpha * (1.0 - v), 1.0)

    @staticmethod
    def particles():
        return join(*[spray(5401 + n, 16, -50, 44, (40, 120), (10, 90), 0.2 + late, kind=DUST, steps=(4, 5, 6), side=110.0, life=(0.4, 0.8), size=(1, 2, 3)) for n, late in enumerate((0.0, 0.24, 0.48))])


class EmptyNestHit(Hit):
    """Empty Nest: un rapace d'ombra batte le ali una volta sola: penne lunghe come braccia gli arrivano addosso di taglio, coi rametti del nido, e gli si piantano nel petto."""

    PREVIEW = "corruption"
    SIZE = (270, 210)
    ORIGIN = (165, 184)
    BITE = 0.2
    SECONDS = 1.0
    FADE = 0.26

    AIMS = ((-10, -34, 0.0), (6, -58, 0.03), (-14, -82, 0.05), (12, -40, 0.08), (2, -98, 0.1), (-6, -66, 0.13))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        # Le ali: due archi di penne che si chiudono in avanti.
        beat = ease_out(clamp01(t / 0.2))
        wing = 1.0 - clamp01((u - 0.02) / 0.22)
        if wing > 0.0:
            for way in (-1, 1):
                for n in range(6):
                    a = way * (1.75 - 1.35 * beat + 0.17 * n)
                    long = 58 - 4 * n
                    plume(frame, -118 + math.cos(a) * long, CHEST + 4 + math.sin(a) * long, a, long * 0.9, 7.5, alpha * wing)
        for n in range(3):
            w = clamp01((t - 0.12 - 0.05 * n) / 0.3)
            if 0.0 < w < 1.0:
                far = 40 + 100 * ease_out(w)
                points = [(-120 + math.cos(a) * far, CHEST + 4 + math.sin(a) * far) for a in np.linspace(-0.62, 0.62, 11)]
                stroke(frame, points, 5.0 * (1.0 - w), ((1.0, 3), (0.5, 6)), alpha * (1.0 - w * w))
        for n, (x, y, late) in enumerate(self.AIMS):
            v = clamp01((t - 0.06 - late) / 0.14)
            if v <= 0.0:
                continue
            a = 0.1 * math.sin(n * 2.4)
            far = 130 * (1.0 - v ** 1.5)
            hum = 0.12 * math.sin((t - 0.2 - late) * 70) * (1.0 - clamp01((t - 0.2 - late) / 0.2)) if v >= 1.0 else 0.0
            drop = 40 * clamp01((u - 0.5) / 0.3) ** 2
            plume(frame, x - far, y + drop, a + hum, 40, 6.0, alpha, 1 if v < 1.0 else 0)
            pop(frame, x, y, t - 0.2 - late, 18, 40.0, 0.09)

    @staticmethod
    def particles():
        return join(spray(5411, 34, -10, 56, (50, 170), (20, 130), 0.2, kind=GRIT, ramp=GREY, steps=(3, 4, 5), side=80.0, life=(0.4, 0.9), size=(1, 2, 3)),
                    spray(5412, 24, 0, 60, (30, 110), (0, 70), 0.22, kind=DUST, steps=(3, 4, 5), side=50.0, life=(0.4, 0.8), size=(2, 3)))


class DeepDiveHit(Hit):
    """Deep Dive: un becco lungo quanto il busto gli cala addosso in verticale, e l'aria gli scoppia attorno come l'acqua di uno stagno: una corona alta fino alla testa."""

    PREVIEW = "air"
    SIZE = (240, 240)
    ORIGIN = (120, 214)
    BITE = 0.16
    SECONDS = 1.0
    FADE = 0.28

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        down = clamp01(t / self.BITE) ** 2
        tip = CHEST - 118 * (1.0 - down) + 10 * clamp01(u / 0.05)
        shown = alpha * (1.0 - clamp01((u - 0.1) / 0.12))
        if shown > 0.0:
            long = 92
            for half, step in ((14, 1), (11, 4), (5.0, 7)):
                frame.tri(-half, tip - long * 0.55, half, tip - long * 0.55, 0, tip, step, MAIN, shown)
                frame.tri(-half, tip - long * 0.55, half, tip - long * 0.55, 0, tip - long * 1.1, step, MAIN, shown)
            capsule(frame, 0, tip - long * 0.6, 0, tip - 4, 0.9, 1, MAIN, shown)
            for side in (-1, 1):
                capsule(frame, side * 18, tip - 96, side * 9, tip - 30, 1.2, 5, MAIN, shown * down)
        if u <= 0.0:
            return
        for wave in range(3):
            w = clamp01((u - 0.08 * wave) / 0.5)
            if 0.0 < w < 1.0:
                oval(frame, 0, 3, 24 + 84 * ease_out(w), 5 + 14 * ease_out(w), 5.0 * (1.0 - w) + 0.8, 6 - wave, MAIN, alpha * (1.0 - w))
        rise = ease_out(clamp01(u / 0.17))
        fall = clamp01((u - 0.26) / 0.44)
        tall = 84 * rise * (1.0 - fall ** 1.7)
        if tall > 4:
            sheet(frame, 0, 4, 30 + 8 * rise + 18 * fall, 42 + 32 * rise + 14 * fall, tall, 0.4, 0.2, alpha * (1.0 - fall ** 3), 11)
        for n in range(14):
            v = clamp01((u - 0.16 - 0.01 * (n % 4)) / 0.42)
            if 0.0 < v < 1.0:
                a = math.tau * n / 14 + 0.1
                far = 74 + 20 * v
                frame.disc(math.cos(a) * far, 4 + math.sin(a) * far * 0.2 - 80 * (1.0 - v * v) * (0.7 + 0.3 * (n % 2)) - 14 * math.sin(math.pi * v), 3.4 - 1.4 * v, 7, MAIN, alpha)
        pop(frame, 0, CHEST + 8, u, 44, 80.0, 0.13)

    @staticmethod
    def particles():
        return join(spray(5421, 46, 0, 20, (50, 160), (120, 290), 0.18, kind=SPARK, steps=(5, 6, 7), life=(0.5, 1.0), size=(1, 2, 2)),
                    spray(5422, 16, 0, 60, (40, 130), (10, 90), 0.17, kind=DUST, steps=(5, 6), life=(0.3, 0.7), size=(2, 3)))


class HallOfMirrorsHit(Hit):
    """Hall of Mirrors: sei penne di metallo più alte del suo petto gli piovono attorno e si piantano; poi un raggio rimbalza dall'una all'altra attraversandolo."""

    PREVIEW = "metal"
    SIZE = (260, 220)
    ORIGIN = (130, 192)
    BITE = 0.22
    SECONDS = 1.5
    FADE = 0.32

    SPOTS = ((-92, -8, 0.0), (90, -6, 0.05), (-58, 12, 0.1), (62, 13, 0.14), (-22, -16, 0.18), (28, -18, 0.2))
    PATH = (0, 3, 4, 1, 2, 5)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        run = (u - 0.22) / 0.62
        hop = int(run * 5) if 0.0 < run < 1.0 else -1
        lit = {self.PATH[hop], self.PATH[hop + 1]} if hop >= 0 else set()
        order = sorted(range(6), key=lambda n: self.SPOTS[n][1])
        for n in order:
            x, y, late = self.SPOTS[n]
            v = clamp01((t - late) / 0.14)
            if v <= 0.0:
                continue
            hum = 0.35 * math.sin((t - late - 0.14) * 60) * (1.0 - clamp01((t - late - 0.14) / 0.2)) if v >= 1.0 else 0.0
            shine = 1.0 - ((run * 5) % 1.0) if n in lit else 1.4
            mirror(frame, x, y - 150 * (1.0 - v) ** 1.6, 12, 74, shine, alpha, 0.35 + hum)
            if v >= 1.0:
                w = clamp01((t - late - 0.14) / 0.35)
                oval(frame, x, y, 12 + 26 * ease_out(w), 4 + 7 * ease_out(w), 3.0 * (1.0 - w) + 0.5, 6, MAIN, alpha * (1.0 - w))
                pop(frame, x, y - 4, t - late - 0.14, 18, 40.0, 0.1)
        if hop >= 0:
            a, b = (self.SPOTS[self.PATH[k]] for k in (hop, hop + 1))
            head = clamp01((run * 5) % 1.0 / 0.45)
            y0, y1 = a[1] - 46, b[1] - 46
            stroke(frame, [(a[0], y0), (a[0] + (b[0] - a[0]) * head, y0 + (y1 - y0) * head)], 4.2, ((1.0, 3), (0.66, 5), (0.34, 7)), alpha)
            star(frame, a[0], y0, 12, 7, MAIN, alpha)

    @staticmethod
    def particles():
        return join(*[spray(5431 + n, 9, x, 4, (30, 100), (50, 160), 0.14 + late, kind=SPARK, steps=(6, 7), life=(0.25, 0.55), size=(1, 2)) for n, (x, _, late) in enumerate(HallOfMirrorsHit.SPOTS)])


class PinsAndNeedlesHit(Hit):
    """Pins and Needles: una scarica di aculei lunghi un braccio gli arriva da sinistra a ventaglio e resta piantata nel petto e nella spalla: due restano quando gli altri cadono."""

    PREVIEW = "metal"
    SIZE = (260, 200)
    ORIGIN = (165, 176)
    BITE = 0.14
    SECONDS = 1.05
    FADE = 0.26

    AIMS = [(-14 + 11 * math.sin(n * 2.3), -16 - 9.0 * n, 0.012 * ((n * 5) % 9)) for n in range(9)]

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n, (x, y, late) in enumerate(self.AIMS):
            v = clamp01((t - late) / 0.13)
            a = (y - CHEST) * 0.0075
            stays = n in (3, 6)
            far = 140 * (1.0 - v)
            after = t - late - 0.13
            hum = 0.13 * math.sin(after * 85 + n) * (1.0 - clamp01(after / 0.25)) if after > 0.0 else 0.0
            drop = 0.0 if stays else 80 * clamp01((u - 0.3 - 0.02 * n) / 0.35) ** 2
            shown = alpha * (1.0 if stays else 1.0 - clamp01((u - 0.5) / 0.2))
            quill(frame, x + 8 - math.cos(a) * far, y - math.sin(a) * far + drop, a + hum + (drop * 0.012), 60, 2.4, shown, 1 if v < 1.0 else 0)
            if after > 0.0:
                w = clamp01(after / 0.25)
                oval(frame, x + 8, y, 3 + 12 * ease_out(w), 3 + 12 * ease_out(w), 2.2 * (1.0 - w) + 0.4, 6, MAIN, alpha * (1.0 - w))
                pop(frame, x + 8, y, after, 15, 32.0, 0.08)
        if u > 0.02:
            # La corazza si crepa fra un aculeo e l'altro.
            k = ease_out(clamp01((u - 0.02) / 0.18))
            for n in range(8):
                a = math.tau * n / 8 + 0.3
                points = [(math.cos(a + 0.35 * math.sin(n * 3 + v * 5)) * 44 * v * k, CHEST - 6 + math.sin(a + 0.35 * math.sin(n * 3 + v * 5)) * 42 * v * k) for v in (0.25, 0.5, 0.75, 1.0)]
                stroke(frame, points, 2.2, ((1.0, 0), (0.4, 5)), alpha * (1.0 - clamp01((u - 0.45) / 0.3)), 0.6)

    @staticmethod
    def particles():
        return spray(5441, 34, 0, 58, (40, 150), (20, 140), 0.14, kind=GRIT, steps=(5, 6, 7), side=50.0, life=(0.3, 0.7), size=(1, 2))


class BoltFromTheBlueHit(Hit):
    """Bolt from the Blue: gli aculei piantati nel boss si accendono in punta, e una saetta larga quanto un braccio li trova dal cielo; dall'uno salta all'altro e giù fino a terra."""

    PREVIEW = "lightning"
    SIZE = (240, 260)
    ORIGIN = (120, 226)
    BITE = 0.24
    SECONDS = 1.05
    FADE = 0.26

    PINS = ((-16, -64, 2.3), (2, -80, 1.65), (18, -62, 0.85), (-12, -38, 2.7), (14, -34, 0.4))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        ends = []
        for n, (x, y, a) in enumerate(self.PINS):
            shown = clamp01((t - 0.02 * n) / 0.06) * alpha * (1.0 - clamp01((u - 0.55) / 0.2))
            # L'aculeo entra in (x, y); la coda sporge in fuori, verso l'alto.
            out = -a
            tail = (x + math.cos(out) * 27, y + math.sin(out) * 27)
            ends.append(tail)
            quill(frame, x, y, out + math.pi, 27, 2.0, shown, 1)
            glow = clamp01((t - 0.06 - 0.03 * n) / 0.1)
            frame.disc(*tail, 5.0 * glow, 5, MAIN, shown); frame.disc(*tail, 3.2 * glow, 7, MAIN, shown)
        if u <= 0.0:
            return
        beat = int(u / 0.05)
        left = 1.0 - clamp01((u - 0.1) / 0.3)
        if left > 0.0:
            top = ends[1]
            lightning(frame, 5450 + beat, 20 - 14 * (beat % 3), -222, *top, 13, 9, 9.0 * left + 1.0, alpha)
            for n in range(3):
                side = (-1, 1, -1)[n]
                y = -186 + 28 * n
                lightning(frame, 5470 + beat * 3 + n, 6 * side, y, side * 58, y + 38, 8, 5, 3.0 * left + 0.5, left)
            for n in range(4):
                p, q = ends[(n + 1) % 5], ends[(n + 2 + beat % 2) % 5]
                lightning(frame, 5490 + beat * 5 + n, *p, *q, 7, 5, 3.0 * left + 0.5, left)
            for side in (-1, 1):
                lightning(frame, 5510 + beat * 7 + side, side * 12, CHEST + 14, side * 34, 2, 8, 5, 3.4 * left + 0.5, left)
        for n in range(9):
            a = math.pi * n / 8
            w = 1.0 - clamp01(u / 0.4)
            if w > 0.0:
                points = zigzag(5530 + beat * 3 + n, 0, 3, math.cos(a) * 88, 3 + math.sin(a) * 15, 5.0, 5)
                stroke(frame, points, 2.6 * w + 0.4, ((1.0, 4), (0.5, 7)), w)
        w = clamp01(u / 0.4)
        oval(frame, 0, 4, 26 + 76 * ease_out(w), 6 + 13 * ease_out(w), 5.0 * (1.0 - w) + 0.6, 6, MAIN, alpha * (1.0 - w))
        pop(frame, *ends[1], u, 50, 90.0, 0.13)
        frame.glow(0, CHEST - 20, 90, 0.45 * left)

    @staticmethod
    def particles():
        return join(spray(5451, 46, 0, 80, (60, 200), (30, 210), 0.25, kind=SPARK, steps=(6, 7), life=(0.3, 0.8), size=(1, 2, 2)),
                    spray(5452, 14, 0, 70, (10, 50), (40, 90), 0.5, kind=SMOKE, ramp=GREY, steps=(2, 3), life=(0.5, 0.9), size=(4, 6)))


class SpotlightHit(Hit):
    """Spotlight: un cono di luce gli si spalanca in faccia da sinistra; il lampo gli scoppia davanti agli occhi e gli restano i cerchi."""

    PREVIEW = "lightning"
    SIZE = (270, 230)
    ORIGIN = (165, 200)
    BITE = 0.14
    SECONDS = 1.0
    FADE = 0.3

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        lamp, face = (-140.0, -14.0), (0.0, -84.0)
        wide = ease_out(clamp01((t - 0.03) / 0.1)) * (1.0 - clamp01((u - 0.34) / 0.3))
        if wide > 0.02:
            dx, dy = face[0] - lamp[0], face[1] - lamp[1]
            length = math.hypot(dx, dy)
            along = ((frame.px - lamp[0]) * dx + (frame.py - lamp[1]) * dy) / length
            off = np.abs((frame.px - lamp[0]) * -dy + (frame.py - lamp[1]) * dx) / length
            half = (4 + along * 0.3) * wide
            inside = (along > 0) & (along < length + 20)
            checks = (np.floor(frame.px) + np.floor(frame.py)) % 2 == 0
            frame.fill(inside & (off <= half) & checks, 5, MAIN, alpha * 0.8)
            frame.fill(inside & (off <= half * 0.6) & ~checks, 6, MAIN, alpha * 0.8)
            frame.fill(inside & (np.abs(off - half) < 1.3), 7, MAIN, alpha * wide)
        frame.disc(*lamp, 9 * clamp01(t / 0.05), 5, MAIN, alpha); frame.disc(*lamp, 6 * clamp01(t / 0.05), 7, MAIN, alpha)
        flash = 1.0 - clamp01((u - 0.02) / 0.32)
        if u > -0.03 and flash > 0.0:
            flare(frame, *face, 60 * (0.45 + 0.55 * flash) * ease_out(clamp01((u + 0.03) / 0.05)), 0.2 + u * 0.8, 10, alpha, 0.24)
        for n in range(3):
            w = clamp01((u - 0.1 - 0.1 * n) / 0.45)
            if 0.0 < w < 1.0:
                oval(frame, face[0], face[1], 16 + 44 * w, 16 + 42 * w, 5.0 * (1.0 - w) + 0.8, 4 + n, MAIN, alpha * (1.0 - w))
        for n in range(4):
            # Le stelline che gli girano attorno alla testa.
            v = clamp01((u - 0.3) / 0.1)
            a = u * 7 + math.tau * n / 4
            star(frame, face[0] + math.cos(a) * 36, face[1] - 12 + math.sin(a) * 11, 6 * v, 7, MAIN, alpha)
        frame.glow(*face, 100, 0.55 * max(flash, 0.0) * (u > -0.03))

    @staticmethod
    def particles():
        return spray(5461, 36, 0, 84, (60, 190), (-20, 120), 0.14, kind=SPARK, steps=(6, 7), life=(0.25, 0.6), size=(1, 2))


class LightsOutHit(Hit):
    """Lights Out: il buio gli sale addosso fino alle spalle; dentro si aprono due occhi enormi, e dal nero escono tre artigliate che lo tagliano da parte a parte."""

    PREVIEW = "corruption"
    SIZE = (240, 220)
    ORIGIN = (120, 194)
    BITE = 0.26
    SECONDS = 1.15
    FADE = 0.26
    BEATS = (0.12, 0.24)

    CUTS = ((-52, -98, 42, -16, 12), (50, -92, -44, -20, -10), (-60, -52, 58, -46, 7))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        rise = ease_out(clamp01(t / 0.18))
        leave = clamp01((u - 0.48) / 0.3)
        for n in range(52):
            edge, n = n < 26, n % 26
            a = n * 2.399
            r = math.sqrt((n + 0.5) / 26)
            x = math.cos(a) * 48 * r * (0.7 + 0.3 * rise)
            y = 4 - 96 * rise * (0.5 + 0.5 * math.sin(a) * r) + 3 * math.sin(t * 7 + n)
            size = (20 - 7 * r) * rise * (1.0 - leave)
            # Prima tutti gli orli, poi il nero: resta un bordo solo.
            frame.disc(x, y - 30 * leave, size + (2.2 if edge else 0.0), 2 if edge else 0, MAIN, alpha * (1.0 - leave))
        look = clamp01((t - 0.1) / 0.05) * (1.0 - clamp01((u - 0.02) / 0.08))
        if look > 0.0:
            eyes(frame, 0, CHEST - 16, 29, 13 * (0.5 + 0.5 * look), look)
        for n, (x0, y0, x1, y1, bend) in enumerate(self.CUTS):
            v = u - 0.12 * n + 0.04
            if v <= 0.0:
                continue
            gone = clamp01((v - 0.24) / 0.3)
            head = clamp01(v / 0.07)
            nx, ny = -(y1 - y0), x1 - x0
            size = math.hypot(nx, ny)
            for side in (-1, 0, 1):
                ox, oy = nx / size * 11 * side, ny / size * 11 * side
                gash(frame, x0 + ox, y0 + oy, x1 + ox, y1 + oy, (13 if side == 0 else 8.5) * (1.0 - 0.6 * gone), bend, head, gone * 0.7, alpha * (1.0 - gone), ((1.0, 3), (0.7, 5), (0.38, 7)))
            pop(frame, (x0 + x1) / 2, (y0 + y1) / 2, v - 0.04, 28, 56.0, 0.1)

    @staticmethod
    def particles():
        return join(*[spray(5471 + n, 18, 0, 64, (60, 190), (10, 140), 0.26 + late, kind=SPARK, steps=(5, 6, 7), side=(70.0, -70.0, 70.0)[n], life=(0.25, 0.55), size=(1, 2)) for n, late in enumerate((0.0, 0.12, 0.24))])


SIX_SHEETS = ({"maw_snap": MawSnap, "maw_snap3d_one": stood(MawSnap), "air_lance": AirLance, "air_lance3d_one": stood(AirLance),
               "empty_nest": EmptyNestFlat, "nest_gust3d_one": NestGustOne}
              | _parts("big_mouth", BigMouth) | _parts("deep_dive", DeepDive) | _parts("hall_of_mirrors", HallOfMirrors)
              | _parts("steel_quill", SteelQuill, False) | _parts("pins_and_needles", PinsAndNeedles) | _parts("bolt_from_the_blue", BoltFromTheBlue)
              | _parts("lamp_spark", LampSpark) | _parts("spotlight", Spotlight) | _parts("lights_out", LightsOut))
SIX_VOLUMES = {"maw_snap3d": span_volume("MawSnap3D", MawSnap.__doc__, "maw_snap3d_one", MawSnap.RADIUS, 11, 6.0, maw_snap_bits),
               "air_lance3d": span_volume("AirLance3D", AirLance.__doc__, "air_lance3d_one", AirLance.RADIUS, 12, 4.0, air_lance_bits),
               "big_mouth3d": BigMouth3D, "empty_nest3d": EmptyNest3D, "deep_dive3d": DeepDive3D, "hall_of_mirrors3d": HallOfMirrors3D, "steel_quill3d": SteelQuill3D,
               "pins_and_needles3d": PinsAndNeedles3D, "bolt_from_the_blue3d": BoltFromTheBlue3D, "lamp_spark3d": LampSpark3D, "spotlight3d": Spotlight3D, "lights_out3d": LightsOut3D}
SIX_LINKS = {"signatures/%s" % name: name for name in ("big_mouth", "empty_nest", "deep_dive", "hall_of_mirrors", "pins_and_needles", "bolt_from_the_blue", "spotlight", "lights_out")}
SIX_EXTRA_LIBRARY = ["maw_snap", "air_lance", "steel_quill", "lamp_spark"]
SIX_HITS = {
    "signatures/big_mouth": ("big_mouth_hit", BigMouthHit, "PUSH"),
    "signatures/empty_nest": ("empty_nest_hit", EmptyNestHit, "PUSH"),
    "signatures/deep_dive": ("deep_dive_hit", DeepDiveHit, "SQUEEZE"),
    "signatures/hall_of_mirrors": ("hall_of_mirrors_hit", HallOfMirrorsHit, "TWIST"),
    "signatures/pins_and_needles": ("pins_and_needles_hit", PinsAndNeedlesHit, "PUSH"),
    "signatures/bolt_from_the_blue": ("bolt_from_the_blue_hit", BoltFromTheBlueHit, "SHOCK"),
    "signatures/spotlight": ("spotlight_hit", SpotlightHit, "PUSH"),
    "signatures/lights_out": ("lights_out_hit", LightsOutHit, "TWIST"),
}
