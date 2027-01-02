"""L'attacco base nel duello di planaria, fregata, ragno palombaro, megattera, granchio, ratto
canguro, serpente, geco e stella canestro: il colpo addosso al boss e il raggio di Susinferno, con le
regole di vfx_duel_base.py, che li unisce agli altri.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, clamp01, gash, join, oval, pop, spray
from vfx_duel_base_parts import Base, BaseBeam, Parade
from vfx_duel_far import mix
from vfx_fruits_giro_d import sandball, web
from vfx_group_eleven import breaker, breeze, bucket, cloud, grains, pearl, sole
from vfx_group_ten import flesh, frigate, worm
from vfx_group_twelve import arm, charge, maw, nip, palm, spiral
from vfx_lines import capsule


class NudgeHit(Base):
    """Planaria: gli da' una musata, si schiaccia come gomma, e all'impatto diventa due: la seconda testa spunta e ne da' un'altra."""

    PREVIEW = "corruption"
    BITE = 0.08
    SECONDS = 0.62
    BEATS = (0.14,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        for n, (late, y0, lean) in enumerate(((0.14, 17.0, 0.3), (0.0, -6.0, -0.06))):
            clock = self.t - late
            if clock <= 0.0:
                continue
            head = ease_out(clamp01(clock / self.BITE)) if n else ease_out(clamp01(clock / 0.07))
            hit = clock - self.BITE
            squash = -0.34 * math.exp(-max(hit, 0.0) * 13.0) * math.cos(max(hit, 0.0) * 44.0) if hit >= 0.0 else 0.14
            back = 9.0 * math.sin(clamp01(hit / 0.16) * math.pi) if hit > 0.0 else 0.0
            x, y = mix((-64, CHEST + 20 + y0), (-9 + 4 * (1 - n), CHEST + y0), head)
            root = (-82, CHEST + 20)
            neck = []
            for k in range(11):
                v = k / 10
                px, py = mix((x - back - 6, y + 2), root, v)
                neck.append((px, py + 8.0 * math.sin(v * math.pi) * (1 if n else -1) + 2.5 * math.sin(v * 6.0 - self.t * 26.0)))
            flesh(frame, neck, 7.6, alpha, self.t * 2.0)
            worm(frame, x - back, y, 15.0, lean, 0.9 if 0.0 <= hit < 0.1 else 0.2, alpha, squash)
            pop(frame, x + 13, y, hit, 12, 22.0)
            if hit >= 0.0:
                wave = ease_out(clamp01(hit / 0.2))
                if wave < 1.0:
                    oval(frame, x + 12, y, 5 + 15 * wave, 9 + 22 * wave, 5.0 * (1.0 - wave), 6, MAIN, alpha)

    @staticmethod
    def particles():
        return join(spray(2701, 13, 4, 58, (40, 130), (0, 130), NudgeHit.BITE, steps=(4, 5, 7), size=(1, 2)), spray(2702, 13, 6, 36, (40, 130), (0, 130), NudgeHit.BITE + 0.14, steps=(4, 5, 7), size=(1, 2)))


class SwoopHit(Base):
    """Fregata: taglia giu' in picchiata da una spalla all'altra, e la beccata lascia un solco di brace che resta acceso."""

    PREVIEW = "fire"
    BITE = 0.1
    SECONDS = 0.58

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        run = clamp01(self.t / 0.2)
        # Una U: scende, lo prende, risale dall'altra parte.
        x = -70.0 + 144.0 * run
        y = CHEST - 42.0 + 46.0 * math.sin(run * math.pi)
        if u >= 0.0:
            head, tail = ease_out(clamp01(u / 0.08)), clamp01((u - 0.18) / 0.2)
            for shift, wide in ((0.0, 11.0), (15.0, 5.0)):
                gash(frame, -30, CHEST - 15 + shift, 31, CHEST - 9 + shift, wide, 7.0, head, tail, alpha, ((1.0, 1), (0.76, 3), (0.5, 5), (0.22, 7)))
            for k in range(6):
                v = k / 5
                lick = 11.0 * (1.0 - clamp01((u - 0.05) / 0.3)) * (0.7 + 0.3 * math.sin(self.t * 50 + k * 2))
                fx, fy = -24 + 48 * v, CHEST - 13 + 24 * v * (1 - v)
                if lick > 1.0:
                    frame.tri(fx - 3, fy, fx + 3, fy, fx + 2, fy - lick, 4, MAIN, alpha)
                    frame.tri(fx - 1.6, fy, fx + 1.6, fy, fx + 1, fy - lick * 0.6, 6, MAIN, alpha)
        if run < 1.0:
            dive = math.atan2(46.0 * math.pi * math.cos(run * math.pi), 144.0)
            frigate(frame, x, y, 46.0, 0.9 if run < 0.5 else -0.6, alpha * (1.0 - clamp01((run - 0.84) / 0.16)), dive)
        pop(frame, 4, CHEST - 4, u, 14, 26.0)

    @staticmethod
    def particles():
        return spray(2703, 24, 4, 56, (50, 160), (10, 160), SwoopHit.BITE, side=70, steps=(4, 5, 6, 7), size=(1, 2))


class NetHit(Base):
    """Ragno palombaro: il retino gli cade addosso aperto, lo copre, e il filo lo tira verso la squadra, strizzandolo."""

    PREVIEW = "water"
    BITE = 0.13
    SECONDS = 0.66

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        v = ease_out(clamp01(self.t / self.BITE))
        x, y = mix((-54, CHEST - 26), (4, CHEST), v)
        pull = ease_out(clamp01((u - 0.05) / 0.14)) if u > 0.05 else 0.0
        again = 0.16 * math.sin(clamp01((u - 0.2) / 0.16) * math.pi) if u > 0.2 else 0.0
        wide = 1.0 - 0.3 * pull - again
        open_ = 0.45 + 0.55 * v
        x -= 7.0 * pull + 10 * again
        web(frame, x, y, 30.0 * open_ * wide, 37.0 * open_ * (1.0 - 0.14 * pull), 12.0 * (1.0 - v) + 16.0 * pull, alpha, 4, 10, 0.31)
        if u > 0.0:
            # Il filo, teso fino alla squadra.
            hum = 2.0 * math.exp(-u * 9.0) * math.sin(u * 90.0)
            knot = (x - 12.0 * 0.0 - 16.0 * pull, y)
            capsule(frame, *knot, -74, CHEST + 16 + hum, 2.2, 1, MAIN, alpha)
            capsule(frame, *knot, -74, CHEST + 16 + hum, 1.1, 7, MAIN, alpha)
            frame.disc(*knot, 3.6, 1, MAIN, alpha)
            frame.disc(*knot, 2.4, 7, MAIN, alpha)
        for k in range(3):
            pop(frame, x + (k - 1) * 16, y + (k % 2) * 18 - 9, u, 8, 16.0)

    @staticmethod
    def particles():
        return join(spray(2704, 20, 2, 52, (30, 120), (10, 130), NetHit.BITE, side=-30, steps=(5, 6, 7), size=(1, 2)), spray(2705, 10, -8, 52, (30, 90), (0, 80), NetHit.BITE + 0.2, side=-50, steps=(6, 7)))


class FinHit(Base):
    """Megattera: la pinnata alza un'onda alta quanto il petto: corre, si arriccia, gli si rompe addosso e ricade in schiuma."""

    PREVIEW = "water"
    BITE = 0.14
    SECONDS = 0.72
    FADE = 0.2

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        run = ease_out(clamp01(self.t / self.BITE))
        fall = clamp01((u - 0.06) / 0.34)
        tall = (22.0 + 46.0 * run) * (1.0 - fall ** 1.5)
        x = -52.0 + 56.0 * run + 18.0 * fall
        if tall > 6.0:
            breaker(frame, x, tall, 1, self.t, alpha, 74.0, 5.0, 0.6 + 0.4 * run)
        if u >= 0.0:
            # Gli spruzzi: ventagli d'acqua sopra la cresta, e la schiuma che cola.
            wave = ease_out(clamp01(u / 0.24))
            for k in range(7):
                a = -2.5 + 2.1 * k / 6
                far = (16 + 26 * wave) * (1.0 if k % 2 else 0.76)
                size = 5.4 * (1.0 - clamp01((u - 0.05) / 0.28))
                px, py = 8 + math.cos(a) * far, CHEST - 4 + math.sin(a) * far + 26 * clamp01((u - 0.08) / 0.34) ** 2
                if size > 0.8:
                    bx, by = 8 + math.cos(a) * far * 0.45, CHEST - 4 + math.sin(a) * far * 0.45
                    capsule(frame, bx, by, px, py, size * 0.55, 3, MAIN, alpha)
                    frame.disc(px, py, size + 1.0, 2, MAIN, alpha)
                    frame.disc(px, py, size, 5, MAIN, alpha)
                    frame.disc(px - size * 0.2, py - size * 0.2, size * 0.5, 7, MAIN, alpha)
        pop(frame, 9, CHEST - 2, u, 14, 26.0)

    @staticmethod
    def particles():
        return spray(2706, 34, 8, 60, (40, 160), (40, 190), FinHit.BITE, side=40, steps=(5, 6, 7), size=(1, 2))


