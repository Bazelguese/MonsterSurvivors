"""L'attacco base nel duello di grillo, canocchia, casuario, diavolo spinoso, cactus, calamaro, rana
pescatrice, chitone e vespa: il colpo addosso al boss e il raggio di Susinferno, con le regole di
vfx_duel_base.py, che li unisce agli altri.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, clamp01, gash, join, oval, pop, spray
from vfx_duel_base_parts import Base, BaseBeam, Parade
from vfx_duel_far import mix
from vfx_fruits_giro_c import helm, stone
from vfx_group_eight import bubble, burst_bubble, fist, foot, sunburst, thorn
from vfx_group_nine import bulb, current, kid, manta, rasps, tongue
from vfx_group_ten import sting
from vfx_lines import capsule


class HeaderHit(Base):
    """Grillo: arriva di testa dal basso, fronte contro petto: un botto grande a punte dritte, e lui rimbalza indietro stordito quanto il boss."""

    PREVIEW = "fire"
    BITE = 0.08
    SECONDS = 0.54

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE) ** 1.6
        back = ease_out(clamp01((u - 0.05) / 0.22)) if u > 0.05 else 0.0
        x, y = mix((-66, CHEST + 24), (3, CHEST - 2), head)
        if u >= 0.0:
            wave = ease_out(clamp01(u / 0.1))
            left = 1.0 - clamp01((u - 0.1) / 0.24)
            sunburst(frame, 5, CHEST - 2, (20 + 24 * wave) * (0.4 + 0.6 * left), 11, 0.14, alpha, 0.52)
            for k in range(6):
                a = math.tau * k / 6 + 0.3
                near, far = 30 + 14 * wave, 38 + 20 * wave
                capsule(frame, 5 + math.cos(a) * near, CHEST - 2 + math.sin(a) * near, 5 + math.cos(a) * far * left + math.cos(a) * near * (1 - left), CHEST - 2 + math.sin(a) * far * left + math.sin(a) * near * (1 - left), 1.6 * left + 0.3, 5, MAIN, alpha)
        helm(frame, x - 30 * back, y + 10 * back - 12 * math.sin(back * math.pi), 17.0, -0.32 * (1.0 - back) + 0.3 * math.sin(back * 9.0), alpha, 0.3 * math.sin(self.t * 40.0))
        pop(frame, 6, CHEST - 2, u, 15, 26.0)

    @staticmethod
    def particles():
        return spray(2601, 22, 6, 54, (60, 170), (20, 160), HeaderHit.BITE, steps=(5, 6, 7), size=(1, 2))


class PunchHit(Base):
    """Canocchia: il montante a martello: il pugno si gonfia all'impatto, e la bolla che gli lascia addosso scoppia un attimo dopo."""

    PREVIEW = "water"
    BITE = 0.05
    SECONDS = 0.6
    BEATS = (0.16,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE) ** 1.4
        out = ease_out(clamp01((u - 0.1) / 0.2))
        squeeze = 1.0 + 0.22 * clamp01(1.0 - u / 0.1) if u >= 0.0 else 1.0
        x, y = mix((-64, CHEST + 26), (8, CHEST - 2), head)
        if u >= 0.0:
            wave = ease_out(clamp01(u / 0.2))
            for k in range(2):
                oval(frame, 10, CHEST - 2, 8 + (26 + 9 * k) * wave, 12 + (22 + 8 * k) * wave, 5.0 * (1.0 - wave) + 0.5, 4 + 3 * k, MAIN, alpha * (1.0 - 0.3 * wave))
        fist(frame, x - 44 * out, y + 16 * out, 17.0 * squeeze, -0.35, alpha * (1.0 - clamp01((u - 0.26) / 0.1)), 1.6)
        if 0.04 <= u < 0.16:
            bubble(frame, 6, CHEST - 2, 9.0 + 8.0 * ease_out((u - 0.04) / 0.12), alpha, 0.35, 0.14 * math.sin(u * 70.0))
        elif u >= 0.16:
            burst_bubble(frame, 6, CHEST - 2, 18.0, u - 0.16, alpha)
        pop(frame, 10, CHEST - 2, u, 15, 26.0)
        pop(frame, 6, CHEST - 2, self.after(0.16), 11, 22.0)

    @staticmethod
    def particles():
        return join(spray(2602, 16, 10, 54, (60, 170), (20, 150), PunchHit.BITE, side=40, steps=(5, 6, 7), size=(1, 2)), spray(2603, 16, 6, 54, (50, 130), (20, 120), PunchHit.BITE + 0.16, steps=(6, 7)))


