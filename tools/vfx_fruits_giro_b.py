"""I colpi dell'attacco base cambiati dai frutti, secondo giro: cuculo, martin pescatore, istrice,
lucciola, ghepardo, rana, gipeto, bruco. In volo, e un pezzo di raggio a testa (regole di
vfx_fruits.py e vfx_fruits_eight.py). Di chi sono lo dice SHEETS in tools/fruits.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel_far import local
from vfx_fruits import RayPiece
from vfx_fruits_eight import cut
from vfx_group_seven import bone
from vfx_lines import Effect, capsule, star


def gape(frame, x, y, size, open_, alpha=1.0):
    """La bocca del pulcino di cuculo vista di lato, aperta verso destra: due meta' di becco larghe e, dentro, la gola accesa."""
    if size < 1.0:
        return
    for way in (-1, 1):
        lx, ly = local(frame, x, y, way * 0.72 * open_)
        ly = ly * way
        u = np.clip(lx / size, 0.0, 1.0)
        # Il becco: gonfio all'angolo (la carne chiara dei nidiacei), dritto, con la punta che chiude.
        outer = size * (0.36 * (1.0 - u) ** 0.5 + 0.02) * (1.0 + 0.25 * np.exp(-((u - 0.06) / 0.1) ** 2))
        there = (lx >= -size * 0.06) & (lx <= size)
        frame.fill(there & (ly >= -1.2) & (ly <= outer + 1.3), 0, MAIN, alpha)
        frame.fill(there & (ly >= 0.0) & (ly <= outer), 3, MAIN, alpha)
        frame.fill(there & (ly >= outer * 0.45) & (ly <= outer * 0.92) & (u > 0.14), 5 if way < 0 else 4, MAIN, alpha)
        frame.fill(there & (ly >= -1.0) & (ly <= max(size * 0.05, 0.9)) & (u < 0.93), 7, MAIN, alpha)
        frame.fill((np.hypot(lx - size * 0.02, ly - size * 0.2) <= size * 0.13), 6, MAIN, alpha)
    if open_ > 0.15:
        # La gola: un triangolo di buio con la lingua.
        dist, angle = frame.polar(x, y, 1.0)
        inside = (np.abs(angle) < 0.66 * open_) & (dist < size * 0.72) & (dist > size * 0.05)
        frame.fill(inside, 1, MAIN, alpha)
        frame.fill(inside & (dist < size * 0.55) & (np.abs(angle) < 0.3 * open_), 4, MAIN, alpha)
        frame.disc(x + size * 0.48, y, size * 0.1 * open_ + 0.4, 6, MAIN, alpha)


def lance(frame, x, y, long, half, alpha=1.0, turn=0.0):
    """Il becco del martin pescatore fatto d'aria: una lancia lunghissima, la cresta a ciuffi dietro. Punta in x."""
    lx, ly = local(frame, x, y, turn)
    u = np.clip(-lx / long, 0.0, 1.0)
    there = (lx <= 0.0) & (lx >= -long)
    for share, step in ((1.5, 1), (1.0, 3)):
        frame.fill(there & (np.abs(ly) <= half * share * (u ** 0.7) + (0.8 if share > 1 else 0.0)), step, MAIN, alpha)
    frame.fill(there & (ly <= 0.0) & (ly >= -half * 0.8 * u ** 0.7), 5, MAIN, alpha)
    frame.fill(there & (np.abs(ly + half * 0.1) <= 0.7), 7, MAIN, alpha)
    c, s = math.cos(turn), math.sin(turn)
    for k, (up, back) in enumerate(((1.9, 0.34), (1.1, 0.5), (-1.1, 0.5), (-1.9, 0.34))):
        bx, by = x - c * long * 0.94, y - s * long * 0.94
        tx, ty = bx - c * long * back + s * half * up * 1.6, by - s * long * back - c * half * up * 1.6
        frame.tri(bx + s * half * 0.9, by - c * half * 0.9, bx - s * half * 0.9, by + c * half * 0.9, tx, ty, 1, MAIN, alpha)
        frame.tri(bx + s * half * 0.5, by - c * half * 0.5, bx - s * half * 0.5, by + c * half * 0.5, tx + c * 1.5, ty + s * 1.5, 4 if k % 2 else 6, MAIN, alpha)