class PelletHit(Base):
    """Granchio: la pallina gli cade addosso dall'alto e si spiaccica: la sabbia schizza a stella, e una torre di castello gli resta in testa al colpo, prima di franare."""

    PREVIEW = "earth"
    BITE = 0.13
    SECONDS = 0.66

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        if u < 0.0:
            v = clamp01(self.t / self.BITE)
            x, y = mix((-62, CHEST + 4), (4, CHEST - 4), v)
            sandball(frame, x, y - 40.0 * math.sin(v * math.pi), 13.0, self.t * 22.0, alpha)
            return
        wave = ease_out(clamp01(u / 0.14))
        gone = clamp01((u - 0.2) / 0.3)
        balls = [(4, CHEST - 2, 17.0 * (1.0 - 0.6 * gone))]
        for k in range(10):
            a = math.tau * k / 10 + 0.2
            far = (15 + 22 * wave) * (1.0 if k % 2 else 0.72)
            balls.append((4 + math.cos(a) * far, CHEST - 2 + math.sin(a) * far + 22 * gone ** 2, (8.5 if k % 2 else 10.0) * (1.0 - gone)))
            balls.append((4 + math.cos(a) * far * 0.55, CHEST - 2 + math.sin(a) * far * 0.55 + 12 * gone ** 2, 9.0 * (1.0 - gone)))
        grains(frame, cloud(frame, balls), 4, alpha)
        rise = ease_out(clamp01((u - 0.02) / 0.1))
        slump = clamp01((u - 0.26) / 0.2)
        if slump < 1.0:
            bucket(frame, 4, CHEST - 2 + 9 * slump, 16.0 * (0.5 + 0.5 * rise), 0.4 * slump, alpha * (1.0 - slump), 1)
        pop(frame, 4, CHEST - 4, u, 13, 24.0)

    @staticmethod
    def particles():
        return spray(2707, 32, 4, 56, (40, 150), (30, 170), PelletHit.BITE, kind=GRIT, steps=(3, 4, 5, 6), size=(1, 2))


