"""L'attacco base nel duello di cavalluccio, cervo, scoiattolo, clamidosauro, elefante, pesce palla,
upupa e formica. Per ognuno il colpo addosso al boss e il raggio di Susinferno, con le regole di
vfx_duel_base.py, che li unisce agli altri.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, clamp01, join, lightning, oval, pop, spray
from vfx_duel_base_parts import Base, BaseBeam, Parade
from vfx_duel_far import COOL, bow, mix, stream
from vfx_fruits_giro_a import crest, frill, mud, pincers, sprout, tuft, urchin
from vfx_lines import capsule, star


class SquirtsHit(Base):
    """Cavalluccio: due schizzi, uno per occhio: gli arrivano da sopra e da sotto un attimo uno dopo l'altro, e si aprono in due corolle."""

    PREVIEW = "water"
    BITE = 0.08
    SECONDS = 0.58
    BEATS = (0.1,)

    def draw(self, frame):
        alpha = self.shown()
        for n, (from_y, to_y, bend, late) in enumerate(((-96.0, CHEST - 9, 9.0, 0.0), (-16.0, CHEST + 11, -9.0, 0.1))):
            clock = self.t - late
            if clock <= 0.0:
                continue
            u = clock - self.BITE
            head, tail = clamp01(clock / self.BITE), clamp01((u - 0.02) / 0.16)
            stream(frame, (-72, from_y), (4, to_y), 7.0, 12.0, head, tail, bend, COOL, 1.6, self.t * 40.0, alpha)
            if u < 0.0:
                continue
            open_ = ease_out(clamp01(u / 0.2))
            fall = clamp01((u - 0.14) / 0.3)
            # La corolla: gocce lunghe che si aprono a raggiera, e poi ricadono.
            for k in range(9):
                a = math.tau * k / 9 + n * 0.35
                near, far = 5.0 + 9.0 * open_, 9.0 + 21.0 * open_
                c, s = math.cos(a), math.sin(a) * 0.9
                drop = 14.0 * fall * fall
                # Gocce a pera, grosse davanti: una corona d'acqua, non una stella.
                x, y, size = 4 + c * far, to_y + s * far + drop, (4.6 if k % 2 else 3.4) * (1.0 - 0.6 * fall)
                for grow, step in ((1.2, 1), (0.0, 4)):
                    nx, ny = -s * (size + grow) * 0.8, c * (size + grow) * 0.8
                    frame.tri(x + nx, y + ny, x - nx, y - ny, 4 + c * (near + 2), to_y + s * (near + 2) + drop * 0.6, step, MAIN, alpha)
                    frame.disc(x, y, size + grow, step, MAIN, alpha)
                frame.disc(x - 1, y - 1, size * 0.45, 7, MAIN, alpha)
            oval(frame, 4, to_y, 7 + 9 * open_, 7 + 8 * open_, 4.5 * (1.0 - open_) + 1.0, 6, MAIN, alpha * (1.0 - fall))
            pop(frame, 4, to_y, u, 12, 22.0)

    @staticmethod
    def particles():
        return join(spray(2401, 16, 4, 60, (30, 110), (0, 130), SquirtsHit.BITE, steps=(5, 6, 7), size=(1, 2)),
                    spray(2402, 16, 4, 40, (30, 110), (0, 130), SquirtsHit.BITE + 0.1, steps=(5, 6, 7), size=(1, 2)))


class MossHit(Base):
    """Cervo: la palla di muschio gli si spappola addosso, e dal punto colpito spunta di scatto un palco di corna di germogli."""

    PREVIEW = "nature"
    BITE = 0.09
    SECONDS = 0.62

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        if u < 0.0:
            x, y = mix((-66, CHEST - 12), (0, CHEST + 2), clamp01(self.t / self.BITE))
            tuft(frame, x, y, 13.0, self.t * 30.0, alpha)
            return
        grow = ease_out(clamp01(u / 0.14))
        for way in (-1, 1):
            for lean, long in ((0.55, 40.0), (1.05, 27.0)):
                sprout(frame, way * 4, CHEST, -math.pi * 0.5 + way * lean, long * grow, alpha, 1 if lean < 1.0 else 0)
        # I ciuffi che schizzano via, sempre piu' piccoli.
        away = ease_out(clamp01(u / 0.34))
        for k in range(8):
            a = math.tau * k / 8 + 0.3
            size = 8.0 * (1.0 - away) + 0.6
            tuft(frame, math.cos(a) * (8 + 34 * away), CHEST + 2 + math.sin(a) * (6 + 24 * away) + 9 * away * away, size, k + u * 9.0, alpha)
        tuft(frame, 0, CHEST + 2, 12.0 * (1.0 - 0.35 * clamp01(u / 0.4)), 0.4, alpha)
        pop(frame, 0, CHEST, u, 13, 24.0)

    @staticmethod
    def particles():
        return spray(2403, 22, 0, 52, (40, 130), (10, 140), MossHit.BITE, steps=(4, 5, 6), size=(1, 2))


