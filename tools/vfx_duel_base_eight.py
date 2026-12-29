"""L'attacco base nel duello degli otto mostri dei due gruppi nuovi: falena, scarabeo, barracuda,
sfinge, squalo, lombrico, coniglio, leone. Per ognuno il colpo addosso al boss e il raggio di
Susinferno, con le regole e gli attrezzi di vfx_duel_base.py, che li unisce ai primi otto.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, clamp01, join, lightning, oval, pop, spray
from vfx_duel_base_parts import Base, BaseBeam
from vfx_duel_far import bow, local, mix, puffs
from vfx_fruits_eight import almond
from vfx_lines import capsule, crystal, rock


def facet_wedge(frame, x, y, lean, tall, wide, alpha=1.0):
    """Un cuneo di pietra piantato di punta in (x, y): una faccia chiara, una scura, la testa rotta."""
    tx, ty = x + lean * tall / 36.0, y - tall
    frame.tri(x, y + 2, tx - wide - 1.4, ty + 3, tx + wide + 1.4, ty - 3, 1, MAIN, alpha)
    frame.tri(x, y, tx - wide, ty + 3, tx, ty - 1, 6, MAIN, alpha)
    frame.tri(x, y, tx, ty - 1, tx + wide, ty - 3, 3, MAIN, alpha)
    frame.tri(tx - wide, ty + 3, tx, ty - 1, tx - wide * 0.3, ty - 7, 5, MAIN, alpha)
    frame.tri(tx, ty - 1, tx + wide, ty - 3, tx + wide * 0.4, ty - 8, 4, MAIN, alpha)
    frame.line(x, y, tx, ty - 1, 7, MAIN, alpha)


class GlanceHit(Base):
    """Falena: un occhio gli si spalanca sul petto, si guarda attorno e si chiude di scatto."""

    PREVIEW = "corruption"
    SECONDS = 0.6
    BITE = 0.12

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        lid = ease_out(clamp01(self.t / self.BITE)) * (1.0 - clamp01((u - 0.3) / 0.1))
        look = 0.8 * math.sin(clamp01(u / 0.28) * math.tau) if u > 0.0 else 0.0
        for k in range(7):
            a = math.pi * (0.12 + 0.127 * k)
            far = 14.0 + 13.0 * lid
            for way in (-1, 1):
                x0, y0 = math.cos(a) * 21.0, CHEST + way * math.sin(a) * 9.0
                frame.tri(x0 - 2.6, y0, x0 + 2.6, y0, math.cos(a) * 33.0, CHEST + way * math.sin(a) * far, 3, MAIN, alpha)
        almond(frame, 0.0, CHEST, 28.0, 15.0, max(lid, 0.06), look, alpha)
        if u >= 0.0:
            ring = ease_out(clamp01(u / 0.3))
            oval(frame, 0, CHEST, 26.0 + 14.0 * ring, 17.0 + 10.0 * ring, 2.6 * (1.0 - ring), 5, MAIN, 1.0 - ring)
        pop(frame, 0, CHEST, u, 12, 28.0)

    @staticmethod
    def particles():
        return spray(2201, 16, 0, 52, (40, 120), (-30, 110), GlanceHit.BITE)


class EmberHit(Base):
    """Scarabeo: la palla di brace gli rotola addosso, si spacca e il guscio vola via a pezzi."""

    PREVIEW = "fire"

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        if u < 0.0:
            x, y = mix((-70, CHEST + 26), (-2, CHEST + 4), clamp01(1.0 + u / self.BITE))
            for k in range(4):
                frame.tri(x - 4, y - 9 + k * 6, x - 4, y - 3 + k * 6, x - 24 - 5 * (k % 2), y - 5 + k * 5, 3 + k % 3)
            self.ball(frame, x, y, 16.0, self.t * 26.0)
            return
        burst = ease_out(clamp01(u / 0.26))
        left = 1.0 - clamp01(u / 0.34)
        for k in range(9):
            a = math.tau * k / 9 + 0.3
            near, far = 6.0 + 12.0 * burst, 17.0 + 23.0 * burst
            wide = 7.0 * left
            c, s = math.cos(a), math.sin(a)
            for share, step in ((1.0, 2), (0.7, 5), (0.34, 7)):
                frame.tri(c * near - s * wide * share, CHEST + s * near + c * wide * share, c * near + s * wide * share, CHEST + s * near - c * wide * share, c * far, CHEST + s * far, step, MAIN, alpha)
        for k in range(5):
            a = math.tau * k / 5 + 0.9
            x, y = math.cos(a) * 25 * burst, CHEST + math.sin(a) * 21 * burst + 26 * u * u * 4
            frame.disc(x, y, 5.5 * (0.45 + 0.55 * left), 1, MAIN, alpha)
            frame.disc(x - 1, y - 1.2, 3.4 * left, 3, MAIN, alpha)
        frame.disc(0, CHEST, 11.0 * left ** 2, 7, MAIN, alpha)
        pop(frame, 0, CHEST, u, 15, 32.0)

    @staticmethod
    def ball(frame, x, y, size, turn):
        frame.disc(x, y, size, 2)
        frame.disc(x, y, size - 1.4, 5)
        frame.disc(x, y, size * 0.7, 6)
        for k in range(5):
            a = turn + math.tau * k / 5
            frame.disc(x + math.cos(a) * size * 0.58, y + math.sin(a) * size * 0.58, size * 0.34, 1)
            frame.disc(x + math.cos(a) * size * 0.58 - 1, y + math.sin(a) * size * 0.58 - 1, size * 0.21, 2)

    @staticmethod
    def particles():
        return spray(2202, 26, 0, 52, (50, 150), (0, 150), EmberHit.BITE, steps=(5, 6, 7), size=(1, 2))


class TorpedoHit(Base):
    """Barracuda: un siluro d'acqua lo buca dritto; gli anelli gli restano addosso e scoppiano larghi."""

    PREVIEW = "water"
    BITE = 0.08

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE)
        x, y = mix((-78, CHEST + 4), (12, CHEST - 1), head)
        gone = clamp01((u - 0.02) / 0.16)
        for half, back, step in ((6.0, 54.0, 2), (4.4, 46.0, 4), (2.0, 34.0, 7)):
            long = back * (1.0 - gone)
            if long > 1.0:
                capsule(frame, x - long * 0.4, y + 1, x, y, half * (1.0 - gone * 0.6), step, MAIN, alpha)
                frame.tri(x - long * 0.4, y - half * 0.8, x - long * 0.4, y + half, x - long, y + 3, step, MAIN, alpha)
        if u >= 0.0:
            for k in range(3):
                v = clamp01((u - 0.05 * k) / 0.26)
                if 0.0 < v < 1.0:
                    grow = ease_out(v)
                    oval(frame, 4 - 11 * k, CHEST, 5 + 9 * grow, 11 + 21 * grow, 4.4 * (1.0 - v) + 0.6, 6 if k else 7, MAIN, alpha)
        pop(frame, 9, CHEST, u, 16, 28.0)

    @staticmethod
    def particles():
        return spray(2203, 20, 8, 53, (40, 140), (-20, 120), TorpedoHit.BITE, side=50, size=(1, 2))