def quill(frame, x, y, turn, long, half, alpha=1.0):
    """Un aculeo d'istrice d'acciaio: a fusto, a bande chiare e scure, con la punta che brilla. Punta in (x, y)."""
    lx, ly = local(frame, x, y, turn)
    u = -lx / long
    there = (u >= 0.0) & (u <= 1.0)
    body = half * np.clip(u / 0.34, 0.0, 1.0) ** 0.8 * np.clip((1.0 - u) / 0.12, 0.35, 1.0)
    frame.fill(there & (np.abs(ly) <= body + 1.1), 0, MAIN, alpha)
    band = np.mod(u * 5.0, 1.0) < 0.5
    frame.fill(there & (np.abs(ly) <= body) & band, 2, MAIN, alpha)
    frame.fill(there & (np.abs(ly) <= body) & ~band, 5, MAIN, alpha)
    frame.fill(there & (ly <= 0.0) & (ly >= -body * 0.7) & ~band, 7, MAIN, alpha)
    frame.fill(there & (u < 0.26) & (np.abs(ly) <= body), 6, MAIN, alpha)
    frame.put(x, y, 7, MAIN, alpha)


def lamp(frame, x, y, size, on, beat, alpha=1.0):
    """Una lanterna viva: la pancia accesa della lucciola, a tre anelli, con due alucce che battono. on: quanto fa luce."""
    for way in (-1, 1):
        a = way * (0.9 + 0.35 * beat)
        cx, cy = x - size * 0.5 - math.cos(a) * size * 0.95, y - math.sin(a) * size * 1.15
        lx, ly = local(frame, cx, cy, math.atan2(y - cy, x - size * 0.4 - cx))
        oval = (lx / (size * 1.0)) ** 2 + (ly / (size * 0.42)) ** 2
        frame.fill(oval <= 1.0, 2, MAIN, alpha * 0.85)
        frame.fill(oval <= 0.55, 4, MAIN, alpha * 0.85)
    for share, step in ((1.0, 1), (0.86, 3), (0.7, 5 if on > 0.4 else 4), (0.46, 7 if on > 0.4 else 5)):
        frame.disc(x, y, size * share, step, MAIN, alpha)
    for k in (-1, 0, 1):
        frame.fill((np.abs(frame.px - x - k * size * 0.5 - 0.06 * (frame.py - y) ** 2 / size) <= 0.55) & (np.hypot(frame.px - x, frame.py - y) <= size * 0.9), 3, MAIN, alpha)
    frame.disc(x - size * 1.0, y, size * 0.36, 0, MAIN, alpha)
    frame.glow(x, y, size * 2.4, 0.5 * on)


def paw(frame, x, y, size, turn, alpha=1.0, hot=0):
    """Un'orma di ghepardo che brucia: il cuscinetto, quattro dita e le unghie."""
    c, s = math.cos(turn), math.sin(turn)

    def at(u, v):
        return x + (u * c - v * s) * size, y + (u * s + v * c) * size

    for grow, step in ((1.3, 1), (0.0, 4 + hot)):
        for u, v, r in ((-0.3, -0.26, 0.36), (-0.3, 0.26, 0.36), (-0.02, 0.0, 0.4)):
            frame.disc(*at(u, v), r * size + grow, step, MAIN, alpha)
        for u, v in ((0.36, -0.62), (0.68, -0.24), (0.68, 0.24), (0.36, 0.62)):
            frame.disc(*at(u, v), 0.2 * size + grow, step, MAIN, alpha)
    for u, v in ((0.36, -0.62), (0.68, -0.24), (0.68, 0.24), (0.36, 0.62)):
        frame.disc(*at(u, v), 0.1 * size, 7, MAIN, alpha)
        ax, ay = at(u + 0.18, v * 1.12)
        bx, by = at(u + 0.46, v * 1.22)
        capsule(frame, ax, ay, bx, by, max(size * 0.05, 0.6), 7, MAIN, alpha)
    frame.disc(*at(-0.14, 0.0), 0.26 * size, 6, MAIN, alpha)
    frame.disc(*at(-0.1, 0.0), 0.12 * size, 7, MAIN, alpha)


