"""I colpi dell'attacco base cambiati dai frutti, quarto giro: planaria, fregata, ragno palombaro,
megattera, granchio, ratto canguro, serpente, geco, stella canestro. In volo, e un pezzo di raggio a
testa (regole di vfx_fruits.py e vfx_fruits_eight.py). Di chi sono lo dice SHEETS in tools/fruits.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_fruits import RayPiece
from vfx_fruits_eight import cut
from vfx_group_eleven import breeze, bucket, cloud, grains, pearl, sole
from vfx_group_ten import flesh, frigate, worm
from vfx_group_twelve import arm, charge, maw, palm, spiral
from vfx_lines import Effect, capsule


def web(frame, x, y, rx, ry, sag, alpha=1.0, rings=3, spokes=8, turn=0.0):
    """Il retino del ragno palombaro: un anello di filo d'acqua, i raggi, i giri della tela, una goccia a ogni nodo. sag = quanto il fondo resta indietro."""
    at = lambda u, a: (x - sag * (1.0 - u * u) + math.cos(a) * rx * u, y + math.sin(a) * ry * u)
    for half, step in ((1.5, 1), (0.6, 5)):
        for k in range(spokes):
            a = turn + math.tau * k / spokes
            capsule(frame, *at(0.06, a), *at(1.0, a), half, step, MAIN, alpha)
        for n in range(1, rings + 1):
            u = n / rings
            last = half + (0.9 if n == rings else 0.0)
            for k in range(spokes * 2):
                a, b = turn + math.pi * k / spokes, turn + math.pi * (k + 1) / spokes
                # I giri della tela pendono fra un raggio e l'altro.
                dip = lambda c: u * (1.0 - (0.1 if n < rings else 0.0) * abs(math.sin((c - turn) * spokes * 0.5)))
                capsule(frame, *at(dip(a), a), *at(dip(b), b), last, step + (1 if n == rings and step == 5 else 0), MAIN, alpha)
    for k in range(spokes):
        for u in (1.0, 2.0 / 3.0):
            px, py = at(u, turn + math.tau * k / spokes)
            frame.disc(px, py, 1.9 if u == 1.0 else 1.3, 7, MAIN, alpha)


def sandball(frame, x, y, r, turn, alpha=1.0):
    """La pallina di sabbia bagnata del granchio: tonda, pressata, con le impronte della chela, un pezzetto di conchiglia e i granelli che luccicano."""
    frame.disc(x, y, r + 1.2, 0, MAIN, alpha)
    frame.disc(x, y, r, 3, MAIN, alpha)
    frame.disc(x - r * 0.16, y - r * 0.18, r * 0.78, 4, MAIN, alpha)
    frame.disc(x - r * 0.3, y - r * 0.34, r * 0.42, 5, MAIN, alpha)
    at = lambda a, far: (x + math.cos(turn + a) * r * far, y + math.sin(turn + a) * r * far)
    for a in (0.0, 2.1, 4.2):
        # Le ditate: due tacche vicine.
        for side in (-0.2, 0.2):
            p, q = at(a + side, 0.42), at(a + side * 1.5, 0.82)
            capsule(frame, *p, *q, max(r * 0.085, 0.6), 2, MAIN, alpha)
    for k, far in enumerate((0.6, 0.3, 0.74, 0.5, 0.66)):
        px, py = at(1.0 + k * 1.37, far)
        frame.put(px, py, 7, MAIN, alpha)
    cx, cy = at(3.1, 0.56)
    frame.disc(cx, cy, max(r * 0.2, 1.0), 1, MAIN, alpha)
    frame.disc(cx, cy, max(r * 0.13, 0.7), 7, GREY, alpha)


class FruitWorm(Effect):
    """Planaria: una testa molle che nuota per aria, sorride, e si porta dietro il suo pezzo di collo. Si ripete."""

    SIZE = (68, 46)
    ORIGIN = (48, 25)
    SECONDS = 0.5
    LOOP = 0.5
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "corruption"

    def draw(self, frame):
        phase = self.t / self.SECONDS * math.tau
        neck = [(2 - 40 * u, 7.0 * math.sin(u * 5.4 + phase) * u ** 0.6) for u in np.linspace(0.0, 1.0, 11)]
        flesh(frame, neck, 6.0, 1.0, self.t * 2.0)
        worm(frame, 5, 1.2 * math.sin(phase), 10.5, 0.12 * math.cos(phase), 0.25 + 0.25 * math.sin(phase), 1.0, 0.08 * math.sin(phase * 2))