class SplinterHit(Base):
    """Sfinge: tre cunei di pietra gli si piantano addosso dall'alto, uno dopo l'altro, e si sbriciolano."""

    PREVIEW = "earth"
    AIMS = ((-14, CHEST + 2), (13, CHEST - 9), (1, CHEST + 13))
    BEATS = (0.07, 0.14)
    SECONDS = 0.6

    def draw(self, frame):
        for n, (x, y) in enumerate(self.AIMS):
            u = self.after(0.07 * n)
            v = clamp01(1.0 + u / 0.08)
            crumble = clamp01((u - 0.2) / 0.16)
            if v <= 0.0 or crumble >= 1.0:
                continue
            lean = 15.0 - n * 13.0
            px, py = mix((x + lean * 3.0, y - 74), (x, y), v)
            shiver = 1.3 * math.sin(u * 90.0) * math.exp(-u * 14.0) if u > 0.0 else 0.0
            facet_wedge(frame, px + shiver, py + 5, lean, 36.0 * (1.0 - 0.4 * crumble), 8.0 * (1.0 - 0.3 * crumble), 1.0 - crumble)
            if 0.0 <= u < 0.22:
                grow = ease_out(u / 0.22)
                puffs(frame, [(x + math.cos(a) * 15 * grow, y + 5 + math.sin(a) * 8 * grow, 5.0 * (1.0 - grow) + 1.0) for a in (0.2, 1.3, 2.4, 3.6, 5.0)], (2, 4, 5, 7), 1.0 - grow * 0.7)
            pop(frame, x, y + 4, u, 10, 20.0, 0.08)

    @staticmethod
    def particles():
        return join(*[spray(2210 + n, 9, x, -y, (30, 110), (10, 120), 0.1 + 0.07 * n, kind=GRIT, steps=(4, 5, 6), size=(1, 2)) for n, (x, y) in enumerate(SplinterHit.AIMS)])


