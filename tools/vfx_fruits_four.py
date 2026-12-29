"""I colpi dell'attacco base cambiati dai frutti, per gli ultimi quattro mostri: montone, scorpione,
pipistrello, axolotl. In volo, e un pezzo di raggio a testa (regole di vfx_fruits.py e
vfx_fruits_eight.py). Di chi sono lo dice SHEETS in tools/fruits.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_fruits import RayPiece
from vfx_fruits_eight import cut
from vfx_group_three import blade
from vfx_lines import Effect, capsule


def ram_horn(frame, x, y, size, way, hot=0, alpha=1.0):
    """Un corno d'ariete visto di lato: parte dalla fronte in (x, y), gira all'indietro e si arrotola. way = -1 sopra, 1 sotto."""
    marks = 26
    for outline in (True, False):
        for k in range(marks + 1):
            u = k / marks
            turn = -0.35 + u * 1.55 * math.tau * 0.78
            r = size * (1.0 - 0.72 * u)
            half = size * 0.36 * (1.0 - 0.72 * u)
            px = x - size * 0.75 + math.cos(turn) * r
            py = y + way * (size * 0.62 + math.sin(turn) * r)
            if outline:
                frame.disc(px, py, half + max(size * 0.12, 1.0), 0, MAIN, alpha)
            else:
                frame.disc(px, py, half, (2 if k % 4 == 0 else 5) + hot, MAIN, alpha)
                frame.disc(px, py - half * 0.4, half * 0.4, 7, MAIN, alpha)


def ram_brow(frame, x, y, size, alpha=1.0):
    """La fronte rovente del montone, che guarda a destra, coi due corni."""
    for grow, step in ((1.22, 1), (1.0, 3), (0.72, 5)):
        frame.fill(np.hypot((frame.px - x + size * 0.5) / 1.25, frame.py - y) <= size * grow, step, MAIN, alpha)
    frame.fill((np.hypot((frame.px - x + size * 0.1) / 0.8, frame.py - y) <= size * 0.72), 6, MAIN, alpha)
    frame.fill((np.hypot((frame.px - x - size * 0.15) / 0.5, frame.py - y) <= size * 0.55), 7, MAIN, alpha)
    for way in (-1, 1):
        ram_horn(frame, x - size * 0.1, y + way * size * 0.42, size * 0.95, way, 0, alpha)


def stinger(frame, points, size, alpha=1.0):
    """Una coda di sassi lungo i punti, dal piu' grosso al piu' piccolo, col pungiglione chiaro in fondo."""
    count = len(points)
    for grow, step in ((1.0 + 1.3 / size, 0), (1.0, 3)):
        for k, (x, y) in enumerate(points[:-1]):
            frame.disc(x, y, size * (1.0 - 0.42 * k / count) * grow, step, MAIN, alpha)
    for k, (x, y) in enumerate(points[:-1]):
        half = size * (1.0 - 0.42 * k / count)
        frame.disc(x - half * 0.22, y - half * 0.26, half * 0.6, 5, MAIN, alpha)
        frame.disc(x - half * 0.34, y - half * 0.4, half * 0.24, 7, MAIN, alpha)
    (ax, ay), (bx, by) = points[-2], points[-1]
    dx, dy = bx - ax, by - ay
    long = max(math.hypot(dx, dy), 0.1)
    wide = size * 0.62
    nx, ny = -dy / long * wide, dx / long * wide
    ex, ey = dx / long, dy / long
    frame.tri(ax + nx * 1.4, ay + ny * 1.4, ax - nx * 1.4, ay - ny * 1.4, bx + ex * 2.2, by + ey * 2.2, 0, MAIN, alpha)
    frame.tri(ax + nx, ay + ny, ax - nx, ay - ny, bx, by, 6, MAIN, alpha)
    frame.tri(ax + nx * 0.2, ay + ny * 0.2, ax - nx, ay - ny, bx, by, 7, MAIN, alpha)


def scythe(frame, x, y, size, turn, alpha=1.0, hot=0, fat=0.17, bend=0.95):
    """Una falce d'acciaio che parte dal perno (x, y) verso turn e si incurva."""
    points = []
    for k in range(13):
        u = k / 12
        a = turn + bend * u * u
        half = size * fat * max(math.sin(math.pi * (0.16 + 0.84 * u)), 0.0) ** 0.8
        points.append((x + math.cos(a) * size * u, y + math.sin(a) * size * u, max(half, 0.35)))
    blade(frame, points, hot, alpha)