class KickHit(Base):
    """Casuario: un calcio frontale: le tre unghie gli si stampano sul petto, e i tre solchi restano aperti verso il basso."""

    PREVIEW = "earth"
    BITE = 0.07
    SECONDS = 0.56

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE) ** 1.5
        out = ease_out(clamp01((u - 0.12) / 0.2))
        if u >= 0.0:
            rake, close = ease_out(clamp01((u - 0.02) / 0.12)), clamp01((u - 0.2) / 0.16)
            for k in (-1, 0, 1):
                gash(frame, 10 + 3 * abs(k), CHEST - 14 + 15 * k, -12, CHEST + 20 + 13 * k, 6.5, -5.0, rake, close, alpha)
            wave = ease_out(clamp01(u / 0.2))
            for k in range(7):
                a = -0.9 + 1.8 * k / 6
                size = 4.6 * (1.0 - wave)
                if size > 0.8:
                    stone(frame, 12 + math.cos(a) * 36 * wave, CHEST + math.sin(a) * 42 * wave, size, self.t * 18 + k, alpha, k)
        x, y = mix((-70, CHEST + 20), (-4, CHEST), head)
        foot(frame, x - 46 * out, y + 22 * out, 20.0, -0.14 - 0.3 * (1.0 - head) + 0.5 * out, alpha * (1.0 - clamp01((u - 0.26) / 0.1)))
        pop(frame, 14, CHEST, u, 14, 24.0)

    @staticmethod
    def particles():
        return spray(2604, 24, 10, 52, (50, 160), (20, 170), KickHit.BITE, side=50, kind=GRIT, steps=(3, 4, 5), size=(1, 2))


class SpinesHit(Base):
    """Diavolo spinoso: tre spine da tre parti, una dopo l'altra, che gli si incrociano nel petto e restano li' come i pali di una tenda."""

    PREVIEW = "nature"
    BITE = 0.06
    SECONDS = 0.64
    BEATS = (0.06, 0.12)

    SPOTS = ((6, -8, 0.55, 1), (9, 9, -0.5, -1), (14, 0, 0.0, 1))

    def draw(self, frame):
        alpha = self.shown()
        for k, (x, y, turn, side) in enumerate(self.SPOTS):
            clock = self.t - 0.06 * k
            if clock <= 0.0:
                continue
            head = clamp01(clock / self.BITE) ** 1.3
            u = clock - self.BITE
            shake = 0.13 * math.exp(-max(u, 0.0) * 8.0) * math.sin(max(u, 0.0) * 70.0)
            far = 62.0 * (1.0 - head)
            thorn(frame, x - math.cos(turn) * far, CHEST + y - math.sin(turn) * far, turn + shake, 54.0, 15.0, alpha, 0.1, side)
            if u >= 0.0:
                wave = ease_out(clamp01(u / 0.18))
                if wave < 1.0:
                    oval(frame, x, CHEST + y, 3 + 9 * wave, 4 + 15 * wave, 3.4 * (1.0 - wave), 6, MAIN, alpha)
                pop(frame, x, CHEST + y, u, 11, 18.0, 0.1)

    @staticmethod
    def particles():
        return join(*[spray(2610 + k, 9, x, 52 - y, (40, 140), (0, 130), SpinesHit.BITE + 0.06 * k, steps=(5, 6, 7), size=(1, 2)) for k, (x, y, _t, _s) in enumerate(SpinesHit.SPOTS)])