class FruitFrigate(Effect):
    """Fregata: un uccellino di brace, ali tese e becco a uncino, che plana e batte una volta sola. Si ripete."""

    SIZE = (76, 52)
    ORIGIN = (42, 28)
    SECONDS = 0.5
    LOOP = 0.5
    FPS = 20
    RADIUS = 0.8
    PREVIEW = "fire"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(5):
            back = (phase + k / 5) % 1.0
            frame.disc(-18 - 18 * back, (-5, 4, 0, -8, 8)[k] * (1.0 + back * 0.4), 2.4 * (1.0 - back) + 0.3, 6 if back < 0.35 else 4)
        frigate(frame, 4, 0, 26.0, 0.55 * math.sin(phase * math.tau))


class FruitNet(Effect):
    """Ragno palombaro: il retino aperto che vola e si gonfia d'aria, con le gocce a ogni nodo. Si ripete."""

    SIZE = (54, 50)
    ORIGIN = (32, 25)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "water"

    def draw(self, frame):
        phase = self.t / self.SECONDS * math.tau
        web(frame, 5, 0, 11.0 + 1.0 * math.sin(phase), 19.0 - 1.4 * math.sin(phase), 15.0 + 3.0 * math.sin(phase + 1.0), 1.0, 3, 8, 0.39)
        frame.disc(-12 - 3.0 * math.sin(phase + 1.0), 0, 2.6, 1)
        frame.disc(-12 - 3.0 * math.sin(phase + 1.0), 0, 1.6, 7)


class FruitWave(Effect):
    """Megattera: un'onda vista dall'alto: il fronte curvo che avanza, la cresta di schiuma a ricci e la scia che si sfrangia. Si ripete."""

    SIZE = (56, 76)
    ORIGIN = (36, 38)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "water"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        v = np.abs(frame.py) / 33.0
        front = 15.0 - 0.0155 * frame.py ** 2
        back = front - frame.px
        body = np.clip(1.0 - v ** 2.4, 0.0, 1.0)
        # La scia: lingue d'acqua lunghe e corte, che scorrono indietro.
        comb = 0.62 + 0.38 * np.sin(frame.py * 0.72 + 1.3) * np.sin(frame.py * 0.31 - phase * math.tau)
        for long, step in ((34.0, 1), (29.0, 2), (21.0, 3), (13.0, 4)):
            frame.fill((v < 1.0) & (back >= 0.0) & (back <= long * body * comb), step)
        # Le righe di corrente, che restano indietro.
        for k in range(5):
            y = -20.0 + 10.0 * k
            run = (phase + k * 0.37) % 1.0
            x = 15.0 - 0.0155 * y * y - 8.0 - 15.0 * run
            capsule(frame, x, y, x - 6.0 * (1.0 - run), y, 1.2 * (1.0 - run) + 0.3, 6)
        # La cresta: schiuma a ricci.
        frame.fill((v < 1.0) & (back >= -1.6) & (back <= 6.4 * body + 1.0), 1)
        frame.fill((v < 1.0) & (back >= 0.0) & (back <= 5.2 * body), 5)
        for k in range(-5, 6):
            y = k * 5.7 + 2.6 * math.sin(phase * math.tau + k)
            if abs(y) > 30:
                continue
            size = (4.0 + 0.9 * math.sin(phase * math.tau * 2 + k * 2.1)) * (1.0 - (abs(y) / 36.0) ** 2)
            x = 15.0 - 0.0155 * y * y - 1.2
            frame.disc(x, y, size + 0.9, 5)
            frame.disc(x + 0.6, y, size * 0.74, 7)


class FruitPellet(Effect):
    """Granchio: la sua pallina di sabbia bagnata, che gira e si sgrana lungo la strada. Si ripete."""

    SIZE = (58, 40)
    ORIGIN = (40, 20)
    SECONDS = 0.5
    LOOP = 0.5
    FPS = 20
    RADIUS = 0.7
    PREVIEW = "earth"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        balls = [(-5, 0, 10.0)]
        for k in range(6):
            back = (phase + k / 6) % 1.0
            balls.append((-8 - 24 * back, (-5, 4, -1, 6, -7, 2)[k] * (0.6 + back), 7.0 * (1.0 - back)))
        grains(frame, cloud(frame, balls), 2)
        sandball(frame, 4, 0, 11.5, phase * math.tau)


class FruitSole(Effect):
    """Ratto canguro: un piede lunghissimo lanciato di pianta, che fa le capriole. Si ripete."""

    SIZE = (48, 48)
    ORIGIN = (26, 24)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.5
    PREVIEW = "earth"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(3):
            # Gli archi del giro.
            a = phase * math.tau - 0.7 - 0.42 * k
            for way in (0.0, math.pi):
                x, y = math.cos(a + way) * 17.5, math.sin(a + way) * 17.5
                frame.disc(x, y, 2.6 - 0.7 * k, 4 - k, MAIN, 0.9 - 0.2 * k)
        sole(frame, 0, 0, phase * math.tau, 33.0)


