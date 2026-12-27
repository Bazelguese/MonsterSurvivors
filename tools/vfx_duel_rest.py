"""I colpi del duello delle ultime mosse che toccano il boss (gruppo A4), piu' i
disegni dei loro altri momenti: posate a terra, turni dopo, risposte in mezzo
all'attacco del boss. Stesse regole di tools/vfx_duel.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, join, lightning, oval, pop, spray
from vfx_duel_areas import Area, chain, ellipse, limbs, slab
from vfx_duel_far import COOL, HOT, MUZZLE, Shot, bow, coil, flame, local, mix, puffs, stream
from vfx_lines import capsule, star, zigzag
from vfx_moves import scute
from vfx_volume import Emitter

TALL = {"SIZE": (200, 196), "ORIGIN": (100, 184)}


def rock(frame, x, y, r, turn, seed, alpha=1.0):
    """Un sasso sfaccettato che gira: ombra in basso a destra, luce in alto a sinistra."""
    if r < 1.0:
        return
    state = np.random.RandomState(seed)
    dx, dy = frame.px - x, frame.py - y
    angle = np.mod(np.arctan2(dy, dx) - turn, math.tau)
    count = 9
    edges = state.uniform(0.82, 1.08, count)
    k = angle / math.tau * count
    low = np.floor(k).astype(int) % count
    share = k - np.floor(k)
    edge = r * (edges[low] * (1 - share) + edges[(low + 1) % count] * share)
    dist = np.hypot(dx, dy)
    light = (-dx - dy * 1.2) / r
    frame.fill(dist <= edge + 1.6, 1, MAIN, alpha)
    frame.fill(dist <= edge, 3, MAIN, alpha)
    frame.fill((dist <= edge) & (light > -0.35 + 0.25 * np.sin(angle * 3 + seed)), 4, MAIN, alpha)
    frame.fill((dist <= edge * 0.93) & (light > 0.45 + 0.2 * np.sin(angle * 4 + seed)), 6, MAIN, alpha)
    for n in range(2):
        a = turn + state.uniform(0, math.tau)
        frame.line(x + math.cos(a) * r * 0.2, y + math.sin(a) * r * 0.2, x + math.cos(a + 0.5) * r * 0.8, y + math.sin(a + 0.5) * r * 0.8, 2, MAIN, alpha)


# ---------------------------------------------------------------------------
# Terra
# ---------------------------------------------------------------------------

class BoulderHit(Hit):
    """Boulder Toss: un masso grosso quanto il busto piomba sul petto del boss, si spacca e i pezzi gli rotolano addosso."""

    PREVIEW = "earth"
    SIZE, ORIGIN = TALL["SIZE"], TALL["ORIGIN"]
    BITE = 0.2
    SECONDS = 1.0
    FROM = (-84, -168)
    AT = (-10, -58)

    def draw(self, frame):
        u = self.after()
        if u < 0:
            v = clamp01(self.t / self.BITE)
            x, y = self.FROM[0] + (self.AT[0] - self.FROM[0]) * v, self.FROM[1] + (self.AT[1] - self.FROM[1]) * v ** 1.6
            for n in range(-2, 3):
                # Le righe dell'aria dietro al masso.
                frame.line(x - 16 + 7 * n, y - 24 - 2 * abs(n), x - 40 + 7 * n, y - 62, 6, MAIN, 0.8)
            rock(frame, x, y, 27, self.t * 7, 1401)
            return
        fade = 1 - clamp01((u - 0.55) / 0.22)
        state = np.random.RandomState(1402)
        for k in range(9):
            a = math.tau * k / 9 + state.uniform(-0.25, 0.25)
            force = state.uniform(50, 110)
            x0, y0 = self.AT[0] + math.cos(a) * 12, self.AT[1] + math.sin(a) * 12
            x = x0 + math.cos(a) * force * u * 1.1
            y = y0 + (math.sin(a) * force - 40) * u + 330 * u * u
            r = state.uniform(8, 13)
            if y > -r * 0.6:
                y = -r * 0.6 - abs(math.sin(u * 14 + k)) * 5 * fade
            rock(frame, x, y, r, a + u * state.uniform(-9, 9), 1410 + k, fade)
        if u < 0.3:
            left = 1 - u / 0.3
            oval(frame, *self.AT, 22 + 46 * (1 - left), 28 + 52 * (1 - left), 6 * left + 1, 6, MAIN, left)
        pop(frame, *self.AT, u, 32, 48.0, 0.15)

    @staticmethod
    def particles():
        return spray(1403, 54, -8, 58, (40, 160), (-20, 190), 0.2, side=40, kind=GRIT, steps=(3, 4, 5, 6), size=(1, 2, 2), life=(0.4, 0.8))


class PoundHit(Area):
    """Ground Pound: il pugno a terra: tutto il terreno attorno al boss salta in aria a zolle, e la botta gli sale addosso ad anelli."""

    PREVIEW = "earth"
    SIZE, ORIGIN = (216, 170), (108, 154)
    BITE = 0.08
    SECONDS = 1.0

    @staticmethod
    def clod(frame, x, y, wide, tall, turn, alpha):
        """Una zolla: lastra piatta con la crosta chiara sopra e la terra scura sotto, a denti."""
        lx, ly = local(frame, x, y, turn)
        teeth = tall * (0.55 + 0.45 * np.abs(np.mod(lx / (wide * 0.5), 1.0) * 2 - 1)) * np.sqrt(np.clip(1 - (lx / wide) ** 2, 0, 1))
        near = np.abs(lx) <= wide
        frame.fill((np.abs(lx) <= wide + 1.6) & (ly >= -4.6) & (ly <= teeth + 1.8), 1, MAIN, alpha)
        frame.fill(near & (ly >= -3) & (ly <= teeth), 3, MAIN, alpha)
        frame.fill(near & (ly >= -3) & (ly <= teeth) & (lx > wide * 0.3), 2, MAIN, alpha)
        frame.fill(near & (ly >= -3) & (ly <= 0.5), 6, MAIN, alpha)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        if u < 0:
            ellipse(frame, 0, 0, 44 * self.t / self.BITE, 8 * self.t / self.BITE, 6)
            return
        ellipse(frame, 0, 1, 70, 9, 1, alpha)
        state = np.random.RandomState(1421)
        for k in range(13):
            s = (k * 5 % 13) / 12 * 2 - 1
            late = 0.05 * abs(s)
            w = u - late
            if w < 0:
                continue
            high = (100 - 46 * abs(s)) * state.uniform(0.75, 1.15)
            v = w / 0.72
            up = high * 4 * v * (1 - v) if v < 1 else 0.0
            self.clod(frame, s * (62 + 22 * v), 3 - up + 3 * (k % 2), state.uniform(11, 17), state.uniform(12, 19), state.uniform(-2.2, 2.2) * min(v, 1), alpha)
        for n in range(4):
            v = (u - 0.05 * n) / 0.36
            if 0 < v < 1:
                oval(frame, 0, -6 - 78 * v, 34 + 20 * v, 8 + 5 * v, 6 * (1 - v) + 1, 7 if n % 2 == 0 else 5, MAIN, min(1, 1.6 * (1 - v)))
        pop(frame, 0, -10, u, 34, 52.0, 0.15)

    @staticmethod
    def particles():
        return join(spray(1422, 60, 0, 6, (60, 210), (90, 280), 0.08, kind=GRIT, steps=(3, 4, 5, 6), size=(1, 2, 2), life=(0.5, 0.9)), spray(1423, 20, 0, 12, (40, 120), (60, 200), 0.1))


class UpheavalHit(Area):
    """Upheaval: un solo cuneo di roccia, alto quanto il boss, gli esce da sotto i piedi e lo scaraventa in su; poi si sgretola."""

    PREVIEW = "earth"
    SIZE, ORIGIN = TALL["SIZE"], TALL["ORIGIN"]
    BITE = 0.13
    SECONDS = 1.15

    def draw(self, frame):
        t, u = self.t, self.after()
        grown = ease_out((t - 0.03) / 0.13) if t > 0.03 else 0.0
        drop = clamp01((u - 0.55) / 0.4) ** 2
        alpha = 1 - clamp01((u - 0.78) / 0.22)
        wide = 14 + 22 * clamp01(t / 0.05)
        ellipse(frame, 0, 2, wide + 22, 8, 1, alpha)
        for x, w, h, lean, late in ((-36, 12, 48, -20, 0.05), (38, 13, 56, 22, 0.07), (-20, 12, 74, -8, 0.02)):
            g = ease_out((t - 0.03 - late) / 0.12) if t > 0.03 + late else 0.0
            slab(frame, x, 6, w, h * g * (1 - 0.7 * drop), lean, alpha)
        tall = 126 * grown * (1 - 0.75 * drop)
        shake = 1.5 * math.sin(t * 95) if 0 < u < 0.2 else 0
        slab(frame, 6 + shake, 8, 27, tall, 12, alpha)
        for k, (v, tilt) in enumerate(((0.2, 5), (0.42, -4), (0.66, 3))):
            # Le crepe della roccia, di traverso.
            half = 27 * (1 - v)
            x, y = 6 + shake + 12 * v, 8 - tall * v
            if tall > 20:
                frame.line(x - half + 2, y - tilt, x + half * 0.1, y + tilt, 2, MAIN, alpha)
                frame.line(x + half * 0.1, y + tilt, x + half * (0.6 if k % 2 else 0.9), y - tilt * 0.4, 1, MAIN, alpha)
        pop(frame, 14, 8 - tall, u, 30, 46.0, 0.16)
        pop(frame, 0, -4, t - 0.03, 22, 40.0)

    @staticmethod
    def particles():
        return join(spray(1431, 50, 0, 8, (40, 150), (120, 320), 0.05, kind=GRIT, steps=(3, 4, 5, 6), size=(1, 2, 2), life=(0.5, 0.95)), spray(1432, 40, 8, 60, (30, 110), (-40, 90), 0.7, kind=GRIT, steps=(3, 4, 5), size=(1, 2), life=(0.35, 0.6)))


class FaultHit(Area):
    """Fault Line: la crepa corre dal mostro al boss, il terreno si spacca in due sotto di lui e dalla faglia sale una lama di luce."""

    PREVIEW = "earth"
    SIZE, ORIGIN = (216, 160), (108, 146)
    BITE = 0.16
    SECONDS = 1.1
    BEATS = (0.12,)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        head = clamp01(t / self.BITE)
        points = [(-98 + 98 * k / 9, 2 + (3 if k % 2 else -2)) for k in range(10)]
        count = int(math.ceil(head * 9))
        for half, step in ((5.5, 1), (3.6, 5), (1.6, 7)):
            for k in range(count):
                capsule(frame, *points[k], *points[k + 1], half * (0.5 + 0.5 * k / 9), step, MAIN, alpha)
        if u < 0:
            for k in range(max(count - 3, 0), count):
                # Le zolle che saltano lungo la crepa.
                slab(frame, points[k][0], 6, 6, 22 * (1 - (count - 1 - k) / 4), 5)
            return
        opened = ease_out(u / 0.12)
        again = ease_out((u - 0.12) / 0.08) if u > 0.12 else 0.0
        # La luce che sale dalla faglia.
        light = (1 - clamp01((u - 0.3) / 0.45)) * opened
        up = -frame.py
        tall = 118 * opened
        for share, step, strength in ((1.0, 4, 0.5), (0.62, 6, 0.75), (0.28, 7, 1.0)):
            half = 15 * share * (1 - np.clip(up / tall, 0, 1) ** 1.5) * (1 + 0.12 * np.sin(up * 0.3 - t * 40))
            frame.fill((up >= 0) & (up <= tall) & (np.abs(frame.px + 0.06 * up) <= half * light), step, MAIN, strength)
        # Le due meta' del terreno che si alzano, una per parte.
        for side in (-1, 1):
            # Una zolla intera per parte, che si ribalta in fuori.
            tilt = side * (0.2 + 0.32 * opened + 0.3 * again)
            x = side * (44 + 9 * again)
            for low, (wide, tall) in enumerate(((40, 22), (25, 15))):
                PoundHit.clod(frame, x + side * 34 * low, 1 - 13 * opened - 8 * again + 12 * low, wide * opened, tall, tilt * (1 + 0.3 * low), alpha)
        ellipse(frame, 0, 3, 17 * opened + 4 * again, 5, 7, light)
        pop(frame, 0, -12, u, 30, 48.0, 0.15)
        pop(frame, 0, CHEST, u - 0.12, 26, 44.0)

    @staticmethod
    def particles():
        r = Rng(1441)
        trail = Emitter()
        for k in range(34):
            v = k / 34
            trail.add(GRIT, (-98 + 98 * v, 3, r.range(-6, 6)), (r.range(-40, 40), r.range(60, 170), r.range(-40, 40)), r.range(0.35, 0.6), r.pick([1, 2]), step=r.pick([3, 4, 5]), delay=0.16 * v)
        return join(trail, spray(1442, 34, 0, 10, (30, 120), (110, 280), 0.17, life=(0.3, 0.6)), spray(1443, 40, 0, 6, (60, 170), (80, 220), 0.18, kind=GRIT, steps=(3, 4, 5, 6), size=(1, 2), life=(0.45, 0.8)))


class UndermineHit(Area):
    """Undermine: dal sottosuolo escono due zampe da talpa grandi quanto il boss, lo artigliano ai fianchi e lo tirano giu'."""

    PREVIEW = "earth"
    BITE = 0.15
    SECONDS = 1.15
    BEATS = (0.24,)

    def draw(self, frame):
        t, u = self.t, self.after()
        rise = ease_out((t - 0.01) / 0.13) if t > 0.01 else 0.0
        grab = clamp01((u + 0.03) / 0.05)
        pull = clamp01((u - 0.2) / 0.55)
        alpha = 1 - clamp01((u - 0.78) / 0.2)
        ellipse(frame, 0, 2, 66 * rise, 11, 1, alpha)
        for side in (-1, 1):
            # Il braccio esce largo e si chiude verso il corpo.
            reach = 1 - 0.62 * pull ** 1.5
            foot = (side * 56, 10)
            wrist = (side * (56 - 10 * grab), -34 * rise * reach)
            palm = (side * (54 - 12 * grab), -54 * rise * reach)
            arm = [(*foot, *wrist, 12.0), (*wrist, *palm, 15.0)]
            limbs(frame, arm, ((2.2, 1), (0.0, 2), (-4.0, 3)), alpha)
            for k in range(5):
                # Il pelo sul braccio.
                x, y = mix(foot, wrist, 0.25 + 0.15 * k)
                frame.line(x - 5, y - 3, x - 2, y + 4, 4, MAIN, alpha)
            frame.disc(palm[0], palm[1], 17, 1, MAIN, alpha)
            frame.disc(palm[0], palm[1], 15.4, 3, MAIN, alpha)
            frame.disc(palm[0] - 3, palm[1] - 4, 10, 4, MAIN, alpha)
            for k in range(4):
                # Gli artigli: lunghi uncini a punta, uno sotto l'altro, che si
                # piantano nel petto senza incrociare quelli dell'altra zampa.
                a = -1.2 + 0.8 * k
                bx, by = palm[0] - side * 11 * math.cos(a), palm[1] + 19 * math.sin(a)
                tx = side * (22 - 19 * grab) + (0 if side > 0 else -1)
                ty = by + 9 + 5 * grab
                claw = chain([mix((bx, by), (tx, ty), v / 5) for v in range(6)], 5.2, 0.5)
                claw = [(x0, y0 - 7 * math.sin(math.pi * n / 5), x1, y1 - 7 * math.sin(math.pi * (n + 1) / 5), r) for n, (x0, y0, x1, y1, r) in enumerate(claw)]
                for grow, step, lift, share in ((1.7, 0, 0, 1.0), (0.0, 5, 0, 1.0), (0.0, 7, 1.3, 0.4)):
                    for x0, y0, x1, y1, r in claw:
                        capsule(frame, x0, y0 - lift, x1, y1 - lift, r * share + grow, step, GREY, alpha)
        for k, x in enumerate((-70, -52, -34, 34, 52, 70)):
            # La terra smossa davanti.
            slab(frame, x, 9, 9, (18 + 6 * (k % 3)) * rise, 8 if x > 0 else -8, alpha)
        for x in (-16, 16):
            pop(frame, x, -48, u, 24, 38.0)
        pop(frame, 0, -26, u - 0.24, 28, 44.0)

    @staticmethod
    def particles():
        return join(spray(1451, 60, 0, 6, (50, 180), (110, 300), 0.03, kind=GRIT, steps=(2, 3, 4, 5), size=(1, 2, 2), life=(0.5, 0.9)), spray(1452, 26, 0, 50, (40, 130), (-30, 130), 0.16), spray(1453, 40, 0, 10, (50, 160), (60, 200), 0.4, kind=GRIT, steps=(3, 4, 5), size=(1, 2), life=(0.4, 0.7)))