class KidHit(Base):
    """Cactus: il figlio gli arriva addosso a cannonata, si schiaccia, e poi si attacca: trema e stringe gli occhi mentre pizzica."""

    PREVIEW = "nature"
    BITE = 0.09
    SECONDS = 0.66
    BEATS = (0.16, 0.28)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE)
        x, y = mix((-66, CHEST + 2), (2, CHEST), head)
        y -= 16 * math.sin(head * math.pi)
        squash = -0.3 * math.exp(-u * 12.0) * math.cos(u * 42.0) if u >= 0.0 else 0.12
        nip = max((clamp01(1.0 - abs(u - late - 0.03) / 0.05) for late in self.BEATS), default=0.0) if u >= 0.0 else 0.0
        if u >= 0.0:
            wave = ease_out(clamp01(u / 0.2))
            if wave < 1.0:
                oval(frame, x + 4, y, 16 + 24 * wave, 18 + 22 * wave, 5.0 * (1.0 - wave), 5, MAIN, alpha)
        for late in self.BEATS:
            v = ease_out(clamp01((u - late) / 0.16))
            if u >= late and v < 1.0:
                for k in range(8):
                    a = math.tau * k / 8 + 0.2
                    near, far = 24 + 13 * v, 24 + 24 * v
                    frame.tri(x + math.cos(a) * near - math.sin(a) * 2.6 * (1 - v), y + math.sin(a) * near + math.cos(a) * 2.6 * (1 - v), x + math.cos(a) * near + math.sin(a) * 2.6 * (1 - v), y + math.sin(a) * near - math.cos(a) * 2.6 * (1 - v), x + math.cos(a) * far, y + math.sin(a) * far, 7, MAIN, alpha)
        turn = (head - 1.0) * 9.0 if u < 0.0 else 0.1 * math.sin(u * 60.0) * nip
        kid(frame, x, y, 17.0, turn, alpha, 1.0 + 0.4 * nip, squash, 1.0 if nip > 0.3 or -0.02 < u < 0.1 else 0.0)
        pop(frame, x + 12, y, u, 13, 24.0)

    @staticmethod
    def particles():
        return join(*[spray(2620 + k, 10, 4, 52, (40, 130), (10, 130), KidHit.BITE + late, steps=(5, 6, 7), size=(1, 2)) for k, late in enumerate((0.0,) + KidHit.BEATS)])


class WingHit(Base):
    """Calamaro volante: gli passa attraverso come una falce: la sagoma entra da una parte ed esce dall'altra, e il taglio si apre dopo."""

    PREVIEW = "air"
    BITE = 0.07
    SECONDS = 0.54

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        run = clamp01(self.t / 0.15)
        x, y = mix((-68, CHEST + 20), (72, CHEST - 22), run)
        if u >= 0.0:
            head, tail = ease_out(clamp01(u / 0.09)), clamp01((u - 0.14) / 0.2)
            gash(frame, -42, CHEST + 15, 40, CHEST - 15, 13.0, -5.0, head, tail, alpha, ((1.0, 1), (0.74, 3), (0.46, 5), (0.2, 7)))
            for way in (-1, 1):
                head = ease_out(clamp01((u - 0.03) / 0.1))
                gash(frame, -30, CHEST + 11 + way * 17, 34, CHEST - 13 + way * 17, 4.6, -3.0, head, clamp01((u - 0.1) / 0.16), alpha)
        if run < 1.0:
            manta(frame, x, y, 25.0, alpha * (1.0 - clamp01((run - 0.8) / 0.2)), 0.5)
        pop(frame, 2, CHEST, u, 13, 24.0)

    @staticmethod
    def particles():
        return spray(2605, 22, 4, 52, (50, 150), (0, 130), WingHit.BITE, side=90, steps=(5, 6, 7), size=(1, 2))