class StompHit(Base):
    """Ratto canguro: due pedate volanti, una e poi l'altra, e gli resta stampata la pianta lunghissima."""

    PREVIEW = "earth"
    BITE = 0.05
    SECONDS = 0.56
    BEATS = (0.12,)

    SPOTS = ((-9, 6, -1.15, 0.0), (12, -7, -0.85, 0.12))

    def draw(self, frame):
        alpha = self.shown()
        for k, (x, y, turn, late) in enumerate(self.SPOTS):
            clock = self.t - late
            if clock <= 0.0:
                continue
            head = clamp01(clock / self.BITE) ** 1.5
            u = clock - self.BITE
            stamp = 1.0 + 0.7 * (1.0 - head) + 0.14 * math.exp(-max(u, 0.0) * 16.0) * math.cos(max(u, 0.0) * 50.0)
            far = 44.0 * (1.0 - head)
            if u >= 0.0:
                wave = ease_out(clamp01(u / 0.2))
                for n in range(9):
                    a = math.tau * n / 9 + 0.3 * k
                    near, tip = 19 + 12 * wave, 19 + 26 * wave
                    half = 3.6 * (1.0 - wave)
                    c, s = math.cos(a), math.sin(a)
                    if half > 0.4:
                        frame.tri(x + c * near - s * half, CHEST + y + s * near * 1.1 + c * half, x + c * near + s * half, CHEST + y + s * near * 1.1 - c * half, x + c * tip, CHEST + y + s * tip * 1.1, 5, MAIN, alpha)
            sole(frame, x - far, CHEST + y + far * 0.5, turn + 0.5 * (1.0 - head), 54.0 * stamp, alpha, 1 if 0.0 <= u < 0.08 else 0)
            pop(frame, x, CHEST + y, u, 13, 24.0)

    @staticmethod
    def particles():
        return join(*[spray(2710 + k, 14, x, 52 - y, (40, 140), (10, 150), StompHit.BITE + late, side=30, kind=GRIT, steps=(3, 4, 5), size=(1, 2)) for k, (x, y, _t, late) in enumerate(StompHit.SPOTS)])