class StaticHit(Base):
    """Scoiattolo: il pallino di pelo gli si appiccica al petto e si scarica: la scintilla salta alla spalla, al fianco, e torna."""

    PREVIEW = "lightning"
    BITE = 0.06
    SECONDS = 0.52

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        if u < 0.0:
            x, y = mix((-60, CHEST + 14), (-4, CHEST), clamp01(self.t / self.BITE))
            lightning(frame, 2404, -74, CHEST + 20, x, y, 7.0, 6, 2.4, alpha)
        else:
            x, y = -4.0, CHEST
        shape = int(self.t * 30)
        rng = Rng(2410 + shape)
        big = 1.0 if u < 0.0 else 1.0 - 0.6 * clamp01((u - 0.1) / 0.3)
        for k in range(16):
            a = math.tau * k / 16
            long = rng.range(13.0, 24.0) * big
            c, s = math.cos(a), math.sin(a)
            frame.tri(x + c * 5 - s * 2.6, y + s * 5 + c * 2.6, x + c * 5 + s * 2.6, y + s * 5 - c * 2.6, x + c * long, y + s * long, 3 if k % 2 else 5, MAIN, alpha)
            frame.line(x + c * 5, y + s * 5, x + c * (long - 3), y + s * (long - 3), 7, MAIN, alpha)
        frame.disc(x, y, 9.0 * big, 4, MAIN, alpha)
        frame.disc(x - 1, y - 1, 6.0 * big, 6, MAIN, alpha)
        frame.disc(x - 2, y - 2, 3.0 * big, 7, MAIN, alpha)
        if u >= 0.0:
            # I salti: uno per volta, e ognuno lascia una stellina dove tocca.
            stops = ((-4, CHEST), (20, CHEST - 22), (17, CHEST + 24), (-20, CHEST + 20))
            for k in range(3):
                late = u - 0.03 - 0.07 * k
                if 0.0 <= late < 0.15:
                    thin = 1.0 - clamp01((late - 0.06) / 0.09)
                    lightning(frame, 2420 + k * 7 + shape, *stops[k], *stops[k + 1], 6.0, 5, 2.8 * thin, alpha)
                if 0.0 <= late < 0.24:
                    star(frame, *stops[k + 1], max(2, int(12 * (1.0 - late / 0.24))), 7, MAIN, alpha)
                    frame.disc(*stops[k + 1], 3.4 * (1.0 - late / 0.24), 7, MAIN, alpha)
        frame.glow(x, y, 26.0, 0.3 * big)
        pop(frame, x, y, u, 12, 26.0)

    @staticmethod
    def particles():
        return spray(2404, 26, 0, 52, (60, 180), (-30, 130), StaticHit.BITE, steps=(6, 7))


class FrillHit(Base):
    """Clamidosauro: il collare di vento gli si spalanca davanti al petto come un ombrello, e lo spinge con tre folate."""

    PREVIEW = "air"
    BITE = 0.1
    SECONDS = 0.56

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        open_ = ease_out(clamp01(self.t / self.BITE)) ** 1.5
        x = -44.0 + 24.0 * clamp01(self.t / self.BITE) - 5.0 * ease_out(clamp01(u / 0.3))
        if u >= 0.0:
            for k in range(3):
                late = clamp01((u - 0.05 * k) / 0.28)
                if late > 0.0:
                    bow(frame, x + 20 + 34 * ease_out(late), CHEST, 15.0, 31.0 - 4.0 * k, 9.0 * (1.0 - late) + 0.6, alpha * (1.0 - 0.3 * late))
        quiver = 0.05 * math.sin(self.t * 90.0) if u > 0.0 else 0.0
        frill(frame, x, CHEST, 34.0 * (0.5 + 0.5 * open_), 0.25 + 1.05 * open_ + quiver, alpha, 9)
        frill(frame, x + 1, CHEST, 17.0 * (0.5 + 0.5 * open_), 0.2 + 0.85 * open_, alpha, 5)
        frame.disc(x, CHEST, 4.0, 1, MAIN, alpha)
        frame.disc(x, CHEST, 2.6, 7, MAIN, alpha)
        pop(frame, 8, CHEST, u, 11, 22.0)

    @staticmethod
    def particles():
        return spray(2405, 20, 6, 52, (70, 190), (-10, 80), FrillHit.BITE, side=90, steps=(5, 6, 7))


