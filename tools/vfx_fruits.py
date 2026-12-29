"""I colpi dell'attacco base cambiati dai frutti (tools/fruits.py), per il forno degli effetti:
la lama che si stacca dal furetto, l'onda della medusa, i chiodi, il pezzo di raggio che si ripete;
spuntoni, rovi, mascelle e mezzelune degli altri mostri, e i loro raggi.
Li muove e li disegna FruitShots (scripts/systems/fruit_shots.gd), non AttackEffects.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_lines import Effect, bolt, capsule, crag, zigzag


class FruitBlade(Effect):
    """Una lama che vola verso destra: la punta accesa, il filo doppio e due lingue di fiamma dietro. Si ripete."""

    SIZE = (40, 24)
    ORIGIN = (24, 12)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.4

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k, side in enumerate((-1, 1, 0)):
            long = 9.0 + 3.5 * math.sin((phase + k * 0.37) * math.tau)
            wave = 1.6 * math.sin((phase * 2 + k * 0.31) * math.tau)
            frame.tri(-3, side * 2.6 - 2.0, -3, side * 2.6 + 2.0, -5 - long, side * 3.6 + wave, 3 if side else 4, MAIN, 0.85)
        # La lama: scura fuori, chiara in mezzo, bianca sul filo.
        for half, tip, back, step in ((5.6, 10.5, -5.0, 2), (4.4, 9.5, -4.0, 5), (2.6, 8.5, -2.0, 6), (1.1, 7.5, 0.0, 7)):
            frame.tri(back, -half, back, half, tip, 0, step)
            frame.tri(back, -half, back, half, back - 3.0, 0, step)
        frame.glow(1, 0, 10.0, 0.4)


class FruitRing(Effect):
    """Un'onda stesa a terra: ogni fotogramma è l'anello un po' più largo, così il filo resta spesso uguale."""

    RADIUS = 0.25  # quanto cresce da un fotogramma all'altro
    COUNT = 24
    SIZE = (208, 208)
    ORIGIN = (104, 104)
    FPS = 30
    SECONDS = COUNT / 30.0
    FLAT = True
    PREVIEW = "water"

    def draw(self, frame):
        k = int(round(self.t * self.FPS))
        reach = (k + 1) * self.RADIUS * PPU
        dist, turn = frame.polar(0, 0)
        ripple = 0.8 * np.sin(turn * 7 + k * 0.9) + 0.5 * np.sin(turn * 13 - k * 1.7)
        edge = reach - 1.0 + ripple * min(reach / 24.0, 1.0)
        thick = min(2.2 + reach * 0.03, 4.5)
        frame.fill(np.abs(dist - edge + thick * 0.5) <= thick * 0.5 + 1.2, 2)
        frame.fill(np.abs(dist - edge + thick * 0.5) <= thick * 0.5, 4)
        frame.fill(np.abs(dist - edge + 0.9) <= 0.9, 6)
        frame.fill((np.abs(dist - edge + 0.9) <= 0.9) & (np.sin(turn * 5 + k * 1.3) > 0.55), 7)
        # Dietro resta un velo rado, che dice da che parte va.
        frame.fill((dist < edge - thick) & (dist > edge - thick * 3.2), 4, MAIN, 0.22)
        frame.light += 0.28 * np.exp(-((dist - edge) / 5.0) ** 2)


class FruitNail(Effect):
    """Un chiodo piantato: spunta in un attimo, poi resta, con un riflesso che lo percorre."""

    SIZE = (24, 28)
    ORIGIN = (12, 22)
    INTRO = 0.2
    LOOP = 0.6
    SECONDS = 0.8
    FPS = 20
    RADIUS = 0.45

    def draw(self, frame):
        up = ease_out(min(self.t / self.INTRO, 1.0)) if self.t > 0 else 0.25
        shine = max(self.t - self.INTRO, 0.0) / self.LOOP
        # Una macchia dell'elemento ai piedi, poi tre punte di ferro.
        frame.disc(0, 0, 6.5, 2, MAIN, 0.7, 0.45)
        frame.disc(0, 0, 4.5, 4, MAIN, 0.8, 0.45)
        for x, lean, tall in ((-3.5, -2.5, 9.0), (3.5, 2.5, 9.5), (0.0, 0.4, 14.0)):
            high = tall * up
            frame.tri(x - 2.6, 1.2, x + 2.6, 1.2, x + lean, -high - 1.4, 0, GREY)
            frame.tri(x - 1.6, 0.6, x + 1.6, 0.6, x + lean, -high, 3, GREY)
            frame.tri(x - 1.2, 0.6, x + 0.1, 0.6, x + lean, -high, 6, GREY)
            frame.put(x + lean * shine, -high * shine, 7, MAIN)
        frame.glow(0, -2, 8.0, 0.3)