def lily(frame, x, y, size, turn, alpha=1.0, bloom=1.0):
    """Una foglia di ninfea con lo spacco e, in mezzo, il fiore aperto: gira piano su se' stessa."""
    dist, angle = frame.polar(x, y, 1.0)
    gap = np.abs(np.mod(angle - turn + math.pi, math.tau) - math.pi)
    leaf = (dist <= size) & ((gap > 0.24) | (dist < size * 0.2))
    frame.fill((dist <= size + 1.3) & ((gap > 0.24 - 1.3 / np.maximum(dist, 2.0)) | (dist < size * 0.2)), 0, MAIN, alpha)
    frame.fill(leaf, 2, MAIN, alpha)
    frame.fill(leaf & (dist <= size * 0.9), 3, MAIN, alpha)
    ribs = np.abs(np.mod((angle - turn) * 9.0 / math.tau, 1.0) - 0.5) > 0.5 - 1.1 / np.maximum(dist, 2.5)
    frame.fill(leaf & ribs & (dist <= size * 0.92) & (dist > size * 0.3), 4, MAIN, alpha)
    frame.fill(leaf & (dist >= size * 0.86) & (dist <= size * 0.97) & (np.sin(angle) < -0.2), 6, MAIN, alpha)
    for ring, (long, count, step) in enumerate(((0.62, 7, 5), (0.42, 6, 7))):
        for k in range(count):
            a = turn * 0.6 + math.tau * (k + 0.5 * ring) / count
            c, s = math.cos(a), math.sin(a)
            far = size * long * bloom
            half = size * 0.13 * bloom + 0.3
            for grow, tone in ((1.0, 1), (0.0, step)):
                frame.tri(x - s * (half + grow), y + c * (half + grow), x + s * (half + grow), y - c * (half + grow), x + c * (far + grow), y + s * (far + grow), tone, MAIN, alpha)
    frame.disc(x, y, size * 0.13 * bloom + 0.4, 6, MAIN, alpha)


def spool(frame, x, y, size, turn, alpha=1.0):
    """Un gomitolo di seta: una palla chiara con le spire che le girano attorno."""
    frame.disc(x, y, size + 1.2, 1, MAIN, alpha)
    frame.disc(x, y, size, 3, MAIN, alpha)
    dist = np.hypot(frame.px - x, frame.py - y)
    for lean, step in ((0.5, 5), (-0.9, 6), (1.9, 7)):
        lx, ly = local(frame, x, y, lean + turn)
        strands = np.abs(np.mod(ly + 0.05 * lx ** 2 / max(size * 0.12, 1.0) + 40.0, 3.2) - 1.6) < 0.62
        frame.fill((dist <= size - 0.8) & strands & (np.abs(ly) < size * 0.36), step, MAIN, alpha)
    frame.disc(x - size * 0.35, y - size * 0.42, size * 0.2, 7, MAIN, alpha)


class FruitGape(Effect):
    """Cuculo: una bocca di pulcino che vola da sola e si apre e si chiude, con due piumette che le stanno dietro. Si ripete."""

    SIZE = (48, 42)
    ORIGIN = (19, 21)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "corruption"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        open_ = 0.25 + 0.75 * abs(math.sin(phase * math.pi))
        for way in (-1, 1):
            sway = 2.5 * math.sin(phase * math.tau + way)
            frame.tri(-2, way * 4 - 2, -2, way * 4 + 2, -14, way * 9 + sway, 1)
            frame.tri(-3, way * 4 - 1, -3, way * 4 + 1, -12, way * 8.4 + sway, 4)
        frame.disc(-1, 0, 7.6, 0)
        frame.disc(-1, 0, 6.4, 2)
        frame.disc(-2, -1.6, 4.0, 3)
        gape(frame, 0, 0, 21.0, open_)
        # L'occhietto chiuso del nidiaceo.
        frame.line(-4, -3, -1, -4, 7)


