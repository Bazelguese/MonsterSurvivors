"""I colpi dell'attacco base cambiati dai frutti, primo giro dei mostri che mancavano: cavalluccio,
cervo, scoiattolo, clamidosauro, elefante, pesce palla, upupa, formica. In volo, e un pezzo di raggio
a testa (regole di vfx_fruits.py e vfx_fruits_eight.py). Di chi sono lo dice SHEETS in tools/fruits.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel_far import local
from vfx_fruits import RayPiece
from vfx_fruits_eight import cut
from vfx_lines import Effect, capsule, star


def tuft(frame, x, y, size, turn, alpha=1.0):
    """Una palla di muschio: ciuffi tondi tutto attorno, scuri sotto e chiari in cima, che girano con lei."""
    spots = [(math.cos(turn + k * math.tau / 7) * size * 0.74, math.sin(turn + k * math.tau / 7) * size * 0.74, size * (0.46 if k % 2 else 0.38)) for k in range(7)]
    for px, py, r in spots:
        frame.disc(x + px, y + py, r + 1.2, 0, MAIN, alpha)
    frame.disc(x, y, size * 0.8, 2, MAIN, alpha)
    for px, py, r in sorted(spots, key=lambda one: -one[1]):
        high = py < 0.0
        frame.disc(x + px, y + py, r, 3 if high else 2, MAIN, alpha)
        frame.disc(x + px - r * 0.2, y + py - r * 0.3, r * 0.62, 5 if high else 3, MAIN, alpha)
        frame.disc(x + px - r * 0.3, y + py - r * 0.45, r * 0.24, 7 if high else 5, MAIN, alpha)
    frame.disc(x, y, size * 0.4, 3, MAIN, alpha)
    frame.disc(x - size * 0.1, y - size * 0.12, size * 0.24, 5, MAIN, alpha)


def sprout(frame, x, y, turn, long, alpha=1.0, hot=0):
    """Un palco di corna fatto di germogli: un ramo con tre punte."""
    c, s = math.cos(turn), math.sin(turn)
    tx, ty = x + c * long, y + s * long
    for grow, step in ((1.1, 0), (0.0, 4 + hot)):
        capsule(frame, x, y, tx, ty, 1.1 + grow, step, MAIN, alpha)
        for share, lean, part in ((0.45, 0.8, 0.5), (0.7, -0.8, 0.42)):
            bx, by = x + c * long * share, y + s * long * share
            capsule(frame, bx, by, bx + math.cos(turn + lean) * long * part, by + math.sin(turn + lean) * long * part, 0.8 + grow, step, MAIN, alpha)
    frame.put(tx, ty, 7, MAIN, alpha)


def frill(frame, x, y, size, spread, alpha=1.0, ribs=7):
    """Il collare aperto visto di tre quarti: un ventaglio rivolto a destra, con le stecche chiare e l'orlo a punte. spread: quanto e' aperto, in radianti per lato."""
    dist, angle = frame.polar(x, y, 1.0)
    share = np.clip(angle / spread, -1.0, 1.0)
    inside = np.abs(angle) <= spread
    # L'orlo: una punta per stecca.
    edge = size * (0.86 + 0.14 * np.abs(np.cos(share * (ribs - 1) * 0.5 * math.pi)))
    frame.fill(inside & (dist <= edge + 1.4), 1, MAIN, alpha)
    frame.fill(inside & (dist <= edge), 3, MAIN, alpha)
    frame.fill(inside & (dist <= edge) & (dist >= size * 0.66), 4, MAIN, alpha)
    frame.fill(inside & (dist <= edge * 0.46), 2, MAIN, alpha)
    for k in range(ribs):
        a = spread * (2.0 * k / (ribs - 1) - 1.0) * 0.97
        frame.line(x + math.cos(a) * size * 0.2, y + math.sin(a) * size * 0.2, x + math.cos(a) * size, y + math.sin(a) * size, 7 if k % 2 == 0 else 6, MAIN, alpha)


def mud(frame, x, y, size, clock, alpha=1.0):
    """Una palla di fango: bitorzoluta, lucida in cima, coi grumi che le girano addosso. clock = giri."""
    dist, angle = frame.polar(x, y, 1.0)
    edge = size * (1.0 + 0.1 * np.sin(angle * 3.0 - clock * math.tau) + 0.07 * np.sin(angle * 5.0 + clock * math.tau))
    frame.fill(dist <= edge + 1.3, 0, MAIN, alpha)
    frame.fill(dist <= edge, 2, MAIN, alpha)
    shine = np.hypot(frame.px - x + size * 0.16, frame.py - y + size * 0.2)
    frame.fill((dist <= edge - 1.0) & (shine <= size * 0.84), 3, MAIN, alpha)
    frame.fill((dist <= edge - 1.4) & (shine <= size * 0.56), 4, MAIN, alpha)
    for k in range(4):
        a = -clock * math.tau + k * math.tau / 4 + 0.5
        px, py = x + math.cos(a) * size * 0.6, y + math.sin(a) * size * 0.6
        frame.disc(px, py, size * 0.17, 1, MAIN, alpha)
        frame.disc(px - 0.6, py - 0.7, size * 0.09, 4, MAIN, alpha)
    frame.disc(x - size * 0.34, y - size * 0.42, size * 0.2, 6, MAIN, alpha)
    frame.disc(x - size * 0.38, y - size * 0.47, size * 0.1, 7, MAIN, alpha)


def urchin(frame, x, y, size, turn, spines=12, long=0.62, alpha=1.0):
    """Un palloncino gonfio coperto di spine: la pelle tesa, chiara in cima, e una corona di aculei dritti."""
    for grow, step in ((1.0, 1), (0.0, 5)):
        for k in range(spines):
            a = turn + math.tau * k / spines
            c, s = math.cos(a), math.sin(a)
            half = size * 0.2 + grow
            tip = size * (1.0 + long * (1.0 if k % 2 == 0 else 0.72)) + grow * 1.6
            bx, by = x + c * size * 0.84, y + s * size * 0.84
            frame.tri(bx - s * half, by + c * half, bx + s * half, by - c * half, x + c * tip, y + s * tip, step, MAIN, alpha)
    for k in range(spines):
        a = turn + math.tau * k / spines
        tip = size * (1.0 + long * (1.0 if k % 2 == 0 else 0.72))
        frame.line(x + math.cos(a) * size, y + math.sin(a) * size, x + math.cos(a) * tip, y + math.sin(a) * tip, 7, MAIN, alpha)
    frame.disc(x, y, size + 1.1, 1, MAIN, alpha)
    frame.disc(x, y, size, 3, MAIN, alpha)
    frame.disc(x - size * 0.12, y - size * 0.16, size * 0.78, 4, MAIN, alpha)
    frame.disc(x - size * 0.22, y - size * 0.3, size * 0.48, 5, MAIN, alpha)
    frame.disc(x - size * 0.34, y - size * 0.46, size * 0.18, 7, MAIN, alpha)


def crest(frame, x, y, size, turn, flick, alpha=1.0):
    """La cresta dell'upupa fatta di fuoco: cinque penne a ventaglio verso turn, con la punta scura."""
    for k in range(5):
        lean = (k - 2) * 0.34
        long = size * (1.0 - 0.09 * abs(k - 2)) * (1.0 + 0.1 * math.sin(flick * math.tau + k * 1.7))
        a = turn + lean
        c, s = math.cos(a), math.sin(a)
        mx, my = x + c * long * 0.72, y + s * long * 0.72
        half = size * 0.15
        for grow, step in ((1.0, 1), (0.0, 4 if k % 2 else 5)):
            frame.tri(x, y, mx - s * (half + grow), my + c * (half + grow), mx + s * (half + grow), my - c * (half + grow), step, MAIN, alpha)
            frame.tri(x + c * (long + grow * 1.5), y + s * (long + grow * 1.5), mx - s * (half + grow), my + c * (half + grow), mx + s * (half + grow), my - c * (half + grow), step, MAIN, alpha)
        # La punta scura delle penne dell'upupa.
        frame.disc(x + c * long * 0.86, y + s * long * 0.86, max(size * 0.07, 0.8), 1, MAIN, alpha)
        frame.line(x + c * long * 0.2, y + s * long * 0.2, x + c * long * 0.7, y + s * long * 0.7, 7, MAIN, alpha)