def maw(frame, x, y, size, gape, clock, alpha=1.0):
    """Una bocca d'acqua scura vista di fronte, tonda: le labbra chiare, il buio che gira dentro, e dietro i ciuffi di branchie piegati dalla corsa. gape = quanto e' aperta (0-1), clock = giri."""
    tall = size * (0.5 + 0.5 * gape)
    for way, lean in ((-1, 0.95), (1, 0.95), (-1, 0.5), (1, 0.5), (0, 0.0)):
        a = way * lean
        sway = 0.1 * math.sin(clock * math.tau + a * 3.0)
        bx, by = x - math.cos(a) * size * 0.8, y + math.sin(a) * size * 0.8
        tx, ty = x - math.cos(a * 0.75 + sway) * size * 1.95, y + math.sin(a * 0.75 + sway) * size * 1.75
        capsule(frame, bx, by, tx, ty, size * 0.17 + 1.0, 1, MAIN, alpha)
        for n in range(1, 4):
            u = 0.25 + 0.22 * n
            px, py = bx + (tx - bx) * u, by + (ty - by) * u
            for side in (-1, 1):
                capsule(frame, px, py, px - size * 0.22, py + side * size * 0.22, 0.7, 6, MAIN, alpha)
        capsule(frame, bx, by, tx, ty, size * 0.12, 4, MAIN, alpha)
    ring = np.hypot((frame.px - x) / size, (frame.py - y) / tall)
    for far, step in ((1.0 + 1.5 / tall, 1), (1.0, 3), (0.9, 5), (0.7, 0)):
        frame.fill(ring <= far, step, MAIN, alpha)
    frame.fill((ring <= 0.96) & (ring >= 0.84) & (frame.py < y - tall * 0.1), 7, MAIN, alpha)
    # Il gorgo dentro: tre bracci che girano verso il fondo.
    angle = np.arctan2((frame.py - y) / tall, (frame.px - x) / size)
    for arm in range(3):
        along = np.mod(angle + math.tau * (arm / 3.0 + clock) - ring * 3.2, math.tau) / math.tau
        frame.fill((ring <= 0.62) & (ring >= 0.12) & (along < 0.13), 4, MAIN, alpha)


class FruitBrow(Effect):
    """Montone: una fronte di brace coi corni arrotolati, che carica da sola con le fiamme dietro. Si ripete."""

    SIZE = (56, 44)
    ORIGIN = (36, 22)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.75
    PREVIEW = "fire"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k, (y, long) in enumerate(((-6.0, 12.0), (0.0, 19.0), (6.0, 11.0), (-3.0, 15.0), (3.0, 16.0))):
            far = long + 3.0 * math.sin((phase * 2 + k * 0.37) * math.tau)
            frame.tri(-8, y - 3.8, -8, y + 3.8, -13 - far, y * 0.7 + 1.6 * math.sin((phase + k * 0.21) * math.tau), 3 if k < 3 else 5, MAIN, 0.9)
        ram_brow(frame, 4.0, 1.0 * math.sin(phase * math.tau), 9.0)
        frame.glow(4, 0, 13.0, 0.15)