class HammerHit(Base):
    """Squalo: una testa di martello gli cala sul petto di piatto e resta stampata, con l'urto che si apre ai lati."""

    PREVIEW = "metal"
    BITE = 0.12
    SECONDS = 0.6

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        fall = clamp01(self.t / self.BITE) ** 2
        jolt = 5.0 * math.exp(-u * 16.0) * math.sin(u * 60.0) if u > 0.0 else 0.0
        y = CHEST - 58 + 54 * fall - jolt
        if u >= 0.0:
            wave = ease_out(clamp01(u / 0.28))
            for way in (-1, 1):
                bow(frame, way * 2, CHEST + 2, (22 + 25 * wave), 15 + 13 * wave, 9.0 * (1.0 - wave) + 0.6, alpha, 0.0 if way > 0 else math.pi)
        # Il collo: sale dritto e si perde nell'aria, da dove e' arrivato.
        fade = np.clip(1.0 - (y - 8 - frame.py) / 34.0, 0.0, 1.0)
        for half, step in ((11.5, 1), (9.5, 3), (3.5, 5)):
            frame.fill((np.abs(frame.px) <= half * (0.75 + 0.25 * fade)) & (frame.py < y - 6) & (frame.bayer < fade * 1.05), step, MAIN, alpha)
        for grow, step in ((2.0, 1), (0.0, 3)):
            capsule(frame, -25, y - 3, 25, y - 3, 7.0 + grow, step, MAIN, alpha)
            for way in (-1, 1):
                capsule(frame, way * 25, y - 6, way * 25, y + 1, 7.6 + grow, step, MAIN, alpha)
        frame.fill((np.abs(frame.px) <= 29) & (np.abs(frame.py - y - 1.5) <= 2.2), 5, MAIN, alpha)
        frame.fill((np.abs(frame.px) <= 27) & (np.abs(frame.py - y - 3.6) <= 1.0), 7, MAIN, alpha)
        for way in (-1, 1):
            frame.disc(way * 27, y - 6, 2.6, 1, MAIN, alpha)
            frame.put(way * 27 - 1, y - 7, 7, MAIN, alpha)
        for x in (-20, 0, 20):
            pop(frame, x, CHEST + 3, u, 13 if x == 0 else 8, 26.0)

    @staticmethod
    def particles():
        return spray(2205, 22, 0, 50, (60, 170), (-20, 110), HammerHit.BITE, size=(1, 2))


