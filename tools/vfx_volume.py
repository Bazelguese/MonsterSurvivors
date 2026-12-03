"""Effetti a volume vero (prototipo), per il forno.

Un effetto a volume non e' un filmato solo: e' fatto di tre parti che il gioco
rimette insieme nello spazio, cosi' regge con qualunque camera.
- A TERRA: un foglio visto dall'alto (anelli, crepe, bruciature, luce), che il
  gioco stende davvero sul terreno.
- IN PIEDI: un foglio con le cose che hanno una forma (lampo, saetta, masso),
  che il gioco tiene sempre girato verso la camera.
- CHE VOLA: scintille, sassi, palle di fuoco, fumo. Qui non si disegnano: si
  scrive da dove partono e con che spinta, e il gioco le fa volare davvero,
  ognuna con la sua altezza.

Misure in pixel (16 = un'unita'). Nello spazio: x a destra, h in alto,
z verso chi guarda.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_lines import Effect, bolt, rock, star, zigzag

VOLUME_DIR = DATA_DIR / "volumes"

FLAG_SMOKES = 1     # una palla di fuoco che finendo diventa fumo
FLAG_SHADOW = 2     # fa ombra a terra
FLAG_NO_BOUNCE = 4  # non rimbalza: sparisce in volo


class Emitter:
    """L'elenco delle cose che volano di un effetto."""

    def __init__(self):
        self.items = []

    def add(self, kind, pos, vel, life, size=1.0, ramp=MAIN, step=7, delay=0.0, smokes=False, shadow=False, bounce=True):
        flags = (FLAG_SMOKES if smokes else 0) | (FLAG_SHADOW if shadow else 0) | (0 if bounce else FLAG_NO_BOUNCE)
        self.items.append((kind, pos, vel, life, size, ramp, step, delay, flags))


def around(rng, low=0.0, high=math.tau):
    return rng.range(low, high)


def cracks_flat(frame, seed, reach, count, alpha, ramp=GREY, bright=2):
    """Crepe a raggiera viste dall'alto."""
    state = np.random.RandomState(seed)
    for _ in range(count):
        angle = state.uniform(0, math.tau)
        length = reach * state.uniform(0.45, 0.95)
        frame.line(0, 0, math.cos(angle) * length, math.sin(angle) * length, lambda u: bright - int(u * 2), ramp, alpha)


# ---------------------------------------------------------------------------
# Scoppio
# ---------------------------------------------------------------------------

class BlastGround(Effect):
    """Scoppio, la parte a terra: lampo, anello che corre, bruciatura con le crepe, luce."""

    SIZE = (128, 128)
    ORIGIN = (64, 64)
    SECONDS = 1.8
    RADIUS = 2.5
    FLAT = True

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        scorch = 1.0 - min(max((t - 1.0) / 0.7, 0.0), 1.0)
        if t > 0.05:
            frame.disc(0, 0, reach * 0.6, 1, GREY, 0.75 * scorch, 1.0)
            frame.disc(0, 0, reach * 0.34, 0, GREY, 0.9 * scorch, 1.0)
            cracks_flat(frame, 71, reach * 0.9, 9, scorch)
        k = t / 0.45
        if k < 1.0:
            radius = reach * (0.3 + 0.75 * ease_out(k))
            frame.ring(0, 0, radius, max(1.0, 5.0 * (1.0 - k)), 6 if k < 0.35 else 5 if k < 0.7 else 3, MAIN, min(1.0, (1.0 - k) * 1.8), 1.0)
        if t < 0.06:
            frame.disc(0, 0, reach * 0.55, 7, MAIN, 1.0, 1.0)
            frame.glow(0, 0, reach * 1.5, 0.9)
        frame.glow(0, 0, reach * 1.2, 0.5 * max(0.0, 1.0 - t / 0.6) ** 2)
        frame.glow(0, 0, reach * 1.0, 0.2 * max(0.0, 1.0 - t / 1.1))