class FruitRay(Effect):
    """Un pezzo di raggio lungo un'unità, da ripetere uno dopo l'altro: il bordo ondeggia e corre verso destra."""

    SIZE = (16, 24)
    ORIGIN = (8, 12)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.5

    def draw(self, frame):
        phase = self.t / self.SECONDS
        inside = np.abs(frame.px) <= 8.0
        along = (frame.px / 16.0 - phase) * math.tau
        top = 6.4 + 1.3 * np.sin(along * 2) + 0.6 * np.sin(along * 3 + 1.0)
        low = 6.4 + 1.3 * np.sin(along * 2 + 2.1) + 0.6 * np.sin(along * 3 + 2.6)
        half = np.where(frame.py < 0, top, low)
        height = np.abs(frame.py)
        for share, step in ((1.0, 2), (0.8, 4), (0.55, 5), (0.36, 6), (0.18, 7)):
            frame.fill(inside & (height <= half * share), step)
        frame.light += np.where(inside, 0.4 * np.exp(-(frame.py / 8.0) ** 2), 0.0)


class FruitSpike(Effect):
    """Uno spuntone della fila che corre: esce di scatto, resta un attimo e ricade nel terreno. Si vede una volta."""

    SIZE = (36, 42)
    ORIGIN = (18, 34)
    SECONDS = 0.6
    FPS = 20
    RADIUS = 0.7
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t / self.SECONDS
        up = min(t / 0.18, 1.0)
        down = min(max((t - 0.5) / 0.5, 0.0), 1.0)
        high = max((0.35 + 0.65 * ease_out(up)) * (1.0 - down ** 1.6), 0.06)
        frame.disc(0, 0, 8.5, 1, GREY, 0.75 * (1.0 - 0.5 * down), GROUND)
        frame.disc(0, 0, 6.0, 3, MAIN, 0.8 * (1.0 - 0.5 * down), GROUND)
        for x, tall, wide, lean, alpha in ((-6, 11, 8, -2, 1.0), (6.5, 9, 7, 2, 1.0), (0, 27, 13, 1.5, 1.0)):
            crag(frame, x, 1, tall * high, wide, lean, alpha)
        # Le briciole che saltano mentre esce.
        for k in range(5):
            u = t * 1.6 - k * 0.04
            if 0.0 < u < 1.0:
                frame.put(-9 + k * 4.5, -4 - 30 * u * (1.0 - u) * (1.0 + 0.2 * k), 5 if k % 2 else 4, MAIN)
                frame.put(-8 + k * 4.5, -4 - 30 * u * (1.0 - u) * (1.0 + 0.2 * k), 3, MAIN)


class FruitCrest(Effect):
    """Un pezzo della cresta di pietra che resta in piedi: spunta, poi trema appena."""

    SIZE = (36, 44)
    ORIGIN = (18, 36)
    INTRO = 0.15
    LOOP = 0.4
    SECONDS = 0.55
    FPS = 20
    RADIUS = 0.5
    PREVIEW = "earth"

    def draw(self, frame):
        up = ease_out(min(self.t / self.INTRO, 1.0)) if self.t > 0 else 0.3
        phase = max(self.t - self.INTRO, 0.0) / self.LOOP * math.tau
        frame.disc(0, 0, 9.0, 1, GREY, 0.7, GROUND)
        crag(frame, -6, 1, (17 + 1.5 * math.sin(phase)) * up, 11, -3, 1.0)
        crag(frame, 6, 1, (14 + 1.5 * math.sin(phase + 2.0)) * up, 10, 3, 1.0)
        crag(frame, 0, 2, (27 + 2.0 * math.sin(phase + 4.0)) * up, 13, 1.0, 1.0)
        for k in range(4):
            u = (phase / math.tau + k * 0.27) % 1.0
            frame.put(-9 + k * 6, -2 - 22 * u * (1.0 - u), 5, MAIN)