class GlassHit(Base):
    """Lombrico: vetri appuntiti gli spuntano da sotto i piedi, con la corrente che ci corre in mezzo."""

    PREVIEW = "lightning"
    ROOTED = True
    BITE = 0.08

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        shape = int(self.t * 24.0)
        drop = clamp01((u - 0.22) / 0.18) ** 2
        tips = []
        for k, (x, high, wide, lean) in enumerate(((-21, 24, 9, -8), (20, 27, 10, 9), (-9, 38, 11, -4), (9, 48, 13, 3))):
            grown = ease_out(clamp01((self.t - 0.014 * k) / 0.07)) * (1.0 - drop)
            if high * grown > 4.0:
                crystal(frame, x, 6, high * grown, wide, lean, alpha)
                tips.append((x + lean, 6 - high * grown))
        if u >= 0.0 and drop < 0.7:
            order = sorted(tips)
            for k, (a, b) in enumerate(zip(order, order[1:])):
                lightning(frame, 300 + shape * 5 + k, *a, *b, 5.0, 4, 1.5, alpha)
            for k, (x, y) in enumerate(order[1:3]):
                lightning(frame, 340 + shape * 5 + k, x, y, x * 0.6 + 8 * (k - 0.5), CHEST - 6, 6.0, 5, 1.6, alpha)
        pop(frame, 6, -44, u, 14, 28.0)

    @staticmethod
    def particles():
        return join(spray(2206, 16, 0, 8, (40, 130), (60, 180), 0.03, size=(1, 2)), spray(2207, 8, 4, 48, (50, 130), (-20, 90), GlassHit.BITE))


def rose_thorn(frame, x, y, turn, long, wide, alpha=1.0):
    """Una spina di rosa con la punta in (x, y): base larga e tagliata, dorso curvo, punta aguzza."""
    lx, ly = local(frame, x, y, turn)
    for grow, step in ((1.8, 0), (0.0, 3)):
        v = np.clip(-lx / long, 0.0, 1.0)
        back = -wide * 0.72 * v ** 1.7 - grow
        belly = wide * 0.5 * v ** 2.8 + grow
        inside = (lx <= grow * 1.5) & (lx >= -long - grow)
        frame.fill(inside & (ly >= back) & (ly <= belly), step, MAIN, alpha)
    frame.fill(inside & (ly >= back + 1.4) & (ly <= back + 1.4 + (belly - back) * 0.4), 5, MAIN, alpha)
    frame.fill(inside & (ly >= back + 1.6) & (ly <= back + 1.6 + (belly - back) * 0.14), 7, MAIN, alpha)
    frame.fill((lx <= -long + 3.0) & (lx >= -long - 1.8) & (ly >= -wide * 0.66) & (ly <= wide * 0.44), 1, MAIN, alpha)


class ThornHookHit(Base):
    """Coniglio: tre spine di rosa gli si piantano addosso, la grande in mezzo, e tirando gli strappano via le foglie."""

    PREVIEW = "nature"

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        tug = -9.0 * math.sin(clamp01(u / 0.26) * math.pi) if u > 0.0 else 0.0
        for late, spot, turn, long, wide in ((0.03, (5, CHEST - 17), 0.5, 30.0, 13.0), (0.05, (3, CHEST + 17), -0.38, 28.0, 12.0), (0.0, (12, CHEST), 0.1, 52.0, 23.0)):
            head = clamp01((self.t - late) / (self.BITE - 0.02))
            if head <= 0.0:
                continue
            away = 62.0 * (1.0 - head)
            rose_thorn(frame, spot[0] - math.cos(turn) * away + tug, spot[1] - math.sin(turn) * away, turn, long, wide, alpha)
        pop(frame, 12 + tug, CHEST, u, 14, 26.0)

    @staticmethod
    def particles():
        return spray(2208, 18, 6, 52, (30, 100), (0, 130), ThornHookHit.BITE, side=-40, kind=GRIT, steps=(3, 5, 6), size=(1, 2))


class PuffHit(Base):
    """Leone: un ricciolo di vento gli rotola contro il petto e gli si apre addosso in tre soffi."""

    PREVIEW = "air"

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE)
        x, y = mix((-62, CHEST + 10), (-2, CHEST), head)
        open_ = ease_out(clamp01(u / 0.3)) if u > 0.0 else 0.0
        dist, angle = frame.polar(x, y)
        for arm in range(3):
            along = np.mod(angle - math.tau * arm / 3.0 - self.t * 17.0 - dist * 0.075, math.tau) / math.tau
            reach = 21.0 + 14.0 * open_
            thick = 9.0 * (1.0 - open_) * np.clip(1.0 - along * 1.5, 0.0, 1.0) * np.clip(dist / 9.0, 0.2, 1.0)
            line = np.abs(dist - reach + along * reach)
            for share, step in ((1.0, 2), (0.74, 4), (0.42, 6), (0.18, 7)):
                frame.fill((along < 0.66) & (line <= thick * share * 0.5 + 0.2), step, MAIN, alpha * (1.0 - open_ * 0.6))
        if u >= 0.0:
            for k in range(3):
                v = ease_out(clamp01((u - 0.05 * k) / 0.28))
                bow(frame, 2 + 22 * v, CHEST + (k - 1) * 13, 12 + 6 * v, 14 + 5 * v, 9.0 * (1.0 - v) + 0.4, alpha)
        pop(frame, 0, CHEST, u, 11, 26.0)

    @staticmethod
    def particles():
        return spray(2209, 16, 0, 52, (30, 100), (-10, 110), PuffHit.BITE, side=70, steps=(5, 6, 7))