class CoilHit(Base):
    """Serpente: un nastro di vento gli sale attorno a vite con la perla in punta; arrivato in cima la perla si accende e il nastro si stringe di colpo."""

    PREVIEW = "air"
    BITE = 0.17
    SECONDS = 0.68

    TURNS = 2.6

    def spot(self, v, tight):
        a = math.tau * self.TURNS * v + 2.6
        wide = (38.0 - 10.0 * v) * (1.0 - 0.3 * tight)
        return math.cos(a) * wide, CHEST + 27 - 54 * v + math.sin(a) * 7.0, math.sin(a)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE)
        tight = ease_out(clamp01(u / 0.1)) if u > 0.0 else 0.0
        tail = clamp01((u - 0.22) / 0.26)
        steps = 64
        for front in (False, True):
            run = []
            for k in range(steps + 1):
                v = k / steps
                there = tail <= v <= head
                x, y, depth = self.spot(v, tight)
                if there and (depth > 0.0) == front:
                    run.append((x, y))
                    continue
                if len(run) > 1:
                    breeze(frame, run, 6.4 if front else 3.0, alpha if front else alpha * 0.6)
                run = []
            if len(run) > 1:
                breeze(frame, run, 6.4 if front else 3.0, alpha if front else alpha * 0.6)
        x, y, _depth = self.spot(head, tight)
        lit = clamp01(1.0 - abs(u - 0.03) / 0.12) if u > -0.09 else 0.3
        if u >= 0.0:
            x, y = mix((x, y), (4, CHEST - 6), ease_out(clamp01(u / 0.08)))
            wave = ease_out(clamp01(u / 0.22))
            if wave < 1.0:
                oval(frame, x, y, 10 + 28 * wave, 10 + 28 * wave, 4.6 * (1.0 - wave), 7, MAIN, alpha)
        pearl(frame, x, y, 8.5 + 2.5 * lit, alpha, 0.5 + lit, self.t)
        pop(frame, x, y, u, 15, 26.0)

    @staticmethod
    def particles():
        return spray(2708, 24, 2, 58, (50, 150), (-20, 140), CoilHit.BITE, steps=(5, 6, 7), size=(1, 2))