class FruitVine(Effect):
    """Un arco di rovo che striscia: esce da terra, si inarca e ci rientra, poi appassisce. Si vede una volta."""

    SIZE = (34, 32)
    ORIGIN = (17, 25)
    SECONDS = 0.7
    FPS = 20
    RADIUS = 0.5
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t / self.SECONDS
        grown = ease_out(min((t + 0.12) / 0.34, 1.0))
        dry = min(max((t - 0.55) / 0.45, 0.0), 1.0)
        fade = 1.0 - 0.8 * dry
        high = 13.0 * (1.0 - 0.75 * dry)
        for side in (-10, 10 if grown >= 1.0 else -10):
            frame.disc(side, 0, 4.0, 1, GREY, 0.7 * fade, GROUND)
        parts = 22
        spots = []
        for k in range(int(parts * grown) + 1):
            v = k / parts
            spots.append((-10 + 20 * v, 1.0 - high * math.sin(v * math.pi) ** 0.8, v))
        for half, step in ((2.6, 2), (1.8, 4)):
            for (x0, y0, _), (x1, y1, _) in zip(spots, spots[1:]):
                frame_y = 0.0 if step == 2 else -0.5
                capsule(frame, x0, y0 + frame_y, x1, y1 + frame_y, half, step, MAIN, fade)
        for (x0, y0, _), (x1, y1, _) in zip(spots, spots[1:]):
            capsule(frame, x0, y0 - 1.0, x1, y1 - 1.0, 0.5, 6, MAIN, fade)
        # Le spine, verso fuori; in punta una foglia finché cresce.
        for k in range(3, len(spots) - 1, 4):
            x, y, v = spots[k]
            lean = (v - 0.5) * 5.0
            frame.tri(x - 1.6, y - 1.0, x + 1.6, y - 1.0, x + lean, y - 6.0, 7, MAIN, fade)
        if grown < 1.0:
            x, y, _ = spots[-1]
            frame.tri(x - 2, y - 2, x + 2, y + 2, x + 5, y - 3, 6, MAIN)


class FruitJaw(Effect):
    """Una mascella che vola verso destra: due file di denti che si aprono e si chiudono. Si ripete."""

    SIZE = (48, 52)
    ORIGIN = (24, 26)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 1.1
    PREVIEW = "plain"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        gap = 9.0 * (0.5 + 0.5 * math.cos(phase * math.tau)) ** 0.7
        for side in (-1, 1):
            # La mandibola: spessa dietro, aperta davanti.
            last = None
            for k in range(9):
                v = k / 8.0
                x = -17 + 33 * v
                y = side * (4.0 + gap * (0.25 + 0.75 * v) + 6.5 * math.sin(v * math.pi * 0.85))
                if last is not None:
                    capsule(frame, last[0], last[1], x, y, 3.6 - 1.6 * v, 2, GREY)
                    capsule(frame, last[0], last[1], x, y - 0.8, 2.2 - 1.0 * v, 4, MAIN)
                last = (x, y)
            for k in range(5):
                v = 0.2 + k * 0.19
                x = -17 + 33 * v
                y = side * (4.0 + gap * (0.25 + 0.75 * v) + 6.5 * math.sin(v * math.pi * 0.85))
                tall = 6.5 if k % 2 else 5.0
                frame.tri(x - 3.0, y, x + 3.0, y, x + 1.0, y - side * tall, 5, MAIN)
                frame.tri(x - 1.2, y, x + 3.0, y, x + 1.0, y - side * tall, 7, MAIN)
        # Il cardine, e due righe d'aria dietro.
        frame.disc(-16, 0, 4.4, 2, GREY)
        frame.disc(-16, 0, 2.6, 5, MAIN)
        for side in (-1, 1):
            frame.line(-23, side * 7, -15 - 3 * math.sin(phase * math.tau), side * 7, 4, MAIN, 0.6)
        if gap < 1.5:
            frame.line(-4, 0, 17, 0, 7, MAIN)
            frame.glow(8, 0, 10.0, 0.35)


class FruitCrescent(Effect):
    """Tre unghiate a mezzaluna, una dietro l'altra, che volano verso destra. Si ripete."""

    SIZE = (40, 34)
    ORIGIN = (26, 17)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.55
    PREVIEW = "plain"

    def draw(self, frame):
        phase = self.t / self.SECONDS * math.tau
        for n, (back, tall, alpha) in enumerate(((-15.0, 7.0, 0.75), (-7.5, 10.0, 1.0), (0.0, 13.0, 1.0))):
            last = None
            for k in range(13):
                v = k / 12.0 * 2.0 - 1.0
                x = back + 8.0 * (1.0 - v * v) - 2.0 + 0.7 * math.sin(phase + n * 2.0)
                y = tall * v
                thick = 0.3 + 1.7 * (1.0 - v * v)
                if last is not None:
                    capsule(frame, last[0], last[1], x, y, thick, 3, MAIN, alpha)
                    capsule(frame, last[0] + 0.8, last[1], x + 0.8, y, thick * 0.55, 6 if n < 2 else 7, MAIN, alpha)
                last = (x, y)
        frame.glow(4, 0, 9.0, 0.25)


class RayPiece(Effect):
    """Un pezzo di raggio lungo un'unità, da ripetere uno dopo l'altro (vedi FruitRay)."""

    SIZE = (16, 24)
    ORIGIN = (8, 12)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.5

    def wave(self, frame, turns, speed=1.0, shift=0.0):
        """Un'onda che corre verso destra e combacia da un pezzo all'altro."""
        return np.sin((frame.px / 16.0 * turns - self.t / self.SECONDS * speed) * math.tau + shift)