class BlastBody(Effect):
    """Scoppio, la parte in piedi: il fotogramma bianco e i raggi del primo istante."""

    SIZE = (128, 120)
    ORIGIN = (64, 92)
    SECONDS = 0.3
    RADIUS = 2.5

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        if t < 0.05:
            frame.disc(0, -10, reach * 0.55, 6, MAIN)
            frame.disc(0, -10, reach * 0.44, 7, MAIN)
            frame.glow(0, -12, reach * 1.4, 0.8)
        elif t < 0.11:
            shrink = 1.0 - (t - 0.05) / 0.06
            frame.disc(0, -10, reach * 0.4 * shrink + 2, 7, MAIN, 0.5 + 0.5 * shrink)
        if t < 0.22:
            rays(frame, 0, -10, reach * 1.2 * (1.0 - t / 0.22) ** 0.6 + 6, 1.0 - t / 0.22, 5, 12)
        frame.glow(0, -12, reach * 1.1, 0.4 * max(0.0, 1.0 - t / 0.3) ** 2)


class Blast3D:
    """Scoppio: palle di fuoco che salgono e diventano fumo, scintille e sassi in ogni direzione."""

    RADIUS = 2.5
    # La luce sulle figure vicine: forza, fin dove arriva (in raggi dell'effetto), ritardo e durata.
    LIGHT = (0.9, 2.3, 0.0, 0.5)
    GROUND = "blast3d_ground"
    BODY = "blast3d_body"

    @staticmethod
    def particles():
        r = Rng(11)
        out = Emitter()
        reach = Blast3D.RADIUS * PPU
        # Il cuore dello scoppio: poche palle grandi, che durano poco.
        for _ in range(6):
            out.add(FIRE, (r.range(-3, 3), 8 + r.range(-3, 3), r.range(-3, 3)), (r.range(-10, 10), r.range(4, 18), r.range(-10, 10)),
                    r.range(0.2, 0.32), r.range(reach * 0.2, reach * 0.27), WARM, shadow=True)
        # La nuvola: una cupola di palle che si allarga e sale.
        for _ in range(22):
            turn = around(r)
            lift = r.range(0.1, 1.1)
            away = r.range(0, reach * 0.42)
            speed = r.range(20, 90)
            out.add(FIRE, (math.cos(turn) * away * math.cos(lift), 6 + away * math.sin(lift) * 0.6, math.sin(turn) * away * math.cos(lift)),
                    (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) * 0.55 + 12, math.sin(turn) * speed * math.cos(lift)),
                    r.range(0.4, 0.8), r.range(reach * 0.1, reach * 0.19), WARM, smokes=r.chance(0.6), shadow=True)
        # Scintille: in ogni direzione, cadono e rimbalzano.
        for _ in range(80):
            turn = around(r)
            lift = r.range(-0.1, 1.3)
            speed = r.range(120, 380)
            out.add(SPARK, (0, 8, 0), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) * 0.8 + 60, math.sin(turn) * speed * math.cos(lift)), r.range(0.2, 0.6))
        # Braci che restano nell'aria.
        for _ in range(26):
            turn = around(r)
            speed = r.range(20, 110)
            out.add(EMBER, (math.cos(turn) * reach * 0.3, 8 + r.range(0, reach * 0.25), math.sin(turn) * reach * 0.3),
                    (math.cos(turn) * speed, r.range(20, 90), math.sin(turn) * speed), r.range(0.8, 1.5), step=5, bounce=False)
        # Polvere che corre a terra tutto attorno.
        for k in range(18):
            turn = math.tau * k / 18 + r.range(-0.15, 0.15)
            speed = r.range(60, 150)
            out.add(DUST, (math.cos(turn) * reach * 0.2, r.range(1, 5), math.sin(turn) * reach * 0.2), (math.cos(turn) * speed, r.range(2, 12), math.sin(turn) * speed),
                    r.range(0.6, 1.1), r.range(4, 7), GREY)
        # Sassi sparati in alto.
        for _ in range(34):
            turn = around(r)
            lift = r.range(0.5, 1.5)
            speed = r.range(110, 300)
            out.add(GRIT, (r.range(-6, 6), 1, r.range(-6, 6)), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift), math.sin(turn) * speed * math.cos(lift)),
                    r.range(0.6, 1.2), r.pick([1, 1, 2]), GREY, step=r.pick([3, 4, 5]), shadow=True)
        return out