# ---------------------------------------------------------------------------
# I raggi (Susinferno)
# ---------------------------------------------------------------------------

class GazeHit(BaseBeam):
    """Falena: lo sguardo fisso: due fili che si stringono sul petto, con gli occhi che ci corrono in mezzo."""

    PREVIEW = "corruption"

    def draw(self, frame):
        inside, left = self.lit(frame)
        wide = 11.0 * self.tail(frame) * left
        for way in (-1, 1):
            far = np.abs(frame.py - CHEST - way * (wide + 1.2 * np.sin(frame.px / 7.0 - self.t * 30.0)))
            for half, step in ((2.4, 2), (1.3, 5)):
                frame.fill(inside & (far <= half * left), step)
        span = self.TO - self.FROM
        for k in range(4):
            x = self.FROM + (k * span / 4 + self.t * 150.0) % span
            size = clamp01((x - self.FROM) / 46.0) * left
            if self.t > self.BITE and size > 0.25:
                almond(frame, x, CHEST, 11.0 * size, 7.5 * size, 1.0, 0.8)
        frame.glow(self.TO, CHEST, 26.0, 0.4 * left)
        self.tip(frame)


class EmbersHit(BaseBeam):
    """Scarabeo: una lingua larga di brace, coi grumi che gli rotolano addosso."""

    PREVIEW = "fire"

    def draw(self, frame):
        inside, left = self.lit(frame)
        half = (15.0 + 2.0 * np.sin(frame.px / 5.0 - self.t * 40.0) + 1.4 * np.sin(frame.px / 3.1 - self.t * 58.0)) * left * self.tail(frame)
        for share, step in ((1.0, 1), (0.84, 2), (0.6, 3), (0.3, 5)):
            frame.fill(inside & (np.abs(frame.py - CHEST) <= half * share), step)
        span = self.TO - self.FROM
        for k in range(9):
            x = self.FROM + (k * span / 9 + self.t * 175.0) % span
            size = 5.6 * clamp01((x - self.FROM) / 46.0) * left
            if self.t > self.BITE and size > 1.0:
                y = CHEST + ((k * 5) % 9 - 4) * 2.3 * size / 5.6
                # Un carbone: nero, spaccato, col fuoco nella crepa e la coda di fiamma.
                frame.tri(x, y - size * 0.8, x, y + size * 0.8, x - size * 3.0, y, 6)
                rock(frame, x, y, size, self.t * 14.0 + k, 1.0, GREY, 7 + k)
                frame.line(x - size * 0.5, y - size * 0.3, x + size * 0.1, y + size * 0.1, 7)
                frame.line(x + size * 0.1, y + size * 0.1, x + size * 0.5, y - size * 0.4, 6)
        frame.glow(self.TO, CHEST, 30.0, 0.5 * left)
        self.tip(frame)