class FruitStem(RayPiece):
    """Il picciolo teso fra due colpi: un filo doppio e tagliente, con la luce che ci corre sopra."""

    PREVIEW = "nature"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        middle = 0.9 * self.wave(frame, 1, 1.0)
        far = np.abs(frame.py - middle)
        for half, step in ((3.4, 2), (2.2, 4), (1.2, 6)):
            frame.fill(inside & (far <= half), step)
        frame.fill(inside & (far <= 1.2) & (self.wave(frame, 1, 2.0) > 0.3), 7)
        frame.light += np.where(inside, 0.25 * np.exp(-(frame.py / 5.0) ** 2), 0.0)


class FruitRayVine(RayPiece):
    """Il tralcio che frusta: due gambi che si intrecciano, con le spine."""

    PREVIEW = "nature"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        for shift, dark, light in ((math.pi, 2, 4), (0.0, 3, 5)):
            middle = 3.4 * self.wave(frame, 1, 1.0, shift)
            far = np.abs(frame.py - middle)
            frame.fill(inside & (far <= 2.6), dark)
            frame.fill(inside & (far <= 1.4), light)
            frame.fill(inside & (np.abs(frame.py - middle + 0.9) <= 0.5), light + 1)
        for k, side in enumerate((-1, 1, -1, 1)):
            x = -6 + k * 4.0
            y = 3.4 * math.sin((x / 16.0 - self.t / self.SECONDS) * math.tau)
            frame.tri(x - 1.8, y + side * 1.5, x + 1.8, y + side * 1.5, x + 1.0, y + side * 7.5, 7)


class FruitRayArc(RayPiece):
    """L'arco elettrico: una saetta che cambia forma di continuo e passa sempre dal centro ai due capi."""

    PREVIEW = "water"

    def draw(self, frame):
        shape = int(self.t * self.FPS) // 2
        points = zigzag(300 + shape, -8, 0, 8, 0, 5.0, 4)
        for thick, step in ((3.4, 3), (2.0, 5), (0.9, 7)):
            for a, b in zip(points, points[1:]):
                capsule(frame, a[0], a[1], b[0], b[1], thick, step, MAIN)
        way = 1 if shape % 2 else -1
        bolt(frame, zigzag(40 + shape, points[2][0], points[2][1], points[2][0] + 5, points[2][1] + way * 7, 2.0, 3), 6, 4, MAIN, 0.9, 0.6)
        frame.glow(0, 0, 9.0, 0.45)


class FruitRayTeeth(RayPiece):
    """La mascella che non smette di masticare: due file di denti che si chiudono a ondate."""

    PREVIEW = "plain"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        gap = 2.6 * (0.5 + 0.5 * math.cos(self.t / self.SECONDS * math.tau))
        for side in (-1, 1):
            height = frame.py * side
            frame.fill(inside & (height >= gap + 5.4) & (height <= gap + 8.8), 2, GREY)
            frame.fill(inside & (height >= gap + 5.4) & (height <= gap + 7.4), 4)
            for k in range(3):
                x = -5.3 + k * 5.3 + (1.3 if side > 0 else -1.3)
                frame.tri(x - 2.6, side * (gap + 6.0), x + 2.6, side * (gap + 6.0), x, side * gap * 0.4, 5)
                frame.tri(x - 1.0, side * (gap + 6.0), x + 2.6, side * (gap + 6.0), x, side * gap * 0.4, 7)


class FruitRayShadow(RayPiece):
    """Le artigliate che non finiscono: mezzelune sottili che corrono in avanti una dietro l'altra, con l'ombra nella scia."""

    PREVIEW = "plain"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        high = np.abs(frame.py) / 9.5
        thin = np.clip(1.0 - high ** 2, 0.0, 1.0)
        run = self.t / self.SECONDS * 16.0
        for k in range(-2, 3):
            back = k * 16.0 + run - 6.0 * high ** 2 - frame.px
            there = inside & (high <= 1.0) & (back >= 0.0)
            frame.fill(there & (back <= 6.5 * thin), 1)
            frame.fill(there & (back <= 3.8 * thin), 3)
            frame.fill(there & (back <= 2.4 * thin), 5)
            frame.fill(there & (back <= 1.0 * thin), 7)
        frame.light += np.where(inside, 0.15 * np.exp(-(frame.py / 7.0) ** 2), 0.0)