# ---------------------------------------------------------------------------
# Sasso lanciato
# ---------------------------------------------------------------------------

BOULDER_FALL = 0.22


class BoulderGround(Effect):
    """Sasso lanciato, la parte a terra: l'ombra che cresce, poi cratere, crepe e anello."""

    SIZE = (128, 128)
    ORIGIN = (64, 64)
    SECONDS = 1.0
    RADIUS = 2.5
    FLAT = True
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        if t < BOULDER_FALL:
            k = (t / BOULDER_FALL) ** 2
            frame.disc(0, 0, reach * 0.25 + reach * 0.25 * k, 0, GREY, 0.35 + 0.4 * k, 1.0)
            return
        u = t - BOULDER_FALL
        crater = 1.0 - min(max((u - 0.45) / 0.3, 0.0), 1.0)
        frame.disc(0, 0, reach * 0.6, 1, GREY, 0.7 * crater, 1.0)
        frame.disc(0, 0, reach * 0.36, 0, GREY, 0.85 * crater, 1.0)
        cracks_flat(frame, 41, reach * 0.98, 10, crater)
        k = u / 0.4
        if k < 1.0:
            frame.ring(0, 0, reach * (0.2 + 0.85 * ease_out(k)), max(1.0, 5.0 * (1.0 - k)), 5 if k < 0.4 else 3, MAIN, min(1.0, (1.0 - k) * 1.6), 1.0)
        if u < 0.05:
            frame.disc(0, 0, reach * 0.42, 7, MAIN, 1.0, 1.0)
            frame.glow(0, 0, reach * 1.3, 0.7)
        frame.glow(0, 0, reach, 0.25 * max(0.0, 1.0 - u / 0.4))


class BoulderBody(Effect):
    """Sasso lanciato, la parte in piedi: il masso che cade girando, e il lampo dell'urto."""

    SIZE = (72, 176)
    ORIGIN = (36, 164)
    SECONDS = 0.3
    RADIUS = 2.5
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        if t < BOULDER_FALL:
            k = (t / BOULDER_FALL) ** 2
            y = -130 * (1.0 - k) - 12
            for off in (-7, 1, 8):
                frame.line(off, y - 44 - abs(off), off, y - 18, lambda u: 1 + int(u * 2.5), MAIN, 0.7)
            rock(frame, 0, y, 17, t * 7.0)
        elif t < BOULDER_FALL + 0.05:
            frame.disc(0, -6, 16, 7, MAIN, 1.0, 0.8)
            frame.glow(0, -6, 30.0, 0.6)


class Boulder3D:
    """Sasso lanciato: all'urto pezzi di roccia e sassolini schizzano in ogni direzione, la polvere corre a terra."""

    RADIUS = 2.5
    # La luce sulle figure vicine: forza, fin dove arriva (in raggi dell'effetto), ritardo e durata.
    LIGHT = (0.45, 1.6, BOULDER_FALL, 0.3)
    GROUND = "boulder3d_ground"
    BODY = "boulder3d_body"

    @staticmethod
    def particles():
        r = Rng(223)
        out = Emitter()
        reach = Boulder3D.RADIUS * PPU
        for k in range(8):
            turn = math.tau * k / 8 + r.range(-0.3, 0.3)
            speed = r.range(70, 130)
            out.add(GRIT, (r.range(-5, 5), 8, r.range(-5, 5)), (math.cos(turn) * speed, r.range(110, 190), math.sin(turn) * speed),
                    r.range(0.7, 0.75), r.pick([3, 4, 4, 5]), MAIN, step=r.pick([4, 5]), delay=BOULDER_FALL, shadow=True)
        for _ in range(40):
            turn = around(r)
            lift = r.range(0.4, 1.5)
            speed = r.range(90, 260)
            out.add(GRIT, (r.range(-8, 8), 3, r.range(-8, 8)), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift), math.sin(turn) * speed * math.cos(lift)),
                    r.range(0.5, 0.9), r.pick([1, 2, 2]), MAIN, step=r.pick([3, 4, 5, 6]), delay=BOULDER_FALL, shadow=True)
        for k in range(22):
            turn = math.tau * k / 22
            out.add(DUST, (math.cos(turn) * 8, 3, math.sin(turn) * 8), (math.cos(turn) * r.range(80, 120), 6, math.sin(turn) * r.range(80, 120)),
                    r.range(0.45, 0.75), r.range(3.5, 5.5), GREY, delay=BOULDER_FALL)
        for _ in range(8):
            out.add(DUST, (r.range(-reach * 0.3, reach * 0.3), 4, r.range(-reach * 0.3, reach * 0.3)), (r.range(-15, 15), r.range(30, 70), r.range(-15, 15)),
                    r.range(0.5, 0.8), r.range(4, 6), GREY, delay=BOULDER_FALL)
        return out