class FruitStinger(Effect):
    """Scorpione: la coda di pietra staccata e arrotolata, che rotola col pungiglione che spunta. Si ripete."""

    SIZE = (48, 48)
    ORIGIN = (24, 24)
    SECONDS = 0.6
    LOOP = 0.6
    FPS = 20
    RADIUS = 0.9
    PREVIEW = "earth"

    def draw(self, frame):
        spin = self.t / self.SECONDS * math.tau
        points = []
        for k in range(8):
            u = k / 7
            a = spin - 4.7 + 4.7 * u
            r = 6.0 + 7.0 * u ** 1.5
            points.append((math.cos(a) * r, math.sin(a) * r))
        a = spin + 0.42
        points.append((math.cos(a) * 20.0, math.sin(a) * 20.0))
        frame.disc(0, 0, 6.0, 0)
        frame.disc(0, 0, 4.6, 2)
        stinger(frame, points, 5.0)


class FruitScythes(Effect):
    """Pipistrello: due falci incrociate su un perno, che girano. Si ripete ogni mezzo giro."""

    SIZE = (36, 36)
    ORIGIN = (18, 18)
    SECONDS = 0.2
    LOOP = 0.2
    FPS = 30
    RADIUS = 0.6
    PREVIEW = "metal"

    def draw(self, frame):
        spin = self.t / self.SECONDS * math.pi
        dist, angle = frame.polar(0, 0)
        # La scia di ognuna: un quarto di luna che si assottiglia dietro.
        for arm in range(2):
            late = np.mod(spin + arm * math.pi - 0.1 + 0.95 * (dist / 14.0) ** 2 - angle, math.tau)
            frame.fill((late < 1.25) & (dist <= 14.5) & (dist >= 14.5 - 5.0 * (1.0 - late / 1.25)), 4, MAIN, 0.75)
        for arm in range(2):
            scythe(frame, 0, 0, 14.5, spin + arm * math.pi, 1.0, 1)
        frame.disc(0, 0, 3.0, 0)
        frame.disc(0, 0, 1.9, 5)
        frame.put(-0.5, -0.8, 7)