class FruitBlast(Effect):
    """Lo scoppio di Melagranata: un lampo basso, chicchi che schizzano ai lati e un anello di polvere a terra."""

    SIZE = (76, 52)
    ORIGIN = (38, 38)
    SECONDS = 0.35
    FPS = 24
    RADIUS = 1.2

    def draw(self, frame):
        u = self.t / self.SECONDS
        out = ease_out(min(u * 1.4, 1.0))
        left = 1.0 - max(u - 0.3, 0.0) / 0.7
        dist, turn = frame.polar(0, 0, 0.5)
        ring = 6.0 + 14.0 * out
        wave = ring + 1.4 * np.sin(turn * 6 + u * 5)
        frame.fill(np.abs(dist - wave) <= 2.6 * left + 0.4, 2, MAIN, 0.8 * left)
        frame.fill(np.abs(dist - wave) <= 1.2 * left, 5, MAIN, left)
        if u < 0.4:
            for size, step in ((11.0, 3), (8.0, 5), (5.0, 7)):
                frame.disc(0, -5, size * (0.6 + 0.9 * u), step, MAIN, 1.0, 0.8)
        for k in range(9):
            angle = math.pi * (0.06 + 0.88 * k / 8.0)
            reach = (12.0 + 7.0 * (k * 0.37 % 1.0)) * out
            x, y = math.cos(angle) * reach * 1.2, -4 - math.sin(angle) * reach * 0.75 + 12.0 * u * u
            fat = (2.0 if k % 2 else 2.8) * left
            capsule(frame, x * 0.7, -4 + (y + 4) * 0.7, x, y, fat * 0.6, 3)
            frame.disc(x, y, fat, 5)
            if fat > 1.0:
                frame.disc(x - 0.6, y - 0.6, fat * 0.45, 7)
        frame.glow(0, -5, 20.0, 0.55 * max(1.0 - u * 2.0, 0.0))


class FruitSeed(Effect):
    """Il seme piantato addosso a un nemico: una goccia scura e lucida, che pulsa, e il germoglio che spunta."""

    SIZE = (22, 28)
    ORIGIN = (11, 18)
    INTRO = 1.2
    LOOP = 0.4
    SECONDS = 1.6
    FPS = 10
    RADIUS = 0.4
    PREVIEW = "nature"

    def draw(self, frame):
        grown = min(self.t / self.INTRO, 1.0)
        beat = 0.5 + 0.5 * math.sin(self.t / 0.4 * math.tau)
        size = 3.6 + 1.2 * grown + 0.5 * beat
        if grown > 0.25:
            tall = 9.0 * (grown - 0.25) / 0.75
            capsule(frame, 0, -size + 1, 0.8, -size - tall, 0.9, 4)
            if tall > 4.0:
                for side in (-1, 1):
                    frame.tri(0.8, -size - tall + 1, 0.8, -size - tall - 1.4, side * 5.0, -size - tall - 3.0, 6)
        frame.tri(-size * 0.8, -1.5, size * 0.8, -1.5, 0, -size - 3.0, 0)
        frame.disc(0, 0, size + 1.2, 0)
        frame.disc(0, 0, size, 2, MAIN)
        frame.disc(-0.8, -0.8, size * 0.6, 4)
        frame.disc(-1.3, -1.5, 1.2, 7)
        frame.glow(0, 0, 8.0, 0.08 + 0.2 * beat * grown)


class FruitMouth(Effect):
    """La bocca di Succhiamora: due file di denti che mordono e gocce che salgono."""

    SIZE = (26, 28)
    ORIGIN = (13, 17)
    SECONDS = 0.5
    LOOP = 0.5
    FPS = 12
    RADIUS = 0.45

    def draw(self, frame):
        phase = self.t / self.SECONDS
        gap = 4.2 * (0.5 + 0.5 * math.cos(phase * math.tau))
        frame.disc(0, 0, 8.6, 0, MAIN, 1.0, 0.85)
        frame.disc(0, 0, 7.4, 3, MAIN, 1.0, 0.85)
        frame.disc(0, 0, 5.2, 1, MAIN, 1.0, 0.8)
        for side in (-1, 1):
            for k in range(3):
                x = -4.0 + k * 4.0
                frame.tri(x - 2.0, side * 5.4, x + 2.0, side * 5.4, x, side * gap * 0.5, 7)
        for k in range(3):
            u = (phase + k / 3.0) % 1.0
            x = -4 + k * 4 + 1.5 * math.sin(u * 6)
            frame.disc(x, -7 - 8 * u, 1.7 * (1.0 - u * 0.7), 5)
            frame.put(x, -8 - 8 * u, 7)
        frame.glow(0, 0, 9.0, 0.15)