# ---------------------------------------------------------------------------
# Fulmine mirato
# ---------------------------------------------------------------------------

class ThunderGround(Effect):
    """Fulmine mirato, la parte a terra: bruciatura, anello, scariche che corrono a raggiera, luce."""

    SIZE = (112, 112)
    ORIGIN = (56, 56)
    SECONDS = 0.65
    RADIUS = 2.2
    FLAT = True
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        scorch = 1.0 - min(max((t - 0.35) / 0.3, 0.0), 1.0)
        frame.disc(0, 0, reach * 0.7, 1, GREY, 0.5 * scorch, 1.0)
        frame.disc(0, 0, reach * 0.42, 0, GREY, 0.8 * scorch, 1.0)
        k = t / 0.35
        if k < 1.0:
            frame.ring(0, 0, reach * (0.2 + 0.85 * ease_out(k)), max(1.0, 5.0 * (1.0 - k)), 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7), 1.0)
        if t < 0.3:
            for n in range(7):
                turn = math.tau * n / 7 + 0.4
                far = reach * (0.5 + 0.5 * min(t / 0.12, 1.0))
                pts = zigzag(300 + n * 5 + int(t * 20), 0, 0, math.cos(turn) * far, math.sin(turn) * far, 3.0, 5)
                bolt(frame, pts, 7, 5, MAIN, 1.0 - t / 0.3, 0.7)
        if t < 0.07 or 0.11 <= t < 0.19:
            frame.disc(0, 0, reach * 0.4, 7, MAIN, 1.0, 1.0)
            frame.glow(0, 0, reach * 1.6, 0.9)
        frame.glow(0, 0, reach * 1.1, 0.3 * max(0.0, 1.0 - t / 0.45))


class ThunderBody(Effect):
    """Fulmine mirato, la parte in piedi: la saetta che cade dal cielo in due lampi."""

    SIZE = (112, 176)
    ORIGIN = (56, 166)
    SECONDS = 0.35
    RADIUS = 2.2
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        strike = t < 0.07 or 0.11 <= t < 0.19
        after = (0.07 <= t < 0.11) or (0.19 <= t < 0.3)
        if not (strike or after):
            return
        shape = 0 if t < 0.11 else 1
        pts = zigzag(400 + shape, -14 if shape == 0 else 12, -150, 0, -2, 9.0, 11)
        if strike:
            bolt(frame, pts, 7, 5, MAIN, 1.0, 2.2)
            bolt(frame, pts, 7, 7, MAIN, 1.0, 0.9)
            for at, seed in ((3, 1), (6, 2)):
                x, y = pts[at]
                way = 1 if (seed + shape) % 2 == 0 else -1
                bolt(frame, zigzag(410 + seed + shape, x, y, x + way * 22, y + 26, 4.0, 4), 6, 4, MAIN, 1.0, 0.8)
            star(frame, 0, -3, 6)
            frame.glow(0, -6, 30.0, 0.7)
            frame.glow(0, -80, 46.0, 0.4)
        else:
            bolt(frame, pts, 4, 3, MAIN, 0.6, 0.8)