class FruitMaw(Effect):
    """Axolotl: una bocca d'acqua scura che vola aprendosi e chiudendosi, e si tira dentro l'aria davanti. Si ripete."""

    SIZE = (54, 34)
    ORIGIN = (23, 17)
    SECONDS = 0.5
    LOOP = 0.5
    FPS = 20
    RADIUS = 0.7
    PREVIEW = "corruption"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        # Le bolle che restano indietro.
        for k in range(4):
            back = (phase + k * 0.25) % 1.0
            size = 2.6 * (1.0 - back) + 0.6
            y = (-6.0, 5.0, -2.0, 8.0)[k]
            frame.disc(-15 - 7 * back, y - 2 * back, size, 2, MAIN, 1.0 - 0.6 * back)
            frame.disc(-15.6 - 7 * back, y - 0.6 - 2 * back, size * 0.55, 6, MAIN, 1.0 - 0.6 * back)
        # L'aria che entra: trattini che corrono verso la gola.
        for k in range(6):
            run = (phase * 2 + k * 0.37) % 1.0
            side = (-1.0 if k % 2 else 1.0) * (3.0 + 2.6 * (k // 2))
            x = 30 - 18 * run
            capsule(frame, x, side * (1.25 - 0.8 * run), x - 5, side * (1.05 - 0.8 * run), 0.8, 5 if k % 2 else 6, MAIN, min(1.0, 3.0 * run) * 0.9)
        maw(frame, 3, 0, 10.5, 0.5 + 0.5 * math.cos(phase * math.tau), phase / 3.0)


class FruitRayCurls(RayPiece):
    """I riccioli di fuoco del montone: corni di brace arrotolati che corrono in avanti, uno sopra e uno sotto."""

    PREVIEW = "fire"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        run = self.t / self.SECONDS * 16.0
        flick = math.sin(self.t / self.SECONDS * math.tau)
        for x, way in ((0.0, -1), (8.0, 1)):
            for k in (-2, -1, 0, 1, 2):
                cx = k * 16.0 + x + run
                # La fiamma che resta indietro, e davanti il corno di brace che si arrotola.
                frame.tri(cx - 1, way * 1.0, cx - 1, way * 8.5, cx - 13.0, way * (4.0 + 1.6 * flick), 2)
                frame.tri(cx - 1, way * 2.4, cx - 1, way * 7.0, cx - 10.0, way * (4.2 + 1.6 * flick), 4)
        for x, way in ((0.0, -1), (8.0, 1)):
            for k in (-2, -1, 0, 1, 2):
                ram_horn(frame, k * 16.0 + x + run + 4.5, way * 1.0, 5.6, way)
        cut(frame)


class FruitRayTail(RayPiece):
    """La coda di sassi dello scorpione: anelli grossi, uno infilato nell'altro, con gli spuntoni di fianco."""

    PREVIEW = "earth"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        run = self.t / self.SECONDS * 16.0
        for k in (-2, -1, 0, 1):
            x = k * 16.0 + run
            for way in (-1, 1):
                frame.tri(x - 5, way * 4, x + 4.5, way * 4, x + 4.5, way * 12.0, 0)
                frame.tri(x - 3.4, way * 4, x + 3.2, way * 4, x + 3.6, way * 10.6, 6 if way < 0 else 4)
        for k in (1, 0, -1, -2):
            for x, size in ((8.0, 4.8), (0.0, 6.4)):
                at = k * 16.0 + x + run
                frame.disc(at, 0, size + 1.2, 0)
                frame.disc(at, 0, size, 2)
                frame.disc(at - 0.4, -1.0, size * 0.8, 4)
                frame.disc(at - 1.2, -2.6, size * 0.4, 6)
        cut(frame)


class FruitRayClaws(RayPiece):
    """Le artigliate del pipistrello: mezzelune d'acciaio che scattano in fila."""

    PREVIEW = "metal"
    SECONDS = 0.2
    LOOP = 0.2
    FPS = 30

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        run = self.t / self.SECONDS * 16.0
        for x in (0.0, 8.0):
            for k in (-2, -1, 0, 1):
                cx = k * 16.0 + x + run
                lean = frame.px - cx + frame.py * 0.5
                bend = 3.6 * (1.0 - (frame.py / 9.5) ** 2)
                off = lean - bend
                thick = 2.2 * np.clip(1.0 - np.abs(frame.py) / 9.5, 0.0, 1.0)
                there = inside & (np.abs(frame.py) <= 9.5)
                frame.fill(there & (np.abs(off) <= thick + 0.9), 1)
                frame.fill(there & (np.abs(off) <= thick), 4)
                frame.fill(there & (off >= 0) & (off <= thick * 0.8), 7)


class FruitRayGulp(RayPiece):
    """Il risucchio dell'axolotl: gli anelli d'acqua scura corrono all'indietro, verso la sua bocca."""

    PREVIEW = "corruption"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        run = -self.t / self.SECONDS * 16.0
        # I fili d'aria, svelti il doppio.
        for y, shift in ((-6.0, 0.0), (-2.0, 7.0), (2.4, 3.0), (6.2, 11.0)):
            off = np.mod(frame.px - run * 2.0 + shift, 16.0)
            frame.fill(inside & (np.abs(frame.py - y) <= 0.7) & (off < 7.0), 5)
        for k in (-1, 0, 1, 2):
            dist = np.hypot((frame.px - k * 16.0 - run) / 0.5, frame.py)
            front = frame.px - k * 16.0 - run < 0.0
            frame.fill(inside & (np.abs(dist - 8.8) <= 2.6), 1)
            frame.fill(inside & (np.abs(dist - 8.8) <= 1.7), 4)
            frame.fill(inside & front & (np.abs(dist - 8.8) <= 1.0), 7)
        cut(frame)


FOUR_SHEETS = {
    "fruit_brow": FruitBrow, "fruit_stinger": FruitStinger, "fruit_scythes": FruitScythes, "fruit_maw": FruitMaw,
    "fruit_ray_curls": FruitRayCurls, "fruit_ray_tail": FruitRayTail, "fruit_ray_claws": FruitRayClaws, "fruit_ray_gulp": FruitRayGulp,
}