def pincers(frame, x, y, size, gape, alpha=1.0):
    """Due mandibole di formica viste dall'alto, che puntano a destra: grosse alla base, curve, coi denti dentro. gape: 0 chiuse, 1 spalancate."""
    for way in (-1, 1):
        lx, ly = local(frame, x, y + way * size * 0.14, way * 0.62 * gape)
        u = np.clip(lx / (size * 1.5), 0.0, 1.0)
        middle = way * size * (0.52 * np.sin(u * math.pi * 0.96) ** 0.8)
        half = size * 0.27 * (1.0 - u) ** 0.55
        off = ly - middle
        there = (lx >= 0.0) & (lx <= size * 1.5)
        frame.fill(there & (np.abs(off) <= half + 1.3), 0, MAIN, alpha)
        frame.fill((lx > -1.3) & (lx < 0.0) & (np.abs(off) <= half + 0.4), 0, MAIN, alpha)
        # I denti, dalla parte di dentro.
        for at, tall in ((0.34, 0.2), (0.52, 0.17), (0.68, 0.13)):
            mid = way * size * 0.52 * math.sin(at * math.pi * 0.96) ** 0.8
            edge = size * 0.27 * (1.0 - at) ** 0.55
            rise = np.clip(1.0 - np.abs(lx / (size * 1.5) - at) / 0.065, 0.0, 1.0)
            frame.fill((rise > 0) & ((ly - mid) * -way >= edge * 0.5) & ((ly - mid) * -way <= edge + size * tall * rise), 6, MAIN, alpha)
        frame.fill(there & (np.abs(off) <= half), 2, MAIN, alpha)
        frame.fill(there & (off * way >= -half * 0.5) & (np.abs(off) <= half * 0.86), 4, MAIN, alpha)
        frame.fill(there & (off * way >= half * 0.3) & (off * way <= half * 0.66) & (u < 0.9), 6, MAIN, alpha)
    frame.disc(x - size * 0.05, y, size * 0.34, 0, MAIN, alpha)
    frame.disc(x - size * 0.05, y, size * 0.34 - 1.2, 3, MAIN, alpha)
    frame.disc(x - size * 0.12, y - size * 0.1, size * 0.13, 6, MAIN, alpha)