class Thunder3D:
    """Fulmine mirato: dal punto colpito le scintille schizzano in ogni direzione e rimbalzano."""

    RADIUS = 2.2
    # La luce sulle figure vicine: forza, fin dove arriva (in raggi dell'effetto), ritardo e durata.
    LIGHT = (1.0, 2.3, 0.0, 0.4)
    GROUND = "thunder3d_ground"
    BODY = "thunder3d_body"

    @staticmethod
    def particles():
        r = Rng(252)
        out = Emitter()
        for start in (0.0, 0.11):
            for _ in range(26):
                turn = around(r)
                lift = r.range(0.0, 1.2)
                speed = r.range(90, 280)
                out.add(SPARK, (0, 3, 0), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) * 0.7 + 50, math.sin(turn) * speed * math.cos(lift)),
                        r.range(0.15, 0.4), delay=start)
        for _ in range(14):
            turn = around(r)
            out.add(EMBER, (math.cos(turn) * r.range(4, 20), r.range(2, 10), math.sin(turn) * r.range(4, 20)), (r.range(-10, 10), r.range(20, 60), r.range(-10, 10)),
                    r.range(0.4, 0.9), step=6, delay=r.range(0.0, 0.2), bounce=False)
        return out


# ---------------------------------------------------------------------------
# Colpo a terra (attacco base a cerchio)
# ---------------------------------------------------------------------------

class SlamGround(Effect):
    """Colpo a terra, la parte a terra: lampo, doppio anello che corre, crepe."""

    SIZE = (112, 112)
    ORIGIN = (56, 56)
    SECONDS = 0.8
    RADIUS = 2.2
    FLAT = True

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        crack = 1.0 - min(max((t - 0.4) / 0.35, 0.0), 1.0)
        state = np.random.RandomState(5)
        for _ in range(8):
            turn = state.uniform(0, math.tau)
            length = reach * state.uniform(0.35, 0.7) * min(1.0, t / 0.08)
            frame.line(0, 0, math.cos(turn) * length, math.sin(turn) * length, lambda u: 2 - int(u * 2), GREY, crack)
        k = t / 0.4
        if k < 1.0:
            radius = reach * (0.2 + 0.85 * ease_out(k))
            thick = max(1.0, 6.0 * (1.0 - k))
            frame.ring(0, 0, radius, thick + 2, 3, MAIN, min(1.0, (1.0 - k) * 1.5), 1.0)
            frame.ring(0, 0, radius, thick, 6 if k < 0.4 else 5, MAIN, min(1.0, (1.0 - k) * 1.8), 1.0)
        if t < 0.05:
            frame.disc(0, 0, reach * 0.4, 7, MAIN, 1.0, 1.0)
            frame.glow(0, 0, reach * 1.2, 0.7)
        frame.glow(0, 0, reach * 1.1, 0.3 * max(0.0, 1.0 - t / 0.4))


class SlamBody(Effect):
    """Colpo a terra, la parte in piedi: i raggi del primo istante."""

    SIZE = (96, 80)
    ORIGIN = (48, 60)
    SECONDS = 0.15
    RADIUS = 2.2

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        if t < 0.04:
            frame.disc(0, -3, reach * 0.3, 7, MAIN, 1.0, 0.8)
            frame.glow(0, -3, reach * 0.9, 0.5)
        else:
            rays(frame, 0, -3, reach * 0.9 * (1.0 - (t - 0.04) / 0.11) + 4, 1.0 - (t - 0.04) / 0.11, 9, 9)