class MudHit(Base):
    """Elefante: la palla di fango gli si spiaccica in pieno petto, resta attaccata e cola giu'."""

    PREVIEW = "earth"
    BITE = 0.11
    SECONDS = 0.7
    FADE = 0.2

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        if u < 0.0:
            # Arriva dall'alto, ad arco.
            v = clamp01(self.t / self.BITE)
            x, y = mix((-70, CHEST - 46), (0, CHEST), v)
            mud(frame, x, y - 16 * math.sin(v * math.pi) * 0.6, 17.0, self.t * 3.0, alpha)
            return
        wide = ease_out(clamp01(u / 0.08))
        run = clamp01((u - 0.1) / 0.46)
        # La macchia: un centro largo e dita che colano, ognuna col suo passo.
        blobs = [(0.0, 0.0, 15.0 + 5.0 * wide)]
        for k in range(9):
            a = math.tau * k / 9 + 0.2
            far = (16.0 + 9.0 * (k % 3)) * wide
            blobs.append((math.cos(a) * far, math.sin(a) * far * 0.82, 6.5 - 1.3 * (k % 3)))
        drips = [(-15, 20.0, 3.4), (-5, 34.0, 4.2), (6, 26.0, 3.6), (16, 15.0, 3.0)]
        for grow, step in ((1.5, 0), (0.0, 2), (-1.8, 3)):
            for x, y, r in blobs:
                frame.disc(x, CHEST + y, max(r + grow, 0.5), step, MAIN, alpha)
            for x, long, r in drips:
                capsule(frame, x, CHEST + 6, x, CHEST + 12 + long * run, max(r + grow - 0.6, 0.4), step, MAIN, alpha)
                frame.disc(x, CHEST + 12 + long * run, max(r + grow + 0.6, 0.5), step, MAIN, alpha)
        for x, y, r in blobs[:1] + blobs[4:8]:
            frame.disc(x - r * 0.25, CHEST + y - r * 0.3, r * 0.56, 4, MAIN, alpha)
            frame.disc(x - r * 0.36, CHEST + y - r * 0.46, r * 0.22, 7, MAIN, alpha)
        for x, long, r in drips:
            frame.disc(x - 1, CHEST + 11 + long * run, r * 0.36, 6, MAIN, alpha)
        # Gli schizzi che volano via.
        away = ease_out(clamp01(u / 0.3))
        for k in range(10):
            a = math.tau * k / 10 + 0.5
            x, y = math.cos(a) * (20 + 32 * away), math.sin(a) * (16 + 24 * away) + 16 * away * away
            r = 4.4 * (1.0 - away)
            if r > 0.6:
                frame.disc(x, CHEST + y, r + 1.2, 0, MAIN, alpha)
                frame.disc(x, CHEST + y, r, 4, MAIN, alpha)
        pop(frame, 0, CHEST, u, 10, 18.0)

    @staticmethod
    def particles():
        return spray(2406, 24, 0, 52, (40, 150), (20, 150), MudHit.BITE, kind=GRIT, steps=(2, 3, 5), size=(1, 2))