class FruitSquirt(Effect):
    """Cavalluccio: uno schizzo che vola con la coda arricciata, e una goccia che gli gira attorno (il secondo occhio). Si ripete."""

    SIZE = (48, 30)
    ORIGIN = (31, 15)
    SECONDS = 0.5
    LOOP = 0.5
    FPS = 20
    RADIUS = 0.5
    PREVIEW = "water"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        # La coda: un filo d'acqua che si assottiglia e si arriccia in fondo, come quella di un cavalluccio.
        points = []
        for k in range(22):
            u = k / 21
            if u < 0.55:
                points.append((-1 - 22 * u, 2.2 * math.sin(u * 7.0 - phase * math.tau), 4.4 * (1.0 - u)))
            else:
                v = (u - 0.55) / 0.45
                a = math.pi * 0.5 + v * 5.2
                r = 5.0 * (1.0 - 0.62 * v)
                points.append((-14.0 + math.cos(a) * r - 1.0, points[11][1] - 5.0 + math.sin(a) * r, 2.0 * (1.0 - 0.45 * v)))
        for grow, step in ((1.1, 1), (0.0, 3)):
            for x, y, r in points:
                frame.disc(x, y, r + grow, step)
        for x, y, r in points:
            frame.disc(x, y - r * 0.3, r * 0.5, 5)
        frame.disc(3, 0, 7.4, 1)
        frame.disc(3, 0, 6.2, 3)
        frame.disc(2.4, -0.8, 4.6, 4)
        frame.disc(5.0, -1.6, 2.2, 7)
        # L'altra goccia.
        a = phase * math.tau
        gx, gy = 3 + math.cos(a) * 10.5, math.sin(a) * 9.0
        frame.disc(gx, gy, 2.9, 1)
        frame.disc(gx, gy, 2.0, 5)
        frame.put(gx - 1, gy - 1, 7)
        frame.glow(4, 0, 10.0, 0.15)