class SlapHit(Base):
    """Geco: una manata di piatto, a dita larghe, che resta appiccicata; il segno nel palmo si accende e la carica gli salta dentro."""

    PREVIEW = "lightning"
    BITE = 0.06
    SECONDS = 0.6
    BEATS = (0.16,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE) ** 1.4
        off = ease_out(clamp01((u - 0.2) / 0.16)) if u > 0.2 else 0.0
        x, y = mix((-62, CHEST + 14), (4, CHEST), head)
        if u >= 0.0:
            wave = ease_out(clamp01(u / 0.18))
            for k in range(8):
                a = math.tau * k / 8 + 0.2
                near, far = 31 + 9 * wave, 31 + 20 * wave
                half = 3.4 * (1.0 - wave)
                if half > 0.3:
                    c, s = math.cos(a), math.sin(a)
                    frame.tri(x + c * near - s * half, y + s * near + c * half, x + c * near + s * half, y + s * near - c * half, x + c * far, y + s * far, 6, MAIN, alpha)
        flat = 1.0 + 0.2 * math.exp(-max(u, 0.0) * 18.0) if u >= 0.0 else 0.86
        if off < 1.0:
            palm(frame, x - 34 * off, y + 8 * off, 27.0 * flat, -1.1 + 0.5 * (1.0 - head), 1.0, 1, alpha * (1.0 - clamp01((off - 0.6) / 0.4)), 1 if 0.1 < u < 0.2 else 0, 1)
        late = self.after(0.16)
        if late >= 0.0:
            hop = ease_out(clamp01(late / 0.14))
            left = 1.0 - clamp01((late - 0.14) / 0.16)
            if left > 0.05:
                charge(frame, x, y, (13.0 + 9.0 * hop) * left, 1, 0.5 * hop, alpha)
        pop(frame, x, y, u, 14, 26.0)
        pop(frame, x, y, late, 15, 28.0)

    @staticmethod
    def particles():
        return join(spray(2709, 16, 6, 52, (50, 150), (0, 130), SlapHit.BITE, side=40, steps=(5, 6, 7)), spray(2720, 16, 4, 52, (60, 170), (-40, 130), SlapHit.BITE + 0.16, steps=(6, 7)))