class Slam3D:
    """Colpo a terra: polvere che corre tutto attorno, sassolini e scintille che saltano."""

    RADIUS = 2.2
    # La luce sulle figure vicine: forza, fin dove arriva (in raggi dell'effetto), ritardo e durata.
    LIGHT = (0.5, 1.6, 0.0, 0.3)
    GROUND = "slam3d_ground"
    BODY = "slam3d_body"

    @staticmethod
    def particles():
        r = Rng(3)
        out = Emitter()
        reach = Slam3D.RADIUS * PPU
        for k in range(22):
            turn = math.tau * k / 22 + r.range(-0.1, 0.1)
            speed = r.range(70, 110)
            out.add(DUST, (math.cos(turn) * 5, 3, math.sin(turn) * 5), (math.cos(turn) * speed, 6, math.sin(turn) * speed), r.range(0.4, 0.7), r.range(3, 5), GREY)
        for _ in range(26):
            turn = around(r)
            away = r.range(0, reach * 0.4)
            lift = r.range(0.5, 1.5)
            speed = r.range(90, 230)
            out.add(GRIT, (math.cos(turn) * away, 1, math.sin(turn) * away), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift), math.sin(turn) * speed * math.cos(lift)),
                    r.range(0.4, 0.75), r.pick([1, 1, 2]), MAIN, step=r.pick([3, 4, 6]), shadow=True)
        for _ in range(16):
            turn = around(r)
            lift = r.range(0.0, 1.1)
            speed = r.range(90, 220)
            out.add(SPARK, (0, 3, 0), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) * 0.6 + 50, math.sin(turn) * speed * math.cos(lift)), r.range(0.15, 0.35))
        return out


# ---------------------------------------------------------------------------
# Colpo che va a segno
# ---------------------------------------------------------------------------

class HitBody(Effect):
    """Colpo a segno, la parte in piedi: la stella bianca di un attimo e l'anellino."""

    SIZE = (48, 48)
    ORIGIN = (24, 34)
    SECONDS = 0.2
    RADIUS = 1.0

    def draw(self, frame):
        t = self.t
        cy = -9
        k = t / 0.2
        if k < 1.0:
            frame.ring(0, cy, 4 + 9 * ease_out(k), max(1.0, 2.5 * (1.0 - k)), 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.6), 1.0)
        if t < 0.07:
            arm = 11 if t < 0.035 else 7
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                frame.line(0, cy, dx * arm, cy + dy * arm, lambda u: 7 - int(u * 2.5), MAIN)
            for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
                frame.line(0, cy, dx * arm * 0.45, cy + dy * arm * 0.45, 6, MAIN)
            frame.disc(0, cy, 3.4 if t < 0.035 else 2.2, 7, MAIN)
            frame.glow(0, cy, 14.0, 0.7)
        frame.glow(0, cy, 10.0, 0.3 * max(0.0, 1.0 - t / 0.2))


class Hit3D:
    """Colpo a segno: poche scintille che schizzano dal punto colpito e cadono. E' l'effetto piu' frequente: deve restare leggero."""

    RADIUS = 1.0
    GROUND = None
    BODY = "hit3d_body"

    @staticmethod
    def particles():
        r = Rng(111)
        out = Emitter()
        for _ in range(7):
            turn = around(r)
            lift = r.range(-0.2, 1.2)
            speed = r.range(90, 230)
            out.add(SPARK, (0, 9, 0), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) * 0.85 + 40, math.sin(turn) * speed * math.cos(lift)), r.range(0.14, 0.3))
        for _ in range(2):
            out.add(EMBER, (r.range(-3, 3), 9 + r.range(-3, 3), r.range(-3, 3)), (r.range(-40, 40), r.range(10, 50), r.range(-40, 40)), r.range(0.2, 0.36), step=6, bounce=False)
        return out


# ---------------------------------------------------------------------------
# Movimenti: polvere dei passi, caduta, nemico eliminato
# ---------------------------------------------------------------------------

class Dust3D:
    """Passo: sbuffi di polvere bassi attorno ai piedi e due sassolini."""

    RADIUS = 0.5
    GROUND = None
    BODY = None

    @staticmethod
    def particles():
        r = Rng(301)
        out = Emitter()
        for k in range(6):
            turn = math.tau * k / 6 + r.range(-0.3, 0.3)
            speed = r.range(18, 46)
            out.add(DUST, (math.cos(turn) * 2, 2, math.sin(turn) * 2), (math.cos(turn) * speed, r.range(4, 16), math.sin(turn) * speed), r.range(0.22, 0.38), r.range(1.8, 3.2), GREY)
        for _ in range(3):
            turn = around(r)
            out.add(GRIT, (r.range(-3, 3), 1, r.range(-3, 3)), (math.cos(turn) * 30, r.range(30, 70), math.sin(turn) * 30), r.range(0.15, 0.3), 1, GREY, step=r.pick([4, 5, 6]))
        return out