class FruitMoss(Effect):
    """Cervo: una palla di muschio che rotola con due cornetti di germogli, e si lascia dietro i fili d'erba. Si ripete ogni giro."""

    SIZE = (44, 38)
    ORIGIN = (26, 19)
    SECONDS = 0.6
    LOOP = 0.6
    FPS = 20
    RADIUS = 0.45
    PREVIEW = "nature"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(5):
            back = (phase + k * 0.37) % 1.0
            y = -8.0 + 4.0 * k
            lean = 1.6 * math.sin(back * 9.0 + k)
            capsule(frame, -11 - 12 * back, y, -7 - 12 * back, y + lean, 0.9, 5 if k % 2 else 3, MAIN, 1.0 - 0.7 * back)
        turn = phase * math.tau
        for way in (-1, 1):
            a = turn - 0.9 + way * 0.5
            sprout(frame, 1 + math.cos(a) * 6.5, math.sin(a) * 6.5, a + way * 0.25, 9.0)
        tuft(frame, 1, 0, 8.6, turn)


class FruitFuzz(Effect):
    """Scoiattolo: un pallino di pelo elettrico, coi peli ritti che scattano e le crocette di scintille attorno. Si ripete."""

    SIZE = (40, 36)
    ORIGIN = (20, 18)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.5
    PREVIEW = "lightning"

    def draw(self, frame):
        shape = int(round(self.t * self.FPS)) % 6
        rng = Rng(900 + shape)
        for k in range(14):
            a = math.tau * k / 14 + 0.12 * math.sin(shape * 2.1 + k)
            long = rng.range(10.0, 15.0) if k % 2 else rng.range(8.5, 11.0)
            c, s = math.cos(a), math.sin(a)
            frame.tri(c * 5 - s * 2.0, s * 5 + c * 2.0, c * 5 + s * 2.0, s * 5 - c * 2.0, c * long, s * long, 3 if k % 2 else 4)
            frame.line(c * 5, s * 5, c * (long - 2.0), s * (long - 2.0), 6)
        frame.disc(0, 0, 6.6, 2)
        frame.disc(0, 0, 5.4, 4)
        frame.disc(-0.8, -1.0, 3.6, 6)
        frame.disc(-1.2, -1.6, 1.6, 7)
        for k in range(4):
            a = math.tau * k / 4 + shape * 0.9
            r = 13.0 + 2.0 * ((shape + k) % 2)
            x, y = math.cos(a) * r, math.sin(a) * r * 0.9
            for d in (-1, 0, 1):
                frame.put(x + d, y + d, 7)
                frame.put(x + d, y - d, 7)
        frame.glow(0, 0, 14.0, 0.3)


class FruitFrill(Effect):
    """Clamidosauro: un collare di vento che vola spalancato, coi raggi che vibrano e l'aria che gli scivola dietro. Si ripete."""

    SIZE = (44, 52)
    ORIGIN = (24, 26)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.8
    PREVIEW = "air"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        open_ = 1.12 + 0.1 * math.sin(phase * math.tau)
        for k, y in enumerate((-15.0, -8.0, 0.0, 8.0, 15.0)):
            back = (phase + k * 0.31) % 1.0
            capsule(frame, -5 - 15 * back, y * (1.0 + 0.15 * back), 1 - 15 * back, y, 1.3 * (1.0 - back) + 0.3, 5 if k % 2 else 6, MAIN, 1.0 - 0.5 * back)
        frill(frame, -5, 0, 20.0, open_)
        # Una seconda piega, piu' piccola, davanti.
        frill(frame, -4, 0, 10.0, open_ * 0.86, 1.0, 5)
        frame.disc(-4.5, 0, 2.6, 1)
        frame.disc(-4.5, 0, 1.6, 7)