class FruitSpill(RayPiece):
    """Il danno che passa al vicino: tre frecce chiare che corrono avanti, una dietro l'altra."""

    PREVIEW = "plain"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        high = np.abs(frame.py)
        run = (frame.px / 16.0 * 2.0 - self.t / self.SECONDS * 2.0 + high / 14.0) % 1.0
        frame.fill(inside & (high <= 6.0), 2, MAIN, 0.5)
        frame.fill(inside & (high <= 5.5) & (run <= 0.55), 4)
        frame.fill(inside & (high <= 4.0) & (run <= 0.4), 6)
        frame.fill(inside & (high <= 2.0) & (run <= 0.3), 7)
        frame.light += np.where(inside, 0.3 * np.exp(-(frame.py / 7.0) ** 2), 0.0)


class FruitDrop(Effect):
    """La scia sopra un colpo che cade dal cielo: tre lingue strette, chiare in basso e sfilacciate in alto. Si ripete."""

    SIZE = (26, 64)
    ORIGIN = (13, 58)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.5

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k, (x, long, fat) in enumerate(((-4.5, 34.0, 2.6), (4.5, 38.0, 2.6), (0.0, 50.0, 4.0))):
            tall = long * (0.9 + 0.1 * math.sin((phase + k * 0.37) * math.tau))
            wave = 1.2 * math.sin((phase * 2 + k * 0.3) * math.tau)
            frame.tri(x - fat, 0, x + fat, 0, x * 0.5 + wave, -tall, 2, MAIN, 0.75)
            frame.tri(x - fat * 0.65, 0, x + fat * 0.65, 0, x * 0.6 + wave, -tall * 0.75, 4, MAIN, 0.9)
            frame.tri(x - fat * 0.3, 0, x + fat * 0.3, 0, x * 0.7, -tall * 0.45, 6)
        for k in range(4):
            u = (phase + k * 0.25) % 1.0
            frame.put(-6 + k * 4, -6 - 46 * u, 5 if u < 0.6 else 3)
        frame.glow(0, -6, 10.0, 0.3)


class FruitThud(Effect):
    """Il tonfo di un colpo dal cielo: una corona di schegge che si alza, l'anello che corre a terra e la polvere."""

    SIZE = (92, 60)
    ORIGIN = (46, 42)
    SECONDS = 0.42
    FPS = 24
    RADIUS = 1.4

    def draw(self, frame):
        u = self.t / self.SECONDS
        out = ease_out(min(u * 1.5, 1.0))
        left = 1.0 - max(u - 0.3, 0.0) / 0.7
        dist, turn = frame.polar(0, 0, 0.5)
        edge = 7.0 + 16.0 * out + 1.2 * np.sin(turn * 9 + 2.0)
        frame.fill((dist <= edge) & (dist > edge - 9.0 * left), 1, GREY, 0.45 * left)
        frame.fill(np.abs(dist - edge) <= 1.8 * left + 0.3, 3, MAIN, left)
        frame.fill(np.abs(dist - edge) <= 0.8 * left, 6, MAIN, left)
        # La corona: punte che partono dal bordo e si piegano in fuori.
        for k in range(11):
            angle = math.tau * k / 11 + 0.2
            x, y = math.cos(angle) * (5.0 + 11.0 * out), math.sin(angle) * (2.5 + 5.5 * out)
            tall = (15.0 + 5.0 * ((k * 0.61) % 1.0)) * math.sin(min(u * 1.5 + 0.18, 1.0) * math.pi)
            if tall > 1.0:
                lean = math.cos(angle) * 6.0 * out
                frame.tri(x - 2.6, y, x + 2.6, y, x + lean, y - tall, 3)
                frame.tri(x - 1.2, y, x + 1.4, y, x + lean, y - tall * 0.9, 6)
        if u < 0.3:
            for size, step in ((10.0, 4), (6.5, 6), (3.5, 7)):
                frame.disc(0, -3, size * (0.7 + 1.2 * u), step, MAIN, 1.0, 0.7)
        for k in range(8):
            side = math.cos(math.tau * k / 8 + 0.5)
            frame.disc(side * (9 + 24 * out), -3 - 26 * u * (1.0 - u) * (1.0 + (k * 0.37) % 0.6), 1.7 * left, 5 if k % 2 else 4)
        frame.glow(0, -4, 22.0, 0.55 * max(1.0 - u * 2.2, 0.0))