class ThudGround(Effect):
    """Caduta, la parte a terra: l'anello del tonfo."""

    SIZE = (48, 48)
    ORIGIN = (24, 24)
    SECONDS = 0.3
    RADIUS = 1.0
    FLAT = True

    def draw(self, frame):
        k = self.t / 0.3
        frame.ring(0, 0, 4 + 13 * ease_out(k), 2.0 * (1.0 - k) + 0.8, 4, GREY, min(1.0, (1.0 - k) * 1.6), 1.0)


class ThudBody(Effect):
    """Caduta, la parte in piedi: le stelline che girano sopra la testa di chi e' andato a terra."""

    SIZE = (40, 40)
    ORIGIN = (20, 34)
    SECONDS = 1.1
    FPS = 20
    RADIUS = 1.0   # l'altezza del nemico
    PREVIEW = "fire"

    def draw(self, frame):
        u = (self.t - 0.15) / 0.95
        if not 0.0 < u < 1.0:
            return
        cy = -self.RADIUS * PPU * 0.78
        fade = min(1.0, u * 6.0) * min(1.0, (1.0 - u) * 4.0)
        stars = []
        for n in range(3):
            turn = math.tau * (u * 1.5 + n / 3.0)
            stars.append((math.sin(turn), math.cos(turn) * 11.0, cy + math.sin(turn) * 3.5))
        for depth, x, y in sorted(stars):
            star(frame, x, y, 2 if depth > -0.2 else 1, 7 if depth > 0 else 5, MAIN, fade)
            frame.glow(x, y, 4.0, 0.2 * fade)


class Thud3D:
    """Caduta: la polvere del tonfo corre a terra tutto attorno."""

    RADIUS = 1.0
    GROUND = "thud3d_ground"
    BODY = "thud3d_body"

    @staticmethod
    def particles():
        r = Rng(302)
        out = Emitter()
        for k in range(10):
            turn = math.tau * k / 10
            out.add(DUST, (math.cos(turn) * 4, 2, math.sin(turn) * 4), (math.cos(turn) * r.range(40, 70), 4, math.sin(turn) * r.range(40, 70)), r.range(0.3, 0.5), r.range(2.5, 4), GREY)
        return out


class PoofBody(Effect):
    """Nemico eliminato, la parte in piedi: il lampo, i raggi e l'anello nel punto dove stava."""

    SIZE = (64, 64)
    ORIGIN = (32, 46)
    SECONDS = 0.3
    RADIUS = 1.0   # l'altezza del nemico
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        cy = -self.RADIUS * PPU * 0.4
        if t < 0.06:
            frame.disc(0, cy, 8, 7, MAIN, 1.0, 0.9)
            frame.glow(0, cy, 22.0, 0.8)
        elif t < 0.16:
            rays(frame, 0, cy, 16 * (1.0 - (t - 0.06) / 0.1) + 4, 1.0 - (t - 0.06) / 0.1, 5, 8)
        k = t / 0.3
        frame.ring(0, cy, 5 + 15 * ease_out(k), 2.5 * (1.0 - k) + 0.8, 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7), 1.0)
        frame.glow(0, cy, 14.0, 0.3 * max(0.0, 1.0 - t / 0.3))


