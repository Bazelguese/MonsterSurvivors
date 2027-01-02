"""L'attacco base nel duello di cuculo, martin pescatore, istrice, lucciola, ghepardo, rana, gipeto e
bruco: il colpo addosso al boss e il raggio di Susinferno, con le regole di vfx_duel_base.py, che li
unisce agli altri.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, clamp01, gash, join, oval, pop, spray
from vfx_duel_base_parts import Base, BaseBeam, Parade
from vfx_duel_far import coil, mix
from vfx_fruits_giro_b import gape, lamp, lance, lily, paw, quill, spool
from vfx_group_seven import bone
from vfx_lines import capsule, star


class GapeHit(Base):
    """Cuculo: una bocca spalancata grande quanto il petto gli arriva addosso, si chiude di scatto, e tira come chi vuole da mangiare."""

    PREVIEW = "corruption"
    BITE = 0.12
    SECONDS = 0.58

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = ease_out(clamp01(self.t / 0.08))
        shut = clamp01((self.t - 0.06) / (self.BITE - 0.06)) ** 2
        beg = abs(math.sin(clamp01((u - 0.1) / 0.3) * math.pi * 2.0)) * 0.35 if u > 0.1 else 0.0
        x = -64.0 + 34.0 * head - 7.0 * math.sin(clamp01((u - 0.02) / 0.34) * math.pi)
        for way in (-1, 1):
            for k in range(2):
                frame.tri(x - 4, CHEST + way * 10 - 5, x - 4, CHEST + way * 10 + 5, x - 27 - 5 * k, CHEST + way * (16 + 9 * k), 1 + k * 2, MAIN, alpha)
        frame.disc(x - 2, CHEST, 17.0, 0, MAIN, alpha)
        frame.disc(x - 2, CHEST, 15.4, 2, MAIN, alpha)
        frame.disc(x - 5, CHEST - 4, 10.0, 3, MAIN, alpha)
        gape(frame, x, CHEST, 50.0 * head, max(1.0 - shut, 0.06) + beg, alpha)
        capsule(frame, x - 9, CHEST - 7, x - 3, CHEST - 9, 1.2, 7, MAIN, alpha)
        pop(frame, x + 44, CHEST, u, 15, 26.0)

    @staticmethod
    def particles():
        return spray(2501, 24, 4, 52, (40, 140), (0, 140), GapeHit.BITE, side=-50, steps=(4, 5, 7), size=(1, 2))


class LanceHit(Base):
    """Martin pescatore: cala in picchiata, gli entra nel petto di punta, e dal foro si apre una corona d'aria come uno specchio d'acqua bucato."""

    PREVIEW = "air"
    BITE = 0.07
    SECONDS = 0.52

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE) ** 1.5
        turn = 0.5
        out = ease_out(clamp01((u - 0.16) / 0.2))
        tip = mix((-58, CHEST - 42), (16, CHEST + 6), head)
        tip = (tip[0] - 26 * out, tip[1] - 14 * out)
        if u >= 0.0:
            wave = ease_out(clamp01(u / 0.28))
            for k in range(2):
                oval(frame, 4, CHEST + 2, 6 + (24 + 11 * k) * wave, 8 + (20 + 8 * k) * wave, 5.0 * (1.0 - wave) + 0.6, 5 + 2 * k, MAIN, alpha * (1.0 - 0.4 * wave))
            for k in range(10):
                a = math.tau * k / 10 + 0.1
                far = 12 + 32 * wave
                size = 3.4 * (1.0 - wave)
                frame.disc(4 + math.cos(a) * far, CHEST + 2 + math.sin(a) * far * 0.85, size, 7, MAIN, alpha)
        lance(frame, *tip, 68.0, 7.0, alpha * (1.0 - clamp01((u - 0.26) / 0.1)), turn)
        pop(frame, 6, CHEST + 2, u, 15, 26.0)

    @staticmethod
    def particles():
        return spray(2502, 22, 8, 52, (60, 190), (-20, 120), LanceHit.BITE, side=60, steps=(5, 6, 7))


class QuillsHit(Base):
    """Istrice: sei aculei gli si piantano addosso in fila, uno per attimo, e restano li' a tremare."""

    PREVIEW = "metal"
    BITE = 0.06
    SECONDS = 0.62
    BEATS = (0.06, 0.12)

    SPOTS = ((3, -2, 0.05), (-8, -19, 0.32), (-7, 15, -0.3), (12, -12, 0.2), (10, 10, -0.2), (-15, -1, 0.0))

    def draw(self, frame):
        alpha = self.shown()
        for k, (x, y, turn) in enumerate(self.SPOTS):
            clock = self.t - 0.024 * k
            if clock <= 0.0:
                continue
            head = clamp01(clock / self.BITE) ** 1.3
            u = clock - self.BITE
            shake = 0.16 * math.exp(-max(u, 0.0) * 9.0) * math.sin(max(u, 0.0) * 85.0)
            far = 66.0 * (1.0 - head)
            quill(frame, x + 9 - math.cos(turn) * far, CHEST + y - math.sin(turn) * far, turn + shake, 42.0, 3.0, alpha)
            if u >= 0.0:
                pop(frame, x + 9, CHEST + y, u, 9, 16.0, 0.1)
                wave = ease_out(clamp01(u / 0.16))
                if wave < 1.0:
                    oval(frame, x + 9, CHEST + y, 2 + 5 * wave, 3 + 10 * wave, 2.4 * (1.0 - wave), 6, MAIN, alpha)

    @staticmethod
    def particles():
        return join(*[spray(2510 + k, 6, x + 9, 52 - y, (40, 130), (-20, 110), QuillsHit.BITE + 0.024 * k, steps=(6, 7)) for k, (x, y, _t) in enumerate(QuillsHit.SPOTS)])