# ---------------------------------------------------------------------------
# Fuoco
# ---------------------------------------------------------------------------

class FlareHit(Shot):
    """Flare: una scintilla parte dal mostro e sul petto del boss si accende un piccolo sole coi raggi che girano."""

    SECONDS = 0.85
    BITE = 0.15

    def draw(self, frame):
        t, u = self.t, self.after()
        if u < 0:
            v = self.flight()
            at = mix(MUZZLE, (0, CHEST), v)
            y = at[1] - 16 * math.sin(v * math.pi)
            stream(frame, mix(MUZZLE, (0, CHEST), max(v - 0.4, 0)), (at[0], y), 2, 10, 1.0, 0.0)
            frame.disc(at[0], y, 6, 7)
            star(frame, at[0], y, 14, 7)
            return
        grown = ease_out(u / 0.1)
        gone = clamp01((u - 0.36) / 0.28)
        r = (17 + 2 * math.sin(t * 40)) * grown * (1 - gone)
        for ring, (count, long, step, way) in enumerate(((12, 30, 3, 1), (12, 24, 5, 1), (8, 17, 6, -1))):
            for k in range(count):
                a = math.tau * k / count + way * t * 3.2 + ring * 0.13
                far = r + (long + (7 if k % 2 else 0)) * grown * (1 - gone)
                side = 0.17 if ring < 2 else 0.12
                frame.tri(math.cos(a - side) * r, CHEST + math.sin(a - side) * r, math.cos(a + side) * r, CHEST + math.sin(a + side) * r, math.cos(a) * far, CHEST + math.sin(a) * far, step)
        frame.disc(0, CHEST, r + 1.5, 4)
        frame.disc(0, CHEST, r, 6)
        frame.disc(-1, CHEST - 1, r * 0.72, 7)
        if u < 0.4:
            oval(frame, 0, CHEST, 20 + 110 * u, 20 + 110 * u, 3.0 * (1 - u / 0.4) + 0.6, 6, MAIN, 1 - u / 0.4)
            frame.glow(0, CHEST, 66, 0.8 * (1 - u / 0.4))

    @staticmethod
    def particles():
        return spray(1461, 44, 0, 52, (60, 190), (-60, 190), 0.15, kind=EMBER, steps=(5, 6, 7), life=(0.35, 0.7))