class FruitLance(Effect):
    """Martin pescatore: una lancia d'aria col ciuffo, che buca due anelli di vento. Si ripete."""

    SIZE = (70, 30)
    ORIGIN = (46, 15)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.4
    PREVIEW = "air"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(2):
            back = (phase + k * 0.5) % 1.0
            x = 10 - 34 * back
            dist = np.hypot((frame.px - x) / 0.38, frame.py)
            size = 5.0 + 7.0 * back
            frame.fill(np.abs(dist - size) <= 2.2 * (1.0 - 0.5 * back), 3, MAIN, 1.0 - 0.7 * back)
            frame.fill(np.abs(dist - size) <= 1.0 * (1.0 - 0.5 * back), 6, MAIN, 1.0 - 0.7 * back)
        lance(frame, 20, 0, 40.0, 4.6)


class FruitQuills(Effect):
    """Istrice: tre aculei in formazione, a punta, che fremono. Si ripete."""

    SIZE = (48, 28)
    ORIGIN = (33, 14)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.35
    PREVIEW = "metal"

    def draw(self, frame):
        phase = self.t / self.SECONDS * math.tau
        for way, back in ((-1, 7), (1, 7), (0, 0)):
            quill(frame, 13 - back, way * 8.2, way * 0.2 + 0.04 * math.sin(phase + way * 2), 32.0 if way == 0 else 26.0, 2.1)


class FruitLamp(Effect):
    """Lucciola: una lanternina che vola, batte le alucce e si accende e si spegne a colpi. Si ripete."""

    SIZE = (48, 44)
    ORIGIN = (28, 22)
    SECONDS = 0.5
    LOOP = 0.5
    FPS = 20
    RADIUS = 0.7
    PREVIEW = "lightning"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        on = 1.0 if phase < 0.5 else 0.25
        lamp(frame, 3, 0, 8.6, on, math.sin(phase * math.tau * 3.0))
        if on > 0.5:
            reach = 12.0 + 4.0 * math.sin(phase * math.tau)
            for k in range(8):
                a = math.tau * k / 8 + 0.2
                capsule(frame, 3 + math.cos(a) * 11, math.sin(a) * 11, 3 + math.cos(a) * reach, math.sin(a) * reach, 0.9, 7)


class FruitPaw(Effect):
    """Ghepardo: un'orma rovente che corre, con le fiamme tirate indietro dalla velocita'. Si ripete."""

    SIZE = (54, 36)
    ORIGIN = (36, 18)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.5
    PREVIEW = "fire"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(5):
            y = (k - 2) * 4.4
            long = 17.0 + 7.0 * math.sin(phase * math.tau + k * 2.3)
            frame.tri(-2, y - 3.0, -2, y + 3.0, -6 - long, y * 0.8, 2 + k % 2)
            frame.tri(-2, y - 1.6, -2, y + 1.6, -4 - long * 0.7, y * 0.85, 5)
        paw(frame, 2, 0, 11.0, 0.08 * math.sin(phase * math.tau))
        frame.glow(4, 0, 14.0, 0.2)


class FruitLily(Effect):
    """Rana: una ninfea che scivola sull'aria come sull'acqua, e lascia due cerchi. Si ripete."""

    SIZE = (60, 46)
    ORIGIN = (34, 23)
    SECONDS = 0.8
    LOOP = 0.8
    FPS = 15
    RADIUS = 0.9
    PREVIEW = "water"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(2):
            back = (phase + k * 0.5) % 1.0
            dist, _angle = frame.polar(-6 - 9 * back, 0, 1.0)
            size = 11.0 + 9.0 * back
            frame.fill((np.abs(dist - size) <= 1.3 * (1.0 - back)) & (frame.px < -2), 5, MAIN, 1.0 - 0.6 * back)
        lily(frame, 2, 0, 15.5, phase * math.tau, 1.0, 1.0 + 0.08 * math.sin(phase * math.tau))