class FruitMud(Effect):
    """Elefante: una palla di fango che rotola e perde gocce. Si ripete ogni giro."""

    SIZE = (54, 44)
    ORIGIN = (32, 22)
    SECONDS = 0.6
    LOOP = 0.6
    FPS = 20
    RADIUS = 0.9
    PREVIEW = "earth"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(5):
            back = (phase + k * 0.2) % 1.0
            y = (-9.0, 6.0, -2.0, 11.0, 2.0)[k]
            r = (3.4 if k % 2 else 2.6) * (1.0 - 0.7 * back)
            x = -11 - 17 * back
            frame.disc(x, y + 3.0 * back, r + 1.0, 0, MAIN, 1.0 - 0.5 * back)
            frame.disc(x, y + 3.0 * back, r, 3, MAIN, 1.0 - 0.5 * back)
            frame.put(x - 0.8, y + 3.0 * back - 1.0, 6, MAIN, 1.0 - 0.5 * back)
        mud(frame, 1, 0, 14.0, phase)


class FruitUrchin(Effect):
    """Pesce palla: una bolla gonfia di spine, che rotola e respira. Si ripete."""

    SIZE = (48, 48)
    ORIGIN = (24, 24)
    SECONDS = 0.5
    LOOP = 0.5
    FPS = 20
    RADIUS = 0.8
    PREVIEW = "water"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        swell = 1.0 + 0.07 * math.sin(phase * math.tau)
        urchin(frame, 0, 0, 12.0 * swell, phase * math.tau / 6.0, 12, 0.72 - 0.12 * math.sin(phase * math.tau))


class FruitHoopoe(Effect):
    """Upupa: una favilla che vola con la cresta di penne di fuoco aperta dietro, a ventaglio. Si ripete."""

    SIZE = (46, 38)
    ORIGIN = (30, 19)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "fire"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(4):
            back = (phase + k * 0.25) % 1.0
            frame.put(-17 - 9 * back, (-8, 5, -2, 9)[k] * (1.0 + 0.3 * back), 6 if back < 0.5 else 4, MAIN, 1.0 - 0.6 * back)
        crest(frame, 1, 0, 23.0, math.pi, phase)
        frame.disc(3, 0, 6.2, 2)
        frame.disc(3, 0, 5.0, 5)
        frame.disc(3.6, -0.4, 3.4, 6)
        frame.disc(4.2, -0.6, 1.9, 7)
        # Il becco: una punta lunga di luce.
        frame.tri(7, -2.0, 7, 2.0, 15, 0.8, 6)
        frame.line(7, 0, 14, 0.6, 7)
        frame.glow(3, 0, 12.0, 0.25)


class FruitPincers(Effect):
    """Formica: due mandibole che volano aprendosi e scattando, con la terra che salta via. Si ripete."""

    SIZE = (48, 42)
    ORIGIN = (20, 21)
    SECONDS = 0.35
    LOOP = 0.35
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "nature"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        gape = 0.5 + 0.5 * math.cos(phase * math.tau)
        for k in range(4):
            back = (phase + k * 0.25) % 1.0
            frame.disc(-8 - 9 * back, (-6, 3, 7, -1)[k], 1.6 * (1.0 - back) + 0.4, 4 if k % 2 else 2, MAIN, 1.0 - 0.6 * back)
        pincers(frame, -4, 0, 16.0, gape)
        if gape < 0.15:
            star(frame, 19, 0, 4)