def barrel(frame, x, y, size, turn=0.0, lit=1.0, clock=0.0, alpha=1.0):
    """Un barile di polvere: (x, y) e' il centro, turn quanto e' coricato. La miccia sta in cima."""
    lx, ly = local(frame, x, y, turn)
    half = size * (0.62 + 0.2 * (1 - (ly / size) ** 2))
    body = np.abs(ly) <= size
    frame.fill((np.abs(ly) <= size + 1.6) & (np.abs(lx) <= half + 1.6), 0, GREY, alpha)
    frame.fill(body & (np.abs(lx) <= half), 2, MAIN, alpha)
    frame.fill(body & (lx < half * 0.45) & (lx > -half), 3, MAIN, alpha)
    frame.fill(body & (lx < -half * 0.25) & (lx > -half * 0.7), 4, MAIN, alpha)
    for k in (-0.5, 0.0, 0.5):
        frame.fill(body & (np.abs(lx - half * k) < 0.7), 1, MAIN, alpha)
    for at in (-0.62, 0.62):
        band = np.abs(ly - size * at) < size * 0.12
        frame.fill(band & (np.abs(lx) <= half + 0.8), 3, GREY, alpha)
        frame.fill(band & (np.abs(lx + half * 0.4) <= half * 0.25), 6, GREY, alpha)
    # Il segno: una fiamma bianca in mezzo.
    frame.fill(np.hypot(lx / (size * 0.3), (ly - size * 0.08) / (size * 0.32)) <= 1, 7, MAIN, alpha)
    frame.fill((ly < size * 0.1) & (ly > -size * 0.48) & (np.abs(lx) <= (ly + size * 0.48) * 0.45), 7, MAIN, alpha)
    c, s = math.cos(turn), math.sin(turn)

    def at(ax, ay):
        return x + ax * c - ay * s, y + ax * s + ay * c

    long = size * 0.8 * lit
    tip = at(size * 0.3 * lit, -size - long)
    capsule(frame, *at(0, -size), *tip, 1.5, 5, GREY, alpha)
    star(frame, *tip, 7 + 3 * math.sin(clock * 60), 7, MAIN, alpha)
    frame.disc(*tip, 2.6, 7, MAIN, alpha)
    frame.glow(*tip, 16, 0.6 * alpha)


class KegLayHit(Area):
    """Powder Keg al lancio: il barile rotola fino ai piedi del boss, si raddrizza e la miccia comincia a bruciare."""

    BITE = 0.34
    SECONDS = 1.3

    def draw(self, frame):
        t, alpha = self.t, self.shown()
        v = ease_out(clamp01(t / self.BITE))
        stand = clamp01((t - self.BITE) / 0.1)
        hop = 7 * math.sin(math.pi * clamp01((t - self.BITE) / 0.16))
        x = -92 + 76 * v
        turn = (1 - stand) * (math.pi / 2 + 0.0) if v >= 1 else math.pi / 2 + (v - 1) * 9
        if stand > 0:
            turn = (1 - stand) * math.pi / 2
        ellipse(frame, x, 3, 21, 4, 0, 0.6 * alpha, GREY)
        barrel(frame, x, -13 - 6 * stand - hop, 19, turn, 1 - 0.35 * clamp01((t - 0.4) / 0.9), t, alpha)

    @staticmethod
    def particles():
        r = Rng(1471)
        out = Emitter()
        for k in range(40):
            out.add(SPARK, (-10, 46, 4), (r.range(-50, 60), r.range(10, 90), r.range(-20, 20)), r.range(0.15, 0.35), step=r.pick([6, 7]), delay=0.42 + 0.7 * k / 40)
        return out


class KegHit(Area):
    """Powder Keg: la miccia finisce e il barile esplode: una palla di fuoco piu' alta del boss, doghe che volano e fumo nero."""

    SIZE, ORIGIN = (216, 200), (108, 186)
    BITE = 0.26
    SECONDS = 1.35
    BEATS = (0.12,)

    def draw(self, frame):
        t, u = self.t, self.after()
        if u < 0:
            swell = 1 + 0.12 * clamp01((t - 0.14) / 0.12) * (1 + math.sin(t * 90))
            ellipse(frame, -16, 3, 21, 4, 0, 0.6, GREY)
            barrel(frame, -16, -19, 19 * swell, 0.05 * math.sin(t * 80), 0.65 * (1 - t / self.BITE) + 0.05, t, clamp01(t / 0.05))
            return
        state = np.random.RandomState(1481)
        smoke, fire = [], []
        for k in range(26):
            a = state.uniform(-math.pi, 0)
            far = state.uniform(0.2, 1.0)
            grown = ease_out(u / 0.28)
            x = math.cos(a) * 62 * far * grown
            y = -44 + math.sin(a) * 58 * far * grown + 26 * far * abs(math.cos(a)) - 60 * max(u - 0.25, 0)
            size = state.uniform(15, 24) * (0.55 + 0.45 * grown)
            smoke.append((x * 1.12, y * 1.08 - 6, size * 1.05 * (1 - clamp01((u - 0.62) / 0.42))))
            fire.append((x, y, size * (1 - clamp01((u - 0.12 - 0.12 * far) / 0.36))))
        puffs(frame, smoke, (0, 1, 2, 3), 1 - clamp01((u - 0.7) / 0.3), GREY)
        puffs(frame, fire, (2, 4, 5, 7))
        if u < 0.1:
            frame.disc(0, CHEST + 8, 50 * (1 - u / 0.1) + 14, 7)
        if u < 0.36:
            left = 1 - u / 0.36
            oval(frame, 0, -4, 40 + 66 * (1 - left), 7 + 12 * (1 - left), 5 * left + 1, 6, MAIN, left)
            frame.glow(0, CHEST, 96, left)
        fade = 1 - clamp01((u - 0.5) / 0.2)
        for k in range(8):
            # Le doghe.
            a = -math.pi * (k + 0.5) / 8
            force = state.uniform(120, 190)
            x, y = -10 + math.cos(a) * force * u, -24 + math.sin(a) * force * u + 170 * u * u
            spin = a + u * state.uniform(-14, 14)
            dx, dy = math.cos(spin) * 9, math.sin(spin) * 9
            capsule(frame, x - dx, y - dy, x + dx, y + dy, 3.4, 0, GREY, fade)
            capsule(frame, x - dx, y - dy, x + dx, y + dy, 2.0, 4, MAIN, fade)

    @staticmethod
    def particles():
        return join(spray(1482, 70, 0, 30, (80, 260), (40, 300), 0.27, kind=EMBER, steps=(5, 6, 7), size=(1, 1, 2), life=(0.45, 0.95)), spray(1483, 30, 0, 10, (90, 220), (60, 200), 0.27, kind=GRIT, ramp=GREY, steps=(1, 2, 3), size=(1, 2), life=(0.5, 0.9)))