class HugHit(Base):
    """Stella canestro: due braccia gli arrivano da sopra e da sotto, si arricciano attorno, e in punta si aprono le bocche: due morsi, uno dopo l'altro."""

    PREVIEW = "corruption"
    BITE = 0.1
    SECONDS = 0.68
    BEATS = (0.15,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        for n, (way, late) in enumerate(((1, 0.15), (-1, 0.0))):
            clock = self.t - late * 0.7
            if clock <= 0.0:
                continue
            head = ease_out(clamp01(clock / self.BITE))
            hit = self.t - self.BITE - late
            shut = clamp01(1.0 - abs(hit) / 0.05) if hit < 0.0 else 1.0
            chew = 0.5 * abs(math.sin(hit * 26.0)) if hit > 0.1 else 0.0
            goal = (6 - 8 * n, CHEST + way * 15)
            x, y = mix((-58, CHEST + way * 34), goal, head)
            bow = [(-80, CHEST + 20 + way * 10)]
            for k in range(1, 17):
                v = k / 16
                px, py = mix(bow[0], (x, y), v)
                bow.append((px, py + way * 26.0 * math.sin(v * math.pi) * (0.4 + 0.6 * head)))
            arm(frame, bow[::-1], 7.4, alpha, 7, 0.2)
            face = math.atan2(y - bow[-2][1], x - bow[-2][0]) * 0.6
            maw(frame, x, y, 15.5, face, max(1.0 - shut, 0.04) + chew, alpha)
            nip(frame, x + 13, y - way * 3, 15.0, hit, alpha)
            pop(frame, x + 14, y - way * 2, hit, 12, 22.0)

    @staticmethod
    def particles():
        return join(spray(2721, 13, 10, 66, (40, 130), (0, 130), HugHit.BITE, side=-20, steps=(4, 5, 7), size=(1, 2)), spray(2722, 13, 14, 38, (40, 130), (0, 130), HugHit.BITE + 0.15, side=-20, steps=(4, 5, 7), size=(1, 2)))


# ---------------------------------------------------------------------------
# I raggi (Susinferno)
# ---------------------------------------------------------------------------

class HeadsHit(Parade):
    """Planaria: un cordone di carne con le teste infilate, e ognuna arriva a mordere."""

    PREVIEW = "corruption"
    COUNT = 4
    SPEED = 180.0
    TALL = 13.0

    def road(self, frame, inside, left):
        reach = self.FROM + (self.TO - self.FROM) * clamp01(self.t / self.BITE)
        points = [(x, CHEST + 2.5 * math.sin(x / 8.0 + self.t * 20.0)) for x in np.linspace(self.FROM + 6, max(reach, self.FROM + 8), 18)]
        flesh(frame, points, 7.0 * left, 1.0, self.t * 2.0)

    def one(self, frame, x, size, k):
        worm(frame, x, CHEST, size, 0.0, 0.5 + 0.5 * math.sin(self.t * 22.0 + k * 1.7))


class SquadronHit(Parade):
    """Fregata: uno squadrone di fregatine di brace, una dopo l'altra, che passano e beccano."""

    PREVIEW = "fire"
    COUNT = 4
    SPEED = 260.0
    TALL = 31.0

    def road(self, frame, inside, left):
        pass

    def one(self, frame, x, size, k):
        frigate(frame, x, CHEST + (0, -10, 9)[k % 3] * size / self.TALL, size, math.sin(self.t * 26.0 + k * 1.6))


class TubeWebHit(BaseBeam):
    """Ragno palombaro: un tubo di rete teso fino al petto, coi nodi d'acqua che ci corrono dentro."""

    PREVIEW = "water"

    def draw(self, frame):
        inside, left = self.lit(frame)
        wide = 15.0 * self.tail(frame) * left
        high = frame.py - CHEST
        for half, step in ((2.3, 1), (1.0, 5)):
            for way in (-1, 1):
                u = np.mod((frame.px - self.t * 190.0) / 22.0, 1.0)
                middle = way * (np.abs(u - 0.5) * 4.0 - 1.0) * wide
                frame.fill(inside & (wide > 1.5) & (np.abs(high - middle) <= half * 1.35), step)
                frame.fill(inside & (wide > 1.5) & (np.abs(high - way * wide) <= half), step + (1 if step == 5 else 0))
        head = self.FROM + (self.TO - self.FROM) * clamp01(self.t / self.BITE)
        for k in range(9):
            x = self.FROM + (k * 11.0 + self.t * 190.0) % 88.0
            grown = clamp01((x - self.FROM) / 46.0) ** 0.6 * left
            if x > min(head, self.TO) or grown < 0.2:
                continue
            for y in ((-1, 1) if k % 2 == 0 else (0,)):
                frame.disc(x, CHEST + y * 15.0 * grown, 3.6 * grown + 0.6, 1)
                frame.disc(x, CHEST + y * 15.0 * grown, 2.5 * grown + 0.3, 7)
        self.tip(frame)


class TidesHit(Parade):
    """Megattera: onde in fila, una piu' alta dell'altra, che gli si rompono addosso senza lasciarlo respirare."""

    PREVIEW = "water"
    COUNT = 4
    SPEED = 190.0
    TALL = 34.0

    def road(self, frame, inside, left):
        high = frame.py - CHEST
        edge = 11.0 * self.tail(frame) * left
        frame.fill(inside & (high >= edge * 0.1) & (high <= edge), 1)
        frame.fill(inside & (high >= edge * 0.3) & (high <= edge * 0.8), 3)

    def one(self, frame, x, size, k):
        # L'onda di profilo sta a terra: qui la si porta all'altezza del petto.
        frame.py -= CHEST + 11.0
        breaker(frame, x, size, 1, self.t + k, 1.0, 34.0, 0.0, 1.0)
        frame.py += CHEST + 11.0


class CastleTrainHit(Parade):
    """Granchio: un trenino di castelli di sabbia, lanciati come carri armati su una strada che si sgrana."""

    PREVIEW = "earth"
    COUNT = 4
    SPEED = 200.0
    TALL = 14.0

    def road(self, frame, inside, left):
        high = frame.py - CHEST - 9.0
        edge = (6.0 + 1.6 * np.sin(frame.px / 4.0 - self.t * 50.0)) * self.tail(frame) * left
        frame.fill(inside & (np.abs(high) <= edge), 1)
        frame.fill(inside & (np.abs(high) <= edge * 0.66), 3)

    def one(self, frame, x, size, k):
        bucket(frame, x, CHEST - 2 - abs(math.sin(self.t * 20.0 + k * 1.3)) * 4.0 * size / self.TALL, size, 0.12 * math.sin(self.t * 24.0 + k))


class KicksHit(Parade):
    """Ratto canguro: una raffica di pedate lunghe, sopra e sotto."""

    PREVIEW = "earth"
    COUNT = 7
    SPEED = 330.0
    TALL = 40.0

    def road(self, frame, inside, left):
        pass

    def one(self, frame, x, size, k):
        sole(frame, x - size * 0.2, CHEST + (0, -13, 12)[k % 3] * size / self.TALL, (0.0, 0.16, -0.16)[k % 3], size)


class RosaryHit(BaseBeam):
    """Serpente: due nastri di vento avvitati, tesi fino al petto, e le perle che ci corrono in mezzo."""

    PREVIEW = "air"

    def draw(self, frame):
        inside, left = self.lit(frame)
        tail = self.tail(frame) * left
        high = frame.py - CHEST
        span = self.TO - self.FROM
        for front in (False, True):
            if front and self.t > self.BITE:
                for k in range(4):
                    x = self.FROM + (k * span / 4 + self.t * 210.0) % span
                    size = 7.6 * clamp01((x - self.FROM) / 46.0) * left
                    if size > 1.5:
                        pearl(frame, x, CHEST, size, 1.0, 0.25, self.t)
            for shift in (0.0, math.pi):
                turn = frame.px / 6.4 - self.t * 32.0 + shift
                middle = 13.5 * np.sin(turn) * tail
                near = (np.cos(turn) > 0.0) == front
                far = np.abs(high - middle)
                for half, step in ((4.6, 2), (3.2, 4 if front else 3), (1.3, 7 if front else 5)):
                    frame.fill(inside & near & (far <= half * tail), step)
        self.tip(frame)


class HighFivesHit(Parade):
    """Geco: una manata dietro l'altra, destra e sinistra, e fra una e l'altra le cariche."""

    PREVIEW = "lightning"
    COUNT = 5
    SPEED = 270.0
    TALL = 19.0

    def one(self, frame, x, size, k):
        if k % 2:
            charge(frame, x, CHEST + (9 if k % 4 == 1 else -9) * size / self.TALL, size * 0.56, 1 if k % 4 == 1 else -1, self.t * 6.0)
        else:
            palm(frame, x, CHEST + (-5 if k % 4 else 5) * size / self.TALL, size, 0.0, 1.0, 1 if k % 4 else -1, 1.0, 0, 1)


class MouthsHit(Parade):
    """Stella canestro: le sue bocche in fila, infilate sulle braccia intrecciate, che masticano a turno."""

    PREVIEW = "corruption"
    COUNT = 3
    SPEED = 190.0
    TALL = 15.0

    def road(self, frame, inside, left):
        tail = self.tail(frame) * left
        for shift in (0.0, math.pi):
            middle = 11.0 * np.sin(frame.px / 8.0 - self.t * 22.0 + shift) * tail
            far = np.abs(frame.py - CHEST - middle)
            for half, step in ((4.4, 0), (3.2, 3), (1.2, 5)):
                frame.fill(inside & (far <= half * tail), step)

    def one(self, frame, x, size, k):
        maw(frame, x, CHEST, size, 0.0, 0.5 + 0.5 * math.sin(self.t * 24.0 + k * 1.6), 1.0, False)


GIRO_D_HITS = {
    "planaria": (("base_nudge_hit", NudgeHit, "PUSH"), ("base_heads_hit", HeadsHit)),
    "fregata": (("base_swoop_hit", SwoopHit, "TWIST"), ("base_squadron_hit", SquadronHit)),
    "ragno": (("base_net_hit", NetHit, "PULL"), ("base_tube_web_hit", TubeWebHit)),
    "megattera": (("base_fin_hit", FinHit, "PUSH"), ("base_tides_hit", TidesHit)),
    "granchio": (("base_pellet_hit", PelletHit, "PRESS"), ("base_castle_train_hit", CastleTrainHit)),
    "ratto_canguro": (("base_stomp_hit", StompHit, "PRESS"), ("base_kicks_hit", KicksHit)),
    "serpente": (("base_coil_hit", CoilHit, "SQUEEZE"), ("base_rosary_hit", RosaryHit)),
    "geco": (("base_slap_hit", SlapHit, "SHOCK"), ("base_high_fives_hit", HighFivesHit)),
    "stella_canestro": (("base_hug_hit", HugHit, "SQUEEZE"), ("base_mouths_hit", MouthsHit)),
}