class UrchinHit(Base):
    """Pesce palla: una bolla piccola gli arriva sul petto e si gonfia di colpo: le spine si allungano tutte insieme."""

    PREVIEW = "water"
    BITE = 0.1
    SECONDS = 0.55

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        v = clamp01(self.t / self.BITE)
        x, y = mix((-62, CHEST + 20), (-2, CHEST), v)
        if u < 0.0:
            urchin(frame, x, y, 9.0, self.t * 14.0, 12, 0.3, alpha)
            return
        swell = ease_out(clamp01(u / 0.07))
        down = clamp01((u - 0.16) / 0.24)
        urchin(frame, x, y, (11.0 + 9.0 * swell) * (1.0 - 0.45 * down), 0.2 - u * 0.6, 14, (0.3 + 0.75 * swell) * (1.0 - 0.5 * down), alpha)
        for k in range(14):
            a = 0.2 + math.tau * k / 14
            long = 16.0 * clamp01(u / 0.2)
            near = 42.0 + long
            thin = 1.0 - clamp01((u - 0.04) / 0.2)
            if thin > 0.0:
                capsule(frame, x + math.cos(a) * near, y + math.sin(a) * near * 0.9, x + math.cos(a) * (near + 9 * thin), y + math.sin(a) * (near + 9 * thin) * 0.9, 1.3 * thin, 7, MAIN, alpha)
        pop(frame, x, y, u, 15, 28.0)

    @staticmethod
    def particles():
        return spray(2407, 24, 0, 52, (50, 160), (-20, 120), UrchinHit.BITE, steps=(5, 6, 7), size=(1, 2))


class HoopoeHit(Base):
    """Upupa: la favilla gli cade addosso col becco in giu', e scoppia aprendo una cresta di penne di fuoco."""

    PREVIEW = "fire"
    BITE = 0.08
    SECONDS = 0.56

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        if u < 0.0:
            x, y = mix((-54, CHEST - 40), (0, CHEST + 6), clamp01(self.t / self.BITE))
            aim = math.atan2(CHEST + 6 - (CHEST - 40), 54)
            crest(frame, x, y, 24.0, aim + math.pi, self.t * 6.0, alpha)
            frame.disc(x, y, 7.0, 5, MAIN, alpha)
            frame.disc(x, y, 4.0, 7, MAIN, alpha)
            return
        open_ = ease_out(clamp01(u / 0.12))
        down = clamp01((u - 0.2) / 0.24)
        base = CHEST + 15
        # Tre ventagli: i due di lato si aprono dopo, e si abbassano come una cresta che si chiude.
        for turn, size in ((-0.95, 30.0), (0.95, 30.0), (0.0, 46.0)):
            crest(frame, turn * 5.0, base, size * open_ * (1.0 - 0.35 * down), -math.pi * 0.5 + turn * (1.0 + 0.3 * down), self.t * 5.0, alpha)
        frame.disc(0, base, 9.0 * (1.0 - 0.5 * down), 5, MAIN, alpha)
        frame.disc(0, base - 1, 5.5 * (1.0 - 0.5 * down), 7, MAIN, alpha)
        frame.glow(0, CHEST, 32.0, 0.3 * (1.0 - down))
        pop(frame, 0, base, u, 14, 26.0)

    @staticmethod
    def particles():
        return spray(2408, 28, 0, 46, (30, 110), (60, 220), HoopoeHit.BITE, steps=(5, 6, 7), size=(1, 2))


class PincersHit(Base):
    """Formica: due mandibole grandi quanto il torace lo prendono ai fianchi, scattano e danno uno strattone."""

    PREVIEW = "nature"
    BITE = 0.11
    SECONDS = 0.56

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        shut = clamp01((self.t - 0.03) / (self.BITE - 0.03)) ** 2
        tug = 9.0 * math.sin(clamp01((u - 0.05) / 0.3) * math.pi)
        shake = 1.5 * math.sin(self.t * 85.0) if 0.0 < u < 0.22 else 0.0
        loose = clamp01((u - 0.26) / 0.16)
        x = -46.0 + 14.0 * ease_out(clamp01(self.t / 0.06)) - tug + shake
        pincers(frame, x, CHEST + 1, 33.0, 1.0 - shut + 0.45 * loose, alpha)
        if u >= 0.0:
            wave = ease_out(clamp01(u / 0.22))
            for way in (-1, 1):
                for k in range(3):
                    a = way * (0.75 + 0.4 * k)
                    near, far = 9 + 16 * wave, 15 + 25 * wave
                    cx = x + 44
                    capsule(frame, cx + math.cos(a) * near, CHEST + math.sin(a) * near, cx + math.cos(a) * far, CHEST + math.sin(a) * far, 2.6 * (1.0 - wave), 7, MAIN, alpha)
        pop(frame, x + 45, CHEST, u, 15, 26.0)

    @staticmethod
    def particles():
        return spray(2409, 24, 6, 52, (50, 150), (-10, 130), PincersHit.BITE, side=-40, steps=(4, 5, 7), size=(1, 2))


