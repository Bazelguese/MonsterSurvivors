"""I colpi dell'attacco base cambiati dai frutti (tools/fruits.py), per il forno degli effetti:
la lama che si stacca dal furetto, l'onda della medusa, i chiodi, il pezzo di raggio che si ripete.
Li muove e li disegna FruitShots (scripts/systems/fruit_shots.gd), non AttackEffects.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_lines import Effect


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


FRUIT_SHEETS = {"fruit_blade": FruitBlade, "fruit_ring": FruitRing, "fruit_nail": FruitNail, "fruit_ray": FruitRay}