class BlazeTrailHit(Shot):
    """Blaze Trail: una cometa di fuoco attraversa il boss da parte a parte e dove passa il terreno prende fuoco."""

    SIZE, ORIGIN = (216, 150), (108, 138)
    BITE = 0.1
    SECONDS = 1.05

    def draw(self, frame):
        t, u = self.t, self.after()
        head = -104 + 104 * t / self.BITE if u < 0 else 230 * u
        end = 1 - clamp01((t - 0.62) / 0.4)
        for row, (y, high) in enumerate(((-2, 1.0), (4, 0.65))):
            for k in range(15):
                x = -94 + 188 * k / 14 + (4 if row else 0)
                w = (head - x) / 230
                if w <= 0:
                    continue
                near = math.exp(-(x / 34) ** 2)
                burst = math.exp(-w * 9)
                tall = (16 + 30 * near + 40 * burst * (0.4 + near)) * high * clamp01(w / 0.04) * end * (0.85 + 0.2 * math.sin(t * 26 + k * 2.1 + row))
                flame(frame, x, y, 9 + 4 * near, tall, t, k * 1.7 + row)
        gone = clamp01((u - 0.12) / 0.22)
        if gone < 1:
            y = -40
            tail = max(head - 120, -106)
            stream(frame, (tail, y + 6), (min(head, 106), y), 5, 40 * (1 - gone), 1.0, 0.0, 6.0, wob=5.0, phase=t * 40, alpha=1 - gone)
            if head < 100:
                # La punta: lingue di fuoco tirate in avanti, non una palla.
                for reach, off, wide in ((34, 0, 20), (22, -12, 12), (20, 11, 12)):
                    stream(frame, (head - 14, y + off * 0.5), (head + reach, y + off), wide, 1, 1.0, 0.0, off * 0.3, alpha=1 - gone)
                frame.glow(head, y, 40, 0.6)
        pop(frame, 0, -42, u, 28, 46.0)

    @staticmethod
    def particles():
        r = Rng(1491)
        out = Emitter()
        for k in range(64):
            v = k / 64
            out.add(EMBER, (-96 + 192 * v, r.range(6, 56), 3), (r.range(-20, 110), r.range(30, 170), r.range(-30, 30)), r.range(0.35, 0.8), step=r.pick([5, 6, 7]), bounce=False, delay=0.02 + 0.42 * v)
        return out


class BlazeAgainHit(Area):
    """Blaze Trail, i turni dopo: la scia rimasta a terra riprende e le fiamme salgono attorno alle gambe del boss."""

    BITE = 0.14
    SECONDS = 0.85

    def draw(self, frame):
        t = self.t
        end = 1 - clamp01((t - 0.5) / 0.32) ** 1.3
        for row, (y, high) in enumerate(((-3, 1.0), (4, 0.6))):
            for k in range(11):
                x = -56 + 112 * k / 10 + 4 * row
                near = math.exp(-(x / 30) ** 2)
                tall = (18 + 40 * near) * high * ease_out((t - 0.05 * abs(x) / 56) / 0.14) * end * (0.85 + 0.22 * math.sin(t * 26 + k * 2.4 + row)) if t > 0.05 * abs(x) / 56 else 0
                flame(frame, x, y, 8 + 4 * near, tall, t, k * 2.1 + row)
        if 0 < self.after() < 0.25:
            frame.glow(0, -22, 50, 0.6 * (1 - self.after() / 0.25))

    @staticmethod
    def particles():
        return spray(1496, 30, 0, 14, (20, 90), (70, 190), 0.1, kind=EMBER, steps=(5, 6, 7), life=(0.4, 0.7))


class FlecheHit(Hit):
    """Fleche: un affondo di fioretto: la lama trapassa il petto avvolta nel fuoco e le fiamme escono dalla schiena come un'ala."""

    SIZE, ORIGIN = (216, 150), (108, 138)
    BITE = 0.09
    SECONDS = 0.95

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        slope = -0.1

        def at(x):
            return CHEST + 2 + x * slope

        head = -100 + 176 * clamp01((t - 0.015) / (self.BITE + 0.02)) ** 1.5
        # Il fuoco che accompagna la lama.
        burn = 1 - clamp01((u - 0.16) / 0.3)
        if burn > 0:
            stream(frame, (-104, at(-104)), (min(head, -8), at(min(head, -8))), 6, 30 * burn, 1.0, 0.0, 0.0, wob=5.0, phase=t * 44, alpha=burn)
        if u >= 0:
            wing = ease_out(u / 0.12) * (1 - clamp01((u - 0.3) / 0.4))
            for k in range(9):
                # L'ala di fiamme dietro la schiena.
                a = -1.15 + 1.75 * k / 8
                far = (62 + 26 * math.sin(math.pi * k / 8) + 5 * math.sin(t * 38 + k * 2)) * wing
                x1, y1 = 16 + math.cos(a) * far, at(16) + math.sin(a) * far
                stream(frame, (14, at(14)), (x1, y1), 15 * wing + 1, 3, 1.0, 0.0, -5.0, alpha=min(1, wing * 2))
            frame.glow(20, at(20), 60, 0.7 * wing)
        # La lama: nascosta dove passa dentro al boss.
        for x0, x1 in ((-104, min(head, -13)), (15, head)):
            if x1 - x0 > 2:
                capsule(frame, x0, at(x0), x1, at(x1), 3.6, 0, GREY, alpha)
                capsule(frame, x0, at(x0), x1, at(x1), 2.3, 6, GREY, alpha)
                capsule(frame, x0, at(x0) - 1, x1, at(x1) - 1, 1.0, 7, MAIN, alpha)
        if head > 18:
            frame.tri(head - 2, at(head) - 3.4, head - 2, at(head) + 3.4, head + 11, at(head + 11), 7, GREY, alpha)
        for x in (-13, 15):
            pop(frame, x, at(x), u, 26, 40.0)

    @staticmethod
    def particles():
        return join(spray(1501, 46, 18, 52, (20, 110), (-40, 150), 0.1, side=130, kind=EMBER, steps=(5, 6, 7), life=(0.35, 0.7)), spray(1502, 16, -14, 52, (40, 120), (-20, 120), 0.09, side=-60))


class FlecheAgainHit(Area):
    """Fleche, i turni dopo: la ferita sul petto riprende fuoco e le fiamme gli corrono sulle spalle."""

    BITE = 0.1
    SECONDS = 0.85
    SPOTS = ((0, -44, 14, 44), (-13, -50, 9, 32), (13, -52, 10, 34), (-22, -66, 8, 26), (21, -68, 8, 28), (-6, -28, 9, 26), (9, -24, 8, 22))

    def draw(self, frame):
        t, u = self.t, self.after()
        end = 1 - clamp01((t - 0.5) / 0.3) ** 1.3
        for k, (x, y, wide, tall) in enumerate(self.SPOTS):
            w = t - 0.03 * k
            if w > 0:
                flame(frame, x, y, wide, tall * ease_out(w / 0.12) * end * (0.88 + 0.2 * math.sin(t * 28 + k * 2.2)), t, k * 1.6)
        gash(frame, -9, CHEST + 9, 9, CHEST - 5, 8 * end, 0, 1.0, 0.0, 1.0, ((1.0, 5), (0.6, 7)))
        pop(frame, 0, CHEST, u, 20, 38.0)

    @staticmethod
    def particles():
        return spray(1506, 28, 0, 56, (20, 80), (40, 170), 0.1, kind=EMBER, steps=(5, 6, 7), life=(0.35, 0.7))