# ---------------------------------------------------------------------------
# I raggi (Susinferno)
# ---------------------------------------------------------------------------

class BraidHit(BaseBeam):
    """Cavalluccio: due getti d'acqua che si intrecciano fino al petto."""

    PREVIEW = "water"

    def draw(self, frame):
        inside, left = self.lit(frame)
        tail = self.tail(frame)
        wave = np.sin(frame.px / 8.5 - self.t * 42.0) * 10.0 * tail
        for way in (-1, 1):
            far = np.abs(frame.py - CHEST - way * wave)
            for half, step in ((6.6, 1), (5.0, 3 if way < 0 else 4), (2.2, 6 if way < 0 else 7)):
                frame.fill(inside & (far <= half * left * tail), step)
        span = self.TO - self.FROM
        for k in range(6):
            x = self.FROM + (k * span / 6 + self.t * 360.0) % span
            r = 3.4 * clamp01((x - self.FROM) / 46.0) * left
            if self.t > self.BITE and r > 0.8:
                frame.disc(x, CHEST, r + 1.2, 1)
                frame.disc(x, CHEST, r, 7)
        frame.glow(self.TO, CHEST, 26.0, 0.25 * left)
        self.tip(frame)


class GarlandHit(Parade):
    """Cervo: palle di muschio che rotolano in fila, coi germogli che spuntano tra una e l'altra."""

    PREVIEW = "nature"
    COUNT = 4
    SPEED = 170.0

    def one(self, frame, x, size, k):
        turn = self.t * 16.0 + k
        for way in (-1, 1):
            sprout(frame, x - size * 0.9, CHEST + way * 2, way * 1.9, size * 1.35, 1.0, 1)
        tuft(frame, x, CHEST, size * 0.95, turn)


class SparksHit(BaseBeam):
    """Scoiattolo: una catena di scintille che salta da un punto all'altro, sopra e sotto, fino al petto."""

    PREVIEW = "lightning"

    def draw(self, frame):
        inside, left = self.lit(frame)
        shape = int(self.t * 24)
        head = self.FROM + (self.TO - self.FROM) * clamp01(self.t / self.BITE)
        stops = [(self.FROM + (self.TO - self.FROM) * k / 6, CHEST + (0 if k in (0, 6) else (-1) ** (k + shape) * (6 + 3 * (k % 3)))) for k in range(7)]
        for k, (a, b) in enumerate(zip(stops, stops[1:])):
            if b[0] <= head + 1:
                lightning(frame, 2430 + shape * 5 + k, *a, *b, 4.0, 4, (1.2 + 0.5 * k) * left)
        for k, (x, y) in enumerate(stops[1:]):
            if x <= head + 1 and left > 0.2:
                star(frame, x, y, max(2, int((6 + 1.6 * k) * left)))
                frame.disc(x, y, (2.0 + 0.5 * k) * left, 7)
        frame.glow(self.TO, CHEST, 28.0, 0.35 * left)
        self.tip(frame)


class UmbrellasHit(Parade):
    """Clamidosauro: collari di vento che gli si spalancano addosso uno dietro l'altro."""

    PREVIEW = "air"
    COUNT = 4
    SPEED = 210.0
    TALL = 25.0

    def one(self, frame, x, size, k):
        frill(frame, x - size * 0.7, CHEST, size, 0.55 + 0.75 * clamp01(size / 20.0), 1.0, 7)