class LampHit(Base):
    """Lucciola: la lanternina gli si ferma davanti agli occhi del petto, trattiene il fiato al buio, e poi lampeggia forte, due volte."""

    PREVIEW = "lightning"
    BITE = 0.12
    SECONDS = 0.6
    BEATS = (0.16,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        v = ease_out(clamp01(self.t / 0.1))
        x, y = mix((-60, CHEST + 22), (-3, CHEST), v)
        first = clamp01(1.0 - u / 0.15) if u >= 0.0 else 0.0
        again = clamp01(1.0 - (u - 0.16) / 0.15) if u >= 0.16 else 0.0
        on = max(first, again)
        if on > 0.0:
            # Il lampo: raggi larghi a cuneo, che si stringono spegnendosi.
            age = 1.0 - on
            for k in range(8):
                a = math.tau * k / 8 + (0.0 if again <= 0.0 else 0.39)
                c, s = math.cos(a), math.sin(a)
                near, far = 14.0 + 12.0 * age, 30.0 + 16.0 * ease_out(age) + (8 if k % 2 == 0 else 0)
                for share, step in ((1.0, 3), (0.62, 5), (0.28, 7)):
                    half = 7.0 * on * share
                    frame.tri(x + c * near - s * half, y + s * near + c * half, x + c * near + s * half, y + s * near - c * half, x + c * far, y + s * far, step, MAIN, alpha)
        lamp(frame, x, y, 15.0 + 3.0 * on, 0.1 + 0.9 * on, math.sin(self.t * 60.0), alpha)
        frame.glow(x, y, 46.0, 0.6 * on)

    @staticmethod
    def particles():
        return join(spray(2503, 16, -3, 52, (60, 170), (-60, 120), LampHit.BITE, steps=(6, 7)), spray(2504, 14, -3, 52, (60, 170), (-60, 120), LampHit.BITE + 0.16, steps=(6, 7)))


class PawsHit(Base):
    """Ghepardo: gli passa addosso di corsa: tre orme roventi, una sopra l'altra, e l'unghiata dell'ultima."""

    PREVIEW = "fire"
    BITE = 0.05
    SECONDS = 0.52
    BEATS = (0.07, 0.14)

    def draw(self, frame):
        alpha = self.shown()
        for k, (x, y, size) in enumerate(((-15, 17, 12.0), (1, 0, 14.0), (15, -18, 16.0))):
            u = self.t - self.BITE - 0.07 * k
            if u < 0.0:
                continue
            stamp = 1.0 + 0.5 * (1.0 - ease_out(clamp01(u / 0.05)))
            cool = clamp01((u - 0.12) / 0.26)
            for j in range(4):
                back = 14.0 + 26.0 * (1.0 - clamp01(u / 0.2)) + 4 * j % 7
                yy = y + (j - 1.5) * size * 0.42
                if u < 0.22:
                    frame.tri(x - size * 0.3, CHEST + yy - 4, x - size * 0.3, CHEST + yy + 4, x - size * 0.5 - back, CHEST + yy + 10, 2 + j % 2, MAIN, alpha)
            paw(frame, x, CHEST + y, size * stamp, -0.75, alpha, 1 if cool < 0.3 else (0 if cool < 0.7 else -1))
            pop(frame, x, CHEST + y, u, 10, 20.0, 0.1)
        u = self.after(0.14)
        if u >= 0.0:
            head, tail = ease_out(clamp01(u / 0.06)), clamp01((u - 0.08) / 0.14)
            for j in range(3):
                gash(frame, -4 + 9 * j, CHEST + 6 - 3 * j, 24 + 7 * j, CHEST - 34 + 7 * j, 5.5, 4.0, head, tail, alpha)
        frame.glow(4, CHEST, 30.0, 0.25 * alpha)

    @staticmethod
    def particles():
        return join(*[spray(2520 + k, 9, x, 52 - y, (40, 130), (20, 170), PawsHit.BITE + 0.07 * k, side=40, steps=(5, 6, 7), size=(1, 2)) for k, (x, y) in enumerate(((-15, 17), (1, 0), (15, -18)))])


class LilyHit(Base):
    """Rana: un rintocco: la ninfea gli si apre sul petto, e da li' partono tre onde piene, lente, che lo spingono indietro."""

    PREVIEW = "water"
    BITE = 0.1
    SECONDS = 0.72
    FADE = 0.2

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        v = ease_out(clamp01(self.t / self.BITE))
        x, y = mix((-62, CHEST + 6), (-2, CHEST), v)
        for k in range(3):
            late = clamp01((u - 0.09 * k) / 0.36)
            if u >= 0.09 * k and late < 1.0:
                wave = ease_out(late)
                thick = 6.0 * (1.0 - late) + 0.6
                oval(frame, x, y, 18 + 30 * wave, 18 + 28 * wave, thick + 2.0, 1, MAIN, alpha * (1.0 - 0.3 * late))
                oval(frame, x, y, 18 + 30 * wave, 18 + 28 * wave, thick, 4, MAIN, alpha * (1.0 - 0.3 * late))
                oval(frame, x, y, 18 + 30 * wave, 18 + 28 * wave, thick * 0.4, 7, MAIN, alpha * (1.0 - 0.3 * late))
        bloom = 0.35 if u < 0.0 else 0.35 + 0.8 * ease_out(clamp01(u / 0.16))
        lily(frame, x, y, 21.0, self.t * 2.4, alpha, bloom)
        pop(frame, x, y, u, 12, 24.0)

    @staticmethod
    def particles():
        return spray(2505, 20, 0, 52, (40, 130), (10, 120), LilyHit.BITE, steps=(5, 6, 7), size=(1, 2))


class BoneHit(Base):
    """Gipeto: un femore gli cade addosso dall'alto roteando, si spezza in due, e le meta' schizzano via."""

    PREVIEW = "corruption"
    BITE = 0.11
    SECONDS = 0.6

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        if u < 0.0:
            v = clamp01(self.t / self.BITE)
            x, y = mix((-26, CHEST - 66), (0, CHEST - 2), v * v)
            for k in range(3):
                frame.tri(x - 6 + k * 6 - 2, y, x - 6 + k * 6 + 2, y, x - 14 + k * 6, y - 26 - 6 * k, 3 + k % 2, MAIN, alpha)
            bone(frame, x, y, 0.25 - (1.0 - v) * 7.0, 50.0, 5.6, alpha)
            return
        # Il segno dell'urto: uno squarcio a raggiera, viola.
        wave = ease_out(clamp01(u / 0.24))
        for k in range(9):
            a = math.tau * k / 9 + 0.2
            near, far = 8 + 10 * wave, 15 + (30 if k % 2 else 22) * wave
            c, s = math.cos(a), math.sin(a)
            half = 5.0 * (1.0 - wave) + 0.3
            for share, step in ((1.0, 2), (0.6, 5)):
                frame.tri(c * near - s * half * share, CHEST + s * near + c * half * share, c * near + s * half * share, CHEST + s * near - c * half * share, c * far, CHEST + s * far, step, MAIN, alpha)
        crack = ease_out(clamp01(u / 0.34))
        fall = 26.0 * clamp01((u - 0.1) / 0.36) ** 2
        bone(frame, 0, CHEST - 2 - 9 * math.sin(crack * math.pi) + fall, 0.25, 50.0, 5.6, alpha, 0.06 + 0.94 * crack)
        pop(frame, 0, CHEST - 2, u, 15, 26.0)

    @staticmethod
    def particles():
        return join(spray(2506, 18, 0, 54, (50, 150), (40, 180), BoneHit.BITE, kind=GRIT, ramp=GREY, steps=(5, 6, 7), size=(1, 2)), spray(2507, 10, 0, 54, (50, 150), (0, 120), BoneHit.BITE, steps=(5, 6)))


class SilkHit(Base):
    """Bruco: il gomitolo gli gira attorno tre volte, e tira il filo: le spire gli si stringono addosso."""

    PREVIEW = "nature"
    BITE = 0.16
    SECONDS = 0.62

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        run = clamp01(self.t / self.BITE)
        pull = ease_out(clamp01(u / 0.12)) if u > 0.0 else 0.0
        rx = 36.0 - 9.0 * pull
        bands = ((1.0, 1), (0.7, 5), (0.34, 7))
        for k in range(3):
            share = clamp01(run * 3.0 - k)
            if share <= 0.02:
                continue
            y = CHEST + 15 - 15 * k
            coil(frame, y, rx, 11.0 - 2.0 * pull, 17.0, 0.5 + share, share, alpha, bands, 0.1 if k % 2 else -0.1)
        if u < 0.0:
            a = math.tau * (0.5 - run * 3.0)
            spool(frame, math.cos(a) * 36.0, CHEST + 15 - 15 * min(run * 3.0, 2.4) + math.sin(a) * 8.0, 8.0, self.t * 30.0, alpha)
        else:
            # Il capo tirato verso la squadra, teso come una corda.
            hum = 2.2 * math.exp(-u * 10.0) * math.sin(u * 90.0)
            capsule(frame, -rx + 3, CHEST, -70, CHEST + 12 + hum, 2.2, 1, MAIN, alpha)
            capsule(frame, -rx + 3, CHEST, -70, CHEST + 12 + hum, 1.1, 7, MAIN, alpha)
            for x in (-20, 0, 20):
                pop(frame, x, CHEST + (x // 20) * 12, u, 9, 18.0)

    @staticmethod
    def particles():
        return spray(2508, 20, 0, 52, (30, 110), (0, 120), SilkHit.BITE, side=-30, steps=(5, 6, 7))


# ---------------------------------------------------------------------------
# I raggi (Susinferno)
# ---------------------------------------------------------------------------

class GapesHit(Parade):
    """Cuculo: una fila di bocche affamate che gli si aprono addosso, una dentro l'altra."""

    PREVIEW = "corruption"
    COUNT = 4
    SPEED = 170.0
    TALL = 32.0

    def one(self, frame, x, size, k):
        gape(frame, x - size * 0.6, CHEST, size, 0.4 + 0.55 * abs(math.sin(self.t * 15.0 + k * 1.3)))


class LancesHit(Parade):
    """Martin pescatore: lance d'aria a raffica, sopra e sotto, tutte nello stesso punto."""

    PREVIEW = "air"
    COUNT = 4
    SPEED = 420.0
    TALL = 42.0

    def one(self, frame, x, size, k):
        lance(frame, x + 6, CHEST + (-9, 8, 0)[k % 3] * (size / self.TALL), size, 5.4 * size / self.TALL)


class NeedleRainHit(Parade):
    """Istrice: un fiume d'aculei, fitto, che gli si pianta nel petto senza smettere."""

    PREVIEW = "metal"
    COUNT = 9
    SPEED = 340.0
    TALL = 34.0

    def road(self, frame, inside, left):
        pass

    def one(self, frame, x, size, k):
        y = ((k * 5) % 9 - 4) * 3.6 * size / self.TALL
        quill(frame, x + 6, CHEST + y, -0.02 * y, size, 2.5 * size / self.TALL + 0.4)


class LanternsHit(BaseBeam):
    """Lucciola: un filo di lanterne, e la luce che corre da una all'altra fino a scoppiargli addosso."""

    PREVIEW = "lightning"

    def draw(self, frame):
        inside, left = self.lit(frame)
        tail = self.tail(frame)
        sag = 5.0 * np.sin(frame.px / 13.0 + 1.0)
        far = np.abs(frame.py - CHEST - sag * tail)
        frame.fill(inside & (far <= 2.2 * left * tail), 1)
        frame.fill(inside & (far <= 1.0 * left * tail), 5)
        head = self.FROM + (self.TO - self.FROM) * clamp01(self.t / self.BITE)
        for k in range(6):
            x = self.FROM + 10 + 14.0 * k
            grown = clamp01((x - self.FROM) / 46.0) * left
            if x > head or grown < 0.15:
                continue
            on = clamp01(math.cos(self.t * 26.0 - k * 1.05))
            y = CHEST + 5.0 * math.sin(x / 13.0 + 1.0) * clamp01((x - self.FROM) / 46.0) ** 0.6
            size = (7.4 + 3.2 * on) * grown
            frame.disc(x, y, size + 1.4, 1)
            frame.disc(x, y, size, 5 if on > 0.4 else 3)
            frame.disc(x, y, size * 0.62, 7 if on > 0.4 else 4)
            if on > 0.5:
                star(frame, x, y, int((8 + 10 * on) * grown))
            frame.glow(x, y, 16.0 * grown + 1.0, 0.35 * on)
        self.tip(frame)


class StampedePawsHit(Parade):
    """Ghepardo: una corsa d'orme roventi, destra e sinistra, che gli finisce addosso."""

    PREVIEW = "fire"
    COUNT = 7
    SPEED = 330.0
    TALL = 12.0

    def road(self, frame, inside, left):
        half = (13.0 + 2.5 * np.sin(frame.px / 4.0 - self.t * 50.0)) * left * self.tail(frame)
        high = np.abs(frame.py - CHEST)
        for share, step in ((1.0, 1), (0.66, 2)):
            frame.fill(inside & (high <= half * share), step)
        frame.glow(self.TO, CHEST, 28.0, 0.3 * left)

    def one(self, frame, x, size, k):
        paw(frame, x, CHEST + (-1 if k % 2 else 1) * size * 0.85, size, 0.0, 1.0, 1)


class RipplesHit(Parade):
    """Rana: onde d'acqua piene, come rintocchi, che gli si rompono addosso una per una."""

    PREVIEW = "water"
    COUNT = 6
    SPEED = 150.0
    TALL = 27.0

    def road(self, frame, inside, left):
        pass

    def one(self, frame, x, size, k):
        dist = np.hypot((frame.px - x + size * 0.5) / 0.5, frame.py - CHEST)
        front = frame.px > x - size * 0.42
        for half, step in ((3.6, 1), (2.5, 4), (1.0, 7)):
            frame.fill(front & (np.abs(dist - size) <= half * size / self.TALL + 0.3), step)
        if k % 2 == 0:
            lily(frame, x - size * 0.35, CHEST, size * 0.34, self.t * 5.0 + k)


class BonesHit(Parade):
    """Gipeto: una grandine di femori che rotolano, uno sopra e uno sotto, e gli si rompono sul petto."""

    PREVIEW = "corruption"
    COUNT = 5
    SPEED = 220.0
    TALL = 34.0

    def one(self, frame, x, size, k):
        bone(frame, x, CHEST + (-5 if k % 2 else 5) * size / self.TALL, self.t * 17.0 + k * 1.4, size, 3.7 * size / self.TALL + 0.4)


class BraidSilkHit(BaseBeam):
    """Bruco: una fune di seta a tre capi, tesa fino al petto, coi nodi che ci corrono sopra."""

    PREVIEW = "nature"

    def draw(self, frame):
        inside, left = self.lit(frame)
        tail = self.tail(frame)
        for shift in (0.0, math.tau / 3, math.tau * 2 / 3):
            turn = frame.px / 7.0 - self.t * 26.0 + shift
            middle = 8.5 * np.sin(turn) * tail * left
            front = np.cos(turn) > 0.0
            far = np.abs(frame.py - CHEST - middle)
            frame.fill(inside & (far <= 4.4 * left * tail), 1)
            frame.fill(inside & (far <= 3.0 * left * tail) & ~front, 3)
            frame.fill(inside & (far <= 3.0 * left * tail) & front, 5)
            frame.fill(inside & (far <= 1.2 * left * tail) & front, 7)
        span = self.TO - self.FROM
        for k in range(3):
            x = self.FROM + (k * span / 3 + self.t * 200.0) % span
            size = 10.0 * clamp01((x - self.FROM) / 46.0) * left
            if self.t > self.BITE and size > 2.0:
                spool(frame, x, CHEST, size, self.t * 12.0 + k)
        self.tip(frame)


GIRO_B_HITS = {
    "cuculo": (("base_gape_hit", GapeHit, "PULL"), ("base_gapes_hit", GapesHit)),
    "martin": (("base_lance_hit", LanceHit, "PUSH"), ("base_lances_hit", LancesHit)),
    "istrice": (("base_quills_hit", QuillsHit, "TWIST"), ("base_needle_rain_hit", NeedleRainHit)),
    "lucciola": (("base_lamp_hit", LampHit, "SHOCK"), ("base_lanterns_hit", LanternsHit)),
    "ghepardo": (("base_paws_hit", PawsHit, "TWIST"), ("base_stampede_paws_hit", StampedePawsHit)),
    "rana": (("base_lily_hit", LilyHit, "PUSH"), ("base_ripples_hit", RipplesHit)),
    "gipeto": (("base_bone_hit", BoneHit, "PRESS"), ("base_bones_hit", BonesHit)),
    "bruco": (("base_silk_hit", SilkHit, "SQUEEZE"), ("base_braid_silk_hit", BraidSilkHit)),
}