class RiposteHit(Hit):
    """Riposte: tre stoccate velocissime firmano il petto del boss con una Z di fuoco, che resta a bruciare."""

    SIZE, ORIGIN = (176, 136), (88, 126)
    BITE = 0.05
    SECONDS = 1.0
    BEATS = (0.09, 0.18)
    CUTS = ((-30, -84, 30, -82), (29, -81, -29, -27), (-31, -28, 31, -25))

    def draw(self, frame):
        t, alpha = self.t, self.shown()
        for n, (x0, y0, x1, y1) in enumerate(self.CUTS):
            u = self.after(0.09 * n)
            if u < -0.05:
                continue
            head = ease_out((u + 0.05) / 0.06)
            if u < 0.07:
                gash(frame, x0, y0, x1, y1, 15, 0, head)
            else:
                beat = 1 + 0.14 * math.sin(t * 30 + n)
                gash(frame, x0, y0, x1, y1, 11 * beat, 0, 1.0, 0.0, alpha, ((1.0, 3), (0.72, 5), (0.36, 7)))
            pop(frame, x1, y1, u, 16, 28.0, 0.09)
        self.burn(frame, t - 0.3, alpha)

    def burn(self, frame, u, alpha):
        """Le fiammelle lungo la Z."""
        if u <= 0:
            return
        for k in range(12):
            x0, y0, x1, y1 = self.CUTS[k // 4]
            x, y = mix((x0, y0), (x1, y1), 0.12 + 0.25 * (k % 4))
            flame(frame, x, y + 2, 5, 17 * ease_out(u / 0.12) * alpha * (0.8 + 0.3 * math.sin(u * 30 + k * 1.9)), u, k * 1.3)

    @staticmethod
    def particles():
        return join(*[spray(1511 + n, 12, (c[0] + c[2]) / 2, -(c[1] + c[3]) / 2, (40, 130), (-20, 130), 0.05 + 0.09 * n, kind=EMBER, steps=(5, 6, 7), life=(0.3, 0.6)) for n, c in enumerate(RiposteHit.CUTS)])


class RiposteAgainHit(RiposteHit):
    """Riposte, i turni dopo: la Z si riaccende tutta insieme e brucia piu' alta."""

    BITE = 0.1
    SECONDS = 0.8
    BEATS = ()

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        lit = ease_out(t / 0.1)
        for x0, y0, x1, y1 in self.CUTS:
            wide = (10 + 9 * math.exp(-max(u, 0) * 9)) * lit
            gash(frame, x0, y0, x1, y1, wide, 0, 1.0, 0.0, alpha, ((1.0, 3), (0.72, 5), (0.36, 7)))
        self.burn(frame, t, alpha * 1.4)
        if 0 <= u < 0.2:
            frame.glow(0, CHEST, 54, 0.7 * (1 - u / 0.2))

    @staticmethod
    def particles():
        return spray(1516, 30, 0, 54, (30, 110), (0, 150), 0.1, kind=EMBER, steps=(5, 6, 7), life=(0.3, 0.6))


# ---------------------------------------------------------------------------
# Aria
# ---------------------------------------------------------------------------

class DowndraftHit(Area):
    """Downdraft: una colonna di vento cade dal cielo come un maglio, schiaccia il boss e si apre a terra da tutte e due le parti."""

    PREVIEW = "water"
    SIZE, ORIGIN = (216, 196), (108, 184)
    BITE = 0.14
    SECONDS = 0.95

    def draw(self, frame):
        t, u = self.t, self.after()
        front = -186 + 186 * clamp01(t / self.BITE) ** 1.6
        gone = clamp01((u - 0.22) / 0.3)
        if gone < 1:
            # Fili d'aria sottili che scendono avvitandosi.
            for k in range(10):
                run = (t * 3.2 + k * 0.37) % 1.0
                y0 = -186 + (front + 186) * run
                y1 = min(y0 + 44, front)
                if y1 - y0 > 4:
                    x0, x1 = 36 * math.sin(k * 1.9 + run * 2), 36 * math.sin(k * 1.9 + run * 2 + 0.7)
                    capsule(frame, x0, y0, x1, y1, 1.3 if k % 2 else 0.6, 7 if k % 2 else 5, MAIN, 1 - gone)
        for k in range(6):
            # I fronti d'aria, uno dietro l'altro, come colpi di maglio.
            y = front - 30 * k + 250 * max(u, 0)
            if -180 < y < 6 and gone < 1:
                bow(frame, 0, min(y, -2) - 24, 26, (50 - 3 * k) * (1 - 0.3 * gone), 21 - 2 * k, 1 - gone, math.pi / 2, HOT if k == 0 else COOL)
        if u > 0:
            v = clamp01(u / 0.5)
            fade = 1 - clamp01((v - 0.5) / 0.5)
            for side in (-1, 1):
                # Il vento che rotola via lungo il terreno.
                x, r = side * (20 + 66 * ease_out(v)), 11 + 9 * v
                points = []
                for n in range(19):
                    a = math.pi / 2 - side * (n / 18 * 5.4)
                    rr = r * (1 - 0.8 * n / 18)
                    points.append((x + math.cos(a) * rr, -r + 1 + math.sin(a) * rr))
                roll = [(side * 8, 0, *points[0], 3.0)] + chain(points, 4.2, 1.2)
                limbs(frame, roll, ((1.4, 2), (0.0, 5), (-1.8, 7)), fade)
            oval(frame, 0, 0, 20 + 84 * ease_out(v), 4 + 9 * v, 3.5 * fade + 0.5, 6, MAIN, fade)
        pop(frame, 0, -84, u, 34, 54.0, 0.16)

    @staticmethod
    def particles():
        r = Rng(1521)
        out = Emitter()
        for _ in range(44):
            side = r.sign()
            out.add(SPARK, (side * r.range(4, 24), r.range(2, 16), r.range(-8, 8)), (side * r.range(110, 270), r.range(0, 90), r.range(-60, 60)), r.range(0.25, 0.5), step=r.pick([5, 6, 7]), delay=0.14 + r.range(0, 0.1), bounce=False)
        return out


class HeartHit(Hit):
    """Heartpiercer: sul petto del boss si accende il cuore, batte due volte, e un becco sottile come un ago lo spacca a meta'."""

    PREVIEW = "water"
    SIZE, ORIGIN = (216, 150), (108, 138)
    BITE = 0.24
    SECONDS = 1.15

    @staticmethod
    def heart(frame, x, y, size, turn=0.0, keep=0, alpha=1.0):
        """Un cuore; keep: -1 solo la meta' sinistra, 1 solo la destra, 0 intero. Spezzato a zigzag."""
        if size < 1:
            return
        lx, ly = local(frame, x, y, turn)
        sx, sy = lx / size, -ly / size
        for grow, step in ((1.13, 1), (1.0, 4), (0.8, 5)):
            px, py = sx / grow, sy / grow + 0.05
            shape = (px * px + py * py - 1) ** 3 - 1.35 * px * px * py ** 3 <= 0
            if keep:
                crack = 0.16 * (np.abs(np.mod(ly / (size * 0.42), 2.0) - 1.0) - 0.5) * 2
                shape = shape & ((sx - crack) * keep >= 0)
            frame.fill(shape, step, MAIN, alpha)
            if step == 5:
                frame.fill(shape & (np.hypot(sx + 0.48, sy - 0.5) < 0.26), 7, MAIN, alpha)
                if keep:
                    frame.fill(shape & (np.abs(sx - crack) < 0.12), 7, MAIN, alpha)

    def draw(self, frame):
        t, u = self.t, self.after()
        slope = -0.16

        def at(x):
            return CHEST - 2 + x * slope

        if u < 0:
            beat = 1 + 0.24 * (math.exp(-((t - 0.07) / 0.022) ** 2) + math.exp(-((t - 0.16) / 0.022) ** 2))
            self.heart(frame, 0, CHEST, 21 * ease_out(t / 0.06) * beat)
            frame.glow(0, CHEST, 40, 0.35 * beat)
        else:
            fade = 1 - clamp01((u - 0.5) / 0.3)
            open_by = ease_out(u / 0.12)
            for side in (-1, 1):
                self.heart(frame, side * (4 + 15 * open_by + 14 * u), CHEST - 3 * open_by + 115 * u * u, 21, side * (0.22 * open_by + 0.9 * u), side, fade)
        # L'ago: arriva, passa e si porta via tutto.
        head = -108 + 108 * clamp01((t - 0.17) / 0.07) ** 1.4 if u < 0 else min(560 * u, 104)
        if t > 0.17:
            left = 1 - clamp01((u - 0.14) / 0.22)
            tail = max(head - 150, -108)
            if left > 0:
                stream(frame, (tail, at(tail)), (head, at(head)), 1.5, 13 * left, 1.0, 0.0, 0.0, ((1.0, 2), (0.66, 5), (0.34, 7)), alpha=min(1, left * 2))
                frame.tri(head - 26, at(head - 26) - 5 * left, head - 26, at(head - 26) + 5 * left, head + 4, at(head + 4), 7, GREY, left)
        if 0 <= u < 0.3:
            for k in range(3):
                v = clamp01((u - 0.03 * k) / 0.27)
                x = 14 + 26 * k
                oval(frame, x, at(x), 3 + 9 * v, 8 + 26 * v, 3 * (1 - v) + 0.5, 6, MAIN, 1 - v)
        pop(frame, 0, CHEST, u, 34, 50.0, 0.14)

    @staticmethod
    def particles():
        return join(spray(1531, 40, 6, 54, (20, 110), (-30, 150), 0.24, side=130), spray(1532, 20, 0, 54, (50, 140), (-20, 160), 0.24))


# ---------------------------------------------------------------------------
# Fulmine e metallo
# ---------------------------------------------------------------------------

class SkyboltHit(Area):
    """Skybolt: una saetta intera, larga e a spigoli, cade dal cielo e si pianta nel boss fino a terra."""

    SIZE, ORIGIN = TALL["SIZE"], TALL["ORIGIN"]
    BITE = 0.09
    SECONDS = 0.85
    # La sagoma, dalla punta in su: (x, y) coi due bordi.
    EDGE = ((0, 0), (24, -58), (10, -60), (32, -112), (16, -114), (40, -176), (2, -176), (-16, -98), (0, -97), (-12, -42), (3, -43))

    def draw(self, frame):
        t, u = self.t, self.after()
        drop = -190 * (1 - clamp01(t / self.BITE)) ** 1.5
        gone = clamp01((u - 0.3) / 0.26)
        beat = int(t * 30) // 2
        flick = 1.0 if u < 0.3 else (0.0 if beat % 2 else 1.0)
        if gone < 1:
            shake = 1.6 * math.sin(t * 110) if 0 < u < 0.16 else 0
            for grow, step in ((3.4, 3), (0.0, 5), (-3.2, 7)):
                self.shape(frame, -4 + shake, -2 + drop, grow, step, (1 - gone) * max(flick, 0.35))
        if u >= 0:
            fade = 1 - clamp01((u - 0.25) / 0.3)
            for k in range(6):
                # La corrente che scappa sul corpo e a terra.
                side = -1 if k % 2 else 1
                state = np.random.RandomState(1541 + k + beat * 7)
                y = (-70, -58, -36, -30, -4, -4)[k]
                far = (34, 36, 40, 38, 78, 84)[k]
                lightning(frame, 1550 + k + beat * 5, 0, y, side * far, y + state.uniform(-14, 10) * (k < 4), 5.0, 6, 1.7, fade)
            if u < 0.34:
                v = u / 0.34
                oval(frame, 0, 0, 16 + 76 * v, 4 + 11 * v, 4 * (1 - v) + 0.6, 6, MAIN, 1 - v)
                frame.glow(0, CHEST, 84, 0.9 * (1 - v))
        pop(frame, 0, CHEST - 6, u, 38, 60.0, 0.15)
        pop(frame, 0, -3, u, 26, 40.0)

    def shape(self, frame, x, y, grow, step, alpha):
        points = [(x + a, y + b) for a, b in self.EDGE]
        px, py = frame.px, frame.py
        inside = np.zeros_like(px, dtype=bool)
        near = np.full_like(px, 999.0, dtype=float)
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
            crossing = ((ay > py) != (by > py)) & (px < (bx - ax) * (py - ay) / ((by - ay) or 0.001) + ax)
            inside ^= crossing
            length = (bx - ax) ** 2 + (by - ay) ** 2
            v = np.clip(((px - ax) * (bx - ax) + (py - ay) * (by - ay)) / length, 0, 1)
            near = np.minimum(near, np.hypot(px - ax - v * (bx - ax), py - ay - v * (by - ay)))
        depth = np.where(inside, near, -near)
        frame.fill(depth >= -grow, step, MAIN, alpha)

    @staticmethod
    def particles():
        return join(spray(1561, 44, 0, 54, (70, 210), (-20, 210), 0.09, life=(0.2, 0.5)), spray(1562, 30, 0, 4, (80, 220), (50, 190), 0.09, life=(0.2, 0.5)))


class FuseHit(Hit):
    """Blow a Fuse: la corrente si avvolge al boss come il filo di un fusibile, diventa bianca, e salta tutto."""

    SIZE, ORIGIN = (216, 160), (108, 146)
    BITE = 0.07
    SECONDS = 1.15
    BEATS = (0.26,)

    def draw(self, frame):
        t, u = self.t, self.after()
        blow = self.after(0.26)
        beat = int(t * 30) // 2
        if blow < 0:
            hot = clamp01(u / 0.26)
            bands = ((1.0, 3), (0.72, 5), (0.4, 7)) if hot < 0.6 else ((1.0, 5), (0.8, 7), (0.4, 7))
            for n in range(5):
                late = t - 0.035 * n
                if late > 0:
                    coil(frame, -14 - 17 * n, 40 - 5 * hot, 9, 12 + 5 * hot, 0.55 + late * 5, 0.92 * clamp01(late / 0.1), 1.0, bands)
            for k in range(4):
                state = np.random.RandomState(1571 + beat * 5 + k)
                side = -1 if k % 2 else 1
                y = state.uniform(-90, -10)
                lightning(frame, 1580 + beat * 3 + k, side * 34, y, side * state.uniform(48, 66), y + state.uniform(-16, 16), 4.0, 4, 1.3)
            frame.glow(0, CHEST, 60, 0.2 + 0.7 * hot)
            pop(frame, -20, CHEST, u, 20, 34.0)
            return
        fade = 1 - clamp01((blow - 0.18) / 0.26)
        state = np.random.RandomState(1590)
        smoke = []
        for k in range(15):
            a = state.uniform(0, math.tau)
            v = clamp01(blow / 0.75)
            smoke.append((math.cos(a) * 40 * ease_out(v), CHEST + math.sin(a) * 34 * ease_out(v) - 30 * v, state.uniform(9, 16) * math.sin(math.pi * clamp01(0.2 + 0.8 * v)) ** 0.6))
        puffs(frame, smoke, (0, 1, 2, 3), 0.85, GREY)
        if fade > 0:
            for k in range(13):
                a = math.tau * k / 13 + 0.2
                near, far = 8 + 90 * blow, 56 + 34 * ease_out(blow / 0.2) + (14 if k % 2 else 0)
                lightning(frame, 1600 + k + beat * 3, math.cos(a) * near, CHEST + math.sin(a) * near, math.cos(a) * far, CHEST + math.sin(a) * far * 0.86, 7.0, 6, 3.0 * fade + 0.4, fade)
        if blow < 0.11:
            frame.disc(0, CHEST, 48 * (1 - blow / 0.11) + 6, 7)
        if blow < 0.36:
            v = blow / 0.36
            oval(frame, 0, CHEST, 26 + 72 * v, 26 + 56 * v, 5 * (1 - v) + 0.8, 6, MAIN, 1 - v)
            frame.glow(0, CHEST, 96, 1 - v)
        for n in range(5):
            # I pezzi del filo che cadono.
            a = math.tau * n / 5 + 0.5
            x, y = math.cos(a) * 90 * blow, CHEST + math.sin(a) * 70 * blow + 210 * blow * blow
            spin = a + blow * 9
            capsule(frame, x - math.cos(spin) * 8, y - math.sin(spin) * 8, x + math.cos(spin) * 8, y + math.sin(spin) * 8, 2.2, 5, MAIN, 1 - clamp01((blow - 0.35) / 0.2))

    @staticmethod
    def particles():
        return join(spray(1611, 16, -18, 52, (40, 130), (-20, 140), 0.07, life=(0.15, 0.35)), spray(1612, 74, 0, 52, (90, 270), (-60, 250), 0.33, life=(0.25, 0.6), size=(1, 1, 2)))


def caltrop(frame, x, y, size, turn=0.0, alpha=1.0, glint=False):
    """Un tribolo: quattro punte, una sempre in su."""
    c, s = math.cos(turn), math.sin(turn)
    for grow, step, ramp in ((1.5, 0, GREY), (0.0, 5, GREY)):
        for ax, ay in ((-0.95, 0.55), (0.95, 0.5), (0.25, 0.75), (0.0, -1.25)):
            tx, ty = ax * size, ay * size
            length = math.hypot(tx, ty)
            nx, ny = -ty / length, tx / length
            w = size * 0.27 + grow
            ex, ey = tx * (1 + grow / length), ty * (1 + grow / length)
            pts = [(nx * w, ny * w), (-nx * w, -ny * w), (ex, ey)]
            pts = [(x + a * c - b * s, y + a * s + b * c) for a, b in pts]
            frame.tri(*pts[0], *pts[1], *pts[2], step, ramp, alpha)
    for ax, ay in ((-0.95, 0.55), (0.0, -1.25)):
        # Il filo in luce.
        frame.line(x - 1, y, x + (ax * c - ay * s) * size * 0.95 - 1, y + (ax * s + ay * c) * size * 0.95, 7, GREY, alpha)
    if glint:
        star(frame, x - size * 1.25 * -s, y - size * 1.25 * c, 7, 7, MAIN, alpha)


class CaltropsHit(Area):
    """Caltrops: una manciata di triboli grandi come teste piove attorno ai piedi del boss e resta piantata a punte in su."""

    PREVIEW = "water"
    BITE = 0.2
    SECONDS = 1.2
    SPOTS = ((-64, -3, 15), (-34, -6, 13), (-46, 7, 18), (-14, 6, 17), (12, -5, 13), (20, 8, 18), (44, -4, 14), (54, 7, 17), (74, -1, 14))

    def draw(self, frame):
        t, alpha = self.t, self.shown()
        order = sorted(range(9), key=lambda k: self.SPOTS[k][1])
        for k in order:
            x, y, size = self.SPOTS[k]
            late = 0.028 * ((k * 5) % 9)
            v = clamp01((t - late) / 0.17)
            if t < late:
                continue
            u = t - late - 0.17
            hop = 9 * math.sin(math.pi * clamp01(u / 0.12)) if u > 0 else 0
            px = x - (1 - v) * (60 + x * 0.3)
            py = y - size * 0.7 - 96 * math.sin(math.pi * (0.5 + 0.5 * v)) * (1 - v * 0.0) - hop
            ellipse(frame, px, y, size * 0.9, 2.4, 0, 0.5 * alpha * v, GREY)
            caltrop(frame, px, py, size, (1 - v) * 7 + (0.3 * math.sin(clamp01(u / 0.12) * math.pi) if u > 0 else 0), alpha, 0.3 + 0.05 * k < t < 0.42 + 0.05 * k)
            pop(frame, x, y - 2, u, 8, 14.0, 0.08)

    @staticmethod
    def particles():
        return join(*[spray(1621 + k, 4, x, 2, (30, 100), (50, 130), 0.17 + 0.028 * ((k * 5) % 9), ramp=GREY, life=(0.2, 0.4)) for k, (x, _y, _size) in enumerate(CaltropsHit.SPOTS)])


class CaltropsPrickHit(Area):
    """Caltrops quando il boss attacca: ci mette il piede e tre punte gli entrano nelle gambe."""

    PREVIEW = "water"
    BITE = 0.03
    SECONDS = 0.45
    FADE = 0.16

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        up = ease_out((self.t + 0.01) / 0.04)
        for k, (x, y, tall, lean) in enumerate(((-24, 5, 34, 5), (0, 8, 44, -3), (24, 5, 32, -6))):
            for grow, step in ((1.6, 0), (0.0, 4)):
                frame.tri(x - 6 - grow, y + grow, x + 6 + grow, y + grow, x + lean, y - tall * up - grow * 2, step, GREY, alpha)
            frame.tri(x - 6, y, x - 1, y, x + lean, y - tall * up, 7, GREY, alpha)
            pop(frame, x + lean, y - tall, u - 0.02 * k, 15, 24.0, 0.1)

    @staticmethod
    def particles():
        return spray(1631, 20, 0, 26, (50, 150), (20, 150), 0.03, life=(0.2, 0.4))


# ---------------------------------------------------------------------------
# Corruzione e corpo
# ---------------------------------------------------------------------------

class GraveHit(Area):
    """Grave Burst: un teschio alto quanto il boss sale da terra a bocca aperta, lo morde e scoppia in mille ossa."""

    SIZE, ORIGIN = (216, 180), (108, 164)
    BITE = 0.2
    SECONDS = 1.15
    BEATS = (0.16,)

    def draw(self, frame):
        t, u = self.t, self.after()
        burst = self.after(0.16)
        ellipse(frame, 0, 2, 58 * ease_out(t / 0.12), 10, 0, 1 - clamp01((t - 0.8) / 0.3))
        oval(frame, 0, 2, 58 * ease_out(t / 0.12), 10, 3.5, 5, MAIN, 1 - clamp01((t - 0.8) / 0.3))
        if burst < 0:
            rise = ease_out(t / 0.15)
            shut = clamp01((t - 0.14) / 0.06) ** 2
            self.skull(frame, 0, -58 + 96 * (1 - rise) + (1.6 * math.sin(t * 100) if u > 0 else 0), 1 - shut)
            for x in (-26, 0, 26):
                pop(frame, x, -34, u, 18, 30.0)
            return
        fade = 1 - clamp01((burst - 0.4) / 0.3)
        state = np.random.RandomState(1641)
        for k in range(13):
            a = math.tau * k / 13 + state.uniform(-0.2, 0.2)
            force = state.uniform(90, 170)
            x, y = math.cos(a) * (16 + force * burst), -54 + math.sin(a) * (16 + force * burst * 0.8) + 170 * burst * burst
            spin, size = a + burst * state.uniform(-11, 11), state.uniform(6, 11)
            dx, dy = math.cos(spin) * size, math.sin(spin) * size
            # Un osso: l'asta e le due teste doppie.
            for grow, step in ((1.4, 1), (0.0, 7)):
                capsule(frame, x - dx, y - dy, x + dx, y + dy, 2.0 + grow, step, GREY, fade)
                for way in (-1, 1):
                    for off in (-1, 1):
                        frame.disc(x + way * dx - off * dy * 0.3, y + way * dy + off * dx * 0.3, 2.7 + grow, step, GREY, fade)
        balls = []
        for k in range(16):
            a = state.uniform(0, math.tau)
            v = clamp01(burst / 0.6)
            balls.append((math.cos(a) * 52 * ease_out(v), -52 + math.sin(a) * 44 * ease_out(v) - 24 * v, state.uniform(11, 18) * (1 - v) ** 0.6))
        puffs(frame, balls, (1, 2, 4, 6), 0.9)
        if burst < 0.32:
            v = burst / 0.32
            oval(frame, 0, -52, 26 + 68 * v, 26 + 60 * v, 6 * (1 - v) + 1, 6, MAIN, 1 - v)
        pop(frame, 0, -52, burst, 44, 70.0, 0.16)

    @staticmethod
    def skull(frame, x, y, gape):
        """Il teschio, col centro in (x, y); gape: quanto e' aperta la bocca."""
        jaw = y + 34 + 20 * gape
        for grow, step in ((2.2, 1), (0.0, 5)):
            frame.fill(np.hypot((frame.px - x) / (25 + grow), (frame.py - jaw) / (13 + grow)) ** 2.0 <= 1, step, GREY)
        frame.fill(np.hypot((frame.px - x) / 19, (frame.py - jaw + 6) / 9) <= 1, 0, GREY)
        for grow, step in ((2.2, 1), (0.0, 6)):
            frame.disc(x, y - 10, 38 + grow, step, GREY)
            frame.fill((np.abs(frame.px - x) <= 24 + grow) & (np.abs(frame.py - y - 18) <= 13 + grow), step, GREY)
        frame.fill((np.hypot(frame.px - x + 7, frame.py - y + 17) <= 27), 7, GREY)
        frame.fill((np.hypot(frame.px - x, frame.py - y + 10) <= 38) & (np.hypot(frame.px - x + 9, frame.py - y + 16) > 40), 4, GREY)
        for side in (-1, 1):
            # Gli occhi: buchi inclinati con la brace dentro.
            ex, ey = frame.px - x - side * 15, frame.py - y + 3
            tilt = ey - side * ex * 0.25
            frame.fill(np.hypot(ex / 11, tilt / 10) <= 1, 0, GREY)
            frame.disc(x + side * 14, y - 2, 5.0, 5, MAIN)
            frame.disc(x + side * 14, y - 2, 2.6, 7, MAIN)
        frame.tri(x - 5, y + 16, x + 5, y + 16, x, y + 6, 0, GREY)
        for k in range(7):
            tx = x - 21 + 7 * k
            for base, way in ((y + 29, 1), (jaw + 2, -1)):
                frame.tri(tx - 3.8, base, tx + 3.8, base, tx, base + way * 13, 1, GREY)
                frame.tri(tx - 2.8, base, tx + 2.8, base, tx, base + way * 11, 7, GREY)

    @staticmethod
    def particles():
        return join(spray(1651, 34, 0, 6, (40, 140), (80, 230), 0.04, kind=GRIT, steps=(1, 2, 3), size=(1, 2), life=(0.4, 0.7)), spray(1652, 56, 0, 54, (70, 220), (-20, 230), 0.36, kind=EMBER, steps=(4, 5, 6, 7), life=(0.4, 0.8)))


class EvilEyeHit(Shot):
    """Evil Eye: il malocchio: lo sguardo tocca il boss e sul suo corpo si aprono sei occhi, uno dopo l'altro, che poi lampeggiano insieme."""

    BITE = 0.12
    SECONDS = 1.2
    BEATS = (0.52,)
    EYES = ((0, -54, 19, 0.0), (-19, -78, 12, 0.07), (20, -74, 13, 0.12), (-22, -32, 12, 0.17), (22, -34, 13, 0.22), (2, -14, 10, 0.27))

    def draw(self, frame):
        t, u = self.t, self.after()
        gone = clamp01((u - 0.1) / 0.12)
        if gone < 1:
            v = self.flight()
            for n in range(3):
                # Lo sguardo: anelli che volano dal mostro.
                w = v - 0.22 * n
                if w > 0:
                    x, y = mix(MUZZLE, (0, CHEST), w)
                    oval(frame, x, y, 3 + 5 * w, 7 + 12 * w, 3.0, 7 if n == 0 else 5, MAIN, 1 - gone)
            stream(frame, MUZZLE, (0, CHEST), 2, 7, v, 0.0, 0.0, ((1.0, 3), (0.5, 6)), alpha=0.8 * (1 - gone))
        close = clamp01((u - 0.72) / 0.16)
        flash = math.exp(-((u - 0.55) / 0.05) ** 2)
        for k, (x, y, size, late) in enumerate(self.EYES):
            w = u - late
            if w <= 0:
                continue
            lid = ease_out(w / 0.11) * (1 - close)
            blink = 1 - 0.9 * math.exp(-((u - 0.44) / 0.025) ** 2)
            self.eye(frame, x, y, size * (1 + 0.18 * flash), lid * blink, flash, t)
            pop(frame, x, y, w, size * 0.9, size * 1.8, 0.08)
        if u > 0.5 and close < 1:
            left = 1 - clamp01((u - 0.5) / 0.3)
            oval(frame, 0, CHEST, 30 + 44 * (1 - left), 48 + 40 * (1 - left), 4 * left + 0.6, 6, MAIN, left)
            frame.glow(0, CHEST, 78, 0.8 * left)

    @staticmethod
    def eye(frame, x, y, size, lid, flash, clock):
        """Un occhio a mandorla con la pupilla a fessura; lid: quanto e' aperto."""
        if lid < 0.04:
            capsule(frame, x - size, y, x + size, y, 1.6, 5)
            return
        dx, dy = (frame.px - x) / size, frame.py - y
        curve = np.clip(1 - dx * dx, 0, 1)
        for grow, step, ramp in ((3.4, 1, MAIN), (1.4, 5, MAIN), (0.0, 7, GREY)):
            wide = np.abs(frame.px - x) <= size + grow
            frame.fill(wide & (np.abs(dy) <= size * 0.62 * lid * curve + grow), step, ramp)
        inside = np.abs(dy) <= size * 0.62 * lid * curve
        look = size * 0.12 * math.sin(clock * 9)
        iris = np.hypot(frame.px - x - look, dy)
        frame.fill(inside & (iris <= size * 0.52), 3)
        frame.fill(inside & (iris <= size * 0.43), 7 if flash > 0.5 else 5)
        frame.fill(inside & (np.hypot((frame.px - x - look) / (size * 0.13), dy / (size * 0.46)) <= 1), 0, GREY)
        frame.fill(inside & (np.hypot(frame.px - x - look + size * 0.2, dy + size * 0.2) <= size * 0.11), 7, GREY)
        for k in (-1, 0, 1):
            # Le ciglia, come spine.
            bx = x + k * size * 0.5
            top = y - size * 0.62 * lid * (1 - 0.25 * k * k) - 2
            frame.tri(bx - 1.8, top, bx + 1.8, top, bx + k * size * 0.3, top - size * 0.42, 4)

    @staticmethod
    def particles():
        return join(*[spray(1661 + k, 5, x, -y, (30, 100), (-20, 110), 0.12 + late, life=(0.25, 0.5)) for k, (x, y, _size, late) in enumerate(EvilEyeHit.EYES)], spray(1668, 30, 0, 54, (60, 170), (-30, 170), 0.64))


REST_HITS = {
    "air/downdraft": ("downdraft_hit", DowndraftHit, "PRESS"),
    "body/evil_eye": ("evil_eye_hit", EvilEyeHit, "TWIST"),
    "corruption/grave_burst": ("grave_hit", GraveHit, "SQUEEZE"),
    "earth/boulder_toss": ("boulder_hit", BoulderHit, "PUSH"),
    "earth/ground_pound": ("pound_hit", PoundHit, "TRIP"),
    "earth/upheaval": ("upheaval_hit", UpheavalHit, "TRIP"),
    "fire/blaze_trail": ("blaze_trail_hit", BlazeTrailHit, "PUSH"),
    "fire/flare": ("flare_hit", FlareHit, "SHOCK"),
    "fire/powder_keg": ("keg_hit", KegHit, "PUSH"),
    "lightning/skybolt": ("skybolt_hit", SkyboltHit, "SHOCK"),
    "metal/caltrops": ("caltrops_hit", CaltropsHit, "SHOCK"),
    "signatures/blow_a_fuse": ("fuse_hit", FuseHit, "SHOCK"),
    "signatures/fault_line": ("fault_hit", FaultHit, "TRIP"),
    "signatures/fleche": ("fleche_hit", FlecheHit, "PUSH"),
    "signatures/heartpiercer": ("heart_hit", HeartHit, "PUSH"),
    "signatures/riposte": ("riposte_hit", RiposteHit, "SHOCK"),
    "signatures/undermine": ("undermine_hit", UndermineHit, "PRESS"),
}
# Gli altri momenti: campo della versione da duello -> mossa -> disegno.
class BacklashHit(Hit):
    """Backlash: le piastre del guscio, cariche di quello che hanno fermato, tornano addosso al boss una dopo l'altra e scoppiano tutte insieme."""

    BITE = 0.2
    SECONDS = 0.85
    PREVIEW = "plain"
    # Da dove arriva ogni piastra e dove si pianta.
    PLATES = ((-88, -58, -20, -74), (-94, -20, -26, -46), (-80, -96, -2, -84), (-90, 0, -14, -26), (-70, -34, 4, -56), (-96, -74, -16, -60))

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        for n, (x0, y0, x1, y1) in enumerate(self.PLATES):
            late = 0.018 * n
            k = clamp01((self.t - late) / (self.BITE - 0.03)) ** 1.6
            if k <= 0.0:
                continue
            x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k
            fly = 0.0
            if u > 0.12:
                # Poi rimbalzano via.
                fly = clamp01((u - 0.12) / 0.4)
                x += (-26 - 7 * n) * ease_out(fly)
                y += 10 * n % 17 - 34 * math.sin(fly * 2.4)
            show = min(alpha, 1.0, (1.0 - fly) * 1.8)
            size = 14.0 if n % 2 else 17.0
            if k < 1.0:
                capsule(frame, x - (x1 - x0) * 0.3, y - (y1 - y0) * 0.3, x, y, 3.4, 4, MAIN, 0.8 * k)
                capsule(frame, x - (x1 - x0) * 0.2, y - (y1 - y0) * 0.2, x, y, 1.4, 7, MAIN, k)
            scute(frame, x, y, size, size * 0.85, 0.5 * n + k * 3.0 + fly * 5.0, (1, 3, 6), show)
        if u >= 0.0:
            k = clamp01(u / 0.3)
            oval(frame, -4, CHEST, 14 + 38 * ease_out(k), 16 + 42 * ease_out(k), 6.0 * (1.0 - k), 5, MAIN, 1.0 - k)
        for x, y in ((-16, CHEST - 18), (-20, CHEST + 14), (2, CHEST)):
            pop(frame, x, y, u, 24, 40.0, 0.16)

    @staticmethod
    def particles():
        return join(spray(641, 34, -8, 52, (70, 200), (-30, 180), BacklashHit.BITE, side=50), spray(642, 18, -10, 50, (40, 120), (30, 150), BacklashHit.BITE, GRIT, GREY, (3, 4, 5), side=-30, life=(0.35, 0.65), size=(1, 2)))


REST_MOMENTS = {
    "again_sheet": {
        "fire/blaze_trail": ("blaze_again_hit", BlazeAgainHit, None),
        "signatures/fleche": ("fleche_again_hit", FlecheAgainHit, None),
        "signatures/riposte": ("riposte_again_hit", RiposteAgainHit, None),
        "body/backlash": ("backlash_hit", BacklashHit, None),
    },
    "lay_sheet": {"fire/powder_keg": ("keg_lay_hit", KegLayHit, None)},
    "answer_sheet": {"metal/caltrops": ("caltrops_prick_hit", CaltropsPrickHit, None), "signatures/riposte": ("riposte_hit", RiposteHit, None)},
}