class MudJetHit(BaseBeam):
    """Elefante: un getto di fango grosso e lento, pieno di grumi, che gli si ammucchia sul petto."""

    PREVIEW = "earth"

    def draw(self, frame):
        inside, left = self.lit(frame)
        half = (14.0 + 2.2 * np.sin(frame.px / 6.0 - self.t * 30.0) + 1.3 * np.sin(frame.px / 3.1 - self.t * 47.0)) * left * self.tail(frame)
        off = frame.py - CHEST
        frame.fill(inside & (np.abs(off) <= half + 1.4), 0)
        frame.fill(inside & (np.abs(off) <= half), 2)
        frame.fill(inside & (off <= half * 0.45) & (off >= -half + 1.6), 3)
        frame.fill(inside & (off <= -half * 0.25) & (off >= -half + 2.4), 4)
        span = self.TO - self.FROM
        for k in range(8):
            x = self.FROM + (k * span / 8 + self.t * 170.0) % span
            r = (3.6 + 1.6 * (k % 3)) * clamp01((x - self.FROM) / 46.0) * left
            if self.t > self.BITE and r > 1.0:
                y = CHEST + (-5.5, 4.5, -0.5, 7.0)[k % 4] * left
                frame.disc(x, y, r + 1.2, 0)
                frame.disc(x, y, r, 3)
                frame.disc(x - r * 0.2, y - r * 0.25, r * 0.6, 5)
                frame.disc(x - r * 0.34, y - r * 0.42, r * 0.22, 7)
        if self.t > self.BITE:
            heap = clamp01((self.t - self.BITE) / 0.4)
            for k, (x, y, r) in enumerate(((6, 4, 12), (12, -7, 9), (10, 14, 9), (18, 3, 7))):
                size = r * (0.5 + 0.5 * heap) * left
                frame.disc(x, CHEST + y, size + 1.3, 0)
                frame.disc(x, CHEST + y, size, 2)
                frame.disc(x - size * 0.2, CHEST + y - size * 0.25, size * 0.66, 4)
                frame.disc(x - size * 0.35, CHEST + y - size * 0.42, size * 0.2, 7)
        self.tip(frame)


class UrchinsHit(Parade):
    """Pesce palla: palloncini di spine in fila, sempre piu' gonfi, che gli rotolano addosso."""

    PREVIEW = "water"
    COUNT = 4
    SPEED = 180.0
    TALL = 11.5

    def one(self, frame, x, size, k):
        urchin(frame, x, CHEST, size, self.t * 12.0 + k, 12, 0.85)


class PlumesHit(Parade):
    """Upupa: penne di fuoco a ventaglio, una dietro l'altra, come un piumaggio in corsa."""

    PREVIEW = "fire"
    COUNT = 4
    SPEED = 260.0
    TALL = 29.0

    def road(self, frame, inside, left):
        high = np.abs(frame.py - CHEST)
        wide = self.tail(frame) * left
        for half, step in ((6.5, 2), (4.6, 4), (2.0, 7)):
            frame.fill(inside & (high <= half * wide), step)
        frame.glow(self.TO, CHEST, 30.0, 0.35 * left)

    def one(self, frame, x, size, k):
        crest(frame, x, CHEST, size, math.pi, self.t * 4.0 + k * 0.3)
        frame.disc(x + 1, CHEST, size * 0.2, 5)
        frame.disc(x + 2, CHEST, size * 0.11, 7)


class ScissorsHit(Parade):
    """Formica: una fila di mandibole che gli masticano il petto, aprendosi e chiudendosi a turno."""

    PREVIEW = "nature"
    COUNT = 5
    SPEED = 190.0
    TALL = 19.0

    def one(self, frame, x, size, k):
        pincers(frame, x - size * 0.7, CHEST, size, 0.5 + 0.5 * math.cos(self.t * 30.0 + k * 2.2))


GIRO_A_HITS = {
    "cavalluccio": (("base_squirts_hit", SquirtsHit, "TWIST"), ("base_braid_hit", BraidHit)),
    "cervo": (("base_moss_hit", MossHit, "PUSH"), ("base_garland_hit", GarlandHit)),
    "scoiattolo": (("base_static_hit", StaticHit, "SHOCK"), ("base_sparks_hit", SparksHit)),
    "clamidosauro": (("base_frill_hit", FrillHit, "PUSH"), ("base_umbrellas_hit", UmbrellasHit)),
    "elefante": (("base_mud_hit", MudHit, "PRESS"), ("base_mud_jet_hit", MudJetHit)),
    "pescepalla": (("base_urchin_hit", UrchinHit, "SQUEEZE"), ("base_urchins_hit", UrchinsHit)),
    "upupa": (("base_hoopoe_hit", HoopoeHit, "PRESS"), ("base_plumes_hit", PlumesHit)),
    "formica": (("base_pincers_hit", PincersHit, "PULL"), ("base_scissors_hit", ScissorsHit)),
}