class FruitBone(Effect):
    """Gipeto: un osso che vola roteando, e perde scheggine. Si ripete ogni giro."""

    SIZE = (48, 44)
    ORIGIN = (26, 22)
    SECONDS = 0.45
    LOOP = 0.45
    FPS = 20
    RADIUS = 0.7
    PREVIEW = "corruption"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        turn = phase * math.tau
        # La scia del giro: due archi viola dietro alle teste.
        dist, angle = frame.polar(0, 0, 1.0)
        for way in (0.0, math.pi):
            late = np.mod(turn + way - angle, math.tau)
            band = (np.abs(dist - 14.0) <= 3.4 * (1.0 - late / 1.5)) & (late < 1.5)
            frame.fill(band, 3)
            frame.fill(band & (np.abs(dist - 14.0) <= 1.6 * (1.0 - late / 1.5)), 5)
        bone(frame, 0, 0, turn, 24.0, 2.9)
        for k in range(3):
            back = (phase + k * 0.33) % 1.0
            frame.put(-10 - 12 * back, (-7, 6, 1)[k], 6, GREY, 1.0 - back)


class FruitSpool(Effect):
    """Bruco: un gomitolo di seta che rotola e si srotola: il filo gli resta dietro, a onde. Si ripete."""

    SIZE = (54, 32)
    ORIGIN = (37, 16)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.4
    PREVIEW = "nature"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        inside = (frame.px >= -34) & (frame.px <= 0)
        for shift, thin in ((0.0, 1.0), (2.1, 0.7)):
            wave = np.sin(frame.px / 5.2 + phase * math.tau + shift) * np.clip(-frame.px / 14.0, 0.0, 1.0) * 4.6
            fade = np.clip((frame.px + 34.0) / 12.0, 0.0, 1.0)
            far = np.abs(frame.py - wave)
            frame.fill(inside & (far <= 1.9 * thin * fade), 2)
            frame.fill(inside & (far <= 0.9 * thin * fade), 7)
        spool(frame, 3, 0, 8.4, phase * math.tau)


class FruitRayGapes(RayPiece):
    """Le bocche del cuculo, una nell'altra, che si aprono e si chiudono correndo avanti."""

    PREVIEW = "corruption"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        open_ = 0.45 + 0.5 * abs(math.sin(self.t / self.SECONDS * math.pi))
        for k in (1, 0, -1, -2):
            gape(frame, k * 16.0 + run - 6.0, 0, 15.0, open_)
        cut(frame)


class FruitRayLances(RayPiece):
    """Le lance del martin pescatore: una dietro l'altra, sfalsate su due corsie, con un filo di vento."""

    PREVIEW = "air"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        run = self.t / self.SECONDS * 16.0
        frame.fill(inside & (np.abs(frame.py) <= 1.3), 3)
        for y, shift in ((-4.0, 0.0), (4.0, 8.0)):
            for k in (-2, -1, 0, 1, 2):
                lance(frame, k * 16.0 + shift + run, y, 13.0, 2.5)
        cut(frame)


class FruitRayQuills(RayPiece):
    """Gli aculei dell'istrice: una pioggia fitta, tutti di punta, su tre corsie."""

    PREVIEW = "metal"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        for y, shift in ((-5.6, 5.0), (5.6, 11.0), (0.0, 0.0)):
            for k in (-2, -1, 0, 1, 2, 3):
                quill(frame, k * 16.0 + shift + run, y, 0.0, 14.5, 2.0)
        cut(frame)


class FruitRayLamps(RayPiece):
    """Il filo di luci della lucciola: lampadine in fila, e l'accensione che corre da una all'altra."""

    PREVIEW = "lightning"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        droop = 2.0 * self.wave(frame, 1, 0.0)
        frame.fill(inside & (np.abs(frame.py - droop) <= 1.3), 1)
        frame.fill(inside & (np.abs(frame.py - droop) <= 0.5), 4)
        phase = self.t / self.SECONDS
        for n, (x, y) in enumerate(((-4.0, -3.4), (4.0, 3.4))):
            on = 0.5 + 0.5 * math.cos((phase - n * 0.5) * math.tau)
            size = 3.6 + 1.4 * on
            frame.disc(x, y, size + 1.1, 1)
            frame.disc(x, y, size, 5 if on > 0.5 else 3)
            frame.disc(x, y, size * 0.6, 7 if on > 0.5 else 5)
            if on > 0.5:
                star(frame, x, y, int(3 + 6 * on))
        cut(frame)
        frame.light += np.where(inside, 0.25 * np.exp(-(frame.py / 7.0) ** 2), 0.0)