class WireHit(Base):
    """Rana pescatrice: l'esca gli si appoggia addosso piano, il filo si tende, e la scarica arriva tutta insieme: due volte."""

    PREVIEW = "lightning"
    BITE = 0.13
    SECONDS = 0.6
    BEATS = (0.13,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        v = ease_out(clamp01(self.t / 0.1))
        x, y = mix((-58, CHEST + 26), (-2, CHEST), v)
        on = max(clamp01(1.0 - u / 0.11), clamp01(1.0 - (u - 0.13) / 0.12) if u >= 0.13 else 0.0) if u >= 0.0 else 0.0
        # Il filo, verso la squadra.
        if on > 0.0:
            current(frame, (-72, CHEST + 20), (x - 6, y), self.t, 3, 6.0, 7, 1.5, alpha, 1)
        else:
            capsule(frame, -72, CHEST + 20, x - 6, y, 1.4, 1, MAIN, alpha)
            capsule(frame, -72, CHEST + 20, x - 6, y, 0.6, 4, MAIN, alpha)
        if on > 0.0:
            for k in range(6):
                a = math.tau * k / 6 + (0.25 if u < 0.13 else 0.75)
                far = 26 + 18 * (1.0 - on) + (7 if k % 2 else 0)
                current(frame, (x + math.cos(a) * 11, y + math.sin(a) * 11), (x + math.cos(a) * far, y + math.sin(a) * far), self.t, 11 + k, 5.0, 4, 1.7 * on + 0.4, alpha, 1)
        bulb(frame, x, y, 10.0 + 3.5 * on, alpha, on)
        frame.glow(x, y, 40.0, 0.5 * on * alpha)

    @staticmethod
    def particles():
        return join(spray(2606, 14, -2, 52, (60, 170), (-40, 130), WireHit.BITE, steps=(6, 7)), spray(2607, 14, -2, 52, (60, 170), (-40, 130), WireHit.BITE + 0.13, steps=(6, 7)))


class LickHit(Base):
    """Chitone: una leccata di ferro dal basso in alto, e dove e' passata restano i graffi di una lima, con la limatura che cade."""

    PREVIEW = "metal"
    BITE = 0.1
    SECONDS = 0.62

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        sweep = ease_out(clamp01(self.t / 0.17))
        gone = clamp01((u - 0.1) / 0.16)
        rub = clamp01((sweep - 0.25) / 0.75)
        rasps(frame, 4, CHEST + 2, -1.12, 62.0, 7.5, 5, rub, alpha, 1.7, 5.0)
        tip = (-8 + 22 * sweep, CHEST + 34 - 66 * sweep)
        root = (-76, CHEST + 24)
        points = []
        for k in range(15):
            w = k / 14
            px, py = mix(root, tip, w)
            points.append((px - 58 * gone * w, py + 15 * math.sin(w * math.pi) * (1.0 - 1.5 * sweep) + 3.0 * math.sin(w * 7 + self.t * 30)))
        if gone < 1.0:
            tongue(frame, points[::-1], 9.0 * (1.0 - 0.3 * gone), alpha * (1.0 - clamp01((gone - 0.7) / 0.3)), 6.5, 0.45)
        pop(frame, 8, CHEST, u, 13, 22.0)

    @staticmethod
    def particles():
        return join(spray(2608, 20, 4, 58, (40, 130), (20, 170), LickHit.BITE, side=30, steps=(6, 7)), spray(2609, 12, 4, 46, (20, 80), (0, 60), LickHit.BITE + 0.1, steps=(5, 6)))


class PrickHit(Base):
    """Vespa: un affondo di pungiglione fino in fondo, un giro di vite, e fuori: resta il foro, col bordo di metallo accartocciato."""

    PREVIEW = "metal"
    BITE = 0.06
    SECONDS = 0.58
    BEATS = (0.1,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE) ** 1.5
        out = ease_out(clamp01((u - 0.16) / 0.14))
        dig = math.sin(clamp01((u - 0.08) / 0.08) * math.pi) * 5.0 if u > 0.08 else 0.0
        turn = 0.24
        x, y = mix((-62, CHEST - 16), (10, CHEST + 2), head)
        if u >= 0.0:
            # Il foro: petali di lamiera piegati in fuori, attorno al buio.
            open_ = ease_out(clamp01(u / 0.14))
            for k in range(9):
                a = math.tau * k / 9 + 0.15
                near, far = 6.5 * open_, (15 + (5 if k % 2 else 0)) * open_
                c, s = math.cos(a), math.sin(a)
                for grow, step in ((1.3, 0), (0.0, 4 + (k % 3))):
                    frame.tri(8 + c * near - s * (3.6 + grow), CHEST + 2 + s * near + c * (3.6 + grow), 8 + c * near + s * (3.6 + grow), CHEST + 2 + s * near - c * (3.6 + grow), 8 + c * (far + grow), CHEST + 2 + s * (far + grow), step, MAIN, alpha)
            frame.disc(8, CHEST + 2, 8.0 * open_, 0, MAIN, alpha)
            for late in (0.0,) + self.BEATS:
                wave = ease_out(clamp01((u - late) / 0.2))
                if u >= late and wave < 1.0:
                    oval(frame, 8, CHEST + 2, 10 + 30 * wave, 12 + 28 * wave, 4.4 * (1.0 - wave), 7, MAIN, alpha)
        sting(frame, x + dig - 60 * out * math.cos(turn), y - 60 * out * math.sin(turn), turn, 66.0, 7.4, alpha * (1.0 - clamp01((u - 0.24) / 0.08)), 0.0)
        pop(frame, 10, CHEST + 2, u, 14, 24.0)

    @staticmethod
    def particles():
        return join(spray(2640, 14, 10, 50, (50, 150), (10, 140), PrickHit.BITE, side=50, steps=(6, 7)), spray(2641, 14, 10, 50, (50, 150), (10, 140), PrickHit.BITE + 0.1, side=-40, steps=(6, 7)))


# ---------------------------------------------------------------------------
# I raggi (Susinferno)
# ---------------------------------------------------------------------------

class HeadersHit(Parade):
    """Grillo: testate a raffica, una dopo l'altra, ognuna col suo botto."""

    PREVIEW = "fire"
    COUNT = 3
    SPEED = 240.0
    TALL = 15.0

    def one(self, frame, x, size, k):
        sunburst(frame, x + size * 0.2, CHEST, size * 1.35, 9, self.t * 3.0 + k)
        helm(frame, x + size * 0.5, CHEST, size, 0.1 * math.sin(self.t * 20 + k))


class FistsHit(Parade):
    """Canocchia: una raffica di pugni, destro e sinistro."""

    PREVIEW = "water"
    COUNT = 5
    SPEED = 320.0
    TALL = 13.0

    def one(self, frame, x, size, k):
        fist(frame, x + size * 0.6, CHEST + (-1 if k % 2 else 1) * size * 0.72, size, 0.0, 1.0, 1.1)


class LandslideHit(Parade):
    """Casuario: una frana in orizzontale: sassi grossi e piccoli che rotolano uno sull'altro."""

    PREVIEW = "earth"
    COUNT = 7
    SPEED = 200.0
    TALL = 14.0

    def road(self, frame, inside, left):
        half = (12.0 + 3.0 * np.sin(frame.px / 5.0 - self.t * 34.0)) * left * self.tail(frame)
        high = np.abs(frame.py - CHEST)
        frame.fill(inside & (high <= half), 1)
        frame.fill(inside & (high <= half * 0.6), 2)

    def one(self, frame, x, size, k):
        small = (1.0, 0.62, 0.84)[k % 3]
        stone(frame, x, CHEST + (0, -9, 8)[k % 3] * size / self.TALL, size * small, self.t * 15.0 + k, 1.0, k)


class SpineRowHit(Parade):
    """Diavolo spinoso: una fila di spine lunghe, da sopra e da sotto, che gli si pianta addosso senza smettere."""

    PREVIEW = "nature"
    COUNT = 6
    SPEED = 300.0
    TALL = 34.0

    def road(self, frame, inside, left):
        pass

    def one(self, frame, x, size, k):
        way = -1 if k % 2 else 1
        thorn(frame, x + 10, CHEST + way * 3.0 * size / self.TALL, -way * 0.16, size, size * 0.3, 1.0, 0.12, way)


class ProcessionHit(Parade):
    """Cactus: tutta la figliolanza in processione, che gli rotola addosso uno sull'altro."""

    PREVIEW = "nature"
    COUNT = 4
    SPEED = 190.0
    TALL = 13.0

    def one(self, frame, x, size, k):
        kid(frame, x, CHEST - abs(math.sin(self.t * 16.0 + k * 1.4)) * 5.0 * size / self.TALL, size, self.t * 14.0 + k)


class FlockHit(Parade):
    """Calamaro volante: lo stormo intero, falci d'aria una dietro l'altra che gli passano addosso."""

    PREVIEW = "air"
    COUNT = 4
    SPEED = 330.0
    TALL = 20.0

    def road(self, frame, inside, left):
        pass

    def one(self, frame, x, size, k):
        manta(frame, x, CHEST + (0, -7, 6)[k % 3] * size / self.TALL, size, 1.0, math.sin(self.t * 24.0 + k))


class HighLineHit(BaseBeam):
    """Rana pescatrice: il filo teso fino al petto: la corrente non smette, e le lampadine corrono in avanti."""

    PREVIEW = "lightning"

    def draw(self, frame):
        inside, left = self.lit(frame)
        if left > 0.05:
            reach = self.FROM + (self.TO - self.FROM) * clamp01(self.t / self.BITE)
            for seed, thick in ((3, 2.4), (4, 1.5)):
                current(frame, (self.FROM, CHEST), (reach, CHEST), self.t, seed, 9.0, 11, thick * left, 1.0, 3)
        span = self.TO - self.FROM
        for k in range(3):
            x = self.FROM + (k * span / 3 + self.t * 230.0) % span
            size = 8.0 * clamp01((x - self.FROM) / 46.0) * left
            if self.t > self.BITE and size > 1.5:
                bulb(frame, x, CHEST, size, 1.0, math.sin(self.t * 30 + k))
        self.tip(frame)


class SawTongueHit(BaseBeam):
    """Chitone: la lingua tesa come il nastro di una sega: i denti di ferro corrono e gli limano il petto."""

    PREVIEW = "metal"

    def draw(self, frame):
        inside, left = self.lit(frame)
        tail = self.tail(frame) * left
        high = np.abs(frame.py - CHEST)
        head = self.FROM + (self.TO - self.FROM) * clamp01(self.t / self.BITE)
        for half, step in ((8.6, 0), (7.0, 2), (2.2, 3)):
            frame.fill(inside & (high <= half * tail), step, WARM)
        for k in range(10):
            x = self.FROM + (k * 8.0 + self.t * 240.0) % 80.0
            grown = clamp01((x - self.FROM) / 46.0) * left
            if x > head or grown < 0.15:
                continue
            for way in (-1, 1):
                for grow, step in ((1.2, 0), (0.0, 5)):
                    frame.tri(x + 3.4 + grow, CHEST + way * (2.6 - grow) * grown, x + 3.4 + grow, CHEST + way * (12.5 * grown + grow), x - 4.0 - grow * 1.4, CHEST + way * (9.0 * grown + grow), step, MAIN)
                frame.tri(x + 2.4, CHEST + way * 5.0 * grown, x + 2.4, CHEST + way * 11.0 * grown, x - 1.0, CHEST + way * 9.0 * grown, 7, MAIN)
        self.tip(frame)


class SwarmHit(Parade):
    """Vespa: lo sciame intero, pungiglione in avanti, su tre quote."""

    PREVIEW = "metal"
    COUNT = 7
    SPEED = 360.0
    TALL = 36.0

    def road(self, frame, inside, left):
        pass

    def one(self, frame, x, size, k):
        y = (0, -11, 10)[k % 3] * size / self.TALL
        sting(frame, x + 12, CHEST + y, -0.016 * y, size, size * 0.115, 1.0, 0.0, 3)


GIRO_C_HITS = {
    "grillo": (("base_header_hit", HeaderHit, "PUSH"), ("base_headers_hit", HeadersHit)),
    "canocchia": (("base_punch_hit", PunchHit, "PUSH"), ("base_fists_hit", FistsHit)),
    "casuario": (("base_kick_hit", KickHit, "PUSH"), ("base_landslide_hit", LandslideHit)),
    "diavolo": (("base_spines_hit", SpinesHit, "TWIST"), ("base_spine_row_hit", SpineRowHit)),
    "cactus": (("base_kid_hit", KidHit, "TWIST"), ("base_procession_hit", ProcessionHit)),
    "calamaro": (("base_wing_hit", WingHit, "TWIST"), ("base_flock_hit", FlockHit)),
    "rana_pescatrice": (("base_wire_hit", WireHit, "SHOCK"), ("base_high_line_hit", HighLineHit)),
    "chitone": (("base_lick_hit", LickHit, "TRIP"), ("base_saw_tongue_hit", SawTongueHit)),
    "vespa": (("base_prick_hit", PrickHit, "PUSH"), ("base_swarm_hit", SwarmHit)),
}