class FruitRaySquirts(RayPiece):
    """I due getti del cavalluccio: si intrecciano, uno sopra e uno sotto, con le gocce che corrono in mezzo."""

    PREVIEW = "water"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        first = 5.2 * self.wave(frame, 1, 1.0)
        for middle, hot in ((-first, 0), (first, 1)):
            far = np.abs(frame.py - middle)
            for half, step in ((3.2, 1), (2.3, 3 + hot), (0.9, 6 + hot)):
                frame.fill(inside & (far <= half), step)
        run = self.t / self.SECONDS * 16.0
        for k in (-2, -1, 0, 1):
            frame.disc(k * 16.0 + run + 4.0, 0, 2.4, 1)
            frame.disc(k * 16.0 + run + 4.0, 0, 1.5, 7)
        cut(frame)


class FruitRayMoss(RayPiece):
    """La ghirlanda del cervo: ciuffi di muschio in fila su un tralcio, coi germogli che spuntano di lato."""

    PREVIEW = "nature"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        inside = np.abs(frame.px) <= 8.0
        frame.fill(inside & (np.abs(frame.py) <= 2.2), 1)
        frame.fill(inside & (np.abs(frame.py) <= 1.1), 4)
        for k in (-2, -1, 0, 1):
            x = k * 16.0 + run
            sprout(frame, x + 9, -2, -1.1, 8.0)
            sprout(frame, x + 9, 2, 1.1, 8.0, 1.0, 1)
        for k in (-2, -1, 0, 1):
            tuft(frame, k * 16.0 + run, 0, 6.4, k * 2.0 + 0.4)
        cut(frame)


class FruitRayFuzz(RayPiece):
    """La scossa dello scoiattolo: stelline di elettricita' statica che scattano una dietro l'altra, unite da un filo."""

    PREVIEW = "lightning"
    SECONDS = 0.3
    LOOP = 0.3

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        shape = int(round(self.t * self.FPS)) % 6
        jag = np.abs(np.mod(frame.px + shape * 2.7, 5.333) - 2.667) * 1.5 - 2.0
        far = np.abs(frame.py - jag)
        for half, step in ((2.0, 3), (1.0, 7)):
            frame.fill(inside & (far <= half), step)
        run = self.t / self.SECONDS * 16.0
        for n in (0, 1):
            for k in (-2, -1, 0, 1):
                x = k * 16.0 + n * 8.0 + run
                y = -4.6 if n else 4.6
                for a in range(4):
                    turn = a * math.pi / 4 + (shape % 2) * 0.4
                    long = 5.6 if a % 2 == 0 else 3.4
                    c, s = math.cos(turn) * long, math.sin(turn) * long
                    capsule(frame, x - c, y - s, x + c, y + s, 1.1, 3)
                for a in range(4):
                    turn = a * math.pi / 4 + (shape % 2) * 0.4
                    long = 4.6 if a % 2 == 0 else 2.6
                    frame.line(x - math.cos(turn) * long, y - math.sin(turn) * long, x + math.cos(turn) * long, y + math.sin(turn) * long, 6)
                frame.disc(x, y, 1.6, 7)
        cut(frame)
        frame.light += np.where(inside, 0.2 * np.exp(-(frame.py / 7.0) ** 2), 0.0)


class FruitRayFrills(RayPiece):
    """Il soffio del clamidosauro: collari di vento che si aprono uno dietro l'altro."""

    PREVIEW = "air"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        frame.fill(inside & (np.abs(frame.py) <= 1.6), 3)
        frame.fill(inside & (np.abs(frame.py) <= 0.7), 6)
        run = self.t / self.SECONDS * 16.0
        for k in (1, 0, -1, -2):
            frill(frame, k * 16.0 + run - 4.0, 0, 11.4, 1.22, 1.0, 5)
        cut(frame)