class FruitPearl(Effect):
    """Serpente: una perla che corre dentro il suo giro di vento, col nastro che le si avvita attorno. Si ripete."""

    SIZE = (62, 44)
    ORIGIN = (42, 22)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.7
    PREVIEW = "air"

    def draw(self, frame):
        phase = self.t / self.SECONDS * math.tau
        twist = lambda u, shift: (10 - 46 * u, 15.0 * (1.0 - u) ** 0.5 * math.sin(u * 9.0 - phase + shift))
        depth = lambda u, shift: math.cos(u * 9.0 - phase + shift)
        for front in (False, True):
            if front:
                pearl(frame, 3, 0, 8.0, 1.0, 1.0, self.t)
            for shift in (0.0, math.pi):
                run = []
                for u in np.linspace(0.0, 1.0, 29):
                    if (depth(u, shift) > 0.0) == front:
                        run.append(twist(u, shift))
                        continue
                    if len(run) > 1:
                        breeze(frame, run, 2.9 if front else 2.0)
                    run = []
                if len(run) > 1:
                    breeze(frame, run, 2.9 if front else 2.0)


class FruitPalm(Effect):
    """Geco: una manata che vola col suo segno nel palmo, e le altre dita che si sfarfallano dietro. Si ripete."""

    SIZE = (54, 46)
    ORIGIN = (32, 23)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "lightning"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(4):
            back = (phase + k / 4) % 1.0
            x, y = -9 - 13 * back, (-10, 8, -3, 13)[k] * (1.0 - 0.3 * back)
            capsule(frame, x, y, x - 5 * (1.0 - back), y, 1.5 * (1.0 - back) + 0.3, 5)
        palm(frame, 1, 0, 15.5, 0.1 * math.sin(phase * math.tau), 0.9 + 0.1 * math.sin(phase * math.tau * 2), 1, 1.0, 0, 1)


class FruitArm(Effect):
    """Stella canestro: una delle sue bocche, in punta a un braccio a riccioli, che morde l'aria. Si ripete."""

    SIZE = (70, 46)
    ORIGIN = (50, 23)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.5
    PREVIEW = "corruption"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        sway = math.sin(phase * math.tau)
        arm(frame, spiral(-2, 0, math.pi + 0.12 * sway, 54.0, -5.4 + 0.5 * sway), 5.4)
        maw(frame, 4, 0, 11.0, 0.0, 0.5 - 0.5 * math.cos(phase * math.tau))


# ---------------------------------------------------------------------------
# I raggi: pezzi da 16 punti che combaciano
# ---------------------------------------------------------------------------

class FruitRayWorms(RayPiece):
    """Le teste della planaria in fila, infilate nella stessa carne."""

    PREVIEW = "corruption"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        flesh(frame, [(x, 0) for x in range(-16, 17, 4)], 4.2, 1.0, self.t)
        for k in (-2, -1, 0, 1):
            worm(frame, k * 16.0 + phase * 16.0, 1.5, 6.0, 0.0, 0.5 + 0.5 * math.cos(phase * math.tau))
        cut(frame)


class FruitRayFlock(RayPiece):
    """Una fila di fregatine di brace, ala contro coda."""

    PREVIEW = "fire"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in (-2, -1, 0, 1, 2):
            frigate(frame, k * 16.0 + phase * 16.0, 3, 9.5, 0.6 * math.sin(phase * math.tau))
        cut(frame)


class FruitRayWeb(RayPiece):
    """La rete del ragno tirata a tubo: la maglia incrociata, e le gocce che ci scivolano."""

    PREVIEW = "water"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        run = self.t / self.SECONDS * 16.0
        for half, step in ((1.7, 1), (0.7, 5)):
            for way in (-1, 1):
                # I fili a rombi: due zigzag larghi, che si incontrano sui bordi.
                u = np.mod((frame.px - run) / 16.0, 1.0)
                middle = way * (np.abs(u - 0.5) * 4.0 - 1.0) * 7.6
                frame.fill(inside & (np.abs(frame.py - middle) <= half * 1.25), step)
            for way in (-1, 1):
                frame.fill(inside & (np.abs(frame.py - way * 7.8) <= half), step + (1 if step == 5 else 0))
        for k in (-2, -1, 0, 1):
            for x, y in ((0.0, -7.8), (0.0, 7.8), (8.0, -7.8), (8.0, 7.8), (4.0, 0.0), (12.0, 0.0)):
                frame.disc(k * 16.0 + run + x, y, 2.5, 1)
                frame.disc(k * 16.0 + run + x, y, 1.5, 7)
        cut(frame)