class FruitRayPaws(RayPiece):
    """La corsa del ghepardo: orme roventi, destra e sinistra, su una scia di brace."""

    PREVIEW = "fire"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        run = self.t / self.SECONDS * 16.0
        half = 4.4 + 1.2 * self.wave(frame, 2, 2.0)
        frame.fill(inside & (np.abs(frame.py) <= half), 1)
        frame.fill(inside & (np.abs(frame.py) <= half * 0.6), 2)
        for y, shift in ((-5.0, 0.0), (5.0, 8.0)):
            for k in (-2, -1, 0, 1):
                paw(frame, k * 16.0 + shift + run, y, 5.0, 0.0, 1.0, 1)
        cut(frame)


class FruitRayRipples(RayPiece):
    """Il canto della rana: onde d'acqua ad arco, una dietro l'altra, con una ninfea ogni tanto."""

    PREVIEW = "water"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        for k in (-2, -1, 0, 1, 2):
            x = k * 16.0 + run
            for shift, size in ((0.0, 11.0), (-7.0, 8.0)):
                dist = np.hypot((frame.px - x - shift + 8.0) / 0.72, frame.py)
                front = frame.px > x + shift - 6.0
                frame.fill(front & (np.abs(dist - size) <= 2.4), 1)
                frame.fill(front & (np.abs(dist - size) <= 1.5), 4)
                frame.fill(front & (np.abs(dist - size) <= 0.6), 7)
        for k in (-2, -1, 0, 1):
            lily(frame, k * 16.0 + run + 4.0, 0, 4.6, 0.6)
        cut(frame)


class FruitRayBones(RayPiece):
    """La grandinata d'ossa del gipeto: femori che rotolano uno dietro l'altro."""

    PREVIEW = "corruption"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        phase = self.t / self.SECONDS
        for way in (-1, 1):
            middle = way * 5.5 * self.wave(frame, 1, 1.0)
            frame.fill(inside & (np.abs(frame.py - middle) <= 1.7), 2)
            frame.fill(inside & (np.abs(frame.py - middle) <= 0.7), 5)
        for k in (-2, -1, 0, 1):
            # Da un pezzo all'altro l'osso ha girato di mezzo giro: uguale.
            bone(frame, k * 16.0 + phase * 16.0, 0, phase * math.pi + 0.7, 14.0, 1.8)
        cut(frame)


class FruitRaySilk(RayPiece):
    """La treccia di seta del bruco: tre capi che si intrecciano stretti, e un nodo che ci corre."""

    PREVIEW = "nature"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        for shift in (0.0, math.tau / 3, math.tau * 2 / 3):
            middle = 5.2 * self.wave(frame, 1, 1.0, shift)
            front = np.cos((frame.px / 16.0 - self.t / self.SECONDS) * math.tau + shift) > 0.0
            far = np.abs(frame.py - middle)
            frame.fill(inside & (far <= 2.4), 1)
            frame.fill(inside & (far <= 1.5) & ~front, 3)
            frame.fill(inside & (far <= 1.5) & front, 5)
            frame.fill(inside & (far <= 0.6) & front, 7)
        run = self.t / self.SECONDS * 16.0
        for k in (-2, -1, 0, 1):
            x = k * 16.0 + run
            capsule(frame, x - 0.6, -5.6, x + 0.6, 5.6, 2.6, 1)
            capsule(frame, x - 0.6, -5.4, x + 0.6, 5.4, 1.6, 6)
            frame.line(x, -5, x + 1, 5, 7)
        cut(frame)


GIRO_B_SHEETS = {
    "fruit_gape": FruitGape, "fruit_lance": FruitLance, "fruit_quills": FruitQuills, "fruit_lamp": FruitLamp,
    "fruit_paw": FruitPaw, "fruit_lily": FruitLily, "fruit_bone": FruitBone, "fruit_spool": FruitSpool,
    "fruit_ray_gapes": FruitRayGapes, "fruit_ray_lances": FruitRayLances, "fruit_ray_quills": FruitRayQuills, "fruit_ray_lamps": FruitRayLamps,
    "fruit_ray_paws": FruitRayPaws, "fruit_ray_ripples": FruitRayRipples, "fruit_ray_bones": FruitRayBones, "fruit_ray_silk": FruitRaySilk,
}