class FruitRayMud(RayPiece):
    """Il getto di fango dell'elefante: una colata bitorzoluta coi grumi che ci corrono sopra."""

    PREVIEW = "earth"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        half = 8.2 + 1.5 * self.wave(frame, 1, 1.0) + 0.9 * self.wave(frame, 2, 2.0, 1.4)
        frame.fill(inside & (np.abs(frame.py) <= half + 1.2), 0)
        frame.fill(inside & (np.abs(frame.py) <= half), 2)
        frame.fill(inside & (frame.py <= half * 0.5) & (frame.py >= -half + 1.2), 3)
        frame.fill(inside & (frame.py <= -half * 0.3) & (frame.py >= -half + 1.8), 4)
        run = self.t / self.SECONDS * 16.0
        for x, y, r in ((0.0, 3.0, 3.4), (8.0, -2.6, 3.8), (12.0, 5.4, 2.0)):
            for k in (-2, -1, 0, 1):
                at = k * 16.0 + x + run
                frame.disc(at, y, r, 1)
                frame.disc(at, y - 0.4, r - 1.0, 4)
                frame.disc(at - 0.8, y - 1.4, max(r * 0.3, 0.7), 7)
        cut(frame)


class FruitRayUrchins(RayPiece):
    """La fila di ricci del pesce palla: palloncini di spine che rotolano uno attaccato all'altro."""

    PREVIEW = "water"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        # In un ciclo ogni palloncino arriva al posto di quello dopo, e ha girato di una spina.
        for k in (-2, -1, 0, 1):
            urchin(frame, k * 16.0 + run, 0, 6.2, self.t / self.SECONDS * math.tau / 10.0, 10, 0.85)
        cut(frame)


class FruitRayPlumes(RayPiece):
    """La fiammata dell'upupa: penne di fuoco a coppie, che corrono in avanti con la favilla in mezzo."""

    PREVIEW = "fire"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        frame.fill(inside & (np.abs(frame.py) <= 2.4), 2)
        frame.fill(inside & (np.abs(frame.py) <= 1.4), 4)
        run = self.t / self.SECONDS * 16.0
        flick = self.t / self.SECONDS
        for k in (-2, -1, 0, 1, 2):
            x = k * 16.0 + run
            for way in (-1, 1):
                for back, long in ((0.0, 12.5), (3.0, 9.0)):
                    a = math.pi - way * (0.62 + 0.05 * back) + 0.06 * math.sin(flick * math.tau + back)
                    c, s = math.cos(a), math.sin(a)
                    mx, my = x + back + c * long * 0.6, s * long * 0.6
                    for grow, step in ((1.0, 1), (0.0, 5 if back == 0.0 else 4)):
                        frame.tri(x + back, 0, mx - s * (2.0 + grow), my + c * (2.0 + grow), mx + s * (2.0 + grow), my - c * (2.0 + grow), step)
                        frame.tri(x + back + c * (long + grow), s * (long + grow), mx - s * (2.0 + grow), my + c * (2.0 + grow), mx + s * (2.0 + grow), my - c * (2.0 + grow), step)
                    frame.line(x + back, 0, x + back + c * long * 0.7, s * long * 0.7, 7)
            frame.disc(x + 3.0, 0, 3.2, 5)
            frame.disc(x + 3.4, -0.2, 1.8, 7)
        cut(frame)


class FruitRayPincers(RayPiece):
    """Le mandibole della formica, una fila: scattano a turno mentre corrono in avanti."""

    PREVIEW = "nature"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        gape = 0.5 + 0.5 * math.cos(self.t / self.SECONDS * math.tau)
        for k in (1, 0, -1, -2):
            pincers(frame, k * 16.0 + run - 4.0, 0, 9.6, gape)
        cut(frame)


GIRO_A_SHEETS = {
    "fruit_squirt": FruitSquirt, "fruit_moss": FruitMoss, "fruit_fuzz": FruitFuzz, "fruit_frill": FruitFrill,
    "fruit_mud": FruitMud, "fruit_urchin": FruitUrchin, "fruit_hoopoe": FruitHoopoe, "fruit_pincers": FruitPincers,
    "fruit_ray_squirts": FruitRaySquirts, "fruit_ray_moss": FruitRayMoss, "fruit_ray_fuzz": FruitRayFuzz, "fruit_ray_frills": FruitRayFrills,
    "fruit_ray_mud": FruitRayMud, "fruit_ray_urchins": FruitRayUrchins, "fruit_ray_plumes": FruitRayPlumes, "fruit_ray_pincers": FruitRayPincers,
}