class FruitColumn(Effect):
    """La colonna di luce di Susinferno con Melontano: scende in un attimo, poi resta e scorre verso il basso; in alto si sfilaccia."""

    SIZE = (64, 148)
    ORIGIN = (32, 134)
    INTRO = 0.15
    LOOP = 0.4
    SECONDS = 0.55
    FPS = 20
    RADIUS = 1.2

    def draw(self, frame):
        down = min(self.t / self.INTRO, 1.0) if self.t > 0 else 0.2
        phase = max(self.t - self.INTRO, 0.0) / self.LOOP
        high = -frame.py
        lit = (high >= 126.0 * (1.0 - down)) & (high >= 0.0) & (high <= 128.0)
        run = (high / 32.0 + phase) * math.tau
        half = 11.0 + 1.3 * np.sin(run * 2) + 0.9 * np.sin(run * 3 + 1.0)
        side = np.abs(frame.px + 0.8 * np.sin(run + 0.6))
        # In alto si dirada a righe, invece di finire tagliata.
        thin = np.clip((high - 78.0) / 48.0, 0.0, 1.0)
        for share, step, alpha in ((1.0, 3, 0.3), (0.78, 4, 0.45), (0.5, 5, 0.6), (0.3, 6, 0.85), (0.14, 7, 1.0)):
            strip = lit & (side <= half * share * (1.0 - 0.45 * thin))
            for level in range(5):
                part = strip & (thin >= level / 5.0) & (thin < (level + 1) / 5.0 + (0.01 if level == 4 else 0.0))
                frame.fill(part, step, MAIN, alpha * (1.0 - level / 5.0) ** 1.3)
        dist, turn = frame.polar(0, 0, 0.5)
        if down >= 1.0:
            for n in (0, 1):
                ring = 14.0 + 9.0 * ((phase + n * 0.5) % 1.0)
                frame.fill(np.abs(dist - ring) <= 1.3, 5 if n else 4, MAIN, 0.9 * (1.0 - (ring - 14.0) / 9.0))
            frame.fill(np.abs(dist - 18.0) <= 1.2, 5)
            frame.fill(dist <= 11.0, 5, MAIN, 0.7)
            frame.fill(dist <= 7.5, 6)
            frame.fill(dist <= 4.0, 7)
            for k in range(6):
                u = (phase + k / 6.0) % 1.0
                x = -16 + k * 6.4
                frame.disc(x * (1.0 + 0.4 * u), -2 - 20 * u, 1.6 * (1.0 - u), 6)
        frame.light += np.where(lit, 0.22 * np.exp(-(frame.px / 9.0) ** 2) * (1.0 - thin), 0.0)


# ---------------------------------------------------------------------------
# Solo nel duello: quello che resta sul campo (scripts/ui/duel_fruit_view.gd)
# ---------------------------------------------------------------------------

class FruitPip(Effect):
    """Un acino d'uva attaccato al boss: tondo e lucido, col suo raspo. Pulsa piano."""

    SIZE = (20, 24)
    ORIGIN = (10, 12)
    SECONDS = 0.8
    LOOP = 0.8
    FPS = 10
    RADIUS = 0.45

    def draw(self, frame):
        beat = 0.5 + 0.5 * math.sin(self.t / self.SECONDS * math.tau)
        size = 5.6 + 0.7 * beat
        capsule(frame, 0, -size + 1, 2.5, -size - 4, 1.1, 1, GREY)
        capsule(frame, 0.4, -size, 2.6, -size - 3.6, 0.4, 5, GREY)
        for grow, shift, step in ((1.25, 0.0, 0), (1.0, 0.0, 2), (0.8, 0.14, 3), (0.5, 0.26, 4)):
            frame.disc(-size * shift, -size * shift, size * grow, step)
        frame.disc(-size * 0.36, -size * 0.4, 1.4, 7)
        frame.glow(0, 0, 9.0, 0.05 + 0.1 * beat)


class FruitPop(Effect):
    """Lo scoppio di un acino, di un chiodo, di una spina: succo che schizza e una goccia per parte."""

    SIZE = (56, 56)
    ORIGIN = (28, 28)
    SECONDS = 0.4
    FPS = 30
    RADIUS = 1.0

    def draw(self, frame):
        u = self.t / self.SECONDS
        out = ease_out(min(u * 1.5, 1.0))
        left = 1.0 - max(u - 0.25, 0.0) / 0.75
        if u < 0.3:
            for size, step in ((11.0, 3), (8.0, 5), (5.0, 7)):
                frame.disc(0, 0, size * (0.5 + 1.6 * u), step)
        for k in range(9):
            turn = math.tau * k / 9 + 0.35 * math.sin(k * 2.7)
            reach = (13.0 + 8.0 * (k * 0.37 % 1.0)) * out
            x, y = math.cos(turn) * reach, math.sin(turn) * reach + 9.0 * u * u
            fat = (2.6 if k % 2 else 3.6) * left
            capsule(frame, x * 0.72, y * 0.72, x, y, fat * 0.7, 3)
            frame.disc(x, y, fat, 5)
            if fat > 1.2:
                frame.disc(x - 0.8, y - 0.8, fat * 0.45, 7)
        frame.glow(0, 0, 24.0, 0.7 * max(1.0 - u * 2.0, 0.0))