class JetLineHit(BaseBeam):
    """Barracuda: un getto sottile e tesissimo, con gli anelli accesi, che dall'altra parte del boss esce in schiuma."""

    PREVIEW = "water"

    def draw(self, frame):
        inside, left = self.lit(frame)
        for half, step in ((5.2, 2), (3.6, 4), (1.7, 7)):
            frame.fill(inside & (np.abs(frame.py - CHEST) <= half * left * self.tail(frame)), step)
        span = self.TO - self.FROM
        for k in range(4):
            x = self.FROM + (k * span / 4 + self.t * 230.0) % span
            size = clamp01((x - self.FROM) / 46.0) * left
            if self.t > self.BITE and size > 0.2:
                oval(frame, x, CHEST, 5.0 * size + 1, 14.0 * size + 1, 3.4, 3)
                oval(frame, x, CHEST, 5.0 * size + 1, 14.0 * size + 1, 1.7, 7)
        if self.t > self.BITE:
            for k in range(6):
                v = (self.t * 5.0 + k / 6.0) % 1.0
                frame.disc(self.TO + 18 * v, CHEST + (k - 2.5) * 5.0 * v, (4.0 * (1.0 - v) + 0.5) * left, 7 if k % 2 else 5)
        self.tip(frame)


class SandHit(BaseBeam):
    """Sfinge: una raffica di sabbia piena di schegge di pietra."""

    PREVIEW = "earth"

    def draw(self, frame):
        inside, left = self.lit(frame)
        wide = 15.0 * self.tail(frame) * left
        high = np.abs(frame.py - CHEST)
        run = self.t * 240.0
        grain = np.mod(np.floor((frame.px - run) / 2.0) * 7.0 + np.floor(frame.py / 2.0) * 11.0, 13.0)
        frame.fill(inside & (high <= wide) & (grain < 5.0), 3)
        frame.fill(inside & (high <= wide * 0.85) & (grain < 2.0), 5)
        span = self.TO - self.FROM
        for k in range(8):
            x = self.FROM + (k * span / 8 + self.t * 210.0) % span
            size = clamp01((x - self.FROM) / 46.0) * left
            if self.t <= self.BITE or size < 0.2:
                continue
            y = CHEST + ((k * 3) % 8 - 3.5) * 3.2 * size
            long, half = 19.0 * size, 4.6 * size
            frame.tri(x - long - 1, y - half - 1, x - long - 1, y + half + 1, x + 2, y, 1)
            frame.tri(x - long, y - half, x - long, y, x, y, 6)
            frame.tri(x - long, y + half, x - long, y, x, y, 4)
        self.tip(frame)


class HammersHit(BaseBeam):
    """Squalo: teste di martello che gli battono addosso una dietro l'altra, sempre piu' grosse."""

    PREVIEW = "metal"

    def draw(self, frame):
        inside, left = self.lit(frame)
        high = np.abs(frame.py - CHEST)
        frame.fill(inside & (high <= 4.4 * left * self.tail(frame)), 1)
        frame.fill(inside & (high <= 2.6 * left * self.tail(frame)), 3)
        span = self.TO - self.FROM
        for k in range(4):
            x = self.FROM + (k * span / 4 + self.t * span / 0.56) % span
            size = clamp01((x - self.FROM) / 52.0) * left
            if self.t <= self.BITE or size < 0.2:
                continue
            tall = 23.0 * size
            wide = (4.4 + np.where(high > tall * 0.6, 2.4, 0.0)) * size
            off = frame.px - x
            frame.fill((np.abs(off) <= wide + 1.6) & (high <= tall + 1.6), 1)
            frame.fill((np.abs(off) <= wide) & (high <= tall), 3)
            frame.fill((off >= 0.0) & (off <= wide) & (high <= tall - 1), 5)
            frame.fill((off >= wide - 1.6) & (off <= wide) & (high <= tall - 2), 7)
        self.tip(frame)


class HedgeHit(BaseBeam):
    """Lombrico: una siepe di vetro si alza dal terreno fino al boss e resta accesa."""

    PREVIEW = "lightning"

    def draw(self, frame):
        left = 1.0 - clamp01((self.t - self.SECONDS + 0.2) / 0.18) ** 2
        shape = int(self.t * 24.0)
        tips = []
        for k in range(8):
            x = -62.0 + k * 9.5
            grown = ease_out(clamp01((self.t - k * 0.009) / 0.06)) * left
            high = (16.0 + k * 4.6 + 5.0 * (k % 2)) * grown
            lean = 3.0 + 3.0 * (k % 3)
            if high > 4.0:
                crystal(frame, x, 6 + (k % 2) * 2, high, 9.0 + k * 0.5, lean)
                tips.append((x + lean, 6 - high))
        if self.t > self.BITE and left > 0.4:
            for k, (a, b) in enumerate(zip(tips, tips[1:])):
                lightning(frame, 400 + shape * 9 + k, *a, *b, 4.0, 3, 1.3)
            if tips:
                lightning(frame, 480 + shape, *tips[-1], self.TO, CHEST, 6.0, 5, 1.8)
        self.tip(frame)

    @classmethod
    def particles(cls):
        return join(*[spray(2240 + n, 8, 4, 12, (30, 110), (60, 180), cls.BITE + late, size=(1, 2)) for n, late in enumerate((0.0,) + cls.BEATS)])