class FruitRayBreakers(RayPiece):
    """Le onde della megattera, una addosso all'altra, con la cresta in avanti."""

    PREVIEW = "water"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in (-2, -1, 0, 1, 2):
            x = k * 16.0 + phase * 16.0
            for way in (-1, 1):
                # Viste dall'alto: due ali d'acqua che si aprono dal centro, col filo di schiuma davanti.
                for far, step in ((9.5, 1), (7.6, 3), (5.0, 4), (2.4, 7)):
                    frame.fill((frame.py * way >= -0.5) & (frame.py * way <= 9.4) & (frame.px <= x - 0.085 * frame.py ** 2 + 5.0) & (frame.px >= x - 0.085 * frame.py ** 2 + 5.0 - far * np.clip(1.15 - np.abs(frame.py) / 11.0, 0.0, 1.0)), step)
            frame.disc(x + 3.4, 0, 1.5, 7)
        cut(frame)


class FruitRayCastles(RayPiece):
    """Il granchio fa le cose in grande: un trenino di castelli di sabbia, su una strada di sabbia che si sgrana."""

    PREVIEW = "earth"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        phase = self.t / self.SECONDS
        edge = 8.2 + 1.2 * self.wave(frame, 2, 2.0)
        frame.fill(inside & (frame.py >= 3.0) & (frame.py <= edge), 1)
        frame.fill(inside & (frame.py >= 3.6) & (frame.py <= edge - 1.4), 3)
        for k in (-2, -1, 0, 1):
            bucket(frame, k * 16.0 + phase * 16.0, 0.4 - abs(math.sin(phase * math.tau)) * 1.4, 6.6, 0.0)
        cut(frame)


class FruitRaySoles(RayPiece):
    """I saltelli del ratto canguro: piedi lunghi, su tre corsie, sfalsati."""

    PREVIEW = "earth"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        for y, shift in ((-7.0, 0.0), (0.0, 8.0), (7.0, 0.0)):
            for k in (-2, -1, 0, 1):
                sole(frame, k * 16.0 + shift + run, y, 0.0, 15.0)
        cut(frame)


class FruitRayPearls(RayPiece):
    """Il cordone di vento del serpente: due nastri che si avvitano, e le perle infilate in mezzo."""

    PREVIEW = "air"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        phase = self.t / self.SECONDS
        for front in (False, True):
            if front:
                for k in (-2, -1, 0, 1):
                    pearl(frame, k * 16.0 + phase * 16.0, 0, 4.2, 1.0, 0.0)
            for shift in (0.0, math.pi):
                turn = (frame.px / 16.0 - phase) * math.tau + shift
                middle = 7.4 * np.sin(turn)
                near = (np.cos(turn) > 0.0) == front
                far = np.abs(frame.py - middle)
                for half, step in ((2.6, 2), (1.8, 4 if front else 3), (0.8, 7 if front else 5)):
                    frame.fill(inside & near & (far <= half), step)
        cut(frame)


class FruitRayPalms(RayPiece):
    """Il geco a raffica: manate in fila, e sopra le cariche, una col piu' e una col meno."""

    PREVIEW = "lightning"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        for k in (-2, -1, 0, 1, 2):
            palm(frame, k * 16.0 + run, 3.6, 7.2, 0.0, 0.9, 1)
            charge(frame, k * 16.0 + run + 4.0, -6.0, 3.3, 1)
            charge(frame, k * 16.0 + run + 12.0, -6.0, 3.0, -1)
        cut(frame)
        frame.light[np.abs(frame.px) > 8.0] = 0.0


class FruitRayMaws(RayPiece):
    """Le bocche della stella canestro, una in coda all'altra, che si aprono e si chiudono."""

    PREVIEW = "corruption"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        phase = self.t / self.SECONDS
        for shift in (0.0, math.pi):
            middle = 6.4 * self.wave(frame, 1, 1.0, shift)
            far = np.abs(frame.py - middle)
            for half, step in ((2.3, 0), (1.5, 3), (0.5, 5)):
                frame.fill(inside & (far <= half), step)
        for k in (-2, -1, 0, 1):
            maw(frame, k * 16.0 + phase * 16.0, 0, 6.2, 0.0, 0.5 - 0.5 * math.cos(phase * math.tau), 1.0, False)
        cut(frame)


GIRO_D_SHEETS = {
    "fruit_worm": FruitWorm, "fruit_frigate": FruitFrigate, "fruit_net": FruitNet, "fruit_wave": FruitWave, "fruit_pellet": FruitPellet,
    "fruit_sole": FruitSole, "fruit_pearl": FruitPearl, "fruit_palm": FruitPalm, "fruit_arm": FruitArm,
    "fruit_ray_worms": FruitRayWorms, "fruit_ray_flock": FruitRayFlock, "fruit_ray_web": FruitRayWeb, "fruit_ray_breakers": FruitRayBreakers,
    "fruit_ray_castles": FruitRayCastles, "fruit_ray_soles": FruitRaySoles, "fruit_ray_pearls": FruitRayPearls, "fruit_ray_palms": FruitRayPalms, "fruit_ray_maws": FruitRayMaws,
}