class Poof3D:
    """Nemico eliminato: sbuffi di fumo in ogni direzione, scintille del suo colore, stelline che salgono."""

    RADIUS = 1.0
    # La luce sulle figure vicine: forza, fin dove arriva (in raggi dell'effetto), ritardo e durata.
    LIGHT = (0.35, 1.6, 0.0, 0.25)
    GROUND = None
    BODY = "poof3d_body"

    @staticmethod
    def particles():
        r = Rng(303)
        out = Emitter()
        high = Poof3D.RADIUS * PPU * 0.4
        for k in range(8):
            turn = math.tau * k / 8 + r.range(-0.2, 0.2)
            lift = r.range(-0.3, 0.9)
            speed = r.range(45, 85)
            out.add(SMOKE, (math.cos(turn) * 3, high, math.sin(turn) * 3), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) + 10, math.sin(turn) * speed * math.cos(lift)),
                    r.range(0.3, 0.5), r.range(3.5, 5.5), GREY)
        for _ in range(10):
            turn = around(r)
            lift = r.range(-0.2, 1.2)
            speed = r.range(70, 190)
            out.add(SPARK, (0, high, 0), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) + 30, math.sin(turn) * speed * math.cos(lift)), r.range(0.15, 0.35))
        for _ in range(4):
            out.add(STAR, (r.range(-8, 8), high + r.range(-4, 6), r.range(-8, 8)), (r.range(-8, 8), r.range(25, 55), r.range(-8, 8)), r.range(0.3, 0.5), 2, delay=r.range(0.05, 0.2), bounce=False)
        return out


VOLUME_SHEETS = {
    "blast3d_ground": BlastGround,
    "blast3d_body": BlastBody,
    "boulder3d_ground": BoulderGround,
    "boulder3d_body": BoulderBody,
    "thunder3d_ground": ThunderGround,
    "thunder3d_body": ThunderBody,
    "slam3d_ground": SlamGround,
    "slam3d_body": SlamBody,
    "hit3d_body": HitBody,
    "thud3d_ground": ThudGround,
    "thud3d_body": ThudBody,
    "poof3d_body": PoofBody,
}

VOLUMES = {
    "blast3d": Blast3D,
    "boulder3d": Boulder3D,
    "thunder3d": Thunder3D,
    "slam3d": Slam3D,
    "hit3d": Hit3D,
    "dust3d": Dust3D,
    "thud3d": Thud3D,
    "poof3d": Poof3D,
}


def light_lines(volume):
    """Le righe della luce di un effetto, se ne fa."""
    light = getattr(volume, "LIGHT", None)
    if not light:
        return []
    strength, reach, delay, seconds = light
    return [f"light_strength = {float(strength)}", f"light_reach = {float(reach) * float(volume.RADIUS)}", f"light_delay = {float(delay)}", f"light_seconds = {float(seconds)}"]


def write_volume(name, volume):
    """Il file che dice al gioco come rimettere insieme un effetto a volume."""
    items = volume.particles().items
    unit = 1.0 / PPU

    def floats(values):
        return ", ".join(f"{v:.4g}" for v in values)

    lines = [
        '[gd_resource type="Resource" script_class="VfxVolume" format=3]',
        "",
        '[ext_resource type="Script" path="res://scripts/resources/vfx_volume.gd" id="1"]',
    ]
    parts = []
    for key, sheet in (("ground", volume.GROUND), ("body", volume.BODY)):
        if sheet:
            lines.append(f'[ext_resource type="Resource" path="res://data/vfx/{sheet}.tres" id="{key}"]')
            parts.append(f'{key} = ExtResource("{key}")')
    lines += ["", "[resource]", 'script = ExtResource("1")'] + parts
    lines += [
        f"radius = {float(volume.RADIUS)}",
        *light_lines(volume),
        "kinds = PackedInt32Array(" + ", ".join(str(i[0]) for i in items) + ")",
        "starts = PackedVector3Array(" + floats(c * unit for i in items for c in i[1]) + ")",
        "velocities = PackedVector3Array(" + floats(c * unit for i in items for c in i[2]) + ")",
        "lives = PackedFloat32Array(" + floats(i[3] for i in items) + ")",
        "sizes = PackedFloat32Array(" + floats(i[4] for i in items) + ")",
        "ramps = PackedInt32Array(" + ", ".join(str(i[5]) for i in items) + ")",
        "steps = PackedInt32Array(" + ", ".join(str(i[6]) for i in items) + ")",
        "delays = PackedFloat32Array(" + floats(i[7] for i in items) + ")",
        "flags = PackedInt32Array(" + ", ".join(str(i[8]) for i in items) + ")",
        "",
    ]
    VOLUME_DIR.mkdir(parents=True, exist_ok=True)
    (VOLUME_DIR / f"{name}.tres").write_text("\n".join(lines))
    return len(items)