class BriarHit(BaseBeam):
    """Coniglio: un tralcio dritto con le spine enormi piegate in avanti, che gli sega il petto."""

    PREVIEW = "nature"

    def draw(self, frame):
        inside, left = self.lit(frame)
        span = self.TO - self.FROM
        for k in range(8):
            x = self.FROM + (k * span / 8 + self.t * 190.0) % span
            size = clamp01((x - self.FROM) / 46.0) * left
            if self.t <= self.BITE or size < 0.2:
                continue
            way = 1 if k % 2 else -1
            for grow, step in ((1.6, 1), (0.0, 4)):
                frame.tri(x - (7 + grow) * size, CHEST + way * 2, x + (6 + grow) * size, CHEST + way * 2, x + 13 * size, CHEST + way * (19 + grow) * size, step)
            frame.tri(x + 1.5 * size, CHEST + way * 3, x + 5.5 * size, CHEST + way * 3, x + 12.6 * size, CHEST + way * 18.4 * size, 7)
        middle = CHEST + 1.4 * np.sin(frame.px / 8.0 - self.t * 26.0)
        for half, step in ((5.4, 1), (4.0, 3), (1.4, 5)):
            frame.fill(inside & (np.abs(frame.py - middle) <= half * left * self.tail(frame)), step)
        self.tip(frame)


class GustHit(BaseBeam):
    """Leone: una corrente larga, a nastri, che gli si spalanca addosso."""

    PREVIEW = "air"

    def draw(self, frame):
        inside, left = self.lit(frame)
        tail = self.tail(frame)
        for lane in range(5):
            shift = lane * 1.9
            middle = CHEST + ((lane - 2) * 8.0 + 2.4 * np.sin(frame.px / 9.0 - self.t * 24.0 + shift)) * tail
            thick = (1.8 + 2.4 * (0.5 + 0.5 * np.sin(frame.px / 9.0 - self.t * 30.0 + shift * 2.0))) * left * tail
            for share, step in ((1.0, 3), (0.66, 5), (0.3, 7)):
                frame.fill(inside & (np.abs(frame.py - middle) <= thick * share), step)
        if self.t > self.BITE:
            for k in range(3):
                v = (self.t * 4.0 + k / 3.0) % 1.0
                bow(frame, self.TO - 4 + 16 * v, CHEST + (k - 1) * 15, 13, 15, 7.0 * (1.0 - v) * left + 0.3, 1.0 - v * 0.5)
        self.tip(frame)


EIGHT_HITS = {
    "falena": (("base_glance_hit", GlanceHit, "SQUEEZE"), ("base_gaze_hit", GazeHit)),
    "scarabeo": (("base_ember_hit", EmberHit, "PRESS"), ("base_embers_hit", EmbersHit)),
    "barracuda": (("base_torpedo_hit", TorpedoHit, "PUSH"), ("base_jet_line_hit", JetLineHit)),
    "sfinge": (("base_splinter_hit", SplinterHit, "TWIST"), ("base_sand_hit", SandHit)),
    "squalo": (("base_hammer_hit", HammerHit, "PRESS"), ("base_hammers_hit", HammersHit)),
    "lombrico": (("base_glass_hit", GlassHit, "SHOCK"), ("base_hedge_hit", HedgeHit)),
    "coniglio": (("base_hook_hit", ThornHookHit, "PULL"), ("base_briar_hit", BriarHit)),
    "leone": (("base_puff_hit", PuffHit, "PUSH"), ("base_gust_hit", GustHit)),
}