class FruitPool(Effect):
    """La pozza sotto il boss: un ovale visto di sbieco, col bordo che ondeggia e le bolle che salgono e scoppiano."""

    SIZE = (112, 64)
    ORIGIN = (56, 46)
    SECONDS = 1.2
    LOOP = 1.2
    FPS = 15
    RADIUS = 3.0

    def draw(self, frame):
        turn = self.t / self.SECONDS * math.tau
        dist, angle = frame.polar(0, 0, 0.27)
        edge = 45.0 + 2.2 * np.sin(angle * 5 + turn) + 1.6 * np.sin(angle * 3 - turn * 2)
        for share, step in ((1.0, 1), (0.93, 3), (0.8, 2)):
            frame.fill(dist <= edge * share, step)
        frame.fill((np.abs(dist - edge * 0.55 - 3.0 * np.sin(angle * 2 + turn)) <= 1.6) & (np.sin(angle * 3 + turn) > 0.1), 4)
        for k in range(7):
            life = (self.t / self.SECONDS + k * 0.37) % 1.0
            x, y = math.sin(k * 2.4) * 33.0, math.cos(k * 1.7) * 6.0
            size = (2.0 + 2.6 * (k * 0.61 % 1.0)) * min(life * 3.0, 1.0)
            if life < 0.8:
                y -= 15.0 * life ** 1.5
                frame.disc(x, y, size + 1.0, 2)
                frame.disc(x, y, size, 5)
                frame.disc(x - size * 0.3, y - size * 0.3, size * 0.4, 7)
            else:
                star = (life - 0.8) / 0.2
                for way in (-1, 0, 1):
                    frame.put(x + way * (size + 4 * star), y - 12 - 5 * star + abs(way) * 3, 6)
        frame.light += 0.22 * np.exp(-(np.maximum(dist - 30.0, 0.0) / 14.0) ** 2)


class FruitBolt(Effect):
    """Il fulmine di Lamponembo: cade dall'alto già al primo fotogramma, si spezza e si spegne, con le scintille dove prende."""

    SIZE = (72, 128)
    ORIGIN = (36, 104)
    SECONDS = 0.36
    FPS = 25
    RADIUS = 1.5

    def draw(self, frame):
        u = self.t / self.SECONDS
        left = 1.0 - max(u - 0.15, 0.0) / 0.85
        side = 1 if int(self.t * self.FPS) % 4 < 2 else -1
        spots = [(side * (((k * 0.618) % 1.0) - 0.5) * 24.0 * (1 - k / 8.0), -100.0 + 100.0 * k / 8.0) for k in range(9)]
        for fat, step in ((5.0, 2), (3.2, 5), (1.6, 7)):
            for (ax, ay), (bx, by) in zip(spots, spots[1:]):
                capsule(frame, ax, ay, bx, by, fat * left, step)
        for k in (2, 4, 6):
            ax, ay = spots[k]
            way = 1 if k % 4 else -1
            capsule(frame, ax, ay, ax + way * side * 13.0, ay + 13.0, 1.5 * left, 4)
        for size, step in ((14.0, 3), (10.0, 5), (6.0, 7)):
            frame.disc(0, 0, size * max(1.0 - u * 1.6, 0.0), step)
        for k in range(8):
            turn = math.tau * k / 8 + 0.4
            reach = 8.0 + 18.0 * ease_out(min(u * 1.6, 1.0))
            capsule(frame, math.cos(turn) * reach * 0.6, math.sin(turn) * reach * 0.6, math.cos(turn) * reach, math.sin(turn) * reach, 1.6 * left, 5)
        frame.glow(0, 0, 26.0, 0.8 * max(1.0 - u * 1.8, 0.0))


FRUIT_SHEETS = {
    "fruit_bolt": FruitBolt, "fruit_drop": FruitDrop, "fruit_thud": FruitThud, "fruit_column": FruitColumn,
    "fruit_blast": FruitBlast, "fruit_seed": FruitSeed, "fruit_mouth": FruitMouth, "fruit_spill": FruitSpill,
    "fruit_stem": FruitStem,
    "fruit_pip": FruitPip, "fruit_pop": FruitPop, "fruit_pool": FruitPool,
    "fruit_blade": FruitBlade, "fruit_ring": FruitRing, "fruit_nail": FruitNail, "fruit_ray": FruitRay,
    "fruit_spike": FruitSpike, "fruit_vine": FruitVine, "fruit_jaw": FruitJaw, "fruit_crescent": FruitCrescent,
    "fruit_crest": FruitCrest, "fruit_ray_vine": FruitRayVine, "fruit_ray_arc": FruitRayArc,
    "fruit_ray_teeth": FruitRayTeeth, "fruit_ray_shadow": FruitRayShadow,
}
